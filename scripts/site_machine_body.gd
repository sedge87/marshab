extends StaticBody3D

## 6 Dec: a site machine's body with no prompt of its own (the ice extractor):
## it names itself, so a Mk II upgrade (scripts/machine_tiers.gd) has
## something to claim. Its holder carries meta zone_placement_id.

var label_text := "Machine"

func interaction_prompt() -> Dictionary:
	return {"label": label_text}

func interact(_actor: Node = null) -> bool:
	return false
