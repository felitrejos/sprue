import AppKit
import Testing

@MainActor
struct PanelTests {
    private let screen = NSRect(x: 0, y: 0, width: 1440, height: 870)

    @Test func hangsFromTheIcon() {
        let glass = Panel.frame(below: NSRect(x: 600, y: 876, width: 24, height: 24), height: 300, in: screen).insetBy(dx: Panel.margin, dy: Panel.margin)
        #expect(glass.minX == 600)
        #expect(glass.maxY == 876 - Design.inset)
    }

    @Test func staysOnTheScreen() {
        let glass = Panel.frame(below: NSRect(x: 1400, y: 876, width: 24, height: 24), height: 300, in: screen).insetBy(dx: Panel.margin, dy: Panel.margin)
        #expect(glass.maxX == screen.maxX - Design.inset)
    }
}
