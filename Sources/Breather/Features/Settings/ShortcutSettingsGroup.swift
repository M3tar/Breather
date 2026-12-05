import AppKit
import SwiftUI

struct ShortcutSettingsGroup: View {
    @ObservedObject private var localizationRefresh = LocalizationRefresh.shared
    @ObservedObject var controller: ShortcutController

    var body: some View {
        let _ = localizationRefresh.revision
        SettingsGroup(L.tr("快捷键"), help: L.tr("点击右侧键位，按下含 ⌘、⌥ 或 ⌃ 的组合键，也可以单独按一个功能键（如 F5）。按 Delete 清除，按 Esc 取消。"),
                      helpIdentifier: "shortcut-settings-help") {
            ForEach(ShortcutAction.allCases, id: \.self) { action in
                let name = L.tr(action.titleKey)
                let isUnavailable = controller.unavailable.contains(action)
                let error = controller.recording == action ? errorMessage(for: action) : nil
                SettingsRow(title: name, supportingText: error, supportingTextPlacement: .besideControl) {
                    HStack(spacing: 7) {
                        if controller.bindings[action] != nil {
                            Button {
                                controller.clear(action)
                            } label: {
                                Image(systemName: "arrow.counterclockwise")
                            }
                            .buttonStyle(.borderless)
                            .foregroundStyle(.secondary)
                            .opacity(controller.recording == action ? 0 : 1)
                            .allowsHitTesting(controller.recording != action)
                            .disabled(controller.recording == action)
                            .accessibilityHidden(controller.recording == action)
                            .help(L.tr("恢复默认"))
                            .accessibilityLabel(String(format: L.tr("清除“%@”的快捷键"), name))
                        }
                        if isUnavailable {
                            Text(L.tr("当前不可用")).font(.caption).foregroundStyle(.secondary)
                        }
                        ShortcutRecordingField(controller: controller, action: action)
                            .fixedSize()
                            .alignmentGuide(.settingsFieldLeading) { $0[.leading] }
                    }
                    .alignmentGuide(.settingsFieldLeading) { dimensions in
                        isUnavailable ? dimensions[.leading] : dimensions[.settingsFieldLeading]
                    }
                }
                .onChange(of: error) {
                    guard let error else { return }
                    NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested,
                                         userInfo: [.announcement: error,
                                                    .priority: NSAccessibilityPriorityLevel.medium.rawValue])
                }
            }
        }
        .onDisappear { controller.cancelRecording() }
    }

    private func errorMessage(for action: ShortcutAction) -> String? {
        guard let error = controller.error else { return nil }
        switch error {
        case .needsModifier:
            return L.tr("请加上 ⌘、⌥ 或 ⌃。")
        case .unavailable:
            return L.tr("此快捷键不可用。")
        case let .duplicate(owner):
            guard let attempted = controller.bindings[owner] else { return nil }
            let name = L.tr(owner.titleKey)
            if let old = controller.activeBinding(for: action) {
                return String(format: L.tr("%1$@ 已用于“%2$@”。%3$@ 仍有效。"),
                              attempted.displayString, name, old.displayString)
            }
            return String(format: L.tr("%1$@ 已用于“%2$@”。"), attempted.displayString, name)
        }
    }
}

private struct ShortcutRecordingField: NSViewRepresentable {
    @ObservedObject private var localizationRefresh = LocalizationRefresh.shared
    @ObservedObject var controller: ShortcutController
    let action: ShortcutAction

    func makeNSView(context: Context) -> ShortcutRecorderButton {
        ShortcutRecorderButton(controller: controller, shortcut: action)
    }

    func updateNSView(_ view: ShortcutRecorderButton, context: Context) {
        let _ = localizationRefresh.revision
        view.refresh()
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: ShortcutRecorderButton, context: Context) -> CGSize? {
        nsView.intrinsicContentSize
    }

    static func dismantleNSView(_ view: ShortcutRecorderButton, coordinator: ()) { view.endRecording() }
}

/// Keep a local event monitor only while this window's recorder is active. AppKit sends
/// Command combinations to menus before first responders, so keyDown alone misses them.
private final class ShortcutRecorderButton: NSButton {
    private let controller: ShortcutController
    private let shortcut: ShortcutAction
    private var monitor: Any?
    private var keyboardFocus = false
    private var preferredWidth: CGFloat = 96
    private var recording: Bool { controller.recording == shortcut }

    init(controller: ShortcutController, shortcut: ShortcutAction) {
        self.controller = controller
        self.shortcut = shortcut
        super.init(frame: .zero)
        bezelStyle = .rounded
        controlSize = .regular
        font = .systemFont(ofSize: NSFont.systemFontSize)
        focusRingType = .none
        target = self
        action = #selector(startRecording)
        setAccessibilityIdentifier("shortcut-recorder-\(shortcut.rawValue)")
        refresh()
    }

    required init?(coder: NSCoder) { nil }
    override var acceptsFirstResponder: Bool { true }
    // This control records keyboard input, so include it in the window's key loop
    // even when macOS limits Tab navigation to text fields and lists.
    override var canBecomeKeyView: Bool { isEnabled && window != nil && !isHiddenOrHasHiddenAncestor }
    override var intrinsicContentSize: NSSize { NSSize(width: preferredWidth, height: super.intrinsicContentSize.height) }

    func refresh() {
        let name = L.tr(shortcut.titleKey)
        let saved = controller.bindings[shortcut]?.displayString
        let prompt = L.tr("按下快捷键…")
        let value = saved ?? L.tr("未设置")
        let label = recording ? prompt : value
        let valueFont = NSFont.systemFont(ofSize: NSFont.systemFontSize)
        let promptFont = NSFont.systemFont(ofSize: 12)
        // Reserve both titles in advance; changing modes keeps the click target still.
        preferredWidth = max(96, ceil(max((prompt as NSString).size(withAttributes: [.font: promptFont]).width,
                                           (value as NSString).size(withAttributes: [.font: valueFont]).width)) + 16)
        let color: NSColor = recording || saved == nil ? .secondaryLabelColor : .labelColor
        attributedTitle = NSAttributedString(string: label, attributes: [.foregroundColor: color, .font: recording ? promptFont : valueFont])
        setAccessibilityLabel(String(format: L.tr("%@的快捷键"), name))
        setAccessibilityValue(label)
        invalidateIntrinsicContentSize()
        needsDisplay = true
        if !recording { stopMonitoring() }
    }

    // Start on click without running NSButton's pressed/highlight animation.
    override func mouseDown(with event: NSEvent) {
        guard isEnabled else { return }
        startRecording()
        keyboardFocus = false
        needsDisplay = true
    }

    override func performClick(_ sender: Any?) { startRecording() }

    override func keyDown(with event: NSEvent) {
        let bareKey = event.modifierFlags.intersection([.command, .control, .option, .shift]).isEmpty
        if !recording, bareKey, [36, 76, 49].contains(event.keyCode) {
            if !event.isARepeat { startRecording() }
            return
        }
        super.keyDown(with: event)
    }

    @objc private func startRecording() {
        guard isEnabled, let window, window.makeFirstResponder(self) else { return }
        controller.beginRecording(shortcut)
        if monitor == nil {
            monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown]) { [weak self] event in
                let handled = MainActor.assumeIsolated { self?.consume(event) ?? false }
                return handled ? nil : event
            }
        }
        refresh()
    }

    private func consume(_ event: NSEvent) -> Bool {
        guard recording, let window else { return false }
        if event.type != .keyDown {
            if event.window !== window || !bounds.contains(convert(event.locationInWindow, from: nil)) {
                endRecording()
            }
            return false
        }
        guard event.window === window, window.firstResponder === self else { return false }
        if event.keyCode == 48, event.modifierFlags.intersection([.command, .control, .option]).isEmpty {
            return false
        }
        controller.record(event)
        refresh()
        return true
    }

    override func becomeFirstResponder() -> Bool {
        let accepted = super.becomeFirstResponder()
        if accepted { keyboardFocus = true; needsDisplay = true }
        return accepted
    }

    override func resignFirstResponder() -> Bool {
        let resigned = super.resignFirstResponder()
        if resigned {
            keyboardFocus = false
            endRecording()
            needsDisplay = true
        }
        return resigned
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        if recording {
            NSColor.labelColor.withAlphaComponent(0.07).setFill()
            NSBezierPath(roundedRect: bounds, xRadius: 6, yRadius: 6).fill()
        }
        if keyboardFocus, window?.firstResponder === self {
            NSColor.secondaryLabelColor.setStroke()
            let outline = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 6, yRadius: 6)
            outline.lineWidth = 1.5
            outline.stroke()
        }
    }

    func endRecording() {
        stopMonitoring()
        if recording { controller.cancelRecording() }
    }

    private func stopMonitoring() {
        if let monitor { NSEvent.removeMonitor(monitor); self.monitor = nil }
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        if let window {
            NotificationCenter.default.removeObserver(self, name: nil, object: window)
            endRecording()
        }
        super.viewWillMove(toWindow: newWindow)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard let window else { return }
        for name in [NSWindow.didResignKeyNotification, NSWindow.willCloseNotification, NSWindow.didMiniaturizeNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(windowLostFocus), name: name, object: window)
        }
    }

    @objc private func windowLostFocus() { endRecording() }
}
