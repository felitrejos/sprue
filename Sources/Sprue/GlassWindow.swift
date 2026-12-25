import AppKit
import SwiftUI

/// A glass window without a title bar, for Settings and Software Update.
public final class GlassWindow: NSWindow {
    /// What AppKit asks for its corners.
    @objc func _cornerRadius() -> CGFloat { 24 }

    /// Hands its scrolls to a view inside first. The view finds it in the environment, as
    /// `swipeInput`.
    public let swipes = SwipeInput()

    override public func sendEvent(_ event: NSEvent) {
        guard event.type == .scrollWheel, let follow = swipes.follow else {
            return super.sendEvent(event)
        }
        for event in follow(event) {
            super.sendEvent(event)
        }
    }

    /// `controls` are the buttons in its corner.
    public init(size: CGSize, controls: StyleMask = [.closable, .miniaturizable], content: some View) {
        let area = NSRect(origin: .zero, size: size)
        super.init(contentRect: area, styleMask: controls.union([.titled, .fullSizeContentView]), backing: .buffered, defer: true)
        isReleasedWhenClosed = false
        titlebarAppearsTransparent = true
        titleVisibility = .hidden
        toolbar = NSToolbar()
        toolbarStyle = .unified
        tabbingMode = .disallowed
        collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        let backdrop = NSVisualEffectView(frame: area)
        backdrop.material = .menu
        backdrop.blendingMode = .behindWindow
        backdrop.state = .followsWindowActiveState
        let host = NSHostingView(rootView: content.frame(maxWidth: .infinity, maxHeight: .infinity).background(SettingsColor.window).environment(\.swipeInput, swipes))
        host.frame = area
        host.safeAreaRegions = []
        host.sizingOptions = []
        host.sceneBridgingOptions = .title
        let layers = NSView(frame: area)
        layers.addSubview(backdrop)
        layers.addSubview(host)
        for layer in layers.subviews {
            layer.autoresizingMask = [.width, .height]
        }
        contentView = layers
        center()
    }

    /// Resizes the window, keeping the middle of its top edge in place unless it would run off
    /// the bottom of the screen.
    public func resize(to size: CGSize) {
        let y = frame.maxY - size.height
        let floor = screen.map { min($0.visibleFrame.minY, frame.minY) } ?? y
        setFrame(NSRect(x: frame.midX - size.width / 2, y: max(y, floor), width: size.width, height: size.height), display: true)
    }
}
