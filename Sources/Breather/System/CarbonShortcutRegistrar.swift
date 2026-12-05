import AppKit
import Carbon.HIToolbox

@MainActor
final class CarbonShortcutRegistrar: ShortcutRegistering {
    var onEvent: ((UInt32, Bool) -> Void)?
    private static let signature: OSType = 0x4272484B // BrHK
    private var sequence: UInt32 = 0
    private var handler: EventHandlerRef?
    private var references: [UInt32: EventHotKeyRef] = [:]

    func register(_ binding: ShortcutBinding) -> UInt32? {
        let modifiers = carbonModifiers(binding.flags)
        guard !isSystemShortcut(keyCode: binding.keyCode, modifiers: modifiers), installHandler() else { return nil }
        sequence += 1
        var reference: EventHotKeyRef?
        let status = RegisterEventHotKey(UInt32(binding.keyCode), modifiers,
                                         EventHotKeyID(signature: Self.signature, id: sequence),
                                         GetApplicationEventTarget(), OptionBits(kEventHotKeyExclusive), &reference)
        guard status == noErr, let reference else { return nil }
        references[sequence] = reference
        return sequence
    }

    func unregister(_ id: UInt32) {
        if let reference = references.removeValue(forKey: id) { UnregisterEventHotKey(reference) }
    }

    func stop() {
        for reference in references.values { UnregisterEventHotKey(reference) }
        references.removeAll()
        if let handler { RemoveEventHandler(handler) }
        handler = nil
    }

    private func installHandler() -> Bool {
        if handler != nil { return true }
        var events = [UInt32(kEventHotKeyPressed), UInt32(kEventHotKeyReleased)].map {
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: $0)
        }
        let callback: EventHandlerUPP = { _, event, context in
            guard let event, let context else { return OSStatus(eventNotHandledErr) }
            // GetApplicationEventTarget dispatches through the main event loop.
            return MainActor.assumeIsolated {
                var key = EventHotKeyID()
                let status = GetEventParameter(event, EventParamName(kEventParamDirectObject),
                                               EventParamType(typeEventHotKeyID), nil,
                                               MemoryLayout<EventHotKeyID>.size, nil, &key)
                guard status == noErr, key.signature == CarbonShortcutRegistrar.signature else {
                    return OSStatus(eventNotHandledErr)
                }
                let registrar = Unmanaged<CarbonShortcutRegistrar>.fromOpaque(context).takeUnretainedValue()
                registrar.onEvent?(key.id, GetEventKind(event) == UInt32(kEventHotKeyPressed))
                return noErr
            }
        }
        let count = events.count
        return InstallEventHandler(GetApplicationEventTarget(), callback, count, &events,
                                   Unmanaged.passUnretained(self).toOpaque(), &handler) == noErr
    }

    private func carbonModifiers(_ flags: NSEvent.ModifierFlags) -> UInt32 {
        var result: UInt32 = 0
        if flags.contains(.control) { result |= UInt32(controlKey) }
        if flags.contains(.option) { result |= UInt32(optionKey) }
        if flags.contains(.shift) { result |= UInt32(shiftKey) }
        if flags.contains(.command) { result |= UInt32(cmdKey) }
        return result
    }

    private func isSystemShortcut(keyCode: UInt16, modifiers: UInt32) -> Bool {
        var result: Unmanaged<CFArray>?
        guard CopySymbolicHotKeys(&result) == noErr,
              let items = result?.takeRetainedValue() as? [[String: Any]] else { return false }
        return items.contains { item in
            item[kHISymbolicHotKeyEnabled as String] as? Bool == true &&
                item[kHISymbolicHotKeyCode as String] as? UInt16 == keyCode &&
                item[kHISymbolicHotKeyModifiers as String] as? UInt32 == modifiers
        }
    }
}

@MainActor
enum ShortcutKeyboardLayout {
    static func currentLabels() -> [UInt16: String] {
        // For an input method, TIS returns the layout it uses for physical key translation.
        if let current = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
           let labels = labels(in: current) { return labels }
        guard let fallback = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue()
        else { return [:] }
        return labels(in: fallback) ?? [:]
    }

    static func labels(in source: TISInputSource) -> [UInt16: String]? {
        guard let property = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(property).takeUnretainedValue()
        guard CFDataGetLength(data) >= MemoryLayout<UCKeyboardLayout>.size,
              let bytes = CFDataGetBytePtr(data) else { return nil }
        let keyboardType = UInt32(LMGetKbdType())
        return withExtendedLifetime(data) {
            let layout = UnsafeRawPointer(bytes).assumingMemoryBound(to: UCKeyboardLayout.self)
            var labels: [UInt16: String] = [:]
            var buffer = [UniChar](repeating: 0, count: 16)
            let capacity = buffer.count
            for keyCode in UInt16(0)..<128 {
                var length = 0
                var deadKeyState: UInt32 = 0
                let status = UCKeyTranslate(layout, keyCode, UInt16(kUCKeyActionDisplay), 0,
                    keyboardType, OptionBits(kUCKeyTranslateNoDeadKeysMask), &deadKeyState,
                    capacity, &length, &buffer)
                guard status == noErr, length > 0 else { continue }
                let label = String(utf16CodeUnits: buffer, count: length)
                guard label.unicodeScalars.allSatisfy({
                    !CharacterSet.controlCharacters.contains($0) && $0.properties.generalCategory != .privateUse
                }) else { continue }
                labels[keyCode] = label.uppercased()
            }
            return labels
        }
    }
}
