extends Node3D
const MHPack := preload("res://scripts/pack.gd")

## Rescue in the pit prototype (docs/archive/design-notes/pit-prototype.md §6).
## - One rule for being down: out of suit air or at zero health, GAR-Y comes,
##   if he can reach you. He can when he's in link, not away on a job, and
##   either you're on ground his sled can drag you clear on (some way out no
##   steeper than about 12° for 30 m) or, below the Collapse pit's rim, a rescue-rated rope (two
##   anchors) comes down to your level.
## - If he can't: the screen goes dark, it says why, and the latest save
##   loads. It's always fair: the wrist's GAR-Y mark (wrist_pad.gd) showed it.
## - What a rescue costs: hours, and what you'd picked up on the trip
##   (samples, rock) stays where you fell, marked on the map to go back for.
##   Equipment comes home with you; the suit doesn't leak.
## Group "rescue_reach". Saved: the finds left out there.

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const MHPalette := preload("res://scripts/mh_palette.gd")
const MHSaves := preload("res://scripts/saves.gd")
const SLED_GRADE := .2126     # tan 12°
const STEP := 10.0            # metres between slope samples on the way home
const LINE_MAX := 400.0

class LeftFinds extends StaticBody3D:
	var keeper: Node
	var index := 0
	func interact(_actor: Node = null) -> bool:
		return keeper.pick_up(index)
	func interaction_prompt() -> Dictionary:
		return {"label": "What you dropped", "primary": "Pick up"}

var world: Node
var left: Array = []           # {at: Vector3, samples: Array, carried: Dictionary}
var _views: Array = []
var _failing := false
var _was_where := ""
var _was_asleep := false
var _check := 0.0
var reachable := {"ok": false, "why": ""}   # for the wrist's GAR-Y mark, every half second

func setup(target_world: Node, saved: Dictionary) -> void:
	world = target_world
	name = "RescueReach"
	add_to_group("rescue_reach")
	for entry in saved.get("left", []):
		var a: Array = entry.at
		left.append({"at": Vector3(float(a[0]), float(a[1]), float(a[2])), "samples": Array(entry.get("samples", [])), "carried": (entry.get("carried", {}) as Dictionary).duplicate()})

func export_state() -> Dictionary:
	var list: Array = []
	for entry in left:
		if entry.is_empty(): continue
		var at: Vector3 = entry.at
		list.append({"at": [at.x, at.y, at.z], "samples": entry.samples, "carried": entry.carried})
	return {"left": list}

func _ready() -> void:
	_show()

# ---------- autosave at safe places ----------

func _process(delta: float) -> void:
	_check -= delta
	if _check > 0.0 or world == null: return
	_check = .5
	if world.get("player") != null: reachable = check()
	var suit: Node = world.get("suit")
	var sleep: Node = world.get("sleep")
	var where := str(suit.get("where")) if suit != null else ""
	var asleep := bool(sleep.get("asleep")) if sleep != null else false
	var came_in := _was_where == "outside" and where in ["inside", "lander", "rover", "habitat"]
	var dozed := asleep and not _was_asleep
	_was_where = where
	_was_asleep = asleep
	if (came_in or dozed) and bool(MHGame.setting("autosave_safe")): safe_save()

## A quiet save (Settings: "Autosave at safe places").
func safe_save() -> void:
	if MHGame.showcase or _failing or world.get("builder") == null: return
	var path := MHSaves.save_current(world.current_state(), null, world.save_details())
	if path.is_empty(): return
	var hud: Node = world.get("explore_hud")
	if hud != null: hud.show_equipment_note("Saved", "Safe inside: the game saved.")

# ---------- can he reach you? ----------

## {ok, why}: whether GAR-Y could come for you right now.
func check() -> Dictionary:
	var gary: Node = world.get("scout_rover")
	var player: Node3D = world.get("player")
	if gary == null or not is_instance_valid(gary) or player == null: return {"ok": false, "why": "GAR-Y isn't with you."}
	if not bool(gary.get("linked")): return {"ok": false, "why": "He was out of link: no line of sight between you."}
	if not str(gary.get("task")).is_empty() and not bool(gary.get("returning")): return {"ok": false, "why": "He was away on a job (%s)." % str(gary._status_here())}
	if bool(gary.get("_winching")): return {"ok": false, "why": "He was on a rope himself."}
	var you := player.global_position
	var from := you
	var pit := get_tree().get_first_node_in_group("pit_site")
	if pit != null and not is_inf(pit.centre.x) and pit.below_rim(you):
		var rope := _rescue_rope(you)
		if rope.is_empty(): return {"ok": false, "why": "You were down in a hole, and no rope there is rescue-rated (two anchors)."}
		from = rope.top as Vector3
	if not _way_out(from): return {"ok": false, "why": "The ground round you was too steep for his sled (over 12° every way)."}
	return {"ok": true, "why": ""}

## Whether there's a direction he could drag you clear on: the first 30 m
## no steeper than 12° (the rest of the way, he routes round).
static func _way_out(from: Vector3) -> bool:
	for k in 12:
		var dir := Vector2.from_angle(TAU * k / 12.0)
		var to := Vector3(from.x + dir.x * 30.0, 0, from.z + dir.y * 30.0)
		if _steepest(from, to) <= SLED_GRADE: return true
	return false

func _rescue_rope(you: Vector3) -> Dictionary:
	var ropes := get_tree().get_first_node_in_group("rope_routes")
	if ropes == null: return {}
	for r in ropes.routes:
		if int(r.anchors) < 2: continue
		if absf((r.bottom as Vector3).y - you.y) < 3.5: return r
	return {}

## The steepest 10 m stretch on the straight way home (rise over run).
static func _steepest(from: Vector3, to: Vector3) -> float:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var d := minf(a.distance_to(b), LINE_MAX)
	if d < STEP: return 0.0
	var dir := (b - a).normalized()
	var worst := 0.0
	var last := MHSiteTerrain.height(a.x, a.y)
	var s := STEP
	while s <= d:
		var q := a + dir * s
		var h := MHSiteTerrain.height(q.x, q.y)
		worst = maxf(worst, absf(h - last) / STEP)
		last = h
		s += STEP
	return worst

# ---------- down ----------

## Called when you go down. True: GAR-Y's coming (the caller runs the
## rescue). False: he couldn't, and the latest save loads.
func on_down() -> bool:
	var reach := check()
	if bool(reach.ok): return true
	_fail(str(reach.why))
	return false

func _fail(why: String) -> void:
	if _failing: return
	_failing = true
	var player: Node3D = world.get("player")
	if player != null: player.set_meta("ui_freeze", true)
	var layer := CanvasLayer.new()
	layer.layer = 60
	add_child(layer)
	var dark := ColorRect.new()
	dark.color = Color(0, 0, 0, 0)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dark)
	var text := Label.new()
	text.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.text = "GAR-Y couldn't reach you.\n%s\n\nBack to your last save." % why
	text.add_theme_font_size_override("font_size", 26)
	text.modulate.a = 0.0
	text.grow_horizontal = Control.GROW_DIRECTION_BOTH
	text.grow_vertical = Control.GROW_DIRECTION_BOTH
	layer.add_child(text)
	MHAudio.sfx("suit_alarm", -2.0)
	var t := create_tween()
	t.tween_property(dark, "color:a", 1.0, 1.6)
	t.tween_property(text, "modulate:a", 1.0, .6)
	await get_tree().create_timer(5.0).timeout
	var path := MHSaves.current_path
	if not path.is_empty() and FileAccess.file_exists(path): world.call("_load_save", path)
	else: world.call("_return_menu")

## After a rescue: what you'd picked up stays where you fell.
func leave_finds(fell: Vector3) -> String:
	var samples := MHSamples.case_items.duplicate(true)
	var carried := MHMaterials.carried.duplicate()
	if samples.is_empty() and carried.is_empty(): return ""
	MHSamples.case_items.clear()
	MHMaterials.carried.clear()
	MHPack.sync()
	var at := Vector3(fell.x, MHSiteTerrain.height(fell.x, fell.z), fell.z)
	left.append({"at": at, "samples": samples, "carried": carried})
	_mark(left.size() - 1)
	_show()
	var bits: Array = []
	if not samples.is_empty(): bits.append("%d sample%s" % [samples.size(), "" if samples.size() == 1 else "s"])
	var kg := 0.0
	for k in carried: kg += float(carried[k])
	if kg > 0.0: bits.append("%d kg of rock" % roundi(kg))
	return "What you'd picked up (%s) is where you fell, marked on the map." % " and ".join(bits)

func _mark(index: int) -> void:
	var known: Node = world.get("known")
	if known == null: return
	var at: Vector3 = left[index].at
	known.learn("left_finds_%d" % index, "left", Vector2(at.x, at.z) + known.origin, "What you dropped", "you", "you")

func pick_up(index: int) -> bool:
	if index < 0 or index >= left.size() or left[index].is_empty(): return false
	var entry: Dictionary = left[index]
	var room := 0
	for record in entry.samples:
		if MHSamples.case_full(str(record.kind)): break
		MHSamples.case_items.append(record)
		MHPack.sync()
		room += 1
	var rest: Array = (entry.samples as Array).slice(room)
	for k in entry.carried: MHMaterials.carried[k] = float(MHMaterials.carried.get(k, 0.0)) + float(entry.carried[k])
	MHPack.sync()
	var known: Node = world.get("known")
	if rest.is_empty():
		left[index] = {}
		if known != null: known.finish("left_finds_%d" % index)
	else:
		entry.samples = rest
		entry.carried = {}
	_show()
	MHAudio.sfx("ui_click")
	var hud: Node = world.get("explore_hud")
	if hud != null: hud.show_equipment_note("Picked up", ("Back in the case. %s" % MHSamples.case_line()) if rest.is_empty() else "The case is full: %d left here." % rest.size())
	return true

## A small bag on the ground where each lot was left.
func _show() -> void:
	for view in _views:
		if is_instance_valid(view): view.queue_free()
	_views.clear()
	for i in left.size():
		if left[i].is_empty(): continue
		var body := LeftFinds.new()
		body.keeper = self
		body.index = i
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(.5, .35, .4)
		shape.shape = box
		body.add_child(shape)
		var bag := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(.34, .2, .26)
		bag.mesh = mesh
		var material := StandardMaterial3D.new()
		material.resource_name = "orange"
		bag.material_override = MHPalette.material(material)
		body.add_child(bag)
		add_child(body)
		body.global_position = (left[i].at as Vector3) + Vector3.UP * .1
		_views.append(body)
