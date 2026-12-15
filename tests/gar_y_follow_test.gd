extends SceneTree

# GAR-Y outdoors (docs/archive/design-notes/pit-prototype.md §1, built 28 Nov): his route planner
# goes round walls, rocks and the real Collapse pit; he keeps 3-6 m off your
# shoulder as you walk and when you stop, never in front of you; an order to
# the far side of the habitat drives round it; and the safety net only puts
# him back by you when he's out of sight and getting no closer for 20 s.
# Run with: godot --headless --path . --script res://tests/gar_y_follow_test.gd
const ROUTE := preload("res://scripts/gar_y_route.gd")
const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end: await physics_frame

func _wait_until(seconds: float, done: Callable) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not done.call(): await physics_frame

## Whether a route's legs (from `from`) ever touch `bad` ground, sampled every 0.5 m.
func _touches(from: Vector2, route: PackedVector2Array, bad: Callable) -> bool:
	var at := from
	for point in route:
		var steps := ceili(at.distance_to(point) * 2.0)
		for i in range(1, steps + 1):
			if bad.call(at.lerp(point, float(i) / steps)): return true
		at = point
	return false

func _initialize() -> void:
	# ---------- the planner on its own ----------
	MHGame.site_id = "plains"; MHGame.game_mode = "creative"; MHGame.pending_save_state = {}; MHGame.landing_target = Vector2.INF
	var wall := func(p: Vector2) -> bool: return p.x > 18.0 and p.x < 22.0 and p.y > -30.0 and p.y < 24.0
	var round_wall := ROUTE.plan(Vector2(0, 0), Vector2(40, 0), wall)
	_check(not round_wall.is_empty() and round_wall[round_wall.size() - 1].distance_to(Vector2(40, 0)) < .01, "a way round a wall, ending at the goal")
	# (The grid is 2 m, so the wall's core, not its last metre, is the test.)
	var wall_core := func(p: Vector2) -> bool: return p.x > 19.0 and p.x < 21.0 and p.y > -29.0 and p.y < 23.0
	_check(not _touches(Vector2(0, 0), round_wall, wall_core), "that never cuts through the wall (%s)" % [round_wall])
	_check(round_wall.size() <= 6, "pulled straight into a few legs, not a staircase (%d)" % round_wall.size())
	var nothing := func(_p: Vector2) -> bool: return false
	var rock := [Vector4(20, 0, 0, 1.2)]
	var round_rock := ROUTE.plan(Vector2(0, 0), Vector2(40, 0), nothing, rock)
	_check(not _touches(Vector2(0, 0), round_rock, func(p: Vector2) -> bool: return p.distance_to(Vector2(20, 0)) < 1.3), "round a rock he can't climb")
	var pebble := ROUTE.plan(Vector2(0, 0), Vector2(40, 0), nothing, [Vector4(20, 0, 0, .2)])
	_check(pebble.size() == 1, "straight over a pebble (%d legs)" % pebble.size())
	var boxed := func(p: Vector2) -> bool: return p.distance_to(Vector2(40, 0)) < 12.0 and p.distance_to(Vector2(40, 0)) > 6.0
	_check(ROUTE.plan(Vector2(0, 0), Vector2(40, 0), boxed).is_empty(), "no way into a closed ring: empty, not a guess")
	var far := ROUTE.plan(Vector2(0, 0), Vector2(600, 0), nothing)
	_check(not far.is_empty() and far[far.size() - 1].x < ROUTE.WINDOW and far[far.size() - 1].x > 100.0, "a far goal: planned part of the way along the line (%s)" % [far])

	# The real Collapse pit (region terrain): round its rim, not into it.
	MHGame.site_id = "region"
	var zone: Dictionary = MHSiteTerrain.region_zone()
	_check(not zone.is_empty(), "the region terrain loads")
	if not zone.is_empty():
		var pit := Vector2(-1050.0 - float(zone.centre[0]), 1340.0 - float(zone.centre[1]))
		var rim := MHSiteTerrain.height(pit.x - 20.0, pit.y)
		var floor_y := MHSiteTerrain.height(pit.x + 2.0, pit.y)
		var across := ROUTE.plan(pit + Vector2(-20, 0), pit + Vector2(20, 0), nothing)
		_check(rim - floor_y > 6.0, "the pit is a real hole here (%.1f m)" % (rim - floor_y))
		_check(not across.is_empty(), "a way past the pit")
		_check(not _touches(pit + Vector2(-20, 0), across, func(p: Vector2) -> bool: return MHSiteTerrain.height(p.x, p.y) < floor_y + 5.0), "round it, never down into it (floor %.1f, rim %.1f)" % [floor_y, rim])
		# The rubble slope out to the north (35°, under his 37° limit) is closed to
		# him in the game by companion_rover._hull_blocks (pit_site zone "slope"):
		# loose rubble, your way out, not his. The same strip here.
		var no_slope := func(q: Vector2) -> bool:
			var d := q - pit
			return absf(d.x) < 4.8 and d.y < -3.0 and d.y > -24.0
		var into := ROUTE.plan(pit + Vector2(-20, 0), pit + Vector2(2, 0), no_slope)
		# The full pit (docs/archive/design-notes/pit-prototype.md §12) keeps its switchback ramp open
		# and he drives it to the tube: he may reach the floor, but only on
		# ground his wheels can take, never down a wall.
		var steepest := 0.0
		var from := pit + Vector2(-20, 0)
		for point in into:
			for k in range(1, 21):
				var a: Vector2 = from.lerp(point, (k - 1) / 20.0)
				var b: Vector2 = from.lerp(point, k / 20.0)
				steepest = maxf(steepest, absf(MHSiteTerrain.height(b.x, b.y) - MHSiteTerrain.height(a.x, a.y)) / maxf(a.distance_to(b), .01))
			from = point
		_check(into.is_empty() or steepest < tan(deg_to_rad(40.0)), "sent to the pit floor, he goes by the ramp or says no (steepest %.0f°)" % rad_to_deg(atan(steepest)))
	MHGame.site_id = "plains"

	# ---------- in the world ----------
	MHGame._settings["gary_autonomy"] = false
	var world = load("res://scenes/mars_world.tscn").instantiate()
	root.add_child(world)
	for i in 20: await process_frame
	world._intro_stage = "done"
	world.day_night.time_scale = 0.0
	world.day_night.set_hour(12.0)
	var b: BuildController = world.builder
	var g = world.scout_rover
	var p: CharacterBody3D = world.player
	p.process_mode = Node.PROCESS_MODE_DISABLED
	var ground := func(x: float, z: float) -> float: return b._terrain_height(Vector3(x, 0, z))

	# Walking with him: 60 m north at a lope, then stopping.
	p.rotation = Vector3.ZERO   # facing -z
	p.global_position = Vector3(40.0, ground.call(40.0, 40.0) + 1.0, 40.0)
	g.global_position = Vector3(43.0, ground.call(43.0, 43.0) + .3, 43.0)
	g.velocity = Vector3.ZERO
	await _wait(.5)
	var worst := 0.0
	var start_ms := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start_ms < 18000:
		var z := 40.0 - (Time.get_ticks_msec() - start_ms) / 1000.0 * 7.0   # your lope
		p.global_position = Vector3(40.0, ground.call(40.0, z) + 1.0, z)
		var gap_now := Vector2(g.global_position.x - p.global_position.x, g.global_position.z - p.global_position.z).length()
		worst = maxf(worst, gap_now)
		await physics_frame
	_check(worst < 14.0, "keeps up with you at a lope (worst gap %.1f m)" % worst)
	await _wait(5.0)
	var off: Vector3 = g.global_position - p.global_position
	off.y = 0.0
	_check(off.length() >= 2.5 and off.length() <= 6.5, "when you stop he settles 3-6 m off (%.1f m)" % off.length())
	_check(off.normalized().dot(Vector3.FORWARD) < .8, "and not in front of you")
	var sat: Vector3 = g.global_position
	await _wait(2.0)
	_check(g.global_position.distance_to(sat) < .3, "and stays put while you stand there")

	# An order to the far side of the habitat: round it, not into the wall.
	var cells := []
	for x in range(0, 6):
		for zc in range(0, 3): cells.append(Vector2i(x, zc))
	b.zones = [{"kind": "living", "cells": cells, "door_direction": Vector2i(0, -1), "cost": 600}]
	b._rebuild()
	for i in 5: await process_frame
	p.global_position = Vector3(8.0, ground.call(8.0, -14.0) + 1.0, -14.0)
	g.global_position = Vector3(8.0, ground.call(8.0, -7.0) + .3, -7.0)
	g.velocity = Vector3.ZERO
	var goal := Vector3(8.0, 0.0, 17.0)
	goal.y = ground.call(goal.x, goal.z)
	g._start("goto", goal); g._ordered = true
	var went_inside := false
	var end_ms := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < end_ms and not g.task.is_empty():
		if b.is_inside(g.global_position): went_inside = true
		await physics_frame
	_check(g.task.is_empty() and Vector2(g.global_position.x - goal.x, g.global_position.z - goal.z).length() < 2.0, "and gets there (%s)" % [g.global_position])
	_check(not went_inside, "driving round the hull")
	_check(g.staying, "and waits there, as a Go there does")
	g.staying = false
	b.zones = []
	b._rebuild()

	# The safety net: stuck, far behind you and out of sight for 20 s.
	_check(g.safety_net_uses == 0, "no safety net needed so far (%d)" % g.safety_net_uses)
	var used: int = g.safety_net_uses
	p.global_position = Vector3(40.0, ground.call(40.0, 40.0) + 1.0, 40.0)
	g.global_position = Vector3(40.0, ground.call(40.0, 130.0) + .3, 130.0)   # 90 m behind you
	g.velocity = Vector3.ZERO
	var speeds: Array = [g.walk_speed, g.sprint_speed]
	g.walk_speed = 0.0; g.sprint_speed = 0.0
	await _wait(12.0)
	_check(g.safety_net_uses == used, "not before 20 s")
	await _wait_until(14.0, func(): return g.safety_net_uses > used)
	_check(g.safety_net_uses == used + 1 and g.global_position.distance_to(p.global_position) < 6.0, "then he's put back by you, once (%d, %.1f m)" % [g.safety_net_uses, g.global_position.distance_to(p.global_position)])
	g.walk_speed = speeds[0]; g.sprint_speed = speeds[1]

	if failures == 0:
		print("GAR-Y follow test passed: planner round walls, rocks and the pit; keeps 3-6 m off your shoulder; round the habitat on an order; safety net only when stuck out of sight.")
	quit(1 if failures > 0 else 0)
