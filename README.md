<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/icon-dark.png">
    <img src="assets/icon-light.png" alt="Sprue's icon: a hobby knife across a model kit made of glass, with a window, a dial and a switch in its frame" width="160">
  </picture>
</p>

<h1 align="center">Sprue</h1>

<p align="center">
  <b>Components for Mac apps, in SwiftUI.</b>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-26%2B-black" alt="macOS 26+">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license"></a>
</p>

A sprue is the frame a model kit comes in, with parts you cut out as you need
them. This one is a component library: its parts look the same in every app,
and each app brings its own icon, art and words.

## What's inside

**Sprue**

- **A Settings window.** A glass window with cards, rows, sections and colored
  tiles, and a row to open the app at login.
- **A switch.** Click it, drag it or press the space bar. It works in SwiftUI
  and AppKit.
- **Software Update.** What's new in a version, then how far along it is.
- **Two-finger swipe.** Go back a page, with a tap from the trackpad halfway.

**SprueUpdates**

- **An updater.** It finds, downloads and installs new versions with
  [Sparkle](https://sparkle-project.org), and shows them in Sprue's Software
  Update. It's separate, so an app's tests can leave it out. The app's
  Info.plist needs Sparkle's `SUFeedURL` and `SUPublicEDKey`.

## Add it to an app

Pin an exact version, so an app only changes when you choose to update it. With
[XcodeGen](https://github.com/yonaskolb/XcodeGen), in `project.yml`:

```yaml
packages:
  Sprue:
    url: https://github.com/felitrejos/sprue
    exactVersion: 0.2.0
targets:
  App:
    dependencies:
      - package: Sprue
        products: [Sprue, SprueUpdates]
```

Then build a Settings window from its parts:

```swift
import Sprue
import SwiftUI

struct General: View {
    @AppStorage("sound") private var sound = true

    var body: some View {
        SettingCard {
            LoginItem()
            SettingRow(title: "Play a sound") {
                SettingSwitch(title: "Play a sound", isOn: $sound)
            }
        }
        .padding(40)
    }
}

@MainActor func openSettings() {
    let window = GlassWindow(size: CGSize(width: 480, height: 200), content: General())
    window.makeKeyAndOrderFront(nil)
}
```

Sprue needs macOS 26 or later.

## Working on it

```sh
swift test
```

To try a change in an app before releasing it, point the app at your copy with
`path: ../sprue`. A release is a tag, with its changes in the
[changelog](CHANGELOG.md).

## License

[MIT](LICENSE)
