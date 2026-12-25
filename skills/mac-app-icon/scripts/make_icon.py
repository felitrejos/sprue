"""Builds an Icon Composer document from layers, with a light and a dark look.

    python3 make_icon.py spec.json App.icon

The spec lists the layers from front to back. A layer is an SVG, white on clear, that macOS
draws as glass in the fill given, or a PNG, such as a render, that it shows as it is. Paths
start from the spec's folder. A pair is [light, dark], and one value alone serves both. An image can
have a third, for the tinted looks, where a render's own colours are lost:

    {
      "background": [["#1fc8ff", "#0060f5"], ["#24272d", "#0e0f12"]],
      "layers": [
        {"image": ["knife-light.png", "knife-dark.png", "knife-tinted.png"]},
        {"image": "frame.svg", "fill": ["#ffffffcc", ["#2fb4ff", "#1068f2"]], "translucency": 0.5, "shadow": 0.5},
        {"image": "grid.svg", "fill": "#3b7fb088", "glass": false, "only": "dark"}
      ]
    }

A fill is a colour, #rrggbb or #rrggbbaa, or two of them for a gradient from top to bottom.
Where a pair has a gradient on either side, the other side can be a single colour. For two single
colours, write the dark one twice: ["#ffffff", ["#000000", "#000000"]].
"""
import json
import shutil
import sys
from pathlib import Path


def color(hex):
    digits = hex.lstrip("#").ljust(8, "f")
    return "srgb:" + ",".join(f"{int(digits[i:i + 2], 16) / 255:.5f}" for i in range(0, 8, 2))


def fill(value):
    if isinstance(value, str):
        return {"solid": color(value)}
    return {
        "linear-gradient": [color(stop) for stop in value],
        "orientation": {"start": {"x": 0.5, "y": 0}, "stop": {"x": 0.5, "y": 1}},
    }


def looks(value):
    """The light and dark value of a pair, or None for a value that serves both."""
    if isinstance(value, list) and (isinstance(value[0], list) or isinstance(value[1], list)):
        return value
    return None


def specialized(key, light, dark):
    if light == dark:
        return {key: light}
    return {f"{key}-specializations": [{"value": light}, {"appearance": "dark", "value": dark}]}


def fills(value):
    light, dark = looks(value) or (value, value)
    return specialized("fill", fill(light), fill(dark))


def width(image):
    """A PNG's width in pixels. Icon Composer takes a pixel for a point, so a draft needs scaling up."""
    return int.from_bytes(image.read_bytes()[16:20]) if image.suffix == ".png" else 1024


def group(spec, folder, assets):
    images = spec["image"] if isinstance(spec["image"], list) else [spec["image"]] * 2
    for image in set(images):
        shutil.copy(folder / image, assets / Path(image).name)
    light, dark, *tinted = (Path(image).name for image in images)
    is_glass = spec.get("glass", light.endswith(".svg"))
    layer = {"name": Path(light).stem, "glass": is_glass, **specialized("image-name", light, dark)}
    if tinted:
        layer["image-name-specializations"].append({"appearance": "tinted", "value": tinted[0]})
    if (size := width(folder / images[0])) != 1024:
        layer["position"] = {"scale": 1024 / size, "translation-in-points": [0, 0]}
    if "fill" in spec:
        layer |= fills(spec["fill"])
    if "only" in spec:
        layer |= specialized("hidden", spec["only"] == "dark", spec["only"] == "light")
    shadow = spec.get("shadow", 0.5 if is_glass else 0)
    return {
        "layers": [layer],
        "shadow": {"kind": "neutral" if shadow else "none", "opacity": shadow},
        "specular": is_glass,
        "translucency": {"enabled": is_glass, "value": spec.get("translucency", 0.5)},
    }


source, out = Path(sys.argv[1]), Path(sys.argv[2])
spec = json.loads(source.read_text())
if out.exists():
    if not (out / "icon.json").exists():
        sys.exit(f"{out} exists and isn't an icon")
    shutil.rmtree(out)
assets = out / "Assets"
assets.mkdir(parents=True)
document = {
    **fills(spec["background"]),
    "groups": [group(layer, source.parent, assets) for layer in spec["layers"]],
    "supported-platforms": {"squares": ["macOS"]},
}
(out / "icon.json").write_text(json.dumps(document, indent=2) + "\n")
