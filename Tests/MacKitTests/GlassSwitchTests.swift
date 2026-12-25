import AppKit
import MacKit
import SwiftUI
import Testing

@MainActor
struct GlassSwitchTests {
    @Test func turnsWithAClickADragPastTheMiddleTheSpaceBarAndVoiceOver() throws {
        let view = GlassSwitch()
        let counter = Counter()
        view.target = counter
        view.action = #selector(Counter.count)

        #expect(view.accessibilityRole() == .checkBox && view.accessibilitySubrole() == .switch && view.accessibilityValue() as? Int == 0)
        try view.press()
        #expect(view.state == .on && view.knobX == 16 && counter.total == 1 && view.accessibilityValue() as? Int == 1)
        for repeats in [false, true] {
            view.keyDown(with: try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, characters: " ", charactersIgnoringModifiers: " ", isARepeat: repeats, keyCode: 49)))
        }
        #expect(view.state == .off && view.knobX == 2 && counter.total == 2, "Holding the space bar turns it once")
        try view.press(to: 14)
        try view.press(to: 30, 12)
        #expect(view.state == .off && view.knobX == 2 && counter.total == 2, "A short drag, or one there and back, changes nothing")
        try view.press(y: -40)
        #expect(view.state == .off && counter.total == 2, "Nor does a click you slide off it")
        try view.press(to: 30)
        #expect(view.state == .on && counter.total == 3)
        #expect(view.accessibilityPerformPress() && view.state == .off && counter.total == 4)

        view.isEnabled = false
        try view.press()
        #expect(!view.accessibilityPerformPress() && view.state == .off && counter.total == 4)
    }

    @Test(arguments: Interruption.allCases) func letsGoOfADragThatCannotEnd(_ interruption: Interruption) throws {
        let view = GlassSwitch()
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 100), styleMask: .titled, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.contentView?.addSubview(view)
        try view.send(.leftMouseDown, x: 10)
        try view.send(.leftMouseDragged, x: 20)
        #expect(view.knobX == 12)
        switch interruption {
        case .disabled: view.isEnabled = false
        case .closed: window.close()
        case .removed: view.removeFromSuperview()
        case .changed: view.state = .on
        }
        let place: CGFloat = interruption == .changed ? 16 : 2
        #expect(view.knobX == place)
        try view.send(.leftMouseDragged, x: 14)
        try view.send(.leftMouseUp, x: 14)
        #expect(view.knobX == place && view.state == (interruption == .changed ? .on : .off))
    }

    @Test func letsGoOfItsWindow() async throws {
        weak var window: NSWindow?
        do {
            let shown = GlassWindow(size: CGSize(width: 200, height: 100), content: SettingSwitch(title: "Wi-Fi", isOn: .constant(true)))
            shown.orderFront(nil)
            window = shown
            try await Task.sleep(for: .milliseconds(100))
            shown.close()
        }
        let deadline = ContinuousClock.now + .seconds(5)
        while window != nil, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(window == nil)
    }

    @Test func staysUnderThePointerWhenCaughtOnItsWay() async throws {
        let view = GlassSwitch()
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 100), styleMask: .titled, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.contentView?.addSubview(view)
        window.orderFront(nil)
        try await Task.sleep(for: .milliseconds(100))
        view.state = .on
        try await Task.sleep(for: .milliseconds(50))
        let shown = try #require(view.knob.layer?.presentation()).frame.minX
        try view.send(.leftMouseDown, x: 10)
        #expect(abs(view.knobX - shown) < 1)
        try view.send(.leftMouseDragged, x: 12)
        try await Task.sleep(for: .milliseconds(30))
        #expect(abs(try #require(view.knob.layer?.presentation()).frame.minX - view.knobX) < 1)
    }

    @Test func followsItsSettingAndGoesBackWhenAChangeIsRefused() throws {
        let host = NSHostingView(rootView: SettingSwitch(title: "Wi-Fi", isOn: .constant(false)))
        let view = try shown(in: host)
        view.performClick(nil)
        #expect(view.state == .off)

        host.rootView = SettingSwitch(title: "Bluetooth", isOn: .constant(true))
        #expect(try shown(in: host) === view)
        #expect(view.state == .on && view.accessibilityLabel() == "Bluetooth" && view.isEnabled)

        var isOn = true
        host.rootView = SettingSwitch(title: "Bluetooth", isOn: Binding(get: { isOn }, set: { isOn = $0 }))
        try shown(in: host).performClick(nil)
        #expect(!isOn, "It changes the setting it has now")
    }

    @Test func isDisabledWithItsRow() throws {
        let host = NSHostingView(rootView: SettingSwitch(title: "Wi-Fi", isOn: .constant(false)).disabled(true))
        #expect(try !shown(in: host).isEnabled)
    }

    private func shown(in host: NSView) throws -> GlassSwitch {
        host.layoutSubtreeIfNeeded()
        return try #require(descendants(of: host).lazy.compactMap { $0 as? GlassSwitch }.first)
    }

    private func descendants(of view: NSView) -> [NSView] {
        view.subviews + view.subviews.flatMap(descendants)
    }
}

enum Interruption: CaseIterable {
    case disabled, closed, removed, changed
}

private extension GlassSwitch {
    var knob: NSView { subviews.last! }
    var knobX: CGFloat { knob.frame.minX }

    func press(from start: CGFloat = 10, to steps: CGFloat..., y: CGFloat = 10) throws {
        try send(.leftMouseDown, x: start)
        for step in steps {
            try send(.leftMouseDragged, x: step)
        }
        try send(.leftMouseUp, x: steps.last ?? start, y: y)
    }

    func send(_ type: NSEvent.EventType, x: CGFloat, y: CGFloat = 10) throws {
        let event = try #require(NSEvent.mouseEvent(with: type, location: convert(NSPoint(x: x, y: y), to: nil), modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, eventNumber: 0, clickCount: 1, pressure: 1))
        switch type {
        case .leftMouseDown: mouseDown(with: event)
        case .leftMouseDragged: mouseDragged(with: event)
        default: mouseUp(with: event)
        }
    }
}

private final class Counter: NSObject {
    var total = 0

    @objc func count() {
        total += 1
    }
}
