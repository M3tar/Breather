import Foundation
import Combine

@MainActor
final class RestOverlayAvailability: ObservableObject {
    @Published var isResting = false
    @Published private(set) var blocksShortcuts = false
    private var visibleSessions: Set<UUID> = []

    func presented(_ id: UUID) {
        visibleSessions.insert(id)
        blocksShortcuts = true
    }

    func closed(_ id: UUID) {
        visibleSessions.remove(id)
        blocksShortcuts = !visibleSessions.isEmpty
    }
}

/// One presentation, shared by every display. Real remaining time is supplied only
/// by the scheduler; this object never advances a real break on its own.
@MainActor
final class RestOverlaySession: ObservableObject {
    enum Kind { case rest, preview }

    let id = UUID()
    let kind: Kind
    let contentMode: RestOverlayContentMode
    let curtainPalette: CurtainPalette
    let cloudTrainPlaybackSpeed: CloudTrainPlaybackSpeed
    let cloudTrainForegroundSpeed: CloudTrainForegroundSpeed
    let background: RestOverlayBackground
    let translucent: Bool
    let showsLockButton: Bool
    let fadeAnimation: Bool
    let rainAmbienceEnabled: Bool
    let copy: RestOverlayCopy
    let totalSeconds: Int
    let scene: DinosaurSceneModel
    private let previewCountdownDelay: TimeInterval

    @Published private(set) var remainingSeconds: Int
    @Published private(set) var isDismissing = false
    @Published private(set) var isAnimationPaused = false

    private let uptime: () -> TimeInterval
    private var anchor: TimeInterval
    private var accumulated: TimeInterval = 0

    init(
        kind: Kind, settings: AppSettings, totalSeconds: Int,
        remainingSeconds: Int? = nil, showsRecoveryNudge: Bool = false,
        seed: UInt64 = UInt64.random(in: 0...UInt64.max),
        countdownDelay: TimeInterval? = nil,
        uptime: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }
    ) {
        self.kind = kind
        contentMode = settings.restOverlayContentMode
        curtainPalette = settings.curtainPalette
        cloudTrainPlaybackSpeed = settings.cloudTrainPlaybackSpeed
        cloudTrainForegroundSpeed = settings.cloudTrainForegroundSpeed
        background = contentMode == .classic ? settings.restOverlayBackground : .solid
        translucent = contentMode == .classic && settings.restOverlayTranslucentBackground
        showsLockButton = kind == .rest && settings.showRestLockButton
        fadeAnimation = settings.restOverlayFadeAnimation
        rainAmbienceEnabled = settings.rainAmbienceEnabled
        copy = RestOverlayCopy(settings: settings, showsRecoveryNudge: showsRecoveryNudge)
        self.totalSeconds = max(1, totalSeconds)
        self.remainingSeconds = max(0, remainingSeconds ?? totalSeconds)
        previewCountdownDelay = countdownDelay ?? (
            contentMode == .curtain && fadeAnimation ? CurtainTiming.closingDuration : 0
        )
        scene = DinosaurSceneModel(seed: seed)
        self.uptime = uptime
        anchor = uptime()
    }

    var formattedTime: String {
        String(format: "%02d:%02d", remainingSeconds / 60, remainingSeconds % 60)
    }

    var progress: Double {
        min(1, max(0, 1 - Double(remainingSeconds) / Double(totalSeconds)))
    }

    var animationElapsed: TimeInterval {
        accumulated + (isAnimationPaused ? 0 : max(0, uptime() - anchor))
    }

    func updateRemaining(_ seconds: Int) {
        guard !isDismissing else { return }
        let value = max(0, min(totalSeconds, seconds))
        if value != remainingSeconds { remainingSeconds = value }
    }

    func updatePreview() {
        guard kind == .preview else { return }
        let countdownElapsed = max(0, animationElapsed - previewCountdownDelay)
        updateRemaining(Int(ceil(max(0, Double(totalSeconds) - countdownElapsed))))
    }

    func setAnimationPaused(_ paused: Bool) {
        guard paused != isAnimationPaused, !isDismissing else { return }
        if paused {
            accumulated = animationElapsed
        } else {
            anchor = uptime()
        }
        isAnimationPaused = paused
    }

    func beginDismissal() {
        guard !isDismissing else { return }
        setAnimationPaused(true)
        isDismissing = true
    }
}

struct RestOverlayCopy {
    private let promptChoice: RestOverlayPrompt?
    private let subtitleChoice: RestOverlaySubtitle?
    private let showsRecoveryNudge: Bool

    var prompt: String? { promptChoice?.title }
    var subtitle: String? {
        showsRecoveryNudge
            ? L.tr("最近几次休息都被延后或跳过了，这次先把短休完成吧。")
            : subtitleChoice?.title
    }

    init(settings: AppSettings, showsRecoveryNudge: Bool = false) {
        promptChoice = switch settings.restOverlayPrompt {
        case .random: RestOverlayPrompt.fixedCases.randomElement()
        case .none: nil
        default: settings.restOverlayPrompt
        }
        subtitleChoice = switch settings.restOverlaySubtitle {
        case .random: RestOverlaySubtitle.fixedCases.randomElement()
        case .none: nil
        default: settings.restOverlaySubtitle
        }
        self.showsRecoveryNudge = showsRecoveryNudge
    }
}
