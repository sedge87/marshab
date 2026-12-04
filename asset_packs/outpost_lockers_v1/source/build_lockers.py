"""Blender (5.x) build script: the base's lockers (inventory step 2, 5 Dec 2026).

Run:  blender --background --python build_lockers.py -- <out_dir> [id ...]
      set LOCKER_FAST=1 to skip the texture bake (quick look previews).

docs/inventory.md: the pack you carry and lockers at base, moved between on
one two-sided screen. Two lockers, after ISS stowage (soft cargo transfer bags
on shelves behind a hinged door) with a near-future finish:

  suit_locker    one tall door, the General Module's locker (8 x 6 on the
                 screen): stowage bags and bins on three shelves, a glove
                 hook bar, a lit interior
  stores_locker  two doors, twice as wide, for Storage rooms (10 x 6): deep
                 shelves of bins and bags, a pull-out bottom drawer

Built with the HQ kit (asset_packs/mars_hq_v1/source/hq_kit.py): front faces
+Y here (-Z in glTF), floor origin, metres, mesh names component_material.
Door parts start Locker_Door_ so data/equipment_rigs.json can hinge them.
No lettering anywhere.
"""
import os
import sys

from mathutils import Matrix

_HERE = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(_HERE, "..", "..", "mars_hq_v1", "source", "hq_kit.py"), encoding="utf-8").read())

FAST = os.environ.get("LOCKER_FAST", "") == "1"
D0, D1 = -0.31, 0.31        # body depth (front is +Y)
H = 2.02                    # overall height


# ---------- shared pieces ----------

def carcass(x0, x1):
    """Plinth, white composite body with side seams, graphite front bezel,
    a cap with a slight overhang, and the dark lined interior."""
    box("plinth_deep_graphite", x0 + 0.04, x1 - 0.04, D0 + 0.04, D1 - 0.06, 0.0, 0.08, "deep_graphite", 0.008)
    # Sides, back and floor of the body.
    for a, b, side in ((x0, x0 + 0.045, "l"), (x1 - 0.045, x1, "r")):
        box(f"body_side_{side}_shell_white", a, b, D0, D1 - 0.03, 0.07, H - 0.06, "shell_white", 0.02)
    box("body_back_shell_white", x0 + 0.04, x1 - 0.04, D0, D0 + 0.03, 0.07, H - 0.06, "shell_white", 0.01)
    box("body_floor_frame_graphite", x0 + 0.04, x1 - 0.04, D0 + 0.03, D1 - 0.03, 0.07, 0.12, "frame_graphite", 0.006)
    box("cap_shell_white", x0 - 0.012, x1 + 0.012, D0 - 0.012, D1 + 0.012, H - 0.07, H, "shell_white", 0.025)
    box("cap_band_frame_graphite", x0 - 0.006, x1 + 0.006, D1 + 0.004, D1 + 0.014, H - 0.07, H - 0.05, "frame_graphite", 0.003)
    # The front bezel the doors close against.
    join("bezel_frame_graphite", [
        box("b", x0, x1, D1 - 0.05, D1 - 0.01, H - 0.11, H - 0.06, "frame_graphite", 0.008),
        box("b", x0, x1, D1 - 0.05, D1 - 0.01, 0.07, 0.13, "frame_graphite", 0.008),
        box("b", x0, x0 + 0.05, D1 - 0.05, D1 - 0.01, 0.07, H - 0.06, "frame_graphite", 0.008),
        box("b", x1 - 0.05, x1, D1 - 0.05, D1 - 0.01, 0.07, H - 0.06, "frame_graphite", 0.008)])
    # Interior lining: quilted Nomex on the back, a warm strip light at the top.
    box("liner_back_nomex_fabric", x0 + 0.05, x1 - 0.05, D0 + 0.03, D0 + 0.045, 0.13, H - 0.11, "nomex_fabric", 0.006)
    box("liner_top_deep_graphite", x0 + 0.045, x1 - 0.045, D0 + 0.03, D1 - 0.05, H - 0.12, H - 0.1, "deep_graphite", 0.004)
    box("interior_light_led_warm", x0 + 0.08, x1 - 0.08, D1 - 0.12, D1 - 0.1, H - 0.125, H - 0.12, "led_warm", 0)
    # Side detail: two panel seams and a handrail on each end, a vent low on the side.
    for sx, face in ((x1 + 0.0005, "r"), (x0 - 0.0005, "l")):
        join(f"side_seams_{face}_deep_graphite",
             [box("g", sx - 0.002, sx + 0.002, D0 + 0.04, D1 - 0.07, z - 0.002, z + 0.002, "deep_graphite", 0) for z in (0.62, 1.42)])
    handrail("side_handrail_satin_alloy", (x1, 0.05, 0.95), (x1, 0.05, 1.6), standoff=0.045, axis_out=(1, 0, 0))
    box("side_vent_frame_graphite", x0 - 0.006, x0 + 0.001, -0.18, 0.1, 0.18, 0.32, "frame_graphite", 0.003)
    join("side_vent_slats_dark_alloy", [box("s", x0 - 0.012, x0 - 0.005, -0.17, 0.09, z - 0.004, z + 0.004, "dark_alloy", 0.0015) for z in (0.205, 0.235, 0.265, 0.295)])
    # Feet: graphite corner blocks.
    for x in (x0 + 0.02, x1 - 0.06):
        for y in (D0 + 0.02, D1 - 0.1):
            box(f"foot_{'l' if x < 0 else 'r'}{'b' if y < 0 else 'f'}_frame_graphite", x, x + 0.04, y, y + 0.06, 0.0, 0.075, "frame_graphite", 0.006)


def shelf(prefix, x0, x1, z, deep=True):
    """A graphite shelf with a satin lip rail and a strap of webbing."""
    box(f"{prefix}_frame_graphite", x0, x1, D0 + 0.045, D1 - 0.06, z - 0.022, z, "frame_graphite", 0.004)
    box(f"{prefix}_lip_satin_alloy", x0, x1, D1 - 0.075, D1 - 0.06, z, z + 0.035, "satin_alloy", 0.003)
    box(f"{prefix}_strap_nomex_webbing", x0 + 0.02, x1 - 0.02, D1 - 0.08, D1 - 0.072, z + 0.09, z + 0.12, "nomex_webbing", 0.002)


def bag(name, x0, x1, z0, z1, y0=None, y1=None, mat="nomex_fabric"):
    """A soft stowage bag (ISS cargo transfer bag): a padded box, a webbing
    handle across its front and a zip line round the lid."""
    y0 = D0 + 0.06 if y0 is None else y0
    y1 = D1 - 0.09 if y1 is None else y1
    cushion(f"{name}_{mat}", x0, x1, y0, y1, z0, z1, mat)
    box(f"{name}_zip_black_rubber", x0 + 0.015, x1 - 0.015, y1 - 0.004, y1 + 0.002, z1 - 0.035, z1 - 0.028, "black_rubber", 0)
    cx = (x0 + x1) / 2
    box(f"{name}_handle_nomex_webbing", cx - 0.07, cx + 0.07, y1, y1 + 0.012, (z0 + z1) / 2 - 0.012, (z0 + z1) / 2 + 0.012, "nomex_webbing", 0.003)
    plate(name, x0 + 0.06, y1 + 0.002, z0 + 0.05, 0.06, 0.035)


def bin_(name, x0, x1, z0, z1):
    """A rigid grey stowage bin with a finger pull."""
    box(f"{name}_panel_cool", x0, x1, D0 + 0.06, D1 - 0.085, z0, z1, "panel_cool", 0.01)
    box(f"{name}_pull_deep_graphite", (x0 + x1) / 2 - 0.05, (x0 + x1) / 2 + 0.05, D1 - 0.086, D1 - 0.08, z1 - 0.05, z1 - 0.03, "deep_graphite", 0.004)


def door(prefix, x0, x1, hinge_left=True):
    """A hinged door: a warm painted skin on a graphite edge, a rubber gasket,
    panel seams, a low vent, a vertical orange latch handle on the free edge,
    a blank ID plate and two status lights. Every part starts with prefix."""
    y = D1 - 0.01
    z0, z1 = 0.135, H - 0.115
    box(f"{prefix}_edge_frame_graphite", x0, x1, y - 0.004, y + 0.024, z0, z1, "frame_graphite", 0.01)
    box(f"{prefix}_skin_panel_warm", x0 + 0.012, x1 - 0.012, y + 0.02, y + 0.034, z0 + 0.012, z1 - 0.012, "panel_warm", 0.008)
    gasket(f"{prefix}_gasket_black_rubber", x0 + 0.002, x1 - 0.002, z0 + 0.002, z1 - 0.002, y + 0.024, w=0.006)
    seam_grid(f"{prefix}_seams_deep_graphite", x0 + 0.04, x1 - 0.04, 0.42, 1.22, y + 0.034, 1, 2)
    # An inspection window up top, so you can see what's on the shelves.
    wx0, wx1 = x0 + 0.09, x1 - 0.09
    join(f"{prefix}_window_frame_frame_graphite", [
        box("w", wx0 - 0.02, wx1 + 0.02, y + 0.03, y + 0.042, 1.3, 1.32, "frame_graphite", 0.004),
        box("w", wx0 - 0.02, wx1 + 0.02, y + 0.03, y + 0.042, 1.6, 1.62, "frame_graphite", 0.004),
        box("w", wx0 - 0.02, wx0, y + 0.03, y + 0.042, 1.3, 1.62, "frame_graphite", 0.004),
        box("w", wx1, wx1 + 0.02, y + 0.03, y + 0.042, 1.3, 1.62, "frame_graphite", 0.004)])
    box(f"{prefix}_window_dark_glass", wx0, wx1, y + 0.032, y + 0.038, 1.32, 1.6, "dark_glass", 0)
    box(f"{prefix}_kick_satin_alloy", x0 + 0.02, x1 - 0.02, y + 0.034, y + 0.038, z0 + 0.015, z0 + 0.05, "satin_alloy", 0.002)
    vent(f"{prefix}_vent_dark_alloy", x0 + 0.08, x1 - 0.08, 0.2, 0.34, y + 0.032, slats=5)
    free = x1 - 0.06 if hinge_left else x0 + 0.06
    hx = free
    parts = [rod("h", (hx, y + 0.08, 0.92), (hx, y + 0.08, 1.28), 0.013, "accent_orange", verts=16)]
    parts += [rod("s", (hx, y + 0.034, zz), (hx, y + 0.085, zz), 0.009, "accent_orange", verts=12) for zz in (0.95, 1.25)]
    join(f"{prefix}_latch_accent_orange", parts)
    box(f"{prefix}_latch_plate_dark_alloy", hx - 0.022, hx + 0.022, y + 0.034, y + 0.04, 0.88, 1.32, "dark_alloy", 0.004)
    hinge_x = x0 + 0.012 if hinge_left else x1 - 0.012
    join(f"{prefix}_hinges_dark_alloy",
         [cyl("k", (hinge_x, y + 0.03, zz), 0.012, 0.09, "dark_alloy", axis="z", verts=16) for zz in (0.35, 1.0, 1.65)])
    px = x0 + 0.13 if hinge_left else x1 - 0.13
    plate(prefix, px, y + 0.034, 1.71, 0.13, 0.05)
    status_leds(f"{prefix}_status", free - 0.011 if hinge_left else free - 0.011, y + 0.034, 1.42, colours=("led_green", "led_green"))


# ---------- the suit locker ----------

def suit_locker():
    """The General Module's locker: one tall door, three shelves of stowage
    bags and bins, a hook bar for gloves and a helmet liner up top."""
    X0, X1 = -0.46, 0.46
    carcass(X0, X1)
    ix0, ix1 = X0 + 0.05, X1 - 0.05
    for k, z in enumerate((0.62, 1.12, 1.56)):
        shelf(f"Shelf_{k}", ix0, ix1, z)
    # Bottom bay: two bins.
    bin_("Bin_0", ix0 + 0.02, -0.01, 0.13, 0.42)
    bin_("Bin_1", 0.01, ix1 - 0.02, 0.13, 0.36)
    # Shelf 0: two bags side by side.
    bag("Bag_0", ix0 + 0.02, -0.01, 0.625, 0.98)
    bag("Bag_1", 0.01, ix1 - 0.02, 0.625, 0.9, mat="fabric_slate")
    # Shelf 1: one wide bag and a small bin.
    bag("Bag_2", ix0 + 0.02, 0.12, 1.125, 1.42)
    bin_("Bin_2", 0.15, ix1 - 0.02, 1.125, 1.3)
    # Top: a hook bar with a pair of gloves and a coiled tether.
    rod("hook_bar_satin_alloy", (ix0 + 0.02, D0 + 0.12, H - 0.2), (ix1 - 0.02, D0 + 0.12, H - 0.2), 0.01, "satin_alloy")
    for gx, n in ((-0.2, 0), (-0.06, 1)):
        rod(f"Hook_{n}_dark_alloy", (gx, D0 + 0.12, H - 0.2), (gx, D0 + 0.17, H - 0.24), 0.005, "dark_alloy", verts=10)
        cushion(f"Glove_{n}_nomex_fabric", gx - 0.05, gx + 0.05, D0 + 0.13, D0 + 0.2, H - 0.42, H - 0.24, "nomex_fabric")
        box(f"Glove_{n}_cuff_frame_graphite", gx - 0.052, gx + 0.052, D0 + 0.128, D0 + 0.202, H - 0.27, H - 0.24, "frame_graphite", 0.008)
    torus("Tether_coil_black_rubber", (0.2, D0 + 0.12, H - 0.33), 0.09, 0.012, "black_rubber", axis="y")
    box("Tether_clip_accent_orange", 0.18, 0.22, D0 + 0.1, D0 + 0.14, H - 0.25, H - 0.215, "accent_orange", 0.004)
    door("Locker_Door", X0 + 0.05, X1 - 0.05, hinge_left=True)


# ---------- the stores locker ----------

def stores_locker():
    """A Storage room's locker: twice as wide, two doors, deep shelves of
    bins and bags and a pull-out drawer along the bottom."""
    X0, X1 = -0.94, 0.94
    carcass(X0, X1)
    ix0, ix1 = X0 + 0.05, X1 - 0.05
    # A centre post between the doors, full height.
    box("centre_post_frame_graphite", -0.025, 0.025, D0 + 0.03, D1 - 0.01, 0.07, H - 0.06, "frame_graphite", 0.006)
    for k, z in enumerate((0.5, 0.98, 1.46)):
        shelf(f"Shelf_{k}_l", ix0, -0.03, z)
        shelf(f"Shelf_{k}_r", 0.03, ix1, z)
    # Bottom drawer across the width (its face sits inside the door line).
    box("Drawer_body_frame_graphite", ix0 + 0.02, ix1 - 0.02, D0 + 0.05, D1 - 0.09, 0.13, 0.44, "frame_graphite", 0.006)
    for side, a, b in (("l", ix0 + 0.03, -0.035), ("r", 0.035, ix1 - 0.03)):
        box(f"Drawer_{side}_face_panel_cool", a, b, D1 - 0.095, D1 - 0.08, 0.15, 0.42, "panel_cool", 0.008)
        handle(f"Drawer_{side}_handle_satin_alloy", (a + b) / 2 - 0.12, (a + b) / 2 + 0.12, 0.37, D1 - 0.08, mat="satin_alloy")
    # Left bay: bins below, bags above.
    bin_("Bin_l0", ix0 + 0.02, -0.46, 0.505, 0.72)
    bin_("Bin_l1", -0.44, -0.05, 0.505, 0.68)
    bag("Bag_l0", ix0 + 0.02, -0.05, 0.985, 1.36)
    bag("Bag_l1", ix0 + 0.02, -0.4, 1.465, 1.74, mat="fabric_slate")
    # Right bay: a long bag, bins, a rolled liner.
    bag("Bag_r0", 0.05, ix1 - 0.02, 0.505, 0.86, mat="fabric_slate")
    bin_("Bin_r0", 0.05, 0.44, 0.985, 1.2)
    bin_("Bin_r1", 0.46, ix1 - 0.02, 0.985, 1.26)
    cyl("Roll_r_nomex_fabric", (0.45, 0.0, 1.55), 0.075, 0.7, "nomex_fabric", axis="x", verts=28, bevel=0.01)
    for xx in (0.25, 0.65):
        box(f"Roll_r_strap_{'a' if xx < .5 else 'b'}_nomex_webbing", xx - 0.015, xx + 0.015, -0.08, 0.08, 1.47, 1.63, "nomex_webbing", 0.004)
    door("Locker_Door_L", X0 + 0.05, -0.028, hinge_left=True)
    door("Locker_Door_R", 0.028, X1 - 0.05, hinge_left=False)


MODELS = [
    ("suit_locker", suit_locker, "floor"),
    ("stores_locker", stores_locker, "floor"),
]

if FAST:
    def bake_model(item_id, out_dir, size=0):
        # LOCKER_OPEN=1 swings the doors open for a look inside (preview only).
        if os.environ.get("LOCKER_OPEN", "") != "1": return
        for obj in PARTS:
            if not obj.name.startswith("Locker_Door"): continue
            right = obj.name.startswith("Locker_Door_R")
            pivot_x = 0.906 if right else (-0.406 if item_id == "suit_locker" else -0.886)
            ang = math.radians(-100 if right else 100)
            m = (Matrix.Translation((pivot_x, D1, 0)) @ Matrix.Rotation(ang, 4, "Z") @ Matrix.Translation((-pivot_x, -D1, 0)))
            obj.matrix_world = m @ obj.matrix_world
run()
