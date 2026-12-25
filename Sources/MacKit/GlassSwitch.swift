import AppKit
import SwiftUI

/// A ``GlassSwitch`` for SwiftUI.
public struct SettingSwitch: View {
    let title: String
    @Binding var isOn: Bool

    /// `title` is what VoiceOver says. The switch doesn't show it.
    public init(title: String, isOn: Binding<Bool>) {
        self.title = title
        _isOn = isOn
    }

    public var body: some View {
        SwitchControl(title: title, isOn: $isOn)
    }
}

private struct SwitchControl: NSViewRepresentable {
    let title: String
    @Binding var isOn: Bool

    final class Coordinator: NSObject {
        var isOn: Binding<Bool>

        init(isOn: Binding<Bool>) {
            self.isOn = isOn
        }

        @MainActor @objc func flipped(_ sender: GlassSwitch) {
            isOn.wrappedValue = sender.state == .on
            sender.state = isOn.wrappedValue ? .on : .off
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(isOn: $isOn)
    }

    func makeNSView(context: Context) -> GlassSwitch {
        let view = GlassSwitch()
        view.target = context.coordinator
        view.action = #selector(Coordinator.flipped)
        return view
    }

    func updateNSView(_ view: GlassSwitch, context: Context) {
        context.coordinator.isOn = $isOn
        view.setAccessibilityLabel(title)
        view.isEnabled = context.environment.isEnabled
        let state: NSControl.StateValue = isOn ? .on : .off
        if view.state != state {
            view.state = state
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: GlassSwitch, context: Context) -> CGSize? {
        nsView.intrinsicContentSize
    }
}

/// A switch with a glass track, which you can click, drag or flip with the space bar. Give it
/// a target and an action, like any button.
public final class GlassSwitch: NSButton {
    private static let size = NSSize(width: 44, height: 20)
    private static let gap: CGFloat = 2
    private static let knob = NSSize(width: 26, height: 16)

    private let track = NSGlassEffectView()
    private let knob = NSView()
    private var press: (pointer: CGFloat, knob: CGFloat, moved: Bool)?

    override public var state: NSControl.StateValue {
        didSet { settle() }
    }

    override public var isEnabled: Bool {
        didSet {
            alphaValue = isEnabled ? 1 : 0.5
            if !isEnabled {
                settle()
            }
        }
    }

    public init() {
        super.init(frame: NSRect(origin: .zero, size: Self.size))
        title = ""
        isBordered = false
        setButtonType(.pushOnPushOff)
        setAccessibilityRole(.checkBox)
        setAccessibilitySubrole(.switch)
        track.frame = bounds
        track.cornerRadius = Self.size.height / 2
        if #available(macOS 27, *) {
            track.effectIsInteractive = true
        }
        knob.wantsLayer = true
        knob.layer?.backgroundColor = .white
        knob.layer?.cornerRadius = Self.knob.height / 2
        knob.frame = NSRect(origin: NSPoint(x: Self.gap, y: Self.gap), size: Self.knob)
        addSubview(track)
        addSubview(knob)
        settle()
    }

    @available(*, unavailable)
    public required init?(coder: NSCoder) { nil }

    override public var intrinsicContentSize: NSSize { Self.size }

    override public var alignmentRectInsets: NSEdgeInsets { NSEdgeInsetsZero }

    override public func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        NotificationCenter.default.removeObserver(self, name: NSWindow.willCloseNotification, object: window)
        if let newWindow {
            NotificationCenter.default.addObserver(self, selector: #selector(settle), name: NSWindow.willCloseNotification, object: newWindow)
        }
    }

    override public func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        settle()
    }

    override public func hitTest(_ point: NSPoint) -> NSView? {
        super.hitTest(point) == nil ? nil : self
    }

    override public func draw(_ dirtyRect: NSRect) {}

    override public var focusRingMaskBounds: NSRect { bounds }

    override public func drawFocusRingMask() {
        NSBezierPath(roundedRect: bounds, xRadius: Self.size.height / 2, yRadius: Self.size.height / 2).fill()
    }

    override public func performClick(_ sender: Any?) {
        guard isEnabled else {
            return
        }
        state = state == .on ? .off : .on
        NSAccessibility.post(element: self, notification: .valueChanged)
        sendAction(action, to: target)
    }

    override public func accessibilityValue() -> Any? { state.rawValue }

    override public func accessibilityPerformPress() -> Bool {
        performClick(nil)
        return isEnabled
    }

    override public func keyDown(with event: NSEvent) {
        guard event.charactersIgnoringModifiers == " " else {
            return super.keyDown(with: event)
        }
        if !event.isARepeat {
            performClick(nil)
        }
    }

    override public func mouseDown(with event: NSEvent) {
        guard isEnabled else {
            return
        }
        let shown = knob.layer?.presentation()?.frame.minX ?? knob.frame.minX
        knob.layer?.removeAllAnimations()
        knob.frame.origin.x = shown
        press = (convert(event.locationInWindow, from: nil).x, shown, false)
    }

    override public func mouseDragged(with event: NSEvent) {
        guard let press else {
            return
        }
        let distance = convert(event.locationInWindow, from: nil).x - press.pointer
        self.press?.moved = press.moved || abs(distance) > 2
        knob.frame.origin.x = min(max(press.knob + distance, Self.gap), Self.end)
        tint(on: knobIsPastTheMiddle)
    }

    override public func mouseUp(with event: NSEvent) {
        guard let press else {
            return
        }
        if press.moved ? knobIsPastTheMiddle != (state == .on) : bounds.contains(convert(event.locationInWindow, from: nil)) {
            performClick(nil)
        } else {
            settle()
        }
    }

    private static var end: CGFloat { size.width - gap - knob.width }

    private var knobIsPastTheMiddle: Bool { knob.frame.midX > bounds.midX }

    @objc private func settle() {
        press = nil
        tint(on: state == .on)
        let place = NSPoint(x: state == .on ? Self.end : Self.gap, y: Self.gap)
        guard window?.isVisible == true, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            knob.setFrameOrigin(place)
            return
        }
        NSAnimationContext.runAnimationGroup {
            $0.duration = 0.2
            $0.timingFunction = CAMediaTimingFunction(name: .easeOut)
            knob.animator().setFrameOrigin(place)
        }
    }

    private func tint(on: Bool) {
        track.tintColor = on ? .controlAccentColor : .switchOff
    }
}
