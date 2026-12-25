import Foundation
import MacKit
@testable import MacKitUpdates
import Sparkle
import Testing

@MainActor
struct UpdateDriverTests {
    private let window = Window()
    private let status = UpdateStatus(step: .updating(cancel: nil))
    private let driver: UpdateDriver

    init() {
        driver = UpdateDriver(app: "Radio", version: "2.0", status: status, show: { [window] in window.shown.append($0) }, close: { [window] in window.closes += 1 })
    }

    @Test func looksForUpdatesByItselfAndInFrontWhenAsked() {
        var response: SUUpdatePermissionResponse?
        driver.show(SPUUpdatePermissionRequest(systemProfile: [])) { response = $0 }
        #expect(response?.automaticUpdateChecks == true && response?.sendSystemProfile == false)

        var cancels = 0
        driver.showUserInitiatedUpdateCheck { cancels += 1 }
        guard case .checking(let cancel) = status.step else {
            Issue.record("\(status.step)")
            return
        }
        cancel()
        #expect(window.shown == [true] && cancels == 1)
    }

    @Test(arguments: [(true, SPUUserUpdateChoice.install), (false, .dismiss)])
    func installsAnUpdateOnlyWhenYouSaySo(accepted: Bool, choice: SPUUserUpdateChoice) throws {
        var chosen: [SPUUserUpdateChoice] = []
        driver.offer("2.1", notes: "- Presets", isDownloaded: accepted, focused: false) { chosen.append($0) }
        guard case .found("2.1", ["Presets"], let reply) = status.step else {
            Issue.record("\(status.step)")
            return
        }
        #expect(status.step.size == CGSize(width: 440, height: 500))
        #expect(window.shown == [false] && chosen.isEmpty, "One it found by itself doesn't take the keyboard")
        #expect(status.progress == (accepted ? 0.9 : 0), "One it already downloaded starts further along")
        reply(accepted)
        #expect(chosen == [choice])
        #expect((canCancel == false) == accepted, "It starts updating once accepted")
    }

    @Test func fillsTheBarAsItDownloadsThenInstalls() {
        for _ in 1...2 {
            driver.showDownloadInitiated {}
            driver.showDownloadDidReceiveData(ofLength: 0)
            #expect(status.progress == 0)
            #expect(canCancel == true)
            driver.showDownloadDidReceiveExpectedContentLength(200)
            driver.showDownloadDidReceiveData(ofLength: 50)
            driver.showDownloadDidReceiveData(ofLength: 50)
            #expect(status.progress == 0.45, "Also when it downloads again")
        }
        driver.showDownloadDidReceiveData(ofLength: 300)
        #expect(status.progress == 0.9, "A download longer than promised doesn't overfill it")
        driver.showDownloadDidStartExtractingUpdate()
        #expect(canCancel == false)
        driver.showExtractionReceivedProgress(1)
        #expect(status.progress == 1)
        var choice: SPUUserUpdateChoice?
        driver.showReady { choice = $0 }
        #expect(choice == .install)
    }

    @Test(arguments: [
        (SPUNoUpdateFoundReason.onLatestVersion, "Radio is up to date", "You have 2.0, the newest version."),
        (.onNewerThanLatestVersion, "Radio is up to date", "You have 2.0, the newest version."),
        (.systemIsTooOld, "Your Mac is too old", "Update macOS."),
    ])
    func saysWhyThereIsNoUpdate(reason: SPUNoUpdateFoundReason, title: String, detail: String) {
        driver.showUpdateNotFoundWithError(NSError(domain: SUSparkleErrorDomain, code: 1001, userInfo: [
            SPUNoUpdateFoundReasonKey: NSNumber(value: reason.rawValue), NSLocalizedDescriptionKey: "Your Mac is too old", NSLocalizedRecoverySuggestionErrorKey: "Update macOS.",
        ])) {}
        guard case .message(title, detail, _) = status.step else {
            Issue.record("\(status.step)")
            return
        }
    }

    @Test func saysInFrontWhatWentWrongAndClosesOnOK() {
        var acknowledged = 0
        driver.showUpdaterError(CocoaError(.fileNoSuchFile)) { acknowledged += 1 }
        guard case .message("Radio couldn\u{2019}t update", _, let done) = status.step else {
            Issue.record("\(status.step)")
            return
        }
        #expect(window.shown == [true] && window.closes == 0)
        done()
        #expect(window.closes == 1 && acknowledged == 1)
    }

    @Test func triesToQuitAgainInsteadOfShowingTheWindowWhileItInstalls() {
        var quits = 0
        driver.showInstallingUpdate(withApplicationTerminated: false) { quits += 1 }
        driver.showUpdateInFocus()
        #expect(window.shown.isEmpty && quits == 1)
        driver.dismissUpdateInstallation()
        #expect(window.closes == 1)
        driver.showUpdateInFocus()
        #expect(window.shown == [true] && quits == 1)
    }

    /// Whether it's updating, and can still be stopped.
    private var canCancel: Bool? {
        guard case .updating(let cancel) = status.step else {
            return nil
        }
        return cancel != nil
    }

    private final class Window {
        var shown: [Bool] = []
        var closes = 0
    }
}
