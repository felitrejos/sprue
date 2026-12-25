"""Puts an icon next to real apps' icons, large and at the sizes people see it.

    uv run --with pillow python sheet.py App.icon sheet.png [/Applications/Other.app ...]

The top row has every look macOS gives an icon. Below, the light and dark icons sit among the
other apps at 128, 64, 32 and 16 px.
"""
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

COMPOSER = Path(subprocess.check_output(["xcode-select", "-p"], text=True).strip()).parent / "Applications/Icon Composer.app"
LOOKS = ["Default", "Dark", "ClearLight", "ClearDark", "TintedLight", "TintedDark"]
SAVE_ICON = """
import AppKit
for app in CommandLine.arguments.dropFirst(2) {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    NSWorkspace.shared.icon(forFile: app).draw(in: NSRect(x: 0, y: 0, width: 1024, height: 1024))
    let name = URL(filePath: app).deletingPathExtension().lastPathComponent
    try! bitmap.representation(using: .png, properties: [:])!.write(to: URL(filePath: CommandLine.arguments[1]).appending(path: name + ".png"))
}
"""


def trimmed(path):
    """Without the clear margin, so icons with and without one are the same size."""
    image = Image.open(path).convert("RGBA")
    solid = image.getchannel("A").point(lambda alpha: 255 if alpha > 200 else 0)
    return image.crop(solid.getbbox())


icon, out, *apps = sys.argv[1:]
with tempfile.TemporaryDirectory() as folder:
    folder = Path(folder)
    for look in LOOKS:
        subprocess.run([
            COMPOSER / "Contents/Executables/ictool", icon, "--export-image", "--output-file", folder / f"{look}.png",
            "--platform", "macOS", "--rendition", look, "--width", "1024", "--height", "1024", "--scale", "1",
        ], check=True, stdout=subprocess.DEVNULL)
    ours = [trimmed(folder / f"{look}.png") for look in LOOKS]
    others = []
    if apps:
        (folder / "apps").mkdir()
        (folder / "save.swift").write_text(SAVE_ICON)
        subprocess.run(["swift", folder / "save.swift", folder / "apps", *apps], check=True)
        others = [trimmed(path) for path in sorted((folder / "apps").glob("*.png"))]

sheet = Image.new("RGB", (6 * 270 + 20, 290 + 2 * 420), "#8792a6")
for i, image in enumerate(ours):
    small = image.resize((250, 250), Image.LANCZOS)
    sheet.paste(small, (20 + i * 270, 20), small)
y = 290
for ground, mine in (("#e9ebef", ours[0]), ("#1d1f24", ours[1])):
    sheet.paste(ground, (0, y, sheet.width, y + 420))
    top = y + 20
    for size in (128, 64, 32, 16):
        x = 20
        for image in [mine, *others]:
            small = image.resize((size, size), Image.LANCZOS)
            sheet.paste(small, (x, top), small)
            x += size + size // 5
        top += size + 36
    y += 420
sheet.save(out)
