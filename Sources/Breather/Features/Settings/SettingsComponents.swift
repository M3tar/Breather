import AppKit
import SwiftUI

enum SettingsWindowMetrics {
    static let minimumSize = CGSize(width: 760, height: 560)
    static let defaultSize = CGSize(width: 1080, height: 720)
    static let contentMaxWidth: CGFloat = 840
    static let contentHorizontalPadding: CGFloat = 20
}

enum SettingsFooterMetrics {
    static let height: CGFloat = 40
}

struct SettingsWindowInitialFocus: NSViewRepresentable {
    func makeNSView(context: Context) -> SettingsInitialFocusView {
        SettingsInitialFocusView()
    }

    func updateNSView(_ nsView: SettingsInitialFocusView, context: Context) {
        nsView.focusSidebarIfNeeded()
    }
}

/// Keeps fields out of editing until the native settings sidebar is ready to take focus.
final class SettingsInitialFocusView: NSView {
    private var needsInitialFocus = true
    private weak var sidebar: NSTableView?

    override var acceptsFirstResponder: Bool { true }
    override var canBecomeKeyView: Bool { false }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        NotificationCenter.default.removeObserver(self)
        if let window,
           window.initialFirstResponder === self || window.initialFirstResponder === sidebar {
            window.initialFirstResponder = nil
        }
        sidebar = nil
        super.viewWillMove(toWindow: newWindow)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard let window else { return }
        needsInitialFocus = true
        window.initialFirstResponder = self
        NotificationCenter.default.addObserver(
            self, selector: #selector(windowDidBecomeKey),
            name: NSWindow.didBecomeKeyNotification, object: window
        )
        NotificationCenter.default.addObserver(
            self, selector: #selector(windowWillClose),
            name: NSWindow.willCloseNotification, object: window
        )
        if window.isKeyWindow {
            windowDidBecomeKey()
        }
        // SwiftUI may attach this background before creating the List's native table.
        DispatchQueue.main.async { [weak self] in
            self?.focusSidebarIfNeeded()
        }
    }

    @objc private func windowDidBecomeKey() {
        focusSidebarIfNeeded()
    }

    @objc private func windowWillClose() {
        needsInitialFocus = true
        focusSidebarIfNeeded()
    }

    func focusSidebarIfNeeded() {
        guard needsInitialFocus, let window,
              let contentView = window.contentView,
              let sidebar = findSidebar(in: contentView) else { return }
        self.sidebar = sidebar
        window.initialFirstResponder = sidebar
        needsInitialFocus = false
        if !window.makeFirstResponder(sidebar) {
            needsInitialFocus = true
        }
    }

    private func findSidebar(in view: NSView) -> NSTableView? {
        // The settings navigation sidebar is the window's only native List.
        if let table = view as? NSTableView {
            return table
        }
        for subview in view.subviews {
            if let table = findSidebar(in: subview) {
                return table
            }
        }
        return nil
    }
}

struct SettingsScreenContainer<Content: View>: View {
    @ViewBuilder let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                content
            }
            .padding(.horizontal, SettingsWindowMetrics.contentHorizontalPadding)
            .padding(.vertical, 18)
            .frame(maxWidth: SettingsWindowMetrics.contentMaxWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .scrollDismissesKeyboard(.immediately)
        .background(Color(nsColor: .windowBackgroundColor))
    }
}

struct SettingsGroup<Content: View>: View {
    let title: String
    let help: String?
    let helpIdentifier: String
    @ViewBuilder let content: Content

    init(_ title: String, help: String? = nil, helpIdentifier: String = "settings-help", @ViewBuilder content: () -> Content) {
        self.help = help
        self.helpIdentifier = helpIdentifier
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: SettingsRowMetrics.helpIconSpacing) {
                Text(title).font(.headline)
                if let help {
                    SettingsHelp(message: help, identifier: helpIdentifier)
                        .frame(width: 18, height: 18)
                        .alignmentGuide(.firstTextBaseline) { dimensions in
                            dimensions.height / 2 + NSFont.systemFont(ofSize: NSFont.systemFontSize).capHeight / 2
                        }
                }
            }

            GroupBox {
                VStack(spacing: 0) {
                    content
                }
                .padding(.vertical, 2)
            }
            .groupBoxStyle(.automatic)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

enum SettingsRowRole {
    case standalone
    case dependent
}

enum SettingsRowMetrics {
    static let horizontalInset: CGFloat = 14
    static let verticalInset: CGFloat = 10
    static let supportingTextSpacing: CGFloat = 3
    static let helpIconSpacing: CGFloat = 4
    static let dependentIndent: CGFloat = 20
    static let dependentTopInset: CGFloat = 4
    static let guideInset: CGFloat = 18
    static let guideWidth: CGFloat = 8
    static let guideHeight: CGFloat = 20
}

// The visible field may have an accessory ahead of it in the control group.
private enum SettingsFieldLeading: AlignmentID {
    static func defaultValue(in dimensions: ViewDimensions) -> CGFloat { dimensions[.leading] }
}

extension HorizontalAlignment {
    static let settingsFieldLeading = HorizontalAlignment(SettingsFieldLeading.self)
}

enum SettingsSupportingTextPlacement {
    case belowLabel
    case belowRow
    case besideControl
}

struct SettingsRow<Control: View, Accessory: View>: View {
    let title: String
    let description: String?
    let role: SettingsRowRole
    let supportingText: String?
    let supportingTextPlacement: SettingsSupportingTextPlacement
    let onSupportingTextHover: (Bool) -> Void
    let accessorySpacing: CGFloat
    let bottomInset: CGFloat
    @ViewBuilder let accessory: Accessory
    @ViewBuilder let control: Control

    init(
        title: String,
        description: String? = nil,
        role: SettingsRowRole = .standalone,
        bottomInset: CGFloat = SettingsRowMetrics.verticalInset,
        supportingText: String? = nil,
        supportingTextPlacement: SettingsSupportingTextPlacement = .belowLabel,
        onSupportingTextHover: @escaping (Bool) -> Void = { _ in },
        accessorySpacing: CGFloat = 16,
        @ViewBuilder accessory: () -> Accessory,
        @ViewBuilder control: () -> Control
    ) {
        self.title = title
        self.description = description
        self.role = role
        self.bottomInset = bottomInset
        self.supportingText = supportingText
        self.supportingTextPlacement = supportingTextPlacement
        self.onSupportingTextHover = onSupportingTextHover
        self.accessorySpacing = accessorySpacing
        self.accessory = accessory()
        self.control = control()
    }

    var body: some View {
        SettingsRowLayout(supportingTextPlacement: supportingTextPlacement) {
            label
            control
                .fixedSize(horizontal: true, vertical: false)
            if let supportingText {
                Text(supportingText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(supportingTextPlacement == .besideControl ? .trailing : .leading)
                    .onHover(perform: onSupportingTextHover)
            }
        }
        .padding(.leading, SettingsRowMetrics.horizontalInset
                 + (role == .dependent ? SettingsRowMetrics.dependentIndent : 0))
        .padding(.trailing, SettingsRowMetrics.horizontalInset)
        .padding(.top, role == .dependent ? SettingsRowMetrics.dependentTopInset : SettingsRowMetrics.verticalInset)
        .padding(.bottom, bottomInset)
        .overlay(alignment: .topLeading) {
            if role == .dependent {
                SettingsDependencyGuide()
                    .stroke(Color(nsColor: .separatorColor), style: StrokeStyle(lineWidth: 1, lineCap: .round))
                    .frame(width: SettingsRowMetrics.guideWidth, height: SettingsRowMetrics.guideHeight)
                    .offset(x: SettingsRowMetrics.guideInset, y: -8)
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
            }
        }
    }

    private var label: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: accessorySpacing) {
                Text(title)
                    .font(.body)
                accessory
            }

            if let description {
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

extension SettingsRow where Accessory == EmptyView {
    init(
        title: String,
        description: String? = nil,
        role: SettingsRowRole = .standalone,
        bottomInset: CGFloat = SettingsRowMetrics.verticalInset,
        supportingText: String? = nil,
        supportingTextPlacement: SettingsSupportingTextPlacement = .belowLabel,
        onSupportingTextHover: @escaping (Bool) -> Void = { _ in },
        @ViewBuilder control: () -> Control
    ) {
        self.init(title: title, description: description, role: role, bottomInset: bottomInset,
                  supportingText: supportingText, supportingTextPlacement: supportingTextPlacement,
                  onSupportingTextHover: onSupportingTextHover,
                  accessory: { EmptyView() }, control: control)
    }
}

private struct SettingsDependencyGuide: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        return path
    }
}

/// Reposition the same label and control when a row needs to wrap. Duplicating
/// them in ViewThatFits would recreate native controls when the selection grows.
struct SettingsRowLayout: Layout {
    var supportingTextPlacement: SettingsSupportingTextPlacement = .belowLabel
    private let horizontalSpacing: CGFloat = 38
    private let verticalSpacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = measure(width: proposal.width, subviews: subviews)
        let mainHeight = max(sizes.label.height, sizes.control.height)
        let footerHeight = sizes.supporting.map { SettingsRowMetrics.supportingTextSpacing + $0.height } ?? 0
        if supportingTextPlacement == .besideControl, let hint = sizes.supporting {
            let height = sizes.stacked ? sizes.label.height + verticalSpacing + sizes.control.height : mainHeight
            return CGSize(width: sizes.width, height: sizes.inline ? max(height, hint.height) : height + 6 + hint.height)
        }
        if supportingTextPlacement == .belowRow {
            let rowHeight = sizes.stacked ? sizes.label.height + verticalSpacing + sizes.control.height : mainHeight
            return CGSize(width: sizes.width, height: rowHeight + footerHeight)
        }
        let height = sizes.stacked
            ? sizes.label.height + footerHeight + verticalSpacing + sizes.control.height
            : max(mainHeight, (mainHeight + sizes.label.height) / 2 + footerHeight)
        return CGSize(width: sizes.width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let sizes = measure(width: bounds.width, subviews: subviews)
        // A field hint follows its label; an option note follows the complete row.
        let mainHeight = max(sizes.label.height, sizes.control.height)
        let footerHeight = sizes.supporting.map { SettingsRowMetrics.supportingTextSpacing + $0.height } ?? 0
        let mainMidY = sizes.supporting == nil ? bounds.midY : bounds.minY + mainHeight / 2
        let labelY = sizes.stacked ? bounds.minY : mainMidY - sizes.label.height / 2
        let controlY = sizes.stacked
            ? bounds.minY + sizes.label.height
                + (supportingTextPlacement == .belowLabel ? footerHeight : 0) + verticalSpacing
            : mainMidY - sizes.control.height / 2
        subviews[0].place(at: CGPoint(x: bounds.minX, y: labelY), anchor: .topLeading,
                          proposal: ProposedViewSize(sizes.label))
        subviews[1].place(at: CGPoint(x: bounds.maxX - sizes.control.width, y: controlY), anchor: .topLeading,
                          proposal: ProposedViewSize(sizes.control))
        if let supporting = sizes.supporting {
            if supportingTextPlacement == .besideControl {
                let control = subviews[1].dimensions(in: ProposedViewSize(sizes.control))
                let fieldLeading = bounds.maxX - sizes.control.width + control[.settingsFieldLeading]
                let x = sizes.inline ? fieldLeading - 8 : bounds.maxX
                let y = sizes.inline ? mainMidY - supporting.height / 2 : controlY + sizes.control.height + 6
                subviews[2].place(at: CGPoint(x: x, y: y), anchor: .topTrailing, proposal: ProposedViewSize(supporting))
                return
            }
            let supportingY = supportingTextPlacement == .belowRow
                ? max(labelY + sizes.label.height, controlY + sizes.control.height)
                : labelY + sizes.label.height
            subviews[2].place(at: CGPoint(x: bounds.minX,
                y: supportingY + SettingsRowMetrics.supportingTextSpacing), anchor: .topLeading,
                proposal: ProposedViewSize(supporting))
        }
    }

    private func measure(width: CGFloat?, subviews: Subviews) -> (width: CGFloat, label: CGSize, control: CGSize, stacked: Bool, supporting: CGSize?, inline: Bool) {
        let labelIdeal = subviews[0].sizeThatFits(.unspecified)
        let control = subviews[1].sizeThatFits(.unspecified)
        let idealWidth = labelIdeal.width + horizontalSpacing + control.width
        let available = width.flatMap { $0.isFinite ? $0 : nil } ?? idealWidth
        let stacked = available < idealWidth
        let labelWidth = stacked ? available : max(0, available - horizontalSpacing - control.width)
        let label = subviews[0].sizeThatFits(ProposedViewSize(width: labelWidth, height: nil))
        if supportingTextPlacement == .besideControl, subviews.count > 2 {
            let hint = subviews[2].sizeThatFits(.unspecified)
            let inline = idealWidth + 8 + hint.width <= available
            let size = inline ? hint : subviews[2].sizeThatFits(ProposedViewSize(width: available, height: nil))
            return (available, label, control, stacked, size, inline)
        }
        let supportingWidth = supportingTextPlacement == .belowRow ? available : labelWidth
        let supporting = subviews.count > 2
            ? subviews[2].sizeThatFits(ProposedViewSize(width: supportingWidth, height: nil)) : nil
        return (available, label, control, stacked, supporting, false)
    }
}

struct SettingsDivider: View {
    var body: some View {
        Divider()
            .padding(.leading, 14)
            .padding(.trailing, 14)
    }
}

struct SettingsSwitch: View {
    let title: String
    @Binding var isOn: Bool

    init(_ title: String, isOn: Binding<Bool>) {
        self.title = title
        _isOn = isOn
    }

    var body: some View {
        Toggle(title, isOn: $isOn)
            .labelsHidden()
            .toggleStyle(.switch)
            .controlSize(.small)
    }
}

struct SoundEffectControl: View {
    @Binding var selection: RestSoundEffect
    let onPreview: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            SettingsMenuPicker(L.tr("提示音"), selection: $selection, options:
                RestSoundEffect.fixedCases.map { SettingsMenuOption(value: $0, title: $0.title) }
                + [SettingsMenuOption(value: .random, title: RestSoundEffect.random.title, separatorBefore: true),
                   SettingsMenuOption(value: .none, title: RestSoundEffect.none.title)]
            )
            .fixedSize()

            Button(action: onPreview) {
                Image(systemName: "play.circle")
                    .font(.title3)
            }
            .buttonStyle(.plain)
            .disabled(selection == .none)
            .help(L.tr("播放提示音"))
            .accessibilityLabel(L.tr("播放提示音"))
        }
    }
}

struct DurationStepper: View {
    @Binding var value: Int
    let range: ClosedRange<Int>
    let unit: String

    var body: some View {
        HStack(spacing: 6) {
            NumericTextField(value: $value, range: range)
                .frame(minWidth: 48, idealWidth: 54, minHeight: 22)

            Text(unit)
                .foregroundStyle(.secondary)
                .fixedSize()

            NativeStepper(value: $value, range: range)
        }
        .fixedSize(horizontal: true, vertical: false)
    }
}

private struct NativeStepper: NSViewRepresentable {
    @Binding var value: Int
    let range: ClosedRange<Int>

    func makeNSView(context: Context) -> EditingAwareStepper {
        let stepper = EditingAwareStepper()
        stepper.minValue = Double(range.lowerBound)
        stepper.maxValue = Double(range.upperBound)
        stepper.increment = 1
        stepper.intValue = Int32(value)
        stepper.controlSize = .small
        stepper.target = context.coordinator
        stepper.action = #selector(Coordinator.valueChanged(_:))
        return stepper
    }

    func updateNSView(_ stepper: EditingAwareStepper, context: Context) {
        context.coordinator.parent = self
        stepper.minValue = Double(range.lowerBound)
        stepper.maxValue = Double(range.upperBound)
        stepper.intValue = Int32(value)
        stepper.isEnabled = range.lowerBound < range.upperBound
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    @MainActor
    final class Coordinator: NSObject {
        var parent: NativeStepper

        init(parent: NativeStepper) {
            self.parent = parent
        }

        @objc func valueChanged(_ sender: NSStepper) {
            parent.value = Int(sender.intValue)
        }
    }

    final class EditingAwareStepper: NSStepper {
        override func mouseDown(with event: NSEvent) {
            window?.makeFirstResponder(nil)
            super.mouseDown(with: event)
        }
    }
}

private struct NumericTextField: NSViewRepresentable {
    @Binding var value: Int
    let range: ClosedRange<Int>

    func makeNSView(context: Context) -> NSTextField {
        let textField = SelectAllNumericTextField()
        textField.focusRingType = .none
        textField.delegate = context.coordinator
        textField.alignment = .right
        textField.bezelStyle = .roundedBezel
        textField.controlSize = .small
        textField.font = .monospacedDigitSystemFont(
            ofSize: NSFont.smallSystemFontSize,
            weight: .regular
        )
        textField.stringValue = "\(value)"
        return textField
    }

    func updateNSView(_ textField: NSTextField, context: Context) {
        context.coordinator.parent = self
        guard textField.currentEditor() == nil else {
            return
        }
        textField.stringValue = "\(value)"
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    static func dismantleNSView(_ textField: NSTextField, coordinator: Coordinator) {
        (textField as? SelectAllNumericTextField)?.stopMonitoringExternalClicks()
    }

    @MainActor
    final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: NumericTextField

        init(parent: NumericTextField) {
            self.parent = parent
        }

        func controlTextDidEndEditing(_ notification: Notification) {
            guard let textField = notification.object as? NSTextField else {
                return
            }
            commit(textField)
        }

        func control(
            _ control: NSControl,
            textView: NSTextView,
            doCommandBy commandSelector: Selector
        ) -> Bool {
            guard commandSelector == #selector(NSResponder.insertNewline(_:)),
                  let textField = control as? NSTextField else {
                return false
            }

            if let window = textField.window {
                // Ending editing commits through controlTextDidEndEditing exactly once.
                window.makeFirstResponder(nil)
            } else {
                commit(textField)
            }
            return true
        }

        private func commit(_ textField: NSTextField) {
            // Validate the whole edit. Removing punctuation could turn 60.5 into 605
            // or -120 into 120. Invalid edits keep the last accepted value.
            let text = textField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty,
                  text.utf8.allSatisfy({ (48...57).contains($0) }),
                  let parsedValue = Int(text) else {
                textField.stringValue = "\(parent.value)"
                return
            }

            let committedValue = clamped(parsedValue)
            parent.value = committedValue
            // The binding may apply a cross-field constraint (for example a minimum duration).
            textField.stringValue = "\(parent.value)"
        }

        private func clamped(_ input: Int) -> Int {
            min(max(input, parent.range.lowerBound), parent.range.upperBound)
        }
    }
}

private final class NumericFieldEditor: NSTextView {
    // Share the same pointer while hovering the idle field and its active editor.
    static let blueIBeam: NSCursor = {
        let size = NSSize(width: 16, height: 20)
        let image = NSImage(size: size, flipped: false) { _ in
            let path = NSBezierPath()
            for (start, end) in [(NSPoint(x: 8, y: 3), NSPoint(x: 8, y: 17)),
                                 (NSPoint(x: 5, y: 3), NSPoint(x: 11, y: 3)),
                                 (NSPoint(x: 5, y: 17), NSPoint(x: 11, y: 17))] {
                path.move(to: start)
                path.line(to: end)
            }
            path.lineCapStyle = .round
            NSColor.white.setStroke()
            path.lineWidth = 3
            path.stroke()
            NSColor.systemBlue.setStroke()
            path.lineWidth = 1.5
            path.stroke()
            return true
        }
        return NSCursor(image: image, hotSpot: NSPoint(x: 8, y: 10))
    }()

    override func resetCursorRects() {
        addCursorRect(visibleRect, cursor: Self.blueIBeam)
    }
}

private final class NumericEditingCell: NSTextFieldCell {
    private lazy var editor: NumericFieldEditor = {
        let editor = NumericFieldEditor()
        editor.isFieldEditor = true
        editor.insertionPointColor = .systemBlue
        return editor
    }()

    override func fieldEditor(for controlView: NSView) -> NSTextView? { editor }
}

final class SelectAllNumericTextField: NSTextField {
    override class var cellClass: AnyClass? {
        get { NumericEditingCell.self }
        set { super.cellClass = newValue }
    }

    override func resetCursorRects() {
        addCursorRect(visibleRect, cursor: NumericFieldEditor.blueIBeam)
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard currentEditor() != nil else { return }
        NSColor.systemBlue.setStroke()
        let outline = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 5, yRadius: 5)
        outline.lineWidth = 2
        outline.stroke()
    }

    private var externalClickMonitor: Any?

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let modifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
        if event.type == .keyDown,
           modifiers == .command,
           event.charactersIgnoringModifiers?.lowercased() == "a",
           let editor = currentEditor() {
            editor.selectAll(nil)
            return true
        }
        return super.performKeyEquivalent(with: event)
    }

    override func becomeFirstResponder() -> Bool {
        needsDisplay = true
        let didBecomeFirstResponder = super.becomeFirstResponder()
        if didBecomeFirstResponder {
            startMonitoringExternalClicks()
        }
        return didBecomeFirstResponder
    }

    override func textDidEndEditing(_ notification: Notification) {
        needsDisplay = true
        stopMonitoringExternalClicks()
        super.textDidEndEditing(notification)
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        if newWindow == nil {
            stopMonitoringExternalClicks()
        }
        super.viewWillMove(toWindow: newWindow)
    }

    private func startMonitoringExternalClicks() {
        stopMonitoringExternalClicks()
        externalClickMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] event in
            self?.handleMouseDown(event) ?? event
        }
    }

    @discardableResult
    func handleMouseDown(_ event: NSEvent) -> NSEvent {
        guard let window,
              event.windowNumber == window.windowNumber else {
            return event
        }

        let locationInField = convert(event.locationInWindow, from: nil)
        guard !bounds.contains(locationInField) else {
            return event
        }

        window.makeFirstResponder(nil)
        return event
    }

    func stopMonitoringExternalClicks() {
        if let externalClickMonitor {
            NSEvent.removeMonitor(externalClickMonitor)
            self.externalClickMonitor = nil
        }
    }
}
