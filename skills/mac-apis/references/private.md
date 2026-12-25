# Private APIs

Used in shipping apps on macOS 26 and 27. Try each again on every new macOS.

## Worth it

| API | What it gives | If it goes |
| --- | --- | --- |
| `NSWindow._cornerRadius` | Rounder window corners, 24 pt | Standard corners |
| `NSWindow._hasActiveAppearance` | Live glass in a panel that isn't key | Flat glass |
| `MTActuatorActuate` and friends, in MultitouchSupport | Taps while the app is inactive | No taps |
| `CABackdropLayer` with `CAFilter` | A blur that fades out, as around Control Center | Only the shade is left |
| `responsibility_get_pid_responsible_for_pid` | Which app a helper process belongs to | Helpers show under their own names |

**Window corners and haptics** are in Sprue: `GlassWindow` and `Trackpad.tap()`. Use those.

**Live glass in an inactive panel.** AppKit asks the window, so an override is enough:

```swift
final class Panel: NSPanel {
    @objc func _hasActiveAppearance() -> Bool { true }
}
```

**A blur with a soft edge.** The mask's alpha says how much of the blur each point gets. Keep the radius
small: around 1.25 matches Control Center, and five times that is far too much.

```swift
@MainActor
enum BackdropBlur {
    /// Give the layer the frame to blur and set `filters` to this filter.
    static func layer() -> CALayer? {
        let layer = (NSClassFromString("CABackdropLayer") as? CALayer.Type)?.init()
        layer?.setValue(true, forKey: "windowServerAware")
        return layer
    }

    static func variable(radius: Double, mask: CGImage) -> NSObject? {
        let make = NSSelectorFromString("filterWithType:")
        guard let type = NSClassFromString("CAFilter") as? NSObject.Type, type.responds(to: make),
            let filter = type.perform(make, with: "variableBlur")?.takeUnretainedValue() as? NSObject
        else {
            return nil
        }
        filter.setValue(radius, forKey: "inputRadius")
        filter.setValue(true, forKey: "inputNormalizeEdges")
        filter.setValue(mask, forKey: "inputMaskImage")
        return filter
    }
}
```

**The app behind a helper.** A browser plays sound from a helper process. This gives the app to show:

```swift
private typealias ResponsiblePID = @convention(c) (pid_t) -> pid_t

func responsiblePID(for pid: pid_t) -> pid_t? {
    let anywhere = UnsafeMutableRawPointer(bitPattern: -2)  // RTLD_DEFAULT
    guard let symbol = dlsym(anywhere, "responsibility_get_pid_responsible_for_pid") else {
        return nil
    }
    let responsible = unsafeBitCast(symbol, to: ResponsiblePID.self)(pid)
    return responsible > 0 ? responsible : nil
}
```

## Not worth it

- **`NSGlassEffectView`'s hidden variants.** None of two dozen looked better than `.regular` with a tint.
- **`NSGlassEffectView._setPath:`** for a glass bubble with a pointer. It works, and it crashes the day the
  method goes, as nothing checks for it.
- **Anything that swizzles AppKit classes.** It changes windows that aren't yours, such as open panels.
- **Private entitlements.** They need Apple's signature or a Mac with its protection turned off.
