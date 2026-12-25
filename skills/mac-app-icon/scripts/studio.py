"""A small photo studio for app icons, run inside Blender.

    render.sh object.py light|dark out.png [pixels] [samples]

This sets up the camera, colours and helpers, then runs the object file with all of them in
scope. The object file builds the object and lights it. The camera sees 10.24 units across, so
one unit is 100 px of a 1024 px icon, with x to the right, y up and z towards the camera.

Names an object file can use: `dark` (which look is wanted), `transparent()` (only the object and
its shadow, for a layer that goes over glass), everything below, and `math`, `bpy`, `Vector`.
"""
import math
import sys

import bpy
from mathutils import Matrix, Vector

subject, look, out, *rest = sys.argv[sys.argv.index("--") + 1:]
pixels = int(rest[0]) if rest else 512
samples = int(rest[1]) if len(rest) > 1 else 64
dark = look == "dark"

for thing in list(bpy.data.objects):
    bpy.data.objects.remove(thing)
scene = bpy.context.scene

cycles = bpy.context.preferences.addons["cycles"].preferences
cycles.compute_device_type = "METAL"
cycles.refresh_devices()
for device in cycles.devices:
    device.use = device.type == "METAL"
scene.render.engine = "CYCLES"
scene.cycles.device = "GPU"
scene.cycles.samples = samples
scene.cycles.use_denoising = True
scene.cycles.max_bounces = scene.cycles.transmission_bounces = 16
scene.render.resolution_x = scene.render.resolution_y = pixels
scene.view_settings.view_transform = "AgX"
scene.view_settings.look = "AgX - Medium High Contrast"
scene.world = bpy.data.worlds.new("world")
scene.world.use_nodes = True


def color(hex):
    """Blender's linear colour for an sRGB hex string."""
    channels = [int(hex.lstrip("#")[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels] + [1]


# Camera. A long lens keeps the object's sides from spreading, as in a product photo.

DISTANCE = 10.24 * 200 / 36
lens = bpy.data.cameras.new("camera")
lens.lens, lens.sensor_width, lens.clip_end = 200, 36, 500
camera = bpy.data.objects.new("camera", lens)
scene.collection.objects.link(camera)
scene.camera = camera
camera.location = (0, 0, DISTANCE)


def aim(degrees):
    """Looks at the object from this far above it instead of straight on."""
    angle = math.radians(degrees)
    camera.location = (0, DISTANCE * math.sin(angle), DISTANCE * math.cos(angle))
    camera.rotation_euler = (-angle, 0, 0)


def transparent(shadow=3000 if dark else 1000):
    """Leaves out the background, but keeps the shadow that falls on it at z = 0.

    Cycles catches next to nothing from glowing panels such as `softbox`, so a lamp that lights
    only the ground casts the shadow. `shadow` is its power, and more is darker.
    """
    scene.render.film_transparent = True
    bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, 0))
    ground = bpy.context.object
    ground.is_shadow_catcher = True
    ground.visible_glossy = False  # or metal mirrors it as grey fog
    bpy.ops.object.light_add(type="AREA", location=(-5, 9, 14))
    lamp = bpy.context.object
    lamp.data.energy, lamp.data.size = shadow, 5
    lamp.rotation_euler = (-lamp.location).to_track_quat("-Z", "Y").to_euler()
    only = bpy.data.collections.new("ground")
    only.objects.link(ground)
    lamp.light_linking.receiver_collection = only


# Materials

def material(name, hex, rough=0.4, metal=0.0, coat=0.0, grain=0.0, grain_scale=200):
    """A surface. `coat` is a clear lacquer, `grain` fine bumps that keep it from looking digital."""
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    nodes, link = made.node_tree.nodes, made.node_tree.links.new
    surface = nodes["Principled BSDF"]
    surface.inputs["Base Color"].default_value = color(hex)
    surface.inputs["Roughness"].default_value = rough
    surface.inputs["Metallic"].default_value = metal
    surface.inputs["Coat Weight"].default_value = coat
    if grain:
        noise, bump, place = (nodes.new(f"ShaderNode{kind}") for kind in ("TexNoise", "Bump", "TexCoord"))
        noise.inputs["Scale"].default_value = grain_scale
        bump.inputs["Strength"].default_value = grain
        bump.inputs["Distance"].default_value = 0.01
        link(place.outputs["Object"], noise.inputs["Vector"])
        link(noise.outputs["Fac"], bump.inputs["Height"])
        link(bump.outputs["Normal"], surface.inputs["Normal"])
    return made


def steel(name="steel", hex="#c9ccd1", rough=0.2):
    return material(name, hex, rough, metal=1, grain=0.03, grain_scale=90)


def glass(name="glass", hex="#ffffff", rough=0.02):
    made = material(name, hex, rough)
    surface = made.node_tree.nodes["Principled BSDF"]
    surface.inputs["Transmission Weight"].default_value = 1
    surface.inputs["IOR"].default_value = 1.45
    return made


# Shapes

def mesh(name, points, faces, made_of, smooth=True):
    data = bpy.data.meshes.new(name)
    data.from_pydata(points, [], faces)
    data.materials.append(made_of)
    data.update()
    for face in data.polygons:
        face.use_smooth = smooth
    thing = bpy.data.objects.new(name, data)
    scene.collection.objects.link(thing)
    return thing


def bevel(thing, width, segments=6):
    """Rounds the edges. No real edge is sharp, and the light along it is what sells the object."""
    rounding = thing.modifiers.new("bevel", "BEVEL")
    rounding.width, rounding.segments = width, segments
    rounding.limit_method, rounding.angle_limit = "ANGLE", math.radians(40)
    thing.modifiers.new("normals", "WEIGHTED_NORMAL")
    return thing


def lathe(name, profile, made_of, around=192):
    """Turns a profile of (radius, height) round the y axis: weights, handles, bowls."""
    points = [
        (radius * math.cos(2 * math.pi * i / around), height, radius * math.sin(2 * math.pi * i / around))
        for radius, height in profile for i in range(around)]
    faces = [
        (j * around + i, j * around + (i + 1) % around, (j + 1) * around + (i + 1) % around, (j + 1) * around + i)
        for j in range(len(profile) - 1) for i in range(around)]
    return mesh(name, points, faces, made_of)


def rounded(profile, radius, steps=10):
    """The profile with its corners rounded, as a real lathe leaves them."""
    result = [profile[0]]
    for before, corner, after in zip(profile, profile[1:], profile[2:]):
        a, b, c = Vector(before), Vector(corner), Vector(after)
        reach = min(radius, (a - b).length * 0.48, (c - b).length * 0.48)
        start, end = b + (a - b).normalized() * reach, b + (c - b).normalized() * reach
        for i in range(steps + 1):
            t = i / steps
            result.append(tuple((1 - t) ** 2 * start + 2 * t * (1 - t) * b + t * t * end))
    return result + [profile[-1]]


def plate(name, outline, depth, made_of, z=0.0, edge=0.05):
    """A flat shape, cut from (x, y) points and `depth` thick."""
    area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(outline, outline[1:] + outline[:1]))
    outline = outline if area > 0 else outline[::-1]
    n = len(outline)
    points = [(x, y, z) for x, y in outline] + [(x, y, z + depth) for x, y in outline]
    faces = [tuple(range(n))[::-1], tuple(range(n, 2 * n))]
    faces += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return bevel(mesh(name, points, faces, made_of), edge)


def round_rect(width, height, radius, steps=12):
    """An outline for `plate`."""
    points = []
    for x, y, start in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for i in range(steps + 1):
            angle = math.radians(start + 90 * i / steps)
            points.append((x * (width / 2 - radius) + radius * math.cos(angle), y * (height / 2 - radius) + radius * math.sin(angle)))
    return points


def rod(name, path, radius, made_of, around=24):
    """A round bar or cord along a list of points."""
    path = [Vector(p) for p in path]
    points, faces = [], []
    side = None
    for i, p in enumerate(path):
        along = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        if side is None:
            side = along.orthogonal()
        side = (side - along * side.dot(along)).normalized()
        other = along.cross(side)
        for k in range(around):
            angle = 2 * math.pi * k / around
            points.append(tuple(p + side * radius * math.cos(angle) + other * radius * math.sin(angle)))
    for i in range(len(path) - 1):
        for k in range(around):
            n = (k + 1) % around
            faces.append((i * around + k, i * around + n, (i + 1) * around + n, (i + 1) * around + k))
    last = (len(path) - 1) * around
    faces += [tuple(range(around))[::-1], tuple(last + k for k in range(around))]
    return mesh(name, points, faces, made_of)


def group(build, location=(0, 0, 0), rotation=(0, 0, 0)):
    """Moves and turns, in degrees, everything `build` makes as one piece."""
    before = set(bpy.data.objects)
    build()
    parent = bpy.data.objects.new("group", None)
    scene.collection.objects.link(parent)
    for thing in set(bpy.data.objects) - before - {parent}:
        if thing.parent is None:
            thing.parent = parent
    parent.location = location
    parent.rotation_euler = [math.radians(angle) for angle in rotation]
    return parent


# Light

def ambient(hex, strength):
    sky = scene.world.node_tree.nodes["Background"]
    sky.inputs[0].default_value = color(hex)
    sky.inputs[1].default_value = strength


def softbox(location, width, height, power, target=(0, 0, 0), hex="#ffffff", edge=0.55):
    """A panel of light that fades at its own edges, as polished surfaces mirror its outline."""
    bpy.ops.mesh.primitive_plane_add(size=1, location=location)
    panel = bpy.context.object
    panel.scale = (width, height, 1)
    towards = (Vector(target) - Vector(location)).normalized()
    up = Vector((0, 1, 0)) if abs(towards.y) < 0.95 else Vector((0, 0, 1))
    right = up.cross(towards).normalized()
    panel.rotation_mode = "QUATERNION"
    panel.rotation_quaternion = Matrix((right, towards.cross(right), towards)).transposed().to_quaternion()
    panel.visible_camera = False
    made = bpy.data.materials.new("softbox")
    made.use_nodes = True
    nodes, link = made.node_tree.nodes, made.node_tree.links.new
    nodes.clear()
    place, split = nodes.new("ShaderNodeTexCoord"), nodes.new("ShaderNodeSeparateXYZ")
    link(place.outputs["Generated"], split.inputs[0])
    strength = nodes.new("ShaderNodeMath")
    strength.operation, strength.inputs[0].default_value = "MULTIPLY", power
    fades = nodes.new("ShaderNodeMath")
    fades.operation = "MULTIPLY"
    for i, axis in enumerate("XY"):
        middle, distance, fade = (nodes.new(f"ShaderNode{kind}") for kind in ("Math", "Math", "MapRange"))
        middle.operation, middle.inputs[1].default_value = "SUBTRACT", 0.5
        distance.operation, fade.interpolation_type = "ABSOLUTE", "SMOOTHSTEP"
        for slot, value in zip(range(1, 5), (0.5 * (1 - edge), 0.5, 1, 0)):
            fade.inputs[slot].default_value = value
        link(split.outputs[axis], middle.inputs[0])
        link(middle.outputs[0], distance.inputs[0])
        link(distance.outputs[0], fade.inputs[0])
        link(fade.outputs[0], fades.inputs[i])
    link(fades.outputs[0], strength.inputs[1])
    light, output = nodes.new("ShaderNodeEmission"), nodes.new("ShaderNodeOutputMaterial")
    light.inputs[0].default_value = color(hex)
    link(strength.outputs[0], light.inputs[1])
    link(light.outputs[0], output.inputs[0])
    panel.data.materials.append(made)
    return panel


def key_and_rim():
    """A large warm key from the upper left, a thin cool rim from the right and little else."""
    if dark:
        scene.view_settings.exposure = 0.35
        ambient("#b9c1cd", 0.2)
        softbox((-8, 9, 8), 7, 9, 17, hex="#fff4e8")
        softbox((10, 0, 4), 2.2, 12, 9)
    else:
        scene.view_settings.exposure = 0.5
        ambient("#f4f4f4", 0.33)
        softbox((-8, 10, 8), 7, 9, 17, hex="#fff8ee")
        softbox((11, -1, 6), 2.4, 11, 4)


def backdrop(light_hex, dark_hex):
    """A wall right behind the object, for its shadow to fall on."""
    bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, 0))
    bpy.context.object.data.materials.append(material("wall", dark_hex if dark else light_hex, 0.75))


exec(compile(open(subject).read(), subject, "exec"))
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA" if scene.render.film_transparent else "RGB"
scene.render.filepath = out
bpy.ops.render.render(write_still=True)
