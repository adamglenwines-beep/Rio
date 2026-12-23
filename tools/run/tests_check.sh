#!/bin/bash
# A4: does tools/run/tests.sh notice every way a test can go wrong? Runs it on a tiny project made here, with one test for each
# way, and looks at what it says of each. Prints one line a case and ends with 0 when all are told right (about 40 seconds).
#   tools/run/tests_check.sh          (run from the root of the repo; GODOT=<path> for another Godot)
GODOT=${GODOT:-godot}
D=$(mktemp -d /tmp/borgo-tests-check.XXXXXX); trap 'rm -rf "$D"' EXIT
mkdir -p "$D/p/tests" "$D/p/.godot"
echo 'config_version=5' > "$D/p/project.godot"; echo 'list=[]' > "$D/p/.godot/global_script_class_cache.cfg"
put() { printf 'extends SceneTree\n%b\n' "$2" > "$D/p/tests/$1_test.gd"; }

put good      'func _init() -> void:\n\tprint("Good tests: 3 checks, 0 failed")\n\tquit()'
put passed    'func _init() -> void:\n\tprint("passed_test: 3 passed, 0 failed")\n\tquit()'
put wrong     'func _init() -> void:\n\tprint("FAIL: two and two make four")\n\tprint("5 checks, 1 failed")\n\tquit()'
put crash     'func _init() -> void:\n\tprint("half way")\n\tOS.crash("on purpose")'
put closing   'func _init() -> void:\n\tprint("7 checks, 0 failed")\n\tquit()\nfunc _finalize() -> void:\n\tOS.crash("on purpose")'
put killed    'func _init() -> void:\n\tprint("half way")\n\tOS.kill(OS.get_process_id())'
put silent    'func _init() -> void:\n\tquit()'
put no_total  'func _init() -> void:\n\tprint("all is well")\n\tquit()'
put endless   'func _init() -> void:\n\tprint("waiting")'
put busy      'func _init() -> void:\n\tprint("counting")\n\twhile true:\n\t\tpass'
# (this one starts another Godot, which works for 20 seconds, and only waits for it: that is not hanging)
put starts    'func _init() -> void:\n\tvar pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "works.gd"])\n\twhile OS.is_process_running(pid):\n\t\tOS.delay_msec(100)\n\tprint("6 checks, 0 failed")\n\tquit()'
printf 'extends SceneTree\nfunc _init() -> void:\n\twhile Time.get_ticks_msec() < 20000:\n\t\tpass\n\tquit()\n' > "$D/p/works.gd"
put slow_end  'func _init() -> void:\n\tprint("4 checks, 0 failed")'
put none      'func _init() -> void:\n\tprint("0 checks, 0 failed")\n\tquit()'
put code      'func _init() -> void:\n\tprint("2 checks, 0 failed")\n\tquit(3)'
put error     'var a = null\nfunc _init() -> void:\n\tdo()\n\tprint("2 checks, 0 failed")\n\tquit()\nfunc do() -> void:\n\ta.nothing()'
put stuck     'var a = null\nfunc _init() -> void:\n\ta.nothing()\n\tprint("2 checks, 0 failed")\n\tquit()'
put unread    'func _init() -> void:\n\tthis is not a script'

out=$(cd "$D" && T=${T:-24} IDLE=15 J=5 LOGS="$D/logs" GODOT=$GODOT PROJECT="$D/p" bash "$OLDPWD/tools/run/tests.sh" 2>&1); rc=$?
bad=0
want() {   # NAME, how its line must begin, what it must say
	local line; line=$(echo "$out" | grep -aE "^(ok|FAIL|known) +$1_test " | head -1)
	if [[ "$line" == "$2 "* && "$line" == *"$3"* ]]; then echo "right  $1: $line"; else echo "WRONG  $1: wanted \"$2 ... $3\", got \"$line\""; bad=$((bad + 1)); fi
	if [ "$2" = FAIL ] && ! echo "$out" | sed -n '/^Failed:/,$p' | grep -q "^  $1_test: "; then echo "WRONG  $1 is not named in the summary"; bad=$((bad + 1)); fi
}
want good      ok    "3 checks"
want passed    ok    "3 checks"
want wrong     FAIL  "FAILED: 1 of its 5 checks"
want crash     FAIL  "CRASHED before its end: exit code 134, SIGABRT"
want closing   FAIL  "CRASHED WHILE CLOSING, after its 7 checks"
want killed    FAIL  "KILLED FROM OUTSIDE"
want silent    FAIL  "SILENT"
want no_total  FAIL  "NO TOTAL"
want endless   FAIL  "OUT OF TIME: it hangs"
want slow_end  FAIL  "OUT OF TIME: it hangs"
want busy      FAIL  "OUT OF TIME: still at work"
want starts    ok    "6 checks"
want none      FAIL  "NO CHECKS"
want code      FAIL  "EXIT CODE 3"
want error     FAIL  "SCRIPT ERRORS: 1"
want stuck     FAIL  "STOPPED BY A SCRIPT ERROR"
want unread    FAIL  "DID NOT LOAD"
[ $rc = 1 ] || { echo "WRONG  the runner ended with $rc, not 1"; bad=$((bad + 1)); }
(cd "$D" && LOGS="$D/logs2" GODOT=$GODOT PROJECT="$D/p" bash "$OLDPWD/tools/run/tests.sh" good passed > /dev/null 2>&1) || { echo "WRONG  two good tests alone did not end with 0"; bad=$((bad + 1)); }
# a test on the KNOWN list is shown but does not count, and one that passes again is said
sed 's/^KNOWN=()$/KNOWN=("wrong_test: on purpose" "good_test: was broken once")/' tools/run/tests.sh > "$D/known.sh"
k=$(cd "$D" && LOGS="$D/logs3" GODOT=$GODOT PROJECT="$D/p" bash "$D/known.sh" wrong good 2>&1) && echo "$k" | grep -q "^  wrong_test: FAILED: 1 of its 5 checks. Known: on purpose" && echo "$k" | grep -A1 "^Passes again" | grep -q good_test \
	&& echo "right  a known one is shown and does not count; one that passes again is named" || { echo "WRONG  the KNOWN list: $k"; bad=$((bad + 1)); }
# stopped half way, it takes its tests with it, and what they started
(cd "$D" && LOGS="$D/logs4" GODOT=$GODOT PROJECT="$D/p" J=4 exec bash "$OLDPWD/tools/run/tests.sh" endless busy starts > /dev/null 2>&1) & r=$!
sleep 6; ran=$(pgrep -f "$D/p" | wc -l); kill $r; wait $r 2>/dev/null; sleep 1; left=$(pgrep -f "$D/p")
if [ "$ran" -ge 7 ] && [ -z "$left" ]; then echo "right  stopped half way, it leaves nothing running ($ran processes before, 0 after)"
else echo "WRONG  stopped half way: $ran processes before (7 wanted), left running: ${left//$'\n'/ }"; [ -n "$left" ] && kill $left; bad=$((bad + 1)); fi
echo "$out" | sed -n '/ tests in /p'
echo "The runner's own check: $bad wrong"
[ $bad = 0 ]
