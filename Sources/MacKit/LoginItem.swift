import ServiceManagement
import SwiftUI

/// A row that has the app open when you log in.
public struct LoginItem: View {
    @State private var status = SMAppService.mainApp.status
    @State private var failure: String?

    public init() {}

    public var body: some View {
        SettingRow(title: "Open at login", help: failure ?? (status == .requiresApproval ? "macOS needs your approval in Login Items." : nil)) {
            if status == .requiresApproval {
                Button("Open Login Items") {
                    SMAppService.openSystemSettingsLoginItems()
                }
            } else {
                SettingSwitch(title: "Open at login", isOn: Binding(get: { status == .enabled }, set: set))
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            let latest = SMAppService.mainApp.status
            if latest != status {
                status = latest
                failure = nil
            }
        }
    }

    private func set(_ isOn: Bool) {
        do {
            try isOn ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
            failure = nil
        } catch {
            failure = error.localizedDescription
        }
        status = SMAppService.mainApp.status
    }
}
