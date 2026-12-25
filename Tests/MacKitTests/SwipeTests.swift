import AppKit
@testable import MacKit
import Testing

@MainActor
struct SwipeTests {
    @Test(arguments: [true, false]) func followsTheFingersAndGoesBackPastHalfway(natural: Bool) {
        let hand = Hand(natural: natural)
        hand.scroll(.began, x: 10)
        hand.scroll(.changed, x: 80)
        #expect(hand.swipe.progress == 0.25 && hand.taps == 0)
        hand.scroll(.changed, x: 108)
        #expect(hand.swipe.progress == 0.55 && hand.taps == 1)
        hand.scroll(.ended)
        #expect(hand.swipe.progress == nil && hand.backs == 1 && hand.passed.isEmpty)
        hand.scroll([], x: 40, coasting: true)
        #expect(hand.passed.isEmpty, "What it coasts on after doesn't scroll the page")
        hand.scroll([], y: 40)
        #expect(hand.passed == [[]], "A mouse wheel still does")
    }

    @Test(arguments: [(100, NSEvent.Phase.ended, true), (300, .cancelled, true), (300, .ended, false)])
    func staysWhenLetGoEarlyCancelledOrAlreadyBack(x: Int, end: NSEvent.Phase, canGoBack: Bool) {
        let hand = Hand()
        hand.scroll(.began, x: x)
        hand.canGoBack = canGoBack
        hand.scroll(end)
        #expect(hand.swipe.progress == nil && hand.backs == 0)
    }

    @Test func tapsEachTimeItCrossesHalfway() {
        let hand = Hand()
        hand.scroll(.began, x: 200)
        hand.scroll(.changed, x: -100)
        #expect(hand.swipe.progress == 100.0 / 360 && hand.taps == 2)
    }

    @Test func stopsAtBothEdges() {
        let hand = Hand()
        hand.scroll(.began, x: 900)
        #expect(hand.swipe.progress == 1)
        hand.scroll(.changed, x: -2000)
        #expect(hand.swipe.progress == 0)
        hand.scroll(.changed, x: 36)
        #expect(hand.swipe.progress == 0.1)
    }

    @Test(arguments: [(2, 9), (-9, 0), (6, -9)]) func handsAScrollBackWholeOnceItIsntASwipe(x: Int, y: Int) {
        let hand = Hand()
        hand.scroll(.mayBegin)
        hand.scroll(.began, x: 1, y: 1)
        #expect(hand.passed.isEmpty)
        hand.scroll(.changed, x: x, y: y)
        #expect(hand.passed == [.mayBegin, .began, .changed])
        hand.scroll(.changed, x: 300)
        hand.scroll(.ended)
        #expect(hand.passed == [.mayBegin, .began, .changed, .changed, .ended])
        #expect(hand.swipe.progress == nil && hand.backs == 0)
    }

    @Test func startsAfreshAfterASwipeThatNeverEnded() {
        let hand = Hand()
        hand.scroll(.began, x: 100)
        #expect(hand.swipe.progress != nil)
        hand.scroll(.began, x: 1, y: 9)
        #expect(hand.swipe.progress == nil && hand.passed == [.began])
        hand.scroll(.began, x: 36)
        #expect(hand.swipe.progress == 0.1)
    }

    @Test(arguments: [2, 100]) func leavesAMouseWheelAloneDuringASwipe(x: Int) {
        let hand = Hand()
        hand.scroll(.began, x: x)
        hand.scroll([], y: 40)
        #expect(hand.passed == [[]])
    }

    @Test func handsBackATouchThatNeverMoves() {
        let hand = Hand()
        hand.scroll(.mayBegin)
        hand.scroll(.cancelled)
        #expect(hand.passed == [.mayBegin, .cancelled])
    }

    @Test func leavesEveryScrollAloneWithNothingToGoBackTo() {
        let hand = Hand()
        hand.canGoBack = false
        hand.scroll(.began, x: 300)
        hand.scroll(.ended)
        #expect(hand.passed == [.began, .ended] && hand.swipe.progress == nil && hand.backs == 0)
    }
}

/// Two fingers on a page 360 points wide.
@MainActor
final class Hand {
    /// Where a scroll says whether it follows the fingers, which CoreGraphics has no name for.
    private static let inverted = CGEventField(rawValue: 137)!

    var canGoBack = true
    private let natural: Bool
    private(set) var taps = 0
    private(set) var backs = 0
    private(set) var passed: [NSEvent.Phase] = []
    private(set) lazy var swipe = Swipe(width: 360) { [unowned self] in taps += 1 }

    init(natural: Bool = true) {
        self.natural = natural
    }

    func scroll(_ phase: NSEvent.Phase, x: Int = 0, y: Int = 0, coasting: Bool = false) {
        passed += swipe.follow(Self.scroll(phase, x: natural ? x : -x, y: y, natural: natural, coasting: coasting), canGoBack: canGoBack) { backs += 1 }.map(\.phase)
    }

    static func scroll(_ phase: NSEvent.Phase, x: Int = 0, y: Int = 0, natural: Bool = true, coasting: Bool = false) -> NSEvent {
        let event = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: Int32(y), wheel2: Int32(x), wheel3: 0)!
        let phases: [NSEvent.Phase.RawValue: Int64] = [
            NSEvent.Phase.began.rawValue: 1, NSEvent.Phase.changed.rawValue: 2, NSEvent.Phase.ended.rawValue: 4,
            NSEvent.Phase.cancelled.rawValue: 8, NSEvent.Phase.mayBegin.rawValue: 128,
        ]
        event.setIntegerValueField(.scrollWheelEventScrollPhase, value: phases[phase.rawValue] ?? 0)
        event.setIntegerValueField(Self.inverted, value: natural ? 1 : 0)
        event.setIntegerValueField(.scrollWheelEventMomentumPhase, value: coasting ? 2 : 0)
        return NSEvent(cgEvent: event)!
    }
}
