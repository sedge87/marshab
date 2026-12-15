extends RefCounted

## GAR-Y's way over open ground (docs/archive/design-notes/pit-prototype.md §1): Godot's A* on a
## 2 m grid laid over the terrain round him and where he's going, the same
## approach as the crew rover's way home (scripts/rover_route.gd) at his own
## scale. Cliffs, rocks he can't climb and the habitat's rooms are walls;
## steep ground is allowed but dear, so he goes round a crater rim's gentle
## side when there is one. The window is capped (WINDOW): a goal further off
## is planned towards along the straight line and re-planned as he goes.
## The result is the turning points (site x, z), pulled straight where the
## ground between allows, ending at the goal; empty when there's no way.
##
## Rope routes (pit-prototype §4) will join the grid here later as extra
## edges between cells that aren't neighbours.

const MHSiteTerrain := preload("res://scripts/site_terrain.gd")
const CELL := 2.0
const WINDOW := 256.0       # the most ground (m, each way) one plan looks at
const MARGIN := 24.0        # how far beyond the straight line the route may stray, at least
const GENTLE := .27         # about 15 degrees: anything up to this is easy going
const STEEP := .45          # about 24 degrees: past it, ground costs a lot more
const CLIFF := .75          # about 37 degrees: never (his wheels slip on loose ground)
const ROCK := .3            # rock radius (m) he can't roll over (his 0.34 m step)
const NEAR_ENOUGH := 10.0   # a goal he can't reach: the nearest he gets must be this close (m)

## `blocked`: a Callable(Vector2) -> bool for ground that isn't terrain's to
## judge (the habitat's rooms). `rocks`: Vector4(x, y, z, radius).
static func plan(from: Vector2, to: Vector2, blocked: Callable, rocks: Array = []) -> PackedVector2Array:
	var goal_point := to
	if from.distance_to(to) > WINDOW - 2.0 * MARGIN:
		goal_point = from + (to - from).normalized() * (WINDOW - 2.0 * MARGIN)
	var grow := clampf(from.distance_to(goal_point) * .5, MARGIN, (WINDOW - from.distance_to(goal_point)) * .5)
	var area := Rect2(from, Vector2.ZERO).expand(goal_point).grow(grow)
	var origin := area.position
	var size := Vector2i(ceili(area.size.x / CELL) + 1, ceili(area.size.y / CELL) + 1)
	var heights := PackedFloat32Array()
	heights.resize(size.x * size.y)
	for gz in size.y:
		for gx in size.x:
			heights[gz * size.x + gx] = MHSiteTerrain.height(origin.x + gx * CELL, origin.y + gz * CELL)
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, size)
	grid.cell_size = Vector2.ONE
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	grid.update()
	# Rocks block every cell they cover, plus half his width.
	var rocky := {}
	for rock in rocks:
		var r := (rock as Vector4).w
		if r < ROCK: continue
		var reach := r + .45
		var low := _cell(Vector2(rock.x - reach, rock.z - reach), origin, size)
		var high := _cell(Vector2(rock.x + reach, rock.z + reach), origin, size)
		for gx in range(low.x, high.x + 1):
			for gz in range(low.y, high.y + 1):
				if (origin + Vector2(gx, gz) * CELL).distance_to(Vector2(rock.x, rock.z)) <= reach + CELL * .5: rocky[Vector2i(gx, gz)] = true
	var start := _cell(from, origin, size)
	var goal := _cell(goal_point, origin, size)
	for gz in size.y:
		for gx in size.x:
			var here := heights[gz * size.x + gx]
			var grade := 0.0
			if gx + 1 < size.x: grade = maxf(grade, absf(heights[gz * size.x + gx + 1] - here) / CELL)
			if gx > 0: grade = maxf(grade, absf(heights[gz * size.x + gx - 1] - here) / CELL)
			if gz + 1 < size.y: grade = maxf(grade, absf(heights[(gz + 1) * size.x + gx] - here) / CELL)
			if gz > 0: grade = maxf(grade, absf(heights[(gz - 1) * size.x + gx] - here) / CELL)
			var cell := Vector2i(gx, gz)
			# His own cell is always his to leave.
			var ends := cell.distance_to(start) <= 1.0
			if not ends and (grade > CLIFF or rocky.has(cell) or blocked.call(origin + Vector2(cell) * CELL)):
				grid.set_point_solid(cell)
			else:
				grid.set_point_weight_scale(cell, weight(grade))
	# A goal he can't reach (on a cliff, in a hole): as near as he can get,
	# if that's near enough to count; otherwise no way.
	var path := grid.get_id_path(start, goal, true)
	if path.is_empty(): return PackedVector2Array()
	var reached := path[path.size() - 1] == goal
	if not reached and Vector2(path[path.size() - 1]).distance_to(Vector2(goal)) * CELL > NEAR_ENOUGH: return PackedVector2Array()
	var route := _pulled(grid, path)
	var points := PackedVector2Array()
	for index in range(1, route.size()):
		points.append(origin + Vector2(route[index]) * CELL)
	if reached or points.is_empty():
		if not points.is_empty(): points.remove_at(points.size() - 1)
		points.append(goal_point)
	return points

## How dear a cell is to cross for its steepest side.
static func weight(grade: float) -> float:
	if grade <= GENTLE: return 1.0 + grade / GENTLE * .5
	return 1.5 + 4.0 * minf((grade - GENTLE) / (STEEP - GENTLE), 1.0) + (40.0 * (grade - STEEP) / STEEP if grade > STEEP else 0.0)

## The grid path pulled straight: from each kept point, skip ahead to the
## furthest point it can see over open cells no dearer than the way it skips.
static func _pulled(grid: AStarGrid2D, path: Array[Vector2i]) -> Array[Vector2i]:
	var kept: Array[Vector2i] = [path[0]]
	var at := 0
	while at < path.size() - 1:
		var best := at + 1
		var dearest := 0.0
		for next in range(at + 1, path.size()):
			dearest = maxf(dearest, grid.get_point_weight_scale(path[next]))
			if next > at + 1 and not _clear(grid, path[at], path[next], dearest + .25): break
			best = next
		kept.append(path[best])
		at = best
	return kept

## Whether the straight leg a-b keeps to open cells no dearer than limit,
## checked a little either side so it can't clip a blocked corner.
static func _clear(grid: AStarGrid2D, a: Vector2i, b: Vector2i, limit: float) -> bool:
	var steps := ceili(Vector2(a).distance_to(Vector2(b)) * 2.0)
	var side := Vector2(b - a).normalized().orthogonal() * .45
	for i in range(1, steps):
		var at := Vector2(a).lerp(Vector2(b), float(i) / steps)
		for sample in [at, at + side, at - side]:
			var c := Vector2i((sample as Vector2).round())
			if not grid.is_in_boundsv(c): continue
			if grid.is_point_solid(c) or grid.get_point_weight_scale(c) > limit: return false
	return true

static func _cell(point: Vector2, origin: Vector2, size: Vector2i) -> Vector2i:
	return Vector2i(clampi(roundi((point.x - origin.x) / CELL), 0, size.x - 1), clampi(roundi((point.y - origin.y) / CELL), 0, size.y - 1))
