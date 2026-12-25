import Combine
import Sprue
internal import Sparkle

/// Finds, downloads and installs new versions with Sparkle. An `UpdateView` shows its
/// ``status``. What's new are the lines that start with `- ` in the appcast's notes.
///
/// The app's Info.plist needs Sparkle's `SUFeedURL` and `SUPublicEDKey`.
@MainActor
public final class Updater: Updates {
    /// The update to show.
    public let status = UpdateStatus(step: .updating(cancel: nil))
    private let driver: UpdateDriver
    private let updater: SPUUpdater
    private let canCheckChanges: AnyCancellable

    /// - Parameters:
    ///   - app: What the app is called.
    ///   - show: Shows the window, in front if `focused`.
    ///   - close: Closes it.
    public init(app: String, show: @escaping (_ focused: Bool) -> Void, close: @escaping () -> Void) {
        driver = UpdateDriver(app: app, status: status, show: show, close: close)
        updater = SPUUpdater(hostBundle: .main, applicationBundle: .main, userDriver: driver, delegate: nil)
        canCheckChanges = updater.publisher(for: \.canCheckForUpdates).sink { [status] in status.canCheck = $0 }
    }

    public var canCheck: Bool {
        status.canCheck
    }

    public var checksAutomatically: Bool {
        get { updater.automaticallyChecksForUpdates }
        set { updater.automaticallyChecksForUpdates = newValue }
    }

    /// Starts looking for updates. Call it once the app has launched.
    public func start() {
        do {
            try updater.start()
        } catch {
            driver.showUpdaterError(error) {}
        }
    }

    public func check() {
        updater.checkForUpdates()
    }
}
