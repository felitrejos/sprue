import SwiftUI

extension NSColor {
    static let switchOff = NSColor(light: NSColor(white: 0, alpha: 0.12), dark: .clear)

    convenience init(light: NSColor, dark: NSColor) {
        self.init(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light }
    }
}

/// Colors for the parts of Settings an app draws itself.
public enum SettingsColor {
    static let window = Color(nsColor: NSColor(light: NSColor(srgbRed: 0.62, green: 0.68, blue: 0.78, alpha: 0.3), dark: NSColor(white: 0, alpha: 0.35)))
    static let card = Color(nsColor: NSColor(light: NSColor(white: 1, alpha: 0.6), dark: NSColor(white: 1, alpha: 0.05)))
    static let border = shade(light: 0.08, dark: 0.08)
    static let separator = shade(light: 0.08, dark: 0.1)
    /// The line between a sidebar and its page.
    public static let divider = shade(light: 0.1, dark: 0.1)
    /// What's behind the selected row of a sidebar.
    public static let selection = shade(light: 0.06, dark: 0.075)

    private static func shade(light: Double, dark: Double) -> Color {
        Color(nsColor: NSColor(light: NSColor(white: 0, alpha: light), dark: NSColor(white: 1, alpha: dark)))
    }
}

/// A small colored tile with a symbol, which stands for a section of Settings.
public struct SymbolTile: View {
    /// The gray of a section with no color of its own.
    public nonisolated static let stone = [Color(red: 0.64, green: 0.62, blue: 0.60), Color(red: 0.47, green: 0.45, blue: 0.43)]

    /// The name of its SF Symbol.
    public let symbol: String
    /// Its colors, from top to bottom.
    public let colors: [Color]
    @Environment(\.appearsActive) private var isActive

    private let shape = RoundedRectangle(cornerRadius: 6)

    /// `symbol` is the name of an SF Symbol, and `colors` run from top to bottom.
    public nonisolated init(symbol: String, colors: [Color]) {
        self.symbol = symbol
        self.colors = colors
    }

    public var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 22, height: 22)
            .background(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom), in: shape)
            .overlay(shape.strokeBorder(.white.opacity(0.15), lineWidth: 0.5))
            .saturation(isActive ? 1 : 0)
            .opacity(isActive ? 1 : 0.6)
            .accessibilityHidden(true)
    }
}

/// Rows on a card, with a line between each.
public struct SettingCard<Content: View>: View {
    let content: Content

    private let shape = RoundedRectangle(cornerRadius: 12)

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        Group(subviews: content) { subviews in
            VStack(spacing: 0) {
                ForEach(subviews) { subview in
                    if subview.id != subviews.first?.id {
                        SettingsColor.separator
                            .frame(height: SettingCard<EmptyView>.separatorHeight)
                    }
                    subview
                }
            }
        }
        .background(SettingsColor.card, in: shape)
        .overlay(shape.strokeBorder(SettingsColor.border))
    }
}

extension SettingCard where Content == EmptyView {
    /// How tall the line between two rows is.
    public nonisolated static var separatorHeight: CGFloat { 1 }
}

/// Cards under a heading.
public struct SettingSection<Content: View>: View {
    let title: String
    let content: Content

    public init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.leading, 10)
                .accessibilityAddTraits(.isHeader)
            content
        }
    }
}

/// What a setting is called, with its control at the end.
public struct SettingRow<Trailing: View>: View {
    let title: String
    let help: String?
    let tile: SymbolTile?
    let trailing: Trailing
    @Environment(\.isEnabled) private var isEnabled

    /// `help` goes under the title, and `tile` in front of it.
    public init(title: String, help: String? = nil, tile: SymbolTile? = nil, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.help = help
        self.tile = tile
        self.trailing = trailing()
    }

    public var body: some View {
        HStack(spacing: 8) {
            tile
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13))
                    .foregroundStyle(isEnabled ? .primary : .secondary)
                if let help {
                    Text(help)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 9)
            Spacer(minLength: 16)
            trailing
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 41)
        .accessibilityElement(children: .contain)
    }
}

/// A value in place of a control.
public struct SettingValue: View {
    let text: String

    public init(text: String) {
        self.text = text
    }

    public var body: some View {
        Text(text)
            .font(.system(size: 13))
            .monospacedDigit()
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .truncationMode(.middle)
    }
}
