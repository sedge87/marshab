"""Blender (5.x) build script: slice 6 (docs/subnautica-loop-gap.md, 5 Dec 2026).

Run:  blender --background --python build_stops.py -- <out_dir> [id ...]
      set LOOP_FAST=1 to skip the texture bake (quick look previews).

The robots' stalled units out on the plain (scripts/robot_stops.gd), one
model per kind, and a broken piece that lies by them to scan:

  hauler    an autonomous six-wheeled flatbed, its cradle empty, sand drifted
            against its wheels
  drone     a survey drone parked on its charging pad, rotors folded
  walker    a four-legged carrier walker, standing, facing the wrong way
  stakes    a little tracked stake-planter with its magazine of survey stakes
            (the line itself is planted by the game, on the ground)
  rover     a survey rover buried to its hubs, its arm down in the sand
  printer   a gantry printer arm, its nozzle set into a half-printed wall
  fragment  a torn panel with a bracket and a cut cable: the piece you scan

Each unit's locator beacon sits where the game puts its lamp
(robot_stops.gd _lamp_at; Godot (x, y, z) is Blender (x, -z, y) here).
No lettering. Built with the HQ kit (asset_packs/mars_hq_v1/source/hq_kit.py).
"""
import os
import sys

_HERE = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(_HERE, "..", "..", "mars_hq_v1", "source", "hq_kit.py"), encoding="utf-8").read())

FAST = os.environ.get("LOOP_FAST", "") == "1"


def _extra_materials():
    if "printed_regolith" not in MATS:
        pbr("printed_regolith", srgb("#8E5E43"), .95, grime=.2, bump=.45, bump_scale=60)
    if "drift_sand" not in MATS:
        pbr("drift_sand", srgb("#9A6446"), 1.0, bump=.3, bump_scale=40)


def beacon(prefix, x, y, z):
    """A locator beacon's housing: the game's lamp sits on top at (x, y, z)."""
    cyl(f"{prefix}_beacon_base_frame_graphite", (x, y, z - .05), .07, .06, "frame_graphite", verts=20, bevel=.006)
    cyl(f"{prefix}_beacon_ring_dark_alloy", (x, y, z - .015), .055, .02, "dark_alloy", verts=20)


def drift(name, x, y, rx, ry, h):
    """A low drift of sand banked against something."""
    return sphere(name, (x, y, 0), 1.0, "drift_sand", scale=(rx, ry, h), segments=24)


def wheel(name, x, y, z, r, width, axis="y"):
    cyl(name + "_black_rubber", (x, y, z), r, width, "black_rubber", axis=axis, verts=36, bevel=.04, segments=3)
    cyl(name + "_rim_frame_graphite", (x, y, z), r * .6, width + .01, "frame_graphite", axis=axis, verts=28, bevel=.01)
    cyl(name + "_hub_satin_alloy", (x, y, z), r * .2, width + .04, "satin_alloy", axis=axis, verts=20, bevel=.006)
    # Tread lugs round the tyre.
    for i in range(14):
        a = math.tau * i / 14
        if axis == "y":
            c = (x + math.cos(a) * r, y, z + math.sin(a) * r)
            lug = box(f"{name}_lug{i:02d}_black_rubber", -.03, .03, -width / 2, width / 2, -.03, .03, "black_rubber", .006)
            lug.rotation_euler = (0, -a, 0)
            lug.location = c


# ---------- the hauler ----------

def hauler():
    _extra_materials()
    # Chassis rails and a deck.
    for s in (-1, 1):
        box(f"Rail_{s:+d}_frame_graphite", -1.5, 1.5, s * .62 - .07, s * .62 + .07, .42, .6, "frame_graphite", .015)
    box("Deck_shell_white", -1.45, .9, -.82, .82, .6, .7, "shell_white", .02)
    for k in range(9):
        x = -1.35 + k * .27
        box(f"Deck_slat{k}_dark_alloy", x - .03, x + .03, -.8, .8, .7, .72, "dark_alloy", .004)
    # The empty cradle: four uprights and two rails, its load gone.
    for x in (-1.3, .7):
        for s in (-1, 1):
            box(f"Cradle_post_{x:+.1f}_{s:+d}_frame_graphite", x - .05, x + .05, s * .74 - .05, s * .74 + .05, .7, 1.05, "frame_graphite", .008)
        rod(f"Cradle_bar_{x:+.1f}_satin_alloy", (x, -.74, 1.05), (x, .74, 1.05), .025, "satin_alloy")
    for s in (-1, 1):
        rod(f"Cradle_rail_{s:+d}_satin_alloy", (-1.3, s * .74, 1.05), (.7, s * .74, 1.05), .02, "satin_alloy")
        box(f"Load_cell_{s:+d}_deep_graphite", -.35, -.15, s * .6 - .08, s * .6 + .08, .7, .78, "deep_graphite", .01)
    # The drive module at the front: battery box, sensor band, bumper.
    box("Cab_shell_white", .92, 1.5, -.8, .8, .6, 1.22, "shell_white", .03)
    box("Cab_band_accent_orange", .91, 1.51, -.81, .81, 1.0, 1.06, "accent_orange", .004)
    box("Cab_sensors_dark_glass", 1.49, 1.52, -.6, .6, .82, .95, "dark_glass", .006)
    box("Cab_vent_deep_graphite", .95, 1.2, -.81, -.79, .7, .9, "deep_graphite", .004)
    status_leds("Cab_leds", 1.0, .81, 1.12, colours=("led_red", "led_red", "led_red"))
    box("Bumper_frame_graphite", 1.5, 1.6, -.75, .75, .45, .62, "frame_graphite", .02)
    for s in (-1, 1):
        cyl(f"Lidar_{s:+d}_dark_glass", (1.55, s * .7, 1.1), .05, .08, "dark_glass", verts=20)
    beacon("Cab", 1.2, 0, 1.32)
    # Six wheels on bogies, sand drifted against the windward side.
    for x in (-1.1, 0, 1.1):
        for s in (-1, 1):
            wheel(f"Wheel_{x:+.1f}_{s:+d}", x, s * .95, .4, .4, .24)
            box(f"Bogie_{x:+.1f}_{s:+d}_dark_alloy", x - .12, x + .12, s * .78 - .04, s * .78 + .04, .32, .48, "dark_alloy", .01)
    drift("Drift_wheels", -.1, .98, 1.9, .55, .22)
    drift("Drift_rear", -1.6, .2, .6, 1.0, .16)


# ---------- the drone and its pad ----------

def drone():
    _extra_materials()
    cyl("Pad_panel_cool", (0, 0, .06), 1.5, .12, "panel_cool", verts=64, bevel=.02)
    torus("Pad_ring_accent_orange", (0, 0, .121), 1.2, .025, "accent_orange")
    cyl("Pad_rim_frame_graphite", (0, 0, .05), 1.55, .1, "frame_graphite", verts=64, bevel=.01)
    for i in range(4):
        a = math.tau * i / 4
        cyl(f"Pad_light{i}_dark_glass", (math.cos(a) * 1.4, math.sin(a) * 1.4, .125), .04, .02, "dark_glass", verts=16)
        box(f"Pad_contact{i}_satin_alloy", math.cos(a) * .35 - .05, math.cos(a) * .35 + .05, math.sin(a) * .35 - .05, math.sin(a) * .35 + .05, .12, .135, "satin_alloy", .003)
    # Dust blown across the pad.
    drift("Pad_dust", -.6, .4, .9, .6, .03)
    # The beacon post at its edge, a cable box under it.
    box("Post_frame_graphite", 1.26, 1.34, -.04, .04, .1, .47, "frame_graphite", .008)
    box("Post_box_shell_white", 1.2, 1.4, -.12, .12, .1, .3, "shell_white", .015)
    beacon("Post", 1.3, 0, .55)
    cable("Pad_feed", [(1.3, .1, .12), (1.7, .5, .02), (2.3, .7, .02)], radius=.02)
    # The drone: a squat body, four arms folded down, its sensor pod.
    box("Drone_body_shell_white", -.3, .3, -.3, .3, .2, .36, "shell_white", .03)
    box("Drone_belly_frame_graphite", -.26, .26, -.26, .26, .16, .2, "frame_graphite", .01)
    box("Drone_band_accent_orange", -.305, .305, -.305, .305, .3, .32, "accent_orange", .003)
    cyl("Drone_pod_dark_glass", (0, -.32, .22), .06, .08, "dark_glass", axis="y", verts=20)
    for i in range(4):
        a = math.tau * i / 4 + math.pi / 4
        tip = (math.cos(a) * .62, math.sin(a) * .62, .17)
        rod(f"Drone_arm{i}_frame_graphite", (math.cos(a) * .25, math.sin(a) * .25, .3), tip, .025, "frame_graphite")
        cyl(f"Drone_motor{i}_dark_alloy", tip, .05, .08, "dark_alloy", verts=20, bevel=.005)
        for b in (0, 1):   # two blades folded alongside the arm
            blade = box(f"Drone_blade{i}{b}_deep_graphite", -.02, .02, -.2, .2, -.006, .006, "deep_graphite", .003)
            blade.location = (tip[0], tip[1], tip[2] + .05 + b * .015)
            blade.rotation_euler = (0, 0, a + (.12 if b else -.12))
        rod(f"Drone_leg{i}_dark_alloy", (math.cos(a) * .2, math.sin(a) * .2, .17), (math.cos(a) * .3, math.sin(a) * .3, .12), .015, "dark_alloy")


# ---------- the walker ----------

def walker():
    _extra_materials()
    box("Body_shell_white", -.8, .8, -.6, .6, 1.75, 2.45, "shell_white", .05)
    box("Body_belly_frame_graphite", -.75, .75, -.55, .55, 1.68, 1.76, "frame_graphite", .02)
    box("Body_band_accent_orange", -.81, .81, -.61, .61, 2.25, 2.31, "accent_orange", .004)
    for s in (-1, 1):
        box(f"Body_vent_{s:+d}_deep_graphite", s * .81 - .01, s * .81 + .01, -.3, .3, 1.9, 2.1, "deep_graphite", .004)
    # Sensor head at the front (+Y), its lenses dark.
    box("Head_frame_graphite", -.35, .35, .6, .85, 2.0, 2.3, "frame_graphite", .03)
    box("Head_glass_dark_glass", -.3, .3, .84, .87, 2.06, 2.24, "dark_glass", .006)
    for s in (-1, 1):
        cyl(f"Head_lens_{s:+d}_dark_glass", (s * .18, .88, 2.15), .05, .04, "dark_glass", axis="y", verts=20)
    # A cargo hook frame under the belly, empty.
    for s in (-1, 1):
        rod(f"Hook_{s:+d}_satin_alloy", (s * .5, -.3, 1.68), (s * .5, -.3, 1.35), .03, "satin_alloy")
    rod("Hook_bar_satin_alloy", (-.5, -.3, 1.35), (.5, -.3, 1.35), .03, "satin_alloy")
    # Four legs: hip, thigh out and up, knee, shin down to a broad foot.
    for sx in (-1, 1):
        for sy in (-1, 1):
            hip = (sx * .7, sy * .45, 1.8)
            knee = (sx * 1.05, sy * .85, 1.55)
            foot = (sx * 1.0, sy * .95, .12)
            cyl(f"Hip_{sx:+d}{sy:+d}_dark_alloy", hip, .12, .2, "dark_alloy", axis="x", verts=20, bevel=.01)
            rod(f"Thigh_{sx:+d}{sy:+d}_frame_graphite", hip, knee, .08, "frame_graphite")
            sphere(f"Knee_{sx:+d}{sy:+d}_satin_alloy", knee, .1, "satin_alloy")
            rod(f"Shin_{sx:+d}{sy:+d}_white_painted", knee, foot, .07, "white_painted")
            rod(f"Actuator_{sx:+d}{sy:+d}_satin_alloy", (hip[0], hip[1], hip[2] - .1), (knee[0] * .95, knee[1] * .95, knee[2] - .25), .025, "satin_alloy")
            cyl(f"Foot_{sx:+d}{sy:+d}_black_rubber", (foot[0], foot[1], .06), .2, .12, "black_rubber", verts=24, bevel=.02)
            drift(f"Foot_drift_{sx:+d}{sy:+d}", foot[0] - .1, foot[1], .35, .3, .08)
    beacon("Body", 0, -.5, 2.6)


# ---------- the stake planter ----------

def stakes():
    _extra_materials()
    # Rubber tracks either side.
    for s in (-1, 1):
        box(f"Track_{s:+d}_black_rubber", -.42, .42, s * .24 - .07, s * .24 + .07, .02, .2, "black_rubber", .06)
        for k in range(3):
            cyl(f"Track_wheel_{s:+d}{k}_dark_alloy", (-.3 + k * .3, s * .32, .11), .07, .02, "dark_alloy", axis="y", verts=16)
    box("Body_shell_white", -.38, .38, -.18, .18, .2, .5, "shell_white", .03)
    box("Body_band_accent_orange", -.385, .385, -.185, .185, .42, .45, "accent_orange", .003)
    box("Body_sensor_dark_glass", .37, .39, -.1, .1, .3, .4, "dark_glass", .004)
    # The magazine: a rack of orange stakes upright behind the mast.
    box("Magazine_frame_graphite", -.36, -.06, -.16, .16, .5, .56, "frame_graphite", .008)
    for i in range(4):
        for j in range(3):
            cyl(f"Stake_{i}{j}_accent_orange", (-.32 + i * .08, -.1 + j * .1, .78), .015, .5, "accent_orange", verts=10)
    box("Magazine_top_frame_graphite", -.36, -.06, -.16, .16, .9, .94, "frame_graphite", .008)
    # The driver: a short ram at the front, one stake half in it.
    box("Ram_dark_alloy", .2, .3, -.05, .05, .5, .85, "dark_alloy", .01)
    cyl("Ram_stake_accent_orange", (.25, 0, .3), .015, .5, "accent_orange", verts=10)
    rod("Mast_frame_graphite", (0, 0, .5), (0, 0, 1.2), .02, "frame_graphite")
    cyl("Mast_antenna_satin_alloy", (.08, 0, 1.0), .006, .4, "satin_alloy", verts=8)
    beacon("Mast", 0, 0, 1.3)
    drift("Drift", -.2, .25, .45, .25, .08)


# ---------- the buried survey rover ----------

def rover():
    _extra_materials()
    box("Body_shell_white", -1.0, 1.0, -.6, .6, .35, .85, "shell_white", .04)
    box("Body_belly_frame_graphite", -.95, .95, -.55, .55, .28, .36, "frame_graphite", .02)
    box("Body_band_accent_orange", -1.01, 1.01, -.61, .61, .7, .75, "accent_orange", .004)
    # Solar deck on top.
    box("Solar_frame_frame_graphite", -.95, .55, -.58, .58, .85, .88, "frame_graphite", .01)
    for k in range(6):
        x = -.9 + k * .24
        box(f"Solar_cell{k}_dark_glass", x, x + .22, -.54, .54, .88, .89, "dark_glass", .002)
    box("Solar_dust_drift_sand", -.9, -.2, -.5, .1, .89, .895, "drift_sand", .001)
    # Sample bay on the side, a hatch half open.
    box("Bay_deep_graphite", -.6, -.1, -.61, -.59, .45, .65, "deep_graphite", .004)
    flap = box("Bay_flap_panel_warm", -.6, -.1, -.62, -.6, .65, .67, "panel_warm", .004)
    # The mast: camera head over the front.
    rod("Mast_frame_graphite", (.4, -.3, .88), (.4, -.3, 1.0), .03, "frame_graphite")
    box("Mast_head_frame_graphite", .3, .55, -.42, -.18, .92, 1.02, "frame_graphite", .015)
    cyl("Mast_lens_dark_glass", (.56, -.3, .97), .035, .03, "dark_glass", axis="x", verts=16)
    beacon("Mast", .4, -.3, 1.1)
    # The arm, reaching forward and down into the sand.
    rod("Arm_upper_satin_alloy", (.95, .3, .6), (1.4, .35, .5), .035, "satin_alloy")
    rod("Arm_lower_satin_alloy", (1.4, .35, .5), (1.55, .3, .05), .03, "satin_alloy")
    sphere("Arm_elbow_dark_alloy", (1.4, .35, .5), .05, "dark_alloy")
    cyl("Arm_scoop_dark_alloy", (1.55, .3, .05), .07, .1, "dark_alloy", verts=16)
    # Wheels sunk to the hubs, and the sand flowed back round them.
    for x in (-.75, .75):
        for s in (-1, 1):
            wheel(f"Wheel_{x:+.2f}_{s:+d}", x, s * .7, .15, .33, .22)
            rod(f"Rocker_{x:+.2f}_{s:+d}_frame_graphite", (0, s * .6, .4), (x, s * .7, .15), .035, "frame_graphite")
    for s in (-1, 1):
        drift(f"Drift_{s:+d}", 0, s * .72, 1.35, .38, .3)
    drift("Drift_front", 1.1, 0, .5, .8, .2)


# ---------- the printer arm and its wall ----------

def printer():
    _extra_materials()
    # The wall: printed courses, stopping partway along at the top.
    for k in range(16):
        z0 = k * .1
        stop = 3.0 if k < 12 else (0.8 if k < 15 else 0.2)
        wobble = .012 * math.sin(k * 1.7)
        box(f"Wall_course{k:02d}_printed_regolith", -3.0, stop, -.17 + wobble, .17 + wobble, z0, z0 + .1, "printed_regolith", .03)
    # An older wall it ran straight through, broken round the arm.
    box("Old_wall_a_printed_regolith", .55, .85, .17, 1.6, 0, 1.1, "printed_regolith", .04)
    box("Old_wall_b_printed_regolith", .55, .85, -1.2, -.17, 0, .7, "printed_regolith", .04)
    for i in range(5):
        sphere(f"Rubble{i}_printed_regolith", (.4 + i * .12, -.4 - (i % 2) * .2, .05), .09 + (i % 3) * .02, "printed_regolith", scale=(1, .8, .6), segments=10)
    # The gantry: two portal posts on tracks, the beam, the carriage.
    for s in (-1, 1):
        box(f"Post_{s:+d}_frame_graphite", s * 2.8 - .12, s * 2.8 + .12, -.72, -.48, 0, 3.5, "frame_graphite", .015)
        box(f"Post_foot_{s:+d}_dark_alloy", s * 2.8 - .3, s * 2.8 + .3, -.9, -.3, 0, .15, "dark_alloy", .02)
        box(f"Post_band_{s:+d}_accent_orange", s * 2.8 - .125, s * 2.8 + .125, -.725, -.475, 1.0, 1.12, "accent_orange", .003)
        rod(f"Track_{s:+d}_satin_alloy", (s * 2.8, -1.4, .03), (s * 2.8, 1.4, .03), .03, "satin_alloy")
    box("Beam_frame_graphite", -3.0, 3.0, -.74, -.46, 3.4, 3.65, "frame_graphite", .02)
    rod("Beam_rail_satin_alloy", (-2.8, -.46, 3.5), (2.8, -.46, 3.5), .02, "satin_alloy")
    box("Carriage_shell_white", .55, 1.05, -.8, -.3, 3.2, 3.7, "shell_white", .03)
    status_leds("Carriage_leds", .6, -.29, 3.6, colours=("led_red", "led_red", "led_red"))
    # The arm, angled down from the carriage, its nozzle set into the wall.
    rod("Arm_upper_satin_alloy", (.8, -.5, 3.2), (.8, -.3, 2.2), .07, "satin_alloy")
    sphere("Arm_wrist_dark_alloy", (.8, -.3, 2.2), .1, "dark_alloy")
    rod("Arm_lower_satin_alloy", (.8, -.3, 2.2), (.8, 0, 1.3), .06, "satin_alloy")
    cyl("Nozzle_dark_alloy", (.8, 0, 1.25), .06, .14, "dark_alloy", verts=16, radius2=.03)
    sphere("Nozzle_bead_printed_regolith", (.8, 0, 1.18), .07, "printed_regolith", scale=(1.3, 1, .7), segments=12)
    cable("Feed_hose", [(1.05, -.6, 3.55), (1.6, -.9, 2.6), (2.6, -1.0, .2)], radius=.035)
    beacon("Beam", 0, -.6, 3.75)


# ---------- a broken piece, to scan ----------

def fragment():
    panel = box("Panel_shell_white", -.35, .35, -.25, .25, .02, .06, "shell_white", .01)
    panel.rotation_euler = (0, .18, .05)
    box("Panel_band_accent_orange", -.36, .36, .14, .18, .055, .065, "accent_orange", .003)
    # A torn corner: a few jagged plates.
    for i in range(4):
        shard = box(f"Shard{i}_white_painted", -.06, .06, -.04, .04, -.01, .01, "white_painted", .003)
        shard.location = (.38 + i * .05, -.2 + i * .07, .04 + i * .01)
        shard.rotation_euler = (.3 * i, .2, .5 * i)
    box("Bracket_frame_graphite", -.12, .12, -.08, .08, .06, .2, "frame_graphite", .01)
    box("Board_deep_graphite", -.1, .08, -.06, .06, .2, .22, "deep_graphite", .004)
    status_leds("Board_leds", -.06, .061, .21, colours=("led_red",))
    cable("Cut_cable", [(.0, .08, .14), (.15, .3, .05), (.25, .38, .02)], radius=.012)
    cyl("Cable_end_satin_alloy", (.25, .38, .02), .015, .03, "satin_alloy", axis="y", verts=10)


MODELS = [
    ("hauler", hauler, "floor"),
    ("drone", drone, "floor"),
    ("walker", walker, "floor"),
    ("stakes", stakes, "floor"),
    ("rover", rover, "floor"),
    ("printer", printer, "floor"),
    ("fragment", fragment, "floor"),
]

if FAST:
    def bake_model(item_id, out_dir, size=0):
        pass
run()
