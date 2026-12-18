import Foundation
import Observation

struct InstalledReleaseNotes {
    let version: String
    let highlights: [String]

    static func bundled(for version: String) -> Self? {
        switch version {
        case "0.9.0":
            Self(version: version, highlights: [
                "休息时可一键锁屏，严格模式下也能使用。",
                "可从「关于」打开 Breather 官网。",
                "修复菜单栏倒计时有时慢一秒的问题。",
                "修复休息明细和更新摘要中多余的滚动条。",
            ])
        case "0.8.0":
            Self(version: version, highlights: [
                "7 天和 30 天视图用“时钟”标记「全部延后」的日期。",
                "休息明细显示延后次数、累计延后时间，以及超时后是否已补休。",
                "现在可以在「通用」中自定义全局快捷键。",
                "设置侧栏改用单色图标，并调整了收起和退出按钮的位置。",
            ])
        case "0.7.0":
            Self(version: version, highlights: [
                "查看近 30 天的休息记录",
                "提醒时可选「我刚休息过」",
                "修复雨滴和小恐龙动画提前停止的问题",
            ])
        case "0.6.0":
            Self(version: version, highlights: [
                "自动计为休息精确到秒",
                "按页恢复默认设置",
                "可导出运行日志",
            ])
        default:
            nil
        }
    }

    func localizedHighlights(language: AppLanguage = .effective) -> [String] {
        highlights.map { L.tr($0, language: language) }
    }
}

@MainActor
@Observable
final class InstalledReleaseNotice {
    private(set) var pendingNotes: InstalledReleaseNotes?

    private static let storageKey = "breather.installedReleaseNotice"
    private let userDefaults: UserDefaults

    init(
        userDefaults: UserDefaults = .standard,
        installedVersion: String = AppVersion.installedString,
        hasPreviousUse: Bool,
        notesForVersion: (String) -> InstalledReleaseNotes? = InstalledReleaseNotes.bundled(for:)
    ) {
        self.userDefaults = userDefaults
        guard UpdateChecker.isStableVersion(installedVersion), let current = AppVersion(installedVersion) else { return }

        var record = userDefaults.dictionary(forKey: Self.storageKey) as? [String: String] ?? [:]
        let previous = record["latestVersion"].flatMap(AppVersion.init)
        let notes = notesForVersion(installedVersion).flatMap { $0.highlights.isEmpty ? nil : $0 }

        if let previous, current <= previous {
            if current == previous, record["pendingVersion"] == installedVersion {
                pendingNotes = notes
            }
            return
        }

        // Record the running version even if the settings window is never opened.
        if previous != nil || hasPreviousUse {
            pendingNotes = notes
        }
        record["latestVersion"] = installedVersion
        record["pendingVersion"] = pendingNotes?.version
        userDefaults.set(record, forKey: Self.storageKey)
    }

    func dismiss() {
        guard let pendingNotes else { return }
        if var record = userDefaults.dictionary(forKey: Self.storageKey) as? [String: String],
           record["pendingVersion"] == pendingNotes.version {
            record.removeValue(forKey: "pendingVersion")
            userDefaults.set(record, forKey: Self.storageKey)
        }
        self.pendingNotes = nil
    }
}
