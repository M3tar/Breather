import AppKit
import Carbon.HIToolbox
import XCTest
@testable import Breather

@MainActor
final class TestHotKeys: ShortcutRegistering {
    var onEvent: ((UInt32, Bool) -> Void)?
    var blocked: Set<ShortcutBinding> = []
    var registrations: [UInt32: ShortcutBinding] = [:]
    private var sequence: UInt32 = 0

    func register(_ binding: ShortcutBinding) -> UInt32? {
        guard !blocked.contains(binding), !registrations.values.contains(binding) else { return nil }
        sequence += 1
        registrations[sequence] = binding
        return sequence
    }
    func unregister(_ id: UInt32) { registrations.removeValue(forKey: id) }
    func stop() { registrations.removeAll() }
}

@MainActor
final class KeyboardShortcutTests: XCTestCase {
    private func exercise(_ test: (UserDefaults, TestHotKeys, ShortcutController) throws -> Void) rethrows {
        let name = "BreatherTests.shortcuts." + UUID().uuidString
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let registrar = TestHotKeys()
        let controller = ShortcutController(defaults: defaults, registrar: registrar, layoutLabels: { [11: "B"] })
        controller.start()
        defer { controller.stop() }
        try test(defaults, registrar, controller)
    }

    private func key(_ code: UInt16, _ character: String, _ modifiers: NSEvent.ModifierFlags = []) -> NSEvent {
        NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0,
                         windowNumber: 0, context: nil, characters: character, charactersIgnoringModifiers: character,
                         isARepeat: false, keyCode: code)!
    }

    func testMacOSDvorakLabelsWithoutChangingSystemInputSource() throws {
        let filter = [kTISPropertyInputSourceID as String: "com.apple.keylayout.Dvorak"] as CFDictionary
        let sources = TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource]
        let source = try XCTUnwrap(sources?.first)
        let labels = try XCTUnwrap(ShortcutKeyboardLayout.labels(in: source))
        XCTAssertEqual(labels[45], "B")
        XCTAssertEqual(labels[11], "X")
    }

    func testRecordedPhysicalKeyRelabelsAcrossLayouts() throws {
        try exercise { defaults, _, _ in
            // In Dvorak the physical US-N key types B, and the physical US-B key types X.
            @MainActor final class InputSource {
                var labels: [UInt16: String] = [11: "X", 45: "B"]
            }
            let source = InputSource()
            let native = TestHotKeys()
            let controller = ShortcutController(defaults: defaults, registrar: native, layoutLabels: { source.labels })
            controller.start()
            defer { controller.stop() }
            controller.beginRecording(.rest)
            controller.record(key(45, "b", .option))
            let initial = try XCTUnwrap(controller.activeBinding(for: .rest))
            XCTAssertEqual(initial.keyCode, 45)
            XCTAssertEqual(initial.displayString, "⌥B")
            let id = try XCTUnwrap(native.registrations.keys.first)

            source.labels = [11: "И", 45: "Т"]
            controller.keyboardLayoutDidChange()
            XCTAssertEqual(controller.activeBinding(for: .rest)?.displayString, "⌥Т")
            XCTAssertEqual(native.registrations.keys.first, id)
            // A custom input method may have no Unicode translation for this key.
            source.labels = [:]
            controller.keyboardLayoutDidChange()
            XCTAssertEqual(controller.activeBinding(for: .rest)?.displayString, "⌥B")
        }
    }

    func testForceQuitLockScreenAndPasteAndMatchStyleAreNeverCaptured() {
        exercise { _, registrar, controller in
            controller.beginRecording(.popover)
            for event in [key(53, "\u{1b}", [.command, .option]),
                          key(12, "q", [.command, .control]),
                          key(9, "v", [.command, .option, .shift])] {
                controller.record(event)
                XCTAssertEqual(controller.error, .unavailable)
                XCTAssertEqual(controller.recording, .popover)
                XCTAssertTrue(registrar.registrations.isEmpty)
            }
        }
    }

    func testFirstLaunchAndConfirmedClearLeaveNoRegisteredKeys() {
        exercise { defaults, registrar, controller in
            XCTAssertTrue(controller.bindings.isEmpty)
            XCTAssertTrue(registrar.registrations.isEmpty)
            controller.beginRecording(.rest)
            controller.record(key(11, "b", .option))
            XCTAssertEqual(controller.activeBinding(for: .rest)?.displayString, "⌥B")
            controller.beginRecording(.rest)
            controller.record(key(51, "\u{7f}"))
            XCTAssertTrue(registrar.registrations.isEmpty)
            let reopened = ShortcutController(defaults: defaults, registrar: TestHotKeys())
            reopened.start()
            XCTAssertTrue(reopened.bindings.isEmpty)
            reopened.stop()
        }
    }

    func testEditingKeepsOldRegistrationAndOnlyAcceptsNonConflictingCombinations() throws {
        try exercise { _, registrar, controller in
            controller.beginRecording(.rest)
            controller.record(key(11, "b", .option))
            controller.beginRecording(.pause)
            controller.record(key(35, "p", .control))
            let old = try XCTUnwrap(controller.activeBinding(for: .pause))
            let rest = try XCTUnwrap(controller.activeBinding(for: .rest))
            controller.beginRecording(.pause)
            let id = try XCTUnwrap(registrar.registrations.first { $0.value == rest }?.key)
            var triggered: [ShortcutAction] = []
            controller.onTrigger = { triggered.append($0) }
            registrar.onEvent?(id, true)
            registrar.onEvent?(id, false)
            XCTAssertEqual(controller.error, .duplicate(.rest))
            XCTAssertTrue(triggered.isEmpty)
            for modifiers: NSEvent.ModifierFlags in [[], .shift] {
                controller.record(key(0, "a", modifiers))
                XCTAssertEqual(controller.error, .needsModifier)
            }
            controller.record(key(8, "c", .command))
            XCTAssertEqual(controller.error, .unavailable)
            XCTAssertEqual(controller.activeBinding(for: .pause), old)
            let replacement = ShortcutBinding(keyCode: 40, flags: .control, keyLabel: "K")
            registrar.blocked.insert(replacement)
            controller.record(key(40, "k", .control))
            XCTAssertEqual(controller.error, .unavailable)
            XCTAssertEqual(controller.activeBinding(for: .pause), old)
            XCTAssertEqual(registrar.registrations.count, 2)
            controller.record(key(53, "\u{1b}"))
            XCTAssertNil(controller.recording)
            XCTAssertEqual(controller.activeBinding(for: .pause), old)
            controller.beginRecording(.pause)
            controller.record(key(35, "p", .control))
            XCTAssertNil(controller.recording)
            registrar.blocked.removeAll()
            controller.beginRecording(.pause)
            controller.record(key(40, "k", .control))
            XCTAssertEqual(controller.activeBinding(for: .pause), replacement)
            XCTAssertFalse(registrar.registrations.values.contains(old))
        }
    }

    func testRestartRetainsUnavailableChoiceAndWorkingSiblingsAndTriggersOncePerPress() throws {
        try exercise { defaults, registrar, controller in
            controller.beginRecording(.rest)
            controller.record(key(11, "b", .option))
            controller.beginRecording(.popover)
            controller.record(key(96, "\u{f708}", .function))
            let f5 = try XCTUnwrap(controller.activeBinding(for: .popover))
            XCTAssertEqual(f5.displayString, "F5")
            let rest = try XCTUnwrap(controller.activeBinding(for: .rest))
            controller.stop()
            XCTAssertTrue(registrar.registrations.isEmpty)
            let fresh = TestHotKeys()
            fresh.blocked.insert(rest)
            let reopened = ShortcutController(defaults: defaults, registrar: fresh)
            reopened.start()
            XCTAssertEqual(reopened.bindings[.rest], rest)
            XCTAssertTrue(reopened.unavailable.contains(.rest))
            XCTAssertNil(reopened.activeBinding(for: .rest))
            let id = try XCTUnwrap(fresh.registrations.first { $0.value == f5 }?.key)
            var actions: [ShortcutAction] = []
            reopened.onTrigger = { actions.append($0) }
            for isDown in [true, true, false, true, false] { fresh.onEvent?(id, isDown) }
            XCTAssertEqual(actions, [.popover, .popover])
            reopened.stop()
            fresh.blocked.removeAll()
            reopened.start()
            XCTAssertEqual(reopened.activeBinding(for: .rest), rest)
            reopened.stop()
        }
    }
}
