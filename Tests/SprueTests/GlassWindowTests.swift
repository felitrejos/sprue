import AppKit
import Sprue
import SwiftUI
import Testing

@MainActor
struct GlassWindowTests {
    @Test func hasItsControlsAndKeepsTheMiddleOfItsTopEdgeInPlaceWhenItResizes() {
        let window = GlassWindow(size: CGSize(width: 440, height: 364), content: Color.clear)
        #expect(window.styleMask.isSuperset(of: [.closable, .miniaturizable]) && !window.styleMask.contains(.resizable))
        let before = window.frame
        window.resize(to: CGSize(width: 400, height: 500))
        #expect(window.frame == NSRect(x: before.minX + 20, y: before.maxY - 500, width: 400, height: 500))
        #expect(window.contentView?.frame.size == window.frame.size, "Its content reaches the top, under the buttons")
    }

    @Test func staysOnTheScreenWhenItGrows() throws {
        let window = GlassWindow(size: CGSize(width: 440, height: 364), content: Color.clear)
        let floor = try #require(window.screen ?? NSScreen.main).visibleFrame.minY
        window.setFrameOrigin(NSPoint(x: window.frame.minX, y: floor + 20))
        window.resize(to: CGSize(width: 440, height: 500))
        #expect(window.frame.minY == floor)
        window.setFrameOrigin(NSPoint(x: window.frame.minX, y: floor - 60))
        window.resize(to: window.frame.size)
        #expect(window.frame.minY == floor - 60, "It stays where it was dragged")
    }

    @Test func tintsAllOfItBehindSmallContent() throws {
        let window = GlassWindow(size: CGSize(width: 200, height: 200), content: Color.clear.frame(width: 20, height: 20))
        let host = try #require(window.contentView?.subviews.last)
        host.layoutSubtreeIfNeeded()
        let picture = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: picture)
        let middle = try #require(picture.colorAt(x: picture.pixelsWide / 2, y: picture.pixelsHigh / 2))
        #expect(middle.alphaComponent > 0.2)
        #expect(picture.colorAt(x: 4, y: 4) == middle)
    }

    @Test func handlesOnlyTheScrollsThePageInsideReturns() throws {
        let scrolled = Scrolled()
        let window = GlassWindow(size: CGSize(width: 200, height: 200), content: Page(scrolled: scrolled))
        window.orderFront(nil)
        defer { window.close() }
        window.setFrameOrigin(.zero)
        window.contentView?.layoutSubtreeIfNeeded()
        func scroll(_ phase: NSEvent.Phase) throws {
            let event = try #require(Hand.scroll(phase, x: 10).cgEvent)
            event.location = CGPoint(x: 100, y: try #require(NSScreen.screens.first).frame.height - 100)
            window.sendEvent(try #require(NSEvent(cgEvent: event)))
        }
        try scroll(.began)
        #expect(scrolled.phases == [.began])

        let input = try #require(scrolled.input)
        input.follow = { $0.phase == .changed ? [] : [$0] }
        try scroll(.changed)
        try scroll(.ended)
        #expect(scrolled.phases == [.began, .ended])
    }
}

/// A page that notes what reaches it.
private struct Page: NSViewRepresentable {
    let scrolled: Scrolled

    func makeNSView(context: Context) -> Scrolled {
        scrolled.input = context.environment.swipeInput
        return scrolled
    }

    func updateNSView(_ view: Scrolled, context: Context) {}
}

private final class Scrolled: NSView {
    var phases: [NSEvent.Phase] = []
    var input: SwipeInput?

    override func scrollWheel(with event: NSEvent) {
        phases.append(event.phase)
    }
}
