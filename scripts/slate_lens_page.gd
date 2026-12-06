extends Control

## The slate's glass in lens mode (scripts/slate_lens.gd): the live view ahead
## edge to edge, the lens names along the top, and each lens's reading in a
## strip over the view, so the world stays in sight. A working display, so
## text is fine here. Drawn at the slate's own pixels (scripts/pda.gd PIXELS).

const SPECTRUM := preload("res://scripts/lab_spectrometer.gd")
const INK := Color("#73f2a6")
const INK_DIM := Color("#3f8a62")
const INK_FAINT := Color(.45, .95, .65, .16)
const WARN := Color("#ffb34d")
const FG := Color("#efe3cc")
const STRIP_BG := Color(.016, .047, .03, .78)

var lens_node: Node
var _feed: TextureRect
var _font: Font
var _rot := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	var back := ColorRect.new()
	back.color = Color(.02, .03, .03)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	_feed = TextureRect.new()
	_feed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_feed.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_feed.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_feed)
	var tint := ColorRect.new()   # a screen, not a window
	tint.color = Color(.08, .24, .16, .1)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tint)
	var over := Control.new()
	over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.draw.connect(_paint.bind(over))
	add_child(over)
	set_meta("over", over)
	lens_changed()

func lens_changed() -> void:
	if _feed == null or lens_node == null: return
	var camera: Node = lens_node.world.get("slate_camera")
	_feed.texture = camera.viewfinder() if camera != null else null
	# Thermal: the feed goes cold false colour, and what stands out is drawn over it.
	_feed.material = _thermal_material() if str(lens_node.lens) == "thermal" else null

var _th_mat: ShaderMaterial
func _thermal_material() -> ShaderMaterial:
	if _th_mat != null: return _th_mat
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float l = dot(c, vec3(.3, .59, .11));
	COLOR = vec4(mix(vec3(.02, .04, .12), vec3(.16, .34, .46), smoothstep(.05, .8, l)), 1.0);
}"""
	_th_mat = ShaderMaterial.new()
	_th_mat.shader = shader
	return _th_mat

func _process(delta: float) -> void:
	_rot += delta
	var over: Control = get_meta("over", null)
	if over != null and is_visible_in_tree(): over.queue_redraw()

# ---------- helpers ----------

func _text(c: Control, at: Vector2, words: String, px: int, colour: Color) -> void:
	c.draw_string(_font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, colour)

func _width(words: String, px: int) -> float:
	return _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

## A world point on the glass: the feed camera's view, stretched to cover the page.
func _on_glass(p: Vector3) -> Vector2:
	var camera: Node = lens_node.world.get("slate_camera")
	var eye: Camera3D = camera.get("_eye_copy") if camera != null else null
	if eye == null or eye.is_position_behind(p): return Vector2(-9999, -9999)
	var view: Vector2 = Vector2(camera.VIEW_SIZE)
	var at := eye.unproject_position(p)
	var scale_by := maxf(size.x / view.x, size.y / view.y)
	return at * scale_by + (size - view * scale_by) * .5

func _strip(c: Control, h: float) -> Rect2:
	var y := size.y - h
	c.draw_rect(Rect2(0, y, size.x, h), STRIP_BG)
	c.draw_line(Vector2(0, y), Vector2(size.x, y), Color(INK, .35), 2.0)
	return Rect2(32, y + 18, size.x - 64, h - 36)

func _label_box(c: Control, at: Vector2, words: String, px: int, colour: Color) -> void:
	var w := _width(words, px)
	c.draw_rect(Rect2(at.x - 14, at.y - px - 10, w + 28, px + 22), STRIP_BG)
	_text(c, at, words, px, colour)

func _crosshair(c: Control, at: Vector2, colour: Color, r := 26.0) -> void:
	c.draw_arc(at, r, 0, TAU, 48, colour, 3.0)
	for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		c.draw_line(at + d * (r - 6.0), at + d * (r + 16.0), colour, 3.0)

# ---------- the page ----------

func _paint(c: Control) -> void:
	if lens_node == null: return
	var which := str(lens_node.lens)
	_lens_row(c, which)
	if bool(lens_node.wheel):
		_wheel(c)
		return
	match which:
		"photo": _photo(c)
		"spectrum": _spectrum(c)
		"scan": _scan(c)
		"signal": _signal(c)
		"thermal": _thermal(c)

func _lens_row(c: Control, which: String) -> void:
	c.draw_rect(Rect2(0, 0, size.x, 64), Color(.016, .04, .027, .6))
	var x := 32.0
	for id in lens_node.LENSES:
		var words: String = lens_node.NAMES[id] if lens_node.has_lens(str(id)) else "· · ·"
		var on: bool = str(id) == which
		var colour := INK if on else Color(INK, .15 if lens_node.dim(id) else .4)
		_text(c, Vector2(x, 44), words, 28, colour)
		var w := _width(words, 28)
		if on: c.draw_rect(Rect2(x, 52, w, 4), INK)
		x += w + 48.0
	_text(c, Vector2(size.x - 300, 44), "R NEXT · C DOWN", 22, Color(INK, .35))

func _photo(c: Control) -> void:
	var camera: Node = lens_node.world.get("slate_camera")
	var mid := size * .5
	var found: Array = camera.subjects() if camera != null else []
	var on: Dictionary = camera.aimed(found) if camera != null else {}
	var gap := Vector2(220, 130) if on.is_empty() else Vector2(150, 90)
	var colour := INK if not on.is_empty() else Color(INK, .6)
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var p: Vector2 = mid + gap * corner
		c.draw_line(p, p - Vector2(corner.x * 36.0, 0), colour, 4.0)
		c.draw_line(p, p - Vector2(0, corner.y * 36.0), colour, 4.0)
	var b := _strip(c, 92)
	var zoom: float = float(camera.zoom) / float(lens_node.FEED_ZOOM) if camera != null else 1.0
	var words := ("ON: " + str(on.name).to_upper()) if not on.is_empty() else ("IN FRAME: " + ", ".join(found.map(func(s): return str(s.name).to_upper())) if not found.is_empty() else "AIM AT SOMETHING")
	_text(c, Vector2(b.position.x, b.position.y + 38), words, 30, INK)
	var right := "E TAKE · WHEEL ZOOM" + ("  %.1f×" % zoom if zoom > 1.05 else "")
	_text(c, Vector2(size.x - 32 - _width(right, 24), b.position.y + 36), right, 24, INK_DIM)

func _spectrum(c: Control) -> void:
	var trace: PackedFloat32Array = lens_node.spec_trace()
	var done: bool = lens_node.spec_done
	var off: bool = float(lens_node.spec_off) > 0.0
	var aimed: Dictionary = lens_node.spec_aimed()
	_crosshair(c, size * .5, WARN if off else (INK if not aimed.is_empty() else Color(INK, .4)))
	# The ring: fills while you hold steady, drains (amber) when you swing off, whole when it's read.
	var mid := size * .5
	c.draw_arc(mid, 52.0, 0, TAU, 64, Color(INK, .15), 6.0)
	var fill: float = lens_node.spec_progress()
	if off: fill = float(lens_node.spec_ring_left) * float(lens_node.spec_off) / .6
	if fill > .005: c.draw_arc(mid, 52.0, -PI * .5, -PI * .5 + TAU * fill, 64, WARN if off or done else INK, 6.0)
	if not done and not off and fill > 0.0:
		var pct := "%d%%" % roundi(fill * 100.0)
		_text(c, mid + Vector2(-_width(pct, 22) * .5, 86), pct, 22, INK)
	var b := _strip(c, 270)
	var lo := .45
	var hi := 2.55
	var yv := func(v: float) -> float: return b.position.y + b.size.y - b.size.y * clampf((v - .0) / 1.0, -.05, 1.05)
	for um in [.5, 1.0, 1.5, 2.0, 2.5]:
		var x: float = b.position.x + b.size.x * (um - lo) / (hi - lo)
		c.draw_line(Vector2(x, b.position.y), Vector2(x, b.position.y + b.size.y - 4), INK_FAINT, 2.0)
		_text(c, Vector2(x - 18, b.position.y + b.size.y + 16), ("%.1f" % um) + (" µm" if um == 2.5 else ""), 20, INK_DIM)
	if trace.size() > 1:
		var pts := PackedVector2Array()
		for i in trace.size(): pts.append(Vector2(b.position.x + b.size.x * i / (trace.size() - 1), yv.call(trace[i])))
		c.draw_polyline(pts, INK, 3.0, true)
	if done:
		var ref: PackedFloat32Array = lens_node.spec_ref_curve()
		for i in range(0, ref.size() - 1, 2):   # dashed
			var a := Vector2(b.position.x + b.size.x * i / (ref.size() - 1), yv.call(ref[i]))
			var z := Vector2(b.position.x + b.size.x * (i + 1) / (ref.size() - 1), yv.call(ref[i + 1]))
			c.draw_line(a, z, WARN, 3.0)
		var words := str(lens_node.spec_words)
		_label_box(c, Vector2(size.x - 48 - _width(words, 30), b.position.y - 44), words, 30, WARN)
	else:
		var words := "OFF TARGET · AGAIN" if off else ("READING…" if int(lens_node.spec_looks) > 0 else ("HOLD E ON IT" if not aimed.is_empty() else "AIM AT A ROCK"))
		_label_box(c, Vector2(48, b.position.y - 44), words, 28, WARN if off else INK)

func _scan(c: Control) -> void:
	var target: Node3D = lens_node.scan_target if lens_node.scan_target != null and is_instance_valid(lens_node.scan_target) else lens_node.scan_aimed()
	var scanning: bool = lens_node.scanning
	var id := str(target.get_meta("scan_id", target.name)) if target != null else ""
	var done := target != null and (lens_node.scanned as Dictionary).has(id)
	if target != null:
		# Mesh lines over the captured faces, and the tracked points.
		var corners: Array = lens_node.scan_corners(target)
		var faces_idx := [[4, 5, 7, 6], [1, 3, 7, 5], [0, 1, 3, 2], [0, 2, 6, 4], [2, 3, 7, 6]]   # +x, +z, -x, -z, top (AABB.get_endpoint: x bit 2, y bit 1, z bit 0)
		for f in 5:
			if not (done or lens_node.face_done(id, f)): continue
			var q: Array = faces_idx[f].map(func(i): return _on_glass(corners[i]))
			if q.any(func(v): return (v as Vector2).x < -9000): continue
			for k in range(1, 6):
				var t := k / 6.0
				c.draw_line((q[0] as Vector2).lerp(q[1], t), (q[3] as Vector2).lerp(q[2], t), Color(INK, .35), 1.5)
				c.draw_line((q[0] as Vector2).lerp(q[3], t), (q[1] as Vector2).lerp(q[2], t), Color(INK, .35), 1.5)
		for entry in lens_node.scan_points(target):
			var p := _on_glass(entry[0])
			if p.x < -9000: continue
			var fresh := maxf(0.0, 1.0 - float(entry[2]) * 3.0)
			c.draw_circle(p, 3.0 + fresh * 5.0, INK)
		# The model being built, in the corner.
		_model(c, target, id, done)
	var b := _strip(c, 116)
	var words := ""
	if target == null: words = "AIM AT IT · E STARTS" if not scanning else "SCANNING · AIM AT IT"
	elif done: words = str(target.get_meta("scan_name", "OBJECT")).to_upper() + " · PRINT FILE"
	elif not scanning: words = str(target.get_meta("scan_name", "OBJECT")).to_upper() + " · E STARTS"
	else:
		var missing: Array = []
		for f in 5:
			if not lens_node.face_done(id, f): missing.append(f)
		words = "WALK ROUND IT" if missing.size() > 1 or not missing.has(4) else ("TOP: LOOK DOWN ON IT" if target.global_position.y + lens_node.scan_box(target).end.y < lens_node.world.player.global_position.y + 1.4 else "TOP: GET CLOSE, LOOK UP AT IT")
	_text(c, Vector2(b.position.x, b.position.y + 38), words, 30, WARN if done else INK)
	if scanning:
		var dot := "● REC"
		_text(c, Vector2(size.x - 32 - _width(dot, 26), b.position.y + 36), dot, 26, Color(1, .35, .3) if fmod(_rot, 1.0) < .6 else Color(1, .35, .3, .3))
	# How far along (2 Dec playtest: "a progress bar when scanning"): a bar
	# across the strip, filling as each side's captured, and its percent.
	if target != null and (scanning or done):
		var f: float = lens_node.scan_progress(id)
		var bar := Rect2(b.position.x, b.position.y + 54, b.size.x - 130, 16)
		c.draw_rect(bar, Color(INK, .15))
		c.draw_rect(Rect2(bar.position, Vector2(bar.size.x * f, bar.size.y)), WARN if done else INK)
		c.draw_rect(bar, Color(INK, .5), false, 1.5)
		var pct := "%d%%" % roundi(f * 100.0)
		_text(c, Vector2(b.end.x - _width(pct, 26), bar.end.y + 2), pct, 26, WARN if done else INK)
	# Done: a stamp across the glass for a few seconds, and a flash.
	var since := (Time.get_ticks_msec() - int(lens_node.just_scanned_at)) / 1000.0
	if since < 3.0 and str(lens_node.just_scanned) != "":
		if since < .25: c.draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, (.25 - since) * 1.6))
		var a := clampf((3.0 - since) / .6, 0.0, 1.0)
		var top := "SCAN COMPLETE"
		var low := "PRINT FILE SAVED · " + str(lens_node.scan_label(str(lens_node.just_scanned))).to_upper()
		var w := maxf(_width(top, 54), _width(low, 28)) + 80
		var box := Rect2(size.x * .5 - w * .5, size.y * .38 - 70, w, 140)
		c.draw_rect(box, Color(STRIP_BG, .92 * a))
		c.draw_rect(box, Color(WARN, a), false, 4.0)
		_text(c, Vector2(size.x * .5 - _width(top, 54) * .5, box.position.y + 70), top, 54, Color(WARN, a))
		_text(c, Vector2(size.x * .5 - _width(low, 28) * .5, box.position.y + 114), low, 28, Color(INK, a))

## A little turning box with its faces filled where they're captured and dashed where they're not.
func _model(c: Control, target: Node3D, id: String, done: bool) -> void:
	var r := Rect2(size.x - 280, 90, 248, 248)
	c.draw_rect(r, Color(.016, .04, .027, .82))
	c.draw_rect(r, INK_DIM, false, 2.0)
	var box: AABB = lens_node.scan_box(target)
	var s := box.size / maxf(.01, maxf(box.size.x, maxf(box.size.y, box.size.z)))
	var mid := r.get_center() + Vector2(0, 14)
	var proj := func(v: Vector3) -> Vector2:
		var w := Basis(Vector3.RIGHT, .5) * (Basis(Vector3.UP, _rot * .6) * v)
		return mid + Vector2(w.x, -w.y) * 80.0
	var corner := func(i: int) -> Vector3:
		return Vector3((i >> 2) & 1, (i >> 1) & 1, i & 1) * s - s * .5
	var faces_idx := [[4, 5, 7, 6], [1, 3, 7, 5], [0, 1, 3, 2], [0, 2, 6, 4], [2, 3, 7, 6]]
	for f in 5:
		var q := PackedVector2Array()
		for i in faces_idx[f]: q.append(proj.call(corner.call(i)))
		if done or lens_node.face_done(id, f):
			c.draw_colored_polygon(q, Color(INK, .35))
			q.append(q[0])
			c.draw_polyline(q, INK, 2.0)
		else:
			for k in 4:
				var a: Vector2 = q[k]
				var z: Vector2 = q[(k + 1) % 4]
				for t in range(0, 10, 2): c.draw_line(a.lerp(z, t / 10.0), a.lerp(z, (t + 1) / 10.0), Color(INK, .35), 1.5)
	var words := "CLOSED · PRINT FILE" if done else "MODEL · OPEN SIDES"
	_text(c, Vector2(r.position.x + 14, r.end.y - 14), words, 20, WARN if done else INK_DIM)

func _signal(c: Control) -> void:
	var b := _strip(c, 300)
	var plot: PackedFloat32Array = lens_node.sig_plot
	var att := int(lens_node.sig_att)
	var floor_db: float = lens_node.SIG_FLOOR
	var span: float = lens_node.SIG_SPAN
	var base := b.position.y + b.size.y - 34
	var top := b.position.y + 6
	var labels := ["N", "E", "S", "W", "N"]
	for i in 5:
		var x := b.position.x + b.size.x * i / 4.0
		c.draw_line(Vector2(x, top), Vector2(x, base), INK_FAINT, 2.0)
		_text(c, Vector2(x - 8, b.position.y + b.size.y - 4), labels[i], 22, INK_DIM)
	if lens_node.dim("signal"):
		_label_box(c, Vector2(48, b.position.y - 44), "NOTHING TO HEAR YET", 28, WARN)
		return
	var n := plot.size()
	for i in n:
		if plot[i] < -900.0: continue
		var v := clampf((plot[i] - floor_db - att) / span, 0.0, 1.0)
		var x := b.position.x + b.size.x * i / float(n - 1)
		c.draw_rect(Rect2(x - 5, base - (base - top) * v, 10, (base - top) * v), WARN if v > .92 else INK)
	var hx := b.position.x + b.size.x * float(lens_node.sig_heading) / 360.0
	c.draw_line(Vector2(hx, top - 6), Vector2(hx, base + 4), FG, 3.0)
	if float(lens_node.signal_mark) >= 0.0:
		var mx := b.position.x + b.size.x * float(lens_node.signal_mark) / 360.0
		for y in range(int(top), int(base), 14): c.draw_line(Vector2(mx, y), Vector2(mx, y + 7), WARN, 2.0)
	var dbm := "%d dBm" % roundi(float(lens_node.sig_now))
	var att_words := "ATT %s dB" % ("-%d" % att if att > 0 else "0")
	var w := _width(dbm, 30) + _width(att_words, 30) + 40
	c.draw_rect(Rect2(size.x - 48 - w - 14, b.position.y - 70, w + 28, 52), STRIP_BG)
	_text(c, Vector2(size.x - 48 - w, b.position.y - 32), dbm, 30, INK)
	_text(c, Vector2(size.x - 48 - _width(att_words, 30), b.position.y - 32), att_words, 30, WARN if att > 0 else INK_DIM)
	# The peak you're facing: above or below you, and (with the demodulator) its shape.
	var facing: Dictionary = lens_node.sig_facing()
	if not facing.is_empty():
		var hw := str(facing.height_words)
		var dy := float(facing.dy)
		var ax := 48.0 + 12.0
		var ay := b.position.y - 46.0
		c.draw_rect(Rect2(34, b.position.y - 70, _width(hw, 28) + 78, 52), STRIP_BG)
		if dy > 6.0: c.draw_colored_polygon(PackedVector2Array([Vector2(ax, ay - 12), Vector2(ax - 11, ay + 8), Vector2(ax + 11, ay + 8)]), INK)
		elif dy < -6.0: c.draw_colored_polygon(PackedVector2Array([Vector2(ax, ay + 12), Vector2(ax - 11, ay - 8), Vector2(ax + 11, ay - 8)]), INK)
		else: c.draw_rect(Rect2(ax - 11, ay - 2, 22, 4), INK)
		_text(c, Vector2(ax + 24, b.position.y - 34), hw, 28, INK)
		var words := str(facing.words)
		if not words.is_empty():
			var y := b.position.y - 92.0
			c.draw_rect(Rect2(34, y - 34, _width(words, 26) + 112, 48), STRIP_BG)
			_shape_glyph(c, Rect2(48, y - 24, 52, 28), str(facing.shape))
			_text(c, Vector2(112, y), words, 26, WARN)
	var hint := "TURN TO SWEEP · E MARK"
	if lens_node.demod and lens_node.bands().size() > 1: hint += " · WHEEL TUNE: " + ("ALL" if str(lens_node.band) == "all" else str(lens_node.SHAPE_WORDS.get(str(lens_node.band), "")))
	_text(c, Vector2(size.x - 32 - _width(hint, 22), 96), hint, 22, INK_DIM)

## Warm amber, cold blue; faint when it's close to the ground round you.
static func _th_colour(d: float, most := .6) -> Color:
	var a := clampf((absf(d) - 3.0) / 20.0, 0.0, 1.0) * most
	return Color(1.0, .62, .2, a) if d > 0.0 else Color(.35, .75, 1.0, a)

func _thermal(c: Control) -> void:
	var you: Vector3 = lens_node.world.player.global_position
	# The ground ahead, soft patches.
	for s in lens_node.th_samples:
		var at: Vector3 = s.at
		var p := _on_glass(at)
		if p.x < -999.0: continue
		var dist := maxf(4.0, Vector2(at.x - you.x, at.z - you.z).length())
		c.draw_circle(p, clampf(900.0 / dist, 10.0, 70.0), _th_colour(float(s.d), .35))
	# The heart's cracks: thin, faint, close up.
	var seen: float = lens_node.th_crack_seen()
	for q in lens_node.th_cracks:
		var p := _on_glass(q + Vector3(0, .1, 0))
		if p.x > -999.0: c.draw_circle(p, 5.0, Color(1.0, .62, .2, .45 * seen))
	# Outcrops and the holes into the ground.
	for f in lens_node.th_features:
		var at: Vector3 = f.at
		var p := _on_glass(at)
		if p.x < -999.0: continue
		var dist := maxf(4.0, Vector2(at.x - you.x, at.z - you.z).length())
		var r := clampf(float(f.radius) * 700.0 / dist, 5.0, 120.0)
		var colour := _th_colour(float(f.d), .95)
		if colour.a <= .01: continue
		c.draw_circle(p, r, colour)
		if str(f.kind) != "outcrop": c.draw_arc(p, r + 6.0, 0, TAU, 32, Color(colour, colour.a * .6), 2.0)
	var mid := size * .5
	_crosshair(c, mid, INK)
	# The strip: a scale from -110 to 0 °C, your ground and the aim on it.
	var b := _strip(c, 190)
	var lo := -110.0
	var hi := 0.0
	var bar := Rect2(b.position.x, b.position.y + 50, b.size.x, 26)
	for k in 40:
		var t := k / 39.0
		c.draw_rect(Rect2(bar.position.x + bar.size.x * k / 40.0, bar.position.y, bar.size.x / 40.0 + 1.0, bar.size.y), Color(.08, .2, .55).lerp(Color(1.0, .62, .2), t))
	var at_x := func(t: float) -> float: return bar.position.x + bar.size.x * clampf((t - lo) / (hi - lo), 0.0, 1.0)
	c.draw_line(Vector2(at_x.call(float(lens_node.th_ref)), bar.position.y - 8), Vector2(at_x.call(float(lens_node.th_ref)), bar.end.y + 8), INK_DIM, 4.0)
	var aim := float(lens_node.th_aim)
	if not is_nan(aim): c.draw_line(Vector2(at_x.call(aim), bar.position.y - 12), Vector2(at_x.call(aim), bar.end.y + 12), FG, 4.0)
	for t in [-100, -75, -50, -25, 0]:
		_text(c, Vector2(at_x.call(float(t)) - 16, bar.end.y + 30), "%d" % t, 20, INK_DIM)
	var words := ("AIM %d °C" % roundi(aim)) if not is_nan(aim) else "AIM · NOTHING IN REACH"
	words += "   GROUND %d °C" % roundi(float(lens_node.th_ref))
	_text(c, Vector2(b.position.x, b.position.y + 30), words, 26, INK)
	var hour: float = lens_node.th_hour()
	if lens_node.THERMAL.flat(hour):
		var fw: String = lens_node.THERMAL.flat_words(hour)
		_label_box(c, Vector2(size.x - 48 - _width(fw, 26), b.position.y - 32), fw, 26, WARN)
	# The hole you're facing: above or below you.
	var facing: Dictionary = lens_node.th_facing()
	if not facing.is_empty():
		var hw := ("WARM SPOT · " if float(facing.d) > 0.0 else "COOL SPOT · ") + str(facing.height_words)
		_label_box(c, Vector2(48, b.position.y - 32), hw, 26, WARN if float(facing.d) > 0.0 else Color(.55, .85, 1.0))
	_text(c, Vector2(size.x - 32 - _width("E MARK", 22), 96), "E MARK", 22, INK_DIM)

## A little picture of each shape: a flat carrier, a slow blip.
func _shape_glyph(c: Control, r: Rect2, shape: String) -> void:
	var pts := PackedVector2Array()
	for i in 27:
		var t := i / 26.0
		var v := 0.0
		match shape:
			"blip": v = 1.0 if fmod(t * 2.0, 1.0) < .12 else 0.0
			_: v = .5
		pts.append(Vector2(r.position.x + r.size.x * t, r.end.y - r.size.y * v))
	c.draw_polyline(pts, WARN, 3.0)

func _wheel(c: Control) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, size), Color(.016, .04, .027, .35))
	var mid := size * .5 + Vector2(0, 10)
	var r0 := 80.0
	var r1 := 250.0
	var hover := str(lens_node.wheel_hover())
	var count: int = lens_node.LENSES.size()
	var half := PI / count
	for i in count:
		var id: String = lens_node.LENSES[i]
		var a: float = -PI / 2.0 + i * TAU / count
		var is_dim: bool = lens_node.dim(id)
		var on: bool = hover == str(id)
		var lift := Vector2.from_angle(a) * (16.0 if on else 0.0)
		var poly := PackedVector2Array()
		var a0 := a - half + .05
		var a1 := a + half - .05
		for k in 13: poly.append(mid + lift + Vector2.from_angle(lerpf(a0, a1, k / 12.0)) * r1)
		for k in 13: poly.append(mid + lift + Vector2.from_angle(lerpf(a1, a0, k / 12.0)) * r0)
		c.draw_colored_polygon(poly, Color(.08, .24, .16, .78) if on else Color(.016, .047, .03, .6))
		var edge := poly.duplicate()
		edge.append(poly[0])
		c.draw_polyline(edge, INK if on else Color(INK, .15 if is_dim else .4), 4.0 if on else 2.0)
		var words: String = lens_node.NAMES[id] if lens_node.has_lens(str(id)) else "· · ·"
		var centre := mid + lift + Vector2.from_angle(a) * (r0 + r1) * .5
		var colour := Color(INK, .25) if is_dim else (INK if on else Color(INK, .75))
		_text(c, centre + Vector2(-_width(words, 26) * .5, 10), words, 26, colour)
	var pick: Vector2 = lens_node.wheel_pick
	c.draw_line(mid, mid + pick, Color(FG, .4), 2.0)
	c.draw_circle(mid + pick, 9.0, FG)
	var b := _strip(c, 80)
	var words := ("LET GO OF C: " + str(lens_node.NAMES[hover])) if not hover.is_empty() else "HOLD C · CHOOSE A LENS"
	if hover.is_empty() and pick.length() > lens_node.WHEEL_PICK and lens_node.dim("signal"): words = "SIGNAL · NOTHING TO HEAR YET"
	_text(c, Vector2(b.position.x, b.position.y + 32), words, 28, INK)
