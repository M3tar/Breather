import Foundation

enum BreakState: Equatable {
    case working
    case notifying
    case resting
    case snoozing
    case paused
    case idleRested
}

enum PauseReason: Hashable {
    case user
    case displayMirroring
    case computerUnavailable
}

@MainActor
final class BreakScheduler: ObservableObject {
    @Published private(set) var state: BreakState = .working
    @Published private(set) var remainingSeconds: Int
    @Published private(set) var statusText: String = L.tr("工作结束后，休息 30 秒")
    @Published private(set) var consecutiveMissedBreaks: Int = 0
    @Published private(set) var pauseReasons: Set<PauseReason> = []
    @Published private(set) var pauseResumeSession: PauseResumeSession?
    @Published private(set) var pauseResumeRemainingSeconds: Int?
    @Published private(set) var computerActivity = ComputerActivityState()

    let settingsStore: SettingsStore

    private(set) var restSessionID: UUID?
    var onResult: ((RestEvent) -> Void)?
    // A reminder presentation gets a new session ID. Its snooze round survives re-presentation.
    private var snoozeRound: (id: UUID, details: SnoozeRound)?
    var onSnoozeUpdate: ((RestEvent) -> Void)?
    var onSnoozeProgress: ((RestEvent) -> Void)?
    var onClockTick: ((Date) -> Void)?
    // Product candidate: the upper bound affects statistics only.
    private static let automaticStatisticsLimit: TimeInterval = 2 * 60 * 60
    private var idleRestStartedAt: Date?
    private var lastShortcutAt: Date?

    // A queued HID sample may still describe the previous period of inactivity.
    // This key press is a known input, so the current idle period starts no earlier.
    private var effectiveIdleSeconds: TimeInterval {
        let measured = idleMonitor.idleSeconds
        guard let lastShortcutAt else { return measured }
        return min(measured, max(0, now().timeIntervalSince(lastShortcutAt)))
    }

    var onRestStarted: (() -> Void)?
    var onRestEnded: (() -> Void)?
    var onRestBegan: (() -> Void)?
    var onRestFinished: (() -> Void)?
    var onDisplayMirroringPauseBegan: (() -> Void)?

    private let notificationService: any BreakNotificationSending
    private let idleMonitor: any IdleTimeProviding
    private let pauseResumeSessionStore: PauseResumeSessionStore
    private let now: () -> Date
    var onDiagnosticChange: ((String, DiagnosticSchedulerSnapshot) -> Void)?
    private var diagnosticTickCount: UInt64 = 0
    private var diagnosticLastTick: TimeInterval?
    private var diagnosticLastProgress: TimeInterval?

    var diagnosticSnapshot: DiagnosticSchedulerSnapshot {
        DiagnosticSchedulerSnapshot(state: String(describing: state), previousState: String(describing: previousStateBeforePause),
            pauseReasons: pauseReasons.map { String(describing: $0) }.sorted(), remainingSeconds: remainingSeconds,
            tickCount: diagnosticTickCount, lastTickUptime: diagnosticLastTick, lastProgressUptime: diagnosticLastProgress,
            countdownStartsAt: restCountdownStartsAt, activity: computerActivity)
    }

    private var timer: Timer?
    private var notificationSent = false
    private var previousStateBeforePause: BreakState = .working
    private var restCountdownStartsAt: Date?
    private var automaticRestStartedAt: Date?

    init(
        settingsStore: SettingsStore,
        notificationService: any BreakNotificationSending,
        idleMonitor: any IdleTimeProviding,
        pauseResumeSessionStore: PauseResumeSessionStore = PauseResumeSessionStore(),
        now: @escaping () -> Date = Date.init
    ) {
        self.settingsStore = settingsStore
        self.notificationService = notificationService
        self.idleMonitor = idleMonitor
        self.pauseResumeSessionStore = pauseResumeSessionStore
        self.now = now
        self.remainingSeconds = Int(settingsStore.currentCycleRules.workDuration)
        updateStatusText()
    }

    var isPaused: Bool {
        state == .paused
    }

    var isResting: Bool {
        state == .resting
    }

    var isUserPauseActive: Bool {
        pauseReasons.contains(.user)
    }

    var isDisplayMirroringPauseActive: Bool {
        pauseReasons.contains(.displayMirroring)
    }

    var isComputerUnavailable: Bool {
        pauseReasons.contains(.computerUnavailable)
    }

    private var computerPauseTitle: String {
        if computerActivity.isSleeping { return L.tr("电脑睡眠中") }
        if computerActivity.isLocked { return L.tr("已锁屏") }
        return L.tr("用户会话未激活")
    }

    var shouldShowRecoveryNudge: Bool {
        consecutiveMissedBreaks >= settingsStore.settings.recoveryNudgeThreshold
    }

    var menuBarTitle: String {
        if isDisplayMirroringPauseActive {
            return L.tr("镜像中")
        }

        if isUserPauseActive {
            if let pauseResumeRemainingSeconds {
                let minutes = max(1, Int(ceil(Double(pauseResumeRemainingSeconds) / 60.0)))
                return L.tr("暂停 \(minutes)m")
            }
            return L.tr("已暂停")
        }

        if isComputerUnavailable { return computerPauseTitle }

        guard settingsStore.settings.showCountdownInMenuBar else { return "Breather" }
        if settingsStore.settings.showSeconds {
            return formattedTime
        }
        let minutes = max(1, Int(ceil(Double(remainingSeconds) / 60.0)))
        return "\(minutes)m"
    }

    var formattedTime: String {
        let minutes = remainingSeconds / 60
        let seconds = remainingSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    var pauseStatusText: String? {
        if isDisplayMirroringPauseActive {
            return L.tr("屏幕镜像中，休息提醒已暂停")
        }
        if let pauseResumeRemainingSeconds, isUserPauseActive {
            return L.tr("已暂停，\(formattedDuration(pauseResumeRemainingSeconds))后重新开始")
        }
        if isUserPauseActive {
            return L.tr("已暂停，直到手动继续")
        }
        if isComputerUnavailable { return computerPauseTitle }
        return nil
    }

    var pauseContextTitle: String? {
        if isDisplayMirroringPauseActive {
            return L.tr("屏幕镜像中")
        }
        if isUserPauseActive {
            return L.tr("Breather 已暂停")
        }
        if isComputerUnavailable { return computerPauseTitle }
        return nil
    }

    var pauseContextDetail: String? {
        if isDisplayMirroringPauseActive {
            return L.tr("休息提醒已暂停")
        }
        if let pauseResumeRemainingSeconds, isUserPauseActive {
            return L.tr("\(formattedDuration(pauseResumeRemainingSeconds))后重新开始完整工作周期")
        }
        if isUserPauseActive {
            return L.tr("不会提醒休息，直到你手动继续")
        }
        if isComputerUnavailable {
            return settingsStore.currentAutomaticRestMode.isEnabled
                ? L.tr("返回后根据离开时长继续或重新计时")
                : L.tr("返回后继续原来的计时")
        }
        return nil
    }

    var pauseContextFootnote: String? {
        if isDisplayMirroringPauseActive {
            return L.tr("检测到 AirPlay 或有线屏幕镜像")
        }
        return nil
    }

    func start() {
        timer?.invalidate()
        _ = refreshPauseResumeSession()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
    }

    func restorePauseResumeSessionIfNeeded() {
        guard let session = pauseResumeSessionStore.load() else { return }
        guard !session.isExpired(at: now()) else {
            pauseResumeSessionStore.clear()
            return
        }

        pauseResumeSession = session
        updatePauseResumeRemainingSeconds(at: now())
        addPauseReason(.user)
    }

    func refreshPauseAfterWakeOrUnlock() {
        _ = refreshPauseResumeSession()
    }

    func beginPauseAutoResume(until resumesAt: Date) {
        let currentDate = now()
        guard resumesAt > currentDate else {
            cancelPauseAutoResume()
            return
        }

        if !isUserPauseActive {
            addPauseReason(.user)
        }

        let session = PauseResumeSession(startedAt: currentDate, resumesAt: resumesAt)
        pauseResumeSession = session
        pauseResumeSessionStore.save(session)
        updatePauseResumeRemainingSeconds(at: currentDate)
        updateStatusText()
    }

    func cancelPauseAutoResume() {
        pauseResumeSession = nil
        pauseResumeRemainingSeconds = nil
        pauseResumeSessionStore.clear()
        updateStatusText()
    }

    func continueUserPause() {
        guard isUserPauseActive else { return }

        cancelPauseAutoResume()
        pauseReasons.remove(.user)
        restoreStateAfterOrdinaryPauseIfPossible()
        updateStatusText()
    }

    func setDisplayMirroringActive(_ isActive: Bool) {
        if isActive {
            guard settingsStore.settings.autoPauseDuringDisplayMirroring else { return }
            addPauseReason(.displayMirroring)
        } else {
            removeDisplayMirroringPauseReason()
        }
    }

    func disableDisplayMirroringAutoPause() {
        setDisplayMirroringActive(false)
    }

    func setComputerActivity(_ activity: ComputerActivityState) {
        guard activity != computerActivity else { return }
        let previous = computerActivity
        let currentDate = now()
        computerActivity = activity

        if !previous.canCountAsRest, activity.canCountAsRest {
            let idle = effectiveIdleSeconds
            let canIncludeIdle = settingsStore.currentAutomaticRestMode.includesIdle
                && (state == .working || state == .notifying || state == .snoozing)
            automaticRestStartedAt = idleRestStartedAt ?? (canIncludeIdle ? currentDate.addingTimeInterval(-idle) : currentDate)
        }

        if !previous.isUnavailable, activity.isUnavailable {
            addPauseReason(.computerUnavailable)
        }

        if previous.canCountAsRest, !activity.canCountAsRest {
            if let startedAt = automaticRestStartedAt,
               settingsStore.currentAutomaticRestMode.isEnabled,
               currentDate.timeIntervalSince(startedAt) >= settingsStore.effectiveAutomaticRestThreshold {
                consecutiveMissedBreaks = 0
                if settingsStore.currentAutomaticRestMode.includesIdle, effectiveIdleSeconds >= 2 {
                    idleRestStartedAt = startedAt
                } else {
                    recordAutomaticRest(from: startedAt, returning: currentDate)
                    idleRestStartedAt = nil
                }
                prepareFreshWorkCycleAfterProtectedPause()
            }
            automaticRestStartedAt = nil
        }

        if previous.isUnavailable, !activity.isUnavailable {
            _ = refreshPauseResumeSession()
            pauseReasons.remove(.computerUnavailable)
            restoreStateAfterOrdinaryPauseIfPossible()
        }
        updateStatusText()
    }

    func canPerformShortcut(_ action: ShortcutAction) -> Bool {
        guard !isComputerUnavailable, !isDisplayMirroringPauseActive, !isResting else { return false }
        switch action {
        case .rest, .restart: return !isPaused
        case .pause: return !isPaused || isUserPauseActive
        case .popover: return true
        }
    }

    func performShortcut(_ action: ShortcutAction, togglePopover: () -> Void) {
        guard canPerformShortcut(action) else { return }
        // The pressed key itself is a return from recognized idle, even if the
        // system idle counter hasn't caught up with the Carbon callback yet.
        if idleRestStartedAt != nil {
            let idle = effectiveIdleSeconds
            settleIdleReturn(at: idle < 2 ? now().addingTimeInterval(-idle) : now())
        }
        lastShortcutAt = now()
        switch action {
        case .rest: startRestNow()
        case .pause: togglePause()
        case .restart: resetWorkCycle()
        case .popover: togglePopover()
        }
    }

    func togglePause() {
        guard !isDisplayMirroringPauseActive, !isComputerUnavailable else { return }

        if isUserPauseActive {
            continueUserPause()
        } else {
            addPauseReason(.user)
        }
        updateStatusText()
    }

    func resetWorkCycle() {
        endSnooze(.reset)
        idleRestStartedAt = nil
        restSessionID = nil
        let wasResting = state == .resting
        restCountdownStartsAt = nil

        settingsStore.activateSavedRulesForCurrentCycle()

        pauseResumeSession = nil
        pauseResumeRemainingSeconds = nil
        pauseResumeSessionStore.clear()

        if isDisplayMirroringPauseActive || isComputerUnavailable {
            pauseReasons.remove(.user)
            state = .paused
            remainingSeconds = Int(settingsStore.currentCycleRules.workDuration)
            previousStateBeforePause = .working
            notificationSent = false
            onRestEnded?()
            updateStatusText()
            return
        }

        pauseReasons.removeAll()
        state = .working
        previousStateBeforePause = .working
        remainingSeconds = Int(settingsStore.currentCycleRules.workDuration)
        notificationSent = false
        onRestEnded?()
        if wasResting {
            onRestFinished?()
        }
        updateStatusText()
    }

    func applyCurrentRulesToCurrentCycle() {
        settingsStore.activateSavedRulesForCurrentCycle()
        notificationSent = false
        idleRestStartedAt = nil
        if previousStateBeforePause == .idleRested { previousStateBeforePause = .working }
        if state == .idleRested || (state == .paused && previousStateBeforePause == .working) {
            endSnooze(.ended)
        }

        if isDisplayMirroringPauseActive || isComputerUnavailable {
            endSnooze(.ended)
            previousStateBeforePause = .working
            remainingSeconds = Int(settingsStore.currentCycleRules.workDuration)
            onRestEnded?()
            updateStatusText()
            return
        }

        switch state {
        case .resting:
            remainingSeconds = Int(settingsStore.currentCycleRules.shortBreakDuration)
            onRestStarted?()
        case .snoozing:
            remainingSeconds = Int(settingsStore.settings.snoozeDuration)
            onRestEnded?()
        case .paused:
            switch previousStateBeforePause {
            case .resting:
                remainingSeconds = Int(settingsStore.currentCycleRules.shortBreakDuration)
            case .snoozing:
                remainingSeconds = Int(settingsStore.settings.snoozeDuration)
            case .working, .notifying, .idleRested, .paused:
                remainingSeconds = Int(settingsStore.currentCycleRules.workDuration)
            }
        case .working, .notifying, .idleRested:
            state = .working
            remainingSeconds = Int(settingsStore.currentCycleRules.workDuration)
            onRestEnded?()
        }

        updateStatusText()
    }

    func startRestNow() {
        guard !isDisplayMirroringPauseActive, !isComputerUnavailable else { return }
        pauseReasons.remove(.user)
        pauseResumeSession = nil
        pauseResumeRemainingSeconds = nil
        pauseResumeSessionStore.clear()
        beginRest()
    }

    func skipBreak() {
        let settings = settingsStore.settings
        guard state == .resting, settings.allowSkip, !settings.strictMode else { return }
        settleReminder(.skipped)
    }

    func confirmRecentRest(_ sessionID: UUID) {
        guard state == .resting, restSessionID == sessionID,
              settingsStore.settings.allowSkip, !settingsStore.settings.strictMode else { return }
        settleReminder(.manual)
    }

    private func settleReminder(_ source: RestSource) {
        guard let id = restSessionID else { return }
        restSessionID = nil
        consecutiveMissedBreaks = source == .skipped ? consecutiveMissedBreaks + 1 : 0
        publishResult(source, id: id, at: now())
        resetWorkCycle()
    }

    private func settleIdleReturn(at end: Date) {
        guard let start = idleRestStartedAt else { return }
        idleRestStartedAt = nil
        recordAutomaticRest(from: start, returning: end)
        prepareFreshWorkCycleAfterProtectedPause()
    }

    private func recordAutomaticRest(from start: Date, returning end: Date) {
        if end.timeIntervalSince(start) < Self.automaticStatisticsLimit {
            publishResult(.automatic, id: UUID(), at: end)
        } else {
            endSnooze(.uncredited, at: end)
        }
    }

    private func publishResult(_ source: RestSource, id: UUID, at date: Date) {
        let round = snoozeRound
        snoozeRound = nil
        onResult?(RestEvent(id: round?.id ?? id, date: date, source: source, snooze: round?.details))
    }

    private func endSnooze(_ source: RestSource, at date: Date? = nil) {
        guard let round = snoozeRound else { return }
        snoozeRound = nil
        onSnoozeUpdate?(RestEvent(id: round.id, date: date ?? now(), source: source, snooze: round.details))
    }

    func endSession() { endSnooze(.ended) }

    private func emitSnooze(persist: Bool) {
        guard let round = snoozeRound, let last = round.details.clicks.last else { return }
        let overdueAt = round.details.overdueAt
        let event = RestEvent(id: round.id, date: overdueAt ?? last,
                              source: overdueAt == nil ? .pending : .overdue, snooze: round.details)
        if persist { onSnoozeUpdate?(event) }
        else { onSnoozeProgress?(event) }
    }

    func snoozeBreak() {
        let settings = settingsStore.settings
        guard state == .resting, !settings.strictMode else { return }
        guard let presentation = restSessionID else { return }
        if snoozeRound == nil {
            snoozeRound = (presentation, SnoozeRound(clicks: [], threshold: Int(settingsStore.currentCycleRules.workDuration)))
        }
        snoozeRound?.details.clicks.append(now())
        emitSnooze(persist: true)
        consecutiveMissedBreaks += 1
        restSessionID = nil
        state = .snoozing
        restCountdownStartsAt = nil
        remainingSeconds = Int(settings.snoozeDuration)
        notificationSent = true
        onRestEnded?()
        updateStatusText()
    }

    func tick() {
        onClockTick?(now())
        diagnosticTickCount &+= 1
        diagnosticLastTick = ProcessInfo.processInfo.systemUptime
        let beforeRemaining = remainingSeconds
        defer {
            if remainingSeconds < beforeRemaining { diagnosticLastProgress = ProcessInfo.processInfo.systemUptime }
        }
        if refreshPauseResumeSession() {
            return
        }
        if idleRestStartedAt != nil, !isComputerUnavailable {
            let idle = effectiveIdleSeconds
            if idle < 2 {
                settleIdleReturn(at: now().addingTimeInterval(-idle))
            }
            return
        }
        guard state != .paused else { return }

        if settingsStore.currentAutomaticRestMode.includesIdle,
           effectiveIdleSeconds >= settingsStore.effectiveAutomaticRestThreshold,
           state == .working || state == .notifying || state == .snoozing {
            idleRestStartedAt = now().addingTimeInterval(-effectiveIdleSeconds)
            state = .idleRested
            remainingSeconds = Int(settingsStore.currentCycleRules.workDuration)
            notificationSent = false
            consecutiveMissedBreaks = 0
            onRestEnded?()
            updateStatusText()
            return
        }

        if state == .resting, let restCountdownStartsAt {
            guard now() >= restCountdownStartsAt else {
                updateStatusText()
                return
            }
            self.restCountdownStartsAt = nil
        }

        if state == .snoozing, remainingSeconds > 0, let round = snoozeRound {
            snoozeRound?.details.elapsed += 1
            if round.details.elapsed == round.details.threshold {
                snoozeRound?.details.overdueAt = now()
                emitSnooze(persist: true)
            } else if round.details.overdueAt != nil {
                // Refresh the visible duration each tick, checkpoint at segment boundaries.
                emitSnooze(persist: remainingSeconds == 1)
            }
        }
        remainingSeconds = max(0, remainingSeconds - 1)

        if state == .working,
           settingsStore.currentCycleRules.preBreakNotificationEnabled,
           settingsStore.currentCycleRules.preBreakNotificationOffset > 0,
           !notificationSent,
           remainingSeconds <= Int(settingsStore.currentCycleRules.preBreakNotificationOffset) {
            state = .notifying
            notificationSent = true
            notificationService.sendPreBreakNotification(
                playSound: settingsStore.settings.notificationSoundEnabled,
                soundEffect: settingsStore.settings.notificationSoundEffect
            )
        }

        if remainingSeconds == 0 {
            switch state {
            case .working, .notifying:
                beginRest()
            case .resting:
                settleReminder(.countdown)
            case .snoozing:
                beginRest()
            case .paused, .idleRested:
                break
            }
        }

        updateStatusText()
    }

    private func addPauseReason(_ reason: PauseReason) {
        guard !pauseReasons.contains(reason) else {
            updateStatusText()
            return
        }

        if pauseReasons.isEmpty {
            previousStateBeforePause = state
        }

        pauseReasons.insert(reason)
        state = .paused
        onRestEnded?()

        if reason == .displayMirroring {
            onDisplayMirroringPauseBegan?()
        }
        updateStatusText()
    }

    private func removeDisplayMirroringPauseReason() {
        guard pauseReasons.contains(.displayMirroring) else { return }

        pauseReasons.remove(.displayMirroring)
        endSnooze(.mirroringEnded)
        prepareFreshWorkCycleAfterProtectedPause()
    }

    private func prepareFreshWorkCycleAfterProtectedPause() {
        restCountdownStartsAt = nil
        settingsStore.activateSavedRulesForCurrentCycle()
        remainingSeconds = Int(settingsStore.currentCycleRules.workDuration)
        notificationSent = false
        restSessionID = nil
        previousStateBeforePause = idleRestStartedAt == nil ? .working : .idleRested
        onRestEnded?()

        if pauseReasons.isEmpty {
            state = previousStateBeforePause
        } else {
            state = .paused
        }
        updateStatusText()
    }

    private func restoreStateAfterOrdinaryPauseIfPossible() {
        guard pauseReasons.isEmpty else {
            state = .paused
            return
        }

        state = previousStateBeforePause == .paused ? .working : previousStateBeforePause
        if state == .resting {
            onRestStarted?()
        }
    }

    @discardableResult
    private func refreshPauseResumeSession() -> Bool {
        guard let session = pauseResumeSession else { return false }
        let currentDate = now()

        if session.isExpired(at: currentDate) {
            pauseResumeSession = nil
            pauseResumeRemainingSeconds = nil
            pauseResumeSessionStore.clear()
            pauseReasons.remove(.user)
            endSnooze(.timedPauseEnded, at: session.resumesAt)
            prepareFreshWorkCycleAfterProtectedPause()
            return true
        }

        updatePauseResumeRemainingSeconds(at: currentDate)
        updateStatusText()
        return false
    }

    private func updatePauseResumeRemainingSeconds(at date: Date) {
        guard let resumesAt = pauseResumeSession?.resumesAt else {
            pauseResumeRemainingSeconds = nil
            return
        }

        pauseResumeRemainingSeconds = max(0, Int(ceil(resumesAt.timeIntervalSince(date))))
    }

    private func beginRest() {
        idleRestStartedAt = nil
        restSessionID = UUID()
        state = .resting
        restCountdownStartsAt = nil
        remainingSeconds = Int(settingsStore.currentCycleRules.shortBreakDuration)
        notificationSent = false
        updateStatusText()
        onRestStarted?()
        onRestBegan?()
    }

    func deferCurrentRestCountdown(by duration: TimeInterval) {
        guard state == .resting, duration > 0 else { return }
        restCountdownStartsAt = now().addingTimeInterval(duration)
    }

    private func updateStatusText(reason: String = #function) {
        defer { onDiagnosticChange?(reason, diagnosticSnapshot) }
        if let pauseStatusText {
            statusText = pauseStatusText
            return
        }

        switch state {
        case .working, .notifying:
            statusText = L.tr("工作结束后，休息 \(Int(settingsStore.currentCycleRules.shortBreakDuration)) 秒")
        case .resting:
            statusText = L.tr("请眺望远方")
        case .snoozing:
            statusText = L.tr("\(formattedSnoozeDuration(remainingSeconds))后补休")
        case .paused:
            statusText = L.tr("已暂停")
        case .idleRested:
            statusText = L.tr("已休息，重新开始")
        }
    }

    func refreshLocalizedStatusText() {
        updateStatusText()
    }

    private func formattedDuration(_ seconds: Int) -> String {
        if seconds >= 60 {
            let minutes = max(1, Int(ceil(Double(seconds) / 60.0)))
            return L.tr("\(minutes) 分钟")
        }
        return L.tr("\(max(1, seconds)) 秒")
    }

    private func formattedSnoozeDuration(_ seconds: Int) -> String {
        if seconds >= 60 {
            let minutes = max(1, Int(ceil(Double(seconds) / 60.0)))
            return L.tr("\(minutes) 分钟")
        }
        return L.tr("\(max(1, seconds)) 秒")
    }
}
