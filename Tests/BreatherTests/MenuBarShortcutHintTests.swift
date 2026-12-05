import AppKit
import SwiftUI
import XCTest
@testable import Breather

@MainActor
final class MenuBarShortcutHintTests: XCTestCase {
    func testShortcutHoverTracksAnInactivePanelWithoutInterceptingClicks() throws {
        let view = MenuBarHoverTrackingView(frame: NSRect(x: 0, y: 0, width: 128, height: 42))
        view.updateTrackingAreas()
        view.updateTrackingAreas()
        let area = try XCTUnwrap(view.trackingAreas.first)
        XCTAssertEqual(view.trackingAreas.count, 1)
        XCTAssertTrue(area.options.contains([.activeAlways, .mouseEnteredAndExited, .inVisibleRect]))
        XCTAssertNil(view.hitTest(NSPoint(x: 64, y: 21)))
    }

    func testEnglishPausedActionFitsItsConciseButtonLabel() {
        XCTAssertEqual(L.tr("继续计时", language: .english), "Resume")
    }

    func testHintsFollowTheTitlePolarityAndRespectIncreasedContrastAcrossAllAccents() throws {
        func luminance(_ color: Color) throws -> Double {
            let rgb = try XCTUnwrap(NSColor(color).usingColorSpace(.sRGB))
            func linear(_ channel: CGFloat) -> CGFloat {
                channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * linear(rgb.redComponent) + 0.7152 * linear(rgb.greenComponent)
                + 0.0722 * linear(rgb.blueComponent)
        }
        for theme in MenuBarPopoverThemeColor.allCases {
            for dark in [false, true] {
                let palette = RotorPalette(themeColor: theme, isDark: dark)
                let ink = try luminance(palette.shortcutInk)
                let fill = try luminance(palette.accent)
                func contrast(_ value: Double) -> Double {
                    (max(value, fill) + 0.05) / (min(value, fill) + 0.05)
                }
                let title = try luminance(palette.primaryButtonText)
                XCTAssertEqual(ink > fill, title > fill)
                XCTAssertLessThan(contrast(ink), contrast(title))
                XCTAssertTrue((2.2...3.25).contains(contrast(ink)), "\(theme), dark=\(dark)")
                XCTAssertGreaterThanOrEqual(try contrast(luminance(palette.increasedContrastShortcutInk)), 4.5)
            }
        }
    }

    func testCornerHintFitsBesideAShortTitleAndYieldsToALongTitle() throws {
        func paintedColumns(title: String, key: String) throws -> Set<Int> {
            let overlay = MenuBarCornerHint(title: title, key: key, ink: .black)
                .frame(width: 128, height: 42)
            let renderer = ImageRenderer(content: overlay)
            renderer.scale = 2
            let bitmap = NSBitmapImageRep(cgImage: try XCTUnwrap(renderer.cgImage))
            var columns: Set<Int> = []
            for x in 0..<bitmap.pixelsWide {
                for y in 0..<bitmap.pixelsHigh where (bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.1 {
                    columns.insert(x)
                    break
                }
            }
            return columns
        }

        let short = try paintedColumns(title: "Break", key: "⌥B")
        XCTAssertFalse(short.isEmpty)
        XCTAssertGreaterThan(try XCTUnwrap(short.min()), 190)
        XCTAssertLessThanOrEqual(try XCTUnwrap(short.max()), 245)
        for title in ["休息", "Break"] {
            for key in ["⌥⇧E", "⌃⌥⇧E"] {
                XCTAssertFalse(try paintedColumns(title: title, key: key).isEmpty, "\(title) / \(key)")
            }
        }
        XCTAssertFalse(try paintedColumns(title: "Resume", key: "⌥⇧E").isEmpty)
        XCTAssertTrue(try paintedColumns(title: "Resume", key: "⌃⌥⇧E").isEmpty)
        XCTAssertTrue(try paintedColumns(title: "Resume", key: "⌃⌥⇧⌘E").isEmpty)
        XCTAssertTrue(try paintedColumns(title: "Restart work timer", key: "⌃⌥⇧⌘F12").isEmpty)
    }
}
