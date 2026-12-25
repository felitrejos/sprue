import SwiftUI

/// The app's icon.
public struct AppIcon: View {
    let side: CGFloat

    /// `side` measures the icon itself, without the margin macOS puts around it.
    public init(side: CGFloat) {
        self.side = side
    }

    public var body: some View {
        Image(nsImage: NSApp.applicationIconImage)
            .resizable()
            .interpolation(.high)
            .frame(width: side * 1024 / 824, height: side * 1024 / 824)
            .frame(width: side, height: side)
            .accessibilityHidden(true)
    }
}
