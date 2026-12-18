import Foundation

enum RuleChangeEffect: String, Codable, CaseIterable, Identifiable {
    case nextCycle
    case immediate

    var id: String { rawValue }

    var title: String {
        switch self {
        case .nextCycle: L.tr("下个周期")
        case .immediate: L.tr("立即应用")
        }
    }
}

enum AppearancePreference: String, Codable, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: L.tr("跟随系统", context: "appearance")
        case .light: L.tr("浅色")
        case .dark: L.tr("深色")
        }
    }
}

enum MenuBarPopoverThemeColor: String, Codable, CaseIterable, Identifiable {
    case jadeCore
    case jadeToken
    case tealGlass
    case mintAir
    case mistBlue
    case skyBreath
    case lilacCalm
    case irisDrift
    case amberRest
    case warmClay
    case neutralCore

    var id: String { rawValue }

    var title: String {
        switch self {
        case .jadeCore: "Jade Core"
        case .jadeToken: "Jade Token"
        case .neutralCore: "Neutral Core"
        case .tealGlass: "Teal Glass"
        case .mintAir: "Mint Air"
        case .mistBlue: "Mist Blue"
        case .skyBreath: "Sky Breath"
        case .lilacCalm: "Lilac Calm"
        case .irisDrift: "Iris Drift"
        case .warmClay: "Warm Clay"
        case .amberRest: "Amber Rest"
        }
    }
}

enum MenuBarPopoverProgressStyle: String, Codable, CaseIterable, Identifiable {
    case radix
    case segments

    var id: String { rawValue }

    var title: String {
        switch self {
        case .radix: L.tr("滑动刻度")
        case .segments: L.tr("Segments 分段")
        }
    }
}

enum MenuBarPopoverSquareStyle: String, Codable, CaseIterable, Identifiable {
    case breathing
    case block

    var id: String { rawValue }

    var title: String {
        switch self {
        case .breathing: "Breathing"
        case .block: "Block"
        }
    }
}

enum MenuBarPopoverSquareColorMode: String, Codable, CaseIterable, Identifiable {
    case followTheme
    case neutral

    var id: String { rawValue }

    var title: String {
        switch self {
        case .followTheme: L.tr("跟随主题色")
        case .neutral: L.tr("中性色")
        }
    }
}

enum MenuBarPopoverAppearance: String, Codable, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: L.tr("跟随系统", context: "appearance")
        case .light: L.tr("浅色")
        case .dark: L.tr("深色")
        }
    }
}

enum MenuBarIcon: String, Codable, CaseIterable, Identifiable {
    case breather01
    case breather02
    case breather03
    case breather04
    case breather05
    case breather06
    case breather07
    case breather08
    case breather09

    var id: String { rawValue }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let rawValue = try container.decode(String.self)
        if let icon = MenuBarIcon(rawValue: rawValue) {
            self = icon
            return
        }

        switch rawValue {
        case "breather10":
            self = .breather05
        case "breather11":
            self = .breather06
        case "breather13":
            self = .breather07
        case "breather15":
            self = .breather08
        case "breather16":
            self = .breather09
        default:
            self = .breather01
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }

    var title: String {
        switch self {
        case .breather01: "Breather 01"
        case .breather02: "Breather 02"
        case .breather03: "Breather 03"
        case .breather04: "Breather 04"
        case .breather05: "Breather 05"
        case .breather06: "Breather 06"
        case .breather07: "Breather 07"
        case .breather08: "Breather 08"
        case .breather09: "Breather 09"
        }
    }

    var assetName: String {
        switch self {
        case .breather01: "breather-menubar-01"
        case .breather02: "breather-menubar-02"
        case .breather03: "breather-menubar-03"
        case .breather04: "breather-menubar-04"
        case .breather05: "breather-menubar-05"
        case .breather06: "breather-menubar-06"
        case .breather07: "breather-menubar-07"
        case .breather08: "breather-menubar-08"
        case .breather09: "breather-menubar-09"
        }
    }
}

enum RestOverlayPrompt: String, Codable, CaseIterable, Identifiable {
    case lookFar
    case breathe
    case blink
    case stretch
    case standUp
    case random
    case none

    var id: String { rawValue }

    static var fixedCases: [RestOverlayPrompt] {
        [.lookFar, .breathe, .blink, .stretch, .standUp]
    }

    var title: String {
        switch self {
        case .lookFar: L.tr("请眺望远方")
        case .breathe: L.tr("慢慢呼吸")
        case .blink: L.tr("放松眼睛")
        case .stretch: L.tr("伸展一下")
        case .standUp: L.tr("站起来走走")
        case .random: L.tr("随机")
        case .none: L.tr("无")
        }
    }

    var resolvedTitle: String? {
        switch self {
        case .random:
            RestOverlayPrompt.fixedCases.randomElement()?.title
        case .none:
            nil
        default:
            title
        }
    }
}

enum RestOverlaySubtitle: String, Codable, CaseIterable, Identifiable {
    case takeBreath
    case softenShoulders
    case restEyes
    case leaveScreen
    case shortPause
    case random
    case none

    var id: String { rawValue }

    static var fixedCases: [RestOverlaySubtitle] {
        [.takeBreath, .softenShoulders, .restEyes, .leaveScreen, .shortPause]
    }

    var title: String {
        switch self {
        case .takeBreath: L.tr("到点了，喘口气。")
        case .softenShoulders: L.tr("放松肩颈，慢一点。")
        case .restEyes: L.tr("让眼睛离开屏幕一会儿。")
        case .leaveScreen: L.tr("离开屏幕，给自己一点空白。")
        case .shortPause: L.tr("暂停一下，再继续。")
        case .random: L.tr("随机")
        case .none: L.tr("无")
        }
    }

    var resolvedTitle: String? {
        switch self {
        case .random:
            RestOverlaySubtitle.fixedCases.randomElement()?.title
        case .none:
            nil
        default:
            title
        }
    }
}

enum RestOverlayBackground: String, Codable, CaseIterable, Identifiable {
    case solid
    case linen
    case moon
    case sun

    var id: String { rawValue }

    var title: String {
        switch self {
        case .solid: L.tr("纯色")
        case .linen: L.tr("亚麻米色")
        case .moon: L.tr("月亮")
        case .sun: L.tr("太阳")
        }
    }

    var imageName: String? {
        switch self {
        case .solid, .linen: nil
        case .moon: "rest-background-moon"
        case .sun: "rest-background-sun"
        }
    }
}

enum RestSoundEffect: String, Codable, CaseIterable, Identifiable {
    case stardewFishHook = "stardew-fish-hook"
    case stardewAchievement = "stardew-achievement"
    case stardewSpecialItem = "stardew-special-item"
    case stardewGiveGift = "stardew-give-gift"
    case stardewHorseFlute = "stardew-horse-flute"
    case stardewMineral = "stardew-mineral"
    case stardewNewRecord = "stardew-new-record"
    case stardewReward = "stardew-reward"
    case boop
    case breeze
    case bubble
    case codexNotification = "codex-notification"
    case crystal
    case funky
    case heroine
    case jump
    case mezzo
    case pebble
    case pluck
    case pong
    case sonar
    case sonumi
    case submerge
    case glass
    case ping
    case pop
    case tink
    case hero
    case purr
    case basso
    case blow
    case bottle
    case frog
    case funk
    case morse
    case sosumi
    case submarine
    case random
    case none

    var id: String { rawValue }

    static var fixedCases: [RestSoundEffect] {
        [
            .stardewFishHook,
            .stardewAchievement,
            .stardewSpecialItem,
            .stardewGiveGift,
            .stardewHorseFlute,
            .stardewMineral,
            .stardewNewRecord,
            .stardewReward,
            .glass,
            .ping,
            .pop,
            .tink,
            .hero,
            .purr,
            .basso,
            .blow,
            .bottle,
            .frog,
            .funk,
            .morse,
            .sosumi,
            .submarine
        ]
    }

    static var selectableCases: [RestSoundEffect] {
        fixedCases + [.random, .none]
    }

    func selection(isEnabled: Bool) -> Self {
        isEnabled && Self.selectableCases.contains(self) ? self : .none
    }

    var title: String {
        switch self {
        case .stardewFishHook: L.tr("鱼上钩")
        case .stardewAchievement: L.tr("成就")
        case .stardewSpecialItem: L.tr("特殊物品")
        case .stardewGiveGift: L.tr("给礼物")
        case .stardewHorseFlute: L.tr("马笛")
        case .stardewMineral: L.tr("发现矿物")
        case .stardewNewRecord: L.tr("新纪录")
        case .stardewReward: L.tr("奖励")
        case .boop: "Boop"
        case .breeze: "Breeze"
        case .bubble: "Bubble"
        case .codexNotification: "codex-notification"
        case .crystal: "Crystal"
        case .funky: "Funky"
        case .heroine: "Heroine"
        case .jump: "Jump"
        case .mezzo: "Mezzo"
        case .pebble: "Pebble"
        case .pluck: "Pluck"
        case .pong: "Pong"
        case .sonar: "Sonar"
        case .sonumi: "Sonumi"
        case .submerge: "Submerge"
        case .glass: L.tr("放松")
        case .ping: L.tr("清脆")
        case .pop: L.tr("弹出")
        case .tink: L.tr("轻响")
        case .hero: L.tr("明亮")
        case .purr: L.tr("柔和")
        case .basso: L.tr("低沉")
        case .blow: L.tr("轻吹")
        case .bottle: L.tr("瓶音")
        case .frog: L.tr("短促")
        case .funk: L.tr("活泼")
        case .morse: L.tr("电报码")
        case .sosumi: L.tr("经典")
        case .submarine: L.tr("下潜")
        case .random: L.tr("随机")
        case .none: L.tr("无")
        }
    }

    var systemSoundName: String? {
        switch self {
        case .stardewFishHook,
             .stardewAchievement,
             .stardewSpecialItem,
             .stardewGiveGift,
             .stardewHorseFlute,
             .stardewMineral,
             .stardewNewRecord,
             .stardewReward:
            nil
        case .boop: "Boop"
        case .breeze: "Breeze"
        case .bubble: "Bubble"
        case .codexNotification: "codex-notification"
        case .crystal: "Crystal"
        case .funky: "Funky"
        case .heroine: "Heroine"
        case .jump: "Jump"
        case .mezzo: "Mezzo"
        case .pebble: "Pebble"
        case .pluck: "Pluck"
        case .pong: "Pong"
        case .sonar: "Sonar"
        case .sonumi: "Sonumi"
        case .submerge: "Submerge"
        case .glass: "Glass"
        case .ping: "Ping"
        case .pop: "Pop"
        case .tink: "Tink"
        case .hero: "Hero"
        case .purr: "Purr"
        case .basso: "Basso"
        case .blow: "Blow"
        case .bottle: "Bottle"
        case .frog: "Frog"
        case .funk: "Funk"
        case .morse: "Morse"
        case .sosumi: "Sosumi"
        case .submarine: "Submarine"
        case .random: RestSoundEffect.fixedCases.randomElement()?.systemSoundName
        case .none: nil
        }
    }

    var bundledSoundFileName: String? {
        switch self {
        case .stardewFishHook,
             .stardewAchievement,
             .stardewSpecialItem,
             .stardewGiveGift,
             .stardewHorseFlute,
             .stardewMineral,
             .stardewNewRecord,
             .stardewReward:
            "\(rawValue).mp3"
        case .random:
            RestSoundEffect.fixedCases.randomElement()?.bundledSoundFileName
        default:
            nil
        }
    }

    var bundledNotificationSoundFileName: String? {
        switch self {
        case .stardewFishHook,
             .stardewAchievement,
             .stardewSpecialItem,
             .stardewGiveGift,
             .stardewHorseFlute,
             .stardewMineral,
             .stardewNewRecord,
             .stardewReward:
            "\(rawValue).wav"
        case .random:
            RestSoundEffect.fixedCases.randomElement()?.bundledNotificationSoundFileName
        default:
            nil
        }
    }
}

enum RestOverlayContentMode: String, Codable, CaseIterable, Identifiable {
    case classic
    case dinosaur
    case curtain
    case moonlight
    case windowLeaves
    case sunny
    case rainy
    case snowy
    case cloudTrain

    var id: String { rawValue }
    var title: String {
        switch self {
        case .classic: L.tr("此刻留白")
        case .dinosaur: L.tr("像素漫游")
        case .curtain: L.tr("幕间休息")
        case .moonlight: L.tr("月夜静栖")
        case .windowLeaves: L.tr("窗边叶影")
        case .sunny: L.tr("晴日叶舞")
        case .rainy: L.tr("窗前听雨")
        case .snowy: L.tr("雪落无声")
        case .cloudTrain: L.tr("云海列车")
        }
    }

    var summary: String {
        let text = switch self {
        case .classic: L.tr("把忙碌轻轻放下，让这一刻只属于你")
        case .dinosaur: L.tr("小小的脚步，走过一段不赶路的时光")
        case .curtain: L.tr("合上工作，休息片刻；再拉开帷幕继续")
        case .moonlight: L.tr("月光与星点，让夜色慢下来")
        case .windowLeaves: L.tr("让日光与枝叶投影陪你停一会儿")
        case .sunny: L.tr("金色日光里，看叶片轻轻落下")
        case .rainy: L.tr("看雨滴沿窗缓缓滑落，听一会儿雨")
        case .snowy: L.tr("看雪花缓缓落下，留一点安静")
        case .cloudTrain: L.tr("乘着小火车，慢慢驶过晚霞与云海")
        }
        // Card descriptions share sentence punctuation across all three languages.
        if text.hasSuffix(".") || text.hasSuffix("。") { return text }
        return text + (AppLanguage.effective == .english ? "." : "。")
    }

    init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer().decode(String.self)
        self = Self(rawValue: value) ?? .classic
    }
}

enum CurtainPalette: String, Codable, CaseIterable, Identifiable {
    case smokedJade
    case warmLinen
    case mistBlue
    case blackCherry

    var id: String { rawValue }

    var title: String {
        switch self {
        case .smokedJade: L.tr("烟熏玉石")
        case .warmLinen: L.tr("暖石燕麦")
        case .mistBlue: L.tr("雾霾蓝灰")
        case .blackCherry: L.tr("黑樱桃红")
        }
    }
}

enum CloudTrainPlaybackSpeed: String, Codable, CaseIterable, Identifiable {
    case half, threeQuarters, normal

    var id: String { rawValue }

    var multiplier: Double {
        switch self {
        case .half: 0.5
        case .threeQuarters: 0.75
        case .normal: 1
        }
    }

    var title: String {
        switch self {
        case .half: "0.5×"
        case .threeQuarters: "0.75×"
        case .normal: "1×"
        }
    }
}

enum CloudTrainForegroundSpeed: String, Codable, CaseIterable, Identifiable {
    case half, threeQuarters, normal

    var id: String { rawValue }

    var multiplier: Double {
        switch self {
        case .half: 0.5
        case .threeQuarters: 0.75
        case .normal: 1
        }
    }

    var title: String {
        switch self {
        case .half: "0.5×"
        case .threeQuarters: "0.75×"
        case .normal: "1×"
        }
    }
}

struct AppSettings: Codable, Equatable {
    var appearancePreference: AppearancePreference = .system
    var showMenuBarIcon: Bool = true
    var menuBarIcon: MenuBarIcon = .breather01
    var menuBarPopoverThemeColor: MenuBarPopoverThemeColor = .jadeToken
    var menuBarPopoverProgressStyle: MenuBarPopoverProgressStyle = .segments
    var menuBarPopoverSquareStyle: MenuBarPopoverSquareStyle = .breathing
    var menuBarPopoverSquareColorMode: MenuBarPopoverSquareColorMode = .followTheme
    var menuBarPopoverAppearance: MenuBarPopoverAppearance = .system
    var showCountdownInMenuBar: Bool = true
    var showSeconds: Bool = true
    var ruleChangeEffect: RuleChangeEffect = .nextCycle
    var playSound: Bool = true
    var notificationSoundEnabled: Bool = true
    var notificationSoundEffect: RestSoundEffect = .stardewAchievement
    var allowSkip: Bool = true
    var allowEscToSkip: Bool = true
    var snoozeDuration: TimeInterval = 3 * 60
    var showRestLockButton = true
    var recoveryNudgeThreshold: Int = 2
    var strictMode: Bool = false
    var autoPauseDuringDisplayMirroring: Bool = true
    var automaticRestMode: AutomaticRestMode = .lockOrSleep
    var restOverlayPrompt: RestOverlayPrompt = .lookFar
    var restOverlayContentMode: RestOverlayContentMode = .classic
    var curtainPalette: CurtainPalette = .smokedJade
    var cloudTrainPlaybackSpeed: CloudTrainPlaybackSpeed = .half
    var cloudTrainForegroundSpeed: CloudTrainForegroundSpeed = .threeQuarters
    var restOverlaySubtitle: RestOverlaySubtitle = .random
    var restOverlayBackground: RestOverlayBackground = .sun
    var restOverlayFadeAnimation: Bool = true
    var restOverlayTranslucentBackground: Bool = false
    var rainAmbienceEnabled: Bool = true
    var playRestStartSound: Bool = true
    var playRestEndSound: Bool = true
    var restStartSoundEffect: RestSoundEffect = .stardewNewRecord
    var restEndSoundEffect: RestSoundEffect = .stardewHorseFlute
    var automaticRestThreshold: TimeInterval = 5 * 60

    init() {}

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let legacyContainer = try decoder.container(keyedBy: LegacyCodingKeys.self)
        appearancePreference = try container.decodeIfPresent(AppearancePreference.self, forKey: .appearancePreference) ?? .system
        showMenuBarIcon = try container.decodeIfPresent(Bool.self, forKey: .showMenuBarIcon) ?? true
        menuBarIcon = try container.decodeIfPresent(MenuBarIcon.self, forKey: .menuBarIcon) ?? .breather01
        menuBarPopoverThemeColor = try container.decodeIfPresent(MenuBarPopoverThemeColor.self, forKey: .menuBarPopoverThemeColor) ?? .jadeToken
        menuBarPopoverProgressStyle = try container.decodeIfPresent(MenuBarPopoverProgressStyle.self, forKey: .menuBarPopoverProgressStyle) ?? .segments
        menuBarPopoverSquareStyle = try container.decodeIfPresent(MenuBarPopoverSquareStyle.self, forKey: .menuBarPopoverSquareStyle) ?? .breathing
        menuBarPopoverSquareColorMode = try container.decodeIfPresent(MenuBarPopoverSquareColorMode.self, forKey: .menuBarPopoverSquareColorMode) ?? .followTheme
        menuBarPopoverAppearance = try container.decodeIfPresent(MenuBarPopoverAppearance.self, forKey: .menuBarPopoverAppearance) ?? .system
        showCountdownInMenuBar = try container.decodeIfPresent(Bool.self, forKey: .showCountdownInMenuBar) ?? true
        showSeconds = try container.decodeIfPresent(Bool.self, forKey: .showSeconds) ?? true
        ruleChangeEffect = try container.decodeIfPresent(RuleChangeEffect.self, forKey: .ruleChangeEffect) ?? .nextCycle
        playSound = try container.decodeIfPresent(Bool.self, forKey: .playSound) ?? true
        notificationSoundEnabled = try container.decodeIfPresent(Bool.self, forKey: .notificationSoundEnabled) ?? playSound
        notificationSoundEffect = try container.decodeIfPresent(RestSoundEffect.self, forKey: .notificationSoundEffect) ?? .stardewAchievement
        allowSkip = try container.decodeIfPresent(Bool.self, forKey: .allowSkip) ?? true
        allowEscToSkip = try container.decodeIfPresent(Bool.self, forKey: .allowEscToSkip) ?? true
        snoozeDuration = try container.decodeIfPresent(TimeInterval.self, forKey: .snoozeDuration) ?? 3 * 60
        recoveryNudgeThreshold = try container.decodeIfPresent(Int.self, forKey: .recoveryNudgeThreshold) ?? 2
        strictMode = try container.decodeIfPresent(Bool.self, forKey: .strictMode) ?? false
        let legacyMasterSwitch = try legacyContainer.decodeIfPresent(Bool.self, forKey: .screenSharingPauseEnabled)
            ?? legacyContainer.decodeIfPresent(Bool.self, forKey: .pauseDuringScreenSharing)
        let storedAutoPause = try container.decodeIfPresent(Bool.self, forKey: .autoPauseDuringDisplayMirroring)
        if let legacyMasterSwitch {
            autoPauseDuringDisplayMirroring = legacyMasterSwitch && (storedAutoPause ?? true)
        } else {
            autoPauseDuringDisplayMirroring = storedAutoPause ?? true
        }
        let legacyIdleThreshold = try legacyContainer.decodeIfPresent(TimeInterval.self, forKey: .idleThreshold)
        automaticRestMode = try container.decodeIfPresent(AutomaticRestMode.self, forKey: .automaticRestMode)
            ?? (legacyIdleThreshold == nil ? .lockOrSleep : .lockSleepOrIdle)
        restOverlayPrompt = try container.decodeIfPresent(RestOverlayPrompt.self, forKey: .restOverlayPrompt) ?? .lookFar
        let storedRestOverlayContentMode = try container.decodeIfPresent(String.self, forKey: .restOverlayContentMode)
        let migratesSheerLinen = storedRestOverlayContentMode == "sheerLinen"
        restOverlayContentMode = storedRestOverlayContentMode.flatMap(RestOverlayContentMode.init(rawValue:)) ?? .classic
        curtainPalette = try container.decodeIfPresent(CurtainPalette.self, forKey: .curtainPalette) ?? .smokedJade
        let storedForegroundSpeed = try container.decodeIfPresent(String.self, forKey: .cloudTrainForegroundSpeed)
        cloudTrainForegroundSpeed = storedForegroundSpeed.flatMap(CloudTrainForegroundSpeed.init(rawValue:)) ?? .threeQuarters
        let storedCloudTrainSpeed = try container.decodeIfPresent(String.self, forKey: .cloudTrainPlaybackSpeed)
        cloudTrainPlaybackSpeed = storedCloudTrainSpeed.flatMap(CloudTrainPlaybackSpeed.init(rawValue:)) ?? .half
        restOverlaySubtitle = try container.decodeIfPresent(RestOverlaySubtitle.self, forKey: .restOverlaySubtitle) ?? .random
        restOverlayBackground = migratesSheerLinen
            ? .linen
            : try container.decodeIfPresent(RestOverlayBackground.self, forKey: .restOverlayBackground) ?? .sun
        showRestLockButton = try container.decodeIfPresent(Bool.self, forKey: .showRestLockButton) ?? showRestLockButton
        restOverlayFadeAnimation = try container.decodeIfPresent(Bool.self, forKey: .restOverlayFadeAnimation) ?? true
        restOverlayTranslucentBackground = migratesSheerLinen
            ? false
            : try container.decodeIfPresent(Bool.self, forKey: .restOverlayTranslucentBackground) ?? false
        rainAmbienceEnabled = try container.decodeIfPresent(Bool.self, forKey: .rainAmbienceEnabled) ?? true
        playRestStartSound = try container.decodeIfPresent(Bool.self, forKey: .playRestStartSound) ?? true
        playRestEndSound = try container.decodeIfPresent(Bool.self, forKey: .playRestEndSound) ?? true
        restStartSoundEffect = try container.decodeIfPresent(RestSoundEffect.self, forKey: .restStartSoundEffect) ?? (playRestStartSound ? .stardewNewRecord : .none)
        restEndSoundEffect = try container.decodeIfPresent(RestSoundEffect.self, forKey: .restEndSoundEffect) ?? (playRestEndSound ? .stardewHorseFlute : .none)
        automaticRestThreshold = try container.decodeIfPresent(TimeInterval.self, forKey: .automaticRestThreshold)
            ?? legacyIdleThreshold ?? 5 * 60
    }

    private enum LegacyCodingKeys: String, CodingKey {
        case pauseDuringScreenSharing
        case screenSharingPauseEnabled
        case idleThreshold
    }
}
