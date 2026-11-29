extends Control

## The lab report (29 Nov playtest: putting the analysis together should show
## what each instrument told you and why it matters). Opened at the workbench
## when a sample's been taken round the stations by hand: one short row per
## instrument (how good the read was, what it found, why that matters), then
## what it proved or opened, then the weakest read worth redoing. Kept short
## on purpose: a bar and two lines a row.

signal closed

const MHStyle := preload("res://scripts/mh_style.gd")
const KNOW_BAR := preload("res://scripts/know_bar.gd")
const PICTURE := preload("res://scripts/lab_report_picture.gd")
const NAMES := {"core": "Saw · light table", "micro": "Microscope", "spectrum": "Spectrometer", "oven": "Oven"}
const ICONS := {"core": "layers", "micro": "search", "spectrum": "sun", "oven": "flame"}

var record: Dictionary = {}
var messages: Array = []

func setup(sample_record: Dictionary, said: Array) -> Control:
	record = sample_record
	messages = said
	return self

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = MHStyle.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var back := ColorRect.new()
	back.color = Color(.03, .05, .06, .9)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", MHStyle.box(MHStyle.SURFACE_HUD_STRONG, MHStyle.BORDER_STRONG, 8, 1, Vector4(28, 22, 28, 22)))
	card.custom_minimum_size = Vector2(720, 0)
	centre.add_child(card)
	var column := MHStyle.vbox(10)
	card.add_child(column)
	column.add_child(MHStyle.eyebrow("LAB REPORT · SAMPLE %d" % int(record.get("id", 0)), MHStyle.SAFETY_ORANGE, 12))
	var label := MHSamples.sample_label(record)
	column.add_child(MHStyle.title(label.left(1).to_upper() + label.substr(1), 24))
	column.add_child(MHStyle.mono(MHSamples.where_line(record), 13, MHStyle.TEXT_MUTED))
	var by_read := {}
	for m in messages:
		if (m as Dictionary).has("read"): by_read[str(m.read)] = m
	for k in MHSamples.knowledge(record):
		column.add_child(_read_row(k, by_read.get(str(k.id), {})))
	_findings(column)
	var weakest: Array = MHSamples.knowledge(record).filter(func(k): return float(k.q) < .55)
	if not weakest.is_empty():
		weakest.sort_custom(func(a, b): return float(a.q) < float(b.q))
		column.add_child(MHStyle.body("Weakest read: the %s. Read it again by hand for a sharper result." % str(weakest[0].name).to_lower(), 13, MHStyle.TEXT_MUTED))
	var done := MHStyle.button("Done  Enter", "primary", "check", 44)
	done.pressed.connect(_close)
	column.add_child(done)
	MHAudio.sfx("ui_confirm", -4.0)

## One instrument: its name and read word, a bar, what it found, why it matters.
func _read_row(k: Dictionary, m: Dictionary) -> Control:
	var q := float(k.q)
	var colour := MHStyle.VALID if q >= .55 else MHStyle.SAFETY_ORANGE
	var row := MHStyle.vbox(4)
	var rule := ColorRect.new()
	rule.color = MHStyle.BORDER_SUBTLE
	rule.custom_minimum_size = Vector2(0, 1)
	row.add_child(rule)
	var head := MHStyle.hbox(8)
	head.add_child(MHStyle.icon(str(ICONS.get(str(k.id), "flask-conical")), 18, colour))
	var name := MHStyle.label(str(NAMES.get(str(k.id), k.name)), 16, MHStyle.TEXT_PRIMARY, 600)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name)
	head.add_child(MHStyle.label("not read" if q < 0.0 else MHSamples.LAB_READS.CORE.certainty(q).to_lower(), 13, colour if q >= 0.0 else MHStyle.TEXT_MUTED))
	row.add_child(head)
	row.add_child(KNOW_BAR.make([{"fill": q, "colour": colour}], false, 6.0))
	if q < 0.0:
		row.add_child(MHStyle.body("Not read this time", 14, MHStyle.TEXT_MUTED))
		return row
	# The result as a picture, then what it means as chips (29 Nov: less words).
	row.add_child(PICTURE.make(str(k.id), record))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	var found := str(m.get("found", ""))
	if found.is_empty() and m.is_empty(): chips.add_child(_chip("Earlier, sharper read kept", "check", false))
	if str(k.id) == "core":
		for bit in found.split(" · "):
			if bit.contains("layers"): continue
			chips.add_child(_chip(bit.trim_prefix("Probably: "), "clock" if bit.begins_with("about") else ("wind" if bit.contains("storm") else "check"), false))
	elif str(k.id) == "micro" and not found.is_empty():
		chips.add_child(_chip(found, "mountain-snow", false))
	for bit in str(m.get("why", "")).split(" · "):
		if bit.is_empty() or str(k.id) == "core": continue
		var warn := bit.contains("Perchlorate") or bit.contains("filter") or bit.contains("wash")
		chips.add_child(_chip(bit, "triangle-alert" if warn else ("droplets" if bit.contains("water") or bit.contains("drink") else ("sparkles" if bit.contains("organic") else "info")), warn))
	if chips.get_child_count() > 0: row.add_child(chips)
	return row

## A small rounded chip: an icon and a few words; amber when it's a warning.
func _chip(words: String, icon_name: String, warn: bool) -> Control:
	var colour := MHStyle.SAFETY_ORANGE if warn else Color("#6fd6e0")
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", MHStyle.box(MHStyle.tint(colour, .12), MHStyle.tint(colour, .6), 12, 1, Vector4(10, 3, 12, 3)))
	var line := MHStyle.hbox(6)
	line.add_child(MHStyle.icon(icon_name, 14, colour))
	line.add_child(MHStyle.label(words, 13, colour, 500))
	chip.add_child(line)
	return chip

## What it proved, opened or added to: each with its proof bar.
func _findings(column: VBoxContainer) -> void:
	var shown := {}
	var box := MHStyle.vbox(6)
	for m in messages:
		var id := str((m as Dictionary).get("discovery", ""))
		if id.is_empty() or shown.has(id): continue
		shown[id] = true
		var entry := MHSamples.discovery(id)
		var proof := MHSamples.proof(id)
		var head := MHStyle.hbox(8)
		var name := MHStyle.label(str(entry.get("label", id)) if bool(proof.proven) else str(entry.get("lead", entry.get("label", id))), 15, MHStyle.TEXT_PRIMARY, 600)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(name)
		var tag := "PROVEN" if bool(proof.proven) else ("SAME SPOT" if str(m.id) == "same_spot" else ("NEW LEAD" if str(m.id) == "lead" else "MORE EVIDENCE"))
		head.add_child(MHStyle.label(tag, 12, MHStyle.VALID if bool(proof.proven) else MHStyle.SAFETY_ORANGE, 600))
		box.add_child(head)
		box.add_child(KNOW_BAR.make(MHSamples.proof_segments(id), false, 6.0))
		if not bool(proof.proven): box.add_child(MHStyle.body(str(proof.line), 12, MHStyle.TEXT_MUTED))
	if shown.is_empty(): return
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", MHStyle.box(MHStyle.SURFACE_CONTROL, MHStyle.BORDER_SUBTLE, 6, 1, Vector4(14, 10, 14, 10)))
	var inner := MHStyle.vbox(6)
	inner.add_child(MHStyle.eyebrow("PUT TOGETHER", MHStyle.SAFETY_ORANGE, 11))
	inner.add_child(box)
	panel.add_child(inner)
	column.add_child(panel)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_E]):
		get_viewport().set_input_as_handled()
		_close()

func _close() -> void:
	closed.emit()
	queue_free()
