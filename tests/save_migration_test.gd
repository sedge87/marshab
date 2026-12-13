extends SceneTree

# Run with: tools/run_tests.sh save_migration_test
# M2.1, issue S1: bringing the old numbered slots and habitat library in as
# named saves is safe to repeat. Uses generated fixture files in this run's
# own user:// folder, never the real saves or library.
#  - a fresh run brings in every distinct old base, even two with one name
#  - repeating it (a reset profile: the user:// flag gone) adds nothing
#  - a half-finished run picks up only what's missing
#  - copies the old migration made before M2.1 are recognised
#  - existing saves are never overwritten or changed
#  - an imported old base still loads
#  - the real one-time migration never runs in an automated run
const SAVES := preload("res://scripts/saves.gd")

var failures := 0

func _check(ok: bool, what: String) -> void:
	if ok: print("ok: ", what)
	else:
		failures += 1
		print("FAIL: ", what)

func _initialize() -> void:
	var saves_dir := ProjectSettings.globalize_path("user://migration_test/saves")
	var legacy_dir := ProjectSettings.globalize_path("user://migration_test/legacy")
	_wipe(ProjectSettings.globalize_path("user://migration_test"))
	DirAccess.make_dir_recursive_absolute(saves_dir)
	DirAccess.make_dir_recursive_absolute(legacy_dir)
	SAVES.directory_override = saves_dir

	# Fixtures: two different library bases that share a name, and an old slot.
	var ridge_a := _state("Ridge Outpost", 3)
	var ridge_b := _state("Ridge Outpost", 7)
	var slot := _state("Crater Camp", 2)
	var lib_a := legacy_dir.path_join("Ridge Outpost.habitat")
	var lib_b := legacy_dir.path_join("Ridge Outpost (2).habitat")
	var slot_path := legacy_dir.path_join("slot_3.save")
	_write_habitat(lib_a, "Ridge Outpost", ridge_a)
	_write_habitat(lib_b, "Ridge Outpost", ridge_b)
	_write_slot(slot_path, slot)
	var sources := PackedStringArray([lib_a, lib_b, slot_path, legacy_dir.path_join("missing.habitat")])
	var names := {slot_path: "Crater Camp"}

	# A save the player already has, which must come through untouched.
	var own_path := SAVES.save_copy("Ridge Outpost", _state("Ridge Outpost", 40))
	var own_hash := FileAccess.get_sha256(own_path)

	# 1. Fresh: all three distinct bases come in, the two Ridges separately.
	var first := SAVES.migrate_legacy(sources, names)
	_check((first.imported as Array).size() == 3 and (first.skipped as Array).is_empty(), "a fresh run brings in all three old bases (%d in, %d skipped)" % [(first.imported as Array).size(), (first.skipped as Array).size()])
	_check(SAVES.entries().size() == 4, "four saves now: three brought in plus the player's own (%d)" % SAVES.entries().size())
	var ridge_names := SAVES.entries().filter(func(e): return str(e.name) == "Ridge Outpost").size()
	_check(ridge_names == 3, "two different old bases named Ridge Outpost both come in, beside the player's own (%d)" % ridge_names)
	for path in first.imported:
		_check(not str(SAVES.read_header(str(path)).get("migrated_from", "")).is_empty(), "%s records which old base it came from" % str(path).get_file())

	# 2. Repeat, as after a reset profile: nothing new.
	var again := SAVES.migrate_legacy(sources, names)
	_check((again.imported as Array).is_empty() and (again.skipped as Array).size() == 3, "repeating adds nothing and skips all three (%d in)" % (again.imported as Array).size())
	for i in 3: SAVES.migrate_legacy(sources, names)
	_check(SAVES.entries().size() == 4, "five runs later there are still four saves (%d)" % SAVES.entries().size())
	_check(FileAccess.file_exists(own_path) and FileAccess.get_sha256(own_path) == own_hash, "the player's own save was never rewritten")

	# 3. A half-finished run: only the first old base made it before it stopped.
	_wipe(saves_dir)
	DirAccess.make_dir_recursive_absolute(saves_dir)
	SAVES.migrate_legacy(PackedStringArray([lib_a]), names)
	var finish := SAVES.migrate_legacy(sources, names)
	_check((finish.imported as Array).size() == 2 and (finish.skipped as Array).size() == 1 and SAVES.entries().size() == 3, "after a half-finished run only the missing two come in (%d saves)" % SAVES.entries().size())

	# 4. A copy the old migration made before M2.1 (no "migrated_from" in its header).
	_wipe(saves_dir)
	DirAccess.make_dir_recursive_absolute(saves_dir)
	var old_copy := saves_dir.path_join("Ridge Outpost · RUAN.save")
	var header := SAVES.make_header("Ridge Outpost", ridge_a, "RUAN")
	var file := FileAccess.open(old_copy, FileAccess.WRITE)
	file.store_var(header)
	file.store_var(ridge_a)
	file.close()
	var old_copy_hash := FileAccess.get_sha256(old_copy)
	var after_old := SAVES.migrate_legacy(sources, names)
	_check((after_old.skipped as Array).has(lib_a) and (after_old.imported as Array).size() == 2, "a copy made before M2.1 is recognised, so that base isn't brought in again")
	_check(FileAccess.get_sha256(old_copy) == old_copy_hash, "the earlier copy is not changed")

	# 5. Existing saves are never overwritten.
	var tagged := saves_dir.path_join("Crater Camp · ZZZZ.save")
	var keep := FileAccess.open(tagged, FileAccess.WRITE)
	keep.store_var(SAVES.make_header("Crater Camp", _state("Crater Camp", 99), "ZZZZ"))
	keep.store_var(_state("Crater Camp", 99))
	keep.close()
	var tagged_hash := FileAccess.get_sha256(tagged)
	SAVES.migrate_legacy(sources, names)
	_check(FileAccess.get_sha256(tagged) == tagged_hash, "a save with the same name is left exactly as it was")

	# 6. Old files and the imports are readable as bases.
	_check(FileAccess.get_sha256(lib_a) == _hash_of_written(lib_a), "the old library file itself is left where it was")
	var any_import := ""
	for e in SAVES.entries():
		if not str(e.get("migrated_from", "")).is_empty(): any_import = str(e.path)
	_check(not any_import.is_empty() and not SAVES.read_state(any_import).is_empty(), "an imported old base reads back as a full state")

	# 8. An imported base played on and saved in place (its state changes), then
	# renamed, keeps its mark: a later run still knows that old base is here.
	_wipe(saves_dir)
	DirAccess.make_dir_recursive_absolute(saves_dir)
	var brought := SAVES.migrate_legacy(PackedStringArray([lib_a]), names)
	var played_path := str((brought.imported as Array)[0])
	var mark := str(SAVES.read_header(played_path).get("migrated_from", ""))
	SAVES.current_path = played_path
	var played := ridge_a.duplicate(true)
	played["sol"] = 30
	SAVES.save_current(played)
	_check(str(SAVES.read_header(played_path).get("migrated_from", "")) == mark and int(SAVES.read_state(played_path).get("sol", 0)) == 30, "played on and saved in place, it keeps its mark")
	var renamed := SAVES.rename(played_path, "Ridge, sol 30")
	_check(str(SAVES.read_header(renamed).get("migrated_from", "")) == mark, "renamed, it keeps its mark")
	var after_play := SAVES.migrate_legacy(PackedStringArray([lib_a]), names)
	_check((after_play.imported as Array).is_empty() and SAVES.entries().size() == 1, "a later run doesn't bring that old base in again (%d saves)" % SAVES.entries().size())
	SAVES.current_path = ""

	# 7. The real one-time migration never runs here.
	var flag := "user://saves_v2_migrated"
	if FileAccess.file_exists(flag): DirAccess.remove_absolute(ProjectSettings.globalize_path(flag))
	var override := SAVES.directory_override
	SAVES.directory_override = ""
	var count_before := DirAccess.get_files_at(SAVES.directory()).size()
	_check(SAVES.migrate_once() == 0 and not FileAccess.file_exists(flag), "migrate_once does nothing in an automated run")
	_check(DirAccess.get_files_at(SAVES.directory()).size() == count_before, "and writes no files")
	_check(not SAVES.directory().replace("\\", "/").to_lower().contains("/documents/"), "with no override, an automated run's saves stay out of Documents (%s)" % SAVES.directory())
	SAVES.directory_override = override

	_wipe(ProjectSettings.globalize_path("user://migration_test"))
	if failures == 0:
		print("Save migration test passed: fresh, repeated, half-finished and pre-M2.1 migrations each bring every distinct old base in exactly once, never overwrite a save, and never run in an automated run.")
	quit(1 if failures > 0 else 0)

var _written := {}

func _hash_of_written(path: String) -> String:
	return str(_written.get(path, ""))

func _state(colony: String, sols: int) -> Dictionary:
	return {"colony_name": colony, "site_id": "plains", "site_name": "Aeolis Reach", "game_mode": "survival", "sol": sols, "builder": {"zones": [], "placed_interior": []}}

func _write_habitat(path: String, name: String, state: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_var({"format": "outpost_one_habitat", "name": name})
	file.store_var(state)
	file.close()
	_written[path] = FileAccess.get_sha256(path)

func _write_slot(path: String, state: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_var({"version": 1, "saved_at": "2026-10-01T00:00:00", "save_set": "free_play", "state": state})
	file.close()
	_written[path] = FileAccess.get_sha256(path)

func _wipe(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir): return
	for sub in DirAccess.get_directories_at(dir):
		_wipe(dir.path_join(sub))
		DirAccess.remove_absolute(dir.path_join(sub))
	for f in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir.path_join(f))
