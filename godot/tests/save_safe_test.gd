extends SceneTree
## Tool stops (29 Dec 2026): a save that is broken off halfway never takes the place of a good one. The game is really broken off here: another copy of it saves again and again and is killed at some moment, many times over;
## each time the slot must hold a whole save, never an older one than before. And: a full disk, a file nobody may write, a new save that was whole but not yet in its place.
##   godot --headless --path godot -s tests/save_safe_test.gd [-- --kills=40]
const SLOT := "safe_test"
const ROWS := 10000
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


## A made-up town, big enough that writing it takes a while.
func _town(k: int, rows := ROWS) -> Dictionary:
	var L := []
	for i in rows:
		L.append(Vector2(i, k))
	return {"_head": {"when": "2026-12-29T12:00:%02d" % (k % 60), "day": k, "town_names": ["Test"], "families": k}, "format": 1, "number": k, "pad": "a town ".repeat(rows * 30), "rows": L, "last": k}


func _whole(d: Dictionary) -> bool:
	return not d.is_empty() and d.get("number", -1) == d.get("last", -2) and (d.rows as Array).size() == ROWS and (d.rows[-1] as Vector2).y == float(d.number)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(SaveGame.DIR)
	if args.has("--saver"):                                   # the copy that is going to be killed
		var k: int = int(SaveGame.read(SLOT).get("number", 0))
		while true:
			k += 1
			SaveGame._store(SaveGame._file(SLOT), var_to_str(_town(k)))
	var kills := 8
	for a in args:
		if a.begins_with("--kills="):
			kills = int(a.trim_prefix("--kills="))
	var to := SaveGame._file(SLOT)
	for e in ["", ".part", ".new"]:
		DirAccess.remove_absolute(to + e)
	ok(SaveGame._store(to, var_to_str(_town(1))) == "" and _whole(SaveGame.read(SLOT)), "a save is written and read back")
	ok(not FileAccess.file_exists(to + ".part") and not FileAccess.file_exists(to + ".new"), "and nothing is left lying beside it")
	# broken off for real
	var was := 1
	var halves := 0
	var steps := 0
	for i in kills:
		var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "tests/save_safe_test.gd", "--", "--saver"])
		var from := int(SaveGame.read(SLOT).number)
		var t := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < 30000 and int(_number(to)) <= from:      # (until it has begun to save)
			OS.delay_msec(20)
		OS.delay_msec(7 + (i * 53) % 110)
		if i % 2 == 0:                                          # (every other time: as soon as the writing has begun)
			while FileAccess.file_exists(to + ".part"):
				pass
			while not FileAccess.file_exists(to + ".part"):
				pass
		OS.kill(pid)
		OS.delay_msec(30)
		halves += int(FileAccess.file_exists(to + ".part"))
		var d := SaveGame.read(SLOT)
		ok(_whole(d) and int(d.number) >= was, "killed for the %d. time: the slot holds a whole save, no older than before (%s after %d)" % [i + 1, str(d.get("number", "nothing")), was])
		steps += int(d.get("number", was)) - was
		was = int(d.get("number", was))
	ok(halves > 0 or kills == 0, "it was cut in the middle of the writing at least once (%d of %d times)" % [halves, kills])
	print("Killed %d times, %d of them while a save was half written; %d saves in all" % [kills, halves, steps])
	# broken off between two steps
	DirAccess.rename_absolute(to, to + ".new")
	ok(int(SaveGame.read(SLOT).number) == was, "a whole save that is not in its place yet is taken")
	var f := FileAccess.open(to + ".part", FileAccess.WRITE)
	f.store_string(var_to_str(_town(99)).left(5000))
	f.close()
	ok(int(SaveGame.read(SLOT).number) == was and int(SaveGame.head(SLOT).day) == was, "half a save is never looked at")
	ok(SaveGame._store(to, var_to_str(_town(7))) == "" and int(SaveGame.read(SLOT).number) == 7, "and the next save goes over it")
	# it cannot be written
	for e in ["", ".part", ".new"]:
		DirAccess.remove_absolute(to + e)
	SaveGame._store(to, var_to_str(_town(8)))
	DirAccess.make_dir_absolute(to + ".part")                  # (something in the way: the file cannot be opened)
	var why := SaveGame._store(to, var_to_str(_town(9)))
	ok(why != "" and int(SaveGame.read(SLOT).number) == 8, "a save that cannot be written says so (%s) and the old one stays" % why)
	DirAccess.remove_absolute(to + ".part")
	if FileAccess.file_exists("/dev/full"):                    # (a disk that is full, where there is such a thing)
		var g := FileAccess.open("/dev/full", FileAccess.WRITE)
		if g != null:
			g.store_buffer("x".repeat(100000).to_utf8_buffer())
			g.flush()
			ok(g.get_error() != OK, "a full disk is noticed")
			g.close()
	# one after the other, beside the game
	SaveGame._jobs = []
	for k in [20, 21, 22]:
		SaveGame._coming[SLOT] = _town(k, 1)._head
		SaveGame._jobs = SaveGame._jobs.filter(func(j): return j.slot != SLOT or j.id >= 0)
		SaveGame._jobs.append({"slot": SLOT, "d": _town(k), "aloud": true, "id": -1, "why": ""})
		SaveGame._next()
	ok(SaveGame._jobs.size() == 2, "of three saves to one slot the second, not begun yet, gives way to the third")
	ok(int(SaveGame.head(SLOT).day) == 22, "the menu shows what is being written, without waiting")
	ok(int(SaveGame.read(SLOT).number) == 22 and SaveGame._jobs.is_empty(), "who reads the slot waits for the last one")
	ok(SaveGame.done().begins_with("Saved to") and SaveGame.done() == "" and not SaveGame.failed, "and it is said once")
	for e in ["", ".part", ".new"]:
		DirAccess.remove_absolute(to + e)
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)


## The number of the save in the slot, from its first lines only (the other copy is writing).
func _number(to: String) -> int:
	var f := FileAccess.open(to, FileAccess.READ)
	if f == null:
		return -1
	var t := f.get_buffer(300).get_string_from_utf8()
	var at := t.find("\"day\": ")
	return int(t.substr(at + 7).get_slice(",", 0)) if at >= 0 else -1
