<h1 align="center">mac-kit</h1>

<p align="center">
  <b>The parts my Mac apps share.</b><br>
  A Settings window, a glass switch and Software Update, in SwiftUI.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-26%2B-black" alt="macOS 26+">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license"></a>
</p>

mac-kit is a small component library. It looks the same in every app, and each
app brings its own icon, art and words.

## What's inside

**MacKit**

- **A Settings window.** A glass window with cards, rows, sections and colored
  tiles, and a row to open the app at login.
- **A switch.** Click it, drag it or press the space bar. It works in SwiftUI
  and AppKit.
- **Software Update.** What's new in a version, then how far along it is.
- **Two-finger swipe.** Go back a page, with a tap from the trackpad halfway.

**MacKitUpdates**

- **An updater.** It finds, downloads and installs new versions with
  [Sparkle](https://sparkle-project.org), and shows them in MacKit's Software
  Update. It's separate, so an app's tests can leave it out.

## Add it to an app

Pin an exact version, so an app only changes when you choose to update it. With
[XcodeGen](https://github.com/yonaskolb/XcodeGen), in `project.yml`:

```yaml
packages:
  MacKit:
    url: https://github.com/felitrejos/mac-kit
    exactVersion: 0.1.0
targets:
  App:
    dependencies:
      - package: MacKit
        products: [MacKit, MacKitUpdates]
```

Then build a Settings window from its parts:

```swift
import MacKit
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

mac-kit needs macOS 26 or later.

## Working on it

```sh
swift test
```

To try a change in an app before releasing it, point the app at your copy with
`path: ../mac-kit`. A release is a tag, with its changes in the
[changelog](CHANGELOG.md).

## License

[MIT](LICENSE)
