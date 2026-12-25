---
name: mac-writing
description: Writes the words of a Mac app and around it - labels, settings, empty states, errors, permission requests, onboarding, READMEs, changelogs, release notes and commit messages - so they sound like a person and not like marketing or AI. Use it whenever text in or about a Mac app is written, reviewed, shortened or "sounds off", including for libraries and tools.
---

# Words for a Mac app

Write what a careful friend would say, once, in as few words as still make sense. The best label is often
the one you delete.

## In the app

- **Say what happens.** "Show in the menu bar", not "Visibility" or "Enable menu item".
- **Use the word people use.** Speaker, not output device. In step, not synchronised.
- **One thing has one name** in the panel, Settings, the README and the code.
- **Don't explain what the control already says.** Add a line of help only when the effect can't be seen,
  or when something is wrong.
- **Follow the platform.** Sentence case for settings and descriptions. Title case for menu items and
  buttons. An ellipsis (…) when a command needs more input before it acts. "Settings…", never
  "Preferences".
- **Numbers and dates** go through `FormatStyle`, so they're right in every region.

| Moment | Write |
| --- | --- |
| Empty | What will appear here, and what makes it appear |
| Error | What happened, then the one thing to do. No codes, no "Oops", no apology |
| Permission | What the app does with it, and what it doesn't. "Listens for a second to line up your speakers. Nothing is saved." |
| Confirming a loss | Name what goes: "Delete 3 recordings?", with a button that says Delete |
| Done | Usually nothing. The change on screen is the message |

Give VoiceOver the state as well as the name: "Kitchen, asleep".

## README

People want to know what it is, what it looks like, and how to get it. In that order:

1. The icon, the name, and one plain sentence.
2. A picture of the real app on a real desktop, with made-up data.
3. Install, in two or three steps, including anything macOS will ask.
4. What it does, in a short list or table.
5. Requirements, building from source, license.

For a library: requirements, installation, one example that compiles, a table of its parts, license.

Keep it ordinary. No origin story, no metaphor for the architecture, no list of internals. Don't promise
what the next version will do, and don't describe a library as only what it holds today.

## Release notes and changelog

One sentence on what this version is about, then up to five bullets on what people can now do or what no
longer goes wrong. Leave out refactors, tests and anything a user can't notice.

> Perch 1.1 remembers where you left off.
>
> - Open a book at the page you closed it on, on any of your Macs.
> - Notes can have pictures.
> - Perch no longer loses its place when a file is renamed.

## Commits

An imperative sentence without a prefix or a full stop: "Keep the panel off the screen's right edge". The
body says what was wrong or why, in a few plain lines, and wraps at about 72 characters.

## What gives it away

Read it aloud. Rewrite when you see:

- em dashes, or sentences held together with semicolons and colons
- three short sentences in a row for effect, or "It's not X. It's Y."
- seamless, effortless, powerful, delightful, supercharge, unlock, elevate, simply, just
- bold on every other phrase, emoji as bullets, exclamation marks
- a closing line that sums up what was just said
- a claim nobody checked, such as "blazing fast"

Then cut a third and read it again.
