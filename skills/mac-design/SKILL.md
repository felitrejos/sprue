---
name: mac-design
description: Designs and polishes native macOS interfaces in SwiftUI and AppKit - Liquid Glass, materials, menu bar panels, Settings windows, spacing, colour, motion, haptics and small delights. Use it for any new or existing Mac window, panel, row, control or animation, when something looks flat, cluttered, generic, janky or "not native", and to review a Mac interface, even if the user only says "make it nicer".
---

# Designing for the Mac

The system decides how things behave, and the app decides how they look. A person should never have to
learn how your panel closes, but they should know whose app it is.

Look at the real thing before and after every change: a focused window, at full size, light and dark.
Most mistakes below were invisible in code and obvious in a picture.

## Start with less

- One question per screen, and the one to three things that answer it. The rest is a click away.
- Show each thing once. Three pictures of the same idea on one page is clutter, however pretty.
- Before adding a label, a section or a setting, try removing one. A single row needs no section title.
- **Ask if it scales.** Names under each picture look good with two and break with twelve, or with
  "Living Room Speaker (Left)". Try nothing, one, twelve, and very long text.
- A label says what will happen. If a switch needs a sentence to be understood, rename the switch.
- Never hide a feature behind an unlabelled arrow. Show it on hover if you like, and also in a menu.

## Glass and materials

Liquid Glass is for things that float above content: controls, a menu bar panel, a sheet of buttons.
Content isn't glass.

| Surface | Use |
| --- | --- |
| Menu bar panel | One sheet of `.glassEffect(.regular, in:)` |
| Settings or a small utility window | A blur with a tint, as in Sprue's `GlassWindow` |
| Rows and cards on either | A faint fill, and no second material |
| Buttons and switches on them | Glass for all of them or for none |
| Text, lists, documents | A solid background |

- Regular glass, not clear, under text. Clear glass needs a dark layer behind it to stay readable.
- No glass on glass. Put neighbours in one `GlassEffectContainer`, so they blend and draw together.
- A whole Settings window in Liquid Glass is too see-through to read, and a solid one looks dead. A
  blur with a tint is the one that lasts.
- Put `.interactive()` only on what reacts to a click.
- Glass draws flat in an inactive window and in snapshots taken offscreen. Judge it live and focused.
- Use `.primary`, `.secondary` and `.tertiary` for text on glass, so vibrancy keeps it readable. A
  fixed grey disappears on some wallpaper.
- Check Reduce Transparency, Increase Contrast, and a white and a black window behind it.

## Colour

Colour means something or isn't there. The accent colour says "on" or "chosen". One filled button per
window at most. Define each colour once with a light and a dark value, and give the dark one its own
choice instead of an inversion.

## Shape and spacing

Values that work together, for a panel and a Settings window:

| | Panel | Settings |
| --- | --- | --- |
| Width | 340 to 360 | 620 with a 224 sidebar, or 480 without |
| Corner radius | 22 to 24 | 24, with 12 for cards |
| Row height | 34 | 41 |
| Inset | 8 around a row's background, 8 more inside | 16 to 20 |
| Text | 13, secondary 11 | 13, help 11, headings 13 semibold |

- Nested corners share a centre: inner radius = outer radius − inset.
- One inset for everything in a list, so icons, titles and controls line up in columns.
- Centre a status on its row, not on the title. If an icon is missing, let the text take its place or
  keep the place for all rows, but not half of them.
- Long names shorten in the middle, since the end often tells two apart. Give the control its size and
  let the name give way.
- Keep a window the same size when its pages change. No visible scroll bars in small windows.

## Menu bar panels

Start from the template in `new-mac-app`, which already handles this:

- It opens under the icon, lined up with its left edge and pulled back from the screen's edge.
- It closes on a click elsewhere, on Escape, and when another app or Space comes forward. A click on the
  icon closes it and doesn't reopen it. A right-click opens a real menu with Settings and Quit.
- Everything works from the keyboard, and VoiceOver can open it.
- At most 620 pt or 70% of the screen tall, then its list scrolls.
- The icon is calm. Nothing loops up there, and there is no count unless the user asks for one.

## Motion

Read [references/motion.md](references/motion.md) before writing an animation. In short: motion
explains where something came from, never makes anyone wait, and stops under Reduce Motion.

## Things to look for

These come up in almost every review:

- Hover: move the pointer quickly up and down the rows. The gap between two rows must not drop the
  highlight or let the wrong row show its button.
- Two tooltips or name tags at once while one fades.
- A shadow or a glow cut off at the window's edge. The window needs clear room around the content.
- A one-frame jump when a page, a height or a value changes.
- A click that misses, because only the text takes it. Add `.contentShape(.rect)`.
- Something that moves on its own forever. Calm it, or let it sleep.
- Focus rings, disabled states and the pressed state.

## Show it

Give the user pictures or the running app, with two or three real options for anything that is a matter
of taste, and say which one you'd take. When they reject one, write down why.
