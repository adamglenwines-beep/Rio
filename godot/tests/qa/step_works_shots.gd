extends "res://tests/qa/own_stairs_shots.gd"
## ST1: pictures of stairs and ramps while they are being built, from one spot: just begun, a sixth, half, nearly done, finished.
##   --play --plotdraw --askplots --qa=res://tests/qa/step_works_shots.gd --qasave=late --stairshots=<dir> [--kinds=pad,quay,lane,terrace,ramp] [--dist=9]        (PC renderer)

const Step := preload("res://scripts/step_works.gd")
const AT := [0.0, 0.16, 0.5, 0.85, 1.0]


func shoot(kind: String) -> void:
	Step.cfg()["secs"] = 60.0
	Growth.speed = "paused"
	var L := {}
	if kind == "ramp":
		f.stairs().on = false
		f.ramps().on = true
		var F := {}
		for G in f.ramps().flights():
			if not G.has("ramp") and not f.ramps().offer(G).has("why") and (F.is_empty() or float(G.shapes[0][1]) - float(G.shapes[0][2]) > float(F.shapes[0][1]) - float(F.shapes[0][2])):
				F = G
		if F.is_empty():
			print("Works WRONG: no steps to make a ramp of")
			return
		var r: Dictionary = f.ramps().offer(F)
		var c := Vector2.ZERO
		for q in F.shapes[0][0]:
			c += q / F.shapes[0][0].size()
		var way: Vector2 = r.e if r.has("e") else Vector2.RIGHT
		L = {"top": c, "way": way, "long": float(r.get("long", 3.0)), "y": F.shapes[0][1], "low": F.shapes[0][2]}
		seen_from(L, float(QA.arg("dist", "9")) + 3.0)
		f.stairs().works.begin_ramp(F, r, f.ramps().mark_for(F, r), "")
	else:
		var all := places(kind, 40)
		all.sort_custom(func(a, b): return int(a[2].n) > int(b[2].n))
		for e in all:
			if seen_from(e[2], float(QA.arg("dist", "9"))):
				L = e[2]
				break
		if L.is_empty():
			print("Works WRONG: no place at ", kind)
			return
		f.stairs().build(L)
	f._hover_ok = false
	f.set_tool("select")                                       # (without the marks of the tool)
	f._draw_preview()
	await frames(20)
	for part in AT:
		for w in Step.list:
			w.t0 = HarbourSite.now() - Step.secs() * part
		await frames(12)
		if part == 1.0:
			f.finish_steps()
			await frames(20)
		await QA.snap(m, "%s/%s-%03d.jpg" % [shots, kind, int(part * 100.0)])
		print("Works: a picture: %s at %d%%" % [kind, int(part * 100.0)])
	for x in f.stairs().Own.made.duplicate():
		f.stairs().remove(x, true)
	f.finish_steps()
	await frames(3)
	f.set_tool("logistics")
	f.ramps().on = false
	f.stairs().pick(true)
