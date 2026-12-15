extends SceneTree
const MHFragments := preload("res://scripts/fragments.gd")

# Slice 6: no dead-end plans in the silent-outposts game (version 5). Every
# plan in data/plans.json is brought, or comes with an event that fires there,
# or is learned from fragments (data/fragments.json). sol_10 / sol_30 don't fire.
# Run with: godot --headless --path . --script res://tests/plans_reachable_test.gd
const EVENTS := ["first_job", "first_walk", "ice", "water", "oxygen", "food", "science_open", "depot_library", "loop_free", "module_down", "first_discovery"]
const PREFIXES := ["discovery:", "partial:", "scan:"]

func _initialize() -> void:
	var failures := 0
	var plans: Dictionary = MHChapterOne.plans_data().get("plans", {})
	# 6 Dec: a data drive at a robot stop (data/outposts.json) also finds a plan.
	var drives: Array = []
	for s in (JSON.parse_string(FileAccess.get_file_as_string("res://data/outposts.json")).stops.list as Array):
		for h in s.get("holds", []):
			if str(h).begins_with("drive:"): drives.append(str(h).substr(6))
	# 6 Dec: every scan a plan waits on is a real thing out there (a kit find or a known scannable).
	var scannables: Dictionary = preload("res://scripts/slate_lens.gd").scannables_data()
	var outposts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/outposts.json"))
	for k in (outposts.get("kit_finds", {}) as Dictionary).get("list", []):
		var plan := str((scannables.get(str(k.scan), {}) as Dictionary).get("plan", ""))
		# 6 Dec: a robot's Mk II teaches an upgrade (scripts/machine_tiers.gd), not a plan.
		if str((scannables.get(str(k.scan), {}) as Dictionary).get("mk2", "")) != "": continue
		if plan.is_empty() or str((plans.get(plan, {}) as Dictionary).get("after", "")) != "scan:" + str(k.scan):
			failures += 1
			print("FAIL kit find %s doesn't teach a plan" % str(k.scan))
	# Mission Control sends nothing (docs/archive/design-notes/timed-plans-pass.md).
	for id in plans:
		if str(plans[id].get("source", "brought")) == "sent":
			failures += 1
			print("FAIL still sent by Mission Control: ", id)
	for id in plans:
		var p: Dictionary = plans[id]
		var events: Array = [str(p.get("after", ""))] + (p.get("after_any", []) as Array).map(func(e): return str(e))
		var ok := MHChapterOne.plan_source(id) == "brought" or MHFragments.plans().has(id) or drives.has(id)
		# 6 Dec audit: retired plans aren't offered, and decor waits for the found sets.
		if bool(EquipmentCatalog.get_entry(str(id)).get("retired", false)) or str(MHChapterOne.shop_info(str(id)).get("kind", "")) == "decor": ok = true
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
