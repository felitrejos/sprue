# Motion, haptics and sound

## Values to start from

| For | Animation |
| --- | --- |
| A row or value that changes | `.snappy(duration: 0.25)` to `0.35` |
| A page or a height | `.smooth(duration: 0.3)` to `0.4` |
| Hover | `.easeOut(duration: 0.15)` |
| A press | `.spring(duration: 0.2, bounce: 0.3)` |
| Picking something up | `.spring(response: 0.27, dampingFraction: 0.8)` |
| A page that follows a swipe | `Swipe.settle` in Sprue |
| A panel opening, closing | 0.18 s ease-out, 0.12 s ease-in, opacity only |

Closing is faster than opening. A bounce belongs to something with weight, and menus have none.

A spring's feel is mostly its first 50 ms. If a movement feels weak next to one you admire, film both at
60 frames a second and compare how soon each reaches top speed, before touching the damping.

## Rules

- Animate the content and not the window. `setFrame(_:display:animate:)` steps and snaps. Make the window
  as large as it will need and move what's inside.
- Attach `.animation(_:value:)` to the value that changes. A bare `withAnimation` around a model change
  also animates everything else that reads it.
- Swap a page as one piece. Rows that share an identity across two pages slide over each other.
- An interrupted animation has to continue from where it is, also in the middle of a turn. Try it twice
  as fast as anyone would.
- Input always works during an animation.
- Read `accessibilityReduceMotion`. Replace movement with a short fade, and keep looping things still.
- If it reads wrong after two tries, leave it out. Instant is a fine animation.

## Characters and living things

- Move the body, and let the eyes stay in the face. Features that slide on a still shape look broken.
- Give several characters slightly different timing, or they look like one picture repeated.
- They react to a hand: look at the pointer, jump when tapped, hang when carried, land when dropped.
- They sleep when nothing happens, and stop drawing when nobody looks.

## Haptics

A tap confirms what the hand is doing at that moment: a dragged thing snaps into place, a swipe passes the
point where it will go through, a slider reaches its middle. Never for something the app did by itself.
`Trackpad` in Sprue also works while another app is in front, where `NSHapticFeedbackManager` stays
silent, so menu bar panels need it.

## Sound

Quiet, short, and off when the Mac is muted. Use a recording of the real object. Nothing plays on hover.
