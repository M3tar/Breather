import SwiftUI
import AppKit

struct MenuBarPanelView: View {
    @ObservedObject var scheduler: BreakScheduler
    @ObservedObject private var localizationRefresh = LocalizationRefresh.shared
    @ObservedObject var updateMonitor: UpdateMonitor
    var overlayAvailability = RestOverlayAvailability()
    let onOpenSettings: () -> Void
    let onOpenUpdate: (URL) -> Void
    let onQuit: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var settings: AppSettings {
        scheduler.settingsStore.settings
    }

    private var theme: RotorTheme {
        RotorTheme.cached(
            colorScheme: effectiveColorScheme,
            themeColor: settings.menuBarPopoverThemeColor,
            squareColorMode: settings.menuBarPopoverSquareColorMode
        )
    }

    private var effectiveColorScheme: ColorScheme {
        switch settings.menuBarPopoverAppearance {
        case .system:
            colorScheme
        case .light:
            .light
        case .dark:
            .dark
        }
    }

    var body: some View {
        let _ = localizationRefresh.revision
        ZStack(alignment: .top) {
            VStack(spacing: -1) {
                PopoverArrow()
                    .fill(theme.chromeFill)
                    .frame(width: 38, height: 11)
                    .overlay {
                        PopoverArrowStroke()
                            .stroke(
                                theme.border,
                                style: StrokeStyle(lineWidth: 0.8, lineCap: .round, lineJoin: .round)
                            )
                    }
                    .shadow(color: Color.black.opacity(0.05), radius: 1, x: 0, y: 0.4)
                    .zIndex(1)

                MenuBarView(
                    scheduler: scheduler,
                    updateMonitor: updateMonitor,
                    overlayAvailability: overlayAvailability,
                    onOpenSettings: onOpenSettings,
                    onOpenUpdate: onOpenUpdate,
                    onQuit: onQuit
                )
            }

            Rectangle()
                .fill(theme.chromeFill)
                .frame(width: 58, height: 2)
                .offset(y: 10)
                .allowsHitTesting(false)
        }
        .frame(width: 320, height: 430, alignment: .top)
        .background(Color.clear)
    }
}

struct MenuBarView: View {
    @ObservedObject var scheduler: BreakScheduler
    @ObservedObject var updateMonitor: UpdateMonitor
    @ObservedObject var overlayAvailability = RestOverlayAvailability()
    @ObservedObject var shortcuts = ShortcutController.shared
    let onOpenSettings: () -> Void
    let onOpenUpdate: (URL) -> Void
    let onQuit: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHoveringRotor = false

    private var settings: AppSettings {
        scheduler.settingsStore.settings
    }

    private var theme: RotorTheme {
        RotorTheme.cached(
            colorScheme: effectiveColorScheme,
            themeColor: settings.menuBarPopoverThemeColor,
            squareColorMode: settings.menuBarPopoverSquareColorMode
        )
    }

    private var effectiveColorScheme: ColorScheme {
        switch settings.menuBarPopoverAppearance {
        case .system:
            colorScheme
        case .light:
            .light
        case .dark:
            .dark
        }
    }

    private var progress: Double {
        let total = max(1, totalSeconds)
        return min(1, max(0, 1 - Double(scheduler.remainingSeconds) / Double(total)))
    }

    private var totalSeconds: Int {
        return switch scheduler.state {
        case .resting:
            Int(scheduler.settingsStore.currentCycleRules.shortBreakDuration)
        case .snoozing:
            Int(scheduler.settingsStore.settings.snoozeDuration)
        case .paused:
            max(Int(scheduler.settingsStore.currentCycleRules.workDuration), scheduler.remainingSeconds)
        case .working, .notifying, .idleRested:
            Int(scheduler.settingsStore.currentCycleRules.workDuration)
        }
    }

    private var phaseTitle: String {
        if scheduler.isDisplayMirroringPauseActive {
            return "Mirror"
        }
        return switch scheduler.state {
        case .working, .notifying: "Process"
        case .resting: "Rest"
        case .snoozing: "Snooze"
        case .paused: "Pause"
        case .idleRested: "Ready"
        }
    }

    private var percentText: String {
        "\(Int((progress * 100).rounded()))%"
    }

    private var fullWorkCycleText: String {
        let minutes = max(1, Int((scheduler.settingsStore.rules.workDuration / 60).rounded()))
        return L.tr("完整 \(minutes) 分钟工作周期")
    }

    private var nextStepTitle: String {
        switch scheduler.state {
        case .working, .notifying:
            L.tr("本轮结束后进入休息")
        case .resting:
            L.tr("休息结束后开始工作")
        case .snoozing:
            L.tr("稍后重新提醒休息")
        case .idleRested:
            L.tr("活动后重新开始工作")
        case .paused:
            ""
        }
    }

    private var nextStepDetail: String {
        Self.nextStepDetail(
            for: scheduler.state,
            currentCycleRules: scheduler.settingsStore.currentCycleRules,
            savedRules: scheduler.settingsStore.rules
        )
    }

    static func nextStepDetail(
        for state: BreakState,
        currentCycleRules: BreakRules,
        savedRules: BreakRules
    ) -> String {
        let duration: TimeInterval
        let label: String

        switch state {
        case .working, .notifying, .snoozing:
            duration = currentCycleRules.shortBreakDuration
            label = L.tr("休息")
        case .resting, .idleRested, .paused:
            duration = savedRules.workDuration
            label = L.tr("工作")
        }

        return "\(label) \(Self.formattedNextStepDuration(duration))"
    }

    static func formattedNextStepDuration(_ duration: TimeInterval) -> String {
        let totalSeconds = max(1, Int(duration))
        guard totalSeconds >= 60 else {
            return L.tr("\(totalSeconds) 秒")
        }

        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        guard seconds > 0 else {
            return L.tr("\(minutes) 分钟")
        }
        return L.tr("\(minutes) 分 \(seconds) 秒")
    }

    private var pauseContextAccessibilityLabel: String {
        if scheduler.isDisplayMirroringPauseActive {
            return L.tr("屏幕镜像中，休息提醒已暂停。当前工作计时停在 \(scheduler.formattedTime)。结束镜像后自动重新开始\(fullWorkCycleText)")
        }
        return scheduler.pauseStatusText ?? L.tr("Breather 已暂停")
    }

    private var squareAppearance: RotorSquareAppearance {
        theme.squareAppearance(for: settings.menuBarPopoverSquareStyle)
    }

    var body: some View {
        VStack(spacing: 0) {
            Color.clear
                .frame(height: 56)
                .accessibilityHidden(true)

            VStack(spacing: 0) {
                Color.clear
                    .frame(height: 26)
                    .accessibilityHidden(true)

                rotorButton

                Text(scheduler.formattedTime)
                    .font(.system(size: 40, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(theme.text)
                    .padding(.top, 12)

                progressBlock
                    .padding(.top, 18)

                if scheduler.isPaused {
                    pauseContextRegion
                } else {
                    nextStepContextRegion
                }
            }
            .padding(.horizontal, 26)

            actions
                .padding(.horizontal, 26)
                .padding(.bottom, 30)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(width: 320, height: 420)
        .overlay(alignment: .top) {
            header
                .accessibilitySortPriority(10)
        }
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(theme.surfaceGradient)

                Circle()
                    .fill(theme.backgroundGlow)
                    .frame(width: 230, height: 230)
                    .blur(radius: 34)
                    .offset(y: -34)

                Circle()
                    .fill(theme.lowerBackgroundGlow)
                    .frame(width: 280, height: 220)
                    .blur(radius: 42)
                    .offset(y: 128)

                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(theme.border, lineWidth: 1)
            }
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }

    private var header: some View {
        HStack {
            IconButton(systemName: "power", color: theme.muted, help: L.tr("退出 Breather"), action: onQuit)

            Spacer()

            HStack(spacing: 4) {
                if let update = updateMonitor.availableUpdate {
                    IconButton(
                        systemName: "arrow.down.circle.fill",
                        color: theme.accent,
                        help: L.tr("发现新版本 v\(update.version)，前往 GitHub 下载")
                    ) {
                        onOpenUpdate(update.releaseURL)
                    }
                }

                IconButton(systemName: "gearshape", color: theme.muted, help: L.tr("设置"), action: onOpenSettings)
            }
        }
        .padding(.horizontal, 26)
        .padding(.top, 24)
    }

    @ViewBuilder
    private var rotorButton: some View {
        if scheduler.isDisplayMirroringPauseActive {
            rotorContent
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(rotorAccessibilityLabel)
        } else {
            Button(action: scheduler.togglePause) {
                rotorContent
            }
            .buttonStyle(.plain)
            .focusable(false)
            .accessibilityLabel(rotorAccessibilityLabel)
            .accessibilityHint(activeKey(for: .pause) ?? "")
            .background(MenuBarHoverTracker { isHoveringRotor = $0 })
        }
    }

    private var rotorContent: some View {
        ZStack {
            RotatingMenuSquare(
                appearance: squareAppearance,
                isPaused: scheduler.isPaused,
                reduceMotion: reduceMotion
            )

            Image(systemName: rotorSystemImage)
                .font(.system(size: scheduler.isPaused ? 15 : 14, weight: .bold))
                .foregroundStyle(squareAppearance.glyph)
                .symbolRenderingMode(.monochrome)
                .opacity(scheduler.isPaused || isHoveringRotor ? 1 : 0)
        }
        .frame(width: 52, height: 52)
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var rotorSystemImage: String {
        if scheduler.isDisplayMirroringPauseActive {
            return "rectangle.on.rectangle"
        }
        return scheduler.isPaused ? "play.fill" : "pause.fill"
    }

    private var rotorAccessibilityLabel: String {
        if scheduler.isDisplayMirroringPauseActive {
            return L.tr("屏幕镜像中，结束镜像后自动重新开始完整工作周期")
        }
        return scheduler.isPaused ? L.tr("继续") : L.tr("暂停")
    }

    @ViewBuilder
    private var progressBlock: some View {
        VStack(spacing: 8) {
            HStack {
                Text(phaseTitle)
                    .foregroundStyle(theme.accent)

                Spacer()

                Text(percentText)
                    .foregroundStyle(theme.text)
            }
            .font(.system(size: 12, weight: .bold))
            .monospacedDigit()

            switch settings.menuBarPopoverProgressStyle {
            case .radix:
                RadixProgressBar(progress: progress, theme: theme)
            case .segments:
                SegmentedProgressBar(progress: progress, theme: theme)
            }
        }
        .frame(width: 216)
        .animation(.easeOut(duration: 0.35), value: progress)
    }

    @ViewBuilder
    private var actions: some View {
        if scheduler.isDisplayMirroringPauseActive {
            mirrorRecoveryPanel
        } else if scheduler.isUserPauseActive {
            HStack(spacing: 12) {
                PauseAutoResumeMenu(scheduler: scheduler, theme: theme)

                shortcutButton(L.tr("继续计时"), .pause, primary: true, perform: scheduler.continueUserPause)
            }
        } else {
            HStack(spacing: 12) {
                shortcutButton(L.tr("重置"), .restart, primary: false, perform: scheduler.resetWorkCycle)
                shortcutButton(L.tr("休息"), .rest, primary: true, perform: scheduler.startRestNow)
            }
        }
    }

    private func activeKey(for action: ShortcutAction) -> String? {
        guard shortcuts.recording == nil, !overlayAvailability.blocksShortcuts, scheduler.canPerformShortcut(action) else { return nil }
        return shortcuts.activeBinding(for: action)?.displayString
    }

    private func shortcutButton(_ title: String, _ action: ShortcutAction, primary: Bool,
                                perform: @escaping () -> Void) -> some View {
        RotorShortcutButton(title: title, key: activeKey(for: action), theme: theme, isPrimary: primary, perform: perform)
    }

    private var pauseContextCard: some View {
        HStack(alignment: .top, spacing: 11) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(theme.accent.opacity(0.18))

                Image(systemName: scheduler.isDisplayMirroringPauseActive ? "rectangle.on.rectangle.fill" : "pause.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(theme.accent)
            }
            .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: 3) {
                Text(scheduler.pauseContextTitle ?? L.tr("已暂停"))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(theme.text)

                if let detail = scheduler.pauseContextDetail {
                    Text(detail)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(theme.accent)
                }

                if let footnote = scheduler.pauseContextFootnote {
                    Text(footnote)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(theme.muted)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(width: 268, alignment: .leading)
        .background(theme.accent.opacity(0.09))
        .overlay {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(theme.accent.opacity(0.32), lineWidth: 1)
        }
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(pauseContextAccessibilityLabel)
    }

    private var pauseContextRegion: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 8)
            pauseContextCard
            Spacer(minLength: 8)
        }
        .frame(maxHeight: .infinity)
    }

    private var nextStepContextRegion: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 8)
            nextStepPanel
            Spacer(minLength: 8)
        }
        .frame(maxHeight: .infinity)
    }

    private var nextStepPanel: some View {
        ZStack(alignment: .top) {
            HStack(spacing: 10) {
                Image(systemName: "arrow.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(theme.accent.opacity(0.64))
                    .frame(width: 22)

                VStack(alignment: .leading, spacing: 4) {
                    Text(nextStepTitle)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(theme.text.opacity(0.72))
                    Text(nextStepDetail)
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(theme.muted)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .frame(width: 268, height: 52)
            .offset(y: 4)

            Rectangle()
                .fill(theme.accent.opacity(0.18))
                .frame(height: 1)
                .padding(.horizontal, 14)
        }
        .frame(width: 268, height: 52)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(nextStepTitle)，\(nextStepDetail)")
    }

    private var mirrorRecoveryPanel: some View {
        ZStack(alignment: .top) {
            HStack(spacing: 10) {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(theme.accent.opacity(0.64))

                VStack(alignment: .leading, spacing: 4) {
                    Text(L.tr("结束镜像后自动重新开始"))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(theme.text.opacity(0.72))
                    Text(fullWorkCycleText)
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(theme.muted)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .offset(y: 4)

            Rectangle()
                .fill(theme.accent.opacity(0.18))
                .frame(height: 1)
                .padding(.horizontal, 14)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 52)
        .accessibilityElement(children: .combine)
    }
}

// Only this leaf evaluates on animation frames. Appearance is resolved by the
// parent and pause/reduce-motion stop the schedule, while retaining the angle.
private struct RotatingMenuSquare: View {
    let appearance: RotorSquareAppearance
    let isPaused: Bool
    let reduceMotion: Bool
    @State private var frozenRotationDegrees = 18.0
    @State private var rotationAnchorDate = Date()

    private var shouldRotateSquare: Bool { !isPaused && !reduceMotion }
    private var squareRotationSpeed: Double { 360 / appearance.rotationDuration }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !shouldRotateSquare)) { timeline in
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(appearance.fill)
                .frame(width: 34, height: 34)
                .modifier(SquareShadowModifier(appearance: appearance))
                .opacity(isPaused ? appearance.pausedOpacity : 1)
                .rotationEffect(.degrees(rotationDegrees(at: timeline.date)))
        }
        .onAppear(perform: startSquareRotationIfNeeded)
        .onChange(of: shouldRotateSquare) { _, rotates in
            if rotates { startSquareRotationIfNeeded() }
            else { freezeSquareRotation() }
        }
    }

    private func startSquareRotationIfNeeded() {
        if shouldRotateSquare {
            rotationAnchorDate = Date().addingTimeInterval(-rotationOffsetSeconds(for: frozenRotationDegrees))
        }
    }

    private func freezeSquareRotation() {
        frozenRotationDegrees = activeRotationDegrees(at: Date())
    }

    private func rotationDegrees(at date: Date) -> Double {
        shouldRotateSquare ? activeRotationDegrees(at: date) : frozenRotationDegrees
    }

    private func activeRotationDegrees(at date: Date) -> Double {
        normalizedDegrees(18 + date.timeIntervalSince(rotationAnchorDate) * squareRotationSpeed)
    }

    private func rotationOffsetSeconds(for degrees: Double) -> TimeInterval {
        normalizedDegrees(degrees - 18) / squareRotationSpeed
    }

    private func normalizedDegrees(_ degrees: Double) -> Double {
        let value = degrees.truncatingRemainder(dividingBy: 360)
        return value >= 0 ? value : value + 360
    }
}

private struct SquareShadowModifier: ViewModifier {
    let appearance: RotorSquareAppearance

    func body(content: Content) -> some View {
        content
            .shadow(color: appearance.strongGlow, radius: appearance.strongGlowRadius, x: 0, y: 0)
            .shadow(color: appearance.softGlow, radius: appearance.softGlowRadius, x: 0, y: 0)
            .shadow(color: appearance.dropShadow, radius: appearance.dropShadowRadius, x: 0, y: appearance.dropShadowYOffset)
    }
}

private struct RotorSquareAppearance {
    let fill: LinearGradient
    let glyph: Color
    let strongGlow: Color
    let strongGlowRadius: CGFloat
    let softGlow: Color
    let softGlowRadius: CGFloat
    let dropShadow: Color
    let dropShadowRadius: CGFloat
    let dropShadowYOffset: CGFloat
    let pausedOpacity: Double
    let rotationDuration: TimeInterval
}

private struct RadixProgressBar: View {
    let progress: Double
    let theme: RotorTheme

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Capsule()
                    .fill(theme.progressTrack)

                Capsule()
                    .fill(theme.progressFill)
                    .frame(width: proxy.size.width)
                    .offset(x: -proxy.size.width + proxy.size.width * progress)
            }
            .clipShape(Capsule())
        }
        .frame(height: 8)
    }
}

private struct SegmentedProgressBar: View {
    let progress: Double
    let theme: RotorTheme

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                SegmentedStripe(color: theme.progressTrack)

                Rectangle()
                    .fill(theme.progressCompletedGap)
                    .frame(width: proxy.size.width * progress)

                SegmentedStripe(color: theme.accent)
                    .frame(width: proxy.size.width * progress)
            }
            .clipShape(Capsule())
        }
        .frame(height: 10)
    }
}

private struct SegmentedStripe: View {
    let color: Color

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: 6) {
                ForEach(0..<segmentCount(for: proxy.size.width), id: \.self) { _ in
                    Rectangle()
                        .fill(color)
                        .frame(width: 4)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }

    private func segmentCount(for width: CGFloat) -> Int {
        max(1, Int((width / 10).rounded(.up)) + 1)
    }
}

private struct IconButton: View {
    let systemName: String
    let color: Color
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 15, weight: .semibold))
                .symbolRenderingMode(.monochrome)
                .foregroundStyle(color)
                .frame(width: 32, height: 32)
                .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
    }
}

private struct PauseAutoResumeMenu: View {
    @ObservedObject var scheduler: BreakScheduler
    let theme: RotorTheme

    var body: some View {
        Menu {
            if let remainingSeconds = scheduler.pauseResumeRemainingSeconds {
                Button(L.tr("将在\(formattedDuration(remainingSeconds))后重新开始")) { }
                    .disabled(true)
                Divider()
            }

            ForEach(PauseResumeDurationOption.allCases) { option in
                Button(L.tr("\(option.title)后重新开始")) {
                    scheduler.beginPauseAutoResume(
                        until: Date().addingTimeInterval(option.duration)
                    )
                }
            }

            if scheduler.pauseResumeSession != nil {
                Divider()
                Button(L.tr("取消自动恢复")) {
                    scheduler.cancelPauseAutoResume()
                }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(theme.text.opacity(0.86))

                Text(labelTitle)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                    .foregroundStyle(theme.text.opacity(0.86))

                Spacer(minLength: 2)

                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(theme.muted)
            }
            .padding(.horizontal, 11)
            .frame(maxWidth: .infinity)
            .frame(height: 42)
            .background(theme.buttonBackground)
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(theme.buttonBorder, lineWidth: 1)
            }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .tint(theme.text.opacity(0.86))
        .frame(maxWidth: .infinity)
        .help(L.tr("设置自动恢复时间"))
        .accessibilityLabel(accessibilityLabel)
    }

    private var labelTitle: String {
        guard let remainingSeconds = scheduler.pauseResumeRemainingSeconds else {
            return L.tr("自动恢复")
        }
        return L.tr("自动恢复 \(compactDuration(remainingSeconds))")
    }

    private var accessibilityLabel: String {
        guard let remainingSeconds = scheduler.pauseResumeRemainingSeconds else {
            return L.tr("设置暂停后自动恢复时间")
        }
        return L.tr("已设置在\(formattedDuration(remainingSeconds))后自动恢复，可修改时间")
    }

    private func compactDuration(_ seconds: Int) -> String {
        let minutes = max(1, Int(ceil(Double(seconds) / 60.0)))
        if minutes >= 60, minutes.isMultiple(of: 60) {
            return "\(minutes / 60)h"
        }
        return "\(minutes)m"
    }

    private func formattedDuration(_ seconds: Int) -> String {
        let minutes = max(1, Int(ceil(Double(seconds) / 60.0)))
        if minutes >= 60, minutes.isMultiple(of: 60) {
            return L.tr("\(minutes / 60) 小时")
        }
        return L.tr("\(minutes) 分钟")
    }
}

private enum PauseResumeDurationOption: CaseIterable, Identifiable {
    case thirtyMinutes
    case oneHour
    case twoHours
    case fourHours

    var id: Self { self }

    var duration: TimeInterval {
        switch self {
        case .thirtyMinutes: 30 * 60
        case .oneHour: 60 * 60
        case .twoHours: 2 * 60 * 60
        case .fourHours: 4 * 60 * 60
        }
    }

    var title: String {
        switch self {
        case .thirtyMinutes: L.tr("30 分钟")
        case .oneHour: L.tr("1 小时")
        case .twoHours: L.tr("2 小时")
        case .fourHours: L.tr("4 小时")
        }
    }
}

private struct PopoverArrow: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let baseY = rect.maxY
        let tipY = rect.minY
        let midX = rect.midX
        let leftX = rect.minX
        let rightX = rect.maxX

        path.move(to: CGPoint(x: leftX, y: baseY))
        path.addCurve(
            to: CGPoint(x: midX, y: tipY),
            control1: CGPoint(x: leftX + rect.width * 0.30, y: baseY),
            control2: CGPoint(x: midX - rect.width * 0.16, y: tipY + 0.6)
        )
        path.addCurve(
            to: CGPoint(x: rightX, y: baseY),
            control1: CGPoint(x: midX + rect.width * 0.16, y: tipY + 0.6),
            control2: CGPoint(x: rightX - rect.width * 0.30, y: baseY)
        )
        path.closeSubpath()
        return path
    }
}

private struct PopoverArrowStroke: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let baseY = rect.maxY
        let tipY = rect.minY
        let midX = rect.midX
        let leftX = rect.minX
        let rightX = rect.maxX

        path.move(to: CGPoint(x: leftX, y: baseY))
        path.addCurve(
            to: CGPoint(x: midX, y: tipY),
            control1: CGPoint(x: leftX + rect.width * 0.30, y: baseY),
            control2: CGPoint(x: midX - rect.width * 0.16, y: tipY + 0.6)
        )
        path.addCurve(
            to: CGPoint(x: rightX, y: baseY),
            control1: CGPoint(x: midX + rect.width * 0.16, y: tipY + 0.6),
            control2: CGPoint(x: rightX - rect.width * 0.30, y: baseY)
        )
        return path
    }
}

/// Global shortcuts can show the panel while another application stays active.
private struct MenuBarHoverTracker: NSViewRepresentable {
    let onHover: (Bool) -> Void

    func makeNSView(context: Context) -> MenuBarHoverTrackingView {
        let view = MenuBarHoverTrackingView()
        view.onHover = onHover
        return view
    }

    func updateNSView(_ view: MenuBarHoverTrackingView, context: Context) {
        view.onHover = onHover
    }
}

final class MenuBarHoverTrackingView: NSView {
    var onHover: ((Bool) -> Void)?
    private var area: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        guard area == nil else { return }
        let area = NSTrackingArea(rect: .zero, options: [.activeAlways, .mouseEnteredAndExited, .mouseMoved, .inVisibleRect],
                                  owner: self, userInfo: nil)
        self.area = area
        addTrackingArea(area)
    }

    func synchronizePointer(at screenPoint: NSPoint) {
        guard let window else { return }
        let point = convert(window.convertPoint(fromScreen: screenPoint), from: nil)
        onHover?(bounds.contains(point))
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func mouseMoved(with event: NSEvent) { onHover?(true) }
    override func mouseEntered(with event: NSEvent) { onHover?(true) }
    override func mouseExited(with event: NSEvent) { onHover?(false) }
}

private struct RotorShortcutButton: View {
    let title: String
    let key: String?
    let theme: RotorTheme
    let isPrimary: Bool
    let perform: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: perform) {
            Text(verbatim: title)
        }
        .buttonStyle(RotorActionButtonStyle(
            theme: theme, isPrimary: isPrimary, title: title,
            visibleKey: isHovered ? key : nil
        ))
        .focusable(false)
        .background(MenuBarHoverTracker { isHovered = $0 })
        .accessibilityLabel(Text(verbatim: title))
        .accessibilityHint(Text(verbatim: key ?? ""))
    }
}

/// The button always centers its own title. The overlay checks whether the key
/// fits in the trailing half of the remaining space before drawing it.
struct MenuBarCornerHint: View {
    let title: String
    let key: String
    let ink: Color

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 2) {
                hint
                Text(verbatim: title).font(.system(size: 16, weight: .semibold))
                hint
            }
            .padding(.horizontal, 6)
            .fixedSize()
            .frame(maxHeight: .infinity, alignment: .bottom)
            .hidden()
            .overlay(alignment: .bottomTrailing) {
                hint.padding(.trailing, 6).padding(.bottom, 4)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)

            Color.clear.frame(width: 0, height: 0)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private var hint: some View {
        Text(verbatim: key)
            .font(.system(size: 9, weight: .regular))
            .foregroundStyle(ink)
            .fixedSize()
    }
}

private struct RotorActionButtonStyle: ButtonStyle {
    @Environment(\.colorSchemeContrast) private var contrast
    let theme: RotorTheme
    let isPrimary: Bool
    let title: String
    let visibleKey: String?

    private var hintColor: Color {
        if contrast == .increased { return isPrimary ? theme.increasedContrastPrimaryHint : theme.text }
        return isPrimary ? theme.primaryHint : theme.secondaryHint
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .frame(maxWidth: .infinity)
            .frame(height: 42)
            .foregroundStyle(isPrimary ? theme.primaryButtonText.opacity(0.94) : theme.text.opacity(0.82))
            .overlay {
                if let visibleKey {
                    MenuBarCornerHint(title: title, key: visibleKey,
                                      ink: hintColor)
                }
            }
            .background(isPrimary ? theme.accent : theme.buttonBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(isPrimary ? Color.clear : theme.buttonBorder, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}

private struct RotorTheme {
    private struct CacheKey: Hashable {
        let isDark: Bool
        let themeColor: MenuBarPopoverThemeColor
        let squareColorMode: MenuBarPopoverSquareColorMode
    }

    @MainActor private static var cache: [CacheKey: RotorTheme] = [:]

    @MainActor static func cached(
        colorScheme: ColorScheme,
        themeColor: MenuBarPopoverThemeColor,
        squareColorMode: MenuBarPopoverSquareColorMode
    ) -> RotorTheme {
        let key = CacheKey(isDark: colorScheme == .dark, themeColor: themeColor, squareColorMode: squareColorMode)
        if let theme = cache[key] { return theme }
        let theme = RotorTheme(colorScheme: colorScheme, themeColor: themeColor, squareColorMode: squareColorMode)
        cache[key] = theme
        return theme
    }

    let surfaceGradient: LinearGradient
    let chromeFill: Color
    let backgroundGlow: Color
    let lowerBackgroundGlow: Color
    let text: Color
    let muted: Color
    let border: Color
    let accent: Color
    let increasedContrastPrimaryHint: Color
    let primaryHint: Color
    let secondaryHint: Color
    let progressTrack: Color
    let progressCompletedGap: Color
    let progressFill: LinearGradient
    let breathingSquare: RotorSquareAppearance
    let blockSquare: RotorSquareAppearance
    let primaryButtonText: Color
    let buttonBackground: Color
    let buttonBorder: Color

    func squareAppearance(for style: MenuBarPopoverSquareStyle) -> RotorSquareAppearance {
        switch style {
        case .breathing:
            breathingSquare
        case .block:
            blockSquare
        }
    }

    init(
        colorScheme: ColorScheme,
        themeColor: MenuBarPopoverThemeColor,
        squareColorMode: MenuBarPopoverSquareColorMode
    ) {
        let isDark = colorScheme == .dark
        let palette = RotorPalette(themeColor: themeColor, isDark: isDark)
        let squarePalette = squareColorMode == .followTheme
            ? palette
            : RotorPalette(themeColor: .neutralCore, isDark: isDark)

        surfaceGradient = LinearGradient(
            colors: isDark
                ? [Color(hex: 0x171918), Color(hex: 0x101211)]
                : [Color.white, palette.surface],
            startPoint: .top,
            endPoint: .bottom
        )
        let chromeBase = isDark ? Color(hex: 0x171918) : Color(hex: 0xFEFFFE)
        chromeFill = chromeBase.mix(with: palette.accent, amount: isDark ? 0.018 : 0.008)
        backgroundGlow = palette.glow
        lowerBackgroundGlow = palette.glow.opacity(isDark ? 0.22 : 0.34)
        accent = palette.accent
        increasedContrastPrimaryHint = palette.increasedContrastShortcutInk
        primaryHint = palette.shortcutInk
        secondaryHint = Color(hex: isDark ? 0x717D79 : 0x868E8B)
        text = isDark ? Color(hex: 0xECEEED) : Color(hex: 0x1D2421)
        muted = isDark ? Color(hex: 0x717D79) : Color(hex: 0x65716B)
        border = isDark ? Color.white.opacity(0.12) : Color(hex: 0x8B9992).opacity(0.38)
        progressTrack = palette.line
        progressCompletedGap = palette.line
        progressFill = LinearGradient(
            colors: [palette.accent.mix(with: .white, amount: 0.28), palette.accent],
            startPoint: .leading,
            endPoint: .trailing
        )
        breathingSquare = RotorSquareAppearance.breathing(
            palette: palette,
            squarePalette: squarePalette,
            isNeutral: squareColorMode == .neutral,
            isDark: isDark
        )
        blockSquare = RotorSquareAppearance.block(
            squarePalette: squarePalette,
            isDark: isDark
        )
        primaryButtonText = palette.primaryButtonText
        buttonBackground = isDark ? Color(hex: 0x1A211E).opacity(0.86) : Color.white.opacity(0.72)
        buttonBorder = isDark ? Color(hex: 0x373B39) : Color(hex: 0x1D2421).opacity(0.14)
    }
}

struct RotorPalette {
    let increasedContrastShortcutInk: Color
    let shortcutInk: Color
    let themeColor: MenuBarPopoverThemeColor
    let accent: Color
    let line: Color
    let surface: Color
    let glow: Color
    let squareColors: [Color]
    let pauseGlyph: Color
    let primaryButtonText: Color

    init(themeColor: MenuBarPopoverThemeColor, isDark: Bool) {
        self.themeColor = themeColor

        switch (themeColor, isDark) {
        case (.jadeCore, false):
            shortcutInk = Color(hex: 0xC3E9D7) // Radix jade 5
            increasedContrastShortcutInk = Color(hex: 0x202020)
            accent = Color(hex: 0x29A383)
            line = accent.opacity(0.20)
            surface = Color(hex: 0xF1FAF6)
            glow = accent.opacity(0.16)
            squareColors = [Color(hex: 0x37D9AE), Color(hex: 0x128A6D)]
            pauseGlyph = .white
            primaryButtonText = .white
        case (.jadeCore, true):
            shortcutInk = Color(hex: 0x2A7E68) // Radix jadeDark 8
            increasedContrastShortcutInk = Color(hex: 0x484848)
            accent = Color(hex: 0x1FD8A4)
            line = accent.opacity(0.24)
            surface = Color(hex: 0x101211)
            glow = accent.opacity(0.20)
            squareColors = [Color(hex: 0x27B08B), Color(hex: 0x0B3B2C)]
            pauseGlyph = Color(hex: 0x101211)
            primaryButtonText = Color(hex: 0x050807)
        case (.jadeToken, false):
            shortcutInk = Color(hex: 0xC3E9D7) // Radix jade 5
            increasedContrastShortcutInk = Color(hex: 0x202020)
            accent = Color(hex: 0x29A383)
            line = accent.opacity(0.20)
            surface = Color(hex: 0xF1FAF6)
            glow = accent.opacity(0.16)
            squareColors = [Color(hex: 0x37D9AE), Color(hex: 0x128A6D)]
            pauseGlyph = .white
            primaryButtonText = .white
        case (.jadeToken, true):
            shortcutInk = Color(hex: 0xC3E9D7) // Radix jade 5
            increasedContrastShortcutInk = Color(hex: 0x202020)
            accent = Color(hex: 0x29A383)
            line = Color(hex: 0x1FD8A4).opacity(0.24)
            surface = Color(hex: 0x101211)
            glow = Color(hex: 0x1FD8A4).opacity(0.20)
            squareColors = [Color(hex: 0x27B08B), Color(hex: 0x0B3B2C)]
            pauseGlyph = Color(hex: 0x101211)
            primaryButtonText = .white
        case (.neutralCore, false):
            shortcutInk = Color(hex: 0x5F6563) // Radix sage 11
            increasedContrastShortcutInk = Color(hex: 0xBBBBBB)
            accent = Color(hex: 0x1D2421)
            line = accent.opacity(0.14)
            surface = Color(hex: 0xF4F8F6)
            glow = Color(hex: 0x29A383).opacity(0.08)
            squareColors = [Color(hex: 0x323A37), Color(hex: 0x141917)]
            pauseGlyph = .white
            primaryButtonText = .white
        case (.neutralCore, true):
            shortcutInk = Color(hex: 0x868E8B) // Radix sage 9
            increasedContrastShortcutInk = Color(hex: 0x646464)
            accent = Color(hex: 0xF8FAF9)
            line = accent.opacity(0.18)
            surface = Color(hex: 0x101211)
            glow = Color.white.opacity(0.10)
            squareColors = [Color(hex: 0xF8FAF9), Color(hex: 0x8C9994)]
            pauseGlyph = Color(hex: 0x101211)
            primaryButtonText = Color(hex: 0x101211)
        case (.tealGlass, false):
            shortcutInk = Color(hex: 0xE0F8F3) // Radix teal 3
            increasedContrastShortcutInk = Color(hex: 0x202020)
            accent = Color(hex: 0x12A594)
            line = accent.opacity(0.20)
            surface = Color(hex: 0xEFFAF7)
            glow = accent.opacity(0.15)
            squareColors = [Color(hex: 0x21C7B4), Color(hex: 0x008573)]
            pauseGlyph = .white
            primaryButtonText = .white
        case (.tealGlass, true):
            shortcutInk = Color(hex: 0x207E73) // Radix tealDark 8
            increasedContrastShortcutInk = Color(hex: 0x484848)
            accent = Color(hex: 0x0BD8B6)
            line = accent.opacity(0.22)
            surface = Color(hex: 0x101211)
            glow = accent.opacity(0.20)
            squareColors = [Color(hex: 0x0EB39E), Color(hex: 0x023B37)]
            pauseGlyph = Color(hex: 0x101211)
            primaryButtonText = Color(hex: 0x050807)
        case (.mintAir, false):
            shortcutInk = Color(hex: 0x7ECFBD) // Radix mint 7
            increasedContrastShortcutInk = Color(hex: 0xFCFCFC)
            accent = Color(hex: 0x027864)
            line = accent.opacity(0.18)
            surface = Color(hex: 0xEFFBF8)
            glow = Color(hex: 0x86EAD4).opacity(0.18)
            squareColors = [Color(hex: 0x86EAD4), Color(hex: 0x027864)]
            pauseGlyph = .white
            primaryButtonText = .white
        case (.mintAir, true):
            shortcutInk = Color(hex: 0x277F70) // Radix mintDark 8
            increasedContrastShortcutInk = Color(hex: 0x484848)
            accent = Color(hex: 0x58D5BA)
            line = accent.opacity(0.24)
            surface = Color(hex: 0x101211)
            glow = Color(hex: 0x86EAD4).opacity(0.20)
            squareColors = [Color(hex: 0xA8F5E5), Color(hex: 0x003A38)]
            pauseGlyph = Color(hex: 0x101211)
            primaryButtonText = Color(hex: 0x050807)
        case (.mistBlue, false):
            shortcutInk = Color(hex: 0xD5EFFF) // Radix blue 4
            increasedContrastShortcutInk = Color(hex: 0x202020)
            accent = Color(hex: 0x4D93C8)
            line = accent.opacity(0.20)
            surface = Color(hex: 0xF2F8FB)
            glow = accent.opacity(0.15)
            squareColors = [Color(hex: 0x7FC8E7), Color(hex: 0x3F7FAC)]
            pauseGlyph = .white
            primaryButtonText = .white
        case (.mistBlue, true):
            shortcutInk = Color(hex: 0x2870BD) // Radix blueDark 8
            increasedContrastShortcutInk = Color(hex: 0x484848)
            accent = Color(hex: 0x75C7F0)
            line = accent.opacity(0.22)
            surface = Color(hex: 0x101211)
            glow = accent.opacity(0.18)
            squareColors = [Color(hex: 0xA8EEFF), Color(hex: 0x113555)]
            pauseGlyph = Color(hex: 0x101211)
            primaryButtonText = Color(hex: 0x050807)
        case (.skyBreath, false):
            shortcutInk = Color(hex: 0xC2F3FF) // Radix skyDark 12
            increasedContrastShortcutInk = Color(hex: 0x202020)
            accent = Color(hex: 0x4D93C8)
            line = accent.opacity(0.20)
            surface = Color(hex: 0xF2F8FB)
            glow = accent.opacity(0.15)
            squareColors = [Color(hex: 0x7CE2FE), Color(hex: 0x3F7FAC)]
            pauseGlyph = .white
            primaryButtonText = .white
        case (.skyBreath, true):
            shortcutInk = Color(hex: 0x00749E) // Radix sky 11
            increasedContrastShortcutInk = Color(hex: 0x484848)
            accent = Color(hex: 0x75C7F0)
            line = accent.opacity(0.22)
            surface = Color(hex: 0x101211)
            glow = accent.opacity(0.18)
            squareColors = [Color(hex: 0xA8EEFF), Color(hex: 0x113555)]
            pauseGlyph = Color(hex: 0x101211)
            primaryButtonText = Color(hex: 0x050807)
        case (.lilacCalm, false):
            shortcutInk = Color(hex: 0xECD9FA) // Radix purpleDark 12
            increasedContrastShortcutInk = Color(hex: 0x111111)
            accent = Color(hex: 0x8B79C8)
            line = accent.opacity(0.20)
            surface = Color(hex: 0xF6F4FB)
            glow = accent.opacity(0.14)
            squareColors = [Color(hex: 0xB7A9E8), Color(hex: 0x7461B4)]
            pauseGlyph = .white
            primaryButtonText = .white
        case (.lilacCalm, true):
            shortcutInk = Color(hex: 0x8347B9) // Radix purple 10
            increasedContrastShortcutInk = Color(hex: 0x3A3A3A)
            accent = Color(hex: 0xB1A9FF)
            line = accent.opacity(0.22)
            surface = Color(hex: 0x101211)
            glow = accent.opacity(0.18)
            squareColors = [Color(hex: 0x6E6ADE), Color(hex: 0x262A65)]
            pauseGlyph = Color(hex: 0x101211)
            primaryButtonText = Color(hex: 0x050807)
        case (.irisDrift, false):
            shortcutInk = Color(hex: 0xB8BAF8) // Radix iris 7
            increasedContrastShortcutInk = Color(hex: 0xFCFCFC)
            accent = Color(hex: 0x5B5BD6)
            line = accent.opacity(0.18)
            surface = Color(hex: 0xF6F4FB)
            glow = accent.opacity(0.13)
            squareColors = [Color(hex: 0xB7A9E8), Color(hex: 0x7461B4)]
            pauseGlyph = .white
            primaryButtonText = .white
        case (.irisDrift, true):
            shortcutInk = Color(hex: 0x5753C6) // Radix iris 11
            increasedContrastShortcutInk = Color(hex: 0x3A3A3A)
            accent = Color(hex: 0xB1A9FF)
            line = accent.opacity(0.22)
            surface = Color(hex: 0x101211)
            glow = accent.opacity(0.18)
            squareColors = [Color(hex: 0x6E6ADE), Color(hex: 0x262A65)]
            pauseGlyph = Color(hex: 0x101211)
            primaryButtonText = Color(hex: 0x050807)
        case (.warmClay, false):
            shortcutInk = Color(hex: 0xEFE4DF) // Radix bronze 4
            increasedContrastShortcutInk = Color(hex: 0x202020)
            accent = Color(hex: 0xC7784D)
            line = accent.opacity(0.20)
            surface = Color(hex: 0xF9F3EF)
            glow = accent.opacity(0.14)
            squareColors = [Color(hex: 0xE1A071), Color(hex: 0xB85F3D)]
            pauseGlyph = .white
            primaryButtonText = .white
        case (.warmClay, true):
            shortcutInk = Color(hex: 0x493E3A) // Radix bronzeDark 6
            increasedContrastShortcutInk = Color(hex: 0x202020)
            accent = Color(hex: 0xC7784D)
            line = accent.opacity(0.22)
            surface = Color(hex: 0x101211)
            glow = accent.opacity(0.16)
            squareColors = [Color(hex: 0xE1A071), Color(hex: 0x4A1D0E)]
            pauseGlyph = Color(hex: 0x101211)
            primaryButtonText = Color(hex: 0x050807)
        case (.amberRest, false):
            shortcutInk = Color(hex: 0xFFBA18) // Radix amber 10
            increasedContrastShortcutInk = Color(hex: 0xFFFFFF)
            accent = Color(hex: 0xAB6400)
            line = accent.opacity(0.18)
            surface = Color(hex: 0xFFF7EE)
            glow = Color(hex: 0xFFC53D).opacity(0.14)
            squareColors = [Color(hex: 0xFFC53D), Color(hex: 0xB85F3D)]
            pauseGlyph = Color(hex: 0x1D2421)
            primaryButtonText = .white
        case (.amberRest, true):
            shortcutInk = Color(hex: 0xAB6400) // Radix amber 11
            increasedContrastShortcutInk = Color(hex: 0x484848)
            accent = Color(hex: 0xFFCA16)
            line = accent.opacity(0.20)
            surface = Color(hex: 0x101211)
            glow = accent.opacity(0.16)
            squareColors = [Color(hex: 0xFFD60A), Color(hex: 0x3F2700)]
            pauseGlyph = Color(hex: 0x101211)
            primaryButtonText = Color(hex: 0x101211)
        }
    }
}

private extension RotorSquareAppearance {
    static func breathing(
        palette: RotorPalette,
        squarePalette: RotorPalette,
        isNeutral: Bool,
        isDark: Bool
    ) -> RotorSquareAppearance {
        let fillColors: [Color]
        if isNeutral {
            fillColors = squarePalette.squareColors
        } else if isDark && squarePalette.themeColor == .warmClay {
            fillColors = [Color(hex: 0xD28455), Color(hex: 0x8A432A)]
        } else {
            fillColors = isDark
                ? [
                    squarePalette.accent.mix(with: .white, amount: 0.08),
                    squarePalette.accent.mix(with: .black, amount: 0.66)
                ]
                : [
                    squarePalette.accent.mix(with: .white, amount: 0.34),
                    squarePalette.accent.mix(with: .black, amount: 0.16)
                ]
        }

        let glowSource = isNeutral ? palette.accent : squarePalette.accent

        return RotorSquareAppearance(
            fill: LinearGradient(colors: fillColors, startPoint: .topLeading, endPoint: .bottomTrailing),
            glyph: squarePalette.pauseGlyph,
            strongGlow: glowSource.opacity(isDark ? 0.34 : 0.42),
            strongGlowRadius: 30,
            softGlow: glowSource.opacity(isDark ? 0.18 : 0.22),
            softGlowRadius: 72,
            dropShadow: Color.black.opacity(isDark ? 0.30 : 0.18),
            dropShadowRadius: 26,
            dropShadowYOffset: 12,
            pausedOpacity: 0.22,
            rotationDuration: 5.2
        )
    }

    static func block(
        squarePalette: RotorPalette,
        isDark: Bool
    ) -> RotorSquareAppearance {
        let fillColors: [Color]
        if isDark && squarePalette.themeColor == .warmClay {
            fillColors = [Color(hex: 0xD28455), Color(hex: 0xC87349)]
        } else {
            fillColors = isDark
                ? [
                    squarePalette.accent.mix(with: .white, amount: 0.22),
                    squarePalette.accent.mix(with: .black, amount: 0.34)
                ]
                : squarePalette.squareColors
        }

        return RotorSquareAppearance(
            fill: LinearGradient(colors: fillColors, startPoint: .topLeading, endPoint: .bottomTrailing),
            glyph: squarePalette.pauseGlyph,
            strongGlow: squarePalette.accent.opacity(isDark ? 0.12 : 0.10),
            strongGlowRadius: 14,
            softGlow: squarePalette.accent.opacity(isDark ? 0.06 : 0.06),
            softGlowRadius: 22,
            dropShadow: Color.black.opacity(isDark ? 0.18 : 0.12),
            dropShadowRadius: 16,
            dropShadowYOffset: 10,
            pausedOpacity: 0.28,
            rotationDuration: 5.2
        )
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xff) / 255,
            green: Double((hex >> 8) & 0xff) / 255,
            blue: Double(hex & 0xff) / 255
        )
    }

    func mix(with other: Color, amount: Double) -> Color {
        let left = NSColor(self).usingColorSpace(.sRGB)
        let right = NSColor(other).usingColorSpace(.sRGB)
        return Color(
            red: Double(left?.redComponent ?? 0) * (1 - amount) + Double(right?.redComponent ?? 0) * amount,
            green: Double(left?.greenComponent ?? 0) * (1 - amount) + Double(right?.greenComponent ?? 0) * amount,
            blue: Double(left?.blueComponent ?? 0) * (1 - amount) + Double(right?.blueComponent ?? 0) * amount
        )
    }
}
