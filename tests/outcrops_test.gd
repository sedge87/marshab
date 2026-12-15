extends SceneTree
const MHPack := preload("res://scripts/pack.gd")
const MHItems := preload("res://scripts/items.gd")
const OUTCROPS := preload("res://scripts/outcrops.gd")
const ROVER := preload("res://scripts/companion_rover.gd")

# Slice 7 (docs/archive/design-notes/subnautica-loop-gap.md): rock outcrops you break with the
# hammer. The spots are the same every time; without the hammer in hand it
# won't break; each break drops a chunk until it's spent, and spent stays spent
# through a save; a haematite chunk is iron in the pack; the rock survey's
# nearest skips spent ones.
# Run with: godot --headless --path . --script res://tests/outcrops_test.gd
var failures := 0

class FakeWorld extends Node3D:
	var known: Node = null
	var player: Node3D = null
	var said: Array = []
	var opening_version := 0
	func show_chapter_messages(m: Array) -> void: said.append_array(m)

class FakeField extends Node:
	var world: Node
	var given: Array = []
	var room := true
	func give(kind: String, _n := 1) -> bool:
		if not room: return false
		given.append(kind)
		return true

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	MHChapterOne.reset()
	MHPack.reset(); MHMaterials.reset()
	MHItems.carried.clear()
	var home := Vector3(120, 0, -40)
	var a: Array = OUTCROPS.make_spots(home, Vector2.ZERO, home + Vector3(900, 0, 0))
	var b: Array = OUTCROPS.make_spots(home, Vector2.ZERO, home + Vector3(900, 0, 0))
	_check(a.size() == b.size() and a.size() >= 27, "spots made (%d)" % a.size())
	var same := true
	var ids := {}
	for i in a.size():
		if str(a[i].id) != str(b[i].id) or (a[i].at as Vector3).distance_to(b[i].at) > .01: same = false
		ids[str(a[i].id)] = true
	_check(same, "the same spots every time")
	_check(ids.size() == a.size(), "ids are unique")
	var ores: Array = a.filter(func(s): return str(s.kind) == "ore")
	_check(ores.size() == 20, "twenty haematite outcrops, 6 Dec resources pass (%d)" % ores.size())
	_check(ores.all(func(s): var d := Vector2(s.at.x - home.x, s.at.z - home.z).length(); return d >= 149.0 and d <= 701.0), "haematite 150-700 m out")

	var world := FakeWorld.new()
	root.add_child(world)
	var field := FakeField.new()
	field.world = world
	world.add_child(field)
	var rocks: Node = OUTCROPS.new().setup(field, {})
	field.add_child(rocks)
	rocks.place(home, Vector2.ZERO, home + Vector3(900, 0, 0))
	var first: Dictionary = ores[0]
	var id := str(first.id)
	var node: Node = rocks._nodes[id]
	# No hammer in hand: no breaking.
	MHChapterOne.has_hammer = false
	_check(not node.interact_tool(), "no hammer, no breaking")
	_check(str(node.interaction_prompt().label).contains("rock hammer"), "the prompt says to bring the hammer")
	MHChapterOne.has_hammer = true
	_check(node.interact_tool(), "the hammer in hand starts a break")
	_check(not node.hit_for(.5), "not yet after half a second")
	_check(node.hit_for(2.0), "a chunk comes away after the hold")
	var chunks: int = int(first.chunks)
	_check(rocks.left(id) == chunks - 1, "one fewer left (%d of %d)" % [rocks.left(id), chunks])
	_check(rocks._chunks.size() == 1, "a chunk lies at its foot")
	# Pick it up: into the pack through the field.
	var chunk: Node = rocks._chunks[0]
	_check(rocks.pick_chunk(chunk), "E picks the chunk up")
	_check(field.given == ["ore"], "it went in as haematite (%s)" % str(field.given))
	_check(rocks._chunks.is_empty() and int(rocks.state[id].dropped) == 0, "the chunk's gone from the ground")
	# A full pack: the chunk stays where it is.
	rocks.break_chunk(id)
	field.room = false
	_check(not rocks.pick_chunk(rocks._chunks[0]), "a full pack leaves it lying")
	field.room = true
	while not rocks.spent(id): rocks.break_chunk(id)
	_check(not rocks.break_chunk(id), "spent: nothing more")
	_check(not node.interact_tool(), "spent: the hammer does nothing")
	_check(world.said.any(func(m): return str(m.id) == "outcrop_spent"), "it says it's spent")
	# The nearest unspent haematite skips this one.
	var near: Dictionary = rocks.nearest("ore", first.at, 5000.0)
	_check(not near.is_empty() and str(near.id) != id, "nearest skips the spent one")
	_check(rocks.nearest("ore", first.at, 1.0).is_empty(), "nothing in a tiny reach")
	# Save round trip: spent stays spent, dropped chunks come back.
	var saved: Dictionary = rocks.export_state()
	var dropped := int(saved[id].dropped)
	var again: Node = OUTCROPS.new().setup(field, JSON.parse_string(JSON.stringify(saved)))
	field.add_child(again)
	again.place(home, Vector2.ZERO, home + Vector3(900, 0, 0))
	_check(again.spent(id), "spent after a load")
	_check(again._chunks.size() == dropped, "dropped chunks back at its foot (%d of %d)" % [again._chunks.size(), dropped])
	_check(ROVER._compass_word(Vector2(0, -10)) == "N" and ROVER._compass_word(Vector2(10, 0)) == "E", "compass words: -Z is north")
	print("outcrops_test: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(failures)
