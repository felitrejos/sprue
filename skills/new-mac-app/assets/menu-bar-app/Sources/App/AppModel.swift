import Foundation
import Observation

/// What the app knows, with no AppKit or SwiftUI in it, so tests can drive it without a window.
@MainActor
@Observable
final class AppModel {
    @ObservationIgnored private let defaults: UserDefaults

    /// Whether the panel shows, so work that only the panel needs can stop with it.
    var isPanelOpen = false

    var isOn: Bool {
        didSet { defaults.set(isOn, forKey: "isOn") }
    }

    init(defaults: UserDefaults) {
        self.defaults = defaults
        isOn = defaults.bool(forKey: "isOn")
    }
}
