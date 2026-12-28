extends RefCounted
## U1: is the town the same after the same number of days at 1x, 5x and 10x? In real frames, families arriving, houses growing, everybody on the move.
## One run for each speed (without a window; --fixed-fps gives every frame the same length, however slow the computer is):
##   godot --headless --path godot --fixed-fps 20 -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/speeds.gd --qaspeed=slow --days=3 --out=DIR
##   godot --headless --path godot --fixed-fps 12 -- ... --qaspeed=fastest --days=3 --out=DIR
## The save the game itself makes at the end of every day is kept as DIR/<speed>-<day>.save. Then:
##   ... --qa=res://tests/qa/speeds.gd --compare=DIR/slow,DIR/fastest      says for each day what differs, if anything does.
## --pauses: now and then the game is stopped for a while, and its speed changed, as a player does.
const QA := preload("res://tests/qa/qa.gd")
const LEAVE := ["when", "growth"]                              # the hour of the real clock, and the speed itself


func run(m) -> void:
	if QA.has("compare") or QA.arg("compare") != "":
		_compare(QA.arg("compare").split(","))
		m.get_tree().quit()
		return
	var out := QA.arg("out", "user://speeds")
	DirAccess.make_dir_recursive_absolute(out)
	var speed := QA.arg("qaspeed", "slow")
	var days := int(QA.arg("days", "3"))
	m.field.set_speed(speed)
	var auto := SaveGame.path("auto")
	var day := Records.today
	var last := day + days
	var frames := 0
	var t0 := Time.get_ticks_msec()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	while day < last:
		await m.get_tree().process_frame
		frames += 1
		if QA.has("pauses") and frames % 97 == 0:
			m.field.pause_or_go()
			for i in rng.randi_range(1, 12):
				await m.get_tree().process_frame
			m.field.pause_or_go()
			if rng.randf() < 0.3:
				m.field.set_speed(["slow", "fast", "fastest"][rng.randi() % 3])
		if Records.today != day:
			day = Records.today
			DirAccess.copy_absolute(auto, "%s/%s-%d.save" % [out, speed + ("p" if QA.has("pauses") else ""), day - (last - days)])
			print("Speeds: %s: day %d is over after %d frames (%.0f s): %d families, %d coin" % [speed, day - (last - days), frames, (Time.get_ticks_msec() - t0) / 1000.0, Play.families(), int(Towns.book().purse)])
	print("Speeds: done")
	m.get_tree().quit()


func _read(p: String) -> Dictionary:
	var v = str_to_var(FileAccess.get_file_as_string(p))
	return v if v is Dictionary else {}


func _compare(two: PackedStringArray) -> void:
	var bad := 0
	var d := 1
	while FileAccess.file_exists("%s-%d.save" % [two[0], d]) and FileAccess.file_exists("%s-%d.save" % [two[1], d]):
		var a := _read("%s-%d.save" % [two[0], d])
		var b := _read("%s-%d.save" % [two[1], d])
		for k in LEAVE:
			a.erase(k)
			b.erase(k)
		var said := []
		_differs(a, b, "", said)
		bad += 0 if said.is_empty() else 1
		print("Speeds: day %d: %s" % [d, "the same town, to the last number" if said.is_empty() else "%d differences" % said.size()])
		for s in said.slice(0, 40):
			print("Speeds:   ", s)
		d += 1
	print("Speeds: %d days compared: %s" % [d - 1, "PASS" if bad == 0 and d > 1 else "FAIL"])


func _differs(a, b, at: String, said: Array) -> void:
	if a is Dictionary and b is Dictionary:
		for k in a:
			if not b.has(k):
				said.append("%s/%s: only in the first (%s)" % [at, k, str(a[k]).left(80)])
			else:
				_differs(a[k], b[k], "%s/%s" % [at, k], said)
		for k in b:
			if not a.has(k):
				said.append("%s/%s: only in the second (%s)" % [at, k, str(b[k]).left(80)])
	elif a is Array and b is Array and a.size() == b.size():
		for i in a.size():
			_differs(a[i], b[i], "%s/%d" % [at, i], said)
	elif typeof(a) in [TYPE_INT, TYPE_FLOAT] and typeof(b) in [TYPE_INT, TYPE_FLOAT]:
		if absf(float(a) - float(b)) > 0.0001:
			said.append("%s: %s and %s" % [at, str(a), str(b)])
	elif typeof(a) != typeof(b) or a != b:
		said.append("%s: %s and %s" % [at, str(a).left(90), str(b).left(90)])
