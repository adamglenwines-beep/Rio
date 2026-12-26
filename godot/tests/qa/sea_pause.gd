extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## Y7 (26 Dec 2026): does the water stand still in a pause? A late save with a boat ramp laid, boats out fishing.
##   ... --rendering-method forward_plus --rendering-driver vulkan --resolution 960x540 --fixed-fps 12 --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/sea_pause.gd --out=DIR
## Pictures (the usual way): for each place two in a pause, 3 seconds apart (a, b), two while the game runs (c, d), and which dots are water (mask); how many dots changed is
##   printed: "Pause: <place>: ...". The clouds' shadows are held for these, as they go on in a pause and lie on the water too; "clouds" is a count with them moving.
## --clip=ramp,beach : 8 seconds of each place instead, 12 pictures a second: running, from picture 32 on paused, from 64 on running; and how far each boat and the water's clock
##   went from one picture to the next. --only=a,b: only these places. --at=0.4: the time of the day (share of it).
## Without a window (--headless): only the boats and the clock are looked at.

## name, x, z, yaw, pitch, dist, hour ("ramp...": from the ramp that is laid; "boat": the boat that sails the fastest)
const VIEWS := [["ramp", 0, 0, 62, -16, 14, 12.0], ["rampwide", 0, 0, 40, -30, 45, 12.0], ["beach", 80, 62, 112, -30, 20, 12.0], ["harbour", 76, 72, 112, -45, 66, 12.0], ["boat", 0, 0, 60, -40, 22, 12.0],
	["open", 170, 60, 250, -35, 90, 12.0], ["rocks", 98, 44, 112, -40, 35, 12.0], ["night", 92, -74, 180, -35, 70, 21.5]]
const GAP := 36                          # pictures between the two: 3 seconds at 12 a second
var m
var f: PlotField
var out := ""
var ramp := {}
var seen := true


func run(main) -> void:
	m = main
	f = m.field
	out = QA.arg("out", "/tmp/sea_pause")
	seen = DisplayServer.get_name() != "headless"
	QA.prep(m, 12.0)
	m.get_viewport().disable_3d = true
	for i in 10:
		await m.get_tree().process_frame
	Growth.speed = "slow"
	var D = load("res://tests/qa/haul_day.gd").new()
	D.m = m
	D.f = f
	await D.call("_ramp")
	for sv in f.services:
		if sv.kind == "slipway":
			ramp = sv
	Coin.clock = GameClock.day() * float(QA.arg("at", "0.3"))
	for i in 60:
		await m.get_tree().process_frame
	var clouds: Node = m.find_children("*", "", true, false).filter(func(q): return q is CloudShadows).pop_front()
	if clouds != null:
		clouds.set_process(false)
	var film := QA.arg("clip")
	var names := film if film != "" else QA.arg("only")
	for v in VIEWS:
		if names != "" and not v[0] in names.split(","):
			continue
		if v[0] == "boat":                                       # which one goes the fastest just now
			Growth.speed = "slow"
			m.get_viewport().disable_3d = true
			for i in 4:
				_remember()
				await m.get_tree().process_frame
			Growth.speed = "paused"
		_look(v)
		if not is_equal_approx(m.time_h, v[6]):
			m._set_time(v[6])
		if film != "":
			await _film(v)
		else:
			await _still(v)
	if film == "" and clouds != null and seen:
		clouds.set_process(true)
		_look(VIEWS[3])
		m._set_time(12.0)
		var p := await _pair("paused", "clouds", ["a", "b"])
		print("Pause: clouds going on, the harbour: %d dots changed in 3 s of pause" % _count(p[0], p[1], null)[0])
	print("Pause: done")
	m.get_tree().quit()


func _look(v: Array) -> void:
	var at := Vector3(v[1], 1.0, v[2])
	var yaw := float(v[3])
	if str(v[0]).begins_with("ramp") and not ramp.is_empty():
		var dir: Vector2 = (ramp.dir as Vector2).normalized()
		at = Vector3(ramp.at.x + dir.x * 2.0, 1.0, ramp.at.y + dir.y * 2.0)
		yaw += rad_to_deg(atan2(dir.x, dir.y))
	elif v[0] == "boat":
		var b := _fastest()
		if b != null:
			at = Vector3(b.global_position.x, 1.0, b.global_position.z)
	print("Pause: %s looks at %.1f, %.1f" % [v[0], at.x, at.z])
	QA.look(m, at, yaw, v[4], v[5])


var _was := {}
var _is := {}
func _fastest() -> Node3D:
	var best: Node3D = null
	var far := 0.0
	for b in f.boats_node.get_children():
		if b.is_queued_for_deletion() or not _was.has(b) or not _is.has(b):
			continue
		var d: float = (_is[b] as Vector3).distance_to(_was[b])
		if d > far and d < 0.8 and b.is_visible_in_tree():       # (0.8 m in a twelfth of a second: more than that was set down somewhere else)
			far = d
			best = b
	if best != null:
		print("Pause: the boat %s goes %.2f m a picture" % [BoatWays.key_of(best), far])
	return best


func _remember() -> void:
	_was = _is
	_is = {}
	for b in f.boats_node.get_children():
		_is[b] = b.position


## Two pictures 3 seconds apart at this speed of the game.
func _pair(speed: String, name: String, ab: Array) -> Array:
	Growth.speed = speed
	var vp: Viewport = m.get_viewport()
	vp.disable_3d = true
	for i in 14:
		await m.get_tree().process_frame
	var boats := {}
	for s in m.valley_sea.floats:
		if is_instance_valid(s.node):
			boats[s.node] = (s.node as Node3D).global_transform
	var clock := Sea.now()
	var got := [await _shot("%s_%s" % [name, ab[0]])]
	vp.disable_3d = true
	for i in GAP - 3:
		await m.get_tree().process_frame
	got.append(await _shot("%s_%s" % [name, ab[1]]))
	var moved := 0
	for b in boats:
		if is_instance_valid(b) and (b as Node3D).global_transform != boats[b]:
			moved += 1
	print("Pause: %s, %s: the water's clock went on %.3f s, %d of %d boats moved" % [name, speed, Sea.now() - clock, moved, boats.size()])
	return got


func _shot(name: String) -> Image:
	if not seen:
		for i in 3:
			await m.get_tree().process_frame
		return null
	m.get_viewport().disable_3d = false
	print("Pause: picture ", name)
	return await QA.snap(m, "%s/%s.png" % [out, name], 2)


func _still(v: Array) -> void:
	if seen:
		await QA.snap(m, "", 3)                                # (near roofs, grass and the sky's light come first)
		if v[6] != 12.0:                                        # after a change of hour the sky's light goes on for a while
			m.get_viewport().scaling_3d_scale = 0.25
			for i in 40:
				await m.get_tree().process_frame
			m.get_viewport().scaling_3d_scale = 1.0
	var p := await _pair("paused", v[0], ["a", "b"])
	var r := await _pair("slow", v[0], ["c", "d"])
	if not seen:
		return
	var mask := await _mask(v[0])
	var a := _count(p[0], p[1], mask)
	var b := _count(r[0], r[1], mask)
	print("Pause: %s: dots of water changed in 3 s: %d in a pause, %d running, of %d; elsewhere %d and %d" % [v[0], a[1], b[1], a[2], a[0] - a[1], b[0] - b[1]])


## Which dots are water: the same moment with and without the sea.
func _mask(name: String) -> Image:
	Growth.speed = "paused"
	Engine.time_scale = 0.0
	var with := await _shot(name + "_e")
	m.valley_sea.set_process(false)                            # the grid of the sea one step further, as when the camera moves on: the waves stay where they are
	m.valley_sea.position.x += 8.0 * m.valley_sea.scale.x
	var further := await _shot(name + "_g")
	m.valley_sea.set_process(true)
	var g := _count(with, further, null, 8)
	print("Pause: %s: the sea's grid one step further: %d of %d dots changed by more than 8 of 255" % [name, g[0], with.get_width() * with.get_height()])
	m.valley_sea.visible = false
	var without := await _shot(name + "_f")
	m.valley_sea.visible = true
	Engine.time_scale = 1.0
	var img := Image.create(with.get_width(), with.get_height(), false, Image.FORMAT_L8)
	for y in with.get_height():
		for x in with.get_width():
			if _off(with.get_pixel(x, y), without.get_pixel(x, y)) > 3:
				img.set_pixel(x, y, Color.WHITE)
	img.save_png("%s/%s_mask.png" % [out, name])
	return img


static func _off(a: Color, b: Color) -> int:
	return maxi(absi(a.r8 - b.r8), maxi(absi(a.g8 - b.g8), absi(a.b8 - b.b8)))


## [dots that changed at all, of these on water, dots of water]
static func _count(a: Image, b: Image, mask: Image, than := 0) -> Array:
	var all := 0
	var wet := 0
	var water := 0
	for y in a.get_height():
		for x in a.get_width():
			var w := mask != null and mask.get_pixel(x, y).r > 0.5
			water += int(w)
			if _off(a.get_pixel(x, y), b.get_pixel(x, y)) > than:
				all += 1
				wet += int(w)
	return [all, wet, water]


func _film(v: Array) -> void:
	Growth.speed = "slow"
	if seen:
		await QA.snap(m, "", 3)
		await _mask(v[0])
		m.get_viewport().disable_3d = false
	Growth.speed = "slow"
	for i in 14:
		await m.get_tree().process_frame
	var clock := Sea.now()
	var was := {}
	var steps := PackedStringArray()
	for i in 96:
		Growth.speed = "paused" if i >= 32 and i < 64 else "slow"
		await _frame("%s/%s_%03d.jpg" % [out, v[0], i])
		var most := 0.0
		for s in m.valley_sea.floats:
			if is_instance_valid(s.node):
				if was.has(s.node):
					most = maxf(most, absf((s.node as Node3D).global_position.y - float(was[s.node])))
				was[s.node] = (s.node as Node3D).global_position.y
		steps.append("%.3f/%.3f" % [Sea.now() - clock, most])
		clock = Sea.now()
	print("Pause: film %s, the clock's step / the most a boat rose or fell, picture by picture: %s" % [v[0], " ".join(steps)])


func _frame(path: String) -> void:
	if path.ends_with("0.jpg"):
		print("Pause: picture ", path.get_file())
	await m.get_tree().process_frame
	if not seen:
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(out)
	(m.get_viewport().get_texture().get_image() as Image).save_jpg(path, 0.9)
