---
name: mac-performance
description: Measures and lowers what a native Mac app costs in processor time, instructions, energy, wakeups, memory and dropped frames. Use it when an app feels slow, warm, janky or heavy, when Activity Monitor shows CPU at idle, before adding an animation or a background task, and before a release, even if the user only says "make it lighter" or "why is my fan on".
---

# Making a Mac app light

Measure the real app, find the part that costs, change that part, and measure the same thing
again. Guesses about SwiftUI are wrong often enough that an unmeasured fix is usually just more
code.

## The budget

| State | Aim for |
| --- | --- |
| Idle, everything closed | 0% CPU, under 1 wakeup a second, under 60 MB |
| A panel or window open, nothing moving | 0% |
| An animation on screen | As little as it needs, and 0% as soon as it's out of sight |

A menu bar app runs all day, so idle matters most. A cost that shows only while someone looks at
an animation is worth far less effort.

## Measure

Build the cost tool once. It reads the kernel's counters for a process, without root and without
slowing the app:

```sh
swiftc -O <this skill>/scripts/cost.swift -o /tmp/cost
/tmp/cost $(pgrep -x App) 10 3     # 3 runs of 10 seconds
```

- **Compare instructions, report CPU.** Apple silicon runs light work on slow cores at a low
  clock, so CPU % can stay the same or rise when the work falls. Instructions per second don't
  depend on the clock. CPU % and mW are what people feel.
- **Use a release build.** A debug build's Swift costs several times more, in other places.
- **Repeat the same scenario.** If an animation has a cycle, measure whole cycles. Four-second
  runs of one animation differed by 23%, and 16-second runs, one full cycle, by 3%.
- **Alternate A, B, A, B.** Two versions measured minutes apart also measure the minutes.
- **Know what's missing.** Drawing that WindowServer does for blurs, shadows and glass isn't in
  the app's numbers. Check it with the same tool on WindowServer's pid if you may (it needs root),
  or in Instruments.

A test harness measures the harness. Take the final numbers from the app as people run it.

## Find the cause

1. **Sample it.** `sample <pid> 3 -file out.txt`, then read "Sort by top of stack" and look for
   your own type names above it. `-mayDie` keeps the symbols if the app quits.
2. **Flip one switch per suspect.** In a scratch copy, put each suspect behind an environment
   variable: no shadow, no particles, a still body, half the frame rate, an empty view for the
   floor. Measure each on its own. The empty view tells you what the window itself costs.
   Check that each switch really changed the picture. An empty variable still counts as set.
3. **Use Instruments when that isn't enough.** `xcrun xctrace list templates` names them. SwiftUI
   shows which views update and why, Time Profiler where time goes, Animation Hitches late frames,
   CPU Counters and Processor Trace instruction-level detail.

   ```sh
   xcrun xctrace record --template 'Time Profiler' --attach <pid> --time-limit 10s --output run.trace
   ```

For memory: `footprint <pid>`, `leaks <pid>`, `heap <pid>`.

## What usually costs

- **A closed panel that still lays out.** SwiftUI keeps working in an ordered-out window. One app
  spent 5% of a core on relative times nobody could see. Make the `NSHostingView` when the panel
  opens and drop it when it closes.
- **`TimelineView(.animation)` that never pauses.** Pass `paused:`, and `minimumInterval:` when 30
  frames a second look the same. Stop it when the view is hidden, muted or asleep.
- **Polling.** Watch instead: `DispatchSource` for a file or folder, Core Audio property
  listeners, workspace notifications, `Observations` for your own model.
- **State read too high up.** A view that reads a value which changes every frame redraws all of
  its body. Read it in the smallest view that needs it, or inside `Canvas` or `visualEffect`.
- **SF Symbol effects that repeat.** Five spinners made from animated symbols took 37% of a core in
  one app. The same spinners as a `CAReplicatorLayer` took 1.5%.
- **`contentTransition(.numericText())` on numbers that change all the time.** Its memory can climb.
  Use it for a value that changes now and then.
- **Text fields and hosting views in the status item.** Draw a template image instead.
- **Images drawn at the wrong size.** Decode and scale once, keep the result, and draw that.
- **Shadows and blurs on moving things.** Put the shadow on a still parent, or draw it into the
  picture. Measure first, because this often turns out to be nothing.
- **Work at launch.** Load what the first screen needs and start the rest after it shows.

## When to stop

Keep a change if it wins clearly and stays simple. Ten attempts on one animation once found
nothing better than 12% without changing its look, so the code stayed as it was. Report before and
after from the same tool, in the same scenario, and say what you didn't measure.
