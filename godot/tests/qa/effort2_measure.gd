extends RefCounted
## DEMO-EFFORT2 (2 Jan 2027): the fishing family of zone:12:1 in EFFORT1.save, carrying its fish from the beach (land:zone:12:1) to stall:2 and walking
## back: the rules' effort and seconds each way, and the pace the drawing (LiveView.paced) gives on the level and on the steps. No window needed:
##   godot --headless --path godot -s tests/qa/light.gd -- --light=<a copy of claude/jobs/demo/saves/EFFORT1.save> --qa=res://tests/qa/effort2_measure.gd
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var tree: SceneTree = m.get_tree()
	var f = m.field
	RealCarry.on = true                                        # (as in the game: real carrying, at its walking pace)
	RealCarry.apply()
	print("EFFORT2: real carrying on: ", RealCarry.on)
	for i in 40:
		await tree.process_frame
	var T: Dictionary = LiveFish.towns.get(0, {})
	var L := {}
	for l in T.get("plan", {}).get("landings", []):
		if str(l.house) == QA.arg("house", "zone:12:1"):
			L = l
	if L.is_empty():
		print("EFFORT2: no landing of that house in the plan")
		tree.quit(1)
		return
	var to := QA.arg("to", str(L.to))
	var a: Vector2 = L.at
	var b: Vector2 = f.live_spot(to, T)
	var sp := float(NewTime.cfg.speed.person)
	print("EFFORT2: landing %s at %s -> %s at %s; plan eff %.1f; walk speed %.2f m/s" % [str(L.house), str(a), to, str(b), float(L.eff), sp])
	for leg in [["there (with the fish)", a, b], ["back (empty)", b, a]]:
		var p: PackedVector2Array = f.track_way(leg[1], leg[2])
		var ys: PackedFloat32Array = f.feet().heights(p)
		var metres := 0.0
		var up := 0.0
		var down := 0.0
		var cum := PackedFloat32Array([0.0])
		for i in p.size() - 1:
			metres += p[i].distance_to(p[i + 1])
			cum.append(metres)
			var d := ys[i + 1] - ys[i]
			up += maxf(0.0, d)
			down += maxf(0.0, -d)
		var e: float = f.way_effort(leg[1], leg[2])
		var rules := e                                           # what the rules time this leg by
		if leg[0].begins_with("back"):
			rules = float(L.eff)                                 # before DEMO-EFFORT2: the way back took the way out's time
			var bw = (load("res://scripts/live_fish.gd") as Script).get("back_way")   # (null in a version without it)
			if bw is Callable and (bw as Callable).is_valid():
				rules = (bw as Callable).call(T, "land:" + str(L.house), to, float(L.eff), "person")   # (as LiveFish._send asks it: the way out was from the landing to the stall)
		var secs := rules / sp
		var W := {"cum": cum, "len": metres, "ys": ys}
		var lvl := _speed_where(W, secs, sp, false)
		var stp := _speed_where(W, secs, sp, true)
		print("EFFORT2: %s: %.1f m, %.1f m up, %.1f m down; effort of this way %.1f; the rules time it by %.1f = %.1f s; drawn %.2f m/s on the level, %.2f m/s where it climbs or drops" % [leg[0], metres, up, down, e, rules, secs, lvl, stp])
	tree.quit(0)


## The drawing's pace (m/s) on the level stretches (steps = false) or on the stretches that climb or drop (steps = true), from LiveView.paced.
func _speed_where(W: Dictionary, secs: float, sp: float, steps: bool) -> float:
	var cum: PackedFloat32Array = W.cum
	var ys: PackedFloat32Array = W.ys
	var metres := 0.0
	var time := 0.0
	var n := 400
	var last := 0.0
	for k in range(1, n + 1):
		var s := LiveView.paced(W, float(k) / float(n), secs, "person") * float(W.len)
		var mid := (s + last) * 0.5
		var i := clampi(cum.bsearch(mid), 1, cum.size() - 1)
		var sloped := absf(ys[i] - ys[i - 1]) > 0.05 * maxf(0.001, cum[i] - cum[i - 1])
		if sloped == steps:
			metres += s - last
			time += secs / float(n)
		last = s
	return metres / time if time > 0.0 else 0.0
