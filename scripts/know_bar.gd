extends Control

## A segmented bar (29 Nov playtest: "how much do I know about this?").
## - For a sample: one segment per instrument it goes through, filled to the
##   best read so far (rough a little, sharp all the way), labelled under.
## - For a discovery: one pip per sample from a different spot it needs,
##   amber while it's a lead, green once proven.
## Empty segments are drawn dashed: still to do.

const MHStyle := preload("res://scripts/mh_style.gd")

var segments: Array = []   # [{label, fill (0–1, or -1: not yet), colour}]
var labelled := true
var thickness := 10.0

static func make(parts: Array, with_labels := true, bar := 10.0) -> Control:
	var node: Control = load("res://scripts/know_bar.gd").new()
	node.segments = parts
	node.labelled = with_labels
	node.thickness = bar
	node.custom_minimum_size = Vector2(240, bar + (22.0 if with_labels else 2.0))
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

func _ready() -> void:
	resized.connect(queue_redraw)

func _draw() -> void:
	if segments.is_empty(): return
	var gap := 5.0
	var w := (size.x - gap * (segments.size() - 1)) / segments.size()
	var font := MHStyle.font(500)
	for i in segments.size():
		var seg: Dictionary = segments[i]
		var x := i * (w + gap)
		var fill := float(seg.get("fill", -1.0))
		var colour: Color = seg.get("colour", MHStyle.VALID)
		draw_rect(Rect2(x, 0, w, thickness), Color(0, 0, 0, .35))
		if fill < 0.0:
			var dash := x
			while dash < x + w:   # a dashed outline: not done yet
				var end := minf(dash + 6.0, x + w)
				draw_line(Vector2(dash, .5), Vector2(end, .5), Color(MHStyle.TEXT_MUTED, .7), 1.0)
				draw_line(Vector2(dash, thickness - .5), Vector2(end, thickness - .5), Color(MHStyle.TEXT_MUTED, .7), 1.0)
				dash += 10.0
		else:
			draw_rect(Rect2(x, 0, w * clampf(maxf(fill, .08), 0.0, 1.0), thickness), colour)
		if labelled and seg.has("label"):
			draw_string(font, Vector2(x, thickness + 16), str(seg.label), HORIZONTAL_ALIGNMENT_LEFT, w, 12, colour if fill >= 0.0 else MHStyle.TEXT_MUTED)
