#!/bin/bash
# Runs the rule tests (godot/tests/*_test.gd), a few at a time, each with a save folder of its own. Prints one line a test as
# it ends, then a summary that names every test that failed and why. Run from the repo root.
#   tools/run/tests.sh                     all of them (about a minute and a half on four idle cores)
#   tools/run/tests.sh piers quay_walk     only these
#   J=1 tools/run/tests.sh                 one after another (J: how many at a time; otherwise one for each core, four at most)
#   T=600 tools/run/tests.sh               the seconds of computing one test may take (otherwise 300; by its own work, not by the
#                                          clock, so a busy machine does no harm). IDLE=60: the seconds it may do nothing at all
#   LOGS=<dir> tools/run/tests.sh          keep what every test printed there (otherwise kept only when one fails)
# A4 (plots, checks and cliffs run, 23 Dec 2026): a test fails when it
#   - says that a check failed, or a script error is printed;
#   - crashes, before its end or while it closes (a signal: exit code 134 and the like), or is killed from outside (no memory left);
#   - runs out of time, prints nothing, or never says how many checks passed ("N checks, 0 failed").
# Ends with 0 when all is well, 1 when a test failed, 2 when the tests could not start.
# tools/run/tests_check.sh proves that this script notices each of those.

# Tests known to fail, each as "name: the reason". They are shown but do not make the run fail; any other test does.
# Empty since A4 mended the three there were (piers_test, sea_lanes_test, sea_sets_test).
KNOWN=()
# The long ones start first, so that the run does not end by waiting for one of them alone.
FIRST=(sea_lanes_test closing_test quay_walk_test haul_test why_test ui_test plot_recut_test)

GODOT=${GODOT:-godot}
PROJECT=${PROJECT:-godot}
T=${T:-300}
IDLE=${IDLE:-60}
if [ -z "$J" ]; then J=$(nproc 2>/dev/null || echo 2); [ "$J" -gt 4 ] && J=4; fi

command -v "$GODOT" > /dev/null || { echo "tests.sh: there is no '$GODOT' here (set GODOT=<path to Godot 4.7.2>)"; exit 2; }
[ -d "$PROJECT/tests" ] || { echo "tests.sh: no $PROJECT/tests here: run it from the root of the repo"; exit 2; }
if [ ! -f "$PROJECT/.godot/global_script_class_cache.cfg" ]; then
	echo "tests.sh: the project was never imported here. First run:  $GODOT --headless --path $PROJECT --import"; exit 2
fi

# which tests, the long ones first
all=()
if [ $# -gt 0 ]; then
	for n in "$@"; do
		n=$(basename "$n" .gd); n=${n%_test}_test
		[ -f "$PROJECT/tests/$n.gd" ] || { echo "tests.sh: there is no test $PROJECT/tests/$n.gd"; exit 2; }
		all+=("$n")
	done
else
	for n in "${FIRST[@]}"; do [ -f "$PROJECT/tests/$n.gd" ] && all+=("$n"); done
	for f in "$PROJECT"/tests/*_test.gd; do
		n=$(basename "$f" .gd)
		[[ " ${FIRST[*]} " == *" $n "* ]] || all+=("$n")
	done
fi
[ ${#all[@]} -gt 0 ] || { echo "tests.sh: no tests found in $PROJECT/tests"; exit 2; }

keep=1
[ -n "$LOGS" ] || { LOGS=$(mktemp -d /tmp/borgo-tests.XXXXXX); keep=; }
mkdir -p "$LOGS"; for n in "${all[@]}"; do rm -f "$LOGS/$n.log" "$LOGS/$n.end"; done


# Process $1 and all that it started: the seconds they have worked so far, then their ids. (By who started whom: a game that a
# test starts gets a process group of its own, as closing_test does.)
family() {
	ps -eo pid=,ppid=,cputimes= | awk -v top="$1" '
		{ up[$1] = $2; used[$1] = $3 }
		END {
			if (top in up) mine[top] = 1
			do { more = 0; for (p in up) if (!(p in mine) && (up[p] in mine)) { mine[p] = 1; more = 1 } } while (more)
			for (p in mine) { sum += used[p]; ids = ids " " p }
			print sum + 0 ids
		}'
}
stop_family() { local s ids; read -r s ids <<< "$(family "$1")"; [ -n "$ids" ] && kill $ids 2>/dev/null; }


# One test. Leaves NAME.log (what it printed) and NAME.end (its verdict, a tab, the reason), and prints its line.
one() {
	local n=$1 log=$LOGS/$1.log home=$LOGS/home/$1 t0=$SECONDS pid rc stop="" erred=0 sleeps=0 cpu=0 was=0 since=$SECONDS ids d
	mkdir -p "$home"
	XDG_DATA_HOME=$home XDG_CONFIG_HOME=$home XDG_CACHE_HOME=$home \
		timeout -k 5 $((T * 4)) "$GODOT" --headless --path "$PROJECT" -s "tests/$n.gd" > "$log" 2>&1 < /dev/null &
	pid=$!
	trap 'stop_family $pid; exit 130' TERM INT
	while kill -0 $pid 2>/dev/null; do
		sleep 0.1; sleeps=$((sleeps + 1))
		[ $((sleeps % 10)) = 0 ] && [ -z "$stop" ] || continue
		if grep -aqE "SCRIPT ERROR|Parse Error" "$log"; then          # a script error can leave a test standing for ever: it gets ten more seconds
			erred=$((erred + 1)); [ $erred -ge 10 ] && stop="STOPPED BY A SCRIPT ERROR: it did not end by itself"
		fi
		if [ $((sleeps % 50)) = 0 ]; then                             # how much has it worked so far (with any game it started)? Three seconds' work = it is not hanging
			read -r cpu ids <<< "$(family $pid)"
			d=$((cpu - was)); [ ${d#-} -ge 3 ] && { was=$cpu; since=$SECONDS; }     # (less than before: a game it started has ended)
			[ $((SECONDS - since)) -ge "$IDLE" ] && stop="OUT OF TIME: it hangs (nothing done for $IDLE s)"
			[ "$cpu" -ge "$T" ] && stop="OUT OF TIME: still at work after $T s of computing"
		fi
		[ -n "$stop" ] && stop_family $pid
	done
	wait $pid 2>/dev/null; rc=$?
	rm -rf "$home"

	local said checks failed errors engine words last why=() note=""
	said=$(grep -aoiE '[0-9]+ (checks|passed), [0-9]+ failed' "$log" | tail -1)
	checks=${said%% *}; failed=${said##*, }; failed=${failed%% *}
	errors=$(grep -acE "SCRIPT ERROR" "$log")
	engine=$(grep -acE "^(USER )?ERROR:" "$log")
	words=$(grep -avE "^Godot Engine v|^[[:space:]]*$" "$log")
	last=$(echo "$words" | tail -1 | cut -c1-160)
	if [ -n "$stop" ]; then
		why+=("$stop")
	elif [ $rc = 124 ] || { [ $rc = 137 ] && [ $((SECONDS - t0)) -ge $((T * 4)) ]; }; then
		why+=("OUT OF TIME: still running after $((T * 4)) s")
	elif [ $rc = 137 ]; then                                          # (not a crash: Godot never stops itself this way)
		why+=("KILLED FROM OUTSIDE: exit code 137. Most likely the machine had no memory left: run it again")
	elif [ $rc -gt 128 ]; then
		local sig=SIG$(kill -l $((rc - 128)) 2>/dev/null)
		if [ -n "$said" ]; then why+=("CRASHED WHILE CLOSING, after its $checks checks: exit code $rc, $sig")
		else why+=("CRASHED before its end: exit code $rc, $sig"); fi
		last=$(grep -aoE "corrupted .*|malloc.*|double free.*|free\(\).*|munmap_chunk.*|terminate called.*|FATAL: .*" "$log" | tail -1 | cut -c1-120)
		[ -n "$last" ] && why[-1]+=" ($last)"
	elif [ -z "$said" ] && grep -aqE "Parse Error|Failed to load script" "$log"; then
		why+=("DID NOT LOAD: there is a mistake in a script")
	elif [ -z "$words" ]; then
		why+=("SILENT: it printed nothing (exit code $rc)")
	elif [ -z "$said" ]; then
		why+=("NO TOTAL: it never said how many checks passed (exit code $rc). Its last line: $last")
	elif [ "$checks" = 0 ]; then
		why+=("NO CHECKS: it checked nothing")
	fi
	[ -n "$said" ] && [ "$failed" != 0 ] && why+=("FAILED: $failed of its $checks checks")
	[ "$errors" != 0 ] && [[ "$stop" != *"SCRIPT ERROR"* ]] && [[ "${why[*]}" != *"DID NOT LOAD"* ]] && why+=("SCRIPT ERRORS: $errors")
	[ $rc != 0 ] && [ ${#why[@]} = 0 ] && why+=("EXIT CODE $rc, though it said \"$said\"")
	[ "$engine" != 0 ] && note="  (Godot printed $engine errors of its own)"

	local verdict=ok reason="" k out secs=$((SECONDS - t0))
	if [ ${#why[@]} -gt 0 ]; then
		verdict=FAIL; reason=$(printf '; %s' "${why[@]}"); reason=${reason:2}
		for k in "${KNOWN[@]}"; do [ "${k%%:*}" = "$n" ] && verdict=known; done
	fi
	if [ $verdict = ok ]; then
		out=$(printf '%-6s %-26s %4s checks %4s s%s' ok "$n" "$checks" "$secs" "$note")
	else
		out=$(printf '%-6s %-26s %s%s' "$verdict" "$n" "$reason" "$note")
		out+=$'\n'$(grep -aE -A2 "SCRIPT ERROR|^ *(FAIL|FAILED|WRONG)\b" "$log" | grep -avE "^--$" | head -8 | cut -c1-240 | sed 's/^/         | /')
	fi
	printf '%s\t%s\n' "$verdict" "$reason" > "$LOGS/$n.end"
	printf '%s\n' "${out%$'\n'}"
}


trap 'for p in $(jobs -p); do kill $p 2>/dev/null; done; wait; echo "tests.sh: stopped"; exit 130' INT TERM
t0=$SECONDS
for n in "${all[@]}"; do
	while [ "$(jobs -rp | wc -l)" -ge "$J" ]; do wait -n 2>/dev/null; done
	one "$n" 2>/dev/null &
done
wait

# the summary
good=0; bad=(); known=(); again=()
for n in "${all[@]}"; do
	IFS=$'\t' read -r verdict reason < "$LOGS/$n.end" 2>/dev/null || { verdict=FAIL; reason="the runner lost it"; }
	case $verdict in
		ok) good=$((good + 1)); for k in "${KNOWN[@]}"; do [ "${k%%:*}" = "$n" ] && again+=("$n"); done ;;
		known) for k in "${KNOWN[@]}"; do [ "${k%%:*}" = "$n" ] && known+=("$n: $reason. Known: ${k#*: }"); done ;;
		*) bad+=("$n: $reason") ;;
	esac
done
echo
echo "${#all[@]} tests in $((SECONDS - t0)) s, $J at a time: $good passed, ${#bad[@]} failed${known:+, ${#known[@]} known to fail}"
[ ${#bad[@]} -gt 0 ] && { echo "Failed:"; printf '  %s\n' "${bad[@]}"; }
[ ${#known[@]} -gt 0 ] && { echo "Known to fail (they do not count):"; printf '  %s\n' "${known[@]}"; }
[ ${#again[@]} -gt 0 ] && { echo "Passes again, so take it off the KNOWN list in tools/run/tests.sh:"; printf '  %s\n' "${again[@]}"; }
if [ ${#bad[@]} -gt 0 ] || [ ${#known[@]} -gt 0 ]; then
	grep -lqE "Could not find type|not declared in the current scope" "$LOGS"/*.log 2>/dev/null && echo "A name was not found: after a new script with a class_name, run  $GODOT --headless --path $PROJECT --import"
	echo "All that each test printed: $LOGS/<test>.log"
elif [ -z "$keep" ]; then
	rm -rf "$LOGS"
fi
rmdir "$LOGS/home" 2>/dev/null
[ ${#bad[@]} = 0 ]
