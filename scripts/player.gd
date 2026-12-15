extends CharacterBody3D

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
## A lope's bound has come down (both feet in the dust).
signal landed
const WALK_SPEED := 5.0
const FELL_THROUGH := 30.0   # m under the ground's own height (not a cave): you fell out of the world
const SLATE_WALK := .55   # of walking pace, with the slate up
const SPRINT_SPEED := 8.0
const MOUSE_SENSITIVITY := 0.0025
# Mars's pull is 38% of Earth's (docs/archive/design-notes/traversal.md): long, floaty jumps and slow
# falls. 3.6 m/s against 5.5 m/s² reaches about 1.2 m, with 1.3 s in the air.
const GRAVITY := 5.5
const JUMP_VELOCITY := 3.6
# The lope (docs/archive/design-notes/traversal.md, phase 1): outside, holding sprint bounds you
# along on its own. Tapping jump as you land is never needed and never
# punished: each tap in time builds your flow, and flow makes you faster,
# your bounds longer and your breathing easier (scripts/suit.gd).
const LOPE_SPEED := 7.0
const LOPE_FLOW_SPEED := .35    # more m/s for each step of flow
const LOPE_UP := 2.2            # each bound's lift: about .8 s in the air
const LOPE_FLOW_UP := .06       # a longer bound for each step of flow
const LOPE_FLOW_MAX := 3
const LOPE_TAP_BEFORE := .4     # tap this long before you land, or
const LOPE_TAP_AFTER := .18     # this long after
const LOPE_TOO_EARLY := .3      # a tap this soon after push-off just doesn't count
const STUMBLE_TIME := 1.0
const STUMBLE_SPEED := .45      # of your pace, while you find your feet
const AIR_STEER := 2.5          # m/s² of steering in the air: a nudge, not a turn
const HARD_LANDING := 7.0       # m/s: a drop of about 4.5 m
# Hold Ctrl to crouch: lower eyes, a shorter body, a slow walk.
const CROUCH_SPEED := 2.4
## Up a steep slope the lope gives way to a driving climbing stride (playtest
## 14 Nov: uphill, each bound was cut short into a stutter). Like Apollo
## crews on crater walls: short, quick steps, no bounding. It starts above
## CLIMB_FROM and ends below CLIMB_UNTIL, so it doesn't flicker.
const CLIMB_SPEED := 6.0
const CLIMB_FROM := 12.0          # degrees, going uphill
const CLIMB_UNTIL := 8.0
const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.15
const STAND_EYES := 1.6
const CAB_HEIGHT := 1.6         # under the HabRover's low ceiling (scripts/vehicle_cabin.gd)

@onready var head: Node3D = $Head
@onready var flashlight: SpotLight3D = $Head/Camera3D/Flashlight
var safe_position := Vector3.ZERO
var _jump_was_pressed := false
var _stride := 0.0
var _was_grounded := true
var _fall_speed := 0.0
var _step_index := 0
var _flashlight_enabled := false
var crouching := false
var loping := false            # in the bounding gait
var lope_flow := 0             # 0 to LOPE_FLOW_MAX: taps in time, in a row
var _tap_age := 99.0           # since the last jump tap that could count
var _air_age := 0.0            # since this bound's push-off
var _rewarded := false         # this landing's tap has been counted
var _stumble := 0.0
@onready var _body_shape: CollisionShape3D = $CollisionShape3D

func _ready() -> void:
	add_to_group("player")
	MHInput.setup()   # the named controls, keyboard and gamepad (scripts/mh_input.gd)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Lets the controller follow small terrain undulations without hopping or snagging.
	floor_snap_length = 0.5
	floor_max_angle = deg_to_rad(52.0)
	set_flashlight_enabled(false)

func _unhandled_input(event: InputEvent) -> void:
	# Build modes reuse E (orbit) and other keys; explore actions must not fire
	# behind the build camera, so only mouse-look below is shared.
	# Driving the crew rover (scripts/crew_rover.gd): it takes the keys.
	var exploring := not _any_build_mode_active() and not bool(get_meta("driving", false)) and not bool(get_meta("riding", false)) and not bool(get_meta("strapped", false)) and not bool(get_meta("first_step", false))
	if exploring and MHInput.pressed(event, "use"):
		# With the wrist pad up (Alt held), E eats the suit's food bar (scripts/suit.gd).
		var suit := get_tree().get_first_node_in_group("suit")
		if MHInput.held("wrist") and suit != null and suit.eat_bar(): pass
		elif not _use_looked_at_interactable("interact"):
			_toggle_nearby_airlock_door()
	# Left mouse: the tool in your hand on what you're looking at (a repair job).
	if exploring and MHInput.pressed(event, "tool"):
		_use_looked_at_interactable("interact_tool")
	if exploring and MHInput.pressed(event, "lamp"):
		# Focused equipment retains its contextual secondary action (such as a
		# bunk reading light); otherwise F always operates the suit flashlight.
		# With the wrist pad up (Alt held), F pings GAR-Y's survey stakes.
		var stakes := get_tree().get_first_node_in_group("survey_stakes")
		if MHInput.held("wrist") and stakes != null and stakes.call("ping"): pass
		elif not _use_looked_at_interactable("interact_secondary"):
			set_flashlight_enabled(not _flashlight_enabled)
	# I: the slate's Pack page (5 Dec, docs/archive/design-notes/inventory.md), wherever you look.
	# 7 Dec playtest: the looked-at item's About card is gone; it blocked the pack.
	if exploring and MHInput.pressed(event, "info"):
		var pda := get_tree().get_first_node_in_group("pda")
		if pda != null and bool(pda.call("can_open")):
			pda.call("open", "pack")
			get_viewport().set_input_as_handled()
	# Z: sleep, at a bunk (scripts/sleep.gd).
	if exploring and MHInput.pressed(event, "sleep") and not (event is InputEventKey and event.ctrl_pressed):
		_use_looked_at_interactable("interact_sleep")
	# G: a tap is the looked-at item's third action, holding it opens GAR-Y's
	# orders. Both are handled by scripts/gar_y_orders.gd.
	# The first step on Mars (scripts/first_step.gd) drives the view for a few seconds.
	if bool(get_meta("first_step", false)): return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look_by(event.relative * MOUSE_SENSITIVITY)
	# Build Mode needs a free cursor for repeated placement clicks. The builder
	# marks the player while its isometric camera is active.
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not bool(get_meta("build_mode_active", false)):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## Turns your view by `amount` radians (x across, y down): the mouse, or the
## gamepad's right stick (in _process).
func look_by(amount: Vector2) -> void:
	var look := float(get_meta("look_speed", 1.0))   # a lazier look when hungry (scripts/body.gd)
	rotate_y(-amount.x * look)
	head.rotate_x(-amount.y * look)
	head.rotation.x = clamp(head.rotation.x, deg_to_rad(-80.0), deg_to_rad(80.0))
	# Strapped into the landing seat (scripts/wake_up.gd): the head turns, the body doesn't.
	if bool(get_meta("strapped", false)) or bool(get_meta("rope_look", false)):
		var home := float(get_meta("strap_yaw", rotation.y))
		var reach := float(get_meta("strap_reach", PI))
		rotation.y = home + clampf(wrapf(rotation.y - home, -PI, PI), -reach, reach)
		if bool(get_meta("strapped", false)): head.rotation.x = clamp(head.rotation.x, deg_to_rad(-45.0), deg_to_rad(35.0))

func _process(delta: float) -> void:
	# The right stick looks, wherever the mouse would (not while driving, in a
	# build camera, the first step's scripted look or a paused menu).
	if get_tree().paused or bool(get_meta("first_step", false)) or bool(get_meta("driving", false)) or _any_build_mode_active() or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: return
	var stick := MHInput.pad_look(delta)
	if stick != Vector2.ZERO: look_by(stick)

func _physics_process(delta: float) -> void:
	# Fallen through the world: under the ground here by more than a cave or a
	# pit could take you (2 Dec: this was a fixed height, 30 m under the
	# landing spot, so lower ground in the region snapped you home).
	if _fell_through():
		global_position = safe_position
		velocity = Vector3.ZERO
		return
	# Exterior construction uses the same movement keys to pan its bird's-eye
	# camera. Freeze the character in place so panning never changes the real
	# player cell represented by the build-mode marker.
	if bool(get_meta("build_mode_active", false)) or bool(get_meta("ui_freeze", false)) or bool(get_meta("driving", false)) or bool(get_meta("riding", false)) or bool(get_meta("slate_still", false)) or bool(get_meta("strapped", false)) or bool(get_meta("first_step", false)) or bool(get_meta("on_rope", false)):
		velocity = Vector3.ZERO
		return
	if bool(get_meta("debug_fly", false)):
		_debug_fly(delta)
		return
	var grounded := is_on_floor()
	_crouch(delta)
	var slate_up := bool(get_meta("slate_up", false))   # walking with the slate up: no jumping, no running
	var jump_pressed := not slate_up and MHInput.held("jump")
	var jump_tapped := jump_pressed and not _jump_was_pressed
	_jump_was_pressed = jump_pressed
	# Input actions are retained for remapping. Direct key checks are a reliable
	# fallback if a Project Settings input map is unavailable or damaged.
	var input_vector := Vector2(
		_axis_pressed("move_right", KEY_D) - _axis_pressed("move_left", KEY_A),
		_axis_pressed("move_back", KEY_S) - _axis_pressed("move_forward", KEY_W)
	)
	input_vector = input_vector.limit_length(1.0)
	var sprint_held := not slate_up and MHInput.held("sprint") and not _placing()
	var indoors := _indoors()
	var can_lope := sprint_held and not crouching and not indoors and input_vector.length() > .1 and _stumble <= 0.0
	_update_climb(grounded, (transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized(), can_lope)
	if climbing: can_lope = false
	if grounded and jump_tapped and not crouching and not loping and not can_lope:
		velocity.y = JUMP_VELOCITY
		MHAudio.sfx("jump")
	elif not grounded:
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.1
	_lope(delta, grounded, jump_tapped, can_lope)
	var direction := (transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	# Indoors sprint is a plain run; outside it's the lope.
	var speed := CROUCH_SPEED if crouching else (LOPE_SPEED + LOPE_FLOW_SPEED * lope_flow) if loping else CLIMB_SPEED if climbing else SPRINT_SPEED if sprint_held and indoors else WALK_SPEED
	if _stumble > 0.0: speed *= STUMBLE_SPEED
	if slate_up: speed *= SLATE_WALK
	speed *= float(get_meta("body_speed", 1.0))   # the cold and low oxygen slow you (scripts/body.gd)
	speed *= float(get_meta("load_speed", 1.0))   # carrying something heavy (scripts/o2_cartridge.gd)
	if not indoors and not climbing and not crouching: speed *= float(get_meta("gear_speed", 1.0))   # lope boots (scripts/suit.gd)
	if grounded:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		# In the air you keep the momentum you left the ground with: thin air
		# doesn't slow you, and you can only nudge your line a little.
		var flat := Vector2(velocity.x, velocity.z)
		if direction != Vector3.ZERO:
			flat = flat.move_toward(Vector2(direction.x, direction.z) * maxf(flat.length(), WALK_SPEED * .5), AIR_STEER * delta)
		velocity.x = flat.x
		velocity.z = flat.y
	var meant := Vector3(velocity.x, 0.0, velocity.z)
	move_and_slide()
	_step_up(meant, delta)
	if is_on_floor() and global_position.y > _ground_here() - 10.0:
		safe_position = global_position
	_footsteps(speed, delta)

var climbing := false   # the climbing stride (see CLIMB_SPEED)

## The ground's height under you; in a cave, your own height (its floor is
## under the surface, and that's fine).
func _ground_here() -> float:
	if not MHCaves.cave_at(global_position).is_empty(): return global_position.y
	return MHSiteTerrain.height(global_position.x, global_position.z)

func _fell_through() -> bool:
	if global_position.y < -1000.0: return true
	return global_position.y < _ground_here() - FELL_THROUGH

## Placing something (the builder wheel's outside or inside ghost): Shift snaps
## it, so it doesn't run or lope you too (7 Dec playtest). Carrying an item you
## can still lope with it.
func _placing() -> bool:
	var world := get_parent()
	if world == null: return false
	for key in ["surface_builder", "interior_builder"]:
		var b: Object = world.get(key)
		if b != null and is_instance_valid(b) and bool(b.get("active")): return true
	return false

## Sprinting up a steep slope: the climbing stride instead of the lope.
func _update_climb(grounded: bool, direction: Vector3, wants_lope: bool) -> void:
	if not wants_lope:
		climbing = false
	elif grounded and direction != Vector3.ZERO:
		var normal := get_floor_normal()
		var slope := rad_to_deg(acos(clampf(normal.y, -1.0, 1.0)))
		var uphill := Vector2(normal.x, normal.z).dot(Vector2(direction.x, direction.z)) < 0.0
		climbing = uphill and slope > (CLIMB_UNTIL if climbing else CLIMB_FROM)
	set_meta("climbing", climbing)

## Walking into a low ledge (the lander's airlock sill, a doorway, a rock
## step) lifts you onto it instead of stopping you dead (playtest 14 Nov:
## you had to jump into the airlock).
const STEP_UP := .3
func _step_up(meant: Vector3, delta: float) -> void:
	if not is_on_floor() or not is_on_wall() or meant.length() < .5: return
	var ahead := meant.normalized() * maxf(.15, meant.length() * delta)
	var up := Vector3.UP * STEP_UP
	if test_move(global_transform, up): return              # no headroom
	var raised := global_transform.translated(up)
	if test_move(raised, ahead): return                      # a real wall, not a ledge
	# Down onto the ledge's top from there.
	var probe := KinematicCollision3D.new()
	if not test_move(raised.translated(ahead), -up, probe): return
	var rise := STEP_UP - probe.get_travel().length()
	if rise <= .01: return
	global_position += Vector3.UP * (rise + .01) + ahead

## The lope: hold sprint and you bound along. A tap in time builds flow.
func _lope(delta: float, grounded: bool, tapped: bool, can_lope: bool) -> void:
	_tap_age += delta
	if _stumble > 0.0:
		_stumble = maxf(0.0, _stumble - delta)
		head.rotation.z = move_toward(head.rotation.z, 0.0, delta * .25)
	if not loping:
		set_meta("loping", false)
		if grounded and can_lope: _bound(true)
		return
	if not grounded:
		_air_age += delta
		if tapped:
			# Just after landing still counts for the landing you've just made.
			if _air_age <= LOPE_TAP_AFTER and not _rewarded: _flow(true)
			elif _air_age >= LOPE_TOO_EARLY: _tap_age = 0.0
		return
	# Landed.
	landed.emit()   # the dust takes both boots (scripts/footprints.gd)
	if not can_lope:
		_end_lope()   # you let go: back to a walk
		return
	if tapped: _tap_age = 0.0
	var in_time := _tap_age <= LOPE_TAP_BEFORE
	_bound(false)
	if in_time: _flow(true)
	else: _rewarded = false   # still open for a tap just after

## A tap in time: one more step of flow. A landing with no tap lets one go.
func _flow(up: bool) -> void:
	if up:
		_rewarded = true
		lope_flow = mini(lope_flow + 1, _flow_max())
		MHAudio.sfx("suit_beep", -26.0 + 2.0 * lope_flow, .0)   # the suit's soft tick
	else: lope_flow = maxi(lope_flow - 1, 0)

## Tired, the lope loses its spring (15 Nov: fatigue is felt, not a meter):
## a sol awake caps the rhythm at 2, two sols at 1. Sleep gives it back.
func _flow_max() -> int:
	var body := get_tree().get_first_node_in_group("body")
	if body == null: return LOPE_FLOW_MAX
	if bool(body.call("doze_risk")): return 1
	if bool(body.call("tired")): return 2
	return LOPE_FLOW_MAX

var _bound_sound_ms := 0   # when the last push-off sound played
func _bound(first: bool) -> void:
	# The last landing went by with no tap: flow eases off, nothing worse.
	if not first and not _rewarded: _flow(false)
	loping = true
	set_meta("loping", true)
	if first: lope_flow = 0
	var laden := float(get_meta("load_speed", 1.0)) < .999
	velocity.y = LOPE_UP * (1.0 + LOPE_FLOW_UP * lope_flow) * (.85 if laden else 1.0)
	_air_age = 0.0
	_tap_age = 99.0
	_rewarded = false
	_step_index = (_step_index + 1 + randi() % 3) % 4
	# Uphill the slope cuts each arc short and the bounds come in a stutter
	# (playtest 14 Nov video): a push-off sound at most every 0.45 s.
	var now := Time.get_ticks_msec()
	if first or now - _bound_sound_ms >= 450:
		_bound_sound_ms = now
		MHAudio.sfx("step_dirt_%d" % _step_index, -5.0, .06)

func _end_lope() -> void:
	loping = false
	set_meta("loping", false)
	lope_flow = 0

## The pit prototype (28 Nov playtest: "why ropes, in this gravity?"): Mars
## makes falls slow, not safe. Up to about 4.5 m is a floaty landing, up to
## about 8 m trips you; past that, in a suit with a pack on, you're hurt, and
## from about 15 m you're down (GAR-Y's rescue, if he can reach you).
const HURT_LANDING := 9.5     # m/s at 5.5 m/s²: a drop of about 8 m
const DOWN_LANDING := 13.0    # about 15 m
func _hard_fall(speed: float) -> void:
	var body: Node = get_parent().get("body") if get_parent() != null else null
	if body == null: return
	var hud: Node = get_parent().get("explore_hud")
	if speed >= DOWN_LANDING:
		body.health = 0.0
		body._collapse()
		return
	var harm := 20.0 + (speed - HURT_LANDING) * 14.0
	body.health = maxf(1.0, float(body.health) - harm)
	if not bool(MHGame.setting("steady_horizon")): head.rotation.z = .16 if randf() < .5 else -.16
	_stumble = STUMBLE_TIME * 2.0
	if hud != null: hud.show_equipment_note("Hard landing", "That hurt: about a %d m drop. Health %d%%. Rope down anything this high." % [roundi(speed * speed / 11.0), roundi(float(body.health))])

## You lose your footing: slow for a moment, and the view lurches.
func stumble() -> void:
	if _stumble > 0.0: return
	_stumble = STUMBLE_TIME
	_end_lope()
	# Settings > Comfort > Steady horizon: the slow-down stays, the lurch goes.
	if not bool(MHGame.setting("steady_horizon")): head.rotation.z = .09 if randf() < .5 else -.09
	MHAudio.sfx("land", -2.0)

## Ctrl held: crouch. Letting go stands you up once there's headroom.
func _crouch(delta: float) -> void:
	var want := MHInput.held("crouch")
	if crouching and not want and _headroom_blocked(): want = true
	crouching = want
	var capsule := _body_shape.shape as CapsuleShape3D
	var low := bool(get_meta("cab_ceiling", false))
	var height := CROUCH_HEIGHT if crouching else (CAB_HEIGHT if low else STAND_HEIGHT)
	if not is_equal_approx(capsule.height, height):
		capsule.height = height
		_body_shape.position.y = height * .5
	var eyes := STAND_EYES - (STAND_HEIGHT - height)
	# Take last frame's comfort offset off first, so other scripts that move
	# the head (waking in the seat, the rescue) still ease back as before.
	var base := move_toward(head.position.y + _eye_drop, eyes, delta * 4.0)
	head.position.y = base + _steady(delta)

## Comfort (23 Nov: the lope can make people motion sick). The body bounds;
## the eyes follow only part of the height above the ground beneath you
## (Settings > Comfort > View bounce), and ease back once you land.
##
## 23 Nov playtest: measured from where you took off, rising ground counted
## as part of the bound and the view sank towards the slope ahead (uphill,
## bound after bound). Now it's the height over the ground right under you,
## which is nothing at each landing on any slope, and the drop is capped so
## the eyes stay well clear of the ground.
const VIEW_BOUNCE := {"off": 0.0, "low": .33, "medium": .66, "full": 1.0}
const EYE_DROP_MAX := .4    # m: about one lope bound's rise
var _eye_drop := 0.0        # how far the eyes sit below the body's own rise
func _steady(delta: float) -> float:
	var keep := float(VIEW_BOUNCE.get(str(MHGame.setting("view_bounce")), .33))
	var want := 0.0
	if keep < .999 and not is_on_floor() and not _indoors():
		want = clampf((1.0 - keep) * _height_over_ground(), 0.0, EYE_DROP_MAX)
	# Quick to follow the bound, so it stays steady; smooth over rock edges.
	_eye_drop = lerpf(_eye_drop, want, 1.0 - exp(-delta * (14.0 if want > _eye_drop else 7.0)))
	return -_eye_drop

## How high your feet are over whatever's under them (up to 3 m).
func _height_over_ground() -> float:
	var from := global_position + Vector3.UP * .1
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 3.1)
	query.exclude = [get_rid()]
	query.collision_mask = collision_mask
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty(): return 3.0
	return maxf(0.0, global_position.y - (hit.position as Vector3).y)

func _headroom_blocked() -> bool:
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * CROUCH_HEIGHT, global_position + Vector3.UP * (STAND_HEIGHT + .05))
	query.exclude = [get_rid()]
	query.collision_mask = collision_mask
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()

# Debug fly / noclip: move where the camera looks, Space up, Ctrl down,
# Shift fast; collisions off so walls and terrain are no obstacle.
func _debug_fly(_delta: float) -> void:
	var camera_basis := (get_node("Head/Camera3D") as Camera3D).global_transform.basis
	var input := Vector3(
		_axis_pressed("move_right", KEY_D) - _axis_pressed("move_left", KEY_A),
		(1.0 if Input.is_key_pressed(KEY_SPACE) else 0.0) - (1.0 if Input.is_key_pressed(KEY_CTRL) else 0.0),
		_axis_pressed("move_back", KEY_S) - _axis_pressed("move_forward", KEY_W))
	var direction := camera_basis.x * input.x + Vector3.UP * input.y + camera_basis.z * input.z
	velocity = direction.normalized() * (40.0 if Input.is_key_pressed(KEY_SHIFT) else 12.0) if direction.length() > .01 else Vector3.ZERO
	move_and_slide()
	safe_position = global_position

## Debug: switch fly/noclip on or off.
func set_debug_fly(enabled: bool) -> void:
	set_meta("debug_fly", enabled)
	collision_mask = 0 if enabled else 1
	velocity = Vector3.ZERO

# Suit footsteps: regolith crunch outside, deck plate inside the habitat.
var _land_quiet := 0.0   # seconds before the next landing thud
func _footsteps(speed: float, delta: float) -> void:
	var grounded := is_on_floor()
	_land_quiet = maxf(0.0, _land_quiet - delta)
	# Loping, every bound lands: only a real drop thuds, and never twice in a
	# breath (playtest 14 Nov: uphill, the short bounds thudded nonstop).
	if grounded and not _was_grounded and _fall_speed > (6.0 if loping else 3.5):
		if _land_quiet <= 0.0: MHAudio.sfx("land", -2.0 if _on_deck() else 0.0)
		_land_quiet = .8
		_stride = 0.0
		if _fall_speed > HARD_LANDING: stumble()   # slow falls on Mars: it trips you, no more
		if _fall_speed > HURT_LANDING: _hard_fall(_fall_speed)
	_fall_speed = maxf(0.0, -velocity.y) if not grounded else 0.0
	_was_grounded = grounded
	if not grounded or bool(get_meta("build_mode_active", false)): return
	var moved := Vector2(velocity.x, velocity.z).length() * delta
	if moved < .001:
		_stride = 0.0
		return
	_stride += moved
	if _stride >= (2.2 if climbing else 2.6 if speed > WALK_SPEED else 2.0):   # climbing: quick, steady steps
		_stride = 0.0
		_step_index = (_step_index + 1 + randi() % 3) % 4
		MHAudio.sfx(("step_metal_%d" if _on_deck() else "step_dirt_%d") % _step_index, -8.0, .06)

## Inside the lander, a room or a vehicle (the suit knows: scripts/suit.gd).
var _suit: Node
func _indoors() -> bool:
	if _suit == null or not is_instance_valid(_suit): _suit = get_tree().get_first_node_in_group("suit")
	if _suit != null: return str(_suit.get("where")) != "outside"
	return _on_deck()

func _on_deck() -> bool:
	for i in get_slide_collision_count():
		var collider := get_slide_collision(i).get_collider() as Node
		if collider != null and str(collider.get_path()).contains("/Habitat/"): return true
	return false

func _axis_pressed(action: StringName, fallback_key: Key) -> float:
	# The stick gives how far (a slow walk at half tilt); a key is all or nothing.
	return 1.0 if Input.is_key_pressed(fallback_key) else MHInput.amount(action)

func set_flashlight_enabled(enabled: bool) -> void:
	_flashlight_enabled = enabled
	if flashlight != null:
		flashlight.visible = enabled
	set_meta("flashlight_enabled", enabled)

func flashlight_enabled() -> bool:
	return _flashlight_enabled

func _toggle_nearby_airlock_door() -> void:
	# Looking at a hatch, E works that one (AirlockDoor.interact). Looking
	# past it: the hatch you're facing, nearest first; never one behind you
	# (6 Dec playtest: in an airlock E worked the hatch at your back).
	var nearest: Node3D
	var nearest_distance := 2.8
	var ahead := -global_transform.basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	for candidate in get_tree().get_nodes_in_group("airlock_door"):
		var door := candidate as Node3D
		if door == null: continue
		var to := door.global_position - global_position
		to.y = 0.0
		var d := to.length()
		if d >= nearest_distance: continue
		if d > .6 and to.normalized().dot(ahead) < .35: continue
		nearest = door
		nearest_distance = d
	if nearest == null: return
	# Airlock hatches: E throws the lever and it swings open; you walk through
	# (scripts/airlock_door.gd hand_open). Others swing away from you.
	if nearest is AirlockDoor and (nearest as AirlockDoor).wants_hands(): (nearest as AirlockDoor).hand_open(self)
	elif nearest is AirlockDoor: (nearest as AirlockDoor).toggle(self)
	else: nearest.toggle()

func _any_build_mode_active() -> bool:
	return bool(get_meta("build_mode_active", false)) or bool(get_meta("interior_build_active", false)) or bool(get_meta("surface_build_active", false))

func _use_looked_at_interactable(method_name: String) -> bool:
	if _any_build_mode_active():
		return false
	var camera := get_node_or_null("Head/Camera3D") as Camera3D
	if camera == null or not camera.is_inside_tree():
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position + -camera.global_transform.basis.z * 3.0)
	query.exclude = [get_rid()]
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var node := hit.get("collider") as Node if not hit.is_empty() else null
	while node != null:
		if node.has_meta("interaction_target"):
			var target := node.get_meta("interaction_target") as Node
			# Something you're carrying can take E over (chapter one's soil sample).
			for claimer in get_tree().get_nodes_in_group("interaction_claims"):
				if bool(claimer.call("claim", target, method_name)): return true
			if target != null and target.has_method(method_name):
				return bool(target.call(method_name, self))
		if node.has_method(method_name):
			# The same claims for a target without the meta (GAR-Y itself: 22 Nov
			# playtest, "Fit the hitch bracket" showed but E pinged it instead).
			for claimer in get_tree().get_nodes_in_group("interaction_claims"):
				if bool(claimer.call("claim", node, method_name)): return true
			return bool(node.call(method_name, self))
		node = node.get_parent()
	return false

