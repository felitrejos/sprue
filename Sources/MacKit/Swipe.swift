import AppKit
import SwiftUI

/// Swiping back with two fingers. The page follows them, and goes back if they lift past
/// halfway.
@MainActor
@Observable
public final class Swipe {
    /// A push that carries the page a few points past its place before it settles.
    public nonisolated static let settle = Animation.interpolatingSpring(stiffness: 250, damping: 25, initialVelocity: 6)

    private enum Stage {
        case passing, deciding, following, coasting
    }

    /// How far back the page is, from 0 to 1, or nil when no fingers move it.
    public private(set) var progress: Double?
    @ObservationIgnored private let width: CGFloat
    @ObservationIgnored private let settle: Animation
    @ObservationIgnored private let tap: () -> Void
    @ObservationIgnored private var stage = Stage.passing
    @ObservationIgnored private var travel = CGSize.zero
    @ObservationIgnored private var held: [NSEvent] = []

    /// `width` is how far the fingers go to take the page all the way back, and `settle` is how
    /// it moves into place when they lift.
    public convenience init(width: CGFloat, settle: Animation = Swipe.settle) {
        self.init(width: width, settle: settle, tap: Trackpad.tap)
    }

    init(width: CGFloat, settle: Animation = Swipe.settle, tap: @escaping () -> Void) {
        self.width = width
        self.settle = settle
        self.tap = tap
    }

    /// Follows a scroll, and returns the events that turned out not to be a swipe, for the window
    /// to handle.
    public func follow(_ event: NSEvent, canGoBack: Bool, goBack: () -> Void) -> [NSEvent] {
        let isMouseWheel = event.phase.isEmpty && event.momentumPhase.isEmpty
        guard !isMouseWheel else {
            return [event]
        }
        if event.phase == .mayBegin || event.phase == .began, stage != .deciding {
            stage = canGoBack ? .deciding : .passing
            travel = .zero
            progress = nil
        }
        let ends = event.phase == .ended || event.phase == .cancelled
        switch stage {
        case .passing:
            return [event]
        case .coasting:
            return []
        case .deciding:
            held.append(event)
            travel.width += rightward(event)
            travel.height += event.scrollingDeltaY
            guard ends || abs(travel.width) + abs(travel.height) >= 4 else {
                return []
            }
            defer { held = [] }
            guard !ends, travel.width > abs(travel.height) else {
                stage = .passing
                return held
            }
            stage = .following
            move()
        case .following where ends:
            stage = .coasting
            withAnimation(settle) {
                if event.phase == .ended, canGoBack, let progress, progress >= 0.5 {
                    goBack()
                }
                progress = nil
            }
        case .following:
            travel.width += rightward(event)
            move()
        }
        return []
    }

    private func rightward(_ event: NSEvent) -> CGFloat {
        event.isDirectionInvertedFromDevice ? event.scrollingDeltaX : -event.scrollingDeltaX
    }

    private func move() {
        travel.width = min(max(travel.width, 0), width)
        let next = travel.width / width
        if (next >= 0.5) != ((progress ?? 0) >= 0.5) {
            tap()
        }
        progress = next
    }
}

/// Gives a ``GlassWindow``'s scrolls to the page showing in it first.
@MainActor
public final class SwipeInput {
    /// Takes a scroll, and returns the events the window should still handle.
    public var follow: ((NSEvent) -> [NSEvent])?
}

extension EnvironmentValues {
    /// The scrolls of the ``GlassWindow`` a view is in.
    @Entry public var swipeInput: SwipeInput?
}
