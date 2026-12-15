extends Node3D

## Rope routes (docs/archive/design-notes/pit-prototype.md §4).
## - The field hammer in hand, aim at the ground near an edge: a tap of E
##   tests the rock. It rings on solid rock (an anchor holds) and thuds on
##   loose (no). Hold E on rock that rang to set an anchor. The preview shows
##   only the geometry: within 1.5 m of the edge, and the rope reaches the
##   next standing place below.
## - A line kit is one 40 m rope and 2 anchors (the Print Shop makes them).
##   One anchor holds you; a second one by it makes the route rescue-rated.
## - Clip on at the top or the foot (E) and hold W to go down, S to go up.
##   You step off at the ends.
## - A rigged route stays for good, on the map and in the save. GAR-Y winches
##   along it when you order him somewhere it leads (companion_rover.gd).
## Site metres. Group "rope_routes".

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const PIT_WALLS := preload("res://scripts/pit_walls.gd")   # the ground with the pit's rock faces and lips in
const MHPalette := preload("res://scripts/mh_palette.gd")
const FIELD_KIT := preload("res://scripts/field_kit.gd")
const ROPE_SIM := preload("res://scripts/rope_sim.gd")   # the rope as a real rope (§13)
const MHItems := preload("res://scripts/items.gd")
const MHPack := preload("res://scripts/pack.gd")
const ROPE_M := 40.0
const EDGE_REACH := 1.5       # an anchor goes within this of the edge
const REACH := 3.0            # how far you can strike with the hammer
const TAP := .3               # shorter than this is a tap of E
const SET_SECONDS := 1.4      # holding E to drive a bolt
const CLIMB := .9             # m/s on the rope
const CLIP_FIRST := 1.8       # seconds clipping in, the first time
const CLIP_AGAIN := .7
const DRAPE_STEP := .5        # metres between ground samples under the rope
const LIE := .08              # the rope sits this far proud of the ground
const FACE := .5              # and this far off the ground on a wall: the rock face stands in front of it
const PAIR_M := 2.5           # a second anchor this close to a route's joins it
# Hanging on it (§13): guided along the rope, but a weight that swings.
const GRAVITY := 3.71
const HANG_STEEP := .82       # a stretch of rope steeper than about 55°: you hang from it
const PUSH_OFF := 2.4         # m/s off the wall with Space
const RUN_ACCEL := 2.8        # m/s² sideways across a wall with A/D
const SWING_DAMP := .35       # per second
const BODY_ABOVE := .95       # your middle above where you'd stand

class RopeEnd extends StaticBody3D:
	var routes: Node
	var id := ""
	var top := true
	func interact(_actor: Node = null) -> bool:
		if not routes.can_clip(id): return false
		routes.clip_on(id, top)   # a coroutine (the clip-on move): started, not waited on
		return true
	func interaction_prompt() -> Dictionary:
		return {"label": routes.end_label(id, top), "primary": "Clip on"}

var world: Node
var routes: Array = []        # {id, top, edge, bottom (Vector3), anchors, gary}
var ropes := 0                # what's in your line kits
var anchors := 0
var rung := {}                # "x,z" (1 m cells) -> "solid" / "loose": what the hammer told you
var clipped_before := false
var _down := 0.0              # how long E has been held
var _was_down := false
var _on := {}                 # the route you're on
var _path := PackedVector3Array()
var _s := 0.0
var _total := 0.0
var _busy := false
var _ghost: Node3D
var _views := {}              # id -> Node3D
var _paths := {}              # id -> the rope as it lies (path_of)
var _sims := {}               # id -> scripts/rope_sim.gd, the rope you see
var _body := Vector3.ZERO     # you, hanging: where and how fast
var _vel := Vector3.ZERO
var _jump_was := false
var hanging := false          # on a wall, swinging free of the guided line
## 6 Dec: the line launcher (made at the equipment bench) fires an anchor up
## a face, so you can rope from below. Saved.
var launcher := false
const LAUNCH_M := 35.0

func setup(target_world: Node, saved: Dictionary) -> void:
	world = target_world
	name = "RopeRoutes"
	add_to_group("rope_routes")
	ropes = int(saved.get("ropes", 0))
	anchors = int(saved.get("anchors", 0))
	rung = (saved.get("rung", {}) as Dictionary).duplicate()
	clipped_before = bool(saved.get("clipped_before", false))
	launcher = bool(saved.get("launcher", false))
	for r in saved.get("routes", []):
		routes.append({"id": str(r.id), "top": _v(r.top), "edge": _v(r.edge), "bottom": _v(r.bottom), "anchors": int(r.anchors), "gary": bool(r.get("gary", true))})

func export_state() -> Dictionary:
	var list: Array = []
	for r in routes: list.append({"id": r.id, "top": _a(r.top), "edge": _a(r.edge), "bottom": _a(r.bottom), "anchors": r.anchors, "gary": r.gary})
	return {"routes": list, "ropes": ropes, "anchors": anchors, "rung": rung, "clipped_before": clipped_before, "launcher": launcher}

static func _v(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))

static func _a(v: Vector3) -> Array:
	return [v.x, v.y, v.z]

func _ready() -> void:
	for r in routes: _show(r)

## A line kit from the Print Shop: one rope and two anchors.
func add_line_kit(count := 1) -> void:
	ropes += count
	anchors += 2 * count

## 6 Dec: line kits are made at the equipment bench and ride in the pack
## (item "line_kit"); one is unpacked onto your belt when you need it.
func unpack_kit() -> bool:
	if not MHItems.carried.has("line_kit"): return false
	MHItems.carried.erase("line_kit")
	MHPack.sync()
	add_line_kit()
	return true

func packed_kits() -> int:
	return MHItems.count("line_kit")

func kit_text() -> String:
	if ropes == 0 and anchors == 0 and packed_kits() == 0: return "No line kit."
	if ropes == 0 and anchors == 0: return "%d line kit%s in the pack." % [packed_kits(), "" if packed_kits() == 1 else "s"]
	return "Line kit: %d rope%s (40 m), %d anchor%s." % [ropes, "" if ropes == 1 else "s", anchors, "" if anchors == 1 else "s"]

func route(id: String) -> Dictionary:
	for r in routes:
		if str(r.id) == id: return r
	return {}

func rescue_rated(r: Dictionary) -> bool:
	return int(r.get("anchors", 0)) >= 2

# ---------- where you're aiming ----------

func _pit() -> Node:
	return get_tree().get_first_node_in_group("pit_site")

# ---------- 6 Dec: ropes anywhere there's rock ----------
# They began at the Collapse pit; now any edge: the deep's drops, the tube's
# skylights, the scarps, mesas and ice walls.

var _in_cave := {}            # the cave the rope being worked out is in ({}: open ground)
var _at_pit := false          # the last _inward was the pit's or a skylight's (sheer, built faces)
## Out on the land the heightmap rounds every rim off, so the edge is
## further from where you can stand than at the pit's built faces.
const LAND_REACH := 4.0

## The ground with the pit's faces in, or the floor of the cave in hand.
func _g(x: float, z: float) -> float:
	if not _in_cave.is_empty():
		var y := MHCaves.floor_in(_in_cave, x, z)
		if not is_nan(y): return y
	return PIT_WALLS.ground(x, z)

func _cave_of(r: Dictionary) -> Dictionary:
	var c := MHCaves.cave_at((r.top as Vector3) + Vector3.UP * .5)
	return c if not c.is_empty() else MHCaves.cave_at((r.bottom as Vector3) + Vector3.UP * .5)

## What the hammer finds: "solid" (it rings), "loose" (it thuds) or "" (no rock).
## 6 Dec playtest ("can't place my anchor on anything"): any rock holds now,
## the pit's walls, yardangs and gravel ridges too. Only dune sand won't.
func rock_here(at: Vector3) -> String:
	var pit := _pit()
	if pit != null and not str(pit.rock_at(Vector2(at.x, at.z), at.y)).is_empty(): return "solid"
	if not MHCaves.cave_at(at + Vector3.UP * .3).is_empty(): return "solid"   # a tube's basalt walls
	var zone := MHSiteTerrain.region_zone()
	if zone.is_empty() or not zone.has("centre"): return "solid"
	if str(MHSiteTerrain.RegionTerrain.geology(at.x + float(zone.centre[0]), at.z + float(zone.centre[1]))) == "dune_sand": return "loose"
	return "solid"   # bedrock, caprock, layered rock, ash, gravel and ice (ice screws hold)

## Downhill from a point: towards a hole's middle at the pit or a skylight,
## else the way the ground falls away most within 3 m.
func _inward(here: Vector2, h: float) -> Vector2:
	_at_pit = false
	var pit := _pit()
	if pit != null and _in_cave.is_empty() and not is_inf((pit.centre as Vector2).x):
		var hole: Dictionary = pit.hole_at(here)
		if not is_inf((hole.centre as Vector2).x) and float(hole.e) < 2.2:
			_at_pit = true
			return ((hole.centre as Vector2) - here).normalized()
	var best := Vector2.ZERO
	var most := 0.0
	for k in 24:
		var a := k * TAU / 24.0
		var dir := Vector2(cos(a), sin(a))
		var q := here + dir * 3.0
		var drop := h - _g(q.x, q.y)
		if drop > most:
			most = drop
			best = dir
	return best

func _player() -> Node3D:
	return world.get("player") as Node3D if world != null else null

## The ground you're aiming at with the hammer, within reach: a point or INF.
func _aim() -> Vector3:
	var player := _player()
	if player == null or not _rigging(): return Vector3.INF
	if bool(player.get_meta("driving", false)) or bool(player.get_meta("riding", false)) or player._any_build_mode_active(): return Vector3.INF
	if world.builder.is_inside(player.global_position): return Vector3.INF
	var tools := get_tree().get_first_node_in_group("sample_tools")
	if tools != null and not str(tools.call("prompt")).is_empty(): return Vector3.INF   # a rock to chip: that's E
	if world.explore_hud != null and world.explore_hud.call("_looked_at_interactable") != null: return Vector3.INF
	var camera := player.get_node_or_null("Head/Camera3D") as Camera3D
	if camera == null: return Vector3.INF
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position - camera.global_transform.basis.z * REACH)
	query.exclude = [player.get_rid()]
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty(): return Vector3.INF
	if rock_here(hit.position).is_empty(): return Vector3.INF
	return hit.position

## The line kit in your hand (key 6) or the hammer: either tests the rock and sets anchors.
func _rigging() -> bool:
	return FIELD_KIT.holding_in(world, "line") or FIELD_KIT.holding_in(world, "hammer")

func _holding_line() -> bool:
	return FIELD_KIT.holding_in(world, "line")

static func _cell(p: Vector3) -> String:
	return "%d,%d" % [roundi(p.x), roundi(p.z)]

## The rope from here: {ok, why, edge, bottom, drop, near (a route this would
## pair with)}. Only the geometry, never whether the rock holds.
func plan(at: Vector3) -> Dictionary:
	var out := {"ok": false, "why": "", "near": {}}
	for r in routes:
		if (r.top as Vector3).distance_to(at) < PAIR_M:
			out.near = r
			out.ok = int(r.anchors) < 2
			out.why = "" if out.ok else "This route already has two anchors"
			return out
	_in_cave = MHCaves.cave_at(at + Vector3.UP * .3)
	var here := Vector2(at.x, at.z)
	var h := _g(here.x, here.y)
	var inward := _inward(here, h)
	if inward == Vector2.ZERO:
		out.why = "No edge near enough"
		return out
	var back := here - inward * .6
	if h - _g(back.x, back.y) < -.45:
		out.why = "Too steep to stand and rig here"
		return out
	var reach := EDGE_REACH if _at_pit else LAND_REACH
	var edge := -1.0
	var s := 0.0
	while s < reach + 2.5:
		s += .25
		var q := here + inward * s
		var drop := h - _g(q.x, q.y)
		if drop > .4 * s + .25:
			edge = maxf(0.0, s - .25)
			break
	if edge < 0.0:
		out.why = "No edge near enough"
		return out
	if edge > reach:
		out.why = "Too far back from the edge (an anchor goes within %.1f m)" % reach
		return out
	var lip := here + inward * edge
	var lip_y := _g(lip.x, lip.y)
	# Down the wall to the first place you could stand.
	var foot := lip
	var last := lip_y
	s = 0.0
	var found := false
	while s < 24.0:   # the deep's drops run about 16 m out
		s += .5
		var q := lip + inward * s
		var y := _g(q.x, q.y)
		if s > 1.0 and absf(y - last) < .25:
			foot = q
			found = true
			break
		last = y
	var foot_y := _g(foot.x, foot.y)
	var drop_m := lip_y - foot_y
	if not found or drop_m < 2.0:
		out.why = "No drop to rope down here"
		return out
	if drop_m + edge + 1.0 > ROPE_M:
		out.why = "The rope won't reach (it's 40 m)"
		return out
	out.ok = true
	out.edge = Vector3(lip.x, lip_y, lip.y)
	out.bottom = Vector3(foot.x, foot_y, foot.y)
	out.drop = drop_m
	return out

# ---------- the line launcher (6 Dec) ----------

## Rock above you within the launcher's reach, line kit in hand: a point or INF.
func _aim_up() -> Vector3:
	if not launcher or not _holding_line(): return Vector3.INF
	var player := _player()
	if player == null or bool(player.get_meta("driving", false)) or world.builder.is_inside(player.global_position): return Vector3.INF
	var camera := player.get_node_or_null("Head/Camera3D") as Camera3D
	if camera == null: return Vector3.INF
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position - camera.global_transform.basis.z * LAUNCH_M)
	query.exclude = [player.get_rid()]
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or (hit.position as Vector3).y < player.global_position.y + 2.5: return Vector3.INF
	return hit.position

## Where a launched anchor would bite: the top of the face you hit, a little
## back from its lip, and the rope from there: plan()'s {ok, why, edge, bottom, drop, anchor}.
func launch_plan(hit: Vector3, from: Vector3) -> Dictionary:
	_in_cave = MHCaves.cave_at(hit + Vector3.UP * .3)
	var d := Vector2(hit.x - from.x, hit.z - from.z).normalized()
	var p := Vector2(hit.x, hit.z)
	var last := _g(p.x, p.y)
	var s := 0.0
	var top := Vector2.INF
	while s < 20.0:
		s += .5
		var q := p + d * s
		var y := _g(q.x, q.y)
		if y - last < .2 and y > from.y + 2.0:
			var on := q + d * 1.0
			if absf(_g(on.x, on.y) - y) < .4:
				top = q
				break
		last = y
	if is_inf(top.x): return {"ok": false, "why": "Can't find the top of that face from here"}
	var at := Vector3(top.x + d.x * .6, 0, top.y + d.y * .6)
	at.y = _g(at.x, at.z)
	if rock_here(at) != "solid": return {"ok": false, "why": "The top's loose ground: a dart won't bite there"}
	var out := plan(at)
	out["anchor"] = at
	if not out.has("edge"): return out
	# Fired from below, the rope falls to you: its foot is where you stand
	# (plan's foot is the first ledge down, which may be above you).
	_in_cave = MHCaves.cave_at(from + Vector3.UP * .3)
	var foot := Vector3(from.x, _g(from.x, from.z), from.z)
	var edge: Vector3 = out.edge
	var drop := edge.y - foot.y
	if drop < 2.0: return {"ok": false, "why": "No climb there"}
	if edge.distance_to(foot) + Vector2(at.x - edge.x, at.z - edge.z).length() + 1.0 > ROPE_M: return {"ok": false, "why": "Too high: the rope's 40 m"}
	out.ok = true
	out.why = ""
	out.bottom = foot
	out.drop = drop
	return out

func _launch(hit: Vector3) -> void:
	var player := _player()
	var p := launch_plan(hit, player.global_position)
	if not p.ok:
		_refuse(str(p.why))
		return
	if ropes < 1 or anchors < 1: unpack_kit()
	if ropes < 1 or anchors < 1:
		_refuse("The launcher takes a line kit a shot: none left.")
		return
	MHAudio.sfx_at("place", player, 2.0, .6)
	ropes -= 1
	anchors -= 1
	var r := {"id": "rope_%d" % (routes.size() + 1), "top": p.anchor, "edge": p.edge, "bottom": p.bottom, "anchors": 1, "gary": true}
	routes.append(r)
	_show(r)
	_mark(r)
	_note("Dart's in up top", "The anchor bit %.0f m up and the rope's dropped to you. Clip on at its foot (E) and hold W to climb." % float(p.drop))
	get_tree().call_group("rope_listeners", "route_added", r)

# ---------- E: tap to test, hold to set ----------

func prompt_text() -> String:
	if not _on.is_empty(): return "W: the way you're looking (up or down the rope) · S: back"
	if _busy: return ""
	var at := _aim()
	if at == Vector3.INF:
		var up := _aim_up()
		if up == Vector3.INF: return ""
		var lp := launch_plan(up, _player().global_position)
		return ("Launcher · hold to fire (%.0f m up)" % float(lp.drop)) if lp.ok else "Launcher · " + str(lp.why)
	var heard := str(rung.get(_cell(at), ""))
	# The hammer only tests; the line kit (key 6) sets anchors (28 Nov playtest).
	# 6 Dec playtest: no tapping first with the line kit: it reads the rock itself.
	if _holding_line(): heard = rock_here(at)
	if not _holding_line():
		if heard.is_empty(): return "Tap to test the rock"
		if heard == "loose": return "It thuds: loose rock. No anchor here"
		return "It rings: solid · the line kit (6) sets an anchor here"
	var p := plan(at)
	if heard.is_empty(): return "Tap to test the rock" + (" · hold to set an anchor" if p.ok else "")
	if heard == "loose": return "Sand: an anchor won't bite here. Find rock"
	if not p.ok: return "It rings: solid · " + str(p.why)
	if not (p.near as Dictionary).is_empty(): return "It rings · hold to add a second anchor (rescue-rated)"
	return "It rings: solid · hold to set an anchor (%.0f m down)" % float(p.drop)

func _process(delta: float) -> void:
	if world == null: return
	_load_gary()
	if not _on.is_empty():
		_climb(delta)
		return
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not get_tree().paused
	var down := captured and MHInput.held("tool") and not _busy
	var at := _aim() if down or _was_down else Vector3.INF
	if down and at == Vector3.INF and launcher:
		var up := _aim_up()
		if up != Vector3.INF:
			_down += delta
			if _down >= SET_SECONDS:
				_down = -INF
				_launch(up)
			_was_down = down
			return
	if down and at != Vector3.INF:
		_down += delta
		if not _holding_line(): _down = minf(_down, TAP * .5)   # the hammer: a tap, never an anchor
		if _down >= SET_SECONDS:
			_down = -INF   # once per hold
			_set_anchor(at)
	elif _was_down and not down:
		if _down > 0.0 and _down < TAP and at != Vector3.INF: _strike(at)
		_down = 0.0
	if not down: _down = 0.0
	_was_down = down
	_preview(_aim() if _holding_line() else Vector3.INF)

## The hammer on the rock: rings or thuds, with dust and a jolt.
func _strike(at: Vector3) -> void:
	var kind := rock_here(at)
	if kind == "dust" or kind.is_empty(): kind = "loose"
	rung[_cell(at)] = kind
	var player := _player()
	if kind == "solid":
		MHAudio.sfx_at("step_metal_1", player, -4.0, 1.6)
		_note("It rings", "A clear ring through the handle: solid rock. An anchor will hold here.")
	else:
		MHAudio.sfx_at("land", player, -6.0, .7)
		_note("A dull thud", "It thuds and crumbles: loose. An anchor won't hold.")
	_dust(at)
	var camera := player.get_node_or_null("Head/Camera3D") as Camera3D
	if camera != null:
		var t := create_tween()
		t.tween_property(camera, "v_offset", -.02 if kind == "solid" else -.035, .05)
		t.tween_property(camera, "v_offset", 0.0, .18)

func _dust(at: Vector3) -> void:
	for i in 4:
		var grain := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3.ONE * randf_range(.02, .05)
		grain.mesh = box
		grain.material_override = MHPalette.ground_rock_material()
		add_child(grain)
		grain.global_position = at + Vector3(randf_range(-.1, .1), .05, randf_range(-.1, .1))
		var t := create_tween()
		t.tween_property(grain, "global_position", grain.global_position + Vector3(randf_range(-.3, .3), randf_range(.1, .3), randf_range(-.3, .3)), .5).set_ease(Tween.EASE_OUT)
		t.tween_callback(grain.queue_free)

func _set_anchor(at: Vector3) -> void:
	var p := plan(at)
	if not p.ok:
		_refuse(str(p.why))
		return
	var heard := rock_here(at)   # 6 Dec playtest: what the rock is, not an old tap
	if heard != "solid":
		rung[_cell(at)] = "loose"
		MHAudio.sfx_at("land", _player(), -6.0, .7)
		_dust(at)
		_refuse("The bolt won't bite in sand. Find rock.")
		return
	var near: Dictionary = p.near
	if (near.is_empty() and (ropes < 1 or anchors < 1)) or (not near.is_empty() and anchors < 1): unpack_kit()
	if near.is_empty() and (ropes < 1 or anchors < 1):
		_refuse("You need a line kit: a rope and two anchors. The equipment bench makes them from basalt and iron-rich rock.")
		return
	if not near.is_empty() and anchors < 1:
		_refuse("No anchors left in your line kit.")
		return
	_busy = true
	MHAudio.sfx_at("place", _player(), -2.0, 1.0)
	await get_tree().create_timer(.35).timeout
	MHAudio.sfx_at("step_metal_2", _player(), -2.0, 1.3)
	_busy = false
	anchors -= 1
	if not near.is_empty():
		near.anchors = 2
		near["second"] = at
		_show(near)
		_note("Second anchor set", "Two anchors on this rope: it's rescue-rated now. GAR-Y could bring you up it.")
		_mark(near)
		return
	ropes -= 1
	var r := {"id": "rope_%d" % (routes.size() + 1), "top": at, "edge": p.edge, "bottom": p.bottom, "anchors": 1, "gary": true}
	routes.append(r)
	_show(r)
	_mark(r)
	_note("Anchor set, rope rigged", "%.0f m down. Clip on at the anchor (E) and hold W to go down. One anchor holds you; a second makes it rescue-rated." % (float(p.drop)))
	get_tree().call_group("rope_listeners", "route_added", r)

func _refuse(why: String) -> void:
	MHAudio.sfx("invalid", -4.0, 0.0)
	_note("Anchor", why)

func _note(title: String, text: String) -> void:
	var hud: Node = world.get("explore_hud")
	if hud != null and hud.has_method("show_equipment_note"): hud.show_equipment_note(title, text)

## On the map: a mark at the top, saying whether it's rescue-rated.
func _mark(r: Dictionary) -> void:
	var known: Node = world.get("known")
	if known == null: return
	var at: Vector3 = r.top
	var label := "Rope · rescue-rated" if rescue_rated(r) else "Rope"
	known.learn(str(r.id), "rope", Vector2(at.x, at.z) + known.origin, label, "you", "you")
	known.things[str(r.id)]["name"] = label
	known.changed.emit()

# ---------- the preview ----------

func _preview(at: Vector3) -> void:
	if at == Vector3.INF or not _on.is_empty():
		if _ghost != null: _ghost.visible = false
		return
	var p := plan(at)
	if _ghost == null:
		_ghost = Node3D.new()
		_ghost.name = "AnchorGhost"
		var bolt := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = .03; cyl.bottom_radius = .03; cyl.height = .14
		bolt.mesh = cyl
		_ghost.add_child(bolt)
		var strand := MeshInstance3D.new()
		strand.name = "Line"
		_ghost.add_child(strand)
		add_child(_ghost)
	_ghost.visible = true
	_ghost.global_position = at
	var ok: bool = p.ok
	var colour := Color(.55, .9, .6, .55) if ok else Color(.95, .45, .35, .55)
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	(_ghost.get_child(0) as MeshInstance3D).material_override = material
	var line := _ghost.get_node("Line") as MeshInstance3D
	if ok and p.has("edge"):
		var lies := path_of({"top": at, "bottom": p.bottom})
		for i in lies.size(): lies[i] -= at
		line.mesh = _rope_mesh(lies, .012)
		line.material_override = material
		line.visible = true
	else:
		line.visible = false

# ---------- the rope in the world ----------

## The rope as it lies (28 Nov playtest: it ran straight down from the lip,
## through the wall). The terrain is a heightmap, so the pit's wall is a steep
## slope, not a sheer face: a taut rope from the anchor to the foot rests on
## that slope and bridges any hollow, the upper hull of the ground's profile.
## Never under the surface.
func path_of(r: Dictionary) -> PackedVector3Array:
	var key := str(r.get("id", ""))
	if _paths.has(key): return (_paths[key] as PackedVector3Array).duplicate()
	_in_cave = _cave_of(r)
	var top: Vector3 = r.top
	var bottom: Vector3 = r.bottom
	var a := Vector2(top.x, top.z)
	var b := Vector2(bottom.x, bottom.z)
	var run := a.distance_to(b)
	var dir := (b - a) / maxf(run, .001)
	# The ground's profile along the line: (metres along, height).
	var profile: Array[Vector2] = [Vector2(0.0, top.y + LIE)]
	var s := DRAPE_STEP
	while s < run:
		var q := a + dir * s
		var ground := _g(q.x, q.y)
		var steep := absf(_g(q.x + dir.x * .5, q.y + dir.y * .5) - ground) > .6
		profile.append(Vector2(s, ground + (FACE if steep else LIE)))   # off the rock face on a wall (scripts/pit_walls.gd)
		s += DRAPE_STEP
	profile.append(Vector2(run, bottom.y + LIE))
	# Its upper convex hull (left to right): where a taut rope touches.
	var hull: Array[Vector2] = []
	for point in profile:
		while hull.size() >= 2:
			var o := hull[hull.size() - 2]
			var m := hull[hull.size() - 1]
			if (m - o).cross(point - o) >= 0.0: hull.pop_back()   # m sits under the line o→point
			else: break
		hull.append(point)
	var out := PackedVector3Array()
	for h in hull:
		var q := a + dir * h.x
		out.append(Vector3(q.x, h.y, q.y))
	if not key.is_empty(): _paths[key] = out.duplicate()
	return out

## Where a body on the rope is: off the face along the ground's normal, and
## clear of the ground under its whole width.
func off_face(p: Vector3, out: float, above: float, width := .4) -> Vector3:
	var dx := _g(p.x + 1.0, p.z) - _g(p.x - 1.0, p.z)
	var dz := _g(p.x, p.z + 1.0) - _g(p.x, p.z - 1.0)
	var normal := Vector3(-dx * .5, 1.0, -dz * .5).normalized()
	var at := p + normal * out + Vector3.UP * above
	var ground := _g(at.x, at.z)
	for side in [Vector2(width, 0), Vector2(-width, 0), Vector2(0, width), Vector2(0, -width)]:
		ground = maxf(ground, _g(at.x + side.x, at.z + side.y))
	at.y = maxf(at.y, ground + above)
	return at

func _show(r: Dictionary) -> void:
	var id := str(r.id)
	if _views.has(id): (_views[id] as Node3D).queue_free()
	var root := Node3D.new()
	root.name = id
	add_child(root)
	_views[id] = root
	var steel := StandardMaterial3D.new()
	steel.resource_name = "steel"
	var plate := StandardMaterial3D.new()
	plate.resource_name = "graphite"
	var cord := StandardMaterial3D.new()
	cord.resource_name = "orange"
	var tops: Array = [r.top]
	if r.has("second"): tops.append(r.second)
	for at in tops:
		var bolt := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = .025; cyl.bottom_radius = .025; cyl.height = .12
		bolt.mesh = cyl
		bolt.material_override = MHPalette.material(steel)
		root.add_child(bolt)
		bolt.global_position = (at as Vector3) + Vector3.UP * .04
		var hanger := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(.09, .015, .05)
		hanger.mesh = box
		hanger.material_override = MHPalette.material(plate)
		root.add_child(hanger)
		hanger.global_position = (at as Vector3) + Vector3.UP * .01
	var points := path_of(r)
	points[0] = r.top as Vector3 + Vector3.UP * .08
	var sim := ROPE_SIM.new()
	sim.name = "Rope"
	sim.world = world
	sim.setup(points, points[0], _inward_of(r), ROPE_M, MHPalette.ROLES["orange"][0])
	root.add_child(sim)
	sim.top_level = true
	sim.global_transform = Transform3D.IDENTITY
	_sims[id] = sim
	if r.has("second"):
		var tie := MeshInstance3D.new()
		tie.mesh = _rope_mesh(PackedVector3Array([(r.second as Vector3) + Vector3.UP * .08, points[0] + Vector3.UP * .02]), .0055)
		tie.material_override = sim.material_override
		root.add_child(tie)
	for top in [true, false]:
		var end := RopeEnd.new()
		end.routes = self
		end.id = id
		end.top = top
		end.name = "Top" if top else "Foot"
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = Vector3(.6, .6, .6)
		shape.shape = box_shape
		end.add_child(shape)
		root.add_child(end)
		end.global_position = (points[0] if top else points[points.size() - 1]) + Vector3.UP * .25

## A thin rope along points (a few-sided tube).
static func _rope_mesh(points: PackedVector3Array, radius: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 5
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var along := (b - a).normalized()
		var side := along.cross(Vector3.UP if absf(along.y) < .95 else Vector3.RIGHT).normalized()
		var up := side.cross(along).normalized()
		for k in sides:
			var t0 := TAU * k / sides
			var t1 := TAU * (k + 1) / sides
			var o0 := (side * cos(t0) + up * sin(t0)) * radius
			var o1 := (side * cos(t1) + up * sin(t1)) * radius
			for v in [a + o0, b + o0, b + o1, a + o0, b + o1, a + o1]: st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func end_label(id: String, top: bool) -> String:
	var r := route(id)
	var tag := " · rescue-rated" if rescue_rated(r) else ""
	return ("Rope down" if top else "Rope up") + tag

# ---------- on the rope ----------

func on_rope() -> bool:
	return not _on.is_empty()

func can_clip(id: String) -> bool:
	return not route(id).is_empty() and _player() != null and _on.is_empty() and not _busy

func clip_on(id: String, top: bool) -> bool:
	if not can_clip(id): return false
	var r := route(id)
	var player := _player()
	_in_cave = _cave_of(r)
	# Facing the wall, and your head turns only as far as a person's would
	# (player.gd look_by, meta "strap_*" like the landing seat).
	var inward := Vector3((r.bottom as Vector3).x - (r.top as Vector3).x, 0, (r.bottom as Vector3).z - (r.top as Vector3).z).normalized()
	var face_wall := atan2(inward.x, inward.z)   # facing back toward the wall, whichever end
	player.rotation.y = face_wall
	player.set_meta("strap_yaw", face_wall)
	player.set_meta("strap_reach", deg_to_rad(110.0))
	player.set_meta("rope_look", true)
	_busy = true
	player.set_meta("on_rope", true)
	if player is CharacterBody3D: (player as CharacterBody3D).velocity = Vector3.ZERO
	_path = path_of(r)
	_total = 0.0
	for i in _path.size() - 1: _total += _path[i].distance_to(_path[i + 1])
	_s = 0.0 if top else _total
	MHAudio.sfx_at("suit_clamp", player, -2.0, 1.0)
	var seconds := CLIP_AGAIN if clipped_before else CLIP_FIRST
	if not clipped_before: _note("Clipped on", "Harness to the rope, the descender locked. Hold W to go down, S to go up. You step off at the ends.")
	clipped_before = true
	var t := create_tween()
	t.tween_property(player, "global_position", off_face(_at(_s), .6, .95), seconds).set_trans(Tween.TRANS_SINE)
	await t.finished
	_on = r
	_body = player.global_position
	_vel = Vector3.ZERO
	_jump_was = MHInput.held("jump")
	_busy = false
	return true

func _at(s: float) -> Vector3:
	var left := s
	for i in _path.size() - 1:
		var piece := _path[i].distance_to(_path[i + 1])
		if left <= piece or i == _path.size() - 2: return _path[i].lerp(_path[i + 1], clampf(left / maxf(piece, .001), 0.0, 1.0))
		left -= piece
	return _path[_path.size() - 1]

func _climb(delta: float) -> void:
	var player := _player()
	# W goes the way you're looking along the rope, S the other way (28 Nov
	# playtest: W went down whatever you looked at).
	var paused := get_tree().paused
	var go := (1.0 if MHInput.held("move_forward") else 0.0) - (1.0 if MHInput.held("move_back") else 0.0)
	var head := player.get_node_or_null("Head") as Node3D
	var looking_up := head != null and head.rotation.x > deg_to_rad(-10.0)
	if looking_up: go = -go   # along the rope, _s grows downward
	if paused: go = 0.0
	_s = clampf(_s + go * CLIMB * delta, 0.0, _total)
	var guide := off_face(_at(_s), .6, BODY_ABOVE)
	var i := _segment(_s)
	var a := _path[i]
	var b := _path[i + 1]
	hanging = absf(b.y - a.y) / maxf(a.distance_to(b), .001) > HANG_STEEP
	if paused:
		pass
	elif not hanging:
		# On rock you can stand on: walking it, the rope in hand.
		_body = _body.lerp(guide, 1.0 - exp(-12.0 * delta))
		_vel = Vector3.ZERO
	else:
		_swing(delta, player, a, a.distance_to(guide))
	player.global_position = _body
	if player is CharacterBody3D: (player as CharacterBody3D).velocity = Vector3.ZERO
	var sim = _sims.get(str(_on.get("id", "")))
	if sim != null: sim.set_load(_s, _body + Vector3.DOWN * .3 - _inward_of(_on) * .25)
	if go > 0.0 and _s >= _total: _step_off(false)
	elif go < 0.0 and _s <= 0.0: _step_off(true)

## Hanging under `pivot` (the last rock the rope touches above you) on `reach`
## metres of it: a weight that swings, pushes off with Space and runs across
## the wall with A/D, and comes to rest against the rock.
func _swing(delta: float, player: Node3D, pivot: Vector3, reach: float) -> void:
	var out := _inward_of(_on)   # away from the wall, into the pit
	var touching := _clearance(_body - out * .2) > _body.y - .02
	var jump := MHInput.held("jump")
	if jump and not _jump_was and touching:
		_vel += out * PUSH_OFF + Vector3.UP * .5
		MHAudio.sfx_at("suit_clamp", player, -10.0, .8)
	_jump_was = jump
	var lateral := (1.0 if MHInput.held("move_right") else 0.0) - (1.0 if MHInput.held("move_left") else 0.0)
	if touching and lateral != 0.0:
		var across := player.global_transform.basis.x
		across = across - out * across.dot(out)
		across.y = 0.0
		_vel += across.normalized() * lateral * RUN_ACCEL * delta
	_vel += Vector3.DOWN * GRAVITY * delta
	_vel *= exp(-SWING_DAMP * delta)
	_body += _vel * delta
	# The rope: never longer than it is.
	var d := _body - pivot
	var dl := d.length()
	if dl > reach and dl > .001:
		var n := d / dl
		var excess := dl - reach
		_body -= n * (excess if excess < .3 else excess * minf(1.0, 6.0 * delta))   # a new pivot: eased, not snapped
		_vel -= n * maxf(0.0, _vel.dot(n))
	# The rock: out from the wall, or up onto a ledge, whichever is less.
	var need := _clearance(_body)
	if _body.y < need:
		var up := need - _body.y
		var moved := false
		var s := .05
		while s < minf(up, 1.5):
			var q := _body + out * s
			if _clearance(q) <= q.y:
				_body = q
				moved = true
				break
			s += .05
		if not moved: _body.y = need
		# Slide along the rock, not into it: off its slope's normal.
		var dx := _clearance(_body + Vector3(.3, 0, 0)) - _clearance(_body - Vector3(.3, 0, 0))
		var dz := _clearance(_body + Vector3(0, 0, .3)) - _clearance(_body - Vector3(0, 0, .3))
		var normal := Vector3(-dx / .6, 1.0, -dz / .6).normalized()
		var into := _vel.dot(normal)
		if into < 0.0: _vel -= normal * into
		_vel *= exp(-2.5 * delta)   # your boots on the rock

## Where your middle has to be above the ground here, your width taken in.
func _clearance(p: Vector3) -> float:
	var ground := _g(p.x, p.z)
	for side in [Vector2(.4, 0), Vector2(-.4, 0), Vector2(0, .4), Vector2(0, -.4)]:
		ground = maxf(ground, _g(p.x + side.x, p.z + side.y))
	return ground + BODY_ABOVE

## The stretch of the taut line `s` metres down is on: its first point's index.
func _segment(s: float) -> int:
	var left := s
	for i in _path.size() - 1:
		var piece := _path[i].distance_to(_path[i + 1])
		if left < piece or i == _path.size() - 2: return i
		left -= piece
	return maxi(0, _path.size() - 2)

static func _inward_of(r: Dictionary) -> Vector3:
	return Vector3((r.bottom as Vector3).x - (r.top as Vector3).x, 0, (r.bottom as Vector3).z - (r.top as Vector3).z).normalized()

## GAR-Y on a rope (companion_rover.gd _winch) loads it like you do.
func _load_gary() -> void:
	var g = world.get("scout_rover")
	var winching: bool = g != null and bool(g.get("_winching"))
	for id in _sims:
		if str(_on.get("id", "")) == id: continue
		var sim = _sims[id]
		if winching:
			var s: float = sim.nearest_s(g.global_position)
			if sim.point(roundi(s / sim.LINK)).distance_to(g.global_position) < 2.5:
				sim.set_load(s, g.global_position + Vector3.UP * .1)
				continue
		sim.clear_load()

func _step_off(top: bool) -> void:
	var player := _player()
	var r := _on
	_on = {}
	hanging = false
	var sim = _sims.get(str(r.get("id", "")))
	if sim != null: sim.clear_load()
	var inward := Vector3((r.bottom as Vector3).x - (r.top as Vector3).x, 0, (r.bottom as Vector3).z - (r.top as Vector3).z).normalized()
	var spot: Vector3 = (r.top as Vector3) - inward * .9 if top else (r.bottom as Vector3) + inward * .9
	spot.y = _g(spot.x, spot.z)
	player.global_position = spot + Vector3.UP * 1.0
	if player is CharacterBody3D: (player as CharacterBody3D).velocity = Vector3.ZERO
	player.set_meta("on_rope", false)
	player.set_meta("rope_look", false)
	MHAudio.sfx_at("suit_clamp", player, -6.0, 1.2)

# ---------- for GAR-Y ----------

## Each anchor's hanger carries a small radio relay (pit-prototype §1's relay
## stakes, first form): a rope carries the link over its edge. Where the
## relay sits, for line of sight.
func relays() -> Array:
	var out: Array = []
	for r in routes: out.append((r.edge as Vector3) + Vector3.UP * .5)
	return out

## A route that joins the level he's on to the level a goal is on:
## {route, down, start (Vector3), end (Vector3)} or {}.
func route_between(from: Vector3, to: Vector3) -> Dictionary:
	var best := {}
	var best_cost := INF
	for r in routes:
		if not bool(r.gary): continue
		var path := path_of(r)
		var top := path[0]
		var foot := path[path.size() - 1]
		for down in [true, false]:
			var start: Vector3 = top if down else foot
			var end: Vector3 = foot if down else top
			if absf(from.y - start.y) > 3.5 or absf(to.y - end.y) > 3.5: continue
			var cost := Vector2(from.x - start.x, from.z - start.z).length() + Vector2(to.x - end.x, to.z - end.z).length()
			if cost < best_cost and cost < 160.0:
				best_cost = cost
				best = {"route": r, "down": down, "start": start, "end": end}
	return best
