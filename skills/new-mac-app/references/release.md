# Releasing outside the App Store

Private APIs, and much of what a menu bar app wants to do, rule out the App Store. This is a setup
that works without a paid developer account. With one, sign with Developer ID and notarize instead,
and skip the parts about Open Anyway and the self-signed certificate.

[Kodama](https://github.com/felitrejos/kodama) uses all of it. Copy `scripts/release.sh`,
`scripts/ci-xcodegen.sh`, `Resources/dmg/`, `.github/workflows/` and `.github/release-notes.md`, and
change the names. `release.sh` also reads `scripts/app.requirement`, the rule that every release is
signed by the same certificate, so make your own.

## The pieces

- **One certificate, forever.** Make a self-signed code signing certificate once and sign every
  release with it. An ad hoc signature changes with each build, and macOS then asks for every
  permission again.
- **Sparkle, through `SprueUpdates`.** Make the key pair with Sparkle's `generate_keys`. The public
  half goes into Info.plist as `SUPublicEDKey`. The private half signs updates and can't be replaced
  for people who already have the app, so keep a copy in a password manager.
- **`SUFeedURL` is permanent.** Installed copies ask that address for good. A GitHub release named
  `updates` that holds only `appcast.xml` works, and keeps the address the same for every version.
- **A disk image from `dmgbuild`,** with the app, Applications and a background in the app's style.
  Leave out `hide_extensions`, which breaks the app's signature.
- **The hardened runtime** needs `com.apple.security.cs.disable-library-validation` to load Sparkle,
  as a self-signed app and its frameworks have no team in common.

## The workflow

Pushing a tag such as `v1.0.0` publishes. It checks that the tag matches the version in
`project.yml`, runs CI, then builds, signs, packages and uploads in a protected `release` environment.

- Pin actions by commit, XcodeGen by checksum, and the Xcode version by path.
- Put the certificate in a temporary keychain, by path. Don't change the keychain search list, least
  of all on someone's own Mac, where it leads to password prompts all day.
- Pass secrets on standard input or in the environment, never as arguments.

Creating keys, making a repository public, and pushing a tag are the user's decisions. Ask each time.

## The first launch of an app that isn't notarized

macOS refuses to open a downloaded copy. The person goes to System Settings, Privacy & Security, and
chooses Open Anyway. Control-clicking the app no longer gets around it. Say this in the README and the
release notes, in two lines. Updates through Sparkle open normally.

An app opened from its disk image can't update itself. Offer to move it to Applications.

## Before the tag

1. Run the workflow's test steps from a fresh clone.
2. Build the disk image and install it like a stranger would, over the previous version.
3. Check that permissions, settings and "Open at login" survive, and that the update window appears in
   the older version once the release is up.

Clean up test builds afterwards. Many copies with one bundle ID confuse macOS about icons, permissions
and login items.
