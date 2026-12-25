import AppKit
import Sprue

@main
enum Main {
    @MainActor static func main() {
        let delegate = AppDelegate()
        NSApplication.shared.delegate = delegate
        withExtendedLifetime(delegate) {
            NSApplication.shared.run()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = AppModel(defaults: .standard)
    private var menuBar: MenuBarController?
    private var settings: GlassWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = mainMenu
        menuBar = MenuBarController(model: model) { [weak self] in self?.openSettings() }
    }

    /// Opening the app again, from Finder or Spotlight, shows its Settings: the icon may be
    /// hidden behind the notch.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        openSettings()
        return false
    }

    /// The app is in the Dock and the app switcher only while it has a window.
    @objc private func openSettings() {
        let window = settings ?? GlassWindow(size: SettingsView.size, content: SettingsView(model: model))
        window.setFrameAutosaveName("settings")
        window.delegate = self
        settings = window
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    /// Without a main menu, ⌘, ⌘W and ⌘Q do nothing in Settings.
    private var mainMenu: NSMenu {
        let settings = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        let app = NSMenu()
        app.items = [settings, .separator(), .quit]
        let window = NSMenu(title: "Window")
        window.items = [
            NSMenuItem(title: "Close", action: #selector(NSWindow.performClose), keyEquivalent: "w"),
            NSMenuItem(title: "Minimize", action: #selector(NSWindow.performMiniaturize), keyEquivalent: "m"),
        ]
        let menu = NSMenu()
        menu.items = [app, window].map { submenu in
            let item = NSMenuItem()
            item.submenu = submenu
            return item
        }
        return menu
    }
}

extension AppDelegate: NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        settings = nil
        NSApp.setActivationPolicy(.accessory)
    }
}
