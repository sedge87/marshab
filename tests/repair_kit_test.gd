extends SceneTree

# The repair kit's logic (scripts/machine.gd, scripts/repair_kit.gd;
# docs/archive/design-notes/silent-outposts.md §13), on the old Depot's power and Walker 1 (cut
# from the game in §17, kept as fixtures in tests/fixtures/machines for the
# breakers, panels and sockets they exercise), then the landing pad (§17):
# - a dead display is dark; the jump pack wakes it to show its log;
# - the junction lamps die past a break (dusty array, then a cracked connector);
# - a protective breaker trips again until its fault's fixed;
# - working a live part bites unless the main breaker's open (safe it first);
# - swapping a part; the restart order, a wrong step, and the self-test
#   naming a bad part; running;
# - a machine powered by another one (Walker 1 on the Depot's link);
# - stripping a part stops it; save and load mid-repair;
# - the landing pad: a loose connector reseated, the jump, the beacon;
# - wreck cells drained into the jump pack once; the glove heater gated.
var failures := 0

## A fixture machine (tests/fixtures/machines/<id>.json).
static func _make(machine_id: String, saved: Dictionary = {}) -> MHMachine:
	var spec: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/machines/%s.json" % machine_id))
	var m := MHMachine.new()
	m.setup(machine_id, spec if spec is Dictionary else {}, saved)
	return m

func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	MHRepairKit.reset()
	var depot := _make("depot_power")
	_check(not depot.data.is_empty(), "the Depot's data file loads")
	_check(depot.display_state() == "dark" and depot.screen_lines().is_empty(), "dead: its display is dark")
	_check(MHRepairKit.use_jump() and depot.wake() and depot.display_state() == "woken", "the jump pack wakes it")
	_check(MHRepairKit.jump_charges == MHRepairKit.JUMP_CHARGES - 1, "a jump-pack charge used")
	_check(str(depot.screen_lines()).contains("BUS UNDERVOLT"), "the woken display shows its last log (%s)" % str(depot.screen_lines()))
	depot.tick(120.0)
	_check(depot.display_state() == "woken", "it stays up while the pack's clipped on")
	depot.note_screen()
	var view := depot.path_view()
	_check(str(view[0].flag) == "fault" and not bool(view[0].lit), "the screen's power path: the solar string reads zero")
	_check(str(depot.card_lines()).contains("Solar string: buried in dust"), "the repair card has it (%s)" % str(depot.card_lines()))
	depot.unclip()
	_check(depot.display_state() == "dark", "unclipped: dark again")
	# Following the cable: the array's buried, so nothing's lit.
	_check(not depot.powered_at("j1") and not depot.powered_at("j2"), "no lamps with the array under dust")
	# The breaker closes while there's no power to trip it; it'll trip later.
	_check(depot.flip("brk2") == "closed", "BRK 2 closes while there's no power")
	_check(depot.live_at("conn") == false, "the cracked connector isn't live while the array's dusty")
	_check(depot.mend("array") and depot.powered_at("j1") and not depot.powered_at("j2"), "array brushed: the first lamp lights, the one past the break stays dark")
	_check(not bool(depot.breakers.brk2) and depot.last_trip == "brk2", "power reaches the fault: BRK 2 trips")
	var flags := []
	for e in depot.path_view(): flags.append(str(e.flag))
	_check(flags[3] == "unknown" and flags[4] == "" and flags[5] == "tripped", "the path: a ? past the first box, BRK 2 tripped (%s)" % str(flags))
	depot.note_screen()
	_check(str(depot.card_lines()).contains("No power past the junction box"), "the card: walk the cable on from the box")
	depot.note_part("conn")
	_check(str(depot.card_lines()).contains("open MAIN first"), "the card: the connector's live, safe it first (%s)" % str(depot.card_lines()))
	_check(depot.flip("brk2") == "tripped", "and trips again when you close it")
	# Safe it first.
	_check(depot.live_at("conn"), "the cracked connector is live now")
	_check(depot.flip("main") == "opened" and depot.safed() and not depot.live_at("conn"), "the main breaker open: safe to work")
	_check(depot.mend("conn"), "the connector spliced")
	_check(depot.flip("main") == "closed" and depot.powered_at("j2"), "main closed: power past the splice")
	_check(not depot.bus_live(), "not live with BRK 2 still open")
	_check(depot.press() == "", "nothing to press before the bus is live")
	_check(depot.flip("brk2") == "closed" and depot.bus_live(), "BRK 2 holds now: the bus is live")
	_check(depot.display_state() == "live", "the display's live")
	depot.tick(.1)
	_check(depot.step == 1, "the bus step passes on its own (%d)" % depot.step)
	_check(depot.press() == "" and depot.wants_precharge(), "the batteries want their pre-charge")
	depot.tick(60.0)
	_check(depot.step == 1, "no timer: it waits for your hands")
	_check(not depot.close_contactor(20.0) and depot.step == 1, "closed too soon: the contactor bangs open")
	_check(depot.close_contactor(MHMachine.BANK_VOLTS - .5) and depot.step == 2, "closed with the bus at the bank: charging (%d)" % depot.step)
	# Saved mid-restart.
	var saved := depot.export_state()
	var again := _make("depot_power", saved)
	_check(again.step == 2 and again.bus_live() and again.state_of("conn") == "good", "saved and loaded mid-restart")
	_check(depot.press() == "done" and depot.press() == "done" and depot.running, "boot, start: it runs")
	_check(str(depot.screen_lines()).contains("RUNNING"), "its screen says so")
	# Walker 1, on the Depot's link.
	var walker := _make("walker_one")
	_check(walker.display_state() == "dark", "Walker 1's screen is dark until the Depot's link is up")
	_check(not walker.live_at("relay_k4"), "dead, nothing on it is live")
	walker.external_power = depot.running
	_check(walker.display_state() == "live", "the Depot's link lights its screen")
	_check(not walker.reachable("relay_k4"), "relay K4 is behind the access panel")
	walker.set_state("panel_l2", "open")
	_check(walker.reachable("relay_k4"), "panel open: K4 in reach")
	_check(walker.live_at("relay_k4"), "powered, K4 is live")
	walker.flip("main")
	_check(not walker.live_at("relay_k4"), "its main open: safe")
	_check(walker.pull("relay_k4") == "bad:relay", "the scorched relay pulled")
	MHRepairKit.add_part("bad:relay")
	_check(not walker.fit("relay_k4", "fuse"), "a fuse won't fit a relay socket")
	MHRepairKit.add_part("relay")
	_check(MHRepairKit.take_part("relay") and walker.fit("relay_k4", "relay"), "a good relay fitted")
	walker.flip("main")
	_check(walker.press() == "done", "the controller boots")
	var said := walker.press()
	_check(said.contains("LEFT MIDDLE LEG ACTUATOR") and walker.step == 1, "the leg test fails and names the frozen actuator (%s)" % said)
	walker.mend("actuator_l2")
	_check(walker.press() == "done" and walker.press() == "done" and walker.running, "thawed: the leg test passes and it stands")
	# Stripping a part stops it.
	walker.flip("main")
	_check(walker.pull("relay_k4") == "relay" and not walker.running and walker.step == 0, "strip its relay: it stops")
	# The jump pack is a portable battery (2 Dec): charges come back one at a
	# time from a safe spot's batteries, and not when it can't spare them.
	MHRepairKit.reset()
	MHRepairKit.use_jump(); MHRepairKit.use_jump()
	var bank := {"kwh": .7}
	var draw := func(kwh: float) -> bool:
		if bank.kwh < kwh: return false
		bank.kwh -= kwh
		return true
	var got := ""
	for i in 30: got = MHRepairKit.charge_tick(1.0, draw) if got != "charged" else got
	_check(MHRepairKit.jump_charges == 2 and is_equal_approx(float(bank.kwh), .2), "a charge back, %.1f kWh out of the bank" % MHRepairKit.CHARGE_KWH)
	got = ""
	for i in 30: got = MHRepairKit.charge_tick(1.0, draw) if got != "short" else got
	_check(got == "short" and MHRepairKit.jump_charges == 2, "the bank can't spare another: it waits")
	_check(MHRepairKit.upgrade_pack(5) and MHRepairKit.jump_charges == 5 and MHRepairKit.jump_capacity == 5 and not MHRepairKit.upgrade_pack(3), "the crew pack: five charges")
	var kept := MHRepairKit.export_state()
	MHRepairKit.load_state(kept)
	_check(MHRepairKit.jump_capacity == 5 and MHRepairKit.jump_charges == 5, "the bigger pack's kept in a save")
	_check(not MHRepairKit.use_jump(6) and MHRepairKit.use_jump(2) and MHRepairKit.jump_charges == 3, "a heavier load takes more charges")
	MHRepairKit.reset()
	# The Depot is guided (2 Dec): its card's first line is always the one next thing.
	var g := _make("depot_power")
	var walk: Array = []
	_check(g.next_step().contains("jump pack"), "guided: first, the jump pack (%s)" % g.next_step())
	g.wake()
	g.note_screen()
	walk.append(g.next_step())
	g.mend("array")
	walk.append(g.next_step())
	g.flip("main")
	walk.append(g.next_step())
	g.mend("conn")
	walk.append(g.next_step())
	g.flip("main")
	walk.append(g.next_step())
	g.flip("brk2")
	g.tick(.1)
	walk.append(g.next_step())
	g.close_contactor(MHMachine.BANK_VOLTS)
	walk.append(g.next_step())
	g.press()
	walk.append(g.next_step())
	g.press()
	var want := ["solar string to brush", "open MAIN", "connector to splice", "close MAIN", "close BRK 2", "pre-charge", "boot the controller", "start the depot"]
	var ok := walk.size() == want.size()
	for i in mini(walk.size(), want.size()):
		if not str(walk[i]).contains(want[i]): ok = false
	_check(ok, "guided: each next step in turn (%s)" % str(walk))
	_check(g.running and g.next_step() == "" and bool(g.card_lines()[0].get("done", false)), "guided: running, nothing next")
	_check(_make("walker_one").next_step() == "", "Walker 1 isn't guided")
	# The landing pad (§17): no breakers; the generator's cable connector has
	# backed out, the batteries are locked out and need a jump, then the beacon.
	MHRepairKit.reset()
	# Slice 3 (5 Dec): the game's pad is shorter; the jump lives on as a fixture.
	var short_pad := MHMachine.make("pad_power")
	_check(short_pad.seen.has("conn") and short_pad.next_step().contains("push it home"), "the game's pad: the loose joint's marked from the start (%s)" % short_pad.next_step())
	short_pad.mend("conn")
	short_pad.tick(.1)
	_check(short_pad.next_step().contains("light the beacon") and short_pad.press() == "done" and short_pad.running, "reseat it, light the beacon: running")
	var pad := _make("pad_power_jump")
	_check(not pad.data.is_empty() and pad.name == "Landing pad", "the pad's data file loads")
	_check(pad.next_step().contains("jump pack"), "guided: first, the jump pack on its post")
	pad.wake()
	pad.note_screen()
	_check(str(pad.screen_lines()).contains("LOW-VOLTAGE LOCKOUT"), "its log: the batteries locked out")
	var pflags := []
	for e in pad.path_view(): pflags.append(str(e.flag))
	_check(pflags[1] == "unknown", "the path: a ? on the cable past the power unit (%s)" % str(pflags))
	_check(pad.fix_for("conn") == "reseat" and not pad.live_at("conn"), "the connector's loose: reseat it by hand, nothing live")
	_check(pad.next_step().contains("push it home"), "guided: reseat the connector (%s)" % pad.next_step())
	_check(pad.mend("conn") and pad.bus_live() and pad.display_state() == "live", "reseated: the power unit's through, the screen's live")
	pad.tick(.1)
	_check(pad.wants_precharge() and bool(pad.current_step().get("jump", false)) and pad.next_step().contains("jump"), "next: jump the batteries (%s)" % pad.next_step())
	_check(pad.close_contactor(MHMachine.BANK_VOLTS) and pad.next_step().contains("light the beacon"), "jumped: next, light the beacon (%s)" % pad.next_step())
	_check(pad.press() == "done" and pad.running, "the beacon's lit: running")
	# Out in the world: a wreck's cell, once.
	MHRepairKit.reset()
	MHRepairKit.use_jump(); MHRepairKit.use_jump(); MHRepairKit.use_jump()
	_check(MHRepairKit.drain_cell("lost_drone") == 2 and MHRepairKit.jump_charges == 2, "the drone's cell: two charges")
	_check(MHRepairKit.drain_cell("lost_drone") == 0 and MHRepairKit.cell_drained("lost_drone"), "only once")
	_check(MHRepairKit.drain_cell("wreck_buggy") == 1 and MHRepairKit.pack_full(), "a wreck's cell tops it up to full")
	var kit_saved := MHRepairKit.export_state()
	MHRepairKit.load_state(kit_saved)
	_check(MHRepairKit.cell_drained("wreck_buggy") and not MHRepairKit.heater, "drained cells kept in a save; no glove heater to start")
	var w2 := _make("walker_one")
	w2.external_power = true
	w2.note_part("actuator_l2")
	_check(w2.next_step() == "" and str(w2.card_lines()).contains("nothing to warm it with"), "frozen, without the heater: nothing to warm it with")
	for path in ["res://scripts/machine_piece.gd", "res://scripts/machine_view.gd", "res://scripts/stand_in.gd"]:
		var script := load(path) as Script
		_check(script != null and script.can_instantiate(), "%s loads" % path)
	print("repair_kit_test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(failures)
