extends Node3D

## The descent (docs/archive/design-notes/landing-and-base-siting.md §5.2; master-design §2): after the Arrive (or Land) step on a
## region site, the crew lander comes down into the landing oval and you
## move the landing point; the autopilot flies. Played in the main menu's
## backdrop: its landscape is rebuilt round the oval (a preview: no caves or
## collision). It always ends safely: a landing point on bad ground snaps to
## the nearest good ground, and ARDEN says why. When it's done, finished
## gives the touchdown spot (region metres) and the menu loads the world
## centred there.
##   1. Entry: a few seconds of glow and shake, high up. No control.
##   2. Powered descent from 800 m: the camera over the lander's shoulder,
##      the landing point's marker and the ground's hazards round it. WASD
##      or the arrow keys move it; each metre moved burns fuel, and the
##      reach shrinks as you come down. Space confirms.
##   3. Final approach from 100 m (or once confirmed, or out of fuel): the
##      point locks, the lander sets down on it.
##   4. Touchdown: dust, engines off, fade.
## Hold Esc to skip: the autopilot takes the nearest good ground to the oval's centre.

signal finished(touchdown: Vector2)

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const MHPalette := preload("res://scripts/mh_palette.gd")
const TRAVERSABILITY := preload("res://scripts/traversability.gd")
const OVAL := Vector2(400.0, 250.0)       # the landing oval's half axes (region_landing_picker.gd)
## Story games (A6, docs/archive/design-notes/opening-days.md): you always come down on the plains
## round home, and steer anywhere within this many metres of it.
const HOME_RADIUS := 750.0
## The lander's own footprint, not a base pad (15 Nov playtest: the 120 m pad
## check failed 91% of the home circle, so every landing snapped to a safe spot;
## at this half width about 40% of it is good ground, the rest boulders and slopes).
const LANDER_HALF := 20.0
const LANDER_SCENE := "res://assets/vehicles/landers_v2/Crew_Lander.glb"
const ENTRY_TIME := 5.0
const POWERED_FROM := 800.0               # metres up when the marker appears
const FINAL_AT := 100.0                   # metres up when the point locks
const POWERED_TIME := 42.0                # seconds from POWERED_FROM to FINAL_AT
const FINAL_TIME := 9.0
const FUEL_PER_METRE := 1.0 / 900.0       # a full tank moves the point about 900 m
const MARKER_SPEED := 70.0                # metres a second the marker moves
const LANDER_SPEED := 30.0                # metres a second the lander slides towards it
const HAZARD_CELL := 15.0
const HAZARD_CELLS := 9                   # a 135 m square of hazards round the marker
const SKIP_HOLD := .6
## The orbiter crew talk you down (data/orbiter_crew.json "radio").
const CREW_FILE := "res://data/orbiter_crew.json"

var camera: Camera3D
var environment: Node
var centre := Vector2.ZERO                # the oval's centre, region metres (the site's origin here)
var oval := OVAL                          # its half axes: OVAL, or the home circle in a story game
var site_half := 60.0                     # the ground checked under the landing point (LANDER_HALF in a story game)
var phase := "entry"
var fuel := 1.0
var altitude := 2500.0
var marker := Vector2.ZERO                # site metres
var _t := 0.0
var _lander: Node3D
var _marker_mesh: MeshInstance3D
var _hazards: MultiMeshInstance3D
var _hazards_at := Vector2.INF
var _check_t := 0.0
var _valid := true
var _reason := ""
var _locked := Vector2.INF
var _lock_from := Vector3.ZERO
var _skip_t := 0.0
var _beats: Array = []                    # the radio beats still to come, in order
var _events: Dictionary = {}              # lock, divert, contact
var _crew: Dictionary = {}                # id -> person
var _hud: CanvasLayer
var _alt_label: Label
var _fuel_bar: ProgressBar
var _arden: Label
var _hint: Label
var _glow: ColorRect
var _fade: ColorRect
const PICKER := preload("res://scripts/region_landing_picker.gd")
const SAFE_SPOTS := 3
const SAFE_APART := 140.0                 # metres between the cameras' safe spots
var _safe: Array = []                     # [{at: Vector2 (site metres), tag, ring, label}]

## The silent-outposts opening (docs/archive/design-notes/silent-outposts.md §14 beat 1): the Depot
## (region metres) the safe spots keep off, the outposts dark below, and
## one small light moving east of the Depot: GAR-Y's lamp.
var _depot := Vector2.INF
var _keep_off := 140.0
var _gary_light: OmniLight3D
func outposts(depot: Vector2, keep_off: float) -> void:
	_depot = depot
	_keep_off = keep_off

func _build_outposts() -> void:
	var opening: Script = load("res://scripts/outposts_opening.gd")
	var data: Dictionary = opening.load_data()
	for o in data.get("outposts", []):
		if bool(o.get("hidden", false)): continue
		var region := Vector2(float(o.at[0]), float(o.at[1]))
		var at := region - centre
		var shape: Node3D = opening.silhouette(str(o.get("shape", "none")))
		if shape == null: continue
		add_child(shape)
		shape.position = Vector3(at.x, MHSiteTerrain.height(at.x, at.y), at.y)
	var depot_at := _depot - centre
	var shape: Node3D = opening.silhouette("depot")
	add_child(shape)
	shape.position = Vector3(depot_at.x, MHSiteTerrain.height(depot_at.x, depot_at.y), depot_at.y)
	_gary_light = OmniLight3D.new()
	_gary_light.light_color = Color("#FFD9A0")
	_gary_light.light_energy = 6.0
	_gary_light.omni_range = 18.0
	add_child(_gary_light)

func _move_gary_light() -> void:
	if _gary_light == null: return
	var base := _depot - centre + Vector2(220.0, -40.0)
	var p := base + Vector2(cos(_clock * .05), sin(_clock * .05)) * 40.0
	_gary_light.position = Vector3(p.x, MHSiteTerrain.height(p.x, p.y) + 1.5, p.y)

var _clock := 0.0

## camera and environment are the main menu's; at is the oval's centre (region metres).
func setup(menu_camera: Camera3D, menu_environment: Node, at: Vector2, half := OVAL) -> void:
	camera = menu_camera
	environment = menu_environment
	centre = at
	oval = half
	if is_equal_approx(half.x, HOME_RADIUS) or half.x < 300.0: site_half = LANDER_HALF
	# A new game's names on voices start here: the crew are introduced on the way down.
	MHAudio.named = {}
	MHAudio.named_from_descent = true

func _ready() -> void:
	# The world round the oval: the site's origin at its centre, no pad.
	MHGame.base_site = {"centre": [centre.x, centre.y], "height": MHSiteTerrain.RegionTerrain.height(centre.x, centre.y), "label": "descent"}
	environment.rebuild_site()
	# Clear air: from hundreds of metres up the region's haze would hide the ground.
	var env: Environment = environment.world_environment.environment
	env.fog_density *= .12
	env.volumetric_fog_enabled = false
	_lander = (load(LANDER_SCENE) as PackedScene).instantiate()
	add_child(_lander)
	_marker_mesh = _make_marker()
	add_child(_marker_mesh)
	_marker_mesh.visible = false
	_hazards = _make_hazards()
	add_child(_hazards)
	_hazards.visible = false
	_load_radio()
	if not is_inf(_depot.x): _build_outposts()
	_build_hud()
	camera.fov = 60.0
	_place_lander(Vector2(-oval.x * .8, 0.0))

func _process(delta: float) -> void:
	_t += delta
	_clock += delta
	_move_gary_light()
	if Input.is_key_pressed(KEY_ESCAPE):
		_skip_t += delta
		if _skip_t >= SKIP_HOLD and phase != "done":
			MHAudio.hush()
			_finish(_autopilot())
			return
	else:
		_skip_t = 0.0
	match phase:
		"entry": _entry(delta)
		"powered": _powered(delta)
		"final": _final(delta)
		"touchdown": _touchdown(delta)
	_radio()
	_update_hud()

# ---------- phases ----------

func _entry(_delta: float) -> void:
	var k := clampf(_t / ENTRY_TIME, 0.0, 1.0)
	altitude = lerpf(2500.0, POWERED_FROM, k)
	var shake := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * (1.0 - k) * 2.5
	camera.global_position = _lander.global_position + Vector3(0, 6, 22) + shake
	camera.look_at(_lander.global_position + Vector3(60, -40, -200))
	_glow.color.a = (1.0 - k) * (.35 + .1 * sin(_t * 20.0))
	_place_lander(Vector2(lerpf(-oval.x * .8, -oval.x * .25, k), 0.0))
	if k >= 1.0:
		phase = "powered"
		_t = 0.0
		marker = Vector2.ZERO
		_marker_mesh.visible = true
		_hazards.visible = true
		_find_safe_spots()
		# Hints leaves the controls line at the foot of the screen; Off hides it.
		_hint.visible = MHGame.tutorial_mode != "off"

func _powered(delta: float) -> void:
	var k := clampf(_t / POWERED_TIME, 0.0, 1.0)
	altitude = lerpf(POWERED_FROM, FINAL_AT, smoothstep(0.0, 1.0, k))
	var move := Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	if move != Vector2.ZERO and fuel > 0.0:
		var before := marker
		marker = _clamp_marker(marker + move.normalized() * MARKER_SPEED * delta)
		fuel = maxf(0.0, fuel - before.distance_to(marker) * FUEL_PER_METRE)
	_slide_lander(delta)
	_follow_camera(delta, 30.0, 40.0)
	_update_marker(delta)
	if k >= 1.0 or Input.is_key_pressed(KEY_SPACE) or fuel <= 0.0: _lock()

func _final(delta: float) -> void:
	var k := clampf(_t / FINAL_TIME, 0.0, 1.0)
	altitude = lerpf(_lock_from.y, 0.0, 1.0 - pow(1.0 - k, 2.0))
	var at := Vector2(_lock_from.x, _lock_from.z).lerp(_locked, smoothstep(0.0, .7, k))
	_place_lander(at)
	_follow_camera(delta, lerpf(30.0, 26.0, k), lerpf(40.0, 7.0, k))
	if k >= 1.0:
		phase = "touchdown"
		_t = 0.0
		_call("contact", true)

func _touchdown(_delta: float) -> void:
	if not is_inf(_depot.x):
		# The silent-outposts opening: no beacon for the last metres, so it
		# comes down hard. A jolt, and you black out mid-call (scripts/wake_up.gd
		# brings you round in the seat).
		if not _jolted:
			_jolted = true
			_camera_rest = camera.global_position
			MHAudio.sfx("suit_clamp", 4.0, .5)
			MHAudio.sfx("suit_alarm", -6.0)
		var shake := maxf(0.0, 1.0 - _t / .7) * 1.6
		camera.global_position = _camera_rest + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake
		_fade.color.a = clampf((_t - .35) / .45, 0.0, 1.0)
		if _t > 4.2: _finish(_locked + centre)
		return
	# Hold on the dust while the call ends in static (orb_descent_contact).
	_fade.color.a = clampf((_t - 3.4) / 1.6, 0.0, 1.0)
	if _t > 5.2: _finish(_locked + centre)
var _jolted := false
var _camera_rest := Vector3.ZERO

# ---------- the radio ----------

func _load_radio() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CREW_FILE))
	for person in data.get("people", []): _crew[str(person.id)] = person
	var radio: Dictionary = data.get("radio", {})
	_beats = (radio.get("beats", []) as Array).duplicate()
	_events = radio.get("events", {})

## The next beat plays when its phase is on, its time has come and nobody
## is talking; beats of a phase that's over are dropped.
func _radio() -> void:
	const ORDER := ["entry", "powered", "final", "touchdown", "done"]
	while not _beats.is_empty() and ORDER.find(str(_beats[0].phase)) < ORDER.find(phase): _beats.pop_front()
	if _beats.is_empty() or MHAudio.voice_busy(): return
	var beat: Dictionary = _beats[0]
	if str(beat.phase) != phase or _t < float(beat.at): return
	if str(beat.id) == "descent_fuel" and fuel > .35 and _t < 34.0: return   # only when it's true
	_beats.pop_front()
	_speak(beat)

func _call(event: String, cut_in := false) -> void:
	if _events.has(event): _speak(_events[event], cut_in)

func _speak(line: Dictionary, cut_in := false) -> void:
	var person: Dictionary = _crew.get(str(line.speaker), {})
	MHAudio.orbiter_line(str(line.id), str(person.get("short", line.speaker)), str(line.get("caption", line.text)), "Orbiter", cut_in)

func _lock() -> void:
	var region := marker + centre
	var why := MHBaseSite.reason(region.x, region.y, site_half)
	_locked = marker
	if not why.is_empty():
		var near := MHBaseSite.nearest_valid(region.x, region.y, 400.0, site_half)
		if is_inf(near.x): near = _autopilot()
		_locked = near - centre
		_say("Diverting: %s." % why)
		_call("divert")
	else:
		_call("lock")
	marker = _locked
	_update_marker(1.0, true)
	_lock_from = Vector3(_lander.global_position.x, altitude, _lander.global_position.z)
	phase = "final"
	_t = 0.0

## The nearest good ground to the oval's centre (region metres).
func _autopilot() -> Vector2:
	var near := MHBaseSite.nearest_valid(centre.x, centre.y, minf(oval.x, oval.y), site_half)
	return near if not is_inf(near.x) else centre

func _finish(touchdown: Vector2) -> void:
	phase = "done"
	set_process(false)
	finished.emit(touchdown)

# ---------- the lander, camera and marker ----------

func _place_lander(at: Vector2) -> void:
	_lander.global_position = Vector3(at.x, MHSiteTerrain.height(at.x, at.y) + altitude, at.y)

func _slide_lander(delta: float) -> void:
	var at := Vector2(_lander.global_position.x, _lander.global_position.z)
	_place_lander(at.move_toward(marker, LANDER_SPEED * delta))

## Over the lander's shoulder: it sits in the upper part of the view, the
## ground it's heading for below.
func _follow_camera(delta: float, back: float, up: float) -> void:
	var target := _lander.global_position + Vector3(back * .25, up, back)
	camera.global_position = camera.global_position.lerp(target, clampf(delta * 3.0, 0.0, 1.0))
	var ground := Vector3(marker.x, MHSiteTerrain.height(marker.x, marker.y), marker.y)
	var below := minf(60.0, _lander.global_position.distance_to(ground) * .5)
	camera.look_at(_lander.global_position + (ground - _lander.global_position).normalized() * below)

## Within the oval and within reach of the lander (the reach shrinks as it comes down).
func _clamp_marker(point: Vector2) -> Vector2:
	var p := point
	var e := Vector2(p.x / oval.x, p.y / oval.y)
	if e.length() > 1.0: p = Vector2(p.x, p.y) / e.length()
	var lander := Vector2(_lander.global_position.x, _lander.global_position.z)
	var reach := 40.0 + oval.x * clampf(altitude / POWERED_FROM, 0.0, 1.0)
	if p.distance_to(lander) > reach: p = lander + (p - lander).normalized() * reach
	return p

func _update_marker(delta: float, force := false) -> void:
	_marker_mesh.global_position = Vector3(marker.x, MHSiteTerrain.height(marker.x, marker.y) + .5, marker.y)
	_check_t -= delta
	if _check_t <= 0.0 or force:
		_check_t = .25
		var region := marker + centre
		_reason = MHBaseSite.reason(region.x, region.y, site_half)
		_valid = _reason.is_empty()
		(_marker_mesh.material_override as StandardMaterial3D).albedo_color = MHStyle.VALID if _valid else MHStyle.DANGER
	if force or _hazards_at.distance_to(marker) > HAZARD_CELL: _draw_hazards()

## The lander's sensor view: the ground round the marker, green, yellow or red.
func _draw_hazards() -> void:
	_hazards_at = marker
	var multimesh := _hazards.multimesh
	var first := -(HAZARD_CELLS - 1) * .5
	var index := 0
	for i in HAZARD_CELLS:
		for j in HAZARD_CELLS:
			var x := marker.x + (first + i) * HAZARD_CELL
			var z := marker.y + (first + j) * HAZARD_CELL
			var sand := MHSiteTerrain.geology_unit(x, z) == "dune_sand"
			var kind := TRAVERSABILITY.grade_class(x, z, sand)
			multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(x, MHSiteTerrain.height(x, z) + .4, z)))
			var colour: Color = TRAVERSABILITY.COLOURS[kind]
			# Fading out from the marker: the lander's sensor, not a grid on the land.
			colour.a = .5 * clampf(1.0 - Vector2(first + i, first + j).length() / (HAZARD_CELLS * .55), 0.0, 1.0)
			multimesh.set_instance_color(index, colour)
			index += 1

func _make_marker() -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 9.0
	torus.outer_radius = 11.0
	ring.mesh = torus
	ring.scale = Vector3(1, .1, 1)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = MHStyle.VALID
	material.no_depth_test = true
	ring.material_override = material
	return ring

func _make_hazards() -> MultiMeshInstance3D:
	var quad := PlaneMesh.new()
	quad.size = Vector2(HAZARD_CELL, HAZARD_CELL) * .92
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.no_depth_test = true
	quad.material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = HAZARD_CELLS * HAZARD_CELLS
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	return instance

# ---------- HUD ----------

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 30
	add_child(_hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = MHStyle.theme()
	_hud.add_child(root)
	_glow = ColorRect.new()
	_glow.color = Color(1.0, .45, .15, 0.0)
	_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_glow)
	var panel := MHStyle.hud_panel(18, false, true)
	panel.position = Vector2(40, 40)
	var col := MHStyle.vbox(8)
	col.add_child(MHStyle.eyebrow("Descent", MHStyle.accent, 13))
	_alt_label = MHStyle.mono("", 18, MHStyle.TEXT_PRIMARY)
	col.add_child(_alt_label)
	col.add_child(MHStyle.mono("FUEL", 12, MHStyle.TEXT_SECONDARY))
	_fuel_bar = ProgressBar.new()
	_fuel_bar.custom_minimum_size = Vector2(220, 10)
	_fuel_bar.max_value = 1.0
	_fuel_bar.show_percentage = false
	col.add_child(_fuel_bar)
	panel.add_child(col)
	root.add_child(panel)
	_arden = MHStyle.label("", 20, MHStyle.TEXT_PRIMARY, 600)
	_arden.anchor_left = .5
	_arden.anchor_right = .5
	_arden.offset_left = -500
	_arden.offset_right = 500
	_arden.offset_top = 60
	_arden.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_arden.add_theme_color_override("font_outline_color", Color(0, 0, 0, .85))
	_arden.add_theme_constant_override("outline_size", 6)
	root.add_child(_arden)
	_hint = MHStyle.mono("WASD  move the landing point    SPACE  confirm    HOLD ESC  skip", 13, MHStyle.TEXT_SECONDARY)
	_hint.anchor_top = 1
	_hint.anchor_bottom = 1
	_hint.offset_left = 40
	_hint.offset_top = -50
	root.add_child(_hint)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade)

func _update_hud() -> void:
	_update_safe_tags()
	_alt_label.text = "ALT %4d m" % roundi(altitude)
	_fuel_bar.value = fuel
	if phase == "powered" and not _valid: _hint.text = "Landing point: %s    SPACE  confirm    HOLD ESC  skip" % _reason
	elif phase == "powered" and _on_safe() != "": _hint.text = "Safe ground: %s    SPACE  confirm    HOLD ESC  skip" % _on_safe()
	elif phase == "powered": _hint.text = "WASD  move the landing point to safe ground    SPACE  confirm    HOLD ESC  skip"
	elif phase != "entry": _hint.text = ""
	_hint.add_theme_color_override("font_color", MHStyle.DANGER if phase == "powered" and not _valid else MHStyle.TEXT_SECONDARY)

# ---------- the cameras' safe spots ----------

## With the base's beacon silent, the lander's cameras check the ground below
## (terrain-relative navigation, like Perseverance's) and mark a few spots
## with room for a base, spread apart, each tagged with what it's like
## (region_landing_picker.gd report). Fly the landing point to one.
func _find_safe_spots() -> void:
	var spots: Array = PICKER.evaluate(centre).spots
	# The silent-outposts opening: never on the Depot itself.
	if not is_inf(_depot.x): spots = spots.filter(func(p): return (p as Vector2).distance_to(_depot) >= _keep_off)
	var chosen: Array = []
	if not spots.is_empty(): chosen.append(spots[0])
	while chosen.size() < SAFE_SPOTS:
		var best := Vector2.INF
		var far := SAFE_APART
		for spot in spots:
			var near := INF
			for c in chosen: near = minf(near, (spot as Vector2).distance_to(c))
			if near > far:
				far = near
				best = spot
		if is_inf(best.x): break
		chosen.append(best)
	for region in chosen:
		var at: Vector2 = region - centre
		var ring := _make_marker()
		ring.scale = Vector3(1.4, .1, 1.4)
		(ring.material_override as StandardMaterial3D).albedo_color = Color(MHStyle.INFO, .8)
		ring.position = Vector3(at.x, MHSiteTerrain.height(at.x, at.y) + .5, at.y)   # the descent sits at the origin
		add_child(ring)
		var label := MHStyle.mono("", 13, MHStyle.INFO)
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, .85))
		label.add_theme_constant_override("outline_size", 5)
		var tag := _safe_tag(region)
		label.text = "SAFE  ·  " + tag.to_upper()
		_hud.get_child(0).add_child(label)
		_safe.append({"at": at, "tag": tag, "ring": ring, "label": label})

## The best thing about living at a spot, in a few words.
static func _safe_tag(region: Vector2) -> String:
	for row in PICKER.report(region):
		if str(row[3]) != "green" or str(row[1]) == "Science": continue
		return str(row[2]).split(":")[0].split(".")[0].strip_edges()
	return "level ground"

## The safe spot the landing point is on ("" if none).
func _on_safe() -> String:
	for spot in _safe:
		if marker.distance_to(spot.at) < 25.0: return str(spot.tag)
	return ""

func _update_safe_tags() -> void:
	for spot in _safe:
		var label: Label = spot.label
		var at: Vector3 = (spot.ring as Node3D).global_position + Vector3(0, 10, 0)
		var shown := phase == "powered" and not camera.is_position_behind(at)
		label.visible = shown
		if shown: label.position = camera.unproject_position(at) - Vector2(label.size.x * .5, 30)
		(spot.ring as Node3D).visible = phase == "powered" or marker.distance_to(spot.at) < 25.0

func _say(line: String) -> void:
	_arden.text = "ARDEN: " + line
