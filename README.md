<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/icon-dark.png">
    <img src="assets/icon-light.png" alt="Sprue's icon: a hobby knife across a model kit made of glass, with a window, a dial and a switch in its frame" width="160">
  </picture>
</p>

<h1 align="center">Sprue</h1>

<p align="center">
  <b>Components for macOS apps.</b>
</p>

<p align="center">
  <a href="https://github.com/felitrejos/sprue/actions/workflows/ci.yml"><img src="https://github.com/felitrejos/sprue/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <img src="https://img.shields.io/badge/macOS-26%2B-black" alt="macOS 26+">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license"></a>
</p>

Sprue is a Swift package of components for macOS apps, built with SwiftUI and
AppKit.

## Requirements

- macOS 26 or later
- Xcode 27 or later

Sprue uses private macOS APIs for window corners and haptic feedback, so it isn't
suitable for apps on the Mac App Store.

## Installation

In Xcode, choose **File > Add Package Dependencies** and enter:

```
https://github.com/felitrejos/sprue
```

Or add it to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/felitrejos/sprue", exact: "0.2.0")
]
```

The package has two products:

- `Sprue`: the components.
- `SprueUpdates`: app updates with [Sparkle](https://sparkle-project.org). Add
  it only if your app needs them.

## Usage

```swift
import Sprue
import SwiftUI

struct GeneralSettings: View {
    @AppStorage("playSounds") private var playSounds = true

    var body: some View {
        SettingCard {
            LoginItem()
            SettingRow(title: "Play sounds") {
                SettingSwitch(title: "Play sounds", isOn: $playSounds)
            }
        }
        .padding(40)
    }
}

let window = GlassWindow(size: CGSize(width: 480, height: 200), content: GeneralSettings())
window.makeKeyAndOrderFront(nil)
```

## Components

| Component | Description |
| --- | --- |
| `GlassWindow` | An `NSWindow` with a glass background and SwiftUI content |
| `SettingSection`, `SettingCard`, `SettingRow` | The layout of a settings page |
| `SettingValue`, `SymbolTile` | A value and an icon for a row |
| `SettingSwitch` | A glass switch |
| `GlassSwitch` | The same switch for AppKit |
| `LoginItem` | An "Open at login" setting |
| `AppIcon` | The app's icon at any size |
| `UpdateView` | The content of a software update window |
| `Swipe` | A two-finger swipe to go back |
| `Trackpad` | Haptic feedback |

`SprueUpdates` adds `Updater`, which finds and installs updates and shows them
in `UpdateView`. Set `SUFeedURL` and `SUPublicEDKey` in your app's Info.plist,
as described in [Sparkle's documentation](https://sparkle-project.org/documentation/).

## Development

Run the tests with `swift test`. Changes are listed in the
[changelog](CHANGELOG.md).

## License

Sprue is available under the [MIT license](LICENSE).
