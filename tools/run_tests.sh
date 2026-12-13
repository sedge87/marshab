#!/usr/bin/env bash
# Runs the automated tests with isolated user data (M2.1, issue S2).
#
#   tools/run_tests.sh [options] [test names...]     (default: every tests/*.gd)
#
# Options:
#   --godot PATH      Godot binary (default $GODOT or C:/Tools/Godot/godot.exe)
#   --project PATH    project folder to test (default: this checkout)
#   --out DIR         results folder (default: a new temporary folder)
#   --jobs N          tests run at the same time (default 4)
#   --timeout S       seconds before a test counts as a timeout (default 420;
#                     opening_save_roundtrip_test takes about 5 minutes)
#   --check-real-saves  hash the real Documents/Outpost One and user data
#                       folders before and after, and fail if anything changed
#
# Each test gets its own throwaway folder holding its APPDATA and LOCALAPPDATA,
# so user:// is never the real profile. OUTPOST_ONE_TEST_ROOT names that folder;
# scripts/automation_guard.gd refuses to run a test without it (non-zero exit), sends
# named saves to user://automated_run_saves and ends a failed assert with exit 1.
#
# Verdicts in <out>/_summary.tsv:
#   pass       exit 0 and no FAIL line
#   fail       exit 1 (or any other non-zero exit) or a FAIL line
#   timeout    the guard's watchdog (exit 124 from Godot) or the outer timeout
#   isolation  the guard refused to run (ISOLATION FAILED): nothing ran
set -u

here="$(cd "$(dirname "$0")/.." && pwd)"
godot="${GODOT:-C:/Tools/Godot/godot.exe}"
project="$here"
out=""
jobs=4
limit=420
check_saves=0
tests=()
while [ $# -gt 0 ]; do
	case "$1" in
		--godot) godot="$2"; shift 2 ;;
		--project) project="$2"; shift 2 ;;
		--out) out="$2"; shift 2 ;;
		--jobs) jobs="$2"; shift 2 ;;
		--timeout) limit="$2"; shift 2 ;;
		--check-real-saves) check_saves=1; shift ;;
		*) tests+=("${1%.gd}"); shift ;;
	esac
done
[ -n "$out" ] || out="$(mktemp -d "${TMPDIR:-/tmp}/outpost_tests_XXXXXX")"
mkdir -p "$out"
work="$(mktemp -d "${TMPDIR:-/tmp}/outpost_test_profiles_XXXXXX")"
if [ ${#tests[@]} -eq 0 ]; then
	for f in "$project"/tests/*.gd; do
		n="$(basename "$f" .gd)"
		# resources_pass_world.gd is a scene helper for resources_pass_test, not a test.
		[ "$n" = "resources_pass_world" ] && continue
		tests+=("$n")
	done
fi

real_docs="$(cygpath -u "$USERPROFILE" 2>/dev/null || echo "$HOME")/Documents/Outpost One"
real_data="$(cygpath -u "$APPDATA" 2>/dev/null || echo "$HOME/.local/share")/Outpost One"
hash_real() {
	for d in "$real_docs" "$real_data"; do
		[ -d "$d" ] || continue
		# Logs, the terrain cache and thumbnails change with every normal launch; saves don't.
		find "$d" -type f ! -path "*/logs/*" ! -path "*/terrain_cache/*" ! -path "*/thumbnails/*" -print0 | sort -z | xargs -0 sha256sum
	done
}
if [ $check_saves -eq 1 ]; then hash_real > "$out/_real_saves_before.sha256"; fi

run_one() {
	local n="$1" root="$work/$1"
	mkdir -p "$root/AppData/Roaming" "$root/AppData/Local"
	local start end code fails verdict
	start=$(date +%s)
	OUTPOST_ONE_TEST_ROOT="$(cygpath -m "$root" 2>/dev/null || echo "$root")" \
	OUTPOST_ONE_TEST_TIMEOUT="$((limit - 10))" \
	APPDATA="$(cygpath -w "$root/AppData/Roaming" 2>/dev/null || echo "$root/AppData/Roaming")" \
	LOCALAPPDATA="$(cygpath -w "$root/AppData/Local" 2>/dev/null || echo "$root/AppData/Local")" \
	XDG_DATA_HOME="$root/AppData/Roaming" \
		timeout "$limit" "$godot" --headless --path "$project" --script "res://tests/$n.gd" > "$out/$n.log" 2>&1
	code=$?
	end=$(date +%s)
	fails=$(grep -cE "^FAIL|FAIL " "$out/$n.log")
	if grep -q "ISOLATION FAILED" "$out/$n.log"; then verdict=isolation
	elif [ $code -eq 124 ]; then verdict=timeout
	elif [ $code -eq 0 ] && [ "$fails" -eq 0 ]; then verdict=pass
	else verdict=fail; fi
	printf "%s\t%s\t%s\t%s\t%s\n" "$n" "$verdict" "$code" "$fails" "$((end - start))" >> "$out/_summary.tsv"
	echo "$n: $verdict (exit $code, $((end - start)) s)"
}
export -f run_one
export out work godot project limit

# A fresh checkout has no class cache yet, and scripts that name global classes
# won't compile without it: import the project once first, in a throwaway profile.
if [ ! -f "$project/.godot/global_script_class_cache.cfg" ]; then
	echo "No class cache in $project: importing the project first (this can take a while)."
	mkdir -p "$work/_import/AppData/Roaming" "$work/_import/AppData/Local"
	APPDATA="$(cygpath -w "$work/_import/AppData/Roaming" 2>/dev/null || echo "$work/_import/AppData/Roaming")" \
	LOCALAPPDATA="$(cygpath -w "$work/_import/AppData/Local" 2>/dev/null || echo "$work/_import/AppData/Local")" \
	XDG_DATA_HOME="$work/_import/AppData/Roaming" \
		"$godot" --headless --path "$project" --import > "$out/_import.log" 2>&1
	[ -f "$project/.godot/global_script_class_cache.cfg" ] && echo "Imported." || echo "Import did not build a class cache; see $out/_import.log"
fi

printf "test\tverdict\texit\tfail_lines\tseconds\n" > "$out/_summary.tsv"
printf "%s\n" "${tests[@]}" | xargs -P "$jobs" -I{} bash -c 'run_one "$@"' _ {}

echo
echo "Results in $out"
for v in pass fail timeout isolation; do printf "%-10s %s\n" "$v" "$(awk -F'\t' -v v=$v 'NR>1 && $2==v' "$out/_summary.tsv" | wc -l)"; done
status=0
if [ $check_saves -eq 1 ]; then
	hash_real > "$out/_real_saves_after.sha256"
	if cmp -s "$out/_real_saves_before.sha256" "$out/_real_saves_after.sha256"; then
		echo "Real saves unchanged ($(wc -l < "$out/_real_saves_after.sha256") files hashed)."
	else
		echo "REAL SAVES CHANGED during the run:"; diff "$out/_real_saves_before.sha256" "$out/_real_saves_after.sha256"; status=2
	fi
fi
rm -rf "$work"
exit $status
