extends StaticBody3D

## The Rodwell's body (6 Dec, scripts/rodwell.gd): what it's pumping, and,
## out of hose reach, its own tank. E with the HabRover parked close fills
## the rover's water tank from it. Its holder carries meta zone_placement_id,
## so the Mk II upgrade (scripts/machine_tiers.gd) still finds it.

const RODWELL := preload("res://scripts/rodwell.gd")
const ROVER_NEAR := 20.0

var builder: Node
var zone: Dictionary = {}
var label_text := "Rodwell"

func _rover() -> Node3D:
	for v in get_tree().get_nodes_in_group("vehicle"):
		if v.get("water_l") != null:
			if (v as Node3D).global_position.distance_to(global_position) < ROVER_NEAR: return v
	return null

func interaction_prompt() -> Dictionary:
	if builder == null: return {"label": label_text}
	var at: Vector2 = builder.call("site_point", zone)
	var mk2 := bool((zone.get("state", {}) as Dictionary).get("mk2", false))
	var name_text := "Rodwell" + (" Mk II" if mk2 else "")
	var rate := "%d L a sol" % roundi(RODWELL.litres_a_sol(at) * (2.0 if mk2 else 1.0))
	if RODWELL.hosed(builder, zone):
		return {"label": "%s · %s · hosed to the base tank" % [name_text, rate]}
	var prompt := {"label": "%s · %s · tank %d of %d L" % [name_text, rate, roundi(RODWELL.tank_l(zone)), roundi(RODWELL.TANK_L)]}
	var m := RODWELL.hose_length(builder, zone)
	if m >= 0.0:
		var cost := RODWELL.hose_cost(builder, zone)
		prompt["primary"] = "Lay a hose to the base (%d m%s)" % [roundi(m), (", " + MHMaterials.cost_line(cost)) if not cost.is_empty() else ""]
	elif _rover() != null and RODWELL.tank_l(zone) > .5: prompt["primary"] = "Fill the HabRover's tank"
	return prompt

func interact(_actor: Node = null) -> bool:
	if builder == null or RODWELL.hosed(builder, zone): return false
	if RODWELL.hose_length(builder, zone) >= 0.0:
		var said := RODWELL.lay_hose(builder, zone)
		var ok := said.begins_with("Hose laid")
		if ok: MHAudio.sfx("place", -4.0)
		MHNotices.post("valid" if ok else "info", "Rodwell", said, "log")
		return true
	var rover := _rover()
	if rover == null:
		MHNotices.post("info", "Rodwell", "Out past the hose's reach, it fills its own tank. Bring the HabRover within %d m and fill its water tank here." % roundi(ROVER_NEAR), "log")
		return true
	var got := RODWELL.fill_rover(zone, rover)
	MHAudio.sfx("suit_fill", -6.0)
	MHNotices.post("valid" if got > 0.0 else "info", "Rodwell", ("%.0f L into the HabRover's tank." % got) if got > 0.0 else "The HabRover's tank is full, or the Rodwell's is empty.", "log")
	return true
