class_name MHMachine
extends RefCounted

## A broken machine's brain (the repair kit, docs/archive/design-notes/silent-outposts.md §13).
## Every machine in the game is this plus a data file (data/machines/<id>.json)
## plus a model with named spots for its pieces (scripts/machine_piece.gd).
## Pure logic: no nodes, so it's tested headless (tests/repair_kit_test.gd).
##
## The data says:
## - "log": the last lines it wrote before it stopped (shown on its display
##   when the jump pack wakes it, or when it's live and faulted).
## - "parts": {id: {kind, state, label, ...}}. States: "good", and the bad
##   ones: "dusty" (brush it), "frozen" (hand heater), "cracked" (splice it),
##   "loose" (a connector backed out: reseat it, bare hands),
##   "bad" (a scorched part: pull it and fit a good one), "missing".
##   A socket's part has "part": the part's kind (a relay, a fuse...).
##   A part with "behind": a panel's id is reached only with that panel open.
##   "live": true parts bite if you work on them powered (safe it first).
## - "chain": the power path, source first. Power gets as far as the first
##   bad part on it; junction lamps ("junction" parts) show how far.
## - "breakers": {id: {label, closed, trips_on: [part ids], main}}. A breaker
##   with trips_on trips again the moment power reaches a bad part it guards.
##   The "main" breaker isolates everything: open it before working inside.
## - "restart": the steps back to running, in order. {id, label, press}:
##   press steps are done at the display (E); others pass on their own once
##   their need is met ("bus": power through every breaker; "seconds": n).
##   "test": true checks every part and names the first bad one.
##   "precharge": true is the battery bank's pre-charge (at the display,
##   machine_view.gd): bring the bus up to the batteries, then close the
##   contactor. Too soon and it bangs open again. With "jump": true it's
##   the jump pack doing it (the batteries' low-voltage lockout): a charge.
## - "powered_by": another machine's id. Its display is live while that one
##   runs (Walker 1's screen, on the Depot's link).

signal changed
signal ran

const BAD := ["dusty", "frozen", "cracked", "loose", "bad", "missing"]
const WAKE_SECONDS := 60.0       # old saves only: the jump pack now holds it while clipped on
## The pre-charge: the battery bank's volts, and how near the bus must be to close.
const BANK_VOLTS := 48.0
const CLOSE_WITHIN := 1.5

var id := ""
var data: Dictionary = {}
var name := ""
var parts: Dictionary = {}      # id -> state
var breakers: Dictionary = {}   # id -> closed (bool)
var step := 0                   # restart steps passed
var running := false
var woken := 0.0                # >0: the jump pack's on its terminals and the controller's up
var clipped := false            # the jump pack's leads are on (it runs as long as they are)
var _timer := 0.0               # a timed restart step's progress
var last_trip := ""             # the breaker that last tripped (for the display)
var last_test := ""             # what the last self-test said
var external_power := false     # set by whoever owns powered_by
## What you've found out (the slate's repair card, scripts/pda_screen.gd):
## part id -> the state you saw it in; "gap" -> the last piece power reached
## when the screen showed where it stops; "screen" -> you've read its screen.
var seen: Dictionary = {}

static func load_data(machine_id: String) -> Dictionary:
	var path := "res://data/machines/%s.json" % machine_id
	if not FileAccess.file_exists(path): return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}

static func make(machine_id: String, saved: Dictionary = {}) -> MHMachine:
	var m := MHMachine.new()
	m.setup(machine_id, load_data(machine_id), saved)
	return m

func setup(machine_id: String, spec: Dictionary, saved: Dictionary = {}) -> void:
	id = machine_id
	data = spec
	name = str(spec.get("name", machine_id))
	for p in (spec.get("parts", {}) as Dictionary): parts[str(p)] = str(spec.parts[p].get("state", "good"))
	for b in (spec.get("breakers", {}) as Dictionary): breakers[str(b)] = bool(spec.breakers[b].get("closed", true))
	load_state(saved)
	# "no_wake": no dead screen to read first; "found": faults marked from the start.
	if bool(spec.get("no_wake", false)): seen["screen"] = true
	for pid in spec.get("found", []):
		if is_bad(str(pid)) and not seen.has(str(pid)): seen[str(pid)] = state_of(str(pid))

# ---------- reading it ----------

func part(pid: String) -> Dictionary:
	return (data.get("parts", {}) as Dictionary).get(pid, {})

func label(pid: String) -> String:
	return str(part(pid).get("label", pid))

func state_of(pid: String) -> String:
	return str(parts.get(pid, "good"))

func is_bad(pid: String) -> bool:
	return state_of(pid) in BAD

func chain() -> Array:
	return data.get("chain", [])

## How far along the chain power gets: the index of the last piece it
## reaches (-1: not even the source).
func reach() -> int:
	var path := chain()
	for i in path.size():
		var pid := str(path[i])
		if is_bad(pid): return i - 1
		# A breaker on the chain: power stops at an open one.
		if breakers.has(pid) and not bool(breakers[pid]): return i
	return path.size() - 1

## Power reaches this piece of the chain (a junction's lamp is lit).
func powered_at(pid: String) -> bool:
	var i := chain().find(pid)
	return i >= 0 and i <= reach()

## Power all the way through and every breaker closed.
func bus_live() -> bool:
	if not data.has("chain"):
		if not external_power: return false
	elif reach() < chain().size() - 1: return false
	for b in breakers:
		if not bool(breakers[b]): return false
	return true

func main_breaker() -> String:
	for b in breakers:
		if bool((data.breakers[b] as Dictionary).get("main", false)): return str(b)
	return ""

## Safe to put your hands in: the main breaker is open, or there's no power
## anywhere to bite.
func safed() -> bool:
	var main := main_breaker()
	if not main.is_empty() and not bool(breakers[main]): return true
	if data.has("chain"): return reach() < 0
	return not external_power

## Working on this part now would bite you.
func live_at(pid: String) -> bool:
	if not bool(part(pid).get("live", false)): return false
	if safed(): return false
	# On the chain, it bites only if power reaches it.
	var i := chain().find(pid)
	if i >= 0: return i <= reach() + 1   # a cracked connector carries power up to its break
	return true

## The display: "dark", "woken" (the jump pack: the fault log) or "live".
func display_state() -> String:
	if display_powered(): return "live"
	if woken > 0.0: return "woken"
	return "dark"

func display_powered() -> bool:
	if data.has("powered_by"): return external_power
	return bus_live() or running

func log_lines() -> Array:
	return data.get("log", [])

func steps() -> Array:
	return data.get("restart", [])

func current_step() -> Dictionary:
	var all := steps()
	return all[step] if step < all.size() else {}

func status() -> String:
	if running: return "running"
	if display_state() == "live" and step > 0: return "restarting"
	return "faulted" if bad_parts().size() > 0 else "dead"

func bad_parts() -> Array:
	var out: Array = []
	for pid in parts:
		if is_bad(str(pid)): out.append(str(pid))
	return out

## What the display says, line by line (text is fine: it's a working display).
func screen_lines() -> Array:
	var out: Array = []
	match display_state():
		"dark": return []
		"woken":
			out.append("%s · LAST LOG" % name.to_upper())
			for line in log_lines(): out.append(str(line))
			out.append("ON THE JUMP PACK")
			return out
	out.append(name.to_upper() + (" · RUNNING" if running else ""))
	if running:
		for line in data.get("running_lines", []): out.append(str(line))
		return out
	if not last_trip.is_empty(): out.append("%s TRIPPED · FAULT ON LINE" % str(data.breakers[last_trip].get("label", last_trip)))
	for b in breakers:
		if not bool(breakers[b]): out.append("%s OPEN" % str(data.breakers[b].get("label", b)))
	if not last_test.is_empty(): out.append(last_test)
	var s := current_step()
	if not s.is_empty():
		out.append("NEXT · %s" % str(s.get("label", "")).to_upper() + (" · E" if bool(s.get("press", false)) else ""))
	return out

# ---------- doing things to it ----------

## The jump pack booted it: a dead display shows its log and its power path
## for as long as the pack stays clipped on (machine_view.gd's clip and hold).
func wake() -> bool:
	if display_state() != "dark": return false
	woken = WAKE_SECONDS
	clipped = true
	changed.emit()
	return true

## The leads come off: the controller drops.
func unclip() -> void:
	if not clipped and woken <= 0.0: return
	clipped = false
	woken = 0.0
	changed.emit()

## The pre-charge step is the one waiting.
func wants_precharge() -> bool:
	return bool(current_step().get("precharge", false)) and display_state() == "live" and bus_live()

## The contactor closed with the bus at `volts`: done if near enough the bank,
## else it bangs open (false).
func close_contactor(volts: float) -> bool:
	if not wants_precharge(): return false
	if absf(volts - BANK_VOLTS) > CLOSE_WITHIN: return false
	_advance()
	changed.emit()
	return true

## Flip a breaker. Returns "closed", "opened" or "tripped".
func flip(bid: String) -> String:
	if not breakers.has(bid): return ""
	if bool(breakers[bid]):
		breakers[bid] = false
		changed.emit()
		return "opened"
	breakers[bid] = true
	last_trip = ""
	if _trips(bid):
		breakers[bid] = false
		last_trip = bid
		changed.emit()
		return "tripped"
	changed.emit()
	return "closed"

## A protective breaker trips while power reaches a bad part it guards.
func _trips(bid: String) -> bool:
	var spec: Dictionary = data.breakers[bid]
	for pid in spec.get("trips_on", []):
		if not is_bad(str(pid)): continue
		var i := chain().find(str(pid))
		if i < 0:
			if external_power: return true
			continue
		# The source is good and power gets as far as the fault's break.
		if reach() >= 0 and reach() >= i - 1: return true
	return false

## The fix a bad part takes by hand: "brush", "heat", "splice", "reseat", or "" (it's
## swapped, not mended, or it's fine).
func fix_for(pid: String) -> String:
	match state_of(pid):
		"dusty": return "brush"
		"frozen": return "heat"
		"cracked": return "splice"
		"loose": return "reseat"
	return ""

## Mend a part in place (brush, heater, splice, reseat).
func mend(pid: String) -> bool:
	if fix_for(pid).is_empty(): return false
	parts[pid] = "good"
	_recheck()
	changed.emit()
	return true

## Panels and other parts with plain states ("shut"/"open").
func set_state(pid: String, st: String) -> void:
	if not parts.has(pid) or parts[pid] == st: return
	parts[pid] = st
	changed.emit()

## A socket's part can be reached: no panel in the way, or its panel's open.
func reachable(pid: String) -> bool:
	var behind := str(part(pid).get("behind", ""))
	return behind.is_empty() or state_of(behind) == "open"

## Pull a socket's part. Returns the part's kind with "bad:" before it if it
## was scorched (scrap), or "" if there's nothing to pull.
func pull(pid: String) -> String:
	var st := state_of(pid)
	if st == "missing": return ""
	var kind := str(part(pid).get("part", pid))
	parts[pid] = "missing"
	if st == "good" and (running or step > 0):
		# Stripped: it won't run now, and comes back from the first step.
		running = false
		step = 0
	_recheck()
	changed.emit()
	return ("bad:" if st == "bad" else "") + kind

## Fit a good part into an empty socket. False if it's not the kind it takes.
func fit(pid: String, kind: String) -> bool:
	if state_of(pid) != "missing" or kind != str(part(pid).get("part", pid)): return false
	parts[pid] = "good"
	_recheck()
	changed.emit()
	return true

## After a change: protective breakers that guard a fault power can reach trip.
func _recheck() -> void:
	for b in breakers:
		if bool(breakers[b]) and _trips(str(b)):
			breakers[b] = false
			last_trip = str(b)

## E at the live display: the current step, if it's done by hand. Returns
## what happened, for the notice: "" (nothing to do), "done", or a reason.
func press() -> String:
	if display_state() != "live": return ""
	var s := current_step()
	if s.is_empty() or not bool(s.get("press", false)): return ""
	if bool(s.get("test", false)):
		var bad := bad_parts()
		if not bad.is_empty():
			last_test = "SELF-TEST FAIL · %s" % label(str(bad[0])).to_upper()
			changed.emit()
			return last_test
		last_test = "SELF-TEST PASS"
	_advance()
	return "done"

func _advance() -> void:
	step += 1
	_timer = 0.0
	if step >= steps().size() and not running:
		running = true
		changed.emit()
		ran.emit()
	else: changed.emit()

## Time passes: the wake runs down, timed and automatic steps go on.
func tick(delta: float) -> void:
	if woken > 0.0 and not clipped:
		woken = maxf(0.0, woken - delta)
		if woken <= 0.0: changed.emit()
	if running: return
	var s := current_step()
	if s.is_empty() or bool(s.get("press", false)) or bool(s.get("precharge", false)): return
	if bool(s.get("bus", false)) and not bus_live(): return
	if s.has("seconds"):
		_timer += delta
		if _timer < float(s.seconds): return
	elif not bool(s.get("bus", false)): return
	_advance()

## Seconds left on a timed step, for the display.
func step_left() -> float:
	var s := current_step()
	return maxf(0.0, float(s.get("seconds", 0.0)) - _timer) if s.has("seconds") else 0.0

# ---------- what you've found: the screen's power path and the repair card ----------

## The controller's view of its power path, for the screen's diagram: one
## entry per piece, {id, label, kind ("source", "breaker", "part", "end"),
## lit, flag ("" | "fault" | "open" | "tripped" | "unknown")}. It knows its
## source's output and its breakers, and where the voltage stops (its junction
## sense lines); not what's wrong in between: that's a "?" to go and look at.
func path_view() -> Array:
	var out: Array = []
	var path := chain()
	if path.is_empty():
		# No power path of its own (Walker 1): its parts and what its log says.
		for pid in data.get("parts", {}):
			if str(part(str(pid)).get("kind", "")) == "panel": continue
			out.append({"id": str(pid), "label": _short(str(pid)), "kind": "part", "lit": external_power, "flag": "fault" if is_bad(str(pid)) else ""})
		return out
	var r := reach()
	var gap_after := r if r >= 0 and r < path.size() - 1 else -1
	for i in path.size():
		var pid := str(path[i])
		var e := {"id": pid, "label": _short(pid), "lit": i <= r, "flag": ""}
		if breakers.has(pid):
			e["kind"] = "breaker"
			if not bool(breakers[pid]): e["flag"] = "tripped" if last_trip == pid else "open"
		elif i == 0:
			e["kind"] = "source"
			if is_bad(pid): e["flag"] = "fault"   # its output reads zero: the controller knows that much
		else:
			e["kind"] = "part"
			# Past where the voltage stops, up to the next box that can sense it: unknown.
			if gap_after >= 0 and i > gap_after and not breakers.has(str(path[gap_after])) and str(part(pid).get("kind", "")) != "junction":
				var sensed_before := false
				for k in range(gap_after + 1, i):
					if str(part(str(path[k])).get("kind", "")) == "junction": sensed_before = true
				if not sensed_before: e["flag"] = "unknown"
		out.append(e)
	out.append({"id": "bus", "label": "BATTERIES", "kind": "end", "lit": bus_live(), "flag": ""})
	return out

func _short(pid: String) -> String:
	if breakers.has(pid): return str(data.breakers[pid].get("label", pid)).to_upper()
	var kind := str(part(pid).get("kind", ""))
	match kind:
		"array": return "SOLAR"
		"junction": return "J-BOX"
		"connector": return "CABLE JOINT"
		"power_unit": return "POWER UNIT"
		"joint": return "ACTUATOR"
		"socket": return str(part(pid).get("label", pid)).to_upper()
	return label(pid).to_upper()

## You read its screen: note what it showed (faults it can sense, where power stops).
func note_screen() -> void:
	var before := seen.duplicate()
	_note_screen()
	if seen != before: changed.emit()

func _note_screen() -> void:
	seen["screen"] = true
	var path := chain()
	if path.is_empty():
		for pid in parts:
			if is_bad(str(pid)) and not seen.has(str(pid)): seen[str(pid)] = state_of(str(pid))
		return
	if path.size() > 0 and is_bad(str(path[0])) and not seen.has(str(path[0])): seen[str(path[0])] = state_of(str(path[0]))
	var r := reach()
	if r >= 0 and r < path.size() - 1 and not breakers.has(str(path[r])): seen["gap"] = str(path[r])

## You looked at a part up close.
func note_part(pid: String) -> void:
	if is_bad(pid) and not seen.has(pid):
		seen[pid] = state_of(pid)
		changed.emit()

## The slate's repair card: what you've found and what each needs, in your
## words. [{text, done}].
func card_lines() -> Array:
	var out: Array = []
	if not seen.has("screen") and seen.size() == 0: return out
	if running:
		out.append({"text": "Running.", "done": true})
		return out
	# A guided machine ("guided": true in its data) knows its own fault, as a
	# printer does, and puts the one next thing to do first (2 Dec playtest).
	var next := next_step()
	if not next.is_empty(): out.append({"text": "Next: " + next, "done": false, "next": true})
	var order: Array = chain().duplicate()
	for pid in parts:
		if not order.has(pid): order.append(pid)
	var unknown_found := false
	for pid in order:
		var id := str(pid)
		if breakers.has(id) or not seen.has(id): continue
		if is_bad(id):
			var spec := part(id)
			var line := "%s: %s." % [label(id), _state_words(state_of(id))]
			match state_of(id):
				"dusty": line += " Brush it off (hammer out, hold the left mouse)."
				"frozen": line += " Thaw it with your glove heater: hold E on it (it runs on suit power)." if MHRepairKit.heater else " You've nothing to warm it with yet."
				"loose": line += " Push it home and lock it: hold E on it, bare hands."
				"cracked": line += " Splice it (hammer out, hold the left mouse)."
				"bad": line += " Pull it and fit a good one."
				"missing": line += " Fit a good %s." % str(spec.get("part", "part")).replace("_", " ")
			if not str(spec.get("behind", "")).is_empty() and not reachable(id): line += " It's behind the %s." % label(str(spec.behind)).to_lower()
			if bool(spec.get("live", false)) and not main_breaker().is_empty(): line += " It's live: open %s first." % str(data.breakers[main_breaker()].get("label", "MAIN"))
			out.append({"text": line, "done": false})
			if chain().has(id): unknown_found = true
		else:
			out.append({"text": "%s: fixed." % label(id), "done": true})
	if seen.has("gap") and not unknown_found:
		var r := reach()
		var at := str(seen.gap)
		if r >= 0 and r < chain().size() - 1 and chain().find(at) >= 0 and chain().find(at) >= r:
			out.append({"text": "No power past the %s. Walk the cable on from it and look for the fault." % label(at).to_lower(), "done": false})
	var main := main_breaker()
	for b in breakers:
		if bool(breakers[b]): continue
		var name_b := str(data.breakers[b].get("label", b))
		if str(b) == main: out.append({"text": "%s is open: safe to work. Close it when your hands are out." % name_b, "done": false})
		elif seen.has("screen"): out.append({"text": "%s is open%s. Close it once the line's fixed." % [name_b, " (it tripped)" if last_trip == str(b) else ""], "done": false})
	if display_state() == "live" and not current_step().is_empty():
		out.append({"text": "At the screen: %s." % str(current_step().get("label", "")).to_lower(), "done": false})
	return out

## A guided machine's one next thing to do, in your words ("" when it isn't
## guided, or it's running).
func next_step() -> String:
	if not bool(data.get("guided", false)) or running: return ""
	if display_state() == "dark" and not seen.has("screen"):
		return "clip the jump pack onto the service port under the dark screen, to read what went wrong."
	var main := main_breaker()
	var main_closed := not main.is_empty() and bool(breakers.get(main, false))
	var main_name := str(data.breakers[main].get("label", "MAIN")) if not main.is_empty() else ""
	var order: Array = chain().duplicate()
	for pid in parts:
		if not order.has(pid): order.append(pid)
	for pid in order:
		var id := str(pid)
		if breakers.has(id) or not is_bad(id): continue
		var spec := part(id)
		var what := label(id).to_lower()
		if bool(spec.get("live", false)) and main_closed:
			return "open %s in the cabinet (E): the %s is live." % [main_name, what]
		if not str(spec.get("behind", "")).is_empty() and not reachable(id):
			return "open the %s to reach the %s." % [label(str(spec.behind)).to_lower(), what]
		match state_of(id):
			"dusty": return "hammer out (2), then hold the left mouse on the %s to brush it off." % what
			"frozen":
				if not MHRepairKit.heater: return "the %s is frozen solid, and you've nothing to warm it with yet." % what
				return "hold E on the %s: your glove heater thaws it (suit power)." % what
			"loose": return "hold E on the %s to push it home and lock it (bare hands)." % what
			"cracked": return "hammer out (2), then hold the left mouse on the %s to splice it." % what
			"bad": return "hammer out (2), then hold the left mouse on the %s to pull it." % what
			"missing": return "fit a good %s in the %s." % [str(spec.get("part", "part")).replace("_", " "), what]
	if not main.is_empty() and not main_closed: return "close %s in the cabinet (E): the line's mended." % main_name
	for b in breakers:
		if not bool(breakers[b]): return "close %s in the cabinet (E)." % str(data.breakers[b].get("label", b))
	if display_state() != "live": return "go to the screen."
	var st := current_step()
	if st.is_empty(): return ""
	if bool(st.get("precharge", false)):
		if bool(st.get("jump", false)): return "at the screen: %s. Hold E to bring the bus up off the jump pack (1 charge), and press Space as the needle meets the batteries' mark." % str(st.get("label", "")).to_lower()
		return "at the screen, hold E to pre-charge the batteries, and Space to close the contactor as the needle meets the bank's mark."
	if bool(st.get("press", false)): return "at the screen: %s (E)." % str(st.get("label", "")).to_lower()
	return "wait: %s." % str(st.get("label", "")).to_lower()

static func _state_words(st: String) -> String:
	match st:
		"dusty": return "buried in dust"
		"frozen": return "frozen solid"
		"cracked": return "cracked and scorched"
		"loose": return "worked loose"
		"bad": return "scorched"
		"missing": return "empty socket"
	return st

# ---------- saving ----------

func export_state() -> Dictionary:
	return {"parts": parts.duplicate(), "breakers": breakers.duplicate(), "step": step, "running": running, "woken": woken, "timer": _timer, "last_trip": last_trip, "last_test": last_test, "seen": seen.duplicate()}

func load_state(saved: Dictionary) -> void:
	if saved.is_empty(): return
	for p in (saved.get("parts", {}) as Dictionary): parts[str(p)] = str(saved.parts[p])
	for b in (saved.get("breakers", {}) as Dictionary): breakers[str(b)] = bool(saved.breakers[b])
	step = int(saved.get("step", 0))
	running = bool(saved.get("running", false))
	woken = 0.0   # the pack's leads never stay on through a save
	seen = (saved.get("seen", {}) as Dictionary).duplicate()
	_timer = float(saved.get("timer", 0.0))
	last_trip = str(saved.get("last_trip", ""))
	last_test = str(saved.get("last_test", ""))
