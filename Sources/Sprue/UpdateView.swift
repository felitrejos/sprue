import SwiftUI

/// The version of the running app, from its Info.plist.
public let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as! String

/// What Settings needs to look for updates. An app's tests can stand in for the real one.
@MainActor
public protocol Updates: AnyObject {
    /// Whether it looks for updates by itself.
    var checksAutomatically: Bool { get set }
    /// Whether ``check()`` can start now.
    var canCheck: Bool { get }
    /// Looks for an update now, and says what it found.
    func check()
}

/// How far along an update is, with what each button does.
public enum UpdateStep {
    /// Looking for a new version.
    case checking(cancel: () -> Void)
    /// There's a new version. `reply` says whether to install it.
    case found(version: String, notes: [String], reply: (Bool) -> Void)
    /// Downloading and installing it. `cancel` is nil when it can't be stopped.
    case updating(cancel: (() -> Void)?)
    /// Anything else to say, such as that the app is up to date.
    case message(title: String, detail: String, done: () -> Void)

    /// How big a window ``UpdateView`` needs.
    public var size: CGSize {
        let height: CGFloat = if case .found = self { 500 } else { 364 }
        return CGSize(width: 440, height: height)
    }
}

/// The list in a version's release notes.
package enum ReleaseNotes {
    package static func items(in markdown: String) -> [String] {
        markdown.split(separator: "\n").reduce(into: []) { items, line in
            if line.hasPrefix("- ") {
                items.append(String(line.dropFirst(2)))
            } else if line.hasPrefix("  "), let last = items.indices.last {
                items[last] += " " + line.trimmingCharacters(in: .whitespaces)
            }
        }
    }
}

/// The update ``UpdateView`` shows.
@MainActor
@Observable
public final class UpdateStatus {
    /// What it's doing now.
    public package(set) var step: UpdateStep
    /// How much of the update is done, from 0 to 1.
    public var progress = 0.0
    package let version: String
    package var canCheck = false

    /// Starts at `step`, such as one to preview, for an app that's at `version`.
    public init(step: UpdateStep, version: String = appVersion) {
        self.step = step
        self.version = version
    }
}

/// Software Update: what's new, then how far along it is.
public struct UpdateView<Backdrop: View>: View {
    let app: String
    let status: UpdateStatus
    let notesURL: (String) -> URL
    let tint: Color?
    let backdrop: Backdrop
    @Environment(\.openURL) private var openURL

    /// - Parameters:
    ///   - app: What the app is called.
    ///   - status: The update to show.
    ///   - notesURL: Where a version's full release notes are.
    ///   - tint: The color of its buttons, or nil for the accent color.
    ///   - backdrop: What's behind the app's icon, always in dark mode.
    public init(app: String, status: UpdateStatus, notesURL: @escaping (_ version: String) -> URL, tint: Color? = nil, @ViewBuilder backdrop: () -> Backdrop) {
        self.app = app
        self.status = status
        self.notesURL = notesURL
        self.tint = tint
        self.backdrop = backdrop()
    }

    public var body: some View {
        VStack(spacing: 0) {
            banner
                .layoutPriority(1)
            VStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text(title)
                        .font(.system(size: 22, weight: .bold))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Text(detail)
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .multilineTextAlignment(.center)
                if case .found(_, let notes, _) = status.step, !notes.isEmpty {
                    list(notes)
                } else {
                    Spacer(minLength: 0)
                }
                HStack {
                    buttons
                }
                .buttonStyle(.glass)
                .controlSize(.large)
                .tint(tint)
            }
            .buttonBorderShape(.capsule)
            .padding(20)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .navigationTitle("Software Update")
    }

    private var banner: some View {
        ZStack {
            if case .updating = status.step {
                AppIcon(side: 76)
                    .background { ring }
            } else {
                AppIcon(side: 92)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 100, maxHeight: 200)
        .background { backdrop }
        .clipped()
        .environment(\.colorScheme, .dark)
    }

    private func list(_ notes: [String]) -> some View {
        SettingCard {
            ScrollView {
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(Array(notes.enumerated()), id: \.offset) { _, note in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text("\u{2022}")
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)
                            Text(LocalizedStringKey(note))
                        }
                    }
                }
                .font(.system(size: 13))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
            }
        }
    }

    private var title: String {
        switch status.step {
        case .checking: "Checking for updates"
        case .found(let new, _, _): "\(app) \(new)"
        case .updating: "Updating \(app)"
        case .message(let title, _, _): title
        }
    }

    private var detail: String {
        switch status.step {
        case .checking, .found: "You have \(status.version)."
        case .updating: "It reopens when it\u{2019}s done."
        case .message(_, let detail, _): detail
        }
    }

    private var ring: some View {
        ZStack {
            Circle()
                .stroke(.white.opacity(0.2), lineWidth: 4)
            Circle()
                .trim(from: 0, to: status.progress)
                .stroke(.white, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: 138, height: 138)
        .accessibilityHidden(true)
    }

    @ViewBuilder private var buttons: some View {
        switch status.step {
        case .checking(let cancel):
            ProgressView()
                .controlSize(.small)
            Spacer()
            Button("Cancel", action: cancel)
                .keyboardShortcut(.cancelAction)
        case .found(let new, _, let reply):
            Button("What\u{2019}s new \u{2197}") {
                openURL(notesURL(new))
            }
            Spacer()
            Button("Later") { reply(false) }
                .keyboardShortcut(.cancelAction)
            Button("Update") { reply(true) }
                .buttonStyle(.glassProminent)
                .keyboardShortcut(.defaultAction)
        case .updating(let cancel):
            SettingValue(text: status.progress.formatted(.percent.precision(.fractionLength(0))))
                .accessibilityLabel("Update progress")
                .accessibilityValue(status.progress.formatted(.percent.precision(.fractionLength(0))))
            Spacer()
            Button("Cancel") { cancel?() }
                .disabled(cancel == nil)
                .keyboardShortcut(.cancelAction)
        case .message(_, _, let done):
            Spacer()
            Button("OK", action: done)
                .buttonStyle(.glassProminent)
                .keyboardShortcut(.defaultAction)
        }
    }
}
