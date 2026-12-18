import AppKit
import SwiftUI
import XCTest
@testable import Breather

@MainActor
final class InstalledReleaseNoticeTests: XCTestCase {
    func testFreshInstallOnlyRecordsBaseline() throws {
        try withDefaults { defaults in
            XCTAssertNil(launch("0.6.0", in: defaults).pendingNotes)
            XCTAssertNil(launch("0.6.0", in: defaults, hasPreviousUse: true).pendingNotes)
        }
    }

    func testUpgradeStaysPendingAcrossLaunchesUntilDismissed() throws {
        try withDefaults { defaults in
            XCTAssertNil(launch("0.5.0", in: defaults).pendingNotes)
            XCTAssertEqual(launch("0.6.0", in: defaults).pendingNotes?.version, "0.6.0")

            let reopened = launch("0.6.0", in: defaults)
            XCTAssertNotNil(reopened.pendingNotes)
            reopened.dismiss()
            XCTAssertNil(reopened.pendingNotes)
            XCTAssertNil(launch("0.6.0", in: defaults).pendingNotes)
            XCTAssertNil(launch("0.5.0", in: defaults).pendingNotes)
            XCTAssertNil(launch("0.6.0", in: defaults).pendingNotes)
        }
    }

    func testFirstVersionWithNoticeCanRecognizeLegacyUse() throws {
        try withDefaults { defaults in
            let migrated = launch("0.6.0", in: defaults, hasPreviousUse: true)
            XCTAssertEqual(migrated.pendingNotes?.highlights.count, 3)
            XCTAssertNil(launch("0.5.0", in: defaults).pendingNotes)
            XCTAssertNotNil(launch("0.6.0", in: defaults).pendingNotes)
        }
    }

    func testSkippingVersionsUsesOnlyInstalledSummaryAndAllowsMoreHighlights() throws {
        try withDefaults { defaults in
            let old = launch("0.6.0", in: defaults, hasPreviousUse: true)
            let new = InstalledReleaseNotice(userDefaults: defaults, installedVersion: "1.3.0", hasPreviousUse: false) { version in
                InstalledReleaseNotes(version: version, highlights: ["First", "Second", "Third", "Fourth"])
            }
            old.dismiss()
            XCTAssertEqual(new.pendingNotes?.version, "1.3.0")
            XCTAssertEqual(new.pendingNotes?.highlights, ["First", "Second", "Third", "Fourth"])
            XCTAssertEqual(InstalledReleaseNotice(userDefaults: defaults, installedVersion: "1.3.0", hasPreviousUse: false) {
                InstalledReleaseNotes(version: $0, highlights: ["Only this version"])
            }.pendingNotes?.version, "1.3.0")
        }
    }

    func testVersionsWithoutNotesDoNotReplayPreviousNotes() throws {
        try withDefaults { defaults in
            XCTAssertNotNil(launch("0.6.0", in: defaults, hasPreviousUse: true).pendingNotes)
            XCTAssertNil(InstalledReleaseNotice(userDefaults: defaults, installedVersion: "999.0.0", hasPreviousUse: true) {
                InstalledReleaseNotes(version: $0, highlights: [])
            }.pendingNotes)
            XCTAssertNil(launch("999.0.0", in: defaults).pendingNotes)
            XCTAssertNil(launch("0.6.0", in: defaults).pendingNotes)
        }
    }

    func testVersion090NotesHaveCopyForEachSupportedLanguage() throws {
        let notes = try XCTUnwrap(InstalledReleaseNotes.bundled(for: "0.9.0"))
        XCTAssertEqual(notes.localizedHighlights(language: .simplifiedChinese), [
            "休息时可一键锁屏，严格模式下也能使用。",
            "可从「关于」打开 Breather 官网。",
            "修复菜单栏倒计时有时慢一秒的问题。",
            "修复休息明细和更新摘要中多余的滚动条。",
        ])
        XCTAssertEqual(notes.localizedHighlights(language: .traditionalChinese), [
            "休息時可一鍵鎖定螢幕，嚴格模式下也能使用。",
            "可從「關於」開啟 Breather 官網。",
            "修正選單列倒數計時有時慢一秒的問題。",
            "修正休息明細和更新摘要中多餘的捲軸。",
        ])
        XCTAssertEqual(notes.localizedHighlights(language: .english), [
            "Lock your Mac during a break, even in Strict Mode.",
            "Open the Breather website from About.",
            "Fixed a one-second lag in the menu bar countdown.",
            "Removed unwanted scroll bars from break details and update summaries.",
        ])
        XCTAssertEqual(String(format: L.tr("已更新到 %@", language: .english), notes.version), "Updated to 0.9.0")
        XCTAssertEqual(L.tr("关闭本版更新提示", language: .english), "Dismiss update summary")
    }

    func testBundledNotesHaveCopyForEachSupportedLanguage() throws {
        let notes = try XCTUnwrap(InstalledReleaseNotes.bundled(for: "0.8.0"))
        XCTAssertEqual(notes.localizedHighlights(language: .simplifiedChinese), [
            "7 天和 30 天视图用“时钟”标记「全部延后」的日期。",
            "休息明细显示延后次数、累计延后时间，以及超时后是否已补休。",
            "现在可以在「通用」中自定义全局快捷键。",
            "设置侧栏改用单色图标，并调整了收起和退出按钮的位置。",
        ])
        XCTAssertEqual(notes.localizedHighlights(language: .traditionalChinese), [
            "7 天和 30 天檢視用「時鐘」標記「全部延後」的日期。",
            "休息明細顯示延後次數、累計延後時間，以及逾時後是否已補休。",
            "現在可以在「一般」中自訂全域快速鍵。",
            "設定側邊欄改用單色圖示，並調整了收合與結束按鈕的位置。",
        ])
        XCTAssertEqual(notes.localizedHighlights(language: .english), [
            "A clock icon marks days when every break was snoozed in the 7-day and 30-day views.",
            "Break details show snooze counts, total snooze time, and whether you took a break after a timeout.",
            "You can now customize global shortcuts in General.",
            "The settings sidebar now uses monochrome icons and revised positions for the collapse and quit buttons.",
        ])
        XCTAssertEqual(String(format: L.tr("已更新到 %@", language: .english), notes.version), "Updated to 0.8.0")
        XCTAssertEqual(L.tr("关闭本版更新提示", language: .english), "Dismiss update summary")
    }

    func testNarrowSidebarRendersNotesAndRemovesDismissedCard() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["BREATHER_WINDOW_TEST"] == "1")
        let appDefaults = UserDefaults.standard
        let oldLanguage = appDefaults.string(forKey: AppLanguage.preferenceKey)
        defer {
            appDefaults.set(oldLanguage, forKey: AppLanguage.preferenceKey)
            LocalizationRefresh.shared.refresh()
        }
        _ = NSApplication.shared

        try withDefaults { defaults in
            _ = launch("0.8.0", in: defaults)
            let notice = launch("0.9.0", in: defaults)
            let frame = NSRect(x: 0, y: 0, width: 150, height: SettingsWindowMetrics.minimumSize.height)
            let host = NSHostingView(rootView: SettingsSidebar(
                selectedSection: .constant(.schedule), hasAvailableUpdate: false,
                installedReleaseNotice: notice, onQuit: {}
            ).frame(width: frame.width, height: frame.height))
            host.frame = frame
            let window = NSWindow(contentRect: frame, styleMask: [.titled], backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = host
            window.makeKeyAndOrderFront(nil)
            defer { window.orderOut(nil); window.contentView = nil; window.close() }

            for language in [AppLanguage.simplifiedChinese, .traditionalChinese, .english] {
                appDefaults.set(language.rawValue, forKey: AppLanguage.preferenceKey)
                LocalizationRefresh.shared.refresh()
                window.appearance = NSAppearance(named: language == .english ? .darkAqua : .aqua)
                RunLoop.main.run(until: Date().addingTimeInterval(0.1))
                host.layoutSubtreeIfNeeded()

                try captureSidebar(host, named: language.rawValue)
                let notes = try XCTUnwrap(notice.pendingNotes)
                let card = SettingsReleaseNotesCard(notes: notes, onDismiss: notice.dismiss)
                let cardHost = NSHostingView(rootView: card.frame(width: frame.width - 16))
                let cardHeight = cardHost.fittingSize.height
                XCTAssertGreaterThan(cardHeight, 65)
                XCTAssertLessThan(cardHeight, 230, "The release summary should fit the scrollable card")

                if language == .english {
                    @MainActor
                    func findSummaryScroll(in view: NSView) -> NSScrollView? {
                        if let scroll = view as? NSScrollView,
                           scroll.documentView?.bounds.height ?? 0 > scroll.contentView.bounds.height {
                            return scroll
                        }
                        return view.subviews.lazy.compactMap { findSummaryScroll(in: $0) }.first
                    }
                    let scroll = try XCTUnwrap(findSummaryScroll(in: host))
                    XCTAssertFalse(scroll.hasVerticalScroller)
                    let initialOffset = scroll.contentView.bounds.minY
                    let wheel = try XCTUnwrap(CGEvent(scrollWheelEvent2Source: nil, units: .pixel,
                                                      wheelCount: 1, wheel1: -90, wheel2: 0, wheel3: 0))
                    scroll.scrollWheel(with: try XCTUnwrap(NSEvent(cgEvent: wheel)))
                    RunLoop.main.run(until: Date().addingTimeInterval(0.2))
                    XCTAssertGreaterThan(scroll.contentView.bounds.minY, initialOffset)
                    XCTAssertFalse(scroll.hasVerticalScroller)
                    let document = try XCTUnwrap(scroll.documentView)
                    let bottom = document.bounds.height - scroll.contentView.bounds.height
                    scroll.contentView.scroll(to: CGPoint(x: 0, y: bottom))
                    scroll.reflectScrolledClipView(scroll.contentView)
                    RunLoop.main.run(until: Date().addingTimeInterval(0.1))
                    XCTAssertEqual(scroll.contentView.bounds.minY, bottom, accuracy: 1)
                    try captureSidebar(host, named: "en-bottom")

                    let manyNotes = InstalledReleaseNotes(version: notes.version,
                        highlights: (1...14).map { "Core change \($0) with an explanation" })
                    let longCard = NSHostingView(rootView: SettingsReleaseNotesCard(notes: manyNotes, onDismiss: {})
                        .frame(width: frame.width - 16))
                    let shortNotes = try XCTUnwrap(InstalledReleaseNotes.bundled(for: "0.7.0"))
                    let shortCard = NSHostingView(rootView: SettingsReleaseNotesCard(notes: shortNotes, onDismiss: {})
                        .frame(width: frame.width - 16))
                    XCTAssertLessThan(shortCard.fittingSize.height, 185)
                    XCTAssertGreaterThan(longCard.fittingSize.height, shortCard.fittingSize.height)
                    XCTAssertLessThan(longCard.fittingSize.height, 230, "Long summaries should scroll within the card")

                    window.orderOut(nil)
                    window.makeKeyAndOrderFront(nil)
                    XCTAssertNotNil(notice.pendingNotes)
                    try clickCloseButton(in: window, cardHeight: cardHeight)
                    RunLoop.main.run(until: Date().addingTimeInterval(0.1))
                    host.layoutSubtreeIfNeeded()
                    XCTAssertNil(notice.pendingNotes)
                    XCTAssertNil(launch("0.9.0", in: defaults).pendingNotes)
                    try captureSidebar(host, named: "dismissed")
                }
            }
        }
    }

    private func clickCloseButton(in window: NSWindow, cardHeight: CGFloat) throws {
        // The button aligns with the bottom of the two-line English title.
        let location = NSPoint(x: window.contentLayoutRect.width - 29,
                               y: SettingsFooterMetrics.height + 4 + cardHeight - 27)
        let mouseUp = try XCTUnwrap(NSEvent.mouseEvent(with: .leftMouseUp, location: location,
            modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber, context: nil,
            eventNumber: 2, clickCount: 1, pressure: 0))
        let mouseDown = try XCTUnwrap(NSEvent.mouseEvent(with: .leftMouseDown, location: location,
            modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber, context: nil,
            eventNumber: 1, clickCount: 1, pressure: 1))
        NSApp.postEvent(mouseUp, atStart: true)
        window.sendEvent(mouseDown)
        window.sendEvent(mouseUp)
    }

    private func captureSidebar(_ host: NSView, named name: String) throws {
        guard let output = ProcessInfo.processInfo.environment["BREATHER_SCREENSHOT_DIR"] else { return }
        let directory = URL(fileURLWithPath: output, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let bitmap = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: bitmap)
        let png = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
        try png.write(to: directory.appendingPathComponent("installed-release-\(name).png"), options: .atomic)
    }

    private func launch(_ version: String, in defaults: UserDefaults, hasPreviousUse: Bool = false) -> InstalledReleaseNotice {
        InstalledReleaseNotice(userDefaults: defaults, installedVersion: version, hasPreviousUse: hasPreviousUse)
    }

    private func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
        let suite = "InstalledReleaseNoticeTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        try body(defaults)
    }
}
