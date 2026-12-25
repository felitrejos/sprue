import AppKit
import SwiftUI

/// The window under the menu bar icon. It's borderless and clear, so SwiftUI draws the glass
/// and its shadow, and they move together.
final class Panel: NSPanel {
    /// Room around the glass for its shadow.
    static let margin: CGFloat = 24

    /// Told when Escape asks the panel to close.
    var closes: () -> Void = {}

    /// A borderless window refuses the keyboard otherwise.
    override var canBecomeKey: Bool { true }

    convenience init() {
        self.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        level = .popUpMenu
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    }

    override func cancelOperation(_ sender: Any?) {
        closes()
    }

    /// Hangs the glass from the icon, moved left if it would run off the screen. The window is
    /// as tall as the content may get, and its clear part lets clicks through.
    static func frame(below icon: NSRect, height: CGFloat, in visibleFrame: NSRect) -> NSRect {
        let x = min(icon.minX, visibleFrame.maxX - Design.panelWidth - Design.inset)
        return NSRect(x: x, y: icon.minY - Design.inset - height, width: Design.panelWidth, height: height)
            .insetBy(dx: -margin, dy: -margin)
    }
}

/// Hangs the content from the top of the panel's window, with its shadow.
struct PanelView<Content: View>: View {
    let height: CGFloat
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(width: Design.panelWidth)
            .frame(maxHeight: height, alignment: .top)
            .fixedSize(horizontal: false, vertical: true)
            .shadow(color: .black.opacity(0.18), radius: 12, y: 6)
            .frame(maxHeight: .infinity, alignment: .top)
            .padding(Panel.margin)
    }
}
