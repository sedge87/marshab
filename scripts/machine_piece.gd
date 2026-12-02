extends StaticBody3D

## One piece of a broken machine you can put your hands on (the repair kit,
## docs/silent-outposts.md §13): its display, its cabinet and breakers, a
## junction box and its lamp, a dusty array, a cracked or loose connector,
## a generator (the landing pad's, docs/silent-outposts.md §17), a frozen
## joint, an access panel, a part in its socket. Its stand-in shape is built
## here from its kind (real-look models come later and keep these pieces as
## named spots). The machine's logic is scripts/machine.gd.
##
## Hand jobs are hold-E (brush, heat, splice, pull, fit, unbolt), slower
## hungry or tired. A job on a live part (machine.live_at) bites: a spark, a
## jolt, and a small glove leak to patch. Safe it first: pull the main breaker.

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const REACH := 3.2
const SOLAR_MODEL := preload("res://assets/showcase_modules/mh_solar_array.glb")
const WEATHER_WEAR := preload("res://scripts/weather_wear.gd")
const FIELD_KIT := preload("res://scripts/field_kit.gd")
const SOLAR_DUST := .8          # a buried string's dust on the cells' overlay
const SOLAR_PANELS := 4
const SOLAR_GAP := 3.1

var machine: MHMachine
var pid := ""          # the part or breaker id; "display" or "cabinet" for those
var kind := ""
var world: Node
var on_screen: Callable   # opens the machine's screen (scripts/machine_view.gd), set by the owner
var cabinet: Node      # a breaker's cabinet (its door must be open)
var door_open := false # a cabinet's door
var _lamp: MeshInstance3D
var _look: Node3D
var _door: Node3D
var _hit: CollisionShape3D   # the cabinet's: its back wall only while the door's open, so the breakers inside can be aimed at
var _job := ""
var _held := 0.0
var _sparked := false
var _screen_mesh: MeshInstance3D
var _dust_overlay: ShaderMaterial   # the solar string's dust (weather_wear.gd's panel overlay)
var _marker: MeshInstance3D         # a fault you've found, pulsing amber until it's fixed

func setup(target_world: Node, target_machine: MHMachine, piece_id: String, piece_kind: String) -> Node3D:
	world = target_world
	machine = target_machine
	pid = piece_id
	kind = piece_kind
	name = "%s_%s" % [machine.id, pid]
	add_to_group("machine_piece")
	set_meta("interaction_target", self)
	_look = Node3D.new()
	_look.name = "Look"
	add_child(_look)
	_build()
	machine.changed.connect(_refresh)
	_refresh()
	return self

# ---------- the stand-in shapes ----------

func _build() -> void:
	match kind:
		"display":
			MHStandIn.box(_look, Vector3(.7, 1.3, .25), Vector3(0, .65, 0), "frame")
			_screen_mesh = MHStandIn.box(_look, Vector3(.56, .36, .02), Vector3(0, 1.05, -.13), "glass")
			MHStandIn.collider(self, Vector3(.7, 1.4, .3), Vector3(0, .7, 0))
		"cabinet":
			MHStandIn.box(_look, Vector3(1.0, 1.5, .5), Vector3(0, .75, 0), "shell")
			_door = Node3D.new()
			_door.name = "DoorHinge"
			_door.position = Vector3(-.5, 0, -.26)
			_look.add_child(_door)
			MHStandIn.box(_door, Vector3(1.0, 1.4, .04), Vector3(.5, .75, 0), "shell")
			MHStandIn.box(_door, Vector3(.08, .2, .06), Vector3(.88, .8, -.04), "graphite")
			_hit = MHStandIn.collider(self, Vector3(1.0, 1.5, .55), Vector3(0, .75, 0))
		"breaker":
			MHStandIn.box(_look, Vector3(.16, .26, .1), Vector3.ZERO, "graphite")
			MHStandIn.box(_look, Vector3(.06, .12, .1), Vector3(0, .05, -.06), "orange")
			_lamp = MHStandIn.lamp(_look, Vector3(0, .17, -.05), .03)
			MHStandIn.collider(self, Vector3(.2, .32, .16))
		"junction":
			MHStandIn.box(_look, Vector3(.45, .35, .25), Vector3(0, .25, 0), "shell")
			MHStandIn.box(_look, Vector3(.08, .5, .08), Vector3(0, .0, 0), "frame")
			_lamp = MHStandIn.lamp(_look, Vector3(0, .5, 0), .07)
			MHStandIn.collider(self, Vector3(.5, .6, .3), Vector3(0, .3, 0))
		"array":
			# The string: the habitat's own solar array model, four in a row,
			# with the dust overlay the weather uses (1 Dec: the user's models).
			_dust_overlay = WEATHER_WEAR.panel_material()
			for i in SOLAR_PANELS:
				var panel := SOLAR_MODEL.instantiate() as Node3D
				panel.position = Vector3((i - (SOLAR_PANELS - 1) * .5) * SOLAR_GAP, 0, 0)
				panel.rotation.y = PI
				MHGame.apply_kit_materials(panel)
				_look.add_child(panel)
				for mesh in panel.find_children("Solar photovoltaic surface*", "MeshInstance3D", true, false):
					(mesh as MeshInstance3D).material_overlay = _dust_overlay
			MHStandIn.collider(self, Vector3(SOLAR_PANELS * SOLAR_GAP, 1.6, 1.4), Vector3(0, 1.0, 0))
		"connector":
			MHStandIn.cylinder(_look, .07, .3, Vector3(0, .1, 0), "graphite", Vector3(0, 0, PI * .5))
			MHStandIn.box(_look, Vector3(.05, .05, .05), Vector3(.05, .17, 0), "orange").name = "Crack"
			MHStandIn.collider(self, Vector3(.6, .4, .6), Vector3(0, .2, 0))
		"generator":
			# A radioisotope generator (like the rovers' MMRTG, scaled up for a
			# pad): a finned cask on a plinth, warm to the touch. Stand-in.
			MHStandIn.box(_look, Vector3(1.4, .25, 1.4), Vector3(0, .12, 0), "dark_alloy")
			MHStandIn.cylinder(_look, .38, 1.1, Vector3(0, .8, 0), "graphite")
			for k in 8:
				var a := k * TAU / 8.0
				MHStandIn.box(_look, Vector3(.04, 1.0, .34), Vector3(cos(a) * .5, .8, sin(a) * .5), "graphite", Vector3(0, -a, 0))
			MHStandIn.box(_look, Vector3(.22, .16, .12), Vector3(0, .5, -.5), "shell")   # its output socket
			MHStandIn.collider(self, Vector3(1.4, 1.4, 1.4), Vector3(0, .7, 0))
		"joint":
			MHStandIn.cylinder(_look, .35, .5, Vector3.ZERO, "graphite", Vector3(0, 0, PI * .5))
			var frost := MHStandIn.cylinder(_look, .37, .52, Vector3.ZERO, "white", Vector3(0, 0, PI * .5))
			frost.name = "Frost"
			MHStandIn.collider(self, Vector3(.8, .8, .8))
		"panel":
			_door = Node3D.new()
			_door.name = "PanelHinge"
			_look.add_child(_door)
			MHStandIn.box(_door, Vector3(.7, .5, .04), Vector3(.35, 0, 0), "frame")
			MHStandIn.collider(self, Vector3(.75, .55, .2), Vector3(.35, 0, 0))
		"socket":
			MHStandIn.box(_look, Vector3(.3, .3, .1), Vector3.ZERO, "graphite")
			var p := MHStandIn.box(_look, Vector3(.16, .16, .1), Vector3(0, 0, -.08), "metal")
			p.name = "Part"
			MHStandIn.collider(self, Vector3(.4, .4, .3))

## Lamps, dust, frost and doors follow the machine.
func _refresh() -> void:
	if machine == null: return
	_mark()
	match kind:
		"display":
			if _screen_mesh != null:
				match machine.display_state():
					"live": _screen_mesh.material_override = MHStandIn.glow(Color(.3, .85, .6) if machine.running else Color(.95, .7, .3), 1.2)
					"woken": _screen_mesh.material_override = MHStandIn.glow(Color(.6, .5, .3), .6)
					_: _screen_mesh.material_override = MHStandIn.mat("glass")
		"breaker":
			var closed := bool(machine.breakers.get(pid, false))
			MHStandIn.set_lamp(_lamp, "green" if closed else ("red" if machine.last_trip == pid else "off"))
			var lever := _look.get_child(1) as Node3D
			if lever != null: lever.position.y = .05 if closed else -.05
		"junction":
			MHStandIn.set_lamp(_lamp, "green" if machine.powered_at(pid) else "off")
		"array":
			if _dust_overlay != null and _job != "brush": _dust_overlay.set_shader_parameter("dust", SOLAR_DUST if machine.state_of(pid) == "dusty" else 0.0)
		"connector":
			var crack := _look.get_node_or_null("Crack") as Node3D
			if crack != null: crack.visible = machine.state_of(pid) == "cracked"
			# A loose one hangs backed out of its socket, a hand's width off.
			var plug := _look.get_child(0) as Node3D
			if plug != null: plug.position = Vector3(.12, .1, 0) if machine.state_of(pid) == "loose" else Vector3(0, .1, 0)
		"joint":
			var frost := _look.get_node_or_null("Frost") as Node3D
			if frost != null: frost.visible = machine.state_of(pid) == "frozen"
		"panel":
			if _door != null: _door.rotation.y = deg_to_rad(-100.0) if machine.state_of(pid) == "open" else 0.0
		"socket":
			var p := _look.get_node_or_null("Part") as MeshInstance3D
			if p != null:
				p.visible = machine.state_of(pid) != "missing"
				p.material_override = MHStandIn.mat("graphite" if machine.state_of(pid) == "bad" else "metal")

## A found fault: a small amber light pulsing over it until it's fixed.
func _mark() -> void:
	var found := machine.seen.has(pid) and machine.is_bad(pid)
	if not found:
		if _marker != null:
			_marker.queue_free()
			_marker = null
		return
	if _marker != null: return
	var height := {"array": 2.6, "generator": 1.7, "connector": .7, "joint": .9, "socket": .35, "junction": 1.0}
	_marker = MHStandIn.lamp(self, Vector3(0, float(height.get(kind, 1.0)), 0), .07)
	MHStandIn.set_lamp(_marker, "amber")
	var pulse := _marker.create_tween().set_loops()
	pulse.tween_property(_marker, "scale", Vector3.ONE * 1.6, .6).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_marker, "scale", Vector3.ONE, .6).set_trans(Tween.TRANS_SINE)

# ---------- what you can do here ----------

func _job_here() -> String:
	match kind:
		"array", "connector", "joint": return machine.fix_for(pid)
		"generator": return ""
		"panel": return "panel" if machine.state_of(pid) != "open" else ""
		"socket":
			if not machine.reachable(pid): return ""
			if machine.state_of(pid) == "missing": return "fit" if MHRepairKit.has_part(str(machine.part(pid).get("part", pid))) else ""
			return "pull"
	return ""

func interaction_prompt() -> Dictionary:
	if machine == null: return {}
	match kind:
		"display":
			match machine.display_state():
				"dark":
					if MHRepairKit.jump_charges > 0: return {"label": machine.name + " · its screen's dark · a service port under it", "primary": "Clip on the jump pack (1 charge · %d of %d left)" % [MHRepairKit.jump_charges, MHRepairKit.jump_capacity]}
					return {"label": machine.name + " · its screen's dark · the jump pack's flat (plug it in at the lander or a base)"}
			return {"label": machine.name + " · " + ("running" if machine.running else "on"), "primary": "Use the screen"}
		"cabinet":
			return {"label": machine.name + " · cabinet", "primary": "Close it" if door_open else "Open it"}
		"breaker":
			if cabinet != null and not bool(cabinet.door_open): return {"label": "Inside the cabinet"}
			var spec: Dictionary = machine.data.breakers.get(pid, {})
			var closed := bool(machine.breakers.get(pid, false))
			var what := "%s · %s" % [str(spec.get("label", pid)), "closed" if closed else ("tripped" if machine.last_trip == pid else "open")]
			if bool(spec.get("main", false)): what += " · the main breaker: open it before working on anything"
			return {"label": what, "primary": "Open it" if closed else "Close it"}
		"junction":
			return {"label": "Junction box · its lamp's " + ("lit: power gets this far" if machine.powered_at(pid) else "dark: no power this far")}
	var job := _job_here()
	machine.note_part(pid)   # you've seen it: it goes on the repair card
	var text := machine.label(pid)
	match machine.state_of(pid):
		"dusty": text += " · buried in dust"
		"frozen": text += " · frosted solid"
		"cracked": text += " · cracked, scorched at the break"
		"loose": text += " · backed out of its socket"
		"bad": text += " · scorched"
		"missing": text += " · empty socket"
		"open": text += " · open"
	if kind == "socket" and not machine.reachable(pid): text += " · behind the access panel"
	if job.is_empty():
		if kind == "socket" and machine.state_of(pid) == "missing": return {"label": text + " · it takes a " + str(machine.part(pid).get("part", "part")).replace("_", " ")}
		return {"label": text}
	# The suit glove's heater thaws by hand: no tool, E (2 Dec playtest).
	if job == "heat":
		if not MHRepairKit.heater: return {"label": text + " · you've nothing to warm it with"}
		return {"label": text, "primary": "Hold: Warm it with your glove heater (suit power)" + ("…" if _job == job and _held > 0.0 else "")}
	# A loose connector goes back by hand: push it home and twist the lock.
	if job == "reseat":
		return {"label": text, "primary": "Hold: " + str(MHRepairKit.VERBS.reseat) + ("…" if _job == job and _held > 0.0 else "")}
	# Phase 3: the field hammer is the hand-work multitool. Its pick prises
	# panels, its handle holds the brush and the splice kit: hand jobs need it out.
	if not _hammer_out(): return {"label": text + " · hammer out (2)"}
	var verb: String = MHRepairKit.VERBS.get(job, "Work on it")
	if job == "pull" and machine.state_of(pid) == "good": verb = "Pull the part (strip it)"
	if _job == job and _held > 0.0: verb += "…"
	return {"label": text, "tool": "Hold: " + verb}

func interact(_actor: Node = null) -> bool:
	match kind:
		"display": return _use_display()
		"cabinet":
			door_open = not door_open
			_fit_hit()
			if _door != null: create_tween().tween_property(_door, "rotation:y", deg_to_rad(-110.0) if door_open else 0.0, .5).set_trans(Tween.TRANS_SINE)
			MHAudio.sfx_at("door_open" if door_open else "door_close", self, -6.0, .9)
			return true
		"breaker": return _flip()
	var hand := _job_here()
	if hand == "reseat" or (hand == "heat" and MHRepairKit.heater):
		_job = hand
		_held = 0.0
		_sparked = false
		set_process(true)
		return true
	return false

## Left mouse with the tool out (2 Dec playtest): the hand jobs, held.
func interact_tool(_actor: Node = null) -> bool:
	if kind in ["display", "cabinet", "breaker", "junction"]: return false
	var job := _job_here()
	if job.is_empty() or MHRepairKit.HAND_JOBS.has(job): return false
	if not _hammer_out():
		MHAudio.sfx("invalid", -8.0)
		return false
	_job = job
	_held = 0.0
	_sparked = false
	set_process(true)
	return true

## The cabinet's hit box: the whole box shut; open, only its back half, behind
## the breakers (2 Dec playtest: "i cant access anything in the cabinet").
func _fit_hit() -> void:
	if _hit == null: return
	(_hit.shape as BoxShape3D).size = Vector3(1.0, 1.5, .55) if not door_open else Vector3(1.0, 1.5, .2)
	_hit.position = Vector3(0, .75, 0) if not door_open else Vector3(0, .75, .175)

func _hammer_out() -> bool:
	return FIELD_KIT.holding_in(world, "hammer")

## Up close to the screen (scripts/machine_view.gd). A dead one: a jump-pack
## charge wakes it first, and its boot plays on the glass.
func _use_display() -> bool:
	if machine.display_state() == "dark":
		# The jump pack (a portable battery, 2 Dec): clip on, a charge goes, it wakes.
		if not MHRepairKit.use_jump():
			MHAudio.sfx("invalid", -6.0)
			return false
		machine.wake()
		set_meta("just_jumped", true)
		MHAudio.sfx_at("suit_clamp", self, -2.0, 1.2)
		var notes: Node = world.get("notes")
		if notes != null: notes.think("jump_pack")
	if on_screen.is_valid(): on_screen.call(self)
	return true

func _flip() -> bool:
	if cabinet != null and not bool(cabinet.door_open): return false
	var result := machine.flip(pid)
	match result:
		"tripped":
			MHAudio.sfx_at("suit_clamp", self, 0.0, .6)
			MHAudio.sfx("warn", -8.0)
			MHNotices.post("warn", "It tripped", "%s snapped open again. Something on the line's still faulted." % str(machine.data.breakers[pid].get("label", pid)), "log")
			_think("breaker_trips")
		"closed": MHAudio.sfx_at("suit_clamp", self, -4.0, .8)
		"opened": MHAudio.sfx_at("suit_clamp", self, -4.0, .7)
	return result != ""

func _process(delta: float) -> void:
	if _job.is_empty():
		set_process(false)
		return
	var player := world.get("player") as Node3D if world != null else null
	var still := (MHInput.held("use") if MHRepairKit.HAND_JOBS.has(_job) else MHInput.held("tool")) and player != null and player.global_position.distance_to(global_position) < REACH + 1.0
	if not still:
		_job = ""
		_held = 0.0
		_heat_off()
		return
	var was := _held
	_held += delta * float(player.get_meta("hands_speed", 1.0))
	# You can see it going (2 Dec playtest): the tool works in your hand each
	# stroke; the glove heater glows on the part.
	if int(was / STROKE) != int(_held / STROKE) or was == 0.0:
		var kit: Node = FIELD_KIT.kit_in(world)
		match _job:
			"heat": _glow_heat()
			"reseat": MHAudio.sfx_at("ui_hover", self, -14.0, .8)
			"brush":
				if kit != null: kit.work("scrub")
				MHAudio.sfx_at("place", self, -16.0, 1.6)
			_:
				if kit != null: kit.work("tap")
				MHAudio.sfx_at("suit_clamp", self, -12.0, randf_range(1.1, 1.4))
	# The dust comes off as you brush.
	if _job == "brush" and _dust_overlay != null:
		_dust_overlay.set_shader_parameter("dust", SOLAR_DUST * (1.0 - clampf(_held / float(MHRepairKit.HOLD.get("brush", 3.0)), 0.0, 1.0)))
	# A live part bites half a second in (the safe-it-first habit).
	if not _sparked and _held > .5 and machine.live_at(pid):
		_sparked = true
		_spark()
		_job = ""
		_held = 0.0
		return
	if _held >= float(MHRepairKit.HOLD.get(_job, 2.0)): _finish(_job)

const STROKE := .5   # s between strokes of a held job

## The glove heater on a frozen part: a warm glow pulsing on it.
func _glow_heat() -> void:
	var light := get_node_or_null("HeatGlow") as OmniLight3D
	if light == null:
		light = OmniLight3D.new()
		light.name = "HeatGlow"
		light.light_color = Color(1.0, .55, .25)
		light.omni_range = 1.2
		add_child(light)
	light.light_energy = 2.5
	var t := light.create_tween()
	t.tween_property(light, "light_energy", .6, STROKE).set_trans(Tween.TRANS_SINE)
	MHAudio.sfx_at("ui_hover", self, -18.0, .5)

func _heat_off() -> void:
	var light := get_node_or_null("HeatGlow")
	if light != null: light.queue_free()

func _finish(job: String) -> void:
	_job = ""
	_held = 0.0
	_heat_off()
	match job:
		"reseat":
			machine.mend(pid)
			MHAudio.sfx_at("suit_clamp", self, -2.0, 1.1)
			MHNotices.post("valid", "Click", "%s: pushed home and locked." % machine.label(pid), "log")
		"brush", "splice":
			machine.mend(pid)
			MHAudio.sfx_at("place", self, -4.0, .6)
			if job == "brush": _puff()
		"heat":
			var suit: Node = world.get("suit")
			if suit != null: suit.power = maxf(0.0, float(suit.power) - MHRepairKit.HEATER_POWER)
			machine.mend(pid)
			MHAudio.sfx_at("suit_fill", self, -6.0, .6)
		"panel":
			machine.set_state(pid, "open")
			MHAudio.sfx_at("suit_clamp", self, -2.0, .6)
		"pull":
			var got := machine.pull(pid)
			if not got.is_empty():
				MHRepairKit.add_part(got)
				MHAudio.sfx_at("remove", self, -4.0, .6)
				MHNotices.post("info", "In your pocket", MHRepairKit.part_label(got) + ".", "log")
		"fit":
			var want := str(machine.part(pid).get("part", pid))
			if MHRepairKit.take_part(want) and machine.fit(pid, want):
				MHAudio.sfx_at("place", self, -2.0, .6)
				MHNotices.post("valid", "Fitted", "A good %s in %s." % [want.replace("_", " "), machine.label(pid)], "log")
	_refresh()

## A cloud of dust off the cells.
func _puff() -> void:
	var puff := CPUParticles3D.new()
	puff.one_shot = true
	puff.explosiveness = .8
	puff.amount = 90
	puff.lifetime = 2.2
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	puff.emission_box_extents = Vector3(SOLAR_PANELS * SOLAR_GAP * .5, .1, .6)
	puff.direction = Vector3(0, 1, 0)
	puff.spread = 60.0
	puff.initial_velocity_min = .4
	puff.initial_velocity_max = 1.4
	puff.gravity = Vector3(0, -.4, 0)
	puff.scale_amount_min = .2
	puff.scale_amount_max = .5
	var quad := QuadMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(.74, .55, .4, .45)
	quad.material = material
	puff.mesh = quad
	add_child(puff)
	puff.position = Vector3(0, 1.4, 0)
	puff.emitting = true
	get_tree().create_timer(3.0).timeout.connect(puff.queue_free)

## A live part bit you: a jolt, the job dropped, and a small leak in the glove.
func _spark() -> void:
	MHAudio.sfx_at("suit_clamp", self, 2.0, 1.0)
	MHAudio.sfx("suit_alarm", -6.0)
	var flash := OmniLight3D.new()
	flash.light_color = Color(.7, .85, 1.0)
	flash.light_energy = 6.0
	flash.omni_range = 3.0
	add_child(flash)
	create_tween().tween_property(flash, "light_energy", 0.0, .25).finished.connect(flash.queue_free)
	var suit: Node = world.get("suit")
	if suit != null and MHGame.game_mode != "creative": suit.leak = true
	MHNotices.post("warn", "Spark", "It was live. A jolt up your arm, and the glove's seal took a knock: a small leak." if MHGame.game_mode != "creative" else "It was live: a jolt up your arm.", "log")
	_think("safe_it_first")

func _think(id: String) -> void:
	var notes: Node = world.get("notes") if world != null else null
	if notes != null: notes.think(id)
