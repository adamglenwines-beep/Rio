extends SceneTree
## A4: the whole game closes without a crash. Until v1.341 every game ended with a crash after its last frame. Nothing was lost by it,
## but a real crash could not be told from that one. Starts the game itself (no window), with a small town in it (tests/qa/closing.gd),
## and looks at how it ended.
##   godot --headless --path godot -s tests/closing_test.gd
const LONGEST := 200.0                 # seconds the game may take before it is stopped (25 to 40 on a slow machine)
var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAIL: ", what)


func _init() -> void:
	var note := "user://closing.txt"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(note))
	var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--play", "--qa=res://tests/qa/closing.gd"])
	ok(pid > 0, "the game was started")
	var t0 := Time.get_ticks_msec()
	while OS.is_process_running(pid) and Time.get_ticks_msec() - t0 < LONGEST * 1000.0:
		OS.delay_msec(100)
	var late := OS.is_process_running(pid)
	if late:
		OS.kill(pid)
	ok(not late, "it closed by itself (it was stopped after %.0f s)" % LONGEST)
	var said := FileAccess.get_file_as_string(note) if FileAccess.file_exists(note) else ""
	ok(said.begins_with("town: ") and not said.begins_with("town: 0 homes") and not said.contains(" 0 roofs") and not said.contains("NOT kept"), "it had a town in it, with roofs waiting and the map of the sea kept (it wrote: '%s')" % said.get_slice("\n", 0))
	var kept := Array(said.split("\n", false)).filter(func(l): return l.begins_with("kept: ")).map(func(l): return l.trim_prefix("kept: "))
	ok(kept.is_empty(), "at the end the game still keeps %s. Give the function a name; keep an object in a static variable (claude/engine-facts.md)" % ", and ".join(kept))
	var code := OS.get_process_exit_code(pid)
	ok(late or code == 0, "it closed without a crash (exit code %d; 134 or 6 = Godot stopped itself, 139 or 11 = memory that was gone)" % code)
	print("Closing tests: %d checks, %d failed (%s; the game took %.0f s)" % [checks, failed, said.get_slice("\n", 0), (Time.get_ticks_msec() - t0) / 1000.0])
	quit(1 if failed > 0 else 0)
