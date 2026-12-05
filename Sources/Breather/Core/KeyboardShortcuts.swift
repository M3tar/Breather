import AppKit
import Carbon.HIToolbox
import Combine

enum ShortcutAction: String, CaseIterable, Codable {
    case rest, pause, restart, popover

    var titleKey: String {
        switch self {
        case .rest: "立即休息"
        case .pause: "暂停 / 继续计时"
        case .restart: "重新开始工作计时"
        case .popover: "显示或隐藏菜单栏浮窗"
        }
    }
}

enum ShortcutRecordingError: Equatable {
    case needsModifier
    case unavailable
    case duplicate(ShortcutAction)
}

struct ShortcutBinding: Hashable, Codable {
    let keyCode: UInt16
    let modifiers: UInt
    private(set) var keyLabel: String

    private static let supported: NSEvent.ModifierFlags = [.control, .option, .shift, .command]
    private static let functionKeys: [Int] = [
        kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10,
        kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20
    ]
    private static let specialKeys: [Int: String] = [
        kVK_Return: "↩", kVK_ANSI_KeypadEnter: "⌤", kVK_Tab: "⇥", kVK_Space: "␣",
        kVK_Delete: "⌫", kVK_ForwardDelete: "⌦", kVK_Escape: "⎋",
        kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓"
    ]

    init(keyCode: UInt16, flags: NSEvent.ModifierFlags, keyLabel: String) {
        self.keyCode = keyCode
        modifiers = flags.intersection(Self.supported).rawValue
        self.keyLabel = keyLabel
    }

    @MainActor init?(event: NSEvent, layout: [UInt16: String]) {
        let code = Int(event.keyCode)
        let label: String
        if let index = Self.functionKeys.firstIndex(of: code) {
            label = "F\(index + 1)"
        } else if let special = Self.specialKeys[code] {
            label = special
        } else if let translated = layout[event.keyCode] {
            label = translated
        } else {
            let text = event.characters(byApplyingModifiers: []) ?? event.charactersIgnoringModifiers ?? ""
            guard !text.isEmpty, text.unicodeScalars.allSatisfy({ $0.value >= 32 && $0.value < 0xF700 }) else { return nil }
            label = text.uppercased()
        }
        self.init(keyCode: event.keyCode, flags: event.modifierFlags, keyLabel: label)
    }

    func labeled(using layout: [UInt16: String]) -> Self {
        let code = Int(keyCode)
        guard Self.specialKeys[code] == nil, !Self.functionKeys.contains(code),
              let label = layout[keyCode] else { return self }
        var copy = self
        copy.keyLabel = label
        return copy
    }

    // Registrations refer to physical keys. Two labels from different keyboard layouts
    // can describe the same registration.
    static func == (lhs: Self, rhs: Self) -> Bool { lhs.keyCode == rhs.keyCode && lhs.modifiers == rhs.modifiers }
    func hash(into hasher: inout Hasher) {
        hasher.combine(keyCode)
        hasher.combine(modifiers)
    }
    var flags: NSEvent.ModifierFlags { NSEvent.ModifierFlags(rawValue: modifiers) }
    var displayString: String {
        var result = ""
        if flags.contains(.control) { result += "⌃" }
        if flags.contains(.option) { result += "⌥" }
        if flags.contains(.shift) { result += "⇧" }
        if flags.contains(.command) { result += "⌘" }
        return result + keyLabel
    }

    var validationError: ShortcutRecordingError? {
        guard !keyLabel.isEmpty, flags.subtracting(Self.supported).isEmpty,
              keyCode < 128 else { return .unavailable }
        if !Self.functionKeys.contains(Int(keyCode)), flags.intersection([.command, .control, .option]).isEmpty {
            return .needsModifier
        }
        // System-wide commands that can be captured before a recorder ever sees
        // the event, and common editing commands that must stay app-local.
        if Self.reservedCommands.contains(where: { $0.flags == flags && $0.labels.contains(keyLabel) }) { return .unavailable }
        return nil
    }
    private static let reservedCommands: [(flags: NSEvent.ModifierFlags, labels: Set<String>)] = [
        (.command, ["A", "C", "V", "X", "Z", "Q", "W", "S", "N", "O", "F", "H", "M", "P", "⇥", "␣"]),
        ([.command, .shift], ["Z", "V", "S", "Q", "⇥"]),
        ([.command, .option], ["⎋"]),
        ([.command, .control], ["Q"]),
        ([.command, .option, .shift], ["V"])
    ]

}

@MainActor
protocol ShortcutRegistering: AnyObject {
    var onEvent: ((UInt32, Bool) -> Void)? { get set }
    func register(_ binding: ShortcutBinding) -> UInt32?
    func unregister(_ id: UInt32)
    func stop()
}

@MainActor
final class ShortcutController: ObservableObject {
    static let shared = ShortcutController(defaults: .standard, registrar: CarbonShortcutRegistrar())

    @Published private(set) var bindings: [ShortcutAction: ShortcutBinding] = [:]
    @Published private(set) var unavailable: Set<ShortcutAction> = []
    @Published private(set) var recording: ShortcutAction?
    @Published private(set) var error: ShortcutRecordingError?
    var onTrigger: ((ShortcutAction) -> Void)?

    private let defaults: UserDefaults
    private let registrar: any ShortcutRegistering
    private let layoutLabels: @MainActor () -> [UInt16: String]
    private var currentLabels: [UInt16: String] = [:]
    private var layoutObserver: AnyCancellable?
    private var registrations: [ShortcutAction: UInt32] = [:]
    private var pressed: Set<UInt32> = []
    private var started = false

    init(defaults: UserDefaults, registrar: any ShortcutRegistering,
         layoutLabels: @escaping @MainActor () -> [UInt16: String] = ShortcutKeyboardLayout.currentLabels) {
        self.layoutLabels = layoutLabels
        self.defaults = defaults
        self.registrar = registrar
    }

    private func preferenceKey(_ action: ShortcutAction) -> String { "keyboardShortcut." + action.rawValue }

    func start() {
        guard !started else { return }
        started = true
        registrar.onEvent = { [weak self] id, isDown in self?.receive(id: id, isDown: isDown) }
        let changed = Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String)
        layoutObserver = DistributedNotificationCenter.default().publisher(for: changed)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.keyboardLayoutDidChange() }
        keyboardLayoutDidChange()
    }

    func keyboardLayoutDidChange() {
        guard started else { return }
        currentLabels = layoutLabels()
        for action in ShortcutAction.allCases {
            guard let data = defaults.data(forKey: preferenceKey(action)),
                  let captured = try? JSONDecoder().decode(ShortcutBinding.self, from: data) else { continue }
            let value = captured.labeled(using: currentLabels)
            bindings[action] = value
            if value.validationError != nil {
                releaseRegistration(for: action)
                unavailable.insert(action)
            } else if registrations[action] == nil {
                if let id = registrar.register(value) {
                    registrations[action] = id
                    unavailable.remove(action)
                } else {
                    unavailable.insert(action)
                }
            }
        }
    }

    func stop() {
        cancelRecording()
        started = false
        layoutObserver = nil
        registrar.onEvent = nil
        registrar.stop()
        registrations.removeAll()
        pressed.removeAll()
        unavailable.removeAll()
        bindings.removeAll()
    }

    func activeBinding(for action: ShortcutAction) -> ShortcutBinding? {
        registrations[action] != nil ? bindings[action] : nil
    }

    func beginRecording(_ action: ShortcutAction) {
        error = nil
        recording = action
    }

    func cancelRecording() {
        error = nil
        recording = nil
    }

    func clear(_ action: ShortcutAction) {
        releaseRegistration(for: action)
        bindings.removeValue(forKey: action)
        unavailable.remove(action)
        defaults.removeObject(forKey: preferenceKey(action))
        if recording == action { cancelRecording() }
    }

    func record(_ event: NSEvent) {
        guard recording != nil, event.type == .keyDown, !event.isARepeat else { return }
        guard let value = ShortcutBinding(event: event, layout: currentLabels) else {
            error = .unavailable
            return
        }
        if value.modifiers == 0 {
            if Int(value.keyCode) == kVK_Escape { cancelRecording(); return }
            if [kVK_Delete, kVK_ForwardDelete].contains(Int(value.keyCode)), let recording {
                clear(recording)
                return
            }
        }
        submit(value)
    }

    private func receive(id: UInt32, isDown: Bool) {
        guard isDown else {
            pressed.remove(id)
            return
        }
        guard let action = registrations.first(where: { $0.value == id })?.key,
              pressed.insert(id).inserted else { return }
        if recording != nil {
            if let binding = bindings[action] { submit(binding) }
        } else {
            onTrigger?(action)
        }
    }

    private func submit(_ value: ShortcutBinding) {
        guard started, let action = recording else { return }
        if let invalid = value.validationError { error = invalid; return }
        if let other = ShortcutAction.allCases.first(where: { $0 != action && bindings[$0] == value }) {
            error = .duplicate(other)
            return
        }
        if activeBinding(for: action) == value {
            cancelRecording()
            return
        }
        // Acquire the new combination first. If macOS refuses it, the old one
        // stays registered and the persisted preference stays intact.
        guard let data = try? JSONEncoder().encode(value), let id = registrar.register(value) else {
            error = .unavailable
            return
        }
        releaseRegistration(for: action)
        registrations[action] = id
        bindings[action] = value
        unavailable.remove(action)
        defaults.set(data, forKey: preferenceKey(action))
        cancelRecording()
    }

    private func releaseRegistration(for action: ShortcutAction) {
        guard let old = registrations.removeValue(forKey: action) else { return }
        registrar.unregister(old)
        pressed.remove(old)
    }
}
