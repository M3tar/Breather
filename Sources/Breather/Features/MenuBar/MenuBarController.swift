import AppKit
import Combine
import SwiftUI

@MainActor
final class MenuBarController: NSObject {
    private let overlayAvailability: RestOverlayAvailability
    private let statusItem: NSStatusItem
    private let scheduler: BreakScheduler
    private let updateMonitor: UpdateMonitor
    private let onOpenSettings: () -> Void
    private let onQuit: () -> Void
    private var cancellables: Set<AnyCancellable> = []
    private var panel: NSPanel?
    private var eventMonitor: Any?
    private var localEventMonitor: Any?
    private var displayedIcon: MenuBarIconSetting?
    private let panelSize = NSSize(width: 320, height: 430)

    init(
        scheduler: BreakScheduler,
        updateMonitor: UpdateMonitor,
        overlayAvailability: RestOverlayAvailability,
        onOpenSettings: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.overlayAvailability = overlayAvailability
        self.scheduler = scheduler
        self.updateMonitor = updateMonitor
        self.onOpenSettings = onOpenSettings
        self.onQuit = onQuit
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        super.init()

        statusItem.autosaveName = "BreatherStatusItem.v2"

        if let button = statusItem.button {
            button.target = self
            button.action = #selector(togglePopover)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.imagePosition = .imageLeading
            button.imageScaling = .scaleProportionallyDown
            updateStatusItem()
        }

        Self.statusItemChanges(for: scheduler)
            .sink { [weak self] in self?.updateStatusItem() }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)
            .sink { [weak self] _ in
                guard self?.panel?.isVisible != true else { return }
                self?.closePopover()
            }
            .store(in: &cancellables)
    }

    static func statusItemChanges(for scheduler: BreakScheduler) -> AnyPublisher<Void, Never> {
        scheduler.$remainingSeconds
            .combineLatest(scheduler.$state, scheduler.$pauseResumeRemainingSeconds, scheduler.$pauseReasons)
            .combineLatest(scheduler.settingsStore.$settings)
            .map { _ in () }
            // @Published emits in willSet. Read the title and icon after the new values are stored.
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }

    @objc func togglePopover() {
        guard let button = statusItem.button else { return }

        if panel?.isVisible == true {
            closePopover()
        } else {
            showPopover(relativeTo: button)
            installEventMonitor()
        }
    }

    private func updateStatusItem() {
        guard let button = statusItem.button else { return }

        let title = scheduler.menuBarTitle
        if button.title != title { button.title = title }
        let icon = MenuBarIconSetting(settings: scheduler.settingsStore.settings)
        if displayedIcon != icon {
            button.image = menuBarImage()
            displayedIcon = icon
        }
        button.imagePosition = title.isEmpty ? .imageOnly : .imageLeading
    }

    func refreshLocalization() {
        updateStatusItem()
    }

    private func showPopover(relativeTo button: NSStatusBarButton) {
        let panel = panel ?? makePanel()
        self.panel = panel
        panel.contentViewController = NSHostingController(
            rootView: MenuBarPanelView(
                scheduler: scheduler,
                updateMonitor: updateMonitor,
                overlayAvailability: overlayAvailability,
                onOpenSettings: { [weak self] in
                    self?.openSettings()
                },
                onOpenUpdate: { [weak self] url in
                    self?.openUpdate(url)
                },
                onQuit: { [weak self] in
                    self?.quit()
                }
            )
        )

        position(panel, relativeTo: button)
        panel.orderFrontRegardless()
        // Sync hover after layout when the panel opens under a stationary pointer.
        let content = panel.contentView
        DispatchQueue.main.async { [weak panel, weak content] in
            guard let panel, panel.isVisible, let content, panel.contentView === content else { return }
            content.layoutSubtreeIfNeeded()
            let pointer = NSEvent.mouseLocation
            func updateTracking(in view: NSView) {
                if let tracker = view as? MenuBarHoverTrackingView {
                    tracker.synchronizePointer(at: pointer)
                } else {
                    view.subviews.forEach { updateTracking(in: $0) }
                }
            }
            updateTracking(in: content)
        }
    }

    private func makePanel() -> NSPanel {
        let panel = MenuBarPopoverPanel(
            contentRect: NSRect(origin: .zero, size: panelSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.acceptsMouseMovedEvents = true
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        return panel
    }

    private func position(_ panel: NSPanel, relativeTo button: NSStatusBarButton) {
        guard
            let window = button.window,
            let screen = window.screen
        else { return }

        let buttonRect = window.convertToScreen(button.convert(button.bounds, to: nil))
        let visibleFrame = screen.visibleFrame
        let x = min(
            max(buttonRect.midX - panelSize.width / 2, visibleFrame.minX + 8),
            visibleFrame.maxX - panelSize.width - 8
        )
        let y = buttonRect.minY - panelSize.height - 4

        panel.setFrame(
            NSRect(
                x: x,
                y: max(y, visibleFrame.minY + 8),
                width: panelSize.width,
                height: panelSize.height
            ),
            display: true
        )
    }

    private func menuBarImage() -> NSImage? {
        let settings = scheduler.settingsStore.settings
        guard settings.showMenuBarIcon else { return nil }
        guard let image = NSImage(named: settings.menuBarIcon.assetName) else { return nil }

        let statusImage = image.copy() as? NSImage ?? image
        statusImage.size = NSSize(width: 17, height: 17)
        statusImage.isTemplate = true
        return statusImage
    }

    private func openSettings() {
        closePopover()
        onOpenSettings()
    }

    private func openUpdate(_ url: URL) {
        closePopover()
        NSWorkspace.shared.open(url)
    }

    private func quit() {
        closePopover()
        onQuit()
    }

    private func closePopover() {
        if let panel { Self.hideAndReleaseContent(in: panel) }
        eventMonitor.map(NSEvent.removeMonitor)
        eventMonitor = nil
        localEventMonitor.map(NSEvent.removeMonitor)
        localEventMonitor = nil
    }

    static func hideAndReleaseContent(in panel: NSPanel) {
        panel.orderOut(nil)
        // A hidden hosting view keeps TimelineView alive. Each open already creates
        // fresh content; release both AppKit owners of the graph on close.
        panel.contentViewController = nil
        panel.contentView = nil
    }

    private func installEventMonitor() {
        eventMonitor.map(NSEvent.removeMonitor)
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in
                self?.closePopover()
            }
        }

        localEventMonitor.map(NSEvent.removeMonitor)
        localEventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            // The status button handles its own mouse-up toggle. Closing on its
            // mouse-down would turn a second click into another open.
            if let self, let panel, event.window !== panel, event.window !== statusItem.button?.window {
                Task { @MainActor in
                    self.closePopover()
                }
            }
            return event
        }
    }
}

private final class MenuBarPopoverPanel: NSPanel {
    override var canBecomeKey: Bool {
        false
    }
}
