import AppKit
import Combine

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var scheduler: BreakScheduler!
    private var menuBarController: MenuBarController!
    private var restOverlayController: RestOverlayWindowController!
    private let displayMirroringMonitor = DisplayMirroringMonitor()
    private let computerActivityMonitor = ComputerActivityMonitor()
    private var cancellables: Set<AnyCancellable> = []

    let installedReleaseNotice = InstalledReleaseNotice(
        hasPreviousUse: SettingsStore.hasSavedPreferences() || UpdateMonitor.hasAttemptedCheck()
            || UserDefaults.standard.string(forKey: AppLanguage.preferenceKey) != nil
    )
    let restHistory = RestHistory(closeInterrupted: true)
    let settingsStore = SettingsStore()
    let notificationService = NotificationService()
    let updateMonitor = UpdateMonitor()
    let diagnostics = DiagnosticsController()
    let restSoundService = RestSoundService()
    let restAmbientSoundService = RestAmbientSoundService()
    let restOverlayAvailability = RestOverlayAvailability()
    var openSettingsHandler: (() -> Void)?
    private var isSettingsWindowOpenRequested = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        installMainMenu()
        installApplicationIcon()

        let idleMonitor = IdleMonitor()
        applyAppearance(settingsStore.settings.appearancePreference)

        scheduler = BreakScheduler(
            settingsStore: settingsStore,
            notificationService: notificationService,
            idleMonitor: idleMonitor
        )

        scheduler.onResult = { [restHistory] event in
            restHistory.refresh(at: Date())
            restHistory.record(event)
        }
        scheduler.onSnoozeUpdate = scheduler.onResult
        scheduler.onSnoozeProgress = restHistory.updateSnoozeProgress
        scheduler.onClockTick = { [restHistory] in restHistory.refresh(at: $0) }

        restOverlayController = RestOverlayWindowController(
            scheduler: scheduler,
            onSnooze: { [weak scheduler] in
                scheduler?.snoozeBreak()
            },
            onSkip: { [weak scheduler] in
                scheduler?.skipBreak()
            },
            availability: restOverlayAvailability,
            ambientSoundService: restAmbientSoundService
        )

        diagnostics.start(scheduler: scheduler, activity: computerActivityMonitor, overlay: restOverlayController, settings: settingsStore)

        menuBarController = MenuBarController(
            scheduler: scheduler,
            updateMonitor: updateMonitor,
            overlayAvailability: restOverlayAvailability,
            onOpenSettings: { [weak self] in
                self?.openSettingsHandler?()
            },
            onQuit: {
                NSApp.terminate(nil)
            }
        )

        scheduler.onRestStarted = { [weak restOverlayController] in
            restOverlayController?.show()
        }
        scheduler.onRestEnded = { [weak restOverlayController] in
            restOverlayController?.hideRest()
        }
        scheduler.onRestBegan = { [weak self] in
            guard let settings = self?.settingsStore.settings,
                  settings.playRestStartSound else { return }
            self?.restSoundService.play(settings.restStartSoundEffect)
        }
        scheduler.onRestFinished = { [weak self] in
            guard let settings = self?.settingsStore.settings,
                  settings.playRestEndSound else { return }
            self?.restSoundService.play(settings.restEndSoundEffect)
        }
        scheduler.onDisplayMirroringPauseBegan = { [weak self] in
            self?.restSoundService.stop()
        }

        displayMirroringMonitor.onMirroringChanged = { [weak scheduler] isMirroring in
            scheduler?.setDisplayMirroringActive(isMirroring)
        }

        computerActivityMonitor.onStateChanged = { [weak self] activity in
            guard let self else { return }
            self.scheduler.setComputerActivity(activity)
            if activity.isUnavailable {
                self.restSoundService.stop()
            } else {
                self.displayMirroringMonitor.refresh()
            }
        }

        settingsStore.$settings
            .map(\.appearancePreference)
            .removeDuplicates()
            .sink { [weak self] appearancePreference in
                self?.applyAppearance(appearancePreference)
            }
            .store(in: &cancellables)

        settingsStore.$settings
            .map(\.autoPauseDuringDisplayMirroring)
            .removeDuplicates()
            .sink { [weak self] isEnabled in
                self?.configureDisplayMirroringMonitoring(isEnabled: isEnabled)
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: NSLocale.currentLocaleDidChangeNotification)
            .merge(with: NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification))
            .sink { [weak self] _ in
                guard self != nil else { return }
                LocalizationRefresh.shared.refresh()
            }
            .store(in: &cancellables)

        LocalizationRefresh.shared.$revision
            .dropFirst()
            .sink { [weak self] _ in
                self?.scheduler?.refreshLocalizedStatusText()
                self?.menuBarController?.refreshLocalization()
                self?.refreshMainMenuTitles()
            }
            .store(in: &cancellables)

        let workspaceNotificationCenter = NSWorkspace.shared.notificationCenter
        workspaceNotificationCenter.publisher(for: NSWorkspace.didWakeNotification)
            .merge(with: workspaceNotificationCenter.publisher(for: NSWorkspace.sessionDidBecomeActiveNotification))
            .sink { [weak self] _ in
                self?.scheduler.refreshPauseAfterWakeOrUnlock()
                self?.displayMirroringMonitor.refresh()
            }
            .store(in: &cancellables)

        if settingsStore.rules.preBreakNotificationEnabled {
            Task {
                _ = await notificationService.requestAuthorization()
            }
        }
        scheduler.restorePauseResumeSessionIfNeeded()
        computerActivityMonitor.start()
        scheduler.start()
        ShortcutController.shared.onTrigger = { [weak self] action in
            guard let self, !self.restOverlayAvailability.blocksShortcuts else { return }
            self.scheduler.performShortcut(action) { self.menuBarController.togglePopover() }
        }
        ShortcutController.shared.start()
        updateMonitor.startAutomaticChecks()
    }

    func applicationWillTerminate(_ notification: Notification) {
        ShortcutController.shared.stop()
        scheduler?.endSession()
        restHistory.retry()
        updateMonitor.stopAutomaticChecks()
        displayMirroringMonitor.stop()
        computerActivityMonitor.stop()
        restOverlayController?.shutdown()
        // Include teardown events before writing the final appStopped record.
        diagnostics.prepareForTermination()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applyCurrentRulesToCurrentCycle() {
        scheduler?.applyCurrentRulesToCurrentCycle()
    }

    func previewRestOverlay() {
        restOverlayController?.preview()
    }

    func requestSettingsWindowOpen() {
        isSettingsWindowOpenRequested = true
        // An existing SwiftUI Window does not appear again when opened from the nonactivating panel.
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
    }

    func settingsWindowDidAppear() {
        guard isSettingsWindowOpenRequested else {
            Task { @MainActor in
                NSApp.windows.first { $0.title == "Breather" }?.close()
            }
            return
        }

        isSettingsWindowOpenRequested = false
    }

    func settingsWindowDidDisappear() {
        isSettingsWindowOpenRequested = false
        NSApp.setActivationPolicy(.accessory)
    }

    private func installApplicationIcon() {
        if let appIcon = NSImage(named: "AppIcon") {
            NSApp.applicationIconImage = appIcon
            return
        }

        guard let appIconURL = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
              let appIcon = NSImage(contentsOf: appIconURL) else {
            return
        }

        NSApp.applicationIconImage = appIcon
    }

    private func applyAppearance(_ preference: AppearancePreference) {
        switch preference {
        case .system:
            NSApp.appearance = nil
        case .light:
            NSApp.appearance = NSAppearance(named: .aqua)
        case .dark:
            NSApp.appearance = NSAppearance(named: .darkAqua)
        }
    }

    private func configureDisplayMirroringMonitoring(isEnabled: Bool) {
        guard isEnabled else {
            displayMirroringMonitor.stop()
            scheduler.disableDisplayMirroringAutoPause()
            return
        }

        displayMirroringMonitor.start()
    }

    private func refreshMainMenuTitles() {
        guard let menu = NSApp.mainMenu else { return }
        let titles: [Selector: String] = [
            #selector(NSApplication.terminate(_:)): "退出 Breather",
            Selector(("undo:")): "撤销", Selector(("redo:")): "重做",
            #selector(NSText.cut(_:)): "剪切", #selector(NSText.copy(_:)): "复制",
            #selector(NSText.paste(_:)): "粘贴", #selector(NSText.selectAll(_:)): "全选"
        ]
        func update(_ menu: NSMenu) {
            for item in menu.items {
                if let action = item.action, let source = titles[action] {
                    item.title = L.tr(source)
                }
                if let submenu = item.submenu {
                    if submenu.items.contains(where: { $0.action == #selector(NSText.cut(_:)) }) {
                        submenu.title = L.tr("编辑")
                        item.title = L.tr("编辑")
                    }
                    update(submenu)
                }
            }
        }
        update(menu)
    }

    private func installMainMenu() {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(
            withTitle: L.tr("退出 Breather"),
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: L.tr("编辑"))
        editMenu.addItem(withTitle: L.tr("撤销"), action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: L.tr("重做"), action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: L.tr("剪切"), action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: L.tr("复制"), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: L.tr("粘贴"), action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: L.tr("全选"), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        NSApp.mainMenu = mainMenu
    }
}
