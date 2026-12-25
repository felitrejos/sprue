---
name: mac-swift
description: How to write, structure and test Swift for native Mac apps with SwiftUI and AppKit - state, concurrency, the line between the two frameworks, project setup with XcodeGen, naming, and small fast tests that never open the app. Use it when writing, refactoring or reviewing any Swift or SwiftUI code in a Mac app or package, and when setting up its project or tests.
---

# Swift for Mac apps

The project's own conventions come first. This is for what they leave open.

## Shape of a project

- **XcodeGen.** `project.yml` is in git and the `.xcodeproj` isn't. Swift 6, warnings as errors, exact
  package versions.
- **A core without an interface** for anything with real logic (`AppCore`), so it can be tested in
  milliseconds. Then the app.
- **AppKit owns windows, panels, the menu bar and the app's life. SwiftUI owns what's inside them.** Going
  through `NSHostingView` at that one line avoids most fights with scenes.
- One `@Observable` model for what the app knows, passed in. No singletons and no global state.
- Files by feature, about one type each, and split when a file has two reasons to change.

## Writing it

- Name things for what they are to the person using the app. If a function needs "and", split it.
- Early exits with `guard`, then the main path without indentation.
- `private` by default, `let` by default, structs unless identity matters.
- Durations are `Duration` and sizes `CGFloat` with a named constant, in one place for the app.
- A comment says what the code can't: why this order, which system bug, which limit. If it says what the
  next line does, delete it.
- No fallback for a case that can't happen, no option nobody passes, no helper with one caller unless the
  name explains something.
- An error reaches a person or a log with its reason. `try?` only where the failure truly doesn't matter.

## SwiftUI

- Split views by what changes together. A small struct that reads one value redraws alone. A computed
  property inside a large view doesn't.
- `@State private` for what the view owns, a plain `let` for what it's given, `@Bindable` for an observable
  it edits, `@Environment` for what the whole tree shares.
- Keep `body` free of work: no sorting of long lists, formatting of files or loading.
- A closure in `TimelineView`, `Canvas` or a transition can run once more after the state behind it is gone.
  Unwrap there with `if let`, never with `!`.
- `ForEach` needs an identity that survives a change of order and name. Never the index.
- Prefer a modifier with a condition in it (`.opacity(isOn ? 1 : 0)`) over an `if` when the view is the
  same thing in both states, or its animation and state are lost.
- `.task(id:)` starts and cancels work with the view. A `Task` in `onAppear` runs on
  after the view is gone.
- Buttons are `Button`, with their label for VoiceOver, even when drawn as something else.

## Concurrency

- `@MainActor` for interface and model. Heavy work is an `async` function off it that returns a `Sendable`
  value.
- An actor for a thing with its own state and queue, such as a device or a file.
- Real-time audio threads take no locks, allocate nothing and never touch an actor. Hand values over with
  atomics.
- `@unchecked Sendable` and `nonisolated(unsafe)` need a reason in a comment.
- Cancel what you start. Keep the `Task`, monitor or observer, and remove it in the same place that made
  it. Write that part first, because windows and display links are where Mac apps leak.
- `Task.sleep` in a test is a race. Wait for the condition.

## Tests

Few, fast and about promises: one test for each thing that would make a user complain, and one for each
bug that got through. Write it first and see it fail for the right reason.

- **Compile the app's sources into the test bundle**, without `Main.swift`, as the template does. Tests then
  never launch the app, ask for permissions or go online.
- Give the model its dependencies: `UserDefaults` that stay in memory, a clock, a closure that opens
  links. A few closures beat a protocol with a mock.
- Interface behaviour goes through real events: put the view in a window far offscreen, send
  `NSEvent`s, and look at the model.
- Pictures in a snapshot test are for looking at, not for comparing pixels.
- Leave out tests of constants, copy, Apple's code, or what the compiler checks.

## Using the app

Build without warnings, run the tests, then open the app and use what you changed. Tests miss crashes that
the first press finds.

`scripts/drive.swift` lists a running app's windows and controls and presses one by name, so a menu bar panel
can be opened and used without taking anyone's mouse. Real clicks, hover and drags still need a hand, so
say which ones nobody tried.

```sh
swiftc scripts/drive.swift -o /tmp/drive
/tmp/drive <pid> press "Perch"                    # opens the panel
/tmp/drive <pid>                                  # window ids, frames and controls
screencapture -x -o -l <window id> window.png     # a window alone, in which panel glass turns flat grey
screencapture -x -R<x,y,width,height> screen.png  # that part of the screen, with the real glass
```

Launch arguments override settings for one run, which beats waiting 20 minutes or changing the Mac:
`App.app/Contents/MacOS/App -minutes 1 -NSRequiresAquaSystemAppearance YES`.
