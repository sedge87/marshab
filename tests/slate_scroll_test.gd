extends "res://tests/core_authority_test.gd"

# M2.2a slate scroll (F-17, creator playtest 14 Dec): a slate page that
# redraws itself because something on it changed keeps where you scrolled to;
# choosing a tab, another page or raising the slate again starts at the top.
# Run with: tools/run_tests.sh slate_scroll_test (isolated profile).
# Reuses the core-authority test's opening to "hab down" at home site A, then
# with an array and a running intake on the walker's base:
# - the Base page, scrolled down, keeps its place while production, power
#   and the intake's status (running, switched off, running again) change;
# - a kept place is never past the end of the page;
# - the Base and Kit tabs, another page, and lowering and raising the slate
#   open at the top;
# - the Log keeps its place when news arrives.

func _outer(screen: Node) -> ScrollContainer:
	# The page's own scroll (the first one, in tree order) under the newest page.
	var page: Node = screen._page
	for i in range(page.get_child_count() - 1, -1, -1):
		var child := page.get_child(i)
		if child.is_queued_for_deletion(): continue
		var found := child.find_children("*", "ScrollContainer", true, false)
		return found[0] as ScrollContainer if not found.is_empty() else null
	return null

func _page_id(screen: Node) -> int:
	var page: Node = screen._page
	return page.get_child(page.get_child_count() - 1).get_instance_id()

func _end(sc: ScrollContainer) -> int:
	var bar := sc.get_v_scroll_bar()
	return maxi(0, int(bar.max_value - bar.page))

func _settle() -> void:
	# The slate checks for changes twice a second (real time).
	await create_timer(1.3).timeout
	for i in 4: await process_frame

func _page_text(screen: Node) -> String:
	var words := ""
	for l in (screen._page as Node).find_children("*", "Label", true, false):
		if not (l as Node).is_queued_for_deletion(): words += (l as Label).text + "\n"
	return words

func _go() -> void:
	var world = await _world()
	var b = world.builder
	var sim = b.simulation()
	var down: bool = await _hab_down(world, "A")
	_check(down, "Walker 1 sets the hab down at site A")
	if not down:
		print("slate_scroll_test: %d FAILED" % failures); quit(failures); return
	if world.get("day_night") != null: world.day_night.frozen = true
	_inside(world)
	hour = float(world.day_night.hour)
	_run_to(world, 10.5)
	var cells := _cells(world)
	var c0: Vector2i = cells[0]
	b.zones.append({"kind": "solar", "cells": [c0 + Vector2i(-4, 0)], "base": "w1", "cost": 0})
	var intake := {"kind": "regolith_intake", "cells": [c0 + Vector2i(-4, 2)], "base": "w1", "state": {"intake": true}, "cost": 0}
	b.zones.append(intake)
	b._rebuild()
	MHChapterOne.feedstock_kg = 0.0
	sim.invalidate()
	_run(world, .3)
	var pda: Node = world.pda
	var screen: Node = pda.screen
	pda.open("base")
	for i in 20: await process_frame
	var sc := _outer(screen)
	_check(sc != null and _end(sc) > 100, "the Base page is taller than the screen (scrolls %d px)" % (_end(sc) if sc != null else -1))
	if sc == null:
		print("slate_scroll_test: %d FAILED" % failures); quit(failures); return
	var want := _end(sc) - 40
	sc.scroll_vertical = want
	for i in 3: await process_frame
	_check(sc.scroll_vertical == want, "scrolled down to %d" % want)
	# ---- live changes: production and power ----
	var made0 := float(sim.intake_today_kg)
	var id0 := _page_id(screen)
	_run(world, .4)
	await _settle()
	var now := _outer(screen)
	_check(float(sim.intake_today_kg) > made0 and _page_id(screen) != id0, "production went up and the page redrew itself (%.1f -> %.1f kg)" % [made0, float(sim.intake_today_kg)])
	_check(now != null and now.scroll_vertical == want, "the Base page kept its place while production and power changed (%d, wanted %d)" % [now.scroll_vertical if now != null else -1, want])
	# ---- the intake switched off, then on again ----
	intake.state.intake = false
	sim.invalidate()
	id0 = _page_id(screen)
	_run(world, .1)
	await _settle()
	now = _outer(screen)
	_check(_page_id(screen) != id0 and _page_text(screen).contains("intake switched off"), "switching the intake off shows on the page")
	_check(now.scroll_vertical == want, "and the page kept its place (%d, wanted %d)" % [now.scroll_vertical, want])
	intake.state.intake = true
	sim.invalidate()
	_run(world, .1)
	await _settle()
	now = _outer(screen)
	_check(_page_text(screen).contains("intake running"), "switching it on again shows running")
	_check(now.scroll_vertical == want, "and the page still kept its place (%d)" % now.scroll_vertical)
	# ---- never past the end ----
	_check(now.scroll_vertical <= _end(now), "the kept place is within the page (%d of %d)" % [now.scroll_vertical, _end(now)])
	# ---- intentional moves start at the top ----
	screen._tab["base"] = "kit"
	screen._rebuild()
	for i in 6: await process_frame
	screen._tab["base"] = "base"
	screen._rebuild()
	for i in 6: await process_frame
	_check(_outer(screen).scroll_vertical == 0, "choosing the Base tab again opens at the top")
	_outer(screen).scroll_vertical = want
	for i in 3: await process_frame
	screen.show_app("radio")
	for i in 6: await process_frame
	screen.show_app("base")
	for i in 6: await process_frame
	_check(_outer(screen).scroll_vertical == 0, "another page and back opens at the top")
	_outer(screen).scroll_vertical = want
	for i in 3: await process_frame
	pda.close()
	for i in 10: await process_frame
	pda.open("base")
	for i in 20: await process_frame
	_check(_outer(screen).scroll_vertical == 0, "lowering and raising the slate opens at the top")
	# ---- the Log keeps its place when news arrives ----
	for n in 30: MHNotices.post("info", "Test %d" % n, "A line of news to make the log long enough to scroll.", "log", -1, false)
	screen._tab["radio"] = "log"
	screen.show_app("radio")
	for i in 20: await process_frame
	var log_sc := _outer(screen)
	var log_want := mini(200, _end(log_sc))
	log_sc.scroll_vertical = log_want
	for i in 3: await process_frame
	_check(log_want > 0 and log_sc.scroll_vertical == log_want, "the Log scrolls (%d)" % log_want)
	id0 = _page_id(screen)
	MHNotices.post("info", "One more", "News arriving while you read.", "log", -1, false)
	await _settle()
	_check(_page_id(screen) != id0 and _outer(screen).scroll_vertical == log_want, "the Log kept its place when news arrived (%d, wanted %d)" % [_outer(screen).scroll_vertical, log_want])
	pda.close()
	world.queue_free()
	for i in 10: await process_frame
	print("slate_scroll_test: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(failures)
