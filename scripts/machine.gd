class_name MHMachine
extends RefCounted

## A broken machine's brain (the repair kit, docs/silent-outposts.md §13).
## Every machine in the game is this plus a data file (data/machines/<id>.json)
## plus a model with named spots for its pieces (scripts/machine_piece.gd).
## Pure logic: no nodes, so it's tested headless (tests/repair_kit_test.gd).
##
## The data says:
## - "log": the last lines it wrote before it stopped (shown on its display
##   when the jump pack wakes it, or when it's live and faulted).
## - "parts": {id: {kind, state, label, ...}}. States: "good", and the bad
##   ones: "dusty" (brush it), "frozen" (hand heater), "cracked" (splice it),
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
## - "powered_by": another machine's id. Its display is live while that one
##   runs (Walker 1's screen, on the Depot's link).

signal changed
signal ran

const BAD := ["dusty", "frozen", "cracked", "bad", "missing"]
const WAKE_SECONDS := 60.0

var id := ""
var data: Dictionary = {}
var name := ""
var parts: Dictionary = {}      # id -> state
var breakers: Dictionary = {}   # id -> closed (bool)
var step := 0                   # restart steps passed
var running := false
var woken := 0.0                # seconds of jump-pack wake left
var _timer := 0.0               # a timed restart step's progress
var last_trip := ""             # the breaker that last tripped (for the display)
var last_test := ""             # what the last self-test said
var external_power := false     # set by whoever owns powered_by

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
			out.append("JUMP PACK · %ds" % ceili(woken))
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

## The jump pack: a dead display shows its log for a minute.
func wake() -> bool:
	if display_state() != "dark": return false
	woken = WAKE_SECONDS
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

## The fix a bad part takes by hand: "brush", "heat", "splice", or "" (it's
## swapped, not mended, or it's fine).
func fix_for(pid: String) -> String:
	match state_of(pid):
		"dusty": return "brush"
		"frozen": return "heat"
		"cracked": return "splice"
	return ""

## Mend a part in place (brush, heater, splice).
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
	if woken > 0.0:
		woken = maxf(0.0, woken - delta)
		if woken <= 0.0: changed.emit()
	if running: return
	var s := current_step()
	if s.is_empty() or bool(s.get("press", false)): return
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

# ---------- saving ----------

func export_state() -> Dictionary:
	return {"parts": parts.duplicate(), "breakers": breakers.duplicate(), "step": step, "running": running, "woken": woken, "timer": _timer, "last_trip": last_trip, "last_test": last_test}

func load_state(saved: Dictionary) -> void:
	if saved.is_empty(): return
	for p in (saved.get("parts", {}) as Dictionary): parts[str(p)] = str(saved.parts[p])
	for b in (saved.get("breakers", {}) as Dictionary): breakers[str(b)] = bool(saved.breakers[b])
	step = int(saved.get("step", 0))
	running = bool(saved.get("running", false))
	woken = float(saved.get("woken", 0.0))
	_timer = float(saved.get("timer", 0.0))
	last_trip = str(saved.get("last_trip", ""))
	last_test = str(saved.get("last_test", ""))
