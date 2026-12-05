import AppKit
import SwiftUI

struct SettingsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject var settingsStore: SettingsStore
    @ObservedObject private var localizationRefresh = LocalizationRefresh.shared
    @ObservedObject var updateMonitor: UpdateMonitor
    var diagnostics: DiagnosticsController? = nil
    var installedReleaseNotice: InstalledReleaseNotice? = nil
    let notificationService: any NotificationSettingsServicing
    let restSoundService: RestSoundService
    var restOverlayAvailability = RestOverlayAvailability()
    let onApplyRulesToCurrentCycle: () -> Void
    let onPreviewRestOverlay: () -> Void

    @State private var selectedSection: SettingsSectionID = .schedule
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    @State private var sidebarMotion = SettingsSidebarMotion()
    @StateObject private var ruleApplication = SettingsRuleApplication()
    @StateObject private var resetTransition = SettingsResetTransition()
    @State private var focusGeneralNotifications = false

    var body: some View {
        let _ = localizationRefresh.revision
        NavigationSplitView(columnVisibility: $columnVisibility) {
            SettingsSidebar(
                selectedSection: $selectedSection,
                hasAvailableUpdate: updateMonitor.availableUpdate != nil,
                installedReleaseNotice: installedReleaseNotice,
                onQuit: { NSApp.terminate(nil) }
            )
            .frame(width: sidebarMotion.slidingContentWidth)
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .trailing)
            .clipped()
            .navigationSplitViewColumnWidth(min: 150, ideal: 170, max: SettingsSidebarMotion.maximumWidth)
            .toolbar(removing: .sidebarToggle)
        } detail: {
            Group {
                switch selectedSection {
                case .schedule, .menuBar, .restOverlay:
                    SettingsResetTransitionContent(transition: resetTransition, store: settingsStore) {
                        selectedScreen
                    }
                case .general, .about, .history:
                    selectedScreen
                }
            }
            .background { SettingsSplitViewAnchor(motion: sidebarMotion) }
        }
        .toolbar(removing: .title)
        .toolbar {
            if #available(macOS 26, *) {
                settingsToolbarItem.sharedBackgroundVisibility(.hidden)
            } else {
                settingsToolbarItem
            }
        }
        .frame(
            minWidth: SettingsWindowMetrics.minimumSize.width,
            idealWidth: SettingsWindowMetrics.defaultSize.width,
            minHeight: SettingsWindowMetrics.minimumSize.height,
            idealHeight: SettingsWindowMetrics.defaultSize.height
        )
        .background {
            SettingsWindowInitialFocus()
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)
            SettingsFeedbackWindowObserver(onLeave: {
                ruleApplication.finishPending(store: settingsStore, apply: { onApplyRulesToCurrentCycle() })
            }, onReturn: scheduleCurrentCycleApply)
                .frame(width: 0, height: 0)
        }
        .onChange(of: settingsStore.settings.ruleChangeEffect) { _, _ in
            scheduleCurrentCycleApply()
        }
        .onChange(of: settingsStore.savedCycleConfiguration) { _, _ in
            scheduleCurrentCycleApply()
        }
        .onChange(of: settingsStore.currentCycleConfiguration) { _, _ in
            if !settingsStore.hasPendingRuleChanges { cancelScheduledRuleApply() }
        }
        .onChange(of: reduceMotion) { _, reduced in
            if reduced { sidebarMotion.finish() }
        }
        .onAppear { scheduleCurrentCycleApply() }
        .onDisappear {
            sidebarMotion.finish()
            ruleApplication.finishPending(store: settingsStore, apply: { onApplyRulesToCurrentCycle() })
            resetTransition.cancel("page-disappeared")
        }
        .onChange(of: selectedSection) { _, section in
            resetTransition.cancel("section-changed")
            if section != .general {
                focusGeneralNotifications = false
            }
        }
    }

    private var settingsToolbarItem: some ToolbarContent {
        let isHidden = sidebarMotion.targetHidden ?? (columnVisibility == .detailOnly)
        let label = L.tr(isHidden ? "显示边栏" : "隐藏边栏")
        return ToolbarItem(placement: .navigation) {
            // The symbol's trailing inset and the B's side bearing complete the 12 pt optical gap.
            HStack(spacing: 2) {
                Button {
                    let currentlyHidden = sidebarMotion.targetHidden ?? (columnVisibility == .detailOnly)
                    sidebarMotion.slide(hiding: !currentlyHidden, reduceMotion: reduceMotion) { hidden in
                        var transaction = Transaction(animation: nil)
                        transaction.disablesAnimations = true
                        withTransaction(transaction) { columnVisibility = hidden ? .detailOnly : .all }
                    }
                } label: {
                    Image(systemName: "sidebar.leading")
                        .offset(x: 3.5)
                        .frame(width: 40, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(SettingsSidebarToggleStyle())
                .help(label)
                .accessibilityLabel(label)

                Text(verbatim: "Breather")
                    .font(.system(size: 15, weight: .semibold))
                    .environment(\.backgroundMaterial, .bar)
                    .frame(minWidth: 64, alignment: .leading)
                    .allowsHitTesting(false)
            }
            .offset(x: sidebarMotion.toolbarOffset)
            // Reserve the largest possible correction inside the native toolbar item's hit area.
            .padding(.trailing, SettingsSidebarMotion.maximumWidth / 4)
        }
    }

    @ViewBuilder
    private var selectedScreen: some View {
        switch selectedSection {
        case .general:
            GeneralSettingsScreen(
                settingsStore: settingsStore,
                notificationService: notificationService,
                restSoundService: restSoundService,
                focusNotifications: focusGeneralNotifications
            )
        case .schedule:
            ScheduleSettingsScreen(
                settingsStore: settingsStore,
                isWaitingToApplyRules: ruleApplication.isWaiting,
                onApplyRulesToCurrentCycle: applyRulesToCurrentCycle,
                notificationService: notificationService,
                onOpenNotificationSettings: {
                    focusGeneralNotifications = true
                    selectedSection = .general
                },
                onRestoreDefaults: {
                    cancelScheduledRuleApply()
                    settingsStore.restoreDefaults(for: .schedule)
                }
            )
        case .menuBar:
            MenuBarSettingsScreen(settingsStore: settingsStore)
        case .restOverlay:
            RestOverlaySettingsScreen(
                settingsStore: settingsStore,
                restSoundService: restSoundService,
                availability: restOverlayAvailability,
                onPreviewRestOverlay: onPreviewRestOverlay
            )
        case .history:
            RestHistoryScreen()
        case .about:
            AboutSettingsScreen(updateMonitor: updateMonitor, diagnostics: diagnostics)
        }
    }

    private func scheduleCurrentCycleApply() {
        ruleApplication.update(store: settingsStore, apply: { onApplyRulesToCurrentCycle() })
    }

    private func applyRulesToCurrentCycle() {
        cancelScheduledRuleApply()
        onApplyRulesToCurrentCycle()
    }

    private func cancelScheduledRuleApply() {
        ruleApplication.cancel()
    }

}

private struct SettingsSidebarToggleStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.secondary)
            .opacity(configuration.isPressed ? 0.7 : 1)
            .animation(reduceMotion || configuration.isPressed ? nil : .easeOut(duration: 0.075),
                       value: configuration.isPressed)
    }
}

struct SettingsSidebar: View {
    @Binding var selectedSection: SettingsSectionID
    @ObservedObject private var localizationRefresh = LocalizationRefresh.shared
    let hasAvailableUpdate: Bool
    var installedReleaseNotice: InstalledReleaseNotice? = nil
    let onQuit: () -> Void

    var body: some View {
        let _ = localizationRefresh.revision
        VStack(spacing: 0) {
            List(selection: $selectedSection) {
                ForEach(SettingsSectionID.allCases) { section in
                    HStack(spacing: 8) {
                        Label {
                            Text(section.title)
                                .padding(.leading, 3)
                        } icon: {
                            Image(systemName: section.systemImage)
                                .scaleEffect(0.89)
                        }
                        if section == .about && hasAvailableUpdate {
                            Spacer(minLength: 2)
                            Text(L.tr("更新"))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(selectedSection == .about ? .white : .blue)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(
                                    selectedSection == .about ? Color.white.opacity(0.18) : Color.blue.opacity(0.1),
                                    in: Capsule()
                                )
                                .accessibilityHidden(true)
                        }
                    }
                    .accessibilityLabel(section == .about && hasAvailableUpdate ? L.tr("关于，有新版本可用") : section.title)
                    .tag(section)
                    .listItemTint(.monochrome)
                }
            }
            .listStyle(.sidebar)
            .accessibilityLabel(L.tr("设置分类"))

            if let installedReleaseNotice, let notes = installedReleaseNotice.pendingNotes {
                SettingsReleaseNotesCard(notes: notes, onDismiss: installedReleaseNotice.dismiss)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 4)
            }

            HStack {
                Button(action: onQuit) {
                    Image(systemName: "power")
                        .frame(width: 16, height: 16)
                }
                .buttonStyle(.borderless)
                .controlSize(.small)
                .frame(width: 28, height: 28)
                .foregroundStyle(.secondary)
                .contentShape(Rectangle())
                .help(L.tr("退出"))
                .accessibilityLabel(L.tr("退出"))

                Spacer()
            }
            .padding(.leading, 15)
            .frame(height: SettingsFooterMetrics.height)
        }
    }
}

enum SettingsSectionID: String, CaseIterable, Identifiable, Hashable {
    case schedule
    case menuBar
    case restOverlay
    case history
    case general
    case about

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: L.tr("通用")
        case .schedule: L.tr("计划")
        case .menuBar: L.tr("菜单栏")
        case .restOverlay: L.tr("休息界面")
        case .history: L.tr("休息记录")
        case .about: L.tr("关于")
        }
    }

    var systemImage: String {
        switch self {
        case .general: "gearshape"
        case .schedule: "timer"
        case .menuBar: "menubar.rectangle"
        case .restOverlay: "rectangle.inset.filled"
        case .history: "calendar"
        case .about: "info.circle"
        }
    }
}
