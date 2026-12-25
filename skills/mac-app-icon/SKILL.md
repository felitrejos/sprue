---
name: mac-app-icon
description: Designs and builds Mac app icons and menu bar icons, from the idea to a finished Icon Composer .icon file with Liquid Glass, 3D renders, light, dark, clear and tinted looks, and a matching SF Symbol for the menu bar. Use it whenever a Mac app needs an icon, a logo, a menu bar glyph, or an icon that looks "flat", "generic" or "AI-made" fixed, including for libraries and tools that want a logo in the style of Mac apps.
---

# Mac app icons

A great Mac icon is one real object, lit well, that says what the app is about. People see it at
32 px in the Dock, so the silhouette decides and the detail is a reward for looking closer.

## 1. Find the object

Look for an object, not a symbol of the category. A speech bubble, a bolt, a gradient letter or a
sparkle could belong to any app. Ask:

- What thing in the real world does what this app does? A hand bell for a timer that calls you
  back. A hobby knife on a model kit for a set of parts.
- Does it come from a craft, a place or a story, and does that also give the app its name?
- Can it do something? The object should be able to swing, wake up or fall, since the first
  launch, the menu bar icon and small surprises will use it too.
- Is it free? Search the App Store and GitHub for the name and similar icons.

Then go wide before going deep. One idea polished for hours is the usual way to a forgettable icon.

1. Write half a page: what the app does and for whom, where its name comes from, icons and apps the
   user loves, and everything they've turned down. Add to it after every answer.
2. Sketch 25 or more flat black shapes, a few minutes each, from at least six places: the job as a
   verb, the name, an object from that world, a tool, a sign its users know, one simple rule. Put
   them on one sheet with a 16 px copy of each.
3. Cut to four to six that really differ. Drop any that need explaining or turn to mush when small.
4. Search images for look-alikes of each, and drop what another company could claim. This isn't a
   trademark check, so say that.
5. Finish those roughly as real icons, put them on one numbered sheet, and say which you'd pick and
   what's weak about each, that one included. Then wait. People can't choose from a description. If
   nobody can answer, take your pick and say so.

## 2. Study icons up close

Open the closest great icons at 1024 px and write down how they're built: how much of the tile the
object fills, its angle, where the light comes from, what is glass and what isn't, how many
colours. `scripts/sheet.py` saves any installed app's icon. Borrow the construction, never the
glyph.

What tends to hold:

- One object, or one tool lying across one thing. It fills 70 to 80% of the tile.
- Two or three colours, one of them strong. Dark and light tiles each get their own colours,
  because a light icon that is only darkened looks dirty.
- Light from the upper left, a soft shadow below and a thin bright edge on the far side.
- Real materials: metal with a gradient to mirror, wood with grain, glass with thickness.

## 3. Build it

Use both techniques in one icon when it helps. Apple's own tool icons do.

**Glass, for tiles, panels, frames and anything flat.** Draw each layer as a white SVG at
1024 × 1024, and let macOS make it glass. It then follows the system's looks and light. A render
of glass is a picture of glass and doesn't.

**A 3D render, for the hero object.** Needs Blender. Write the object as a short Python file with the
helpers in `scripts/studio.py`:

```python
key_and_rim()
transparent()                       # or backdrop("#e9ebef", "#1b1e24") for a render that fills the tile
brass = steel("brass", "#e8b45a", 0.3)
grip = material("grip", "#3a2016", 0.35)
def bell():
    lathe("body", rounded([(0, -3), (2.7, -3), (2.55, -2.5), (1.8, -1.2), (1.45, 0.7), (0.8, 1.4), (0, 1.4)], 0.2), brass)
    lathe("handle", rounded([(0, 1.2), (0.45, 1.2), (0.34, 1.9), (0.62, 3.2), (0.45, 4), (0, 4.1)], 0.15), grip)
group(bell, location=(0, -0.4, 2.8), rotation=(0, 0, -14))
softbox((-4, -7, 9), 8, 6, 9 if dark else 5)   # what the lower half of the brass mirrors
```

```sh
scripts/render.sh bell.py light bell-light.png            # a draft in seconds
scripts/render.sh bell.py dark bell-dark.png 1024 512     # the final one
```

A render that only looks like a render is worse than a flat icon, so read
[references/light.md](references/light.md) before the first one. Then go at least three rounds: put it
beside a photo of the same kind of object, write down the three biggest differences, fix those.

If Blender isn't installed, ask before downloading it, or build the icon from glass layers alone.

**Put it together.** `scripts/make_icon.py` writes the `.icon` from a short list of layers, with a
light and a dark look. Its header explains the format. Add the file to the app's sources. Xcode
compiles it when `ASSETCATALOG_COMPILER_APPICON_NAME` is the file's name without the extension.

## 4. Look at it like a user

```sh
uv run --with pillow python scripts/sheet.py App.icon sheet.png /Applications/Xcode.app /System/Applications/Music.app
```

Open the sheet and check:

- At 32 and 16 px, can you still tell what it is? If not, make the object bigger and drop detail.
- Next to the others, is it the same weight, or louder, smaller or flatter?
- Dark, clear and tinted: is the object still there? macOS makes the last two by itself from the
  light and dark ones, and a render that is one mid-grey disappears in them. If so, give the
  layer a third, brighter picture for them.
- Does it look like it belongs with the user's other apps?

Show the sheet, not the 1024 px picture, which flatters everything.

## 5. The menu bar icon

Draw the same object as a flat shape, not a shrunken icon. It's a template image, so it's one
colour that macOS tints, about 16 pt tall.

- Two or three shapes at most, with gaps of at least 1 pt, or they close up.
- Make it a custom SF Symbol, so it matches the weight of the icons around it and can use symbol
  effects. `scripts/make_symbol.py` turns a small SVG into one. Draw it at 14.5 pt, regular, with
  the large scale, then compare it with its neighbours and adjust by half points.
- A state change should change the shape (eyes close, a line falls), since colour alone is lost on
  a tinted menu bar. Keep colour for something the user turns on.
- `NSStatusBarButton` can't play symbol effects. Put an `NSImageView` in the button, give it no
  hit testing, and animate that.
- Check it on a light and a dark wallpaper, next to Wi-Fi and the battery.
