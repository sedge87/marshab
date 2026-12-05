"""Blender (5.x) build script: loop slice 1 (docs/subnautica-loop-gap.md, 5 Dec 2026).

Run:  blender --background --python build_loop.py -- <out_dir> [id ...]
      set LOOP_FAST=1 to skip the texture bake (quick look previews).

  lander_bench     the lander's fold-down bench, replacing the plain blocks
                   in scripts/lifepod_bench.gd. Same layout:
                     - the ice melter (left);
                     - the hand lens (middle);
                     - the suit printer (right);
                     - a shelf above;
                     - the suit rack with five clips on the back panel.
                   Origin: the bench's floor centre. Front +Y here (-Z in glTF).
  basalt_chip      a fist-sized piece of dark basalt
  hematite_nodule  grey-red haematite spherules ("blueberries") on a scrap of crust
  salt_crust       a thin white salt crust broken into plates
  silica_nodule    pale opaline silica, knobbly
  copper_scrap     a torn harness of copper wiring on a bracket, from the descent stage
  beacon_stake     a planted marker: a pole, an orange band, a lit head

Loop slice 2 (the far materials):
  gypsum_vein      a slab of red-brown layered mudstone crossed by bright
                   white gypsum veins (the dry channel's walls; Gale's veins)
  clay_lump        a mud-cracked lump of grey-tan smectite clay (the raised riverbeds)
  magnetite_sand   a small drift of black, glinting magnetite sand (the dune sea)

Built with the HQ kit (asset_packs/mars_hq_v1/source/hq_kit.py): metres,
mesh names component_material, no lettering. The printer's screen is
display_screen_glass_printer.
"""
import os
import random
import sys

import bmesh

_HERE = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(_HERE, "..", "..", "mars_hq_v1", "source", "hq_kit.py"), encoding="utf-8").read())

FAST = os.environ.get("LOOP_FAST", "") == "1"
TOP = 0.82          # worktop height above the deck (scripts/lifepod_bench.gd TOP)

_hq_materials = hq_materials


def loop_materials():
    _hq_materials()
    pbr("worktop_slate", srgb("#56616A"), .5, wear=.35, wear_colour=srgb("#8A949B"), grime=.06, bump=.06)
    pbr("basalt_dark", srgb("#3A3836"), .86, bump=.5, bump_scale=60, grime=.15)
    pbr("hematite_red", srgb("#5B3A30"), .55, metal=.25, bump=.3, bump_scale=120, grime=.1)
    pbr("crust_dust", srgb("#9A5B3A"), .9, bump=.45, bump_scale=50, grime=.2)
    pbr("salt_white", srgb("#E8E2D6"), .7, bump=.35, bump_scale=70, grime=.25)
    pbr("silica_cream", srgb("#D9CDB4"), .35, bump=.25, bump_scale=90, grime=.12)
    pbr("copper_metal", srgb("#B86B3E"), .35, metal=1.0, rough_var=.12, bump=.05, bump_scale=200, grime=.2)
    pbr("wire_insulation", srgb("#C9C3B5"), .6, grime=.2, bump=.05)
    plain("beacon_led_glow", srgb("#FF9A4A"), .3, emission=3.5)
    pbr("mudstone_red", srgb("#7A4A36"), .82, bump=.4, bump_scale=80, grime=.18)
    pbr("gypsum_white", srgb("#F2EEE6"), .45, bump=.2, bump_scale=140, grime=.08)
    pbr("clay_tan", srgb("#8E806E"), .88, bump=.3, bump_scale=60, grime=.2)
    pbr("magnetite_black", srgb("#232427"), .6, metal=.35, bump=.5, bump_scale=220, grime=.05)
    pbr("magnetite_glint", srgb("#4A4D55"), .25, metal=.9)


hq_materials = loop_materials


def rock(name, centre, size, seed, mat, kind="block", chips=.06, grain=.03, ratio=.18):
    """An angular rock: a convex hull of random points, chipped and grained,
    flattened a little underneath so it sits."""
    random.seed(seed)
    bm = bmesh.new()
    count = {"block": 26, "slab": 22, "rounded": 40, "knobbly": 34}[kind]
    for i in range(count):
        theta = random.uniform(0, math.tau)
        z = random.uniform(-1, 1)
        r = math.sqrt(1 - z * z)
        v = Vector((r * math.cos(theta), r * math.sin(theta), z)) * random.uniform(.8, 1.0)
        if kind == "block": v = Vector([math.copysign(abs(c) ** .55, c) for c in v])
        if kind == "slab": v.z *= .35
        bm.verts.new(v)
    bmesh.ops.convex_hull(bm, input=bm.verts)
    for v in [v for v in bm.verts if not v.link_faces]: bm.verts.remove(v)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    sub = obj.modifiers.new("sub", "SUBSURF")
    sub.subdivision_type = "SIMPLE"
    sub.levels = 3
    tex = bpy.data.textures.new(name + "_chips", "VORONOI")
    tex.noise_scale = max(size) * (.5 if kind != "knobbly" else .3)
    d1 = obj.modifiers.new("chips", "DISPLACE")
    d1.texture = tex
    d1.strength = chips * max(size)
    d1.texture_coords = "LOCAL"
    fine = bpy.data.textures.new(name + "_grain", "CLOUDS")
    fine.noise_scale = max(size) * .2
    d2 = obj.modifiers.new("grain", "DISPLACE")
    d2.texture = fine
    d2.strength = grain * max(size)
    d2.texture_coords = "LOCAL"
    dec = obj.modifiers.new("decimate", "DECIMATE")
    dec.ratio = ratio
    for mod in list(obj.modifiers): bpy.ops.object.modifier_apply(modifier=mod.name)
    lo_z = min(v.co.z for v in obj.data.vertices)
    cut = lo_z + (max(v.co.z for v in obj.data.vertices) - lo_z) * .12
    for v in obj.data.vertices:
        if v.co.z < cut: v.co.z = cut
        v.co.z -= cut
    obj.location = centre
    bpy.ops.object.transform_apply(location=True)
    return _finish(obj, name, mat)


# ---------- the lander bench ----------

def lander_bench():
    """The fold-down bench on the lander's right wall: a slate worktop on two
    folding legs, a back panel with a shelf and the suit rack, and on the
    worktop the ice melter, the hand lens and the suit printer."""
    # Worktop: slate top over a graphite edge band.
    box("worktop_top_worktop_slate", -0.5, 0.5, -0.25, 0.25, TOP - 0.005, TOP + 0.02, "worktop_slate", 0.006)
    box("worktop_band_frame_graphite", -0.505, 0.505, -0.255, 0.255, TOP - 0.035, TOP - 0.004, "frame_graphite", 0.006)
    box("worktop_lip_accent_orange", -0.48, 0.48, 0.255, 0.259, TOP - 0.03, TOP - 0.022, "accent_orange", 0.001)
    # Folding legs with braces back to the wall.
    for x in (-0.44, 0.44):
        side = "l" if x < 0 else "r"
        box(f"leg_{side}_dark_alloy", x - 0.02, x + 0.02, 0.16, 0.2, 0.0, TOP - 0.035, "dark_alloy", 0.006)
        box(f"leg_{side}_foot_black_rubber", x - 0.03, x + 0.03, 0.15, 0.21, 0.0, 0.02, "black_rubber", 0.004)
        rod(f"brace_{side}_satin_alloy", (x, 0.17, 0.32), (x, -0.22, TOP - 0.06), 0.008, "satin_alloy")
        cyl(f"hinge_{side}_dark_alloy", (x, -0.2, TOP - 0.05), 0.014, 0.05, "dark_alloy", axis="x", verts=16)
    # Back panel: white composite, seams, a cable run and wall rails.
    box("back_panel_shell_white", -0.5, 0.5, -0.255, -0.225, TOP, TOP + 0.7, "shell_white", 0.008)
    seam_grid("back_seams_deep_graphite", -0.49, 0.49, TOP + 0.02, TOP + 0.68, -0.225, 3, 1)
    for z in (TOP + 0.03, TOP + 0.67):
        box(f"back_rail_{'lo' if z < TOP + .3 else 'hi'}_frame_graphite", -0.5, 0.5, -0.226, -0.212, z - 0.012, z + 0.012, "frame_graphite", 0.004)
    cable("back_cable_black_rubber", [(0.46, -0.215, TOP + 0.62), (0.46, -0.215, TOP + 0.2), (0.32, -0.21, TOP + 0.2), (0.32, -0.19, TOP + 0.1)], radius=0.006)
    # Shelf with a satin lip.
    box("shelf_frame_graphite", -0.45, 0.45, -0.24, -0.06, TOP + 0.505, TOP + 0.535, "frame_graphite", 0.004)
    box("shelf_lip_satin_alloy", -0.45, 0.45, -0.075, -0.06, TOP + 0.535, TOP + 0.56, "satin_alloy", 0.002)
    for x in (-0.4, 0.4):
        box(f"shelf_bracket_{'l' if x < 0 else 'r'}_dark_alloy", x - 0.01, x + 0.01, -0.225, -0.1, TOP + 0.44, TOP + 0.505, "dark_alloy", 0.003)
    melter()
    lens()
    printer()
    suit_rack()


def melter():
    """The ice melter: a squat white unit, a graphite lid with a funnel, a sight
    glass on the right of its face (the game draws the water level in front of
    it), and an orange tap."""
    cx, cy, z0 = -0.32, 0.02, TOP + 0.02
    box("Melter_body_shell_white", cx - 0.13, cx + 0.13, cy - 0.15, cy + 0.15, z0, z0 + 0.22, "shell_white", 0.015)
    box("Melter_base_frame_graphite", cx - 0.125, cx + 0.125, cy - 0.145, cy + 0.145, z0, z0 + 0.02, "frame_graphite", 0.004)
    box("Melter_lid_frame_graphite", cx - 0.1, cx + 0.1, cy - 0.11, cy + 0.11, z0 + 0.22, z0 + 0.26, "frame_graphite", 0.008)
    cyl("Melter_funnel_satin_alloy", (cx - 0.02, cy, z0 + 0.28), 0.07, 0.04, "satin_alloy", verts=32, radius2=0.045)
    # Sight glass: frame and glass at Godot local (.09, .12, -.16) of the melter.
    box("Melter_sight_frame_dark_alloy", cx + 0.06, cx + 0.12, cy + 0.15, cy + 0.158, z0 + 0.04, z0 + 0.2, "dark_alloy", 0.003)
    box("Melter_sight_dark_glass", cx + 0.07, cx + 0.11, cy + 0.155, cy + 0.16, z0 + 0.05, z0 + 0.19, "dark_glass", 0)
    box("Melter_tap_accent_orange", cx - 0.12, cx, cy + 0.15, cy + 0.17, z0 + 0.19, z0 + 0.21, "accent_orange", 0.004)
    vent("Melter_vent_dark_alloy", cx - 0.1, cx + 0.02, z0 + 0.04, z0 + 0.12, cy + 0.15, slats=4)
    status_leds("Melter_status", cx - 0.1, cy + 0.15, z0 + 0.165, colours=("led_green",))


def lens():
    """The hand lens on its arm over a graphite pad, with a small task lamp."""
    cx, cy, z0 = 0.0, 0.02, TOP + 0.02
    box("Lens_pad_deep_graphite", cx - 0.11, cx + 0.11, cy - 0.11, cy + 0.11, z0, z0 + 0.01, "deep_graphite", 0.003)
    cyl("Lens_post_satin_alloy", (cx + 0.12, cy - 0.08, z0 + 0.12), 0.01, 0.24, "satin_alloy", verts=16)
    rod("Lens_arm_satin_alloy", (cx + 0.12, cy - 0.08, z0 + 0.23), (cx + 0.06, cy - 0.02, z0 + 0.22), 0.007, "satin_alloy")
    torus("Lens_ring_frame_graphite", (cx + 0.06, cy - 0.02, z0 + 0.2), 0.05, 0.006, "frame_graphite", axis="y")
    obj = PARTS[-1]
    obj.rotation_euler = (math.radians(-20), 0, 0)
    bpy.context.view_layer.objects.active = obj
    cyl("Lens_glass_frosted_glass", (cx + 0.06, cy - 0.02, z0 + 0.2), 0.046, 0.006, "frosted_glass", axis="y", verts=32)
    PARTS[-1].rotation_euler = (math.radians(-20), 0, 0)
    # A small lamp on a gooseneck.
    rod("Lamp_neck_dark_alloy", (cx - 0.1, cy - 0.09, z0 + 0.01), (cx - 0.08, cy - 0.04, z0 + 0.2), 0.005, "dark_alloy")
    cyl("Lamp_head_frame_graphite", (cx - 0.07, cy - 0.02, z0 + 0.2), 0.025, 0.04, "frame_graphite", axis="z", verts=24, radius2=0.035)
    cyl("Lamp_led_warm", (cx - 0.07, cy - 0.02, z0 + 0.18), 0.026, 0.004, "led_warm", verts=24)


def printer():
    """The suit printer: a compact white printer with a dark build chamber
    window, a feed hopper on top, a live screen on its face, an orange base
    stripe and a side vent. Its print lamp is in the game (scripts/lifepod_bench.gd)."""
    cx, cy, z0 = 0.32, 0.02, TOP + 0.02
    X0, X1, Y0, Y1 = cx - 0.14, cx + 0.14, cy - 0.15, cy + 0.15
    box("Printer_body_shell_white", X0, X1, Y0, Y1, z0 + 0.02, z0 + 0.3, "shell_white", 0.02)
    box("Printer_plinth_frame_graphite", X0 + 0.005, X1 - 0.005, Y0 + 0.005, Y1 - 0.005, z0, z0 + 0.025, "frame_graphite", 0.004)
    box("Printer_stripe_accent_orange", X0 + 0.02, X1 - 0.02, Y1 - 0.002, Y1 + 0.002, z0 + 0.028, z0 + 0.038, "accent_orange", 0.001)
    # The build chamber: a framed dark window with a build plate behind it.
    box("Printer_window_frame_frame_graphite", X0 + 0.02, X0 + 0.19, Y1 - 0.004, Y1 + 0.006, z0 + 0.07, z0 + 0.26, "frame_graphite", 0.004)
    box("Printer_window_dark_glass", X0 + 0.03, X0 + 0.18, Y1 + 0.004, Y1 + 0.008, z0 + 0.08, z0 + 0.25, "dark_glass", 0)
    box("Printer_plate_satin_alloy", X0 + 0.04, X0 + 0.17, Y0 + 0.08, Y1 - 0.04, z0 + 0.09, z0 + 0.1, "satin_alloy", 0.002)
    rod("Printer_gantry_dark_alloy", (X0 + 0.04, cy + 0.02, z0 + 0.22), (X0 + 0.17, cy + 0.02, z0 + 0.22), 0.005, "dark_alloy")
    box("Printer_head_frame_graphite", X0 + 0.09, X0 + 0.12, cy, cy + 0.04, z0 + 0.19, z0 + 0.23, "frame_graphite", 0.004)
    # The screen, right of the window (live content: the game draws it).
    box("Printer_screen_bezel_frame_graphite", X0 + 0.2, X1 - 0.015, Y1 - 0.004, Y1 + 0.006, z0 + 0.17, z0 + 0.26, "frame_graphite", 0.004)
    box("display_screen_glass_printer", X0 + 0.207, X1 - 0.022, Y1 + 0.004, Y1 + 0.008, z0 + 0.177, z0 + 0.253, "screen_cyan", 0)
    status_leds("Printer_status", X0 + 0.215, Y1 + 0.002, z0 + 0.14, colours=("led_green", "led_green"))
    box("Printer_button_accent_orange", X1 - 0.05, X1 - 0.025, Y1, Y1 + 0.01, z0 + 0.13, z0 + 0.15, "accent_orange", 0.003)
    # The feed hopper on top, with a hinged lid.
    box("Printer_hopper_frame_graphite", cx - 0.05, cx + 0.11, cy - 0.1, cy + 0.06, z0 + 0.3, z0 + 0.34, "frame_graphite", 0.006)
    box("Printer_hopper_lid_dark_alloy", cx - 0.045, cx + 0.105, cy - 0.095, cy + 0.055, z0 + 0.34, z0 + 0.35, "dark_alloy", 0.004)
    box("Printer_hopper_pull_accent_orange", cx + 0.01, cx + 0.05, cy + 0.055, cy + 0.065, z0 + 0.335, z0 + 0.35, "accent_orange", 0.002)
    vent("Printer_vent_dark_alloy", -0.11, 0.11, z0 + 0.08, z0 + 0.22, 0.0, slats=5)
    PARTS[-1].rotation_euler = (0, 0, math.radians(90))
    PARTS[-1].location = (X1 + 0.0, cy, 0)
    seam_grid("Printer_seams_deep_graphite", X0 + 0.01, X1 - 0.01, z0 + 0.04, z0 + 0.29, Y1, 1, 2)


def suit_rack():
    """The suit rack on the back panel: a graphite plate with five clips
    (tank, lamp, boots, layer, power) and an orange rail."""
    cx, cy, z0 = -0.32, -0.2, TOP + 0.36
    box("Rack_plate_frame_graphite", cx - 0.18, cx + 0.18, cy - 0.012, cy + 0.008, z0, z0 + 0.13, "frame_graphite", 0.006)
    for i in range(5):
        x = cx - 0.14 + i * 0.07
        box(f"Rack_clip_{i}_satin_alloy", x - 0.022, x + 0.022, cy + 0.008, cy + 0.035, z0 + 0.035, z0 + 0.1, "satin_alloy", 0.004)
        box(f"Rack_clip_{i}_jaw_dark_alloy", x - 0.018, x + 0.018, cy + 0.03, cy + 0.04, z0 + 0.075, z0 + 0.095, "dark_alloy", 0.002)
    box("Rack_rail_accent_orange", cx - 0.16, cx + 0.16, cy + 0.008, cy + 0.03, z0 + 0.003, z0 + 0.015, "accent_orange", 0.002)
    status_leds("Rack_status", cx + 0.13, cy + 0.008, z0 + 0.115, colours=("led_green",))


# ---------- pickups ----------

def basalt_chip():
    rock("Basalt_basalt_dark", (0, 0, 0), (0.09, 0.07, 0.06), 11, "basalt_dark", "block")
    rock("Basalt_flake_basalt_dark", (0.07, 0.04, 0), (0.04, 0.03, 0.02), 12, "basalt_dark", "slab")


def hematite_nodule():
    """Haematite spherules weathered out of a scrap of crust."""
    rock("Crust_crust_dust", (0, 0, 0), (0.12, 0.1, 0.035), 21, "crust_dust", "slab")
    random.seed(22)
    for i in range(11):
        a = random.uniform(0, math.tau)
        r = random.uniform(0.0, 0.08)
        s = random.uniform(0.012, 0.022)
        sphere(f"Spherule_{i}_hematite_red", (math.cos(a) * r, math.sin(a) * r * .8, 0.03 + s * .6), s, "hematite_red", segments=14)


def salt_crust():
    """A thin salt crust broken into plates, on a skim of dust."""
    rock("Dust_crust_dust", (0, 0, 0), (0.2, 0.16, 0.015), 31, "crust_dust", "slab", chips=.02)
    random.seed(32)
    for i in range(6):
        a = i / 6 * math.tau + random.uniform(-.3, .3)
        r = random.uniform(0.03, 0.11)
        rock(f"Plate_{i}_salt_white", (math.cos(a) * r, math.sin(a) * r * .8, 0.008), (random.uniform(.045, .07), random.uniform(.035, .06), 0.012), 33 + i, "salt_white", "slab", chips=.03)


def silica_nodule():
    rock("Silica_silica_cream", (0, 0, 0), (0.08, 0.07, 0.06), 41, "silica_cream", "knobbly", chips=.12, grain=.04)
    rock("Silica_small_silica_cream", (0.08, -0.03, 0), (0.035, 0.03, 0.03), 42, "silica_cream", "knobbly", chips=.12)
    rock("Silica_bed_crust_dust", (0.02, 0, 0), (0.13, 0.1, 0.012), 43, "crust_dust", "slab", chips=.02)


def copper_scrap():
    """A torn wiring harness on a bent bracket: copper ends showing."""
    box("Bracket_dark_alloy", -0.13, 0.1, -0.04, 0.04, 0.0, 0.012, "dark_alloy", 0.003)
    PARTS[-1].rotation_euler = (0, math.radians(8), math.radians(12))
    box("Bracket_lip_dark_alloy", 0.08, 0.1, -0.04, 0.04, 0.0, 0.05, "dark_alloy", 0.003)
    random.seed(51)
    for i in range(5):
        y = -0.03 + i * 0.015
        pts = [(-0.15, y, 0.02), (-0.05, y + random.uniform(-.02, .02), 0.03 + random.uniform(0, .02)), (0.06, y + random.uniform(-.03, .03), 0.025), (0.14 + random.uniform(-.02, .03), y + random.uniform(-.04, .04), 0.02 + random.uniform(0, .03))]
        mat = "wire_insulation" if i % 2 == 0 else "black_rubber"
        cable(f"Wire_{i}_{mat}", pts, radius=0.0045, mat=mat, ties=False)
        end = Vector(pts[-1])
        rod(f"Wire_{i}_end_copper_metal", tuple(end), tuple(end + Vector((0.025, random.uniform(-.01, .01), 0.005))), 0.003, "copper_metal", verts=8)
    cyl("Tie_frame_graphite", (-0.02, 0.0, 0.03), 0.04, 0.01, "frame_graphite", axis="x", verts=16)


def gypsum_vein():
    """Red-brown mudstone in thin layers, cut by white gypsum veins that stand
    proud where the softer rock has worn back."""
    random.seed(61)
    for i in range(3):
        rock(f"Layer_{i}_mudstone_red", (random.uniform(-.01, .01), random.uniform(-.01, .01), i * 0.032), (0.17 - i * .025, 0.12 - i * .018, 0.02), 61 + i, "mudstone_red", "slab", chips=.05)
    for i, (a, w) in enumerate([(.35, .2), (-.5, .16), (1.2, .13), (.1, .09)]):
        # Upright sheets standing a little proud of the worn-back layers.
        v = rock(f"Vein_{i}_gypsum_white", (0, 0, 0.0), (w * .55, 0.006 + i * .001, 0.064 - i * .004), 71 + i, "gypsum_white", "rounded", chips=.02, grain=.01)
        v.rotation_euler = (0, 0, a)
        v.location = (random.uniform(-.04, .04), random.uniform(-.03, .03), 0.0)
    rock("Bed_crust_dust", (0.02, 0, 0), (0.21, 0.16, 0.012), 79, "crust_dust", "slab", chips=.02)


def clay_lump():
    """Mud-cracked clay: a low lump split into curled polygon plates."""
    rock("Base_crust_dust", (0, 0, 0), (0.18, 0.15, 0.015), 81, "crust_dust", "slab", chips=.02)
    random.seed(82)
    k = 0
    for ring, count in [(0.0, 1), (0.062, 6), (0.12, 9)]:
        for i in range(count):
            a = i / max(count, 1) * math.tau + random.uniform(-.2, .2)
            rock(f"Plate_{k}_clay_tan", (math.cos(a) * ring, math.sin(a) * ring * .85, 0.01), (0.038, 0.035, 0.014 + random.uniform(0, .008)), 83 + k, "clay_tan", "slab", chips=.06, grain=.02)
            k += 1


def magnetite_sand():
    """A small rippled drift of black sand with a few glinting grains."""
    rock("Drift_magnetite_black", (0, 0, 0), (0.2, 0.13, 0.035), 91, "magnetite_black", "rounded", chips=.03, grain=.05)
    rock("Ripple_magnetite_black", (0.05, 0.08, 0), (0.12, 0.04, 0.02), 92, "magnetite_black", "rounded", chips=.02, grain=.05)
    random.seed(93)
    for i in range(14):
        a = random.uniform(0, math.tau)
        r = random.uniform(0, .13)
        sphere(f"Grain_{i}_magnetite_glint", (math.cos(a) * r, math.sin(a) * r * .6, 0.032 - r * .12), random.uniform(.006, .01), "magnetite_glint", segments=8)


def beacon_stake():
    """A planted marker: a graphite pole on a spike, an orange band, a lit head."""
    cyl("Spike_dark_alloy", (0, 0, 0.06), 0.012, 0.12, "dark_alloy", verts=12, radius2=0.002)
    PARTS[-1].location.z = 0.06
    cyl("Foot_plate_frame_graphite", (0, 0, 0.12), 0.05, 0.012, "frame_graphite", verts=24, bevel=0.003)
    cyl("Pole_frame_graphite", (0, 0, 0.66), 0.016, 1.08, "frame_graphite", verts=16)
    cyl("Band_accent_orange", (0, 0, 1.05), 0.019, 0.12, "accent_orange", verts=16)
    cyl("Head_shell_white", (0, 0, 1.22), 0.03, 0.06, "shell_white", verts=24, bevel=0.006)
    cyl("Head_beacon_led_glow", (0, 0, 1.275), 0.024, 0.05, "beacon_led_glow", verts=24)
    cyl("Head_cap_frame_graphite", (0, 0, 1.31), 0.028, 0.015, "frame_graphite", verts=24, bevel=0.004)


MODELS = [
    ("lander_bench", lander_bench, "floor"),
    ("basalt_chip", basalt_chip, "floor"),
    ("hematite_nodule", hematite_nodule, "floor"),
    ("salt_crust", salt_crust, "floor"),
    ("silica_nodule", silica_nodule, "floor"),
    ("copper_scrap", copper_scrap, "floor"),
    ("beacon_stake", beacon_stake, "floor"),
    ("gypsum_vein", gypsum_vein, "floor"),
    ("clay_lump", clay_lump, "floor"),
    ("magnetite_sand", magnetite_sand, "floor"),
]

if FAST:
    def bake_model(item_id, out_dir, size=0):
        pass
run()
