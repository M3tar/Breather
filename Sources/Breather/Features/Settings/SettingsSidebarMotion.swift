import AppKit
import SwiftUI

/// Phase is linear in time, so reversing a slide keeps its current position on the curve.
struct SettingsSidebarSlide {
    private(set) var phase: Double
    var progress: Double { (1 - cos(.pi * phase)) / 2 }

    mutating func advance(by elapsed: TimeInterval, hiding: Bool) {
        let duration = hiding ? 0.180 : 0.210
        let distance = max(0, elapsed) / duration
        phase = min(1, max(0, phase + (hiding ? -distance : distance)))
    }
}

/// Keeps the native sidebar and its toolbar button on the same reversible timeline.
@Observable @MainActor
final class SettingsSidebarMotion: NSObject {
    static let maximumWidth: CGFloat = 200
    private(set) var targetHidden: Bool?
    private(set) var slidingContentWidth: CGFloat?
    private(set) var toolbarOffset: CGFloat = 0

    @ObservationIgnored weak var splitView: NSSplitView?
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var widthConstraint: NSLayoutConstraint?
    @ObservationIgnored private var openWidth: CGFloat = 170
    @ObservationIgnored private var toolbarStop: CGFloat = 0
    @ObservationIgnored private var minimumThickness: CGFloat = 0
    @ObservationIgnored private var canCollapse = true
    @ObservationIgnored private var travel = SettingsSidebarSlide(phase: 1)
    @ObservationIgnored private var lastUpdate: CFTimeInterval = 0
    @ObservationIgnored private var setHidden: ((Bool) -> Void)?

    func slide(hiding: Bool, reduceMotion: Bool, setHidden: @escaping (Bool) -> Void) {
        guard let splitView, splitView.window != nil,
              let item = (splitView.delegate as? NSSplitViewController)?.splitViewItems.first,
              item.behavior == .sidebar, let sidebar = splitView.arrangedSubviews.first else {
            finish()
            setHidden(hiding)
            return
        }
        if displayLink == nil && hiding {
            openWidth = max(sidebar.frame.width, item.minimumThickness)
        }
        if reduceMotion || openWidth <= 0 {
            targetHidden = hiding
            self.setHidden = setHidden
            finish()
            return
        }
        let now = CACurrentMediaTime()
        if displayLink == nil {
            travel = SettingsSidebarSlide(phase: hiding ? 1 : 0)
            slidingContentWidth = openWidth
            minimumThickness = item.minimumThickness
            canCollapse = item.canCollapse
            item.minimumThickness = 0
            item.canCollapse = false
            if !hiding {
                setHidden(false)
                item.isCollapsed = false
            }

            let width = sidebar.widthAnchor.constraint(equalToConstant: openWidth * travel.progress)
            width.isActive = true
            widthConstraint = width
            toolbarStop = leadingToolbarClearance(in: splitView)
            let link = splitView.displayLink(target: self, selector: #selector(step))
            displayLink = link
            link.add(to: .main, forMode: .common)
        } else {
            advance(to: now)
        }
        targetHidden = hiding
        self.setHidden = setHidden
        lastUpdate = now
    }

    @objc private func step() {
        guard let targetHidden else { return }
        advance(to: CACurrentMediaTime())
        if travel.phase == (targetHidden ? 0 : 1) { finish() }
    }

    private func advance(to time: CFTimeInterval) {
        guard let targetHidden else { return }
        travel.advance(by: time - lastUpdate, hiding: targetHidden)
        lastUpdate = time
        let progress = travel.progress
        let width = openWidth * progress
        widthConstraint?.constant = width
        // AppKit pins navigation items next to the traffic lights for part of the slide.
        // Add only the distance between that pinned position and the interpolated position.
        toolbarOffset = max(0, toolbarStop + (openWidth - toolbarStop) * progress - max(width, toolbarStop))
        splitView?.layoutSubtreeIfNeeded()
    }

    private func leadingToolbarClearance(in split: NSSplitView) -> CGFloat {
        guard let window = split.window, let zoom = window.standardWindowButton(.zoomButton),
              !zoom.isHiddenOrHasHiddenAncestor else { return 0 }
        let rightEdge = split.convert(zoom.bounds, from: zoom).maxX
        return min(openWidth, rightEdge + 8)
    }

    func finish() {
        guard let hidden = targetHidden else { return }
        displayLink?.invalidate()
        displayLink = nil
        if let widthConstraint {
            widthConstraint.isActive = false
            self.widthConstraint = nil
            if let splitView, let item = (splitView.delegate as? NSSplitViewController)?.splitViewItems.first {
                item.minimumThickness = minimumThickness
                item.canCollapse = canCollapse
                splitView.setPosition(openWidth, ofDividerAt: 0)
                item.isCollapsed = hidden
            }
        }
        slidingContentWidth = nil
        toolbarOffset = 0
        setHidden?(hidden)
        setHidden = nil
        targetHidden = nil
    }
}

struct SettingsSplitViewAnchor: NSViewRepresentable {
    let motion: SettingsSidebarMotion

    final class Anchor: NSView {
        weak var motion: SettingsSidebarMotion?
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            var ancestor = superview
            while let view = ancestor {
                if let split = view as? NSSplitView, split.isVertical {
                    motion?.splitView = split
                    return
                }
                ancestor = view.superview
            }
        }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }
    func makeNSView(context: Context) -> Anchor {
        let view = Anchor()
        view.motion = motion
        return view
    }
    func updateNSView(_ nsView: Anchor, context: Context) {}
}
