extends SceneTree
const MHFragments := preload("res://scripts/fragments.gd")

# Slice 6: no dead-end plans in the silent-outposts game (version 5). Every
# plan in data/plans.json is brought, or comes with an event that fires there,
# or is learned from fragments (data/fragments.json). sol_10 / sol_30 don't fire.
# Run with: godot --headless --path . --script res://tests/plans_reachable_test.gd
const EVENTS := ["first_job", "first_walk", "ice", "water", "oxygen", "food", "science_open", "depot_library", "loop_free", "module_down"]
const PREFIXES := ["discovery:", "partial:", "scan:"]

func _initialize() -> void:
	var failures := 0
	var plans: Dictionary = MHChapterOne.plans_data().get("plans", {})
	for id in plans:
		var p: Dictionary = plans[id]
		var events: Array = [str(p.get("after", ""))] + (p.get("after_any", []) as Array).map(func(e): return str(e))
		var ok := str(p.get("after", "")).is_empty() or MHFragments.plans().has(id)
		for e in events:
			if EVENTS.has(e) or PREFIXES.any(func(x): return str(e).begins_with(x)): ok = true
		if not ok:
			failures += 1
			print("FAIL dead end: %s (after %s)" % [id, str(events)])
	for id in MHFragments.plans():
		if not plans.has(id) and not MHFragments.is_vehicle_addon(str(id)):
			failures += 1
			print("FAIL fragments for an unknown plan: ", id)
	print("plans_reachable_test: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(failures)
