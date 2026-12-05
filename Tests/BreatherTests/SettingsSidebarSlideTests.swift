import XCTest
@testable import Breather

final class SettingsSidebarSlideTests: XCTestCase {
    func testCollapseAndExpandReachTheirEndpointsAtTheDesignedDurations() {
        var slide = SettingsSidebarSlide(phase: 1)
        slide.advance(by: 0.090, hiding: true)
        XCTAssertEqual(slide.progress, 0.5, accuracy: 1e-8)
        slide.advance(by: 0.090, hiding: true)
        XCTAssertEqual(slide.progress, 0)
        slide.advance(by: 0.105, hiding: false)
        XCTAssertEqual(slide.progress, 0.5, accuracy: 1e-8)
        slide.advance(by: 0.105, hiding: false)
        XCTAssertEqual(slide.progress, 1)
    }

    func testReversalContinuesFromCurrentPositionAndLateFramesStopAtTheEndpoint() {
        var slide = SettingsSidebarSlide(phase: 1)
        slide.advance(by: 0.060, hiding: true)
        let turningPoint = slide.progress
        XCTAssertEqual(turningPoint, 0.75, accuracy: 1e-8)
        slide.advance(by: 0, hiding: false)
        XCTAssertEqual(slide.progress, turningPoint)
        slide.advance(by: 0.035, hiding: false)
        XCTAssertGreaterThan(slide.progress, turningPoint)
        XCTAssertLessThan(slide.progress, 1)
        slide.advance(by: 1, hiding: false)
        XCTAssertEqual(slide.phase, 1)
        slide.advance(by: 1, hiding: true)
        XCTAssertEqual(slide.phase, 0)
    }
}
