extends SceneTree
## FR1: the fault report without a game: the list of what he did, one report written and read back, packed once and only once, opened again from
## the zip file; and that no report can get into the repo.
##   godot --headless --path . -s tests/fault_report_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	FaultReport.ready()
	FaultReport.cfg.folder = "user://fault_reports_test"
	_empty(FaultReport.folder())
	# 1. what he did: the oldest go, by number and by age
	LastActs.list = []
	LastActs.most = 50
	for i in 60:
		LastActs.did("act %d" % i, Vector2(i, 2) if i % 2 == 0 else null)
	ok(LastActs.list.size() == 50 and str(LastActs.list[0][3]) == "act 10", "the list holds no more than its most, and drops the oldest")
	LastActs.list[0][0] = -int(LastActs.minutes * 60000.0) - 5000
	ok(LastActs.lines().size() == 49, "one of more than ten minutes ago is not told")
	LastActs.did("last")
	ok(str(LastActs.list[0][3]) == "act 11", "and goes with the next")
	ok(LastActs.lines()[-1].ends_with("| - | last") and LastActs.lines()[-2].ends_with("act 59") and "58.0, 2.0" in LastActs.lines()[-3], "a line: when, where, what")
	LastActs.most = 600
	LastActs.list = []
	var t0 := Time.get_ticks_usec()
	for i in 10000:
		LastActs.did("tool: draw", Vector2(1, 2))
	var each := (Time.get_ticks_usec() - t0) / 10000.0
	print("one line of the list takes %.1f microseconds" % each)
	ok(each < 100.0, "keeping the list costs nothing to speak of (%.1f microseconds a line)" % each)
	# 2. a report, written and read back
	var town := {"format": SaveGame.FORMAT, "day": 12, "at": Vector2(3.5, -2.25), "odd": "three\nlines \"and\" more"}
	var cam := {"x": 12.345678901234, "y": 3.0, "z": -7.1, "yaw": 33.3, "pitch": -41.0, "dist": 57.0, "fov": 45.0}
	var img := Image.create(64, 36, false, Image.FORMAT_RGB8)
	img.fill(Color(0.8, 0.2, 0.1))
	var A := FaultReport.folder() + "/2026-01-01_10-00-00"
	var B := FaultReport.folder() + "/2026-01-01_10-05-00"
	for d in [A, B]:
		FaultReport._write(d, "a wall\nfloats: here" if d == A else "", {"shot": img, "town": town, "facts": {"speed": "fast", "camera": JSON.stringify(cam, "", true, true), "last freezes": []}, "did": PackedStringArray(["x | tool: draw"])})
	ok(FaultReport.is_report(A) and FileAccess.file_exists(A + "/picture.jpg") and FileAccess.file_exists(A + "/town.save"), "a report is a picture, a town and a text")
	ok(FaultReport.fact(A, "words") == "a wall floats: here" and FaultReport.fact(B, "words") == "" and FaultReport.fact(A, "speed") == "fast", "his words are in it, on one line, and may stay empty")
	ok(JSON.parse_string(FaultReport.fact(A, "camera")).x == cam.x, "the camera comes back to the last digit")
	ok(SaveGame.path(A + "/town.save") == A + "/town.save" and SaveGame.read(A + "/town.save").at == town.at and SaveGame.read(A + "/town.save").odd == town.odd, "its town is read like a saved game")
	ok(SaveGame.path("3") == "user://saves/3.save" and SaveGame.slot_name("3") == "Slot 3" and SaveGame.slot_name("auto") == "Autosave", "the slots are where they were")
	DirAccess.make_dir_recursive_absolute(FaultReport.folder() + "/2026-01-01_10-09-00")
	ok(FaultReport.unpacked() == [A, B], "a folder without its text is no report")
	# 3. packed once
	var r := FaultReport.new()
	var shown := []
	FaultReport.show_file = func(at: String) -> void: shown.append(at)
	var zip := r._zip(FaultReport.unpacked())
	ok(zip != "" and FileAccess.file_exists(zip), "the new reports go into one zip file")
	ok(FaultReport.unpacked().is_empty() and FaultReport.is_report(A) and FileAccess.file_exists(A + "/town.save") and FileAccess.file_exists(A + "/picture.jpg"), "they are marked, and nothing is deleted")
	ok(FaultReport.menu_words().contains("0"), "the Menu says there is no new one")
	var z := ZIPReader.new()
	z.open(zip)
	ok(Array(z.get_files()).filter(func(n): return not n.ends_with("/")).size() == 6 and z.read_file(A.get_file() + "/town.save") == FileAccess.get_file_as_bytes(A + "/town.save"), "the zip holds both, byte for byte")
	z.close()
	# 4. and opened from it
	var full := ProjectSettings.globalize_path(zip)
	var got := FaultReport.find(full)
	ok(got.get_file() == B.get_file() and SaveGame.read(got + "/town.save").at == town.at, "a zip file opens its newest report")
	ok(FaultReport.find(full + "/" + A.get_file()).get_file() == A.get_file() and FaultReport.fact(FaultReport.find(full + "/" + A.get_file()), "speed") == "fast", "or the one that is named")
	ok(FaultReport.find(full + "/no-such") == "" and FaultReport.find(A) == A and FaultReport.find("user://nothing") == "", "a folder opens too; what is not there does not")
	# 5. never in the repo
	ok(str(JSON.parse_string(FileAccess.get_file_as_string("res://data/fault_report.json")).folder).begins_with("user://"), "reports lie in the game's own data folder, not in the project")
	var ig := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../.gitignore"))
	ok("fault_reports/" in ig and "fault_opened/" in ig and "fault-reports_*.zip" in ig, "git leaves them out")
	r.free()
	FaultReport.show_file = Callable()                         # (a nameless function may not be kept until the game closes: engine-facts.md)
	_empty(FaultReport.folder())
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _empty(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for d in DirAccess.get_directories_at(dir):
		_empty(dir + "/" + d)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)
	DirAccess.remove_absolute(dir)
