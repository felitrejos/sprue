import AppKit
import Sprue
import SwiftUI
import Testing

/// Pictures for a person to look at, written to the folder in `SNAPSHOTS`. Nothing is compared.
///
///     TEST_RUNNER_SNAPSHOTS=$PWD/build/shots xcodebuild … test -only-testing:__APP__Tests/Snapshots
@MainActor
@Suite(.serialized, .enabled(if: ProcessInfo.processInfo.environment["SNAPSHOTS"] != nil))
struct Snapshots {
    private let model = AppModel(defaults: MemoryDefaults())

    @Test(arguments: [NSAppearance.Name.aqua, .darkAqua])
    func panel(_ look: NSAppearance.Name) async throws {
        let window = Panel()
        window.setContentSize(NSSize(width: Design.panelWidth + 2 * Panel.margin, height: Design.maxPanelHeight))
        window.contentView = NSHostingView(rootView: PanelView(height: Design.maxPanelHeight) { PanelContent(model: model) })
        try await capture(window, look, as: "panel")
    }

    @Test(arguments: [NSAppearance.Name.aqua, .darkAqua])
    func settings(_ look: NSAppearance.Name) async throws {
        try await capture(GlassWindow(size: SettingsView.size, content: SettingsView(model: model)), look, as: "settings")
    }

    /// The window server's own picture. Glass with nothing behind it comes out flat grey, so judge
    /// that in the running app. It needs Screen Recording permission for whatever runs the tests,
    /// and an unlocked screen.
    private func capture(_ window: NSWindow, _ look: NSAppearance.Name, as name: String) async throws {
        let folder = try #require(ProcessInfo.processInfo.environment["SNAPSHOTS"])
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        window.appearance = NSAppearance(named: look)
        window.orderFrontRegardless()
        window.makeKey()
        try await Task.sleep(for: .milliseconds(600))
        let file = "\(folder)/\(name)-\(look == .aqua ? "light" : "dark").png"
        let capture = try Process.run(URL(filePath: "/usr/sbin/screencapture"), arguments: ["-o", "-x", "-l", "\(window.windowNumber)", file])
        capture.waitUntilExit()
        #expect(capture.terminationStatus == 0)
        window.orderOut(nil)
    }
}
