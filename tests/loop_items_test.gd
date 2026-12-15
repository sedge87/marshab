extends SceneTree
const MHPack := preload("res://scripts/pack.gd")
const MHLocker := preload("res://scripts/locker.gd")
const MHItems := preload("res://scripts/items.gd")
const ITEM_FIELD := preload("res://scripts/item_field.gd")

# Loop slice 1 (scripts/items.gd, docs/archive/design-notes/subnautica-loop-gap.md): materials and
# gear as pack things with shapes, recipes counted and taken (a 10 kg lump of
# iron-rich rock is the "iron"), items into a locker and back, and the item
# field's spots (the same every time; silica far out on one patch).
# Run with: godot --headless --path . --script res://tests/loop_items_test.gd
var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	MHChapterOne.reset()
	MHSamples.reset(); MHPack.reset(); MHRepairKit.reset(); MHMaterials.reset(); MHLocker.reset(); MHItems.reset()
	for k in ["copper", "copper", "basalt", "silica"]: MHItems.carried.append(k)
	MHMaterials.carried["hematite"] = 20.0
	MHPack.sync()
	_check(MHPack.items().filter(func(i): return str(i.source) == "item").size() == 4 and MHPack.taken().size() == 12, "four materials and two lumps in the pack (%d cells)" % MHPack.taken().size())
	var lamp := {"copper": 1, "silica": 1}
	_check(MHItems.short_of(lamp).is_empty() and MHItems.recipe_line(lamp) == "1 copper wire · 1 silica", "the lamp's recipe is met and reads right (%s)" % MHItems.recipe_line(lamp))
	_check(MHItems.short_of({"basalt": 2, "ore": 1}) == {"basalt": 1}, "boots: one basalt short")
	_check(MHItems.take("ore", 1) and is_equal_approx(MHMaterials.carried_kg(), 10.0), "a recipe's iron is a 10 kg lump")
	_check(not MHItems.take("silica", 2) and MHItems.count("silica") == 1, "short: nothing taken")
	MHItems.take("copper"); MHItems.take("silica")
	MHItems.carried.append("gear:boots")
	MHPack.sync()
	var boots_key := "i:gear:boots#0"
	_check(MHPack.placed.has(boots_key) and MHPack.shape_of("gear:boots") == Vector2i(2, 2), "printed boots take a 2 × 2 space")
	_check(MHItems.slot_of("boots") == "boots" and MHItems.addon_for("tank") == "air_pack", "slots map to suit add-ons")
	# A locker holds items too.
	MHLocker.ensure("l", "suit_locker")
	_check(MHLocker.from_pack("l", boots_key, Vector2i(0, 0), false) and not MHItems.carried.has("gear:boots"), "boots into a locker")
	var lk: String = MHLocker.items("l")[0].key
	_check(MHLocker.to_pack("l", lk, Vector2i(4, 2), false) and MHItems.carried.has("gear:boots"), "and back")
	var notes := MHLocker.stow_all("l")
	_check(MHItems.carried.is_empty() and MHLocker.items("l").size() == 3 and not notes.is_empty(), "Stow all puts materials and gear in the locker (%d)" % MHLocker.items("l").size())
	# Q drops an item.
	MHItems.carried.append("salt")
	MHPack.sync()
	MHPack.drop("i:salt#0")
	_check(MHItems.carried.is_empty(), "Q leaves a salt crust behind")
	# The field: the same spots every time, silica far out together.
	var field: Node = ITEM_FIELD.new()
	var home := Vector3(-1560, 0, 1040)
	var a: Array = field.make_spots(home)
	var b: Array = field.make_spots(home)
	_check(a.size() == 240 and (a[3].at as Vector3).is_equal_approx(b[3].at) and (a[100].at as Vector3).is_equal_approx(b[100].at), "240 spots (67 + the 6 Dec patches + 7 Dec scrap), the same each load (%d)" % a.size())
	# Loop slice 2: the far materials sit on their real ground, further out in turn.
	var mean := func(kind: String) -> float:
		var these := a.filter(func(s): return str(s.kind) == kind)
		var sum := 0.0
		for s in these: sum += Vector2(s.at.x - home.x, s.at.z - home.z).length()
		return sum / maxf(1.0, these.size())
	var g: float = mean.call("gypsum")
	var c: float = mean.call("clay")
	var m: float = mean.call("magnetite")
	_check(g > 300.0 and g < c and c < m and m > 2000.0, "gypsum, clay, magnetite further out in turn (%d, %d, %d m)" % [g, c, m])
	var silica := a.filter(func(s): return str(s.kind) == "silica")
	var far := silica.all(func(s): return Vector2(s.at.x - home.x, s.at.z - home.z).length() > 750.0)
	var together := silica.all(func(s): return (s.at as Vector3).distance_to(silica[0].at) < 400.0)
	_check(far and together, "silica lies far out, on one patch")
	field.free()
	# Slice 2 gear: two things can share a slot; the worn one is found.
	_check(MHItems.worn_in("tank", ["lamp", "big_bottle"]) == "big_bottle" and MHItems.worn_in("layer", ["cape"]) == "cape" and MHItems.slot_of("scrubber") == "back", "slots: big bottle in the tank, cape in the layer, scrubber on the back")
	_check(MHItems.SLOTS.size() == 7, "seven worn slots (slice 8: visor)")
	print("loop_items_test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(1 if failures > 0 else 0)
