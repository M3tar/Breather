import AppKit
import XCTest
@testable import Breather

final class AutomaticRestSettingsTests: XCTestCase {
    func testFreshSettingsUseLockOrSleepAndFiveMinutes() throws {
        for settings in [AppSettings(), try JSONDecoder().decode(AppSettings.self, from: Data("{}".utf8))] {
            XCTAssertEqual(settings.automaticRestMode, .lockOrSleep)
            XCTAssertEqual(settings.automaticRestThreshold, 5 * 60)
        }
    }

    func testExistingIdleSettingsKeepTheirBehaviorAndDuration() throws {
        let settings = try JSONDecoder().decode(AppSettings.self, from: Data("{\"idleThreshold\":540}".utf8))
        XCTAssertEqual(settings.automaticRestMode, .lockSleepOrIdle)
        XCTAssertEqual(settings.automaticRestThreshold, 540)
        let encoded = try JSONEncoder().encode(settings)
        let fields = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        XCTAssertNil(fields["idleThreshold"])
        XCTAssertEqual(fields["automaticRestThreshold"] as? Double, 540)
        XCTAssertEqual(try JSONDecoder().decode(AppSettings.self, from: encoded), settings)
    }

    func testExplicitModeAndDurationOverrideLegacyValuesAndPersist() throws {
        for mode in AutomaticRestMode.allCases {
            let data = Data("{\"automaticRestMode\":\"\(mode.rawValue)\",\"automaticRestThreshold\":120,\"idleThreshold\":540}".utf8)
            let settings = try JSONDecoder().decode(AppSettings.self, from: data)
            XCTAssertEqual(settings.automaticRestMode, mode)
            XCTAssertEqual(settings.automaticRestThreshold, 120)
            XCTAssertEqual(try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings)), settings)
        }
    }
}

@MainActor
final class BreakSchedulerAutomaticRestTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suite: String!
    private var store: SettingsStore!
    private var clock: AutomaticRestTestClock!
    private var idle: AutomaticRestTestIdle!
    private var notifications: AutomaticRestTestNotifications!
    private var scheduler: BreakScheduler!

    override func setUp() async throws {
        suite = "AutomaticRestTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)!
        store = SettingsStore(userDefaults: defaults)
        store.rules.workDuration = 1200
        store.settings.automaticRestThreshold = 300
        store.activateSavedRulesForCurrentCycle()
        clock = AutomaticRestTestClock()
        idle = AutomaticRestTestIdle()
        notifications = AutomaticRestTestNotifications()
        scheduler = BreakScheduler(settingsStore: store, notificationService: notifications, idleMonitor: idle,
                                   pauseResumeSessionStore: PauseResumeSessionStore(userDefaults: defaults),
                                   now: { [clock] in clock!.now })
    }

    override func tearDown() async throws {
        scheduler = nil
        defaults.removePersistentDomain(forName: suite)
        defaults = nil
        store = nil
        clock = nil
        idle = nil
        notifications = nil
    }

    func testShortcutReturnSettlesIdleBeforePausingExactlyOnce() {
        store.settings.automaticRestMode = .lockSleepOrIdle
        store.activateSavedRulesForCurrentCycle()
        var events: [RestEvent] = []
        scheduler.onResult = { events.append($0) }
        idle.idleSeconds = 300
        scheduler.tick()
        idle.idleSeconds = 0
        scheduler.performShortcut(.pause) { XCTFail("Unexpected panel action") }
        XCTAssertEqual(events.map(\.source), [.automatic])
        XCTAssertEqual(scheduler.state, .paused)
        scheduler.tick()
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(scheduler.state, .paused)
    }

    func testQueuedIdleSampleFollowingPopoverShortcutDoesNotRecordTwice() {
        store.settings.automaticRestMode = .lockSleepOrIdle
        store.activateSavedRulesForCurrentCycle()
        var events: [RestEvent] = []
        scheduler.onResult = { events.append($0) }
        idle.idleSeconds = 305
        scheduler.tick()
        scheduler.performShortcut(.popover) {}
        scheduler.tick() // The system still reports the sample from before the key press.
        idle.idleSeconds = 0
        scheduler.tick()
        XCTAssertEqual(events.map(\.source), [.automatic])
        clock.advance(305)
        idle.idleSeconds = 305
        scheduler.tick()
        idle.idleSeconds = 0
        scheduler.tick()
        XCTAssertEqual(events.map(\.source), [.automatic, .automatic])
    }

    func testShortcutsRespectRestAndOverlappingProtection() {
        var toggles = 0
        scheduler.performShortcut(.popover) { toggles += 1 }
        scheduler.performShortcut(.rest) { XCTFail() }
        let id = scheduler.restSessionID
        for action in ShortcutAction.allCases {
            scheduler.performShortcut(action) { toggles += 1 }
            XCTAssertEqual(scheduler.restSessionID, id)
            XCTAssertTrue(scheduler.isResting)
        }
        scheduler.skipBreak()
        scheduler.togglePause()
        scheduler.setDisplayMirroringActive(true)
        scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
        for action in ShortcutAction.allCases {
            scheduler.performShortcut(action) { toggles += 1 }
        }
        XCTAssertTrue(scheduler.isUserPauseActive)
        XCTAssertTrue(scheduler.isDisplayMirroringPauseActive)
        XCTAssertTrue(scheduler.isComputerUnavailable)
        XCTAssertEqual(toggles, 1)
    }

    func testShortcutResumesSnoozeAndRestartsUsingSavedRules() {
        scheduler.startRestNow()
        scheduler.snoozeBreak()
        scheduler.tick()
        let remaining = scheduler.remainingSeconds
        scheduler.performShortcut(.pause) { XCTFail() }
        scheduler.beginPauseAutoResume(until: clock.now.addingTimeInterval(600))
        scheduler.performShortcut(.restart) { XCTFail() }
        scheduler.performShortcut(.rest) { XCTFail() }
        XCTAssertTrue(scheduler.isPaused)
        scheduler.performShortcut(.pause) { XCTFail() }
        XCTAssertEqual(scheduler.state, .snoozing)
        XCTAssertEqual(scheduler.remainingSeconds, remaining)
        XCTAssertNil(scheduler.pauseResumeSession)
        store.rules.workDuration = 1800
        scheduler.performShortcut(.restart) { XCTFail() }
        XCTAssertEqual(scheduler.state, .working)
        XCTAssertEqual(scheduler.remainingSeconds, 1800)
        XCTAssertEqual(scheduler.consecutiveMissedBreaks, 1)
    }

    func testAutomaticSettlementBoundariesAndReturnDate() {
        var events: [RestEvent] = []
        scheduler.onResult = { events.append($0) }
        for duration in [299, 300, 7199, 7200, 14400, 36000] {
            events.removeAll()
            scheduler.tick()
            scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
            clock.advance(Double(duration))
            scheduler.setComputerActivity(ComputerActivityState())
            XCTAssertEqual(events.map(\.source), (300..<7200).contains(duration) ? [.automatic] : [])
            XCTAssertEqual(scheduler.remainingSeconds, duration >= 300 ? 1200 : 1199)
            if let event = events.first { XCTAssertEqual(event.date, clock.now) }
        }
    }

    func testManualSettlementRejectsOldSessionAndRestrictedActions() throws {
        var events: [RestEvent] = []
        scheduler.onResult = { events.append($0) }
        scheduler.startRestNow()
        let id = try XCTUnwrap(scheduler.restSessionID)
        store.settings.strictMode = true
        scheduler.confirmRecentRest(id)
        store.settings.strictMode = false
        store.settings.allowSkip = false
        scheduler.confirmRecentRest(id)
        XCTAssertTrue(events.isEmpty)
        store.settings.allowSkip = true
        scheduler.confirmRecentRest(id)
        scheduler.startRestNow()
        scheduler.confirmRecentRest(id)
        scheduler.skipBreak()
        XCTAssertEqual(events.map(\.source), [.manual, .skipped])
    }

    func testIdleReturnIncludingOverlappingLockSettlesOnce() {
        store.settings.automaticRestMode = .lockSleepOrIdle
        store.activateSavedRulesForCurrentCycle()
        var events: [RestEvent] = []
        scheduler.onResult = { events.append($0) }
        for duration in [5400, 7200] {
            events.removeAll()
            idle.idleSeconds = 300
            scheduler.tick()
            scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
            clock.advance(Double(duration - 300))
            XCTAssertTrue(events.isEmpty)
            idle.idleSeconds = 0
            scheduler.setComputerActivity(ComputerActivityState())
            scheduler.tick()
            scheduler.tick()
            XCTAssertEqual(events.map(\.source), duration < 7200 ? [.automatic] : [])
        }
    }

    func testInputJustBeforeCapIsCountedWhileMirroringRemainsPaused() throws {
        store.settings.automaticRestMode = .lockSleepOrIdle
        store.activateSavedRulesForCurrentCycle()
        scheduler.startRestNow()
        scheduler.snoozeBreak()
        var events: [RestEvent] = []
        scheduler.onResult = { events.append($0) }
        scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
        scheduler.setDisplayMirroringActive(true)
        clock.advance(7199)
        idle.idleSeconds = 7199
        scheduler.setComputerActivity(ComputerActivityState())
        clock.advance(1.3)
        idle.idleSeconds = 0.7
        scheduler.tick()
        XCTAssertEqual(scheduler.consecutiveMissedBreaks, 0)
        XCTAssertEqual(scheduler.pauseReasons, [.displayMirroring])
        XCTAssertEqual(try XCTUnwrap(events.first).date, clock.now.addingTimeInterval(-0.7))
        scheduler.setDisplayMirroringActive(false)
        XCTAssertEqual(events.count, 1)
    }

    func testCountdownSnoozeResetAndMidnightReturn() throws {
        var events: [RestEvent] = []
        scheduler.onResult = { events.append($0) }
        scheduler.startRestNow()
        scheduler.resetWorkCycle()
        scheduler.startRestNow()
        scheduler.snoozeBreak()
        while scheduler.state == .snoozing { scheduler.tick() }
        XCTAssertTrue(events.isEmpty)
        while scheduler.isResting { scheduler.tick() }
        XCTAssertEqual(events.map(\.source), [.countdown])
        clock.now = try XCTUnwrap(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 23, minute: 58)))
        scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
        clock.advance(420)
        scheduler.setComputerActivity(ComputerActivityState())
        XCTAssertEqual(events.map(\.source), [.countdown, .automatic])
        XCTAssertEqual(Calendar.current.component(.day, from: events.last!.date), 1)
    }

    func testReadingWithoutInputKeepsWorkTimerInDefaultAndDisabledModes() {
        idle.idleSeconds = 3600
        for mode in [AutomaticRestMode.lockOrSleep, .disabled] {
            store.settings.automaticRestMode = mode
            store.activateSavedRulesForCurrentCycle()
            let before = scheduler.remainingSeconds
            scheduler.tick()
            XCTAssertEqual(scheduler.state, .working)
            XCTAssertEqual(scheduler.remainingSeconds, before - 1)
        }
    }

    func testOptingIntoIdleCountsOneBreakAndWaitsForInputToStartWork() {
        store.settings.automaticRestMode = .lockSleepOrIdle
        store.activateSavedRulesForCurrentCycle()
        scheduler.startRestNow()
        scheduler.snoozeBreak()
        idle.idleSeconds = 300
        scheduler.tick()
        XCTAssertEqual(scheduler.state, .idleRested)
        XCTAssertEqual(scheduler.consecutiveMissedBreaks, 0)
        scheduler.tick()
        XCTAssertEqual(scheduler.state, .idleRested)
        XCTAssertEqual(scheduler.remainingSeconds, 1200)
        idle.idleSeconds = 0
        scheduler.tick()
        XCTAssertEqual(scheduler.state, .working)
        XCTAssertEqual(scheduler.remainingSeconds, 1200)
    }

    func testTurningOffIdleWhileWaitingReturnsToNormalWorkTimer() {
        store.settings.automaticRestMode = .lockSleepOrIdle
        store.activateSavedRulesForCurrentCycle()
        idle.idleSeconds = 300
        scheduler.tick()
        store.settings.automaticRestMode = .disabled
        scheduler.applyCurrentRulesToCurrentCycle()
        scheduler.tick()
        XCTAssertEqual(scheduler.state, .working)
        XCTAssertEqual(scheduler.remainingSeconds, 1199)
    }

    func testShortLockFreezesCountdownAndContinuesTheSameCycle() {
        scheduler.tick()
        let remaining = scheduler.remainingSeconds
        scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
        clock.advance(299)
        scheduler.tick()
        XCTAssertEqual(scheduler.state, .paused)
        XCTAssertEqual(scheduler.remainingSeconds, remaining)
        XCTAssertEqual(notifications.sendCount, 0)
        scheduler.setComputerActivity(ComputerActivityState())
        XCTAssertEqual(scheduler.state, .working)
        XCTAssertEqual(scheduler.remainingSeconds, remaining)
    }

    func testExactThresholdCompletesMissedBreakAndAppliesSavedRules() {
        scheduler.startRestNow()
        scheduler.snoozeBreak()
        XCTAssertEqual(scheduler.consecutiveMissedBreaks, 1)
        store.rules.workDuration = 1800
        scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
        clock.advance(300)
        scheduler.setComputerActivity(ComputerActivityState())
        XCTAssertEqual(scheduler.state, .working)
        XCTAssertEqual(scheduler.remainingSeconds, 1800)
        XCTAssertEqual(scheduler.consecutiveMissedBreaks, 0)
        XCTAssertFalse(store.hasPendingRuleChanges)
    }

    func testDisabledModeNeverCreditsLongSleep() {
        store.settings.automaticRestMode = .disabled
        store.activateSavedRulesForCurrentCycle()
        scheduler.tick()
        let remaining = scheduler.remainingSeconds
        scheduler.setComputerActivity(ComputerActivityState(isSleeping: true))
        clock.advance(3600)
        scheduler.setComputerActivity(ComputerActivityState())
        XCTAssertEqual(scheduler.state, .working)
        XCTAssertEqual(scheduler.remainingSeconds, remaining)
    }

    func testLockAndSleepFormOneContinuousIntervalAndWakeWaitsForUnlock() {
        scheduler.tick()
        scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
        clock.advance(200)
        scheduler.setComputerActivity(ComputerActivityState(isLocked: true, isSleeping: true))
        clock.advance(50)
        scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
        scheduler.tick()
        XCTAssertEqual(scheduler.state, .paused)
        XCTAssertEqual(scheduler.remainingSeconds, 1199)
        clock.advance(50)
        scheduler.setComputerActivity(ComputerActivityState())
        XCTAssertEqual(scheduler.state, .working)
        XCTAssertEqual(scheduler.remainingSeconds, 1200)
        scheduler.tick()
        XCTAssertEqual(scheduler.remainingSeconds, 1199)
    }

    func testDuplicateLockEventDoesNotRestartTheInterval() {
        scheduler.tick()
        scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
        clock.advance(200)
        scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
        clock.advance(100)
        scheduler.setComputerActivity(ComputerActivityState())
        XCTAssertEqual(scheduler.remainingSeconds, 1200)
        XCTAssertEqual(scheduler.state, .working)
    }

    func testSeparateShortLocksDoNotAccumulateIntoOneBreak() {
        scheduler.tick()
        for _ in 0..<2 {
            scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
            clock.advance(200)
            scheduler.setComputerActivity(ComputerActivityState())
            XCTAssertEqual(scheduler.state, .working)
            XCTAssertEqual(scheduler.remainingSeconds, 1199)
            clock.advance(10)
        }
    }

    func testFastUserSwitchOnlyPausesWithoutCreditingRest() {
        scheduler.tick()
        scheduler.setComputerActivity(ComputerActivityState(isSessionActive: false))
        clock.advance(600)
        scheduler.setComputerActivity(ComputerActivityState())
        XCTAssertEqual(scheduler.remainingSeconds, 1199)
        XCTAssertEqual(scheduler.state, .working)
    }

    func testQualifyingRestPreservesManualPauseAndItsAutoResumeDate() {
        let resumesAt = clock.now.addingTimeInterval(3600)
        scheduler.beginPauseAutoResume(until: resumesAt)
        scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
        clock.advance(300)
        scheduler.setComputerActivity(ComputerActivityState())
        XCTAssertEqual(scheduler.state, .paused)
        XCTAssertEqual(scheduler.pauseReasons, [.user])
        XCTAssertEqual(scheduler.pauseResumeSession?.resumesAt, resumesAt)
        XCTAssertEqual(scheduler.remainingSeconds, 1200)
    }

    func testTimedPauseExpiryWhileLockedDoesNotResumeUntilAvailable() {
        scheduler.beginPauseAutoResume(until: clock.now.addingTimeInterval(60))
        scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
        clock.advance(100)
        scheduler.tick()
        XCTAssertEqual(scheduler.state, .paused)
        XCTAssertEqual(scheduler.pauseReasons, [.computerUnavailable])
        scheduler.setComputerActivity(ComputerActivityState())
        XCTAssertEqual(scheduler.state, .working)
        XCTAssertEqual(scheduler.remainingSeconds, 1200)
    }

    func testUnlockDoesNotClearMirroringOrManualPause() {
        scheduler.togglePause()
        scheduler.setDisplayMirroringActive(true)
        scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
        clock.advance(300)
        scheduler.setComputerActivity(ComputerActivityState())
        XCTAssertEqual(scheduler.state, .paused)
        XCTAssertEqual(scheduler.pauseReasons, [.user, .displayMirroring])
        scheduler.setDisplayMirroringActive(false)
        XCTAssertEqual(scheduler.pauseReasons, [.user])
        scheduler.continueUserPause()
        XCTAssertEqual(scheduler.state, .working)
    }

    func testActionsCannotStartTimerOrRestWhileUnavailable() {
        var restStarts = 0
        scheduler.onRestStarted = { restStarts += 1 }
        scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
        scheduler.togglePause()
        scheduler.startRestNow()
        scheduler.resetWorkCycle()
        XCTAssertEqual(scheduler.state, .paused)
        XCTAssertEqual(scheduler.pauseReasons, [.computerUnavailable])
        XCTAssertEqual(restStarts, 0)
    }

    func testShortLockDuringRestRestoresOverlayAndRemainingRest() {
        var restStarts = 0
        scheduler.onRestStarted = { restStarts += 1 }
        scheduler.startRestNow()
        scheduler.tick()
        let remaining = scheduler.remainingSeconds
        scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
        clock.advance(10)
        scheduler.setComputerActivity(ComputerActivityState())
        XCTAssertEqual(scheduler.state, .resting)
        XCTAssertEqual(scheduler.remainingSeconds, remaining)
        XCTAssertEqual(restStarts, 2)
    }
}

@MainActor
final class ComputerActivityMonitorTests: XCTestCase {
    func testWakeRechecksLockWithoutPublishingAFalseAvailableState() {
        let workspace = NotificationCenter()
        let distributed = NotificationCenter()
        let monitor = ComputerActivityMonitor(workspaceCenter: workspace, distributedCenter: distributed,
                                              readSession: { (true, true) })
        var states: [ComputerActivityState] = []
        monitor.onStateChanged = { states.append($0) }
        monitor.start()
        workspace.post(name: NSWorkspace.willSleepNotification, object: nil)
        workspace.post(name: NSWorkspace.didWakeNotification, object: nil)
        XCTAssertTrue(states.allSatisfy(\.isUnavailable))
        XCTAssertTrue(monitor.state.isLocked)
        XCTAssertFalse(monitor.state.isSleeping)
        distributed.post(name: ComputerActivityMonitor.screenUnlockedNotification, object: nil)
        XCTAssertFalse(monitor.state.isUnavailable)
    }

    func testDuplicateEventsAndRepeatedStartPublishOnlyStateChanges() {
        let workspace = NotificationCenter()
        let distributed = NotificationCenter()
        let monitor = ComputerActivityMonitor(workspaceCenter: workspace, distributedCenter: distributed,
                                              readSession: { (false, true) })
        var count = 0
        monitor.onStateChanged = { _ in count += 1 }
        monitor.start()
        monitor.start()
        distributed.post(name: ComputerActivityMonitor.screenLockedNotification, object: nil)
        distributed.post(name: ComputerActivityMonitor.screenLockedNotification, object: nil)
        XCTAssertEqual(count, 1)
        monitor.stop()
        distributed.post(name: ComputerActivityMonitor.screenUnlockedNotification, object: nil)
        XCTAssertEqual(count, 1)
    }

    func testMissingSessionSnapshotPreservesObservedLockOnWake() {
        let workspace = NotificationCenter()
        let distributed = NotificationCenter()
        let monitor = ComputerActivityMonitor(workspaceCenter: workspace, distributedCenter: distributed,
                                              readSession: { (nil, nil) })
        monitor.start()
        distributed.post(name: ComputerActivityMonitor.screenLockedNotification, object: nil)
        workspace.post(name: NSWorkspace.willSleepNotification, object: nil)
        workspace.post(name: NSWorkspace.didWakeNotification, object: nil)
        XCTAssertTrue(monitor.state.isLocked)
        XCTAssertFalse(monitor.state.isSleeping)
    }

    func testRestartResamplesSessionAndClearsStaleSleepState() {
        let workspace = NotificationCenter()
        let monitor = ComputerActivityMonitor(workspaceCenter: workspace, distributedCenter: NotificationCenter(),
                                              readSession: { (false, true) })
        monitor.start()
        workspace.post(name: NSWorkspace.willSleepNotification, object: nil)
        monitor.stop()
        workspace.post(name: NSWorkspace.didWakeNotification, object: nil)
        XCTAssertTrue(monitor.state.isSleeping)
        monitor.start()
        XCTAssertEqual(monitor.state, ComputerActivityState())
    }
}

private final class AutomaticRestTestClock {
    var now = Date(timeIntervalSince1970: 1_800_000_000)
    func advance(_ seconds: TimeInterval) { now.addTimeInterval(seconds) }
}
private final class AutomaticRestTestIdle: IdleTimeProviding { var idleSeconds: TimeInterval = 0 }
@MainActor
private final class AutomaticRestTestNotifications: BreakNotificationSending {
    var sendCount = 0
    func sendPreBreakNotification(playSound: Bool, soundEffect: RestSoundEffect) { sendCount += 1 }
}

extension BreakSchedulerAutomaticRestTests {
    func testMidnightLockedSnoozeUsesSameSettingsAtOneAndThreeHours() throws {
        let start = try XCTUnwrap(Calendar.current.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: 23, minute: 58)))
        for hours in [1, 3] {
            clock.now = start
            let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: file) }
            let history = RestHistory(file: file, now: start)
            scheduler.onResult = history.record
            scheduler.onSnoozeUpdate = history.record
            scheduler.startRestNow()
            scheduler.snoozeBreak()
            scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
            clock.advance(Double(hours * 3600))
            history.refresh(at: clock.now)
            scheduler.setComputerActivity(ComputerActivityState())
            scheduler.setComputerActivity(ComputerActivityState())
            let days = history.days(7).suffix(2)
            XCTAssertEqual(days.map(\.snoozes), [1, 0])
            XCTAssertEqual(days.map(\.completed), [0, hours == 1 ? 1 : 0])
            XCTAssertEqual(days.map(\.skipped), [0, 0])
            XCTAssertEqual(days.first?.rows.first?.date, start)
            XCTAssertEqual(days.last?.rows.count, hours == 1 ? 1 : 0)
            if hours == 1 {
                XCTAssertEqual(days.last?.rows.first?.event.snooze?.elapsed, 0)
                XCTAssertEqual(days.last?.rows.first?.date, clock.now)
                XCTAssertTrue(days.last!.clean)
            }
        }
    }
}

extension BreakSchedulerAutomaticRestTests {
    func testStrictOverdueBoundaryRetainsOriginalThresholdAndExcludesFrozenTime() throws {
        for threshold in [1500, 3900] {
            store.rules.workDuration = Double(threshold)
            store.settings.snoozeDuration = 900
            store.activateSavedRulesForCurrentCycle()
            var updates: [RestEvent] = []
            scheduler.onSnoozeUpdate = { updates.append($0) }
            scheduler.onResult = { updates.append($0) }
            scheduler.startRestNow()
            scheduler.snoozeBreak()
            func tick(_ count: Int) {
                for _ in 0..<count { clock.advance(1); scheduler.tick() }
            }
            tick(900)
            XCTAssertEqual(scheduler.state, .resting)
            scheduler.snoozeBreak()
            scheduler.togglePause()
            tick(3)
            scheduler.continueUserPause()
            scheduler.setComputerActivity(ComputerActivityState(isLocked: true))
            tick(120)
            scheduler.setComputerActivity(ComputerActivityState())
            store.rules.workDuration = 1800
            store.settings.snoozeDuration = 7200
            scheduler.applyCurrentRulesToCurrentCycle()
            tick(threshold - 900)
            XCTAssertFalse(updates.contains { $0.source == .overdue })
            tick(1)
            let late = try XCTUnwrap(updates.last)
            XCTAssertEqual(late.source, .overdue)
            XCTAssertEqual(late.snooze?.clicks.count, 2)
            XCTAssertEqual(late.snooze?.threshold, threshold)
            XCTAssertEqual(late.snooze?.elapsed, threshold + 1)
            XCTAssertEqual(late.date, clock.now)
            XCTAssertEqual(scheduler.state, .snoozing)
            scheduler.startRestNow()
            tick(Int(store.currentCycleRules.shortBreakDuration))
            let result = try XCTUnwrap(updates.last)
            XCTAssertEqual(result.source, .countdown)
            XCTAssertEqual(result.id, late.id)
            XCTAssertEqual(result.snooze, late.snooze)
        }
    }

    func testRoundEndsOnceWhenSwitchingToFullWorkCycle() throws {
        for reason: RestSource in [.reset, .mirroringEnded, .timedPauseEnded, .ended] {
            var updates: [RestEvent] = []
            scheduler.onSnoozeUpdate = { updates.append($0) }
            scheduler.startRestNow()
            scheduler.snoozeBreak()
            switch reason {
            case .reset: scheduler.resetWorkCycle()
            case .mirroringEnded:
                scheduler.setDisplayMirroringActive(true)
                scheduler.setDisplayMirroringActive(false)
            case .timedPauseEnded:
                scheduler.beginPauseAutoResume(until: clock.now.addingTimeInterval(60))
                clock.advance(60)
                scheduler.tick()
            default:
                scheduler.setDisplayMirroringActive(true)
                scheduler.applyCurrentRulesToCurrentCycle()
                XCTAssertEqual(updates.last?.source, .ended)
                clock.advance(300)
                scheduler.setDisplayMirroringActive(false)
            }
            scheduler.endSession()
            XCTAssertEqual(updates.map(\.source), [.pending, reason])
            XCTAssertEqual(Set(updates.map(\.id)).count, 1)
            XCTAssertEqual(scheduler.state, .working)
        }
    }
}
