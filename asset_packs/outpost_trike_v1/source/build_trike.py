"""Blender (5.x) build script: loop slice 4 (docs/subnautica-loop-gap.md, 5 Dec 2026).

Run:  blender --background --python build_trike.py -- <out_dir> [id ...]
      set LOOP_FAST=1 to skip the texture bake (quick look previews).

  cargo_trike   the first vehicle you build at the Garage's bench: an open
                electric trike, one steered wheel in front, two behind under
                a cargo rack. Open frame, a suit seat, handlebars, a battery
                box under the seat, a small solar panel on the rack's lid,
                headlamp, footboards. No lettering.

Field-model conventions (scripts/crew_rover.gd _fit_field_model): the game
turns the model half round, so its front is -Y here (+Z in glTF).
  Wheel_FC, Wheel_RL, Wheel_RR  the wheels, origins at their hubs (they spin)
  Steer_FC                      the front fork, origin on the steering axis;
                                Wheel_FC hangs from it (it steers)
  Steering_Yoke                 the handlebars (they turn)
  Board_Left, Board_Right       the footboards (you climb on over one)
  Cargo_Rack                    the rack behind the seat (scripts/locker.gd trike_rack)
Built with the HQ kit (asset_packs/mars_hq_v1/source/hq_kit.py).
"""
import os
import sys

_HERE = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(_HERE, "..", "..", "mars_hq_v1", "source", "hq_kit.py"), encoding="utf-8").read())

FAST = os.environ.get("LOOP_FAST", "") == "1"

WR = 0.42            # wheel radius (crew_rover.gd SPECS trike wheel_r)
FRONT_Y = -0.95      # front hub (front is -Y)
REAR_Y = 0.95        # rear axle
TRACK = 0.8          # rear wheels' half track
SEAT_Z = 0.95


def pivot(obj, point):
    """The kit's transform_apply moves every origin to the world's: put this
    part's origin back where the game turns it (a hub, a steering axis)."""
    from mathutils import Matrix
    obj.data.transform(Matrix.Translation(-Vector(point)))
    obj.location = point
    bpy.context.view_layer.update()
    return obj


def _parent(child, parent):
    bpy.context.view_layer.update()
    child.parent = parent
    child.matrix_parent_inverse = parent.matrix_world.inverted()


def wheel(name, x, y, width):
    """A fat balloon tyre on a graphite rim with a satin hub; origin at the hub."""
    tyre = pivot(cyl(name, (x, y, WR), WR, width, "black_rubber", axis="x", verts=40, bevel=0.05, segments=4), (x, y, WR))
    rim = cyl(f"{name}_rim_frame_graphite", (x, y, WR), WR * .62, width + .01, "frame_graphite", axis="x", verts=32, bevel=.01)
    hub = cyl(f"{name}_hub_satin_alloy", (x, y, WR), WR * .22, width + .05, "satin_alloy", axis="x", verts=24, bevel=.008)
    for i in range(5):
        a = math.tau * i / 5
        bolt = cyl(f"{name}_bolt{i}_dark_alloy", (x + (width + .05) / 2 * (1 if x >= 0 else -1), y + math.cos(a) * WR * .14, WR + math.sin(a) * WR * .14), .012, .02, "dark_alloy", axis="x", verts=10)
        _parent(bolt, tyre)
    _parent(rim, tyre)
    _parent(hub, tyre)
    return tyre


def cargo_trike():
    # --- the frame: a graphite spine from the head tube back to the rear axle ---
    head = (0, FRONT_Y + .22, 1.02)
    rod("Spine_frame_graphite", head, (0, .1, .5), .04, "frame_graphite")
    rod("Spine_rear_frame_graphite", (0, .1, .5), (0, REAR_Y - .1, .58), .04, "frame_graphite")
    rod("Down_tube_frame_graphite", (0, FRONT_Y + .26, .9), (0, -.2, .3), .035, "frame_graphite")
    rod("Seat_post_frame_graphite", (0, -.05, .3), (0, .12, SEAT_Z - .05), .035, "frame_graphite")
    cyl("Head_tube_dark_alloy", head, .055, .26, "dark_alloy", verts=24, bevel=.01)
    # The rear axle beam and swing arms to each wheel.
    cyl("Axle_beam_dark_alloy", (0, REAR_Y, WR), .045, TRACK * 2 - .26, "dark_alloy", axis="x", verts=20, bevel=.01)
    for s in (-1, 1):
        side = "l" if s < 0 else "r"
        rod(f"Arm_{side}_frame_graphite", (s * .12, .2, .32), (s * (TRACK - .2), REAR_Y, WR), .03, "frame_graphite")
        box(f"Motor_{side}_satin_alloy", s * (TRACK - .26) - .07, s * (TRACK - .26) + .07, REAR_Y - .09, REAR_Y + .09, WR - .09, WR + .09, "satin_alloy", .02)
        cyl(f"Motor_cap_{side}_accent_orange", (s * (TRACK - .19), REAR_Y, WR), .05, .03, "accent_orange", axis="x", verts=20)
        # Fenders over the rear wheels.
        box(f"Fender_{side}_shell_white", s * TRACK - .15, s * TRACK + .15, REAR_Y - .48, REAR_Y + .4, WR * 2 + .06, WR * 2 + .09, "shell_white", .02)
        rod(f"Fender_stay_{side}_dark_alloy", (s * TRACK, REAR_Y - .3, WR * 2 + .06), (s * (TRACK - .2), REAR_Y - .1, WR + .05), .012, "dark_alloy")
    # --- the battery box under the seat ---
    box("Battery_shell_white", -.2, .2, -.22, .3, .28, .66, "shell_white", .03)
    seam_grid("Battery_seams_deep_graphite", -.19, .19, .3, .64, -.221, 2, 1)
    box("Battery_band_accent_orange", -.205, .205, -.225, .305, .56, .59, "accent_orange", .005)
    status_leds("Battery_leds", .1, -.223, .4)
    cable("Battery_cable_black_rubber", [(.15, .3, .4), (.25, .55, .42), (TRACK - .3, REAR_Y - .05, WR)], radius=.012)
    cable("Battery_cable_l_black_rubber", [(-.15, .3, .4), (-.25, .55, .42), (-(TRACK - .3), REAR_Y - .05, WR)], radius=.012)
    # --- the seat: a suit seat, wide and shallow, with a low back ---
    box("Seat_pan_nomex_fabric", -.24, .24, -.08, .32, SEAT_Z - .06, SEAT_Z + .04, "nomex_fabric", .04)
    box("Seat_base_frame_graphite", -.22, .22, -.06, .3, SEAT_Z - .1, SEAT_Z - .05, "frame_graphite", .01)
    box("Seat_back_nomex_fabric", -.22, .22, .3, .38, SEAT_Z + .02, SEAT_Z + .32, "nomex_fabric", .03)
    rod("Seat_belt_l_nomex_webbing", (-.18, .34, SEAT_Z + .3), (-.2, .0, SEAT_Z + .05), .008, "nomex_webbing")
    rod("Seat_belt_r_nomex_webbing", (.18, .34, SEAT_Z + .3), (.2, .0, SEAT_Z + .05), .008, "nomex_webbing")
    # --- footboards either side (you climb on over one) ---
    for s, nm in ((-1, "Board_Left"), (1, "Board_Right")):
        board = box(nm, s * .2 - .14, s * .2 + .14, -.55, -.05, .26, .29, "dark_alloy", .01)
        board.name = nm
        pivot(board, (s * .2, -.3, .275))
        for i in range(4):
            grip = box(f"{nm}_grip{i}_black_rubber", s * .2 - .12, s * .2 + .12, -.52 + i * .12, -.47 + i * .12, .29, .3, "black_rubber", .003)
            _parent(grip, board)
        rod(f"{nm}_strut_frame_graphite", (s * .08, -.3, .3), (0, -.3, .42), .02, "frame_graphite")
    # --- the front: a fork on the steering axis, the wheel on it ---
    fork = box("Steer_FC", -.02, .02, head[1] - .02, head[1] + .02, head[2] - .16, head[2] - .12, "dark_alloy", .005)
    fork.name = "Steer_FC"
    pivot(fork, head)
    for s in (-1, 1):
        leg = rod(f"Fork_leg_{'l' if s < 0 else 'r'}_satin_alloy", (s * .13, head[1] - .02, head[2] - .14), (s * .13, FRONT_Y, WR), .025, "satin_alloy")
        _parent(leg, fork)
    crown = box("Fork_crown_frame_graphite", -.16, .16, head[1] - .06, head[1] + .03, head[2] - .17, head[2] - .11, "frame_graphite", .01)
    _parent(crown, fork)
    fender = box("Front_fender_shell_white", -.13, .13, FRONT_Y - .4, FRONT_Y + .3, WR * 2 + .04, WR * 2 + .07, "shell_white", .02)
    _parent(fender, fork)
    front = wheel("Wheel_FC", 0, FRONT_Y, .22)
    _parent(front, fork)
    lamp = cyl("Headlamp_shell_white", (0, head[1] - .12, head[2] + .02), .07, .12, "shell_white", axis="y", verts=24, bevel=.01)
    glass = cyl("Headlamp_glass_led_warm", (0, head[1] - .185, head[2] + .02), .055, .012, "led_warm", axis="y", verts=24)
    _parent(lamp, fork)
    _parent(glass, fork)
    # --- the handlebars (Steering_Yoke turns) ---
    bars_z = head[2] + .2
    yoke = cyl("Steering_Yoke", (0, head[1] + .06, bars_z), .025, .7, "frame_graphite", axis="x", verts=16)
    yoke.name = "Steering_Yoke"
    pivot(yoke, (0, head[1] + .06, bars_z))
    stem = rod("Bars_stem_dark_alloy", (0, head[1], head[2] + .12), (0, head[1] + .06, bars_z), .025, "dark_alloy")
    _parent(stem, yoke)
    for s in (-1, 1):
        grip = cyl(f"Bars_grip_{'l' if s < 0 else 'r'}_black_rubber", (s * .31, head[1] + .06, bars_z), .032, .14, "black_rubber", axis="x", verts=16, bevel=.008)
        _parent(grip, yoke)
    pod = box("Bars_pod_frame_graphite", -.08, .08, head[1] + .0, head[1] + .07, bars_z + .02, bars_z + .08, "frame_graphite", .01)
    _parent(pod, yoke)
    screen = box("Bars_pod_glass_dark_glass", -.065, .065, head[1] - .002, head[1] + .01, bars_z + .03, bars_z + .07, "dark_glass", .003)
    _parent(screen, yoke)
    # --- the cargo rack over the rear wheels ---
    rack = box("Cargo_Rack", -.6, .6, .4, 1.35, .9, .93, "frame_graphite", .01)
    rack.name = "Cargo_Rack"
    for x in (-.6, .6):
        for y in (.4, 1.35):
            rod(f"Rack_post_{x:+.1f}_{y:.2f}_dark_alloy", (x, y, .93), (x * .85, min(y, REAR_Y + .2), .55), .02, "dark_alloy")
            rod(f"Rack_rail_post_{x:+.1f}_{y:.2f}_satin_alloy", (x, y, .93), (x, y, 1.18), .016, "satin_alloy")
    for y in (.4, 1.35):
        rod(f"Rack_rail_x_{y:.2f}_satin_alloy", (-.6, y, 1.18), (.6, y, 1.18), .016, "satin_alloy")
    for x in (-.6, .6):
        rod(f"Rack_rail_y_{x:+.1f}_satin_alloy", (x, .4, 1.18), (x, 1.35, 1.18), .016, "satin_alloy")
    for i in range(5):
        y = .5 + i * .2
        box(f"Rack_slat{i}_dark_alloy", -.58, .58, y - .03, y + .03, .93, .945, "dark_alloy", .004)
    # A strapped crate on the rack and its webbing.
    box("Rack_crate_panel_warm", -.35, .25, .6, 1.1, .945, 1.25, "panel_warm", .02)
    box("Rack_crate_band_accent_orange", -.355, .255, .6, 1.1, 1.08, 1.11, "accent_orange", .003)
    for y in (.7, 1.0):
        box(f"Rack_strap_{y:.1f}_nomex_webbing", -.62, .62, y - .02, y + .02, 1.25, 1.26, "nomex_webbing", .002)
    # A small solar panel behind the crate.
    box("Solar_frame_frame_graphite", .28, .58, .45, 1.3, .945, .965, "frame_graphite", .005)
    box("Solar_cells_dark_glass", .3, .56, .47, 1.28, .965, .97, "dark_glass", .002)
    # Rear lamps.
    for s in (-1, 1):
        box(f"Tail_{'l' if s < 0 else 'r'}_led_red", s * .55 - .05, s * .55 + .05, 1.35, 1.37, .86, .9, "led_red", .004)
    # --- the rear wheels ---
    for s, nm in ((-1, "Wheel_RL"), (1, "Wheel_RR")):
        wheel(nm, s * TRACK, REAR_Y, .26)


HW, HD, EAVE, RIDGE = 4.2, 5.2, 4.0, 4.9   # hangar half width, half depth, eaves, ridge (m)


def yard_hangar():
    """The Vehicle Yard's hangar (loop slice 4): an open-fronted shed of
    white ribbed cladding on graphite portal frames, a shallow gable roof,
    a slab floor. Inside: a charger post with its lead, a workbench and a
    tool board, light strips. Front open at +Y (-Z in glTF). No lettering."""
    # The slab, and a darker apron at the open front.
    box("Slab_panel_cool", -HW - .2, HW + .2, -HD - .2, HD + .2, -.15, 0, "panel_cool", .02)
    box("Apron_frame_graphite", -HW, HW, HD, HD + 1.2, -.12, .01, "frame_graphite", .01)
    # Portal frames: columns, rafters to the ridge, knee braces.
    for i, y in enumerate((-HD, -HD / 3, HD / 3, HD)):
        for s in (-1, 1):
            box(f"Column_{i}_{s:+d}_frame_graphite", s * HW - .12, s * HW + .12, y - .12, y + .12, 0, EAVE, "frame_graphite", .01)
            rod(f"Rafter_{i}_{s:+d}_frame_graphite", (s * HW, y, EAVE), (0, y, RIDGE), .1, "frame_graphite")
            rod(f"Knee_{i}_{s:+d}_dark_alloy", (s * HW, y, EAVE - .8), (s * (HW - .9), y, EAVE + .2), .04, "dark_alloy")
        box(f"Frame_band_{i}_accent_orange", -HW - .13, -HW + .13, y - .13, y + .13, 1.0, 1.15, "accent_orange", .004)
    # Side and back cladding: white panels with standing ribs.
    for s in (-1, 1):
        box(f"Wall_{s:+d}_shell_white", s * HW - .04, s * HW + .04, -HD, HD, .1, EAVE, "shell_white", .01)
        for k in range(17):
            y = -HD + .3 + k * (2 * HD - .6) / 16
            box(f"Wall_rib_{s:+d}_{k:02d}_white_painted", s * (HW + .04) - .02, s * (HW + .04) + .02, y - .03, y + .03, .1, EAVE, "white_painted", .004)
        box(f"Wall_base_{s:+d}_deep_graphite", s * HW - .07, s * HW + .07, -HD, HD, 0, .35, "deep_graphite", .01)
    box("Back_wall_shell_white", -HW, HW, -HD - .04, -HD + .04, .1, EAVE, "shell_white", .01)
    for k in range(14):
        x = -HW + .3 + k * (2 * HW - .6) / 13
        box(f"Back_rib_{k:02d}_white_painted", x - .03, x + .03, -HD - .08, -HD - .04, .1, EAVE, "white_painted", .004)
    # Gable infill at the back, under the rafters.
    for s in (-1, 1):
        for k in range(6):
            x0 = s * HW * k / 6
            x1 = s * HW * (k + 1) / 6
            top = EAVE + (RIDGE - EAVE) * (1 - max(abs(x0), abs(x1)) / HW)
            box(f"Gable_{s:+d}_{k}_shell_white", min(x0, x1), max(x0, x1), -HD - .04, -HD + .04, EAVE - .02, top, "shell_white", .004)
    # The roof: two pitched sheets with ribs, a ridge cap.
    pitch = math.atan2(RIDGE - EAVE, HW)
    half = math.hypot(HW, RIDGE - EAVE) + .35
    for s in (-1, 1):
        sheet = box(f"Roof_{s:+d}_shell_white", -half / 2, half / 2, -HD - .35, HD + .35, -.04, .04, "shell_white", .01)
        sheet.rotation_euler = (0, s * pitch, 0)
        sheet.location = (s * (HW / 2 + .15), 0, (EAVE + RIDGE) / 2 + .1)
        for k in range(9):
            y = -HD + k * (2 * HD) / 8
            rib = rod(f"Roof_rib_{s:+d}_{k}_white_painted", (s * (HW + .3), y, EAVE - .02 + .1), (0, y, RIDGE + .1), .03, "white_painted")
    box("Ridge_cap_frame_graphite", -.2, .2, -HD - .35, HD + .35, RIDGE + .05, RIDGE + .16, "frame_graphite", .02)
    # A door rail over the open front (its roller door long gone up).
    box("Door_head_frame_graphite", -HW, HW, HD - .15, HD + .15, EAVE - .45, EAVE, "frame_graphite", .02)
    cyl("Door_roll_satin_alloy", (0, HD - .05, EAVE - .7), .22, 2 * HW - .3, "satin_alloy", axis="x", verts=24, bevel=.01)
    # Light strips under the rafters.
    for y in (-HD / 3, HD / 3):
        box(f"Light_{y:+.1f}_frame_graphite", -.06, .06, y - 2.0, y + 2.0, EAVE + .35, EAVE + .43, "frame_graphite", .01)
        box(f"Light_{y:+.1f}_led_warm", -.045, .045, y - 1.95, y + 1.95, EAVE + .33, EAVE + .35, "led_warm", .002)
    # The charger post by the right wall, its lead coiled on a hook.
    cx, cy = HW - .55, -1.2
    box("Charger_body_shell_white", cx - .25, cx + .25, cy - .2, cy + .2, 0, 1.5, "shell_white", .03)
    box("Charger_band_accent_orange", cx - .255, cx + .255, cy - .205, cy + .205, 1.25, 1.32, "accent_orange", .004)
    box("Charger_screen_dark_glass", cx - .26, cx - .25, cy - .12, cy + .12, .95, 1.15, "dark_glass", .003)
    status_leds("Charger_leds", cx - .262, cy + .15, 1.2)
    torus("Charger_lead_black_rubber", (cx - .3, cy, .8), .16, .025, "black_rubber", axis="x")
    cable("Charger_feed_black_rubber", [(cx + .1, cy - .2, 1.4), (cx + .1, cy - .5, EAVE - .2), (HW - .1, cy - .5, EAVE - .2)], radius=.02)
    # The workbench and a tool board along the back wall.
    box("Bench_top_satin_steel", -HW + .3, -HW + 2.6, -HD + .15, -HD + .85, .88, .93, "satin_steel", .01)
    box("Bench_body_frame_graphite", -HW + .35, -HW + 2.55, -HD + .2, -HD + .8, .1, .88, "frame_graphite", .02)
    for k in range(3):
        box(f"Bench_drawer_{k}_panel_warm", -HW + .4 + k * .72, -HW + 1.06 + k * .72, -HD + .79, -HD + .82, .5, .82, "panel_warm", .01)
    box("Toolboard_panel_cool", -HW + .3, -HW + 2.6, -HD + .05, -HD + .1, 1.2, 2.2, "panel_cool", .01)
    for k in range(6):
        rod(f"Tool_{k}_dark_alloy", (-HW + .5 + k * .35, -HD + .13, 1.95), (-HW + .5 + k * .35, -HD + .13, 1.55 - (k % 3) * .1), .015, "dark_alloy")
    # A wheel and a crate left on the floor.
    cyl("Spare_wheel_black_rubber", (-HW + .8, -HD + 1.6, .22), .5, .3, "black_rubber", axis="z", verts=32, bevel=.04)
    box("Floor_crate_panel_warm", -HW + 1.6, -HW + 2.4, -HD + 1.2, -HD + 1.9, 0, .6, "panel_warm", .03)
    # Painted bay lines on the slab.
    for s in (-1, 1):
        box(f"Bay_line_{s:+d}_accent_orange", s * 1.55 - .05, s * 1.55 + .05, -HD + 1.0, HD - .3, 0, .006, "accent_orange", .001)


MODELS = [
    ("cargo_trike", cargo_trike, "floor"),
    ("yard_hangar", yard_hangar, "floor"),
]

if FAST:
    def bake_model(item_id, out_dir, size=0):
        pass
run()
