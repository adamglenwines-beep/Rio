extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## KA10 (26 Dec 2026): does the net of sunlight run alike at 1x, 5x and 10x, stand still in a pause, and still run smoothly after ten hours in one sitting? A new game, looking straight down on
## the shallows of Cala. Lines "Lace: ...": how much the picture changes from one frame to the next (mean of the greys, 0 to 255), and how far each speed's pictures are from those at 1x.
##   ... --rendering-method forward_plus --rendering-driver vulkan --fixed-fps 30 --resolution 960x540 --path godot -- --play --hard --qa=res://tests/qa/lace_speeds.gd --out=DIR
const BOX := Rect2i(250, 110, 390, 190)
const FRAMES := 12


func run(m) -> void:
	var out := QA.arg("out", "/tmp/lace_speeds")
	DirAccess.make_dir_recursive_absolute(out)
	QA.prep(m, 12.0)
	QA.look(m, Vector3(84, 0, 64), 20, -50, 18)
	await QA.snap(m, "", 6)
	var first := []
	for take in [["slow", 30.0], ["fast", 30.0], ["fastest", 30.0], ["slow", 36000.0], ["paused", 30.0]]:
		m.get_viewport().disable_3d = true
		Growth.speed = take[0]
		for i in 20:                                               # (the water comes to rest, or gathers way)
			await m.get_tree().process_frame
		Sea._clock = take[1]
		m.get_viewport().disable_3d = false
		var got := []
		for i in FRAMES:
			var img := await QA.snap(m, "%s/%s-%d-%02d.jpg" % [out, take[0], int(take[1]), i], 1)
			img = img.get_region(BOX)
			img.convert(Image.FORMAT_L8)
			got.append(img.get_data())
		if first.is_empty():
			first = got
		var steps := []
		for i in range(2, FRAMES):
			steps.append(_apart(got[i], got[i - 1]))
		var off := 0.0
		for i in FRAMES:
			off = maxf(off, _apart(got[i], first[i]))
		print("Lace: %s (%.0fx), clock from %.0f s: from frame to frame %.2f to %.2f; furthest from 1x: %.2f" % [take[0], float(Play.cfg.arrivals.speeds[take[0]]), take[1], steps.min(), steps.max(), off])
	print("Lace: done")
	if QA.has("hard"):
		await m.get_tree().create_timer(0.5, true, false, true).timeout
		OS.kill(OS.get_process_id())
	m.get_tree().quit()


static func _apart(a: PackedByteArray, b: PackedByteArray) -> float:
	var sum := 0
	for i in a.size():
		sum += absi(a[i] - b[i])
	return float(sum) / a.size()
