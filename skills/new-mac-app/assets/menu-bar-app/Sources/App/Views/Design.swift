import SwiftUI

/// The app's measurements and timings in one place, so its parts feel like one piece.
enum Design {
    static let panelWidth: CGFloat = 340
    static let panelRadius: CGFloat = 22
    /// Between the glass and a row's background, and between that and what the row holds.
    static let inset: CGFloat = 8
    static let rowHeight: CGFloat = 34
    static let maxPanelHeight: CGFloat = 620
    static let maxPanelScreenShare: CGFloat = 0.7
    static let animation = Animation.snappy(duration: 0.25)
}
