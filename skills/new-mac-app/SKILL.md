---
name: new-mac-app
description: Starts a new native Mac app and takes it from an idea to a signed release - the concept, name and brand object, a working menu bar app from a template built on Sprue, Settings, onboarding, updates and distribution outside the App Store. Use it whenever someone wants to make, start, plan or rethink a macOS app or menu bar utility, name one, design its first launch, or set up its releases, even if they only have a rough idea.
---

# A new Mac app

The other `mac-` skills go deep on one part. This one is the order to do things in, and what to
decide at each step.

| Part | Skill |
| --- | --- |
| App icon and menu bar icon | `mac-app-icon` |
| Layout, glass, motion, haptics | `mac-design` |
| Labels, README, release notes | `mac-writing` |
| Which API to use | `mac-apis` |
| Code and tests | `mac-swift` |
| CPU, energy, memory | `mac-performance` |

## 1. Decide what it is

Write half a page and show it before any code:

- **The job.** One sentence: who has which problem, and what the app does about it.
- **The first screen.** The one question it answers, and the one to three things on it.
- **What it won't do.** The features everyone will ask for that would make it a different app.
- **What exists.** Open the closest three apps. Say what they get wrong for this person. If macOS
  already does it well, say so now.
- **Where it lives.** A menu bar app for something checked or changed in seconds. A window for
  something worked in. Both only if the window has work of its own.

Try the riskiest technical part first, in a throwaway file of 50 lines. An app about sound that
can't hold two speakers in sync has no use for an icon.

## 2. Find its world

The name, the icon, the first launch and the small surprises should come from one physical object or
story, so they feel like one thing. Look for an object that does what the app does. An app that sends
work away and gets it back is a boomerang. One where speakers answer each other is a forest of
spirits that echo.

Offer three to five worlds from different places. For each: a name, its object, the menu bar icon and
what happens at first launch. Search GitHub and the App Store for the name. Recommend one, then let
the user choose from pictures and not from words.

Collect references from apps the user already loves, and open them instead of remembering them. Keep a
list of everything the user rejects, with the reason, so it doesn't come back in another form.

## 3. Start from the template

```sh
scripts/new-app.sh Perch com.example.perch ~/Developer/perch
cd ~/Developer/perch && scripts/build-app.sh && open build/Perch.app
```

It needs Xcode 27 and XcodeGen, and gives you a working app for macOS 26 and later:

- a menu bar icon with a glass panel that behaves like a menu: it closes on a click outside, Escape
  or another app, and costs nothing while closed
- a Settings window from Sprue, a main menu, and a Dock icon only while a window is open
- a model with settings that survive a restart
- tests that never open the app or touch its settings, and pictures of the panel and Settings

Take Sprue's components before writing your own. If an app needs one Sprue doesn't have, build it in
the app first, and move it to Sprue when a second app wants it.

For an app with a main window, keep the project, tests, model and Settings, and replace
`Sources/App/Shell`.

## 4. Build in this order

1. The core, with tests and no interface.
2. The panel or window with real data. Use it for a day.
3. The states people really meet: nothing yet, one item, too many, very long names, no permission,
   offline, an error.
4. Settings, only for choices that people truly make differently. Pick a good default for the rest.
5. The icon, then the first launch: [references/first-launch.md](references/first-launch.md).
6. One small surprise from the app's world, hidden where a curious person finds it. A character that
   follows the pointer, or can be picked up and dropped.
7. Performance, then the release: [references/release.md](references/release.md).

Show the user the running app or a picture after each of these, and a storyboard or two or three
options before anything big and visual. Rebuilding an onboarding is slow, and drawing three isn't. If
you were asked to work alone, still make the options, pick one, and say why.

## 5. Before calling it done

- Light and dark, a light and a dark wallpaper, Reduce Motion, Reduce Transparency, Increase
  Contrast, VoiceOver, and the keyboard alone.
- Two displays, and a menu bar with a notch and too many icons.
- Permissions denied, then allowed later in System Settings.
- An update from the previous version, with the user's settings intact.
- 0% CPU with everything closed.

Say plainly what you couldn't check.
