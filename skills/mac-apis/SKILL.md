---
name: mac-apis
description: Picks the right macOS API, public or private, and shows how to check that it exists, what it needs and where it breaks. Covers menu bar items, panels and windows, Liquid Glass, haptics, sound capture, login items, watching files and apps, permissions, and private APIs that are worth their risk or not. Use it before writing code against any AppKit, SwiftUI or system framework, when an API is missing, deprecated or behaves oddly, and whenever a private API comes up.
---

# macOS APIs

## Look it up first

Most wrong fixes come from an API that was remembered and not read. Before using one:

```sh
scripts/find-api.sh glassEffect                       # declared where, since which macOS
scripts/find-api.sh AudioHardwareCreateProcessTap CoreAudio
```

This reads the SDK the compiler uses. If the name isn't there it says so and lists close ones. Then read
the comment around the declaration in that header, since AppKit's best documentation is there, and
Apple's page for what it doesn't say. If the behaviour is still unclear, write 20 lines that show it.

Say where you got it: the header, a page, or a test you ran. "I think" isn't a source.

## Which one to use

| For | Use | And not |
| --- | --- | --- |
| A menu bar icon | `NSStatusItem` with a borderless `NSPanel` | `MenuBarExtra`: code can't open it, and it gives no access to its item |
| Clicks on it, macOS 27 | `NSStatusItem.expandedInterfaceDelegate`, plus the button's action for VoiceOver | Closing on `windowDidResignKey`, which reopens on the second click |
| Glass | `.glassEffect`, `GlassEffectContainer`, `.buttonStyle(.glass)`, `NSGlassEffectView` | A picture of glass, or stacked blurs |
| A blurred window | `NSVisualEffectView` with `.behindWindow` | A screenshot, which needs permission |
| SwiftUI in AppKit | `NSHostingView`, with `sizingOptions = []` where the window decides the size | Letting content resize a window under an icon |
| A shared model | `@Observable`, and `Observations` for code outside views | `ObservableObject` and Combine |
| Nested corners | `ConcentricRectangle`, or the arithmetic | A radius by eye |
| Reading a size or a scroll position | `onGeometryChange`, `onScrollGeometryChange` | `GeometryReader` with preferences |
| Open at login | `SMAppService.mainApp` (Sprue's `LoginItem`) | Login item helpers |
| Updates | Sparkle (Sprue's `Updater`) | Your own |
| Watching a folder | `DispatchSource` on its directory | A timer. `NSFilePresenter` misses files that are replaced |
| Another app's sound | `AudioHardwareCreateProcessTap` in Core Audio | A virtual driver, if hearing it is all you need |
| Files that other apps have open | `FileManager.replaceItemAt` | Delete, then write |
| Global shortcuts | `RegisterEventHotKey` in Carbon, which needs no permission | An event tap, which needs Accessibility |
| Text on this Mac's model | `FoundationModels`, after checking its availability | A server, for something this small |

## macOS 26 or 27

Support 26 when it costs a few `#available` checks. It mostly matters for the menu bar:
`expandedInterfaceDelegate` and `NSGlassEffectView.effectIsInteractive` are 27 only. Liquid Glass itself
is in 26. Test on a real 26 before promising it, because building for it proves very little.

## Known traps

- **An inactive app is half blind.** A menu bar app usually isn't the active one.
  `NSHapticFeedbackManager` plays nothing and glass draws flat.
- **SwiftUI's `Menu` ignores `.buttonStyle(.glass)`** and stays flat next to glass buttons. Use
  `.menuStyle(.borderlessButton)`, add padding, then `.glassEffect(.regular.interactive())`.
- **Glass buttons look disabled in a window that can't become key.** Let it become key, or draw the button
  yourself with `.glassEffect`.
- **Covering the screen** takes one borderless `.nonactivatingPanel` for each `NSScreen`, at the
  `.screenSaver` level, with `.canJoinAllSpaces` and `.fullScreenAuxiliary`. Follow
  `NSApplication.didChangeScreenParametersNotification`, leave the keyboard with the app in front, and
  always have a way out: Escape, a button, and a time limit.
- **Windows open behind others.** Set `.regular`, activate, then order front. Go back to `.accessory`
  when the last window closes.
- **A borderless window refuses the keyboard** until it overrides `canBecomeKey`.
- **AppKit moves your panel.** `constrainFrameRect` keeps windows off the menu bar. Override it only for a
  window that belongs there.
- **A glass button stays pressed** if its menu opens from a `Task` or an async block. Open it in the
  action itself.
- **`NSPopUpButton` ignores the glass bezel.** Use a button with a menu.
- **A status item with `variableLength`** can stay wide. Set the length from the icon's size.
- **A web of permissions.** Each needs its text in Info.plist: `NSMicrophoneUsageDescription`,
  `NSAudioCaptureUsageDescription`, `NSAppleEventsUsageDescription`. With the hardened runtime, the
  microphone and Apple events need an entitlement too. A build signed ad hoc is asked again each time it
  changes.
- **A child process with two pipes** can deadlock when they're read one after the other. Read both at once.

## Private APIs

Some of the best details on the Mac are private. They're fine in an app you distribute yourself, never in
the App Store, and only in this form:

1. No public API does it. Check with the script again, since Apple often adds one a year later.
2. Missing means a little less nice, and never a crash or a broken feature.
3. It's reached by name at run time, in one file, and tested on the macOS versions you support.
4. It reads or draws. It doesn't touch other people's data, get around a permission or hide anything from
   the user.
5. The user knows. Tell them which one, what it buys, and what happens when it goes.

[references/private.md](references/private.md) lists the ones that proved worth it, with code, and the
ones that didn't.
