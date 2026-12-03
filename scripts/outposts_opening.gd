extends Node3D

## The silent-outposts opening (opening version 5; docs/silent-outposts.md
## §14, rounds 7 and 8, and §17, 2 Dec): you land beside the robots' landing
## pad, dark since sol -707. Wake it with the repair kit (scripts/machine.gd,
## machine_piece.gd): the jump pack on its service post, the loose cable joint
## on the beacon mast's base reseated, the locked-out batteries jumped, the
## beacon lit. The hab's stores ride in it as three crates (§18, 3 Dec).
## Walker 1, frozen mid-carry with your hab on its back since it lost the
## beacon's fix, hears it, stands and walks in to the pad, ready. You choose
## one of four surveyed home sites on the pad's screen, and it walks the hab
## there, sets it down and walks back to the pad (scripts/walker.gd carrier
## mode). Home never moves.
##
## Saved under "outposts" in the game save. Data: data/outposts.json and
## data/machines/pad_power.json.

const DATA_PATH := "res://data/outposts.json"
const DEPOT := preload("res://scripts/depot.gd")
const VIEW := preload("res://scripts/machine_view.gd")
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const BUILD_RULES := preload("res://scripts/build_rules.gd")
const HAB_CRATE := preload("res://scripts/hab_crate.gd")
const LANDER_RATIONS := 4       # the lander's own packs: enough until the hab's down (§18)
const NEAR_DEPOT := 60.0
const NEAR_WALKER := 40.0

var world: Node
var data: Dictionary = {}
var pad_power: MHMachine        # the landing pad (data/machines/pad_power.json)
var depot: Node3D               # scripts/depot.gd: the landing pad and its yard
var opened: Array = []          # the hab's store crates emptied ("spares", "rations", "kit")
var rations_left := 0
var library := false            # downloaded the pad's library
var pad_ran := false            # the pad's beacon has been lit
var walker_called := false      # the beacon called Walker 1 in
var pad := ""                   # the home site chosen ("A".."D")
var home_down := false
var gary_arrived := false       # GAR-Y found you (beat 3)
var _out_for := 0.0             # seconds since your first step
var _gary_moment := -1.0        # the held look at GAR-Y: seconds in, or -1
var _skip_held := 0.0
var cabinet: Node3D             # the hab's grow cabinet (scripts/grow_cabinet.gd), once it's down
var _cabinet_state := {}
var sol_two := false            # woke on sol 2 at home
var _pad_posts: Dictionary = {}
const GROW_CABINET := preload("res://scripts/grow_cabinet.gd")
const SOFT_RADIUS := 9.0        # the changed pad's soft patch
const GARY_AFTER := 22.0        # seconds after the first step: his light crests the rise
const GARY_FROM := 180.0        # metres out, out of sight
const GARY_NEAR := 7.0          # close enough: the held look
const GARY_HOLD := 6.0          # seconds of it (skippable: hold Space)
var _walker_moment := -1.0      # the held look at Walker 1 standing: seconds in, or -1
const WALKER_HOLD := 6.0
var _crates: Dictionary = {}    # id -> scripts/hab_crate.gd, in the hab once it's down
var _check := 0.0

## The home sites the robots graded flat, for the ground (MHSiteTerrain.graded_sites):
## data/outposts.json "site_grade" (half width, apron) round each site's centre.
static func graded_sites() -> Array:
	var d := load_data()
	var grade: Dictionary = d.get("site_grade", {"half": 30.0, "apron": 30.0})
	var out: Array = []
	for p in d.get("pads", []):
		out.append({"centre": Vector2(float(p.at[0]), float(p.at[1])), "half": float(grade.half), "apron": float(grade.apron)})
	return out

static func load_data() -> Dictionary:
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	if f == null: return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}

func setup(target_world: Node, saved: Dictionary) -> void:
	world = target_world
	name = "OutpostsOpening"
	data = load_data()
	var machines: Dictionary = saved.get("machines", {})
	var pad_saved: Dictionary = machines.get("pad_power", {})
	# Saves from before §17 (the Depot): a running Depot means a lit pad.
	if pad_saved.is_empty() and bool((machines.get("depot_power", {}) as Dictionary).get("running", false)):
		pad_saved = {"parts": {"conn": "good"}, "step": 3, "running": true, "seen": {"screen": true}}
	pad_power = MHMachine.make("pad_power", pad_saved)
	opened = (saved.get("opened", []) as Array).duplicate()
	rations_left = int(saved.get("rations_left", int(data.get("rations", 30))))
	library = bool(saved.get("library", false))
	manifest_read = bool(saved.get("manifest_read", false))
	drone_card = bool(saved.get("drone_card", false))
	pad_ran = bool(saved.get("pad_ran", saved.get("depot_ran", pad_power.running)))
	walker_called = bool(saved.get("walker_called", false))
	pad = str(saved.get("pad", ""))
	home_down = bool(saved.get("home_down", false))
	gary_arrived = bool(saved.get("gary_arrived", false))
	sol_two = bool(saved.get("sol_two", false))
	_cabinet_state = saved.get("cabinet", {}) as Dictionary
	# The lander carries a few packs; the rest come in the hab's rations crate (§18).
	var pod: Node = world.get("lifepod")
	if pod != null and saved.is_empty(): pod.rations = LANDER_RATIONS
	MHRepairKit.load_state(saved.get("kit", {}) as Dictionary)
	MHRepairKit.carried = true
	pad_power.ran.connect(_pad_running)
	_build_depot()
	_add_pad_ice()

## The founded site's ice (MHBaseSite.ice_deposits) is only looked for round
## touchdown; the pads lie up to 600 m off, and pad C is the ice edge: its
## ice is buried under plain basalt, so only the corer's counter finds it. Each
## pad's own ice is added to the site's, once (it's saved in base_site), so
## the corer and its neutron counter find it where the pads' readings say.
func _add_pad_ice() -> void:
	var site: Dictionary = MHGame.base_site
	if site.is_empty() or not site.has("ice_deposits") or bool(site.get("pad_ice", false)): return
	var o := Vector2(float(site.centre[0]), float(site.centre[1]))   # deposits are metres from the founded centre
	var deposits: Array = (site.ice_deposits as Array).duplicate(true)
	for p in pads():
		var at := Vector2(float(p.at[0]), float(p.at[1]))
		# Buried ice the surface doesn't show (a lens under the basalt's lag,
		# found by its neutron count): the pad's own "ice" in data/outposts.json.
		for lens: Dictionary in p.get("ice", []):
			deposits.append({"x": roundf(at.x - o.x + float(lens.off[0])), "z": roundf(at.y - o.y + float(lens.off[1])), "radius": float(lens.radius), "richness": float(lens.richness)})
		for d: Dictionary in MHBaseSite.ice_deposits(at.x, at.y):
			if is_equal_approx(float(d.x), 45.0) and is_equal_approx(float(d.z), -42.0) and float(d.radius) == 13.0: continue   # its no-ice fallback
			var w := Vector2(at.x - o.x + float(d.x), at.y - o.y + float(d.z))
			if deposits.any(func(e): return Vector2(float(e.x), float(e.z)).distance_to(w) < 30.0): continue
			deposits.append({"x": roundf(w.x), "z": roundf(w.y), "radius": d.radius, "richness": d.richness})
	var founded := site.duplicate(true)   # a new dictionary: MHGame.site() re-reads it
	founded["ice_deposits"] = deposits
	founded["pad_ice"] = true
	MHGame.base_site = founded

func export_state() -> Dictionary:
	return {"machines": {"pad_power": pad_power.export_state()},
		"opened": opened.duplicate(), "rations_left": rations_left, "library": library, "manifest_read": manifest_read, "drone_card": drone_card, "pad_ran": pad_ran, "walker_called": walker_called,
		"pad": pad, "home_down": home_down, "gary_arrived": gary_arrived, "sol_two": sol_two,
		"cabinet": cabinet.export_state() if cabinet != null and is_instance_valid(cabinet) else _cabinet_state, "kit": MHRepairKit.export_state()}

# ---------- where things are ----------

## Region metres (data/outposts.json) to world metres, on the ground.
func to_world(r: Variant) -> Vector3:
	var o := Vector2.ZERO
	var map: Node = world.get("region_map")
	if map != null: o = map.origin()
	var x := float(r[0]) - o.x
	var z := float(r[1]) - o.y
	return Vector3(x, MHSiteTerrain.height(x, z), z)

func depot_spot() -> Vector3:
	return to_world(data.depot.at)

## Where Walker 1 kneels at the landing pad (beside it, off the cargo), when
## the beacon calls it in and when it's done carrying.
func depot_walker_spot() -> Vector3:
	return depot.ground(Vector3(-22, 0, -14)) if depot != null else depot_spot()

func walker_stall_spot() -> Vector3:
	return to_world(data.walker.at)

func pads() -> Array:
	return data.get("pads", []) as Array

func pad_spot(id: String) -> Vector3:
	for p in pads():
		if str(p.id) == id: return to_world(p.at)
	return Vector3.INF

## Walker 1's saved state for a new game: frozen mid-carry at its stall spot,
## facing its pad, the hab module on its back.
func new_walker_state() -> Dictionary:
	var at := walker_stall_spot()
	var dest := pad_spot(str(data.walker.get("dest", "C")))
	var yaw := atan2(-(dest.x - at.x), -(dest.z - at.z)) if not is_inf(dest.x) else 0.0
	var home := depot_walker_spot()
	return {"state": "stalled", "carrier": true, "seen": true, "calibrated": true, "base_id": "w1", "name": "Walker 1",
		"at": [at.x, at.y, at.z], "yaw": yaw, "depot_spot": [home.x, home.y, home.z]}

# ---------- the landing pad ----------

func _build_depot() -> void:
	depot = DEPOT.new()
	world.add_child(depot)
	var at := depot_spot()
	depot.global_position = at
	depot.rotation.y = deg_to_rad(float(data.depot.get("yaw_deg", 0.0)))
	depot.setup(self, pad_power)
	_build_silhouettes()
	_build_pads()
	_build_lost_drone()
	_build_exposures.call_deferred()

## Called once the world has its Walker 1 (scripts/mars_world.gd).
func attach_walker(w: Node3D) -> void:
	if home_down:
		_relevel_home()
		_place_cabinet.call_deferred()
		_place_crates.call_deferred()
	if w == null: return
	if not w.set_down.is_connected(_home_set_down): w.set_down.connect(_home_set_down)
	if w.has_signal("came_in") and not w.came_in.is_connected(_walker_came_in): w.came_in.connect(_walker_came_in)
	# Lit before a save but it never set off (or an old save): call it now.
	if pad_power.running and str(w.state) == "stalled": call_walker(false)

## Saves from before the 2 Dec fix: a home site below zero height got its
## floor at -0.15 m, standing the hab on stilts metres up (the floor's ground
## sample started at -0.5 m). Set it back down on its own ground, once.
func _relevel_home() -> void:
	var builder: Node = world.get("builder")
	if builder == null or not (builder.bases as Dictionary).has("w1"): return
	var core: Dictionary = BUILD_RULES.module_zone(builder, "w1")
	if core.is_empty() or core.has("y"): return
	var record: Dictionary = builder.bases["w1"]
	var was := float(record.y)
	var ground := float(builder._proposed_base_y(core.cells))
	if was - ground < 1.0: return
	record["y"] = ground
	if is_equal_approx(float(builder.habitat_base_y), was): builder.habitat_base_y = ground
	builder._rebuild()
	# You saved inside: down with it.
	var player := world.get("player") as Node3D
	if player != null and builder.is_inside(Vector3(player.global_position.x, was + 1.0, player.global_position.z)):
		player.global_position.y = ground + .2

func _walker() -> Node3D:
	return world.get("walker") as Node3D

## The beacon's lit: Walker 1 gets its fix back, stands and walks in to kneel
## beside the pad, ready. `watch`: the held look at it standing.
func call_walker(watch := true) -> void:
	var w := _walker()
	if w == null or str(w.state) != "stalled": return
	walker_called = true
	w.home = depot_walker_spot()
	w.state = "walking"
	MHAudio.sfx_at("mode_build", w, -2.0, .5)
	if watch:
		_walker_moment = 0.0
		_skip_held = 0.0
		var player := world.get("player") as Node3D
		if player != null: player.set_meta("ui_freeze", true)
	_ring("oo_walker_coming")
	_refresh_posts()
	var notes: Node = world.get("notes")
	if notes != null:
		notes.answer("walker_frozen")
		notes.think("choose_pad")

func _hold_on_walker(delta: float) -> void:
	_walker_moment += delta
	var player := world.get("player") as Node3D
	var w := _walker()
	if player != null and w != null:
		var to := w.global_position - player.global_position
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 1.6))
	_skip_held = _skip_held + delta if Input.is_key_pressed(KEY_SPACE) else 0.0
	if _walker_moment >= WALKER_HOLD or _skip_held > .6:
		_walker_moment = -1.0
		if player != null: player.set_meta("ui_freeze", world.get("monitor") != null)

## It's knelt beside the pad with your hab: choose a home site on the pad's screen.
func _walker_came_in() -> void:
	MHNotices.post("valid", "Walker 1's at the pad", "Your hab's on its back. The four surveyed home sites' posts are lit amber, and on your compass: walk out, read the ground at each, and call Walker 1 from the one you choose.", "", 1)
	_refresh_posts()
	_ring("oo_walker_in")
	var notes: Node = world.get("notes")
	if notes != null: notes.think("choose_pad")

func _process(delta: float) -> void:
	pad_power.tick(delta)
	_site_cam_tick(delta)
	if _walker_moment >= 0.0: _hold_on_walker(delta)
	_gary_tick(delta)
	_check -= delta
	if _check > 0.0: return
	_check = .5
	var player := world.get("player") as Node3D
	if player == null: return
	var you := player.global_position
	var notes: Node = world.get("notes")
	if notes == null: return
	if not pad_ran and _flat(you, depot_spot()) < NEAR_DEPOT: notes.think("depot")
	_refresh_posts()
	_home_tick(you, notes)
	var w := _walker()
	if w != null and str(w.state) == "stalled":
		var far := _flat(you, w.global_position)
		if far < 300.0: notes.think("walker_frozen")
		if far < NEAR_WALKER: notes.think("walker_frozen", "close")
	_charge_pack(you, .5)

## The jump pack, a portable battery (2 Dec playtest): it fills one charge at
## a time at a safe spot, and each charge's energy really comes out of that
## place's batteries. The lander keeps LANDER_KEEP_KWH back for its own night.
## Out in the world, a wreck's or the lost drone's cell drains into it once
## (MHRepairKit.drain_cell). The pad itself doesn't charge it (§17: for now).
const LANDER_KEEP_KWH := 2.0
const BASE_KEEP_KWH := 5.0
var _charge_from := ""       # where it's plugged in now ("" unplugged)
var _charge_drawn := 0.0     # kWh drawn since plugging in
var _short_said := false

func charge_source(you: Vector3) -> Dictionary:
	var cabin: Node = world.get("cabin_life")
	var lander: Node = world.get("lander")
	if cabin != null and lander != null and lander.has_method("cabin_contains") and bool(lander.cabin_contains(you)):
		return {"name": "the lander", "draw": func(kwh: float) -> bool:
			var core: RefCounted = cabin.get("core")
			if core == null or float(core.battery_kwh) - kwh < LANDER_KEEP_KWH: return false
			core.battery_kwh = float(core.battery_kwh) - kwh
			return true}
	var builder: Node = world.get("builder")
	if home_down and builder != null and builder.is_inside(you):
		return {"name": "the base", "draw": func(kwh: float) -> bool:
			var sim: RefCounted = builder.simulation()
			if sim == null or float(sim.battery_kwh) - kwh < BASE_KEEP_KWH: return false
			sim.battery_kwh = float(sim.battery_kwh) - kwh
			return true}
	return {}

func _charge_pack(you: Vector3, delta: float) -> void:
	var source := charge_source(you)
	if source.is_empty() or MHRepairKit.pack_full():
		if not _charge_from.is_empty() and MHRepairKit.pack_full() and _charge_drawn > 0.0:
			MHNotices.post("valid", "Jump pack full", "%d charges. %.1f kWh came out of %s's batteries." % [MHRepairKit.jump_capacity, _charge_drawn, _charge_from], "log")
		if not _charge_from.is_empty(): MHRepairKit.stop_charging()
		_charge_from = ""
		_charge_drawn = 0.0
		_short_said = false
		return
	if _charge_from != str(source.name):
		_charge_from = str(source.name)
		_charge_drawn = 0.0
		_short_said = false
		MHNotices.post("info", "Jump pack charging", "Plugged in at %s: %d of %d charges, %.1f kWh each from its batteries." % [_charge_from, MHRepairKit.jump_charges, MHRepairKit.jump_capacity, MHRepairKit.CHARGE_KWH], "log")
	match MHRepairKit.charge_tick(delta, source.draw):
		"charged": _charge_drawn += MHRepairKit.CHARGE_KWH
		"short":
			if not _short_said:
				_short_said = true
				MHNotices.post("warn", "Jump pack not charging", "%s can't spare it: its batteries are too low. It'll go on once they've charged." % _charge_from.capitalize(), "log")

static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

# ---------- GAR-Y finds you (beat 3) ----------

func _gary_tick(delta: float) -> void:
	if _gary_moment >= 0.0:
		_hold_on_gary(delta)
		return
	if gary_arrived: return
	var player := world.get("player") as Node3D
	var step: Node = world.get("first_step")
	if player == null or step == null or not bool(step.get("done")) or player.has_meta("first_step"): return
	_out_for += delta
	if _out_for > 6.0:
		var radio: Node = world.get("radio")
		if radio != null: radio.ring("oo_landed")
	var g := world.get("scout_rover") as Node3D
	if g == null and _out_for >= GARY_AFTER: g = gary_comes()
	if g != null and _flat(g.global_position, player.global_position) < GARY_NEAR: _start_gary_moment()

## He was never placed in front of you: he starts out of your sight, about
## 180 m off, behind you or hidden below a rise (eastward, the Deep Station's
## way, when there's a choice), and drives in to find you, lamp on. Playtest
## 1 Dec: placed in view, he "just appeared out of nowhere".
func gary_comes() -> Node3D:
	var player := world.get("player") as Node3D
	if player == null or not world.has_method("meet_gary"): return null
	var eye := player.global_position + Vector3.UP * 1.6
	var camera := player.get_node_or_null("Head/Camera3D") as Camera3D
	var look := -(camera.global_basis.z if camera != null else player.global_basis.z)
	look.y = 0.0
	look = look.normalized() if look.length() > .01 else Vector3.FORWARD
	var best := Vector3.INF
	var best_score := -INF
	for k in 24:
		var a := TAU * float(k) / 24.0
		var dir := Vector3(cos(a), 0, sin(a))
		var p := player.global_position + dir * GARY_FROM
		p.y = MHSiteTerrain.height(p.x, p.z)
		var score := 0.0
		if dir.dot(look) < -.2: score += 2.0          # behind you
		elif dir.dot(look) < .35: score += .8         # off to the side
		if not _clear_sight(eye, p + Vector3.UP * .8): score += 3.0   # below a rise
		score += dir.x * .4                           # the Deep Station's way
		if score > best_score:
			best_score = score
			best = p
	var g: Node3D = world.meet_gary(best + Vector3.UP * .3)
	if g != null and g.has_method("_say"): g._say("curious")
	return g

## Can you see from `from` to `to` over the ground?
static func _clear_sight(from: Vector3, to: Vector3) -> bool:
	for i in range(1, 16):
		var at := from.lerp(to, float(i) / 16.0)
		if MHSiteTerrain.height(at.x, at.z) > at.y: return false
	return true

func _start_gary_moment() -> void:
	gary_arrived = true
	_gary_moment = 0.0
	_skip_held = 0.0
	var player := world.get("player") as Node3D
	if player != null: player.set_meta("ui_freeze", true)
	var g := world.get("scout_rover") as Node3D
	if g != null and g.has_method("_say"): g._say("curious")

func _hold_on_gary(delta: float) -> void:
	_gary_moment += delta
	var player := world.get("player") as Node3D
	var g := world.get("scout_rover") as Node3D
	if player != null and g != null:
		var to := g.global_position - player.global_position
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 1.6))
	if g != null and _gary_moment > 2.5 and _gary_moment - delta <= 2.5 and g.has_method("_say"): g._say("happy")
	_skip_held = _skip_held + delta if Input.is_key_pressed(KEY_SPACE) else 0.0
	if _gary_moment >= GARY_HOLD or _skip_held > .6: _end_gary_moment()

func _end_gary_moment() -> void:
	_gary_moment = -1.0
	var player := world.get("player") as Node3D
	if player != null: player.set_meta("ui_freeze", world.get("monitor") != null)
	var notes: Node = world.get("notes")
	if notes != null: notes.think("not_alone")
	var radio: Node = world.get("radio")
	if radio != null: radio.ring("oo_gary")

func _pad_running() -> void:
	if pad_ran: return
	pad_ran = true
	MHAudio.sfx("ui_confirm", -2.0)
	MHNotices.post("valid", "The beacon's lit", "The pad's batteries are charging off the power unit in the mast's base, and its beacon's calling.", "", 1)
	_ring("oo_depot_running")
	var notes: Node = world.get("notes")
	if notes != null:
		notes.think("depot", "running")
		notes.answer("depot")
	# Out on the plain, Walker 1 gets its fix back (a breath first).
	get_tree().create_timer(3.0).timeout.connect(func() -> void: call_walker(true))

# ---------- the screens ----------

func _open(piece: Node, machine: MHMachine, menu: Callable, lines: Callable, side := Callable()) -> void:
	if world.has_method("_open_live_view") and world.get("player") != null:
		world._open_live_view(VIEW.new().setup(world, piece, machine, menu, lines, side))

func open_pad_screen(piece: Node) -> void:
	_sites_open = false
	_open(piece, pad_power, pad_menu, pad_lines, pad_side)

var _show_heard := false
var _show_manifest := false
var manifest_read := false      # saved: Castle's line has been and gone

## The hab's stores (phase 3; §18, 3 Dec): packed on Earth for the first crew,
## riding in the hab on Walker 1's back, never opened.
const MANIFEST := [
	"HAB 1 · CREW STORES · PACKED ON EARTH",
	"STATUS: SEALED · ABOARD HAB 1 · ON WALKER 1",
	"1 · SPARES · RELAY K4",
	"2 · RATIONS · 30 PACKS · FOR THE FIRST CREW",
	"3 · CREW FIELD KIT · JUMP PACK · LINERS · TAPE · NEUTRON COUNTER",
]

func pad_menu() -> Array:
	if not pad_power.running: return []
	if _sites_open: return sites_menu()
	var out: Array = []
	if not home_down:
		out.append({"label": "Home sites", "run": func() -> void: open_sites()})
	out.append({"label": "Hide the last-heard list" if _show_heard else "Last heard from the outposts", "run": func() -> void:
		_show_heard = not _show_heard
		if _show_heard:
			var notes: Node = world.get("notes")
			if notes != null: notes.think("last_heard")})
	out.append({"label": "Hide the manifest" if _show_manifest else "The hab's stores manifest", "run": func() -> void:
		_show_manifest = not _show_manifest
		if _show_manifest: _read_manifest()})
	out.append({"label": "Library downloaded" if library else "Download the library", "off": library, "run": download_library})
	return out

func _read_manifest() -> void:
	if manifest_read: return
	manifest_read = true
	_ring("oo_manifest")
	var notes: Node = world.get("notes")
	if notes != null: notes.think("last_drop")

## The last-heard list: every outpost's last report, newest first.
func last_heard() -> Array:
	var rows: Array = []
	for o in data.get("outposts", []):
		if bool(o.get("hidden", false)) or bool(o.get("hibernating", false)): continue
		rows.append(o)
	rows.sort_custom(func(a, b): return int(a.quiet) > int(b.quiet))
	var out: Array = []
	for o in rows: out.append("%s · SOL %d · %s" % [str(o.name).to_upper(), int(o.quiet), str(o.get("quiet_time", ""))])
	return out

func pad_lines() -> Array:
	if not pad_power.running: return []
	if _sites_open: return sites_lines()
	var out: Array = home_site_lines()
	if _show_manifest: out += [""] + MANIFEST
	if _show_heard: out += ["", "LAST HEARD"] + last_heard()
	return out

## The pad's library (the robots' yard computer), plugged in with the slate cable: the day-1 basics
## (§15): Quarters, Storage, Workshop and Lab are the base's own; this adds
## its print files (heavy power, lab services, the grow cabinet).
func download_library() -> void:
	if library or not pad_power.running: return
	library = true
	var learned := MHChapterOne.learn_after("depot_library")
	MHAudio.sfx("ui_confirm", -4.0)
	var names: Array = []
	for id in learned: names.append(MHChapterOne.label(str(id)))
	MHNotices.post("valid", "Library downloaded", "The pad's print files are on the slate%s." % ((": " + ", ".join(names)) if not names.is_empty() else ""), "log")

## The home sites, under the pad's own lines: a pointer to the Home sites page.
func home_site_lines() -> Array:
	if not choosing(): return []
	var w := _walker()
	var where := "WALKER 1 WALKING IN" if str(w.state) == "walking" else ("WALKER 1 IN" if str(w.state) == "ready" else "WALKER 1 CARRYING TO SITE " + pad)
	return ["", where + " · YOUR HAB ON ITS BACK", "HOME SITES: ON THIS SCREEN, AND THEIR POSTS ARE LIT"]

# ---------- the Home sites page (3 Dec playtest) ----------
# The pad's screen shows the four surveyed sites as soon as the beacon's lit:
# an overhead map (the region's relief, as the landing showed it), and a card
# per site with its post camera's still, the robots' readings, and how far
# Walker 1 and you are from it. Send Walker 1 from here (press twice), or
# walk out and call it from a post. The menu never changes length while it's
# up (2 Dec: lines sliding under the highlight sent Walker 1 blind).

var _sites_open := false
var _site_focus := ""
var _map_tex: Texture2D
const SITE_MAP_MARGIN := 140.0      # metres round the pad and sites on the map

func open_sites() -> void:
	_sites_open = true
	if _site_focus.is_empty(): _site_focus = "A"
	_take_still(_site_focus)

func sites_menu() -> Array:
	var out: Array = []
	for p in pads():
		var id := str(p.id)
		out.append({"label": "Site %s · %s%s" % [id, str(p.name), " · shown" if id == _site_focus else ""], "run": func() -> void:
			_site_focus = id
			_armed = ""
			_take_still(id)})
	var can := not _site_focus.is_empty() and can_call(_site_focus)
	var label := "Send Walker 1 to site %s" % _site_focus
	if armed(_site_focus): label = "Press again: home site %s, for good" % _site_focus
	elif not _site_focus.is_empty() and _site_focus == pad: label = "Walker 1's heading for site %s" % pad
	elif home_down: label = "Home's down"
	out.append({"label": label, "off": not can, "run": func() -> void: call_from_post(_site_focus)})
	out.append({"label": "Back", "run": func() -> void:
		_sites_open = false
		_armed = ""})
	return out

func sites_lines() -> Array:
	var w := _walker()
	var out: Array = ["", "HOME SITES · SURVEYED BEFORE THE SILENCE"]
	if w != null:
		match str(w.state):
			"stalled": out.append("WALKER 1 · NO BEACON FIX")
			"walking": out.append("WALKER 1 · WALKING IN · YOUR HAB ON ITS BACK")
			"ready": out.append("WALKER 1 · AT THE PAD · YOUR HAB ON ITS BACK")
			"carrying", "lowering": out.append("WALKER 1 · CARRYING YOUR HAB TO SITE " + pad)
			_: out.append("WALKER 1 · " + str(w.state).to_upper())
	var p := _pad(_site_focus)
	if p.is_empty(): return out
	var at := pad_spot(_site_focus)
	out.append("")
	out.append("[b]HOME SITE %s · %s[/b]" % [_site_focus, str(p.name).to_upper()])
	if w != null:
		var m := _flat(w.global_position, at)
		out.append("FROM WALKER 1 · %d M · ABOUT %s" % [roundi(m), _minutes(m / CARRY_SPEED_MS)])
	var you := world.get("player") as Node3D
	if you != null:
		var m := _flat(you.global_position, at)
		out.append("FROM YOU · %d M · ABOUT %s ON FOOT" % [roundi(m), _minutes(m / WALK_SPEED_MS)])
	for line in pad_stats(_site_focus): out.append(str(line).to_upper())
	if _site_focus == pad and home_down: out.append("HOME.")
	elif changed_seen(_site_focus): out.append("YOUR SURVEY LINE: SOFT GROUND UNDER ONE CORNER. IT'S CHANGED.")
	else: out.append("LAST SURVEYED BEFORE SOL %d · THE GROUND MAY HAVE CHANGED SINCE" % int((data.get("walker", {}) as Dictionary).get("quiet", -707)))
	return out

const CARRY_SPEED_MS := 3.0   # Walker 1 with the hab (scripts/walker.gd CARRY_SPEED)
const WALK_SPEED_MS := 5.0    # you, on foot (scripts/player.gd WALK_SPEED)

static func _minutes(seconds: float) -> String:
	var m := roundi(seconds / 60.0)
	return "A MINUTE" if m <= 1 else "%d MIN" % m

## A site's readings: the ground (sun, nights, ice, slope), the robots' cores, the trade.
func pad_stats(id: String) -> Array:
	var p := _pad(id)
	if p.is_empty(): return []
	var at := to_world(p.at)
	var out: Array = []
	var map: Node = world.get("region_map")
	var buried := not (p.get("ice", []) as Array).is_empty()
	if map != null and map.has_method("site_check"):
		var words := str(map.site_check(Vector2(at.x, at.z)).words)
		# Buried ice doesn't show in the ground's own units: the robots'
		# survey cored it (data/outposts.json pads[].ice).
		if buried: words = RegEx.create_from_string("ice \\d+% near").sub(words, "ice buried near")
		out.append(words)
	if buried: out.append("Survey cores: ice under the dust, 40 to 90 m from the post. Nothing on the surface shows it.")
	out.append("Good: %s · Cost: %s" % [str(p.good), str(p.cost)])
	return out

## The page's right half: the overhead map, then the focused site's camera.
func pad_side() -> Dictionary:
	if not _sites_open or not pad_power.running: return {}
	return {"draw": _draw_sites}

func _draw_sites(c: Control) -> void:
	var font := ThemeDB.fallback_font
	var ink := Color(.45, .95, .65)
	var dim := Color(.3, .55, .42)
	var amber := Color(1.0, .7, .3)
	# ---- the map: a square across the top ----
	var side := c.size.x
	var square := Rect2(Vector2.ZERO, Vector2(side, side * .78))
	c.draw_rect(square, Color(.02, .05, .04))
	var o := Vector2.ZERO
	var map: Node = world.get("region_map")
	if map != null: o = map.origin()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var pts: Array = [Vector2(float(data.depot.at[0]), float(data.depot.at[1]))]
	for p in pads(): pts.append(Vector2(float(p.at[0]), float(p.at[1])))
	for v: Vector2 in pts:
		lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.y))
		hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.y))
	lo -= Vector2.ONE * SITE_MAP_MARGIN
	hi += Vector2.ONE * SITE_MAP_MARGIN
	# Fit the area to the map's shape, keeping metres square.
	var view := Rect2(lo, hi - lo)
	var aspect := square.size.x / square.size.y
	if view.size.x / view.size.y < aspect:
		var w := view.size.y * aspect
		view = Rect2(view.position - Vector2((w - view.size.x) * .5, 0), Vector2(w, view.size.y))
	else:
		var h := view.size.x / aspect
		view = Rect2(view.position - Vector2(0, (h - view.size.y) * .5), Vector2(view.size.x, h))
	var to_map := func(region: Vector2) -> Vector2: return square.position + (region - view.position) / view.size.x * square.size.x
	var from_world := func(v: Vector3) -> Vector2: return to_map.call(Vector2(v.x + o.x, v.z + o.y))
	if _map_tex == null:
		var RT := MHSiteTerrain.RegionTerrain
		var id := str(RT.meta().get("id", ""))
		var detail := RT.DIRECTORY + id + "/map_detail.jpg"
		_map_tex = load(detail if ResourceLoader.exists(detail) else RT.DIRECTORY + id + "/map.png") as Texture2D
	if _map_tex != null:
		var half := float(MHSiteTerrain.RegionTerrain.meta().get("half", 3072.0))
		var per_metre := _map_tex.get_width() / (half * 2.0)
		c.draw_texture_rect_region(_map_tex, square, Rect2((view.position + Vector2(half, half)) * per_metre, view.size * per_metre), Color(.55, .8, .62, .75))
	c.draw_rect(square, dim, false, 2.0)
	# The pad and its beacon.
	var pad_at: Vector2 = from_world.call(depot_spot())
	c.draw_circle(pad_at, 9.0, Color(0, 0, 0, .5))
	c.draw_arc(pad_at, 9.0, 0, TAU, 24, amber, 2.5)
	_map_label(c, font, "PAD", pad_at + Vector2(13, 6), amber)
	# The sites.
	var w := _walker()
	for p in pads():
		var id := str(p.id)
		var at: Vector2 = from_world.call(pad_spot(id))
		var focus := id == _site_focus
		var chosen := id == pad
		var colour := Color.WHITE if focus else ink
		if chosen: c.draw_circle(at, 13.0, Color(ink, .45))
		c.draw_arc(at, 13.0, 0, TAU, 32, colour, 3.0 if focus else 2.0)
		c.draw_string(font, at + Vector2(-6, 7), id, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, colour)
		if focus: _map_label(c, font, str(p.name).to_upper(), at + Vector2(18, -10), colour)
	# Walker 1, and where it's heading.
	if w != null:
		var wat: Vector2 = from_world.call(w.global_position)
		if not pad.is_empty() and not home_down:
			_dashed(c, wat, from_world.call(pad_spot(pad)), ink)
		c.draw_rect(Rect2(wat - Vector2(6, 6), Vector2(12, 12)), amber if fmod(Time.get_ticks_msec() / 1000.0, 1.0) < .6 else Color(amber, .4))
		_map_label(c, font, "WALKER 1", wat + Vector2(10, 18), amber)
	# You.
	var you := world.get("player") as Node3D
	if you != null:
		var yat: Vector2 = from_world.call(you.global_position)
		var fwd := Vector2(-sin(you.rotation.y), -cos(you.rotation.y))
		var right := Vector2(-fwd.y, fwd.x)
		c.draw_colored_polygon(PackedVector2Array([yat + fwd * 10.0, yat - fwd * 6.0 + right * 6.0, yat - fwd * 6.0 - right * 6.0]), Color.WHITE)
	# North and a scale bar.
	var north := square.position + Vector2(square.size.x - 22, 26)
	c.draw_colored_polygon(PackedVector2Array([north + Vector2(0, -12), north + Vector2(6, 6), north + Vector2(-6, 6)]), ink)
	_map_label(c, font, "N", north + Vector2(-5, 26), ink)
	var scale := square.size.x / view.size.x
	var foot := square.position + Vector2(14, square.size.y - 14)
	c.draw_line(foot, foot + Vector2(200.0 * scale, 0), ink, 3.0)
	_map_label(c, font, "200 M", foot + Vector2(200.0 * scale + 6, 6), ink)
	# ---- the camera still, below ----
	var shot := Rect2(Vector2(0, square.size.y + 16), Vector2(side, c.size.y - square.size.y - 16))
	c.draw_rect(shot, Color(.02, .05, .04))
	var still: Texture2D = _cam_view.get_texture() if _cam_view != null else null
	if still != null:
		var img := Vector2(still.get_width(), still.get_height())
		var fit := minf(shot.size.x / img.x, (shot.size.y - 28.0) / img.y)
		var r := Rect2(shot.position + Vector2((shot.size.x - img.x * fit) * .5, 28), img * fit)
		c.draw_texture_rect(still, r, false, Color(.85, 1.0, .9))
	else:
		c.draw_string(font, shot.position + Vector2(16, shot.size.y * .55), "CAMERA · RECEIVING", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, dim)
	c.draw_string(font, shot.position + Vector2(4, 20), "POST CAMERA · SITE %s · A / D TURN" % _site_focus, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, dim)
	c.draw_rect(shot, dim, false, 2.0)

func _map_label(c: Control, font: Font, text: String, at: Vector2, colour: Color) -> void:
	c.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color(0, 0, 0, .85))
	c.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, colour)

func _dashed(c: Control, a: Vector2, b: Vector2, colour: Color) -> void:
	var d := b - a
	var n := maxi(1, int(d.length() / 10.0))
	for i in n:
		if i % 2 == 0: c.draw_line(a + d * (float(i) / n), a + d * (float(i + 1) / n), colour, 2.0)

## The site post's camera, live while the page is up (3 Dec playtest: "let
## the player get a good view of the site"): on the mast's head, panning
## slowly round from there across the site and the land past it (not looking
## in at its own mast); A and D (or the arrows) turn it.
var _cam_view: SubViewport
var _cam: Camera3D
var _cam_yaw := 0.0
var _cam_held := 0.0          # seconds since you last turned it: it waits, then drifts on
const CAM_HEIGHT := 4.0       # the lamp mast's head
const CAM_DIP := -.12         # looking a little down, across the ground
const CAM_DRIFT := .12        # rad/s on its own
const CAM_TURN := 1.1         # rad/s while you hold A or D

func _take_still(id: String) -> void:
	if id.is_empty() or DisplayServer.get_name() == "headless": return
	if _cam_view == null or not is_instance_valid(_cam_view):
		_cam_view = SubViewport.new()
		_cam_view.size = Vector2i(800, 450)
		_cam_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_cam_view.world_3d = world.get_viewport().world_3d
		_cam = Camera3D.new()
		_cam.fov = 60.0
		_cam.far = 4000.0
		_cam_view.add_child(_cam)
		add_child(_cam_view)
		_cam.current = true
	# Start looking away from the pad, the way you'd face arriving from it.
	var away := pad_spot(id) - depot_spot()
	_cam_yaw = atan2(away.x, away.z)
	_cam_held = 0.0
	_aim_cam()

func _aim_cam() -> void:
	if _cam == null or _site_focus.is_empty(): return
	var post: Node3D = _pad_posts.get(_site_focus)
	if post == null or not is_instance_valid(post): return
	var eye := post.to_global(Vector3(.5, CAM_HEIGHT, .3))   # just above the lamp, so the mast stays out of shot
	var dir := Vector3(sin(_cam_yaw), CAM_DIP, cos(_cam_yaw))
	_cam.look_at_from_position(eye, eye + dir, Vector3.UP)

## Each frame while the page is up: drift, or turn on A/D; gone when it's down.
func _site_cam_tick(delta: float) -> void:
	if _cam_view == null: return
	var up := _sites_open and world.get("monitor") != null and is_instance_valid(world.get("monitor"))
	if not up:
		_cam_view.queue_free()
		_cam_view = null
		_cam = null
		return
	var turn := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): turn -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): turn += 1.0
	if turn != 0.0:
		_cam_yaw += turn * CAM_TURN * delta
		_cam_held = 0.0
	else:
		_cam_held += delta
		if _cam_held > 3.0: _cam_yaw += CAM_DRIFT * delta
	_aim_cam()

## Walker 1's waiting for a home site (or walking one you can still change).
func choosing() -> bool:
	var w := _walker()
	if w == null or home_down: return false
	# From the moment it stands (3 Dec playtest): it walks straight to your pick.
	return (str(w.state) in ["walking", "ready"] and pad.is_empty()) or str(w.state) == "carrying"

## You can call Walker 1 from this site's post now.
func can_call(id: String) -> bool:
	return choosing() and id != pad

var _armed := ""          # the post you've pressed once: press again to confirm
var _armed_until := 0.0

## E at a post: the first press asks, the second sends it (home for good).
func call_from_post(id: String) -> bool:
	if not can_call(id): return false
	var now := Time.get_ticks_msec() / 1000.0
	if _armed != id or now > _armed_until:
		_armed = id
		_armed_until = now + 8.0
		MHAudio.sfx("ui_hover", -4.0)
		return true
	_armed = ""
	return choose_pad(id)

func armed(id: String) -> bool:
	return _armed == id and Time.get_ticks_msec() / 1000.0 <= _armed_until

## The posts' lamps follow the choice (from the 0.5 s check).
func _refresh_posts() -> void:
	var on := choosing()
	for id in _pad_posts:
		var post: Node = _pad_posts[id]
		if is_instance_valid(post): post.set_lit(on and str(id) != pad, str(id) == pad and not home_down)

# ---------- the pad and the set-down ----------

## Send Walker 1 with the hab to pad `id`: the core and its airlock go in the
## plan there, the airlock facing the landing pad, and it walks.
func choose_pad(id: String) -> bool:
	var w := _walker()
	var builder: Node = world.get("builder")
	var at := pad_spot(id)
	if w == null or builder == null or is_inf(at.x) or not str(w.state) in ["walking", "ready", "carrying"] or id == pad: return false
	# Changed your mind while it walks: the plan at the old site goes.
	var redirect := str(w.state) == "carrying"
	if redirect:
		var keep: Array = (builder.zones as Array).filter(func(z): return str(z.get("base", "")) != str(w.base_id))
		builder.zones.clear()
		builder.zones.append_array(keep)
	pad = id
	var toward := depot_spot() - at
	var dir := Vector2i(signi(roundi(toward.x)), 0) if absf(toward.x) > absf(toward.z) else Vector2i(0, signi(roundi(toward.z)))
	if dir == Vector2i.ZERO: dir = Vector2i(0, 1)
	var cell := float(builder.CELL)
	var centre := Vector2i(roundi(at.x / cell), roundi(at.z / cell))
	var size: Vector2i = BUILD_RULES.MODULE_CELLS if dir.y != 0 else Vector2i(BUILD_RULES.MODULE_CELLS.y, BUILD_RULES.MODULE_CELLS.x)
	var start := centre - Vector2i(size.x / 2, size.y / 2)
	var cells: Array = []
	for x in size.x:
		for z in size.y: cells.append(start + Vector2i(x, z))
	var mid := Vector2i(start.x + (size.x - 1) / 2, start.y + (size.y - 1) / 2)
	var airlock := Vector2i(start.x + size.x if dir.x > 0 else (start.x - 1 if dir.x < 0 else mid.x),
		start.y + size.y if dir.y > 0 else (start.y - 1 if dir.y < 0 else mid.y))
	var middle := Vector2.ZERO
	for c in cells: middle += Vector2(c.x, c.y) * cell
	middle /= float(cells.size())
	w.state = "parked"
	builder.found_base(str(w.base_id), middle)
	if redirect: builder.habitat_base_y = float(builder.bases[str(w.base_id)].y)
	builder.airlock_direction = dir
	var core := _place(builder, "general", cells, dir, str(w.base_id))
	core["carried"] = true
	core["cost"] = 0
	_place(builder, "airlock", [airlock], dir, str(w.base_id))
	builder.set("_history", [])   # set down for good: undo never takes it back
	builder._rebuild()
	w.deliver(core)
	MHAudio.sfx("place", -4.0)
	var notes: Node = world.get("notes")
	if notes != null: notes.answer("choose_pad")
	MHNotices.post("info", "Walker 1's turning round" if redirect else "Walker 1's walking", "To home site %s with your hab. It's a slow walk: keep up, or meet it there. Until it sets the hab down, you can still call it from another lit post." % id, "", 1)
	_refresh_posts()
	var view: Node = world.get("monitor")
	if view != null and view.has_method("close_now"): view.close_now()
	return true

func _place(builder: Node, kind: String, cells: Array, dir: Vector2i, base := "w1") -> Dictionary:
	if builder.zones.is_empty(): builder.habitat_base_y = builder._proposed_base_y(cells)
	var zone := {"kind": kind, "cells": cells, "door_direction": dir, "cost": 0, "base": base}
	builder.zones.append(zone)
	return zone

func _home_set_down() -> void:
	home_down = true
	_place_cabinet()
	if pad == _changed_pad():
		MHNotices.post("warn", "It settled", "The hab sank a little on the soft side as the walker let go. It leans, just slightly. Something to shore up later.", "log")
	_place_crates()
	MHNotices.post("valid", "Home's down", "Your hab's on home site %s for good, its three crates of stores inside. Walker 1's heading back to the landing pad to haul cargo." % pad, "", 1)
	_ring("oo_home_down")
	var notes: Node = world.get("notes")
	if notes != null:
		notes.think("home_down")
		notes.answer("home_down")

# ---------- the hab's stores ----------

const CRATES := [
	{"id": "spares", "title": "Spares crate"},
	{"id": "rations", "title": "Rations crate"},
	{"id": "kit", "title": "Crew field kit crate"},
]

## The crates still sealed, along the hab's long wall (once it's down).
func _place_crates() -> void:
	var builder: Node = world.get("builder")
	if builder == null: return
	var core: Dictionary = BUILD_RULES.module_zone(builder, "w1")
	if core.is_empty(): return
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for c in core.cells:
		lo = Vector2(minf(lo.x, c.x), minf(lo.y, c.y))
		hi = Vector2(maxf(hi.x, c.x), maxf(hi.y, c.y))
	var cell := float(builder.CELL)
	var centre := (lo + hi) * .5 * cell
	var long_z := (hi.y - lo.y) >= (hi.x - lo.x)
	var along := Vector2(0, 1) if long_z else Vector2(1, 0)
	var across := Vector2(1, 0) if long_z else Vector2(0, 1)
	var wall := ((hi.x - lo.x) if long_z else (hi.y - lo.y)) * .5 * cell + cell * .5
	var floor_y := float(core.get("y", builder.habitat_base_y))
	for i in CRATES.size():
		var spec: Dictionary = CRATES[i]
		var id := str(spec.id)
		if not crate_sealed(id) or (_crates.has(id) and is_instance_valid(_crates[id])): continue
		var spot := centre + across * (wall - .7) + along * (i - 1) * 1.3
		var crate: StaticBody3D = HAB_CRATE.new()
		world.add_child(crate)
		crate.setup(self, id, str(spec.title))
		crate.global_position = Vector3(spot.x, floor_y, spot.y)
		crate.rotation.y = atan2(across.x, across.y)   # its front faces into the room
		_crates[id] = crate

## This crate's still to be emptied (an old save's half-taken ration stack counts).
func crate_sealed(id: String) -> bool:
	if id == "rations": return not opened.has(id) or rations_left > 0
	return not opened.has(id)

## What's in a crate, for its equipment list: [{name, text}].
func crate_items(id: String) -> Array:
	match id:
		"spares":
			return [{"name": "Relay K4, sealed in its bag", "text": "A good relay for any machine with a burnt one. Goes in your pocket."}]
		"rations":
			return [{"name": "%d ration packs" % rations_left, "text": "About a fortnight's food. They go on the shelf by the grow cabinet."}]
		"kit":
			return [
				{"name": "Crew jump pack, five charges, full", "text": "Replaces the small pack on your belt: more charges to wake dead machines."},
				{"name": "Neutron counter", "text": "Clips into the corer's probe."},
				{"name": "Tie-downs, spare liners, a tape roll", "text": "Odds and ends for the field."},
			]
	return []

## "Take it all" on a crate's list: it's yours and the crate's gone.
func crate_taken(id: String) -> void:
	if not crate_sealed(id): return
	if not opened.has(id): opened.append(id)
	match id:
		"spares":
			MHRepairKit.add_part("relay")
		"rations":
			var pod: Node = world.get("lifepod")
			if pod != null: pod.rations += rations_left
			rations_left = 0
		"kit":
			if MHRepairKit.upgrade_pack(MHRepairKit.PACK_SIZES[1]): MHAudio.sfx("ui_confirm", -6.0)
			var counter: Node = world.get("corer_counter")
			if counter != null: counter.fit()
	MHAudio.sfx("place", -4.0)
	var crate: Node = _crates.get(id)
	if crate != null and is_instance_valid(crate): crate.queue_free()
	_crates.erase(id)

func _ring(section: String) -> void:
	var radio: Node = world.get("radio")
	if radio != null: radio.ring(section)

# ---------- the outposts, dark on the horizon ----------

## A dark stand-in for an outpost (data/outposts.json "shape"), full size,
## for landmarks from day one and the descent's view; null for "none". Real
## outposts replace these as each one is built (later phases).
static func silhouette(shape: String) -> Node3D:
	if shape == "none" or shape.is_empty(): return null
	var root := StaticBody3D.new()
	root.name = "Outpost_" + shape
	var parts: Array = []   # [kind, size/radius..., position, rotation]
	match shape:
		"mast":
			parts = [["cyl", .22, 14.0, Vector3(0, 7, 0)], ["box", Vector3(1.2, .8, 1.2), Vector3(0, 14.2, 0)], ["box", Vector3(2.0, 1.2, 1.4), Vector3(1.6, .6, 0)]]
		"plant":
			parts = [["box", Vector3(14, 6, 9), Vector3(0, 3, 0)], ["cyl", 3.0, 9.0, Vector3(11, 4.5, -2)], ["cyl", 3.0, 9.0, Vector3(11, 4.5, 5)], ["cyl", .6, 16.0, Vector3(-5, 8, -3)], ["box", Vector3(6, 3, 6), Vector3(-10, 1.5, 4)]]
		"fallen_mast":
			parts = [["box", Vector3(3, 2, 3), Vector3(0, 1, 0)], ["cyl", .4, 34.0, Vector3(16, .8, 3), Vector3(0, .2, PI * .5)], ["box", Vector3(2.4, 1.2, 2.4), Vector3(33, 1.0, 6.5)]]
		"array":
			for row in 6:
				for col in 3: parts.append(["box", Vector3(18, .12, 3.2), Vector3((col - 1) * 20.0, 1.6, (row - 2.5) * 7.0), Vector3(deg_to_rad(-22), 0, 0)])
			parts.append(["box", Vector3(5, 3, 4), Vector3(-34, 1.5, 0)])
		"dome":
			parts = [["dome", 11.0, Vector3.ZERO], ["box", Vector3(6, 3.5, 5), Vector3(13, 1.75, 0)]]
		"rig":
			parts = [["box", Vector3(4, 20, 4), Vector3(0, 10, 0)], ["box", Vector3(10, 5, 8), Vector3(7, 2.5, 0)], ["cyl", 2.5, 6.0, Vector3(-6, 3, 4)]]
		"sheds":
			parts = [["box", Vector3(14, 6, 10), Vector3(0, 3, 0)], ["box", Vector3(14, 6, 10), Vector3(17, 3, 0)], ["box", Vector3(10, 4, 8), Vector3(8, 2, 15)]]
		"depot":
			parts = [["cyl", 7.0, .3, Vector3(0, .15, 0)], ["box", Vector3(4, 2.8, 3), Vector3(12, 1.4, 0)], ["cyl", .12, 9.0, Vector3(-10, 4.5, -5)]]
		_: return null
	for p in parts:
		match str(p[0]):
			"box":
				var at: Vector3 = p[2]
				var rot: Vector3 = p[3] if p.size() > 3 else Vector3.ZERO
				MHStandIn.box(root, p[1], at, "graphite", rot)
				var shape_node := MHStandIn.collider(root, p[1], at)
				shape_node.rotation = rot
			"cyl":
				var at: Vector3 = p[3]
				var rot: Vector3 = p[4] if p.size() > 4 else Vector3.ZERO
				MHStandIn.cylinder(root, float(p[1]), float(p[2]), at, "graphite", rot)
				var shape_node := MHStandIn.collider(root, Vector3(float(p[1]) * 2.0, float(p[2]), float(p[1]) * 2.0), at)
				shape_node.rotation = rot
			"dome":
				var at: Vector3 = p[2]
				var mi := MeshInstance3D.new()
				var sphere := SphereMesh.new()
				sphere.radius = float(p[1])
				sphere.height = float(p[1])
				sphere.is_hemisphere = true
				mi.mesh = sphere
				mi.material_override = MHStandIn.mat("glass")
				mi.position = at
				root.add_child(mi)
				MHStandIn.collider(root, Vector3(float(p[1]) * 1.6, float(p[1]) * .9, float(p[1]) * 1.6), at + Vector3(0, float(p[1]) * .45, 0))
	return root

var _silhouettes: Array = []

func _build_silhouettes() -> void:
	for o in data.get("outposts", []):
		if bool(o.get("hidden", false)) or str(o.id) == "depot": continue
		var shape := silhouette(str(o.get("shape", "none")))
		if shape == null: continue
		world.add_child(shape)
		shape.global_position = to_world(o.at)
		shape.rotation.y = float(hash(str(o.id)) % 628) / 100.0
		_silhouettes.append(shape)

# ---------- the pads ----------

## The robots' old survey stakes at each pad: four corner stakes and a post
## with the survey plate. At the post you read the ground (region_map.site_check).
func _build_pads() -> void:
	for p in pads():
		var id := str(p.id)
		var at := to_world(p.at)
		var post := PadPost.new()
		post.opening = self
		post.id = id
		post.name = "Pad_" + id
		world.add_child(post)
		post.global_position = at
		MHStandIn.cylinder(post, .05, 1.4, Vector3(0, .7, 0), "frame")
		MHStandIn.box(post, Vector3(.3, .22, .03), Vector3(0, 1.3, -.06), "shell")
		MHStandIn.collider(post, Vector3(.3, 1.4, .3), Vector3(0, .7, 0))
		# Its locator chip: weak, for the Signal lens (scripts/slate_lens.gd).
		var chips: Dictionary = data.get("pad_chips", {})
		post.add_to_group("signal_source")
		post.set_meta("signal_id", "pad_" + id)
		post.set_meta("signal_name", "Pad %s's locator chip" % id)
		post.set_meta("signal_power", float(chips.get("power_dbm", -52.0)))
		post.set_meta("signal_range", float(chips.get("range_m", 380.0)))
		# A simple frame to scan.
		post.add_to_group("scannable")
		post.set_meta("scan_id", "pad_post")
		post.set_meta("scan_name", "Pad survey post")
		var g := float((data.get("site_grade", {}) as Dictionary).get("half", 30.0))
		for corner in [Vector2(-g, -g), Vector2(g, -g), Vector2(-g, g), Vector2(g, g)]:
			var stake := Node3D.new()
			post.add_child(stake)
			var c := Vector3(at.x + corner.x, 0, at.z + corner.y)
			stake.global_position = Vector3(c.x, MHSiteTerrain.height(c.x, c.z), c.z)
			MHStandIn.cylinder(stake, .03, .6, Vector3(0, .3, 0), "orange")
		# Its lamp: a tall mast with an amber head, lit while you're choosing,
		# so the four sites can be seen from the pad.
		var mast := Node3D.new()
		mast.name = "Lamp"
		post.add_child(mast)
		mast.position = Vector3(.5, 0, .3)
		MHStandIn.cylinder(mast, .04, 3.6, Vector3(0, 1.8, 0), "frame")
		post.head = MHStandIn.lamp(mast, Vector3(0, 3.7, 0), .16)
		post.light = OmniLight3D.new()
		post.light.light_color = Color("#ffb04a")
		post.light.omni_range = 14.0
		post.light.position = Vector3(0, 3.7, 0)
		post.light.visible = false
		mast.add_child(post.light)
		post.set_meta("landmark_label", "SITE " + id)
		_pad_posts[id] = post

# ---------- the lost survey drone (phase 3) ----------

var drone_card := false         # saved: its data card's in your pocket

## A robots' survey drone that came down out on the plain. Its locator still
## pings: the Signal lens's first far source. Stand-in until its model.
func _build_lost_drone() -> void:
	var spec: Dictionary = data.get("lost_drone", {})
	if spec.is_empty(): return
	var wreck := LostDrone.new()
	wreck.opening = self
	wreck.name = "LostDrone"
	world.add_child(wreck)
	wreck.global_position = to_world(spec.at)
	wreck.rotation = Vector3(deg_to_rad(9.0), .8, deg_to_rad(-14.0))
	MHStandIn.box(wreck, Vector3(.5, .14, .5), Vector3(0, .12, 0), "white_painted")    # the body
	for k in 4:   # rotor arms, one snapped
		var a := k * TAU / 4.0 + PI / 4.0
		var arm := Vector3(cos(a), 0, sin(a))
		var length := .32 if k == 1 else .55
		MHStandIn.box(wreck, Vector3(length, .03, .04), arm * (.25 + length * .5) + Vector3(0, .14, 0), "frame", Vector3(0, -a, 0))
		if k != 1: MHStandIn.cylinder(wreck, .2, .02, arm * (.25 + length) + Vector3(0, .17, 0), "graphite")
	MHStandIn.box(wreck, Vector3(.12, .06, .12), Vector3(0, .22, 0), "dark_alloy")   # the sensor head
	var lamp := MHStandIn.lamp(wreck, Vector3(.18, .2, .18), .03)
	MHStandIn.set_lamp(lamp, "off" if drone_card else "amber")
	wreck.lamp = lamp
	MHStandIn.collider(wreck, Vector3(1.1, .3, 1.1), Vector3(0, .15, 0))
	wreck.add_to_group("signal_source")
	wreck.set_meta("signal_id", "lost_drone")
	wreck.set_meta("signal_name", "A survey drone's locator")
	wreck.set_meta("signal_power", float(spec.get("power_dbm", -36.0)))
	wreck.set_meta("signal_range", float(spec.get("range_m", 1600.0)))
	wreck.set_meta("signal_off", drone_card)

# ---------- the water story's exposures (phase 3) ----------

## Rock colours as they'd look in the field: what the eye sees before the
## Spectrum lens says what they are.
const EXPOSURE_TINTS := {
	"gypsum": Color("#e6ddcc"), "chloride": Color("#d9d2c4"), "jarosite": Color("#c9a24a"),
	"fe_clay": Color("#7d7656"), "siderite": Color("#9a7b5a"), "mg_carbonate": Color("#cfc6b2"),
	"mn_oxide": Color("#3b3430"),
}

## Outcrops of the water story's rocks (data/outposts.json "exposures"):
## low lumps or a flat crust, each a placed rock (MHSamples.placed_rocks) so
## the Spectrum lens, the hammer and the Lab all agree on what it is.
func _build_exposures() -> void:
	var tools: Node = world.get("sample_tools")
	for e in (data.get("exposures", {}) as Dictionary).get("list", []):
		var at := to_world(e.at)
		var size := float(e.get("size", 2.0))
		var rock := str(e.rock)
		var centre := Vector2(at.x, at.z)
		for k in range(MHSamples.placed_rocks.size() - 1, -1, -1):
			if (MHSamples.placed_rocks[k][0] as Vector2).distance_to(centre) < .5: MHSamples.placed_rocks.remove_at(k)
		MHSamples.placed_rocks.append([centre, size * .6, rock])
		if tools != null and tools.has_method("add_rock"): tools.add_rock(centre, size * .5)
		var body := StaticBody3D.new()
		body.name = "Exposure_" + rock
		body.add_to_group("water_exposure")
		world.add_child(body)
		body.global_position = at
		var material := StandardMaterial3D.new()
		material.albedo_color = EXPOSURE_TINTS.get(rock, Color("#8a6a50"))
		material.roughness = 1.0
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(rock)
		var flat := bool(e.get("flat", false))
		for i in (7 if flat else 5):
			var mi := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			var r := size * rng.randf_range(.22, .4)
			sphere.radius = r
			sphere.height = r * (.18 if flat else rng.randf_range(.7, 1.1))
			sphere.radial_segments = 10
			sphere.rings = 5
			mi.mesh = sphere
			mi.material_override = material
			var off := Vector2(rng.randf_range(-.5, .5), rng.randf_range(-.5, .5)) * size * .6
			var y := MHSiteTerrain.height(at.x + off.x, at.z + off.y) - at.y
			mi.position = Vector3(off.x, y + sphere.height * (.15 if flat else .3), off.y)
			mi.rotation = Vector3(rng.randf_range(-.25, .25), rng.randf() * TAU, rng.randf_range(-.25, .25))
			body.add_child(mi)
		MHStandIn.collider(body, Vector3(size, .1 if flat else size * .45, size), Vector3(0, .05 if flat else size * .2, 0))

class LostDrone extends StaticBody3D:
	var opening: Node
	var lamp: MeshInstance3D
	func _ready() -> void:
		set_meta("interaction_target", self)
	func interaction_prompt() -> Dictionary:
		if bool(opening.drone_card):
			if not MHRepairKit.cell_drained("lost_drone"):
				if MHRepairKit.pack_full(): return {"label": "Survey drone · its cell's still holding charge · the jump pack's full"}
				return {"label": "Survey drone · its cell's still holding charge", "primary": "Drain its cell into the jump pack"}
			return {"label": "Survey drone · down on the plain · its card's in your pocket, its cell drained"}
		return {"label": "Survey drone · down on the plain · a rotor arm snapped · its locator still blinking", "primary": "Pull its data card"}
	func interact(_actor: Node = null) -> bool:
		if bool(opening.drone_card): return opening.drain_cell("lost_drone", "the drone's")
		return opening.take_drone_card(self)
	func signal_found() -> void:
		var notes: Node = opening.world.get("notes")
		if notes != null: notes.think("lost_drone")

func take_drone_card(wreck: Node) -> bool:
	if drone_card: return false
	drone_card = true
	wreck.set_meta("signal_off", true)
	if wreck.get("lamp") != null: MHStandIn.set_lamp(wreck.lamp, "off")
	MHAudio.sfx("remove", -4.0)
	MHNotices.post("valid", "Drone's data card", "Its last flight log, in your pocket: it was surveying round the landing pad when it went quiet on sol -702, five sols after the pad itself. Its locator's off now.", "log")
	var notes: Node = world.get("notes")
	if notes != null: notes.answer("lost_drone")
	return true

## A wreck's or a lost drone's cell, drained into the jump pack once (§17).
func drain_cell(cell_id: String, whose: String) -> bool:
	var got := MHRepairKit.drain_cell(cell_id)
	if got <= 0:
		MHAudio.sfx("invalid", -8.0)
		return false
	MHAudio.sfx("ui_confirm", -6.0)
	MHNotices.post("valid", "Cell drained", "%d charge%s out of %s cell: %d of %d in the jump pack. It's flat now." % [got, "" if got == 1 else "s", whose, MHRepairKit.jump_charges, MHRepairKit.jump_capacity], "log")
	return true

class PadPost extends StaticBody3D:
	var opening: Node
	var id := ""
	var head: MeshInstance3D
	var light: OmniLight3D
	var _lit := false
	var _clock := 0.0
	func _ready() -> void:
		set_meta("interaction_target", self)
		set_process(false)
	func interaction_prompt() -> Dictionary:
		var p := {"label": opening.pad_reading(id)}
		if opening.can_call(id):
			if opening.armed(id): p["primary"] = "Press again: Walker 1 sets your hab down here, home for good"
			else: p["primary"] = "Call Walker 1 here" if str(opening.pad).is_empty() else "Call Walker 1 here instead"
		return p
	func interact(_actor: Node = null) -> bool:
		return opening.call_from_post(id)
	## Lit: amber, pulsing, on the compass. `chosen`: steady, where it's heading.
	func set_lit(on: bool, chosen := false) -> void:
		var want := on or chosen
		if want == _lit and not chosen: return
		_lit = want
		if want: add_to_group("landmark")
		elif is_in_group("landmark"): remove_from_group("landmark")
		if light != null: light.visible = want
		if head != null: MHStandIn.set_lamp(head, "amber" if want else "off")
		set_process(on and not chosen)
	func _process(delta: float) -> void:
		_clock += delta
		if light != null: light.light_energy = 1.2 + 1.4 * maxf(0.0, sin(_clock * 3.0))

func _pad(id: String) -> Dictionary:
	for p in pads():
		if str(p.id) == id: return p
	return {}

func _changed_pad() -> String:
	for p in pads():
		if bool(p.get("changed", false)): return str(p.id)
	return ""

## What the post and the ground say: the trade-off, the readings, how far
## to the landing pad, and (once a survey line has crossed it) the changed ground.
func pad_reading(id: String) -> String:
	var p := _pad(id)
	if p.is_empty(): return ""
	var at := to_world(p.at)
	var text := "Home site %s · %s · %d m to the landing pad" % [id, str(p.name), roundi(_flat(at, depot_spot()))]
	for line in pad_stats(id): text += "\n" + str(line)
	if id == pad and home_down: text += "\nHome."
	elif changed_seen(id): text += "\nThe survey line reads soft ground under one corner: it's changed since the robots surveyed it."
	return text

## The changed pad's soft patch centre, world metres (x, z).
func _soft_patch() -> Vector2:
	var id := _changed_pad()
	if id.is_empty(): return Vector2.INF
	var at := to_world(_pad(id).at)
	return Vector2(at.x + 5.0, at.z - 4.0)

## The soft patch under the changed pad, as the survey line reads it (0-1).
func soft_ground(p: Vector2) -> float:
	var patch := _soft_patch()
	if is_inf(patch.x): return 0.0
	return 1.0 - smoothstep(SOFT_RADIUS * .5, SOFT_RADIUS, p.distance_to(patch))

## Has a survey line crossed the changed pad's soft patch?
func changed_seen(id: String) -> bool:
	if id != _changed_pad(): return false
	var line: Node = world.get("_survey")
	var patch := _soft_patch()
	if line == null or is_inf(patch.x): return false
	for l in line.lines:
		var a := Vector2(float(l.a[0]), float(l.a[1]))
		var b := Vector2(float(l.b[0]), float(l.b[1]))
		var ab := b - a
		var t := 0.0 if ab.length_squared() < .001 else clampf((patch - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		if patch.distance_to(a + ab * t) < SOFT_RADIUS: return true
	return false

# ---------- home: the grow cabinet, rations, the first night, sol 2 ----------

## The grow cabinet stands at the core's far end from the airlock, facing in.
func _place_cabinet() -> void:
	if cabinet != null and is_instance_valid(cabinet): return
	var builder: Node = world.get("builder")
	if builder == null: return
	var core: Dictionary = BUILD_RULES.module_zone(builder, "w1")
	if core.is_empty(): return
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for c in core.cells:
		lo = Vector2(minf(lo.x, c.x), minf(lo.y, c.y))
		hi = Vector2(maxf(hi.x, c.x), maxf(hi.y, c.y))
	var cell := float(builder.CELL)
	var centre := (lo + hi) * .5 * cell
	var long_z := (hi.y - lo.y) >= (hi.x - lo.x)
	var half := ((hi.y - lo.y) if long_z else (hi.x - lo.x)) * .5 * cell + cell * .5
	var dir: Vector2i = core.get("door_direction", Vector2i(0, 1))
	var away := Vector2(0, -signf(dir.y) if dir.y != 0 else -1.0) if long_z else Vector2(-signf(dir.x) if dir.x != 0 else -1.0, 0)
	var spot := centre + away * (half - .8)
	var floor_y := float(core.get("y", builder.habitat_base_y))
	cabinet = GROW_CABINET.new()
	world.add_child(cabinet)
	cabinet.setup(world, _cabinet_state)
	cabinet.global_position = Vector3(spot.x, floor_y, spot.y)
	cabinet.rotation.y = atan2(away.x, away.y)   # its front (-Z) faces into the room

func _home_tick(you: Vector3, notes: Node) -> void:
	if not home_down: return
	var builder: Node = world.get("builder")
	var inside: bool = builder != null and builder.is_inside(you)
	var pod: Node = world.get("lifepod")
	# Rations you carried home go on the grow cabinet's shelf.
	if inside and pod != null and int(pod.rations_carried) > 0:
		pod.rations += int(pod.rations_carried)
		MHNotices.post("valid", "Rations stowed", "%d packs on the shelf by the grow cabinet: %d in all." % [int(pod.rations_carried), int(pod.rations)], "log")
		pod.rations_carried = 0
		MHAudio.sfx("place", -6.0)
	var hour := MHGame.sol_hour
	if inside and (hour >= 19.0 or hour < 5.0): notes.think("first_night")
	# Sol 2: you wake at home, free. GAR-Y waits outside.
	if not sol_two and int(notes.call("_sol")) >= 2 and hour >= 6.0 and hour < 12.0:
		sol_two = true
		notes.answer("first_night")
		notes.think("sol_two")
		_ring("oo_sol_two")
		var g := world.get("scout_rover") as Node3D
		var at := pad_spot(pad)
		if g != null and not is_inf(at.x) and g.has_method("wait_at"):
			var out := at + (depot_spot() - at).normalized() * 12.0
			g.wait_at(Vector3(out.x, MHSiteTerrain.height(out.x, out.z), out.z), at)

# ---------- stuck? Ask Castle (the slate's Notes page) ----------

## The nudge for where you are in the opening: a suggestion, never a marker.
func ask_section() -> String:
	var w := _walker()
	if not pad_power.running:
		if not pad_power.seen.has("screen"): return "oo_ask_screen"
		if pad_power.state_of("conn") == "loose": return "oo_ask_cable"
		if pad_power.wants_precharge(): return "oo_ask_jump"
		return "oo_ask_restart"
	if w != null and str(w.state) == "stalled": return "oo_ask_walker"
	if w != null and str(w.state) in ["walking", "ready", "parked"]: return "oo_ask_pad"
	if w != null and str(w.state) in ["carrying", "lowering"]: return "oo_ask_carry"
	if not sol_two: return "oo_ask_home"
	return "oo_ask_free"

## Castle calls with it (again, if you ask again). False when she's busy or out of contact.
func ask_next() -> bool:
	var radio: Node = world.get("radio")
	if radio == null or not str(radio.playing).is_empty(): return false
	var section := ask_section()
	radio.heard.erase(section)
	radio.ring(section)
	return true

## The slate's repair cards: each machine you've started on, what you've found
## and what it needs (scripts/machine.gd card_lines). [{title, lines}].
func repair_cards() -> Array:
	var out: Array = []
	for m in [pad_power]:
		if m == null: continue
		var lines: Array = (m as MHMachine).card_lines()
		if not lines.is_empty(): out.append({"title": (m as MHMachine).name, "lines": lines})
	return out
