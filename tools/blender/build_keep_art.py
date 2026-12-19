"""Mimic Keep: the castle wall, the gate (three damage states) and Mimi, modelled and rendered in Blender.

CHANGE-BRIEF.md Revision 12 (Rui: "Blender 建模再渲染成图"; Mimi "城墙后的院子里"). Everything is built
from code here: no downloaded, traced or model-generated asset. Run headless from the repository root:

    F:/7270/blender-5.1.2-windows-x64/blender.exe -b --factory-startup \
        --python tools/blender/build_keep_art.py -- --out godot/assets/sprites/keep --blend blender/keep_art.blend

Camera: orthographic, looking north (into the meadow) and 50 degrees down, i.e. from the courtyard side of
the wall, the way the game's front-facing scarecrows are seen. 60 px = 1 m for the wall, so the 1280 px
wide game view is 21.33 m of wall. The wall image is 1280 x 200 and is placed at game y 520..720; the
ground line under the inner face lands on game y 700, the walkway on 578..607 (the archer's feet), the
merlon tops on about 545.

Outputs (PNG, transparent where the meadow shows through):
    keep_wall.png          1280 x 200  the wall, walkway, parapet, gate (intact), torches, banners
    keep_gate_1.png        crop of the gate area, damaged
    keep_gate_2.png        crop of the gate area, badly damaged
    mimi_keep_0.png        Mimi, eyes open
    mimi_keep_1.png        Mimi, blinking
    mimi_keep_open.png     Mimi with its lid thrown open (Revision 15: it spits out the three cards);
                           96x120, 36 px taller than the others, same base row, so offset it 18 px up
    gate_crop.txt          where the gate crops sit inside keep_wall.png (x y w h, pixels)
"""

import math
import os
import sys

import bpy

# ---------------------------------------------------------------- arguments --------------------------------

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def _arg(name, default):
    return argv[argv.index(name) + 1] if name in argv else default


OUT = os.path.abspath(_arg("--out", "godot/assets/sprites/keep"))
BLEND = _arg("--blend", "")
SAMPLES = int(_arg("--samples", "48"))
DEBUG_K = int(_arg("--debug-scale", "1"))   # >1: render the wall only, k times larger, for inspection
os.makedirs(OUT, exist_ok=True)

# ---------------------------------------------------------------- numbers ----------------------------------

PX_PER_M = 60.0
IMG_W, IMG_H = 1280, 200
GROUND_ROW = 180                  # image row of the inner face's ground line (game y 700)
ELEV = math.radians(50.0)         # camera looks this far below the horizon
CAM_TILT = math.pi / 2 - ELEV     # camera rotation about X
UP = (0.0, math.cos(CAM_TILT), math.sin(CAM_TILT))
VIEW = (0.0, math.sin(CAM_TILT), -math.cos(CAM_TILT))

WALL_LEN = 23.0                   # a little wider than the view
WALL_H = 2.4                      # walkway height
WALL_T = 0.9                      # thickness (y 0 = inner face, +y = north, towards the meadow)
WALK_D = 0.62                     # walkway depth before the parapet
GATE_HALF = 0.78                  # half width of the gate opening
GATE_SPRING = 1.25                # height where the arch starts
GATE_R = GATE_HALF                # arch radius
DOOR_INSET = 0.12

OUTLINE = (0.169, 0.169, 0.169)   # the game's outline colour 2b2b2b


def srgb(h):
    """'8d8f94' -> linear RGBA (Blender colours are linear)."""
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    lin = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
    return (lin[0], lin[1], lin[2], 1.0)


def hash01(i):
    v = math.sin(i * 12.9898 + 78.233) * 43758.5453
    return v - math.floor(v)


# ---------------------------------------------------------------- scene ------------------------------------

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = SAMPLES
scene.cycles.use_denoising = True
scene.cycles.max_bounces = 4
scene.render.film_transparent = True
scene.view_settings.view_transform = "Standard"
scene.view_settings.look = "None"
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.render.resolution_percentage = 100

world = bpy.data.worlds.new("World")
scene.world = world
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs[0].default_value = (0.62, 0.66, 0.72, 1.0)
bg.inputs[1].default_value = 0.55

sun_data = bpy.data.lights.new("Sun", "SUN")
sun_data.energy = 3.2
sun_data.angle = math.radians(8.0)
sun = bpy.data.objects.new("Sun", sun_data)
sun.rotation_euler = (math.radians(38.0), math.radians(-28.0), math.radians(-20.0))
scene.collection.objects.link(sun)

# Freestyle: a thin dark outline, as on every sprite the game draws.
scene.render.use_freestyle = True
scene.render.line_thickness_mode = "ABSOLUTE"
scene.render.line_thickness = 1.25
vl = scene.view_layers[0]
fs = vl.freestyle_settings
ls = fs.linesets.new("Outline") if len(fs.linesets) == 0 else fs.linesets[0]
ls.select_by_visibility = True
ls.select_by_edge_types = True
for attr in ("select_silhouette", "select_border", "select_external_contour"):
    setattr(ls, attr, True)
for attr in ("select_crease", "select_material_boundary", "select_contour"):
    if hasattr(ls, attr):
        setattr(ls, attr, False)
if ls.linestyle is None:
    ls.linestyle = bpy.data.linestyles.new("OutlineStyle")
ls.linestyle.color = OUTLINE
ls.linestyle.thickness = 1.25

wall_col = bpy.data.collections.new("Wall")
mimi_col = bpy.data.collections.new("Mimi")
scene.collection.children.link(wall_col)
scene.collection.children.link(mimi_col)

# ---------------------------------------------------------------- materials --------------------------------

_mats = {}


def mat(name, c1, c2=None, rough=0.85, emit=None, metal=0.0):
    """Principled material; with c2, each object picks a colour between c1 and c2 (Object Info Random)."""
    if name in _mats:
        return _mats[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if c2 is None:
        bsdf.inputs["Base Color"].default_value = srgb(c1)
    else:
        info = nt.nodes.new("ShaderNodeObjectInfo")
        ramp = nt.nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].color = srgb(c1)
        ramp.color_ramp.elements[1].color = srgb(c2)
        nt.links.new(info.outputs["Random"], ramp.inputs["Fac"])
        nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    if emit is not None:
        bsdf.inputs["Emission Color"].default_value = srgb(emit)
        bsdf.inputs["Emission Strength"].default_value = 6.0
    _mats[name] = m
    return m


M_STONE = mat("stone", "858790", "a2a4aa")
M_STONE_LIGHT = mat("stone_light", "a7a9ae", "bcbec2")
M_MORTAR = mat("mortar", "5f6166")
M_WALK = mat("walkway", "9a9ca1", "b0b2b6")
M_GROUND = mat("courtyard", "7d6c56", "8f7d64")
M_WOOD = mat("wood", "93633a", "a8743f")
M_WOOD_DARK = mat("wood_dark", "4a3222", "5b3d28")
M_WOOD_BEAM = mat("wood_beam", "6e4626")
M_IRON = mat("iron", "4f555c", rough=0.5, metal=0.6)
M_VOID = mat("void", "141015", rough=1.0)
M_BANNER = mat("banner", "b8342c")
M_GOLD = mat("gold", "e0b440", rough=0.35, metal=0.7)
M_FLAME = mat("flame", "ffb347", emit="ff9a2e")
M_CHEST = mat("chest_wood", "a0652f", "b0703a")
M_CHEST_DARK = mat("chest_inside", "5a1a1e")
M_TONGUE = mat("tongue", "e8707a")
M_TOOTH = mat("tooth", "f7f3e8", rough=0.4)
M_EYE = mat("eye", "f7f3e8", rough=0.3)
M_PUPIL = mat("pupil", "1d1b22", rough=0.3)

# ---------------------------------------------------------------- geometry helpers -------------------------

_count = [0]


def _obj(name, verts, faces, material, col, bevel=0.0):
    _count[0] += 1
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    ob.data.materials.append(material)
    col.objects.link(ob)
    if bevel > 0.0:
        md = ob.modifiers.new("Bevel", "BEVEL")
        md.width = bevel
        md.segments = 2
        md.limit_method = "ANGLE"
    return ob


def box(name, x0, x1, y0, y1, z0, z1, material, col=None, bevel=0.0):
    col = col or wall_col
    v = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
         (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]
    f = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    return _obj(name, v, f, material, col, bevel)


def prism(name, outline_xz, y0, y1, material, col=None, bevel=0.0):
    """Extrude a convex outline in the XZ plane (counter-clockwise seen from -y) between y0 and y1."""
    col = col or wall_col
    n = len(outline_xz)
    v = [(x, y0, z) for x, z in outline_xz] + [(x, y1, z) for x, z in outline_xz]
    f = [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        f.append((i, j, n + j, n + i))
    return _obj(name, v, f, material, col, bevel)


def cylinder(name, cx, cy, cz, r, depth, axis, material, col, segs=20, half=False):
    """A cylinder (or its upper half when half=True) along 'x' or 'z'."""
    v, f = [], []
    a_end = math.pi if half else 2 * math.pi
    steps = segs if half else segs
    ring = []
    for i in range(steps + (1 if half else 0)):
        a = a_end * i / steps
        ring.append((math.cos(a) * r, math.sin(a) * r))
    n = len(ring)
    for s in (-0.5, 0.5):
        for a, b in ring:
            if axis == "x":
                v.append((cx + s * depth, cy + a, cz + b))
            else:
                v.append((cx + a, cy + b, cz + s * depth))
    f.append(tuple(range(n - 1, -1, -1)))
    f.append(tuple(range(n, 2 * n)))
    for i in range(n - (1 if half else 0)):
        j = (i + 1) % n
        f.append((i, j, n + j, n + i))
    return _obj(name, v, f, material, col, 0.0)


def sphere(name, c, r, material, col, scale=(1.0, 1.0, 1.0), segs=16, rings=10):
    v, f = [], []
    for i in range(rings + 1):
        th = math.pi * i / rings
        for j in range(segs):
            ph = 2 * math.pi * j / segs
            v.append((c[0] + r * scale[0] * math.sin(th) * math.cos(ph),
                      c[1] + r * scale[1] * math.sin(th) * math.sin(ph),
                      c[2] + r * scale[2] * math.cos(th)))
    for i in range(rings):
        for j in range(segs):
            a = i * segs + j
            b = i * segs + (j + 1) % segs
            f.append((a, b, b + segs, a + segs))
    ob = _obj(name, v, f, material, col)
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def cone(name, base, r, tip, material, col, segs=8):
    v = [tip] + [(base[0] + r * math.cos(2 * math.pi * i / segs), base[1] + r * math.sin(2 * math.pi * i / segs),
                  base[2]) for i in range(segs)]
    f = [tuple(range(segs, 0, -1))] + [(0, i, i % segs + 1) for i in range(1, segs + 1)]
    return _obj(name, v, f, material, col)


def frame_half_width(z):
    """Half width of the gate's stone frame at height z (0 above it)."""
    r_out = GATE_R + 0.3
    if z < GATE_SPRING:
        return r_out
    dz = z - GATE_SPRING
    return math.sqrt(r_out * r_out - dz * dz) if dz < r_out else 0.0


def frame_top(x):
    """Top of the gate's stone frame at x (voussoirs and jambs); 0 away from the gate."""
    r_out = GATE_R + 0.3
    if abs(x) < r_out:
        return GATE_SPRING + math.sqrt(max(r_out * r_out - x * x, 0.0))
    return 0.0


def arch_top(x):
    """Height of the gate opening at x (0 outside the opening)."""
    if abs(x) >= GATE_HALF:
        return 0.0
    return GATE_SPRING + math.sqrt(max(GATE_R * GATE_R - x * x, 0.0))


# ---------------------------------------------------------------- the wall ---------------------------------

def build_wall():
    half = WALL_LEN / 2
    # Mortar core: the faces the stones sit on.
    # (in three pieces, so the gate opening stays open: the middle piece sits behind the doors and the void)
    box("mortar_core_l", -half, -GATE_HALF, 0.04, WALL_T, 0.0, WALL_H - 0.02, M_MORTAR)
    box("mortar_core_r", GATE_HALF, half, 0.04, WALL_T, 0.0, WALL_H - 0.02, M_MORTAR)
    box("mortar_core_m", -GATE_HALF, GATE_HALF, DOOR_INSET + 0.12, WALL_T, 0.0, WALL_H - 0.02, M_MORTAR)
    # Courtyard ground in front of the inner face.
    box("courtyard", -half, half, -4.0, 0.0, -0.05, 0.0, M_GROUND)
    placed = []
    for i in range(60):                                       # a few cobbles in the courtyard
        x = -half + hash01(i) * WALL_LEN
        y = -0.2 - hash01(i + 300) * 0.5
        s = 0.1 + hash01(i + 600) * 0.06
        if abs(x) < GATE_HALF + 0.3 or any(abs(x - px) < s + ps + 0.05 and abs(y - py) < 0.3 for px, py, ps in placed):
            continue
        placed.append((x, y, s))
        box("cobble_%d" % i, x - s, x + s, y - s * 0.7, y + s * 0.7, 0.0, 0.025, M_WALK, bevel=0.01)

    # Inner face: courses of stones with mortar gaps; stones inside the gate opening or its frame skipped.
    course_h = 0.34
    row = 0
    z = 0.0
    while z < WALL_H - 0.18:
        h = min(course_h, WALL_H - 0.18 - z)
        x = -half - (0.0 if row % 2 == 0 else 0.33)
        k = 0
        while x < half:
            w = 0.5 + hash01(row * 97 + k) * 0.35
            x0, x1 = x + 0.02, x + w - 0.02
            fw = frame_half_width(z + 0.02)                  # the gate frame's half width at this course
            pieces = [(x0, x1)]
            if fw > 0.0 and x1 > -fw and x0 < fw:            # cut the stone back to the frame
                pieces = [(a, b) for a, b in ((x0, -fw - 0.02), (fw + 0.02, x1)) if b - a >= 0.12]
            for j, (a, b) in enumerate(pieces):
                box("stone_%d_%d_%d" % (row, k, j), a, b, -0.0, 0.06, z + 0.02, z + h - 0.02, M_STONE, bevel=0.015)
            x += w
            k += 1
        z += h
        row += 1
    # Cornice: the lip of the walkway, a lighter course that sticks out a little.
    x = -half
    k = 0
    while x < half:
        w = 0.7 + hash01(k + 900) * 0.2
        box("cornice_%d" % k, x + 0.01, x + w - 0.01, -0.07, 0.06, WALL_H - 0.18, WALL_H, M_STONE_LIGHT, bevel=0.015)
        x += w
        k += 1

    # Walkway flagstones.
    x = -half
    k = 0
    while x < half:
        w = 0.55 + hash01(k + 1500) * 0.3
        dz = hash01(k + 1700) * 0.012
        box("flag_%d" % k, x + 0.015, x + w - 0.015, 0.06, WALK_D, WALL_H - 0.02, WALL_H + dz, M_WALK, bevel=0.012)
        x += w
        k += 1

    # Parapet: a low continuous base and merlons along the north edge.
    box("parapet_base", -half, half, WALK_D, WALL_T, WALL_H, WALL_H + 0.18, M_STONE, bevel=0.015)
    x = -half + 0.1
    k = 0
    while x < half:
        box("merlon_%d" % k, x, x + 0.55, WALK_D, WALL_T, WALL_H + 0.18, WALL_H + 0.62, M_STONE, bevel=0.02)
        x += 0.55 + 0.42
        k += 1


def build_gate_frame():
    """Voussoirs round the arch and the jambs, in the lighter stone; the dark void behind the doors."""
    ring_in, ring_out = GATE_R, GATE_R + 0.3
    n = 9
    for i in range(n):
        a0 = math.pi * i / n
        a1 = math.pi * (i + 1) / n
        pts = [(math.cos(a0) * ring_in, GATE_SPRING + math.sin(a0) * ring_in),
               (math.cos(a0) * ring_out, GATE_SPRING + math.sin(a0) * ring_out),
               (math.cos(a1) * ring_out, GATE_SPRING + math.sin(a1) * ring_out),
               (math.cos(a1) * ring_in, GATE_SPRING + math.sin(a1) * ring_in)]
        # counter-clockwise seen from -y: reverse if needed (x decreases with a)
        prism("voussoir_%d" % i, pts[::-1], -0.03, 0.08, M_STONE_LIGHT, bevel=0.012)
    for side in (-1, 1):
        z = 0.0
        k = 0
        while z < GATE_SPRING - 0.01:
            h = min(0.36, GATE_SPRING - z)
            x0 = side * GATE_HALF
            x1 = side * (GATE_HALF + (0.3 if k % 2 == 0 else 0.22))
            box("jamb_%d_%d" % (side, k), min(x0, x1), max(x0, x1), -0.03, 0.08, z + 0.015, z + h - 0.015,
                M_STONE_LIGHT, bevel=0.012)
            z += h
            k += 1
    # The void: an arch-shaped dark slab behind the doors.
    pts = [(-GATE_HALF, 0.0), (GATE_HALF, 0.0)]
    for i in range(1, 16):
        a = math.pi * i / 16
        pts.append((math.cos(a) * GATE_R, GATE_SPRING + math.sin(a) * GATE_R))
    pts.append((-GATE_HALF, GATE_SPRING))
    prism("gate_void", pts, DOOR_INSET + 0.06, DOOR_INSET + 0.1, M_VOID)
    box("threshold", -GATE_HALF - 0.05, GATE_HALF + 0.05, -0.05, DOOR_INSET + 0.12, -0.05, 0.015, M_WALK, bevel=0.01)


def build_doors(state):
    """Two plank leaves, iron bands, studs and the bar. state 0 intact, 1 damaged, 2 badly damaged."""
    col = bpy.data.collections.new("Doors_%d" % state)
    wall_col.children.link(col)
    planks = 8
    pw = 2 * GATE_HALF / planks
    dark = {1: (2, 5), 2: (1, 2, 5, 6)}.get(state, ())
    broken = {2: {2: 0.95, 5: 1.2}}.get(state, {})
    for i in range(planks):
        x0 = -GATE_HALF + i * pw
        x1 = x0 + pw
        top = min(arch_top(x0 + 0.001), arch_top(x1 - 0.001)) - 0.01
        top = broken.get(i, top)
        material = M_WOOD_DARK if i in dark else M_WOOD
        dy = 0.012 if i % 2 else 0.0
        box("plank_%d_%d" % (state, i), x0, x1, DOOR_INSET + dy, DOOR_INSET + 0.06, 0.0, top, material, col)
        if i in broken:                                        # a jagged splinter on the broken plank
            mid = (x0 + x1) / 2
            prism("splinter_%d_%d" % (state, i), [(x0, top), (x1, top), (mid + 0.01, top + 0.16)],
                  DOOR_INSET, DOOR_INSET + 0.06, material, col)
    box("seam_%d" % state, -0.012, 0.012, DOOR_INSET - 0.01, DOOR_INSET + 0.005, 0.0, GATE_SPRING + GATE_R - 0.02,
        M_VOID, col)
    for bz in (0.32, 1.02):                                    # iron bands with studs
        for side in (-1, 1):
            x0, x1 = side * 0.03, side * (GATE_HALF - 0.04)
            if state == 2 and side == 1 and bz > 1.0:
                continue                                       # this band has come off
            box("band_%d_%d_%d" % (state, side, int(bz * 100)), min(x0, x1), max(x0, x1),
                DOOR_INSET - 0.02, DOOR_INSET, bz, bz + 0.07, M_IRON, col, bevel=0.005)
            for s in range(3):
                sx = side * (0.14 + s * 0.22)
                sphere("stud_%d_%d_%d_%d" % (state, side, int(bz * 100), s), (sx, DOOR_INSET - 0.025, bz + 0.035),
                       0.018, M_IRON, col, segs=8, rings=5)
    # The bar across both leaves, in iron brackets fixed to the jambs.
    bar_z = 0.66
    if state < 2:
        box("bar_%d" % state, -GATE_HALF - 0.12, GATE_HALF + 0.12, -0.06, 0.04, bar_z, bar_z + 0.13, M_WOOD_BEAM,
            col, bevel=0.01)
    else:                                                      # the bar has cracked in two and sags
        prism("bar_l_2", [(-GATE_HALF - 0.12, bar_z), (-0.02, bar_z - 0.09), (-0.02, bar_z + 0.04),
                          (-GATE_HALF - 0.12, bar_z + 0.13)], -0.06, 0.04, M_WOOD_BEAM, col)
        prism("bar_r_2", [(0.03, bar_z - 0.06), (GATE_HALF + 0.12, bar_z), (GATE_HALF + 0.12, bar_z + 0.13),
                          (0.03, bar_z + 0.07)], -0.06, 0.04, M_WOOD_BEAM, col)
    for side in (-1, 1):
        x = side * (GATE_HALF + 0.08)
        box("bracket_%d_%d" % (state, side), x - 0.06, x + 0.06, -0.08, 0.06, bar_z - 0.03, bar_z + 0.16, M_IRON,
            col, bevel=0.005)
    if state >= 1:                                             # cracks: thin dark slivers across planks
        cracks = [(-0.42, 0.9, 0.38, 25), (0.36, 0.5, 0.3, -35)] if state == 1 else \
                 [(-0.42, 0.9, 0.5, 25), (0.36, 0.5, 0.42, -35), (-0.2, 0.25, 0.35, 60), (0.15, 1.3, 0.3, -15)]
        for j, (cx, cz, ln, ang) in enumerate(cracks):
            a = math.radians(ang)
            dx, dz = math.cos(a) * ln / 2, math.sin(a) * ln / 2
            nx, nz = -math.sin(a) * 0.012, math.cos(a) * 0.012
            prism("crack_%d_%d" % (state, j), [(cx - dx - nx, cz - dz - nz), (cx + dx - nx, cz + dz - nz),
                                               (cx + dx + nx, cz + dz + nz), (cx - dx + nx, cz - dz + nz)],
                  DOOR_INSET - 0.005, DOOR_INSET, M_VOID, col)
    return col


def build_decor():
    # Torches either side of the gate.
    for side in (-1, 1):
        x = side * (GATE_HALF + 0.75)
        box("torch_plate_%d" % side, x - 0.07, x + 0.07, -0.05, 0.0, 1.35, 1.55, M_IRON, bevel=0.01)
        box("torch_arm_%d" % side, x - 0.02, x + 0.02, -0.2, -0.05, 1.42, 1.47, M_IRON)
        cylinder("torch_stick_%d" % side, x, -0.22, 1.55, 0.04, 0.3, "z", M_WOOD_BEAM, wall_col, segs=10)
        sphere("torch_flame_%d" % side, (x, -0.22, 1.78), 0.09, M_FLAME, wall_col, scale=(1.0, 1.0, 1.6))
    # Banners hanging from the walkway lip.
    for i, x in enumerate((-8.2, -4.4, 4.4, 8.2)):
        top = WALL_H - 0.2
        pts = [(x - 0.32, top - 1.05), (x, top - 1.25), (x + 0.32, top - 1.05), (x + 0.32, top), (x - 0.32, top)]
        prism("banner_%d" % i, pts, -0.1, -0.08, M_BANNER)
        box("banner_rod_%d" % i, x - 0.4, x + 0.4, -0.13, -0.07, top - 0.03, top + 0.03, M_WOOD_BEAM)
        sphere("banner_emblem_%d" % i, (x, -0.105, top - 0.55), 0.13, M_GOLD, wall_col, scale=(1.0, 0.12, 1.0))
        box("banner_trim_%d" % i, x - 0.32, x + 0.32, -0.115, -0.1, top - 0.12, top - 0.08, M_GOLD)


# ---------------------------------------------------------------- Mimi -------------------------------------

def build_mimi(state):
    """The mimic chest, in its own collection. Origin at the middle of its base.
    state 0 eyes open, 1 blinking (lid at 34 degrees), 2 eyes open with the lid thrown open (80 degrees)."""
    blink = state
    lid_deg = 80.0 if state == 2 else 34.0
    col = bpy.data.collections.new("Mimi_%d" % blink)
    mimi_col.children.link(col)
    W, D, H = 0.8, 0.52, 0.36
    box("mimi_body_%d" % blink, -W / 2, W / 2, -D / 2, D / 2, 0.0, H, M_CHEST, col, bevel=0.02)
    for x in (-W / 2, W / 2 - 0.06):                             # gold corner trims
        box("mimi_trim_%d_%d" % (blink, int(x * 100)), x, x + 0.06, -D / 2 - 0.012, D / 2 + 0.012, 0.0, H + 0.005,
            M_GOLD, col, bevel=0.008)
    box("mimi_lock_%d" % blink, -0.07, 0.07, -D / 2 - 0.025, -D / 2, 0.08, 0.22, M_GOLD, col, bevel=0.01)
    box("mimi_mouth_%d" % blink, -W / 2 + 0.07, W / 2 - 0.07, -D / 2 + 0.05, D / 2 - 0.05, H - 0.1, H + 0.001,
        M_CHEST_DARK, col)
    for i in range(6):                                          # lower teeth
        x = -0.27 + i * 0.108
        cone("mimi_tooth_lo_%d_%d" % (blink, i), (x, -D / 2 + 0.04, H - 0.005), 0.035, (x, -D / 2 + 0.04, H + 0.08),
             M_TOOTH, col)
    sphere("mimi_tongue_%d" % blink, (0.08, -D / 2 + 0.02, H + 0.01), 0.13, M_TONGUE, col, scale=(1.0, 0.75, 0.32))
    # The lid: a half cylinder hinged at the back, opened 34 degrees. Built at the hinge, then turned.
    hinge = bpy.data.objects.new("mimi_hinge_%d" % blink, None)
    col.objects.link(hinge)
    hinge.location = (0.0, D / 2, H)
    parts = []
    parts.append(cylinder("mimi_lid_%d" % blink, 0.0, -D / 2, 0.0, D / 2, W, "x", M_CHEST, col, segs=16, half=True))
    for x in (-W / 2 + 0.03, W / 2 - 0.03):
        parts.append(cylinder("mimi_lid_trim_%d_%d" % (blink, int(x * 100)), x, -D / 2, 0.0, D / 2 + 0.012, 0.06, "x",
                              M_GOLD, col, segs=16, half=True))
    for i in range(6):                                          # upper teeth, pointing down
        x = -0.27 + i * 0.108
        parts.append(cone("mimi_tooth_up_%d_%d" % (blink, i), (x, -D + 0.05, 0.0), 0.035, (x, -D + 0.05, -0.08),
                          M_TOOTH, col))
    for side in (-1, 1):                                        # eyes on the lid's front
        ex = side * 0.17
        if blink == 1:
            parts.append(box("mimi_lidline_%d_%d" % (blink, side), ex - 0.08, ex + 0.08, -D - 0.005, -D + 0.02,
                             0.17, 0.195, M_PUPIL, col))
        else:
            parts.append(sphere("mimi_eye_%d_%d" % (blink, side), (ex, -D + 0.04, 0.18), 0.095, M_EYE, col,
                                scale=(1.0, 0.6, 1.1)))
            parts.append(sphere("mimi_pupil_%d_%d" % (blink, side), (ex + side * -0.015, -D - 0.005, 0.17), 0.042,
                                M_PUPIL, col, scale=(1.0, 0.5, 1.15)))
            parts.append(sphere("mimi_glint_%d_%d" % (blink, side), (ex + 0.015, -D - 0.025, 0.2), 0.013, M_EYE, col))
    for p in parts:
        p.parent = hinge
    hinge.rotation_euler = (math.radians(-lid_deg), 0.0, 0.0)
    return col


# ---------------------------------------------------------------- cameras and renders ----------------------

def camera(name, target, ortho_w):
    cd = bpy.data.cameras.new(name)
    cd.type = "ORTHO"
    cd.ortho_scale = ortho_w
    cd.clip_end = 200.0
    cam = bpy.data.objects.new(name, cd)
    cam.location = (target[0] - VIEW[0] * 40, target[1] - VIEW[1] * 40, target[2] - VIEW[2] * 40)
    cam.rotation_euler = (CAM_TILT, 0.0, 0.0)
    scene.collection.objects.link(cam)
    return cam


def show_only(cols_on):
    for c in [wall_col, mimi_col] + list(wall_col.children) + list(mimi_col.children):
        lc = _layer_col(vl.layer_collection, c.name)
        if lc is not None:
            lc.exclude = False
    for c in list(wall_col.children) + list(mimi_col.children):
        lc = _layer_col(vl.layer_collection, c.name)
        lc.exclude = c.name not in cols_on
    for top in (wall_col, mimi_col):
        if not any(ch.name in cols_on for ch in top.children) and top.name not in cols_on:
            _layer_col(vl.layer_collection, top.name).exclude = True


def _layer_col(lc, name):
    if lc.collection.name == name:
        return lc
    for ch in lc.children:
        r = _layer_col(ch, name)
        if r is not None:
            return r
    return None


def render(path, w, h, border=None):
    scene.render.resolution_x = w
    scene.render.resolution_y = h
    if border is None:
        scene.render.use_border = False
        scene.render.use_crop_to_border = False
    else:
        scene.render.use_border = True
        scene.render.use_crop_to_border = True
        scene.render.border_min_x, scene.render.border_max_x, scene.render.border_min_y, scene.render.border_max_y = border
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("WROTE", path)


build_wall()
build_gate_frame()
build_decor()
doors = [build_doors(s) for s in range(3)]
mimi = [build_mimi(b) for b in range(3)]
print("objects built:", _count[0])

# Wall camera: the image centre sits (GROUND_ROW - IMG_H/2) px above the ground line in view space.
v_centre = (GROUND_ROW - IMG_H / 2) / PX_PER_M
target = (UP[0] * v_centre, UP[1] * v_centre, UP[2] * v_centre)
wall_cam = camera("WallCam", target, IMG_W / PX_PER_M)
scene.camera = wall_cam

show_only({"Doors_0"})
if DEBUG_K > 1:
    scene.render.line_thickness = 1.25 * DEBUG_K
    show_only({"Doors_2"})
    render(os.path.join(OUT, "debug_wall_x%d.png" % DEBUG_K), IMG_W * DEBUG_K, IMG_H * DEBUG_K,
           (0.3, 0.7, 0.0, 1.0))
    sys.exit(0)
render(os.path.join(OUT, "keep_wall.png"), IMG_W, IMG_H)

# Gate crops: the region round the doors, same camera, so they lie exactly over keep_wall.png.
gx0, gx1 = 640 - 72, 640 + 72                                   # pixels
gy0, gy1 = 88, 182                                              # image rows from the top
border = (gx0 / IMG_W, gx1 / IMG_W, (IMG_H - gy1) / IMG_H, (IMG_H - gy0) / IMG_H)
for s in (1, 2):
    show_only({"Doors_%d" % s})
    render(os.path.join(OUT, "keep_gate_%d.png" % s), IMG_W, IMG_H, border)
with open(os.path.join(OUT, "gate_crop.txt"), "w") as f:
    f.write("%d %d %d %d\n" % (gx0, gy0, gx1 - gx0, gy1 - gy0))

# Mimi: its own camera at 100 px = 1 m (Mimi is a character, drawn a little larger than the wall scale).
MIMI_PX = 100.0
MW, MH = 96, 84
mimi_cam = camera("MimiCam", (0.0, 0.0, 0.3), MW / MIMI_PX)
scene.camera = mimi_cam
scene.render.use_border = False
for b in (0, 1):
    show_only({"Mimi_%d" % b})
    render(os.path.join(OUT, "mimi_keep_%d.png" % b), MW, MH)
# The open lid rises higher: a taller canvas whose bottom rows match the closed frames exactly.
MH_OPEN = 120
lift = (MH_OPEN - MH) / 2.0 / MIMI_PX
mimi_open_cam = camera("MimiOpenCam", (UP[0] * lift, UP[1] * lift, 0.3 + UP[2] * lift), MW / MIMI_PX)
mimi_open_cam.data.sensor_fit = "HORIZONTAL"   # a portrait canvas: keep the 100 px/m width scale
scene.camera = mimi_open_cam
show_only({"Mimi_2"})
render(os.path.join(OUT, "mimi_keep_open.png"), MW, MH_OPEN)

if BLEND:
    show_only({"Doors_0", "Mimi_0"})
    scene.camera = wall_cam
    os.makedirs(os.path.dirname(os.path.abspath(BLEND)), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(BLEND))
    print("SAVED", BLEND)
