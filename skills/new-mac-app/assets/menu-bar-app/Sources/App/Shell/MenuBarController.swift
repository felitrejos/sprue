import AppKit
import SwiftUI

/// The icon in the menu bar: a click opens the panel, a right-click or Control-click its menu.
/// The panel's SwiftUI view exists only while it shows, so a closed panel costs nothing.
@MainActor
final class MenuBarController: NSObject {
    private let model: AppModel
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let panel = Panel()
    private let menu = NSMenu()
    private let openSettings: () -> Void
    private var isOpen = false
    /// Close the panel on a click anywhere else, as a menu would.
    private var monitors: [Any] = []
    /// Close the panel when another app or Space comes forward.
    private var observers: [NSObjectProtocol] = []

    init(model: AppModel, openSettings: @escaping () -> Void) {
        self.model = model
        self.openSettings = openSettings
        super.init()
        let settings = NSMenuItem(title: "Settings…", action: #selector(showSettings), keyEquivalent: ",")
        settings.target = self
        menu.items = [settings, .separator(), .quit]
        let button = item.button!
        button.image = NSImage(systemSymbolName: "circle.dashed", accessibilityDescription: "__APP__")
        button.setAccessibilityCustomActions([NSAccessibilityCustomAction(name: "Show Menu") { [weak self] in
            self?.showMenu(nil)
            return true
        }])
        button.target = self
        button.action = #selector(clicked)
        if #available(macOS 27, *) {
            // The system starts a session for a click, so the icon stays highlighted and takes
            // part in keyboard navigation like any menu.
            item.expandedInterfaceDelegate = self
            button.sendAction(on: .rightMouseUp)
        } else {
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        panel.closes = { [weak self] in self?.close() }
    }

    /// On macOS 27 this is a right-click, or a press from VoiceOver, which starts no session.
    @objc private func clicked() {
        guard let event = NSApp.currentEvent, event.window == item.button?.window,
            event.type == .rightMouseUp || event.modifierFlags.contains(.control)
        else {
            return isOpen ? close() : open()
        }
        showMenu(event)
    }

    private func showMenu(_ event: NSEvent?) {
        close()
        guard let event else {
            item.menu = menu
            item.button?.performClick(nil)
            item.menu = nil
            return
        }
        NSMenu.popUpContextMenu(menu, with: event, for: item.button!)
    }

    @objc private func showSettings() {
        openSettings()
    }

    private func open() {
        guard let icon = item.button?.window, let screen = icon.screen else {
            return
        }
        isOpen = true
        model.isPanelOpen = true
        let height = min(Design.maxPanelHeight, screen.visibleFrame.height * Design.maxPanelScreenShare)
        let host = NSHostingView(rootView: PanelView(height: height) { PanelContent(model: model) })
        // Otherwise the content resizes the window under the icon.
        host.sizingOptions = []
        panel.setFrame(Panel.frame(below: icon.frame, height: height, in: screen.visibleFrame), display: true)
        panel.contentView = host
        panel.alphaValue = 0
        panel.layoutIfNeeded()
        panel.makeKeyAndOrderFront(nil)
        NSAnimationContext.animate(.easeOut(duration: 0.18)) {
            panel.animator().alphaValue = 1
        }
        if #unavailable(macOS 27) {
            // The click that opened it clears the highlight as it ends.
            Task {
                item.button?.highlight(isOpen)
            }
        }
        watchForLeaving()
    }

    private func watchForLeaving() {
        monitors = [
            NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
                if let self, !iconTakesClick {
                    close()
                }
            },
            NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
                if let self, let window = event.window, window != panel, window.parent != panel, window != item.button?.window {
                    close()
                }
                return event
            },
        ].compactMap(\.self)
        let center = NSWorkspace.shared.notificationCenter
        observers = [NSWorkspace.didActivateApplicationNotification, NSWorkspace.activeSpaceDidChangeNotification].map { name in
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
                let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
                let isOwn = app?.processIdentifier == ProcessInfo.processInfo.processIdentifier
                MainActor.assumeIsolated {
                    if !isOwn {
                        self?.close()
                    }
                }
            }
        }
    }

    /// A click on the icon toggles the panel by itself. Closing it here too would open it again.
    private var iconTakesClick: Bool {
        guard item.button?.window?.frame.contains(NSEvent.mouseLocation) == true else {
            return false
        }
        if #available(macOS 27, *) {
            return item.expandedInterfaceSession == nil
        }
        return true
    }

    private func close() {
        guard isOpen else {
            return
        }
        if #available(macOS 27, *), let session = item.expandedInterfaceSession {
            session.cancel()
        } else {
            hide()
        }
    }

    private func hide() {
        guard isOpen else {
            return
        }
        isOpen = false
        model.isPanelOpen = false
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
        observers.forEach(NSWorkspace.shared.notificationCenter.removeObserver)
        observers = []
        if #unavailable(macOS 27) {
            item.button?.highlight(false)
        }
        NSAnimationContext.animate(.easeIn(duration: 0.12)) {
            panel.animator().alphaValue = 0
        } completion: { [weak self] in
            if let self, !isOpen {
                panel.orderOut(nil)
                panel.contentView = nil
            }
        }
    }
}

@available(macOS 27, *)
extension MenuBarController: @MainActor NSStatusItemExpandedInterfaceDelegate {
    func statusItem(_ statusItem: NSStatusItem, didBegin session: NSStatusItemExpandedInterfaceSession) {
        isOpen ? session.cancel() : open()
    }

    func statusItemDidEndExpandedInterfaceSession(_ statusItem: NSStatusItem, animated: Bool) {
        hide()
    }
}

extension NSMenuItem {
    static var quit: NSMenuItem {
        NSMenuItem(title: "Quit __APP__", action: #selector(NSApplication.terminate), keyEquivalent: "q")
    }
}
