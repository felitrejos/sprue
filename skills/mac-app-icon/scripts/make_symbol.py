"""Makes a custom SF Symbol for the menu bar from a drawing.

    python3 make_symbol.py glyph.svg Symbols.xcassets/app.symbolset

The drawing is an SVG with viewBox="0 0 100 100" and one or two <path>s, filled, with absolute
commands (M L H V C Q A Z). Make the shape about 82 tall, from 9 to 91, to match the menu bar's
own icons. Holes are subpaths that run the other way round, and each shape has to be one outline:
where two filled subpaths overlap, holes close up. A second path is a second layer,
which hierarchical and palette rendering can tint. Load it by the set's name with
NSImage(symbolName: "app", bundle: .main, variableValue: 1), or Image("app") in SwiftUI.
In tests that compile the app's sources, the bundle is Bundle(for:) of one of its classes.
NSImage(systemSymbolName:) finds only Apple's.
"""
import json
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ARGUMENTS = {"M": "xy", "L": "xy", "H": "x", "V": "y", "C": "xyxyxy", "Q": "xyxy", "A": "rr000xy", "Z": ""}
SIZES = [("S", 696, 1.0), ("M", 1126, 1.2821), ("L", 1556, 1.6537)]
MIDDLE, SCALE, CAP = 1430, 0.915, 70.459


def commands(path):
    parts = re.findall(r"([A-Za-z])([^A-Za-z]*)", path)
    for letter, text in parts:
        if letter not in ARGUMENTS:
            sys.exit(f"\"{letter}\" isn't supported: use absolute M L H V C Q A Z")
        numbers = [float(n) for n in re.findall(r"-?(?:\d+\.?\d*|\.\d+)(?:e-?\d+)?", text)]
        kinds = ARGUMENTS[letter]
        for i in range(0, max(len(numbers), 1), max(len(kinds), 1)):
            yield letter, list(zip(kinds, numbers[i:i + len(kinds)]))


def placed(path, scale, x, y):
    move = {"x": lambda n: (n - 50) * scale + x, "y": lambda n: (n - 50) * scale + y, "r": lambda n: n * scale, "0": lambda n: n}
    return "".join(letter + " ".join(f"{move[kind](n):.4f}".rstrip("0").rstrip(".") for kind, n in numbers) for letter, numbers in commands(path))


def width(paths):
    """How far the points reach from the middle, for the symbol's margins."""
    return max(abs(n - 50) for path in paths for _, numbers in commands(path) for kind, n in numbers if kind == "x")


source, out = Path(sys.argv[1]), Path(sys.argv[2])
paths = [element.get("d") for element in ET.parse(source).iter() if element.tag.endswith("path")]
if not 1 <= len(paths) <= 2:
    sys.exit(f"{source} has {len(paths)} paths, and a symbol takes one or two")

guides, symbols = "", ""
for size, baseline, factor in SIZES:
    scale, half = SCALE * factor, (width(paths) + 2) * SCALE * factor
    for name, y in (("Baseline", baseline), ("Capline", baseline - CAP)):
        guides += f'  <line id="{name}-{size}" style="fill:none;stroke:#27AAE1;stroke-width:0.5;" x1="263" x2="3036" y1="{y:.3f}" y2="{y:.3f}"/>\n'
    for name, x in (("left", MIDDLE - half), ("right", MIDDLE + half)):
        guides += f'  <line id="{name}-margin-Regular-{size}" style="fill:none;stroke:#00AEEF;stroke-width:0.5;" x1="{x:.2f}" x2="{x:.2f}" y1="{baseline - 75}" y2="{baseline + 19}"/>\n'
    symbols += f'  <g id="Regular-{size}">\n'
    for i, path in enumerate(paths):
        level = ("primary", "secondary")[i]
        symbols += f'   <path class="monochrome-{i} multicolor-{i}:tintColor hierarchical-{i}:{level}" d="{placed(path, scale, MIDDLE, baseline - CAP / 2)}"/>\n'
    symbols += "  </g>\n"

name = out.name.removesuffix(".symbolset")
out.mkdir(parents=True, exist_ok=True)
(out / f"{name}.svg").write_text(f"""<?xml version="1.0" encoding="UTF-8"?>
<svg version="1.1" xmlns="http://www.w3.org/2000/svg" width="3300" height="2200">
 <g id="Notes">
  <rect height="2200" id="artboard" style="fill:white;opacity:1" width="3300" x="0" y="0"/>
  <text id="template-version" style="stroke:none;fill:black;font-family:sans-serif;font-size:13;" transform="matrix(1 0 0 1 263 322)">Template v.3.0</text>
 </g>
 <g id="Guides">
{guides} </g>
 <g id="Symbols">
{symbols} </g>
</svg>
""")
info = {"author": "xcode", "version": 1}
(out / "Contents.json").write_text(json.dumps({"info": info, "symbols": [{"filename": f"{name}.svg", "idiom": "universal"}]}, indent=2) + "\n")
catalog = out.parent / "Contents.json"
if out.parent.suffix == ".xcassets" and not catalog.exists():
    catalog.write_text(json.dumps({"info": info}, indent=2) + "\n")
