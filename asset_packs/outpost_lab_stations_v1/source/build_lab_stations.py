"""Blender (5.x) build script: the Lab's four instrument stations (29 Nov 2026).

Run:  blender --background --python build_lab_stations.py -- <out_dir> [id ...]
      set LAB_FAST=1 to skip the texture bake (quick look previews).

After the user's concept picture (docs/reference/lab-stations-concept.jpg):
one shared bench cabinet (warm cream panels, a slate worktop, orange trim and
feet), and on it one instrument each (docs/lab-minigames.md §6):

  rock_saw            guarded diamond saw under a clear hood, a light table
                      beside it for the core reader
  microscope_station  a thin-section (petrographic) microscope, slide drawers
  spectrometer        a sample chamber with lit optics, a screen on an arm
  bake_oven           a small furnace with a glowing port, a gas line to an
                      analyser, a screen on an arm

Built with the HQ kit (asset_packs/mars_hq_v1/source/hq_kit.py): front faces
+Y here (-Z in glTF), floor origin, metres, mesh names component_material.
No lettering. Screens are named display_screen_glass_* for live content.
"""
import os
import sys

import bmesh

_HERE = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(_HERE, "..", "..", "mars_hq_v1", "source", "hq_kit.py"), encoding="utf-8").read())

FAST = os.environ.get("LAB_FAST", "") == "1"
D0, D1 = -0.33, 0.33          # cabinet depth (front is +Y)
TOP = 0.86                    # worktop surface


_hq_materials = hq_materials


def lab_materials():
    _hq_materials()
    pbr("cream_shell", srgb("#EADCC2"), .48, wear=.3, grime=.12, bump=.05)
    pbr("cream_panel", srgb("#DDCDB2"), .55, wear=.25, grime=.14, bump=.05)
    pbr("worktop_slate", srgb("#56616A"), .5, wear=.35, wear_colour=srgb("#8A949B"), grime=.06, bump=.06)
    pbr("mars_rock", srgb("#9A4A2A"), .85, bump=.6, bump_scale=35, grime=.2)
    pbr("pale_ice", srgb("#CFE0E6"), .2, bump=.1, bump_scale=60)
    plain("clear_glass", srgb("#DCE8EC"), .05, alpha=.16)
    plain("lightbox_lamp", srgb("#F4F1E6"), .4, emission=2.6)
    plain("furnace_glow_lamp", srgb("#FF8A3A"), .3, emission=6.0)
    plain("stop_red_led", srgb("#C8352B"), .4)
    plain("stop_amber_led", srgb("#F2C35A"), .45)


# ---------- shared pieces ----------

def half_cyl(name, centre, radius, depth, mat, keep_up=True, verts=48, bevel=0.0):
    """A cylinder (axis y) cut through its centre: only the upper (or lower) half."""
    obj = cyl(name, centre, radius, depth, mat, axis="y", verts=verts)
    me = obj.data
    bm = bmesh.new()
    bm.from_mesh(me)
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    res = bmesh.ops.bisect_plane(bm, geom=geom, plane_co=Vector(centre), plane_no=(0, 0, 1),
                                 clear_inner=keep_up, clear_outer=not keep_up)
    edges = [e for e in res["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
    bmesh.ops.holes_fill(bm, edges=edges, sides=0)
    bm.to_mesh(me)
    bm.free()
    if bevel > 0:
        mod = obj.modifiers.new("bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 3
        mod.limit_method = "ANGLE"
    return obj


def bench(prefix, x0, x1, fronts="doors"):
    """The shared cabinet of the concept: recessed graphite plinth, corner
    blocks with orange feet, cream body with inset doors (or flat drawers),
    and an overhanging slate worktop."""
    box(f"{prefix}_plinth_deep_graphite", x0 + 0.05, x1 - 0.05, D0 + 0.05, D1 - 0.06, 0.0, 0.1, "deep_graphite", 0.008)
    feet = []
    blocks = []
    for x in (x0 + 0.045, x1 - 0.045):
        for y in (D0 + 0.045, D1 - 0.045):
            feet.append(box("f", x - 0.04, x + 0.04, y - 0.04, y + 0.04, 0.0, 0.035, "accent_orange", 0.008))
            blocks.append(box("b", x - 0.045, x + 0.045, y - 0.045, y + 0.045, 0.035, 0.12, "frame_graphite", 0.01))
    join(f"{prefix}_feet_accent_orange", feet)
    join(f"{prefix}_corner_blocks_frame_graphite", blocks)
    box(f"{prefix}_body_cream_shell", x0, x1, D0, D1, 0.1, TOP - 0.05, "cream_shell", 0.022)
    # A graphite band at the foot of the body, as in the concept.
    box(f"{prefix}_kick_band_frame_graphite", x0 + 0.004, x1 - 0.004, D1 - 0.01, D1 + 0.006, 0.1, 0.15, "frame_graphite", 0.006)
    yf = D1
    z0, z1 = 0.2, TOP - 0.11
    if fronts == "doors":
        mid = (x0 + x1) / 2
        for side, a, b in (("Left", x0 + 0.06, mid - 0.008), ("Right", mid + 0.008, x1 - 0.06)):
            box(f"{prefix}_Door_{side}_cream_panel", a, b, yf - 0.012, yf + 0.006, z0, z1, "cream_panel", 0.012)
            gasket(f"{prefix}_Door_{side}_seam_black_rubber", a - 0.006, b + 0.006, z0 - 0.006, z1 + 0.006, yf - 0.004, w=0.005)
            hx = b - 0.045 if side == "Left" else a + 0.045
            box(f"{prefix}_Door_{side}_pull_recess_deep_graphite", hx - 0.017, hx + 0.017, yf + 0.004, yf + 0.008, (z0 + z1) / 2 - 0.05, (z0 + z1) / 2 + 0.05, "deep_graphite", 0.006)
            box(f"{prefix}_Door_{side}_pull_accent_orange", hx - 0.008, hx + 0.008, yf + 0.006, yf + 0.016, (z0 + z1) / 2 - 0.04, (z0 + z1) / 2 + 0.04, "accent_orange", 0.004)
            bolts(f"{prefix}_Door_{side}_screws_satin_alloy", [(a + 0.02, z0 + 0.02), (b - 0.02, z0 + 0.02), (a + 0.02, z1 - 0.02), (b - 0.02, z1 - 0.02)], yf + 0.004, mat="satin_alloy", r=0.004)
    else:
        n = 4
        h = (z1 - z0) / n
        for i in range(n):
            za, zb = z0 + i * h + 0.006, z0 + (i + 1) * h - 0.006
            box(f"{prefix}_Drawer_{i}_frame_graphite", x0 + 0.06, x1 - 0.06, yf - 0.012, yf + 0.008, za, zb, "frame_graphite", 0.01)
            box(f"{prefix}_Drawer_{i}_pull_deep_graphite", (x0 + x1) / 2 - 0.08, (x0 + x1) / 2 + 0.08, yf + 0.008, yf + 0.014, (za + zb) / 2 - 0.012, (za + zb) / 2 + 0.012, "deep_graphite", 0.006)
            for x in (x0 + 0.09, x1 - 0.09):
                box(f"{prefix}_Drawer_{i}_tab_{'l' if x < 0 else 'r'}_accent_orange", x - 0.018, x + 0.018, yf + 0.008, yf + 0.014, (za + zb) / 2 - 0.008, (za + zb) / 2 + 0.008, "accent_orange", 0.003)
    # Side panels: a seam and screws.
    for sx, face in ((x0, -1), (x1, 1)):
        seam = box(f"{prefix}_side_seam_{'l' if face < 0 else 'r'}_deep_graphite", sx - 0.002 if face < 0 else sx - 0.001, sx + 0.001 if face < 0 else sx + 0.002, D0 + 0.06, D1 - 0.06, 0.18, 0.183, "deep_graphite", 0)
    # The worktop: slate, overhanging, rounded, with a front nosing.
    box(f"{prefix}_worktop_slate", x0 - 0.02, x1 + 0.02, D0 - 0.015, D1 + 0.025, TOP - 0.055, TOP, "worktop_slate", 0.02)
    box(f"{prefix}_worktop_underside_deep_graphite", x0 + 0.01, x1 - 0.01, D0 + 0.01, D1 - 0.01, TOP - 0.065, TOP - 0.05, "deep_graphite", 0.004)


def screen_on_arm(prefix, x, y, base_z, height, w, h, tilt=0.12):
    """A monitor on a post: weighted foot, post, swivel, bezel, live glass."""
    cyl(f"{prefix}_foot_frame_graphite", (x, y, base_z + 0.012), 0.07, 0.024, "frame_graphite", verts=32, bevel=0.006)
    rod(f"{prefix}_post_dark_alloy", (x, y, base_z + 0.02), (x, y, base_z + height), 0.016, "dark_alloy", verts=16)
    box(f"{prefix}_swivel_frame_graphite", x - 0.03, x + 0.03, y - 0.03, y + 0.02, base_z + height - 0.03, base_z + height + 0.03, "frame_graphite", 0.008)
    cz = base_z + height + h * 0.5 - 0.02
    bez = box(f"{prefix}_bezel_frame_graphite", x - w / 2 - 0.02, x + w / 2 + 0.02, y + 0.02, y + 0.05, cz - h / 2 - 0.02, cz + h / 2 + 0.02, "frame_graphite", 0.012)
    glass = box(f"display_screen_glass_{prefix}_screen_cyan", x - w / 2, x + w / 2, y + 0.05, y + 0.052, cz - h / 2, cz + h / 2, "screen_cyan", 0)
    corners = [box("c", cx - 0.022, cx + 0.022, y + 0.045, y + 0.056, cz + dz * (h / 2 + 0.006) - 0.008, cz + dz * (h / 2 + 0.006) + 0.008, "accent_orange", 0.003)
               for cx, dz in ((x + w / 2 - 0.01, 1), (x - w / 2 + 0.01, -1))]
    join(f"{prefix}_corner_accent_orange", corners)
    return glass


def rock(name, centre, size, seed=1):
    """A lumpy rock sample."""
    obj = sphere(name, centre, size, "mars_rock", scale=(1.25, 0.95, 0.7), segments=16)
    rng = np.random.default_rng(seed)
    for v in obj.data.vertices:
        v.co += v.normal * rng.uniform(-0.2, 0.2) * size
    return obj


# ---------- 1. rock saw ----------

def rock_saw():
    X0, X1 = -0.7, 0.7
    bench("bench", X0, X1)
    # The saw section, right two thirds: deck, drip tray, vice, blade, guard, hood.
    box("saw_deck_dark_alloy", -0.2, 0.62, D0 + 0.05, D1 - 0.06, TOP, TOP + 0.03, "dark_alloy", 0.008)
    box("drip_tray_satin_alloy", -0.12, 0.42, D0 + 0.12, D1 - 0.04, TOP + 0.03, TOP + 0.07, "satin_alloy", 0.006)
    box("drip_tray_water_dark_glass", -0.1, 0.4, D0 + 0.14, D1 - 0.06, TOP + 0.05, TOP + 0.052, "dark_glass", 0)
    # Rails and the sliding vice table.
    for y in (-0.08, 0.1):
        rod(f"rail_{'b' if y < 0 else 'f'}_satin_alloy", (-0.15, y, TOP + 0.1), (0.38, y, TOP + 0.1), 0.011, "satin_alloy", verts=14)
    box("Vice_Table_dark_alloy", -0.12, 0.12, -0.13, 0.15, TOP + 0.11, TOP + 0.14, "dark_alloy", 0.006)
    box("Vice_Jaw_Back_satin_alloy", -0.08, -0.05, -0.1, 0.12, TOP + 0.14, TOP + 0.22, "satin_alloy", 0.005)
    box("Vice_Jaw_Front_satin_alloy", 0.06, 0.09, -0.1, 0.12, TOP + 0.14, TOP + 0.22, "satin_alloy", 0.005)
    rod("Vice_Screw_satin_alloy", (0.09, 0.01, TOP + 0.18), (0.2, 0.01, TOP + 0.18), 0.008, "satin_alloy", verts=12)
    rod("Vice_Handle_black_rubber", (0.2, -0.04, TOP + 0.18), (0.2, 0.07, TOP + 0.18), 0.009, "black_rubber", verts=12)
    rock("Sample_mars_rock", (0.005, 0.01, TOP + 0.2), 0.055, seed=3)
    # Blade: a toothed steel disc (axis front-back) on the arbor.
    bc = (0.3, 0.0, TOP + 0.26)
    cyl("Blade_satin_alloy", bc, 0.19, 0.006, "satin_alloy", axis="y", verts=64)
    join("Blade_teeth_dark_alloy", [box("t", bc[0] + 0.19 * math.cos(a) - 0.008, bc[0] + 0.19 * math.cos(a) + 0.008, -0.005, 0.005,
                                         bc[2] + 0.19 * math.sin(a) - 0.008, bc[2] + 0.19 * math.sin(a) + 0.008, "dark_alloy", 0)
                                     for a in [i * math.tau / 24 for i in range(24)]])
    cyl("Blade_hub_dark_alloy", (bc[0], 0.012, bc[2]), 0.04, 0.03, "dark_alloy", axis="y", verts=24, bevel=0.004)
    cyl("Blade_nut_satin_alloy", (bc[0], 0.03, bc[2]), 0.016, 0.012, "satin_alloy", axis="y", verts=6)
    half_cyl("Blade_Guard_accent_orange", (bc[0], 0.0, bc[2] + 0.02), 0.225, 0.07, "accent_orange", bevel=0.01)
    # The motor housing on the right, with vents and the stop button.
    box("Motor_Housing_cream_shell", 0.5, 0.68, D0 + 0.03, D1 - 0.03, TOP, TOP + 0.44, "cream_shell", 0.03)
    vent("Motor_vent_dark_alloy", 0.53, 0.65, TOP + 0.26, TOP + 0.38, D1 - 0.03, slats=5)
    box("Motor_band_accent_orange", 0.679, 0.686, D0 + 0.06, D1 - 0.06, TOP + 0.08, TOP + 0.12, "accent_orange", 0.002)
    cyl("Stop_Button_bezel_stop_amber_led", (0.59, D1 - 0.025, TOP + 0.12), 0.04, 0.02, "stop_amber_led", axis="y", verts=32, bevel=0.004)
    cyl("Stop_Button_stop_red_led", (0.59, D1 - 0.005, TOP + 0.12), 0.028, 0.03, "stop_red_led", axis="y", verts=32, bevel=0.008)
    rod("arbor_dark_alloy", (bc[0], D0 + 0.08, bc[2]), (bc[0], -0.01, bc[2]), 0.02, "dark_alloy", verts=16)
    box("arbor_post_cream_shell", bc[0] - 0.06, bc[0] + 0.06, D0 + 0.04, D0 + 0.12, TOP + 0.03, bc[2] + 0.06, "cream_shell", 0.02)
    # Coolant: hose from the back to a nozzle aimed at the cut.
    cable("Coolant_Hose_black_rubber", [(0.15, D0 + 0.1, TOP + 0.03), (0.15, D0 + 0.1, TOP + 0.46), (0.12, -0.12, TOP + 0.5), (0.12, -0.02, TOP + 0.4)], radius=0.009, ties=False)
    cyl("Coolant_Nozzle_accent_orange", (0.12, -0.02, TOP + 0.38), 0.014, 0.04, "accent_orange", verts=12)
    # The clear hood: a glass box on a cream frame, hinged at the back.
    hz0, hz1 = TOP + 0.03, TOP + 0.56
    hx0, hx1 = -0.2, 0.5
    box("Hood_front_clear_glass", hx0, hx1, D1 - 0.06, D1 - 0.055, hz0 + 0.12, hz1 - 0.04, "clear_glass", 0)
    box("Hood_top_clear_glass", hx0, hx1, D0 + 0.05, D1 - 0.06, hz1 - 0.005, hz1, "clear_glass", 0)
    box("Hood_side_clear_glass", hx0, hx0 + 0.005, D0 + 0.05, D1 - 0.06, hz0, hz1, "clear_glass", 0)
    frame = []
    for x in (hx0, hx1 - 0.02):
        frame.append(box("f", x, x + 0.022, D1 - 0.08, D1 - 0.05, hz0, hz1, "cream_shell", 0.008))
    frame.append(box("f", hx0, hx1, D1 - 0.08, D1 - 0.05, hz1 - 0.04, hz1 + 0.005, "cream_shell", 0.008))
    frame.append(box("f", hx0, hx1, D0 + 0.04, D0 + 0.07, hz1 - 0.03, hz1 + 0.005, "cream_shell", 0.008))
    frame.append(box("f", hx0, hx1, D1 - 0.08, D1 - 0.05, hz0, hz0 + 0.12, "cream_shell", 0.008))
    join("Hood_frame_cream_shell", frame)
    join("Hood_hinges_accent_orange", [box("h", x - 0.035, x + 0.035, D0 + 0.03, D0 + 0.07, hz1 - 0.005, hz1 + 0.02, "accent_orange", 0.004) for x in (hx0 + 0.1, hx1 - 0.1)])
    rod("Hood_handle_frame_graphite", (0.0, D1 - 0.035, hz0 + 0.09), (0.25, D1 - 0.035, hz0 + 0.09), 0.01, "frame_graphite", verts=12)
    # The light table on the left: a glowing panel in a graphite frame, a cut ice core on it.
    lx0, lx1 = -0.66, -0.26
    box("Light_Table_frame_frame_graphite", lx0, lx1, D0 + 0.04, D1 - 0.03, TOP, TOP + 0.05, "frame_graphite", 0.01)
    box("Light_Table_lightbox_lamp", lx0 + 0.025, lx1 - 0.025, D0 + 0.065, D1 - 0.055, TOP + 0.05, TOP + 0.052, "lightbox_lamp", 0)
    box("Core_Block_pale_ice", lx0 + 0.05, lx1 - 0.05, -0.02, 0.04, TOP + 0.052, TOP + 0.085, "pale_ice", 0.006)
    join("Core_Block_bands_mars_rock", [box("b", x, x + 0.004 + 0.006 * (k % 3 == 0), -0.021, 0.041, TOP + 0.053, TOP + 0.0855, "mars_rock", 0)
                                         for k, x in enumerate([lx0 + 0.07 + 0.024 * i for i in range(12)])])
    rod("Light_Table_lamp_line_screen_cyan", (lx0 + 0.18, D0 + 0.07, TOP + 0.054), (lx0 + 0.18, D1 - 0.06, TOP + 0.054), 0.002, "screen_cyan", verts=6)
    join("Light_Table_handles_accent_orange", [rod("h", (x, D1 - 0.04, TOP + 0.03), (x, D1 + 0.0, TOP + 0.03), 0.009, "accent_orange", verts=10) for x in (lx0 + 0.06, lx1 - 0.06)])
    status_leds("bench_led", X0 + 0.1, D1 + 0.025, TOP - 0.025, colours=("led_green", "led_green"))


# ---------- 2. thin-section microscope ----------

def microscope_station():
    X0, X1 = -0.45, 0.45
    bench("bench", X0, X1, fronts="drawers")
    cx, cy = -0.05, -0.02
    # Base and the curved arm.
    box("Scope_Base_cream_shell", cx - 0.16, cx + 0.16, cy - 0.2, cy + 0.14, TOP, TOP + 0.07, "cream_shell", 0.025)
    cyl("Scope_Lamp_led_warm", (cx, cy + 0.02, TOP + 0.072), 0.02, 0.004, "led_warm", verts=24)
    box("Scope_Base_band_accent_orange", cx - 0.161, cx + 0.161, cy + 0.11, cy + 0.141, TOP + 0.02, TOP + 0.035, "accent_orange", 0.004)
    box("Scope_Arm_cream_shell", cx - 0.05, cx + 0.05, cy - 0.2, cy - 0.1, TOP + 0.07, TOP + 0.48, "cream_shell", 0.03)
    box("Scope_Arm_top_cream_shell", cx - 0.05, cx + 0.05, cy - 0.2, cy + 0.06, TOP + 0.4, TOP + 0.5, "cream_shell", 0.03)
    # Focus knobs, both sides of the arm.
    for s in (-1, 1):
        cyl(f"Focus_Coarse_{'l' if s < 0 else 'r'}_black_rubber", (cx + s * 0.07, cy - 0.15, TOP + 0.2), 0.04, 0.03, "black_rubber", axis="x", verts=28, bevel=0.005)
        cyl(f"Focus_Fine_{'l' if s < 0 else 'r'}_frame_graphite", (cx + s * 0.095, cy - 0.15, TOP + 0.2), 0.024, 0.024, "frame_graphite", axis="x", verts=24, bevel=0.004)
    # The round rotating stage, its orange polariser ring, a slide on it.
    rod("Stage_Bracket_dark_alloy", (cx, cy - 0.1, TOP + 0.22), (cx, cy - 0.03, TOP + 0.22), 0.02, "dark_alloy", verts=12)
    cyl("Stage_dark_alloy", (cx, cy + 0.02, TOP + 0.22), 0.1, 0.018, "dark_alloy", verts=48, bevel=0.004)
    torus("Polariser_Ring_accent_orange", (cx, cy + 0.02, TOP + 0.208), 0.1, 0.008, "accent_orange")
    box("Slide_clear_glass", cx - 0.038, cx + 0.038, cy - 0.0, cy + 0.04, TOP + 0.23, TOP + 0.233, "clear_glass", 0)
    box("Slide_section_mars_rock", cx - 0.012, cx + 0.012, cy + 0.008, cy + 0.032, TOP + 0.231, TOP + 0.2335, "mars_rock", 0)
    join("Stage_clips_satin_alloy", [box("c", cx + s * 0.03 - 0.008, cx + s * 0.03 + 0.008, cy - 0.03, cy + 0.0, TOP + 0.231, TOP + 0.235, "satin_alloy", 0.001) for s in (-1, 1)])
    cyl("Condenser_dark_alloy", (cx, cy + 0.02, TOP + 0.17), 0.03, 0.05, "dark_alloy", verts=24)
    # Nosepiece with three objectives, the body tube, the binocular head.
    cyl("Nosepiece_frame_graphite", (cx, cy + 0.02, TOP + 0.37), 0.055, 0.03, "frame_graphite", verts=32, bevel=0.006)
    for k, a in enumerate((-0.35, 0.0, 0.35)):
        top = Vector((cx + 0.035 * math.sin(a), cy + 0.02 + 0.035 * math.cos(a + 1.57), TOP + 0.355))
        rod(f"Objective_{k}_satin_alloy", tuple(top), (top.x + 0.02 * math.sin(a), top.y, TOP + 0.29 + 0.02 * k), 0.012, "satin_alloy", verts=16)
    cyl("Body_Tube_cream_shell", (cx, cy + 0.02, TOP + 0.45), 0.045, 0.1, "cream_shell", verts=32, bevel=0.006)
    box("Analyser_Slot_frame_graphite", cx - 0.05, cx + 0.05, cy - 0.01, cy + 0.05, TOP + 0.42, TOP + 0.44, "frame_graphite", 0.004)
    box("Head_cream_shell", cx - 0.07, cx + 0.07, cy - 0.06, cy + 0.08, TOP + 0.5, TOP + 0.58, "cream_shell", 0.025)
    for s in (-1, 1):
        a = Vector((cx + s * 0.032, cy + 0.06, TOP + 0.57))
        b = Vector((cx + s * 0.038, cy + 0.15, TOP + 0.66))
        rod(f"Eyepiece_{'l' if s < 0 else 'r'}_frame_graphite", tuple(a), tuple(b), 0.018, "frame_graphite", verts=20)
        rod(f"Eyecup_{'l' if s < 0 else 'r'}_black_rubber", tuple(b), tuple(b + (b - a).normalized() * 0.03), 0.021, "black_rubber", verts=20)
    # A slide box and a loupe beside it.
    box("Slide_Box_frame_graphite", 0.18, 0.4, -0.1, 0.12, TOP, TOP + 0.05, "frame_graphite", 0.008)
    box("Slide_Box_lid_clear_glass", 0.185, 0.395, -0.095, 0.115, TOP + 0.05, TOP + 0.054, "clear_glass", 0.002)
    join("Slide_Box_slides_clear_glass", [box("s", 0.2 + 0.018 * i, 0.208 + 0.018 * i, -0.08, 0.1, TOP + 0.01, TOP + 0.048, "clear_glass", 0) for i in range(10)])
    join("Slide_Box_sections_mars_rock", [box("s", 0.199 + 0.018 * i, 0.209 + 0.018 * i, -0.0, 0.04, TOP + 0.02, TOP + 0.04, "mars_rock", 0) for i in range(0, 10, 2)])
    status_leds("bench_led", X0 + 0.1, D1 + 0.025, TOP - 0.025, colours=("led_green",))


# ---------- 3. spectrometer ----------

def spectrometer():
    X0, X1 = -0.5, 0.5
    bench("bench", X0, X1)
    ix0, ix1 = -0.46, 0.08
    iy0, iy1 = D0 + 0.03, D1 - 0.06
    zt = TOP + 0.5
    # The instrument: hollow sample chamber open at the front.
    hollow("Chamber", ix0 + 0.03, ix1 - 0.03, iy0 + 0.04, iy1, TOP + 0.02, TOP + 0.3, 0.025, "cream_shell", "deep_graphite")
    box("Housing_cream_shell", ix0, ix1, iy0, iy1 - 0.005, TOP + 0.3, zt, "cream_shell", 0.035)
    box("Housing_base_cream_shell", ix0, ix1, iy0, iy1, TOP, TOP + 0.03, "cream_shell", 0.01)
    for x in (ix0, ix1 - 0.03):
        box(f"Housing_post_{'l' if x < -0.2 else 'r'}_cream_shell", x, x + 0.03, iy0, iy1, TOP, TOP + 0.32, "cream_shell", 0.012)
    box("Housing_stripe_accent_orange", ix0 + 0.12, ix0 + 0.15, iy1 - 0.008, iy1 + 0.002, TOP + 0.3, zt - 0.03, "accent_orange", 0.004)
    box("Housing_stripe_top_accent_orange", ix0 + 0.12, ix0 + 0.15, iy0 + 0.05, iy1, zt - 0.005, zt + 0.003, "accent_orange", 0.004)
    box("Housing_hatch_frame_graphite", ix1 - 0.17, ix1 - 0.06, iy0 + 0.1, iy0 + 0.22, zt - 0.002, zt + 0.012, "frame_graphite", 0.006)
    vent("Housing_vent_dark_alloy", ix0 + 0.03, ix0 + 0.1, TOP + 0.36, TOP + 0.46, iy1 - 0.008, slats=4)
    # Optics: a lens barrel down into the chamber with lights either side.
    mx = (ix0 + ix1) / 2
    cyl("Optic_Barrel_dark_alloy", (mx, 0.0, TOP + 0.25), 0.04, 0.1, "dark_alloy", verts=32, bevel=0.004)
    torus("Optic_Ring_accent_orange", (mx, 0.0, TOP + 0.235), 0.041, 0.006, "accent_orange")
    cyl("Optic_Lens_dark_glass", (mx, 0.0, TOP + 0.199), 0.025, 0.004, "dark_glass", verts=24)
    for s in (-1, 1):
        cyl(f"Chamber_light_{'l' if s < 0 else 'r'}_led_warm", (mx + s * 0.12, 0.02, TOP + 0.272), 0.016, 0.006, "led_warm", verts=16)
    # The sample stage with its focus knob, and a rock on it.
    box("Stage_dark_alloy", mx - 0.1, mx + 0.1, -0.09, 0.1, TOP + 0.05, TOP + 0.07, "dark_alloy", 0.006)
    box("Stage_plate_satin_alloy", mx - 0.08, mx + 0.08, -0.07, 0.08, TOP + 0.07, TOP + 0.078, "satin_alloy", 0.003)
    rod("Stage_knob_accent_orange", (mx, 0.1, TOP + 0.06), (mx, iy1 + 0.02, TOP + 0.06), 0.012, "accent_orange", verts=14)
    rock("Sample_mars_rock", (mx, 0.0, TOP + 0.11), 0.045, seed=5)
    status_leds("Housing_led", ix1 - 0.1, iy1 - 0.005, TOP + 0.33, colours=("led_green", "led_green"))
    # The screen on its arm, to the right.
    screen_on_arm("Monitor", 0.28, -0.05, TOP, 0.22, 0.32, 0.22)
    cable("Monitor_cable_black_rubber", [(0.28, -0.06, TOP + 0.03), (0.15, -0.2, TOP + 0.01), (ix1, -0.2, TOP + 0.1)], radius=0.005, ties=False)


# ---------- 4. bake-out oven ----------

def bake_oven():
    X0, X1 = -0.5, 0.5
    bench("bench", X0, X1)
    fx, fy = -0.22, 0.0
    fz0, fz1 = TOP + 0.02, TOP + 0.36
    # The furnace: a squat insulated drum on a graphite collar.
    cyl("Furnace_Collar_frame_graphite", (fx, fy, TOP + 0.025), 0.22, 0.05, "frame_graphite", verts=48, bevel=0.008)
    cyl("Furnace_Body_cream_shell", (fx, fy, (fz0 + fz1) / 2 + 0.02), 0.2, fz1 - fz0, "cream_shell", verts=64, bevel=0.02)
    for z in (fz0 + 0.07, fz1 - 0.06):
        torus(f"Furnace_band_{'lo' if z < fz1 - 0.1 else 'hi'}_frame_graphite", (fx, fy, z + 0.02), 0.2, 0.008, "frame_graphite")
    cyl("Furnace_Lid_cream_shell", (fx, fy, fz1 + 0.035), 0.16, 0.03, "cream_shell", verts=48, bevel=0.01)
    cyl("Furnace_Vent_dark_alloy", (fx, fy, fz1 + 0.06), 0.05, 0.03, "dark_alloy", verts=24, bevel=0.004)
    # The loading door on the front: an orange clamp ring round a glowing port.
    pz = (fz0 + fz1) / 2 + 0.02
    py = fy + 0.2
    cyl("Door_Plate_cream_panel", (fx, py + 0.004, pz), 0.11, 0.02, "cream_panel", axis="y", verts=48, bevel=0.006)
    torus("Door_Clamp_Ring_accent_orange", (fx, py + 0.018, pz), 0.1, 0.012, "accent_orange", axis="y")
    cyl("Door_Port_frame_graphite", (fx, py + 0.016, pz), 0.055, 0.012, "frame_graphite", axis="y", verts=40, bevel=0.003)
    cyl("Door_Port_Window_furnace_glow_lamp", (fx, py + 0.023, pz), 0.04, 0.004, "furnace_glow_lamp", axis="y", verts=40)
    rod("Door_Lever_satin_alloy", (fx + 0.1, py + 0.03, pz), (fx + 0.19, py + 0.07, pz + 0.07), 0.011, "satin_alloy", verts=12)
    sphere("Door_Lever_knob_black_rubber", (fx + 0.19, py + 0.07, pz + 0.07), 0.022, "black_rubber")
    join("Door_Hinge_dark_alloy", [cyl("h", (fx - 0.115, py + 0.01, pz + dz), 0.014, 0.04, "dark_alloy", verts=12) for dz in (-0.05, 0.05)])
    # Gas line from the lid to the analyser box at the back right.
    cable("Gas_Line_satin_alloy", [(fx, fy - 0.06, fz1 + 0.05), (fx, fy - 0.17, fz1 + 0.07), (0.27, -0.17, fz1 + 0.07), (0.27, -0.17, TOP + 0.24)], radius=0.008, mat="satin_alloy", ties=True)
    box("Analyser_cream_shell", 0.1, 0.44, D0 + 0.04, -0.06, TOP, TOP + 0.24, "cream_shell", 0.025)
    vent("Analyser_vent_dark_alloy", 0.14, 0.26, TOP + 0.05, TOP + 0.17, -0.06, slats=5)
    box("Analyser_band_accent_orange", 0.099, 0.441, -0.1, -0.08, TOP + 0.2, TOP + 0.215, "accent_orange", 0.003)
    status_leds("Analyser_led", 0.3, -0.06, TOP + 0.18, colours=("led_green", "led_red"))
    # The screen on its arm, front right, showing the temperature trace.
    screen_on_arm("Monitor", 0.3, 0.12, TOP, 0.18, 0.3, 0.2)
    status_leds("bench_led", X0 + 0.1, D1 + 0.025, TOP - 0.025, colours=("led_green",))


# ---------- 5. sample display case ----------
# Shelf slots (Godot metres, model space, front -Z) are mirrored in
# scripts/sample_display.gd: 3 shelves x 4 slots, the top shelf for discoveries.
CASE_SHELVES = (1.04, 1.36, 1.68)
CASE_SLOTS_X = (-0.42, -0.14, 0.14, 0.42)

def sample_display_case():
    X0, X1 = -0.6, 0.6
    global D0, D1
    saved = (D0, D1)
    D0, D1 = -0.24, 0.24
    bench("bench", X0, X1)
    zt = 1.95
    # The case: cream posts and roof, graphite back, glass front and sides.
    box("Case_back_frame_graphite", X0, X1, D0, D0 + 0.03, TOP, zt, "frame_graphite", 0.01)
    for x in (X0, X1 - 0.04):
        box(f"Case_post_{'l' if x < 0 else 'r'}_cream_shell", x, x + 0.04, D0, D1, TOP, zt, "cream_shell", 0.012)
    box("Case_roof_cream_shell", X0 - 0.015, X1 + 0.015, D0 - 0.01, D1 + 0.02, zt, zt + 0.06, "cream_shell", 0.02)
    box("Case_roof_light_led_warm", X0 + 0.06, X1 - 0.06, D0 + 0.06, D1 - 0.06, zt - 0.004, zt, "led_warm", 0)
    box("Case_front_clear_glass", X0 + 0.04, X1 - 0.04, D1 - 0.012, D1 - 0.006, TOP + 0.01, zt, "clear_glass", 0)
    for x in (X0 + 0.04, X1 - 0.045):
        box(f"Case_side_{'l' if x < 0 else 'r'}_clear_glass", x, x + 0.005, D0 + 0.03, D1 - 0.012, TOP + 0.01, zt, "clear_glass", 0)
    box("Case_front_handle_accent_orange", X1 - 0.1, X1 - 0.08, D1 - 0.006, D1 + 0.012, 1.25, 1.45, "accent_orange", 0.005)
    join("Case_hinges_dark_alloy", [box("h", X0 + 0.035, X0 + 0.055, D1 - 0.014, D1 + 0.002, z, z + 0.06, "dark_alloy", 0.003) for z in (TOP + 0.08, zt - 0.14)])
    for k, z in enumerate(CASE_SHELVES):
        top = k == len(CASE_SHELVES) - 1
        box(f"Shelf_{k}_clear_glass", X0 + 0.04, X1 - 0.04, D0 + 0.03, D1 - 0.02, z - 0.012, z, "clear_glass", 0.002)
        box(f"Shelf_{k}_rail_{'accent_orange' if top else 'frame_graphite'}", X0 + 0.04, X1 - 0.04, D1 - 0.035, D1 - 0.02, z - 0.03, z, "accent_orange" if top else "frame_graphite", 0.003)
        box(f"Shelf_{k}_light_led_warm", X0 + 0.06, X1 - 0.06, D0 + 0.04, D0 + 0.06, z + 0.27, z + 0.28, "led_warm", 0)
        for j, x in enumerate(CASE_SLOTS_X):
            cyl(f"Plinth_{k}_{j}_frame_graphite", (x, 0.0, z + 0.012), 0.065, 0.024, "frame_graphite", verts=32, bevel=0.004)
    D0, D1 = saved


MODELS = [
    ("rock_saw", rock_saw, "floor"),
    ("microscope_station", microscope_station, "floor"),
    ("spectrometer", spectrometer, "floor"),
    ("bake_oven", bake_oven, "floor"),
    ("sample_display_case", sample_display_case, "floor"),
]

hq_materials = lab_materials
if FAST:
    def bake_model(item_id, out_dir, size=0):
        pass
run()
