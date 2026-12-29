extends "res://tests/qa/stair_shapes_shots.gd"
## ST4: pictures of stairs with pots, a lamp, a shrine and an arch.
##   --play --plotdraw --askplots --qa=res://tests/qa/stair_dress_shots.gd --qasave=late --stairshots=<dir> [--set=pad:straight:normal:wall:arch+pots,...] [--far=48] [--half] [--night]     (PC renderer)

const DSET := "pad:straight:normal:wall:arch+pots,pad:l_left:normal:wall:arch+pots+lamp+shrine,lane:right:normal:wall:arch+lamp,lane:straight:grand:open:arch+pots,terrace:left:normal:wall:arch+pots+lamp,terrace:u_left:normal:wall:arch+shrine+pots+lamp,terrace:straight:narrow:rail:pots+lamp,terrace:right:normal:open:arch"
var with_ := ""


func shape(go: String, wide := "normal", sides := "open") -> Dictionary:
	return {"go": go, "wide": wide, "sides": sides, "with": with_}


## Only those that have all that was asked for; an arch that is built against a house first.
func fitting(kind: String, sh: Dictionary, why := {}) -> Array:
	var all := super(kind, sh, why)
	var out := all.filter(func(F): return Array(with_.split(",", false)).all(func(k): return f.stairs().Extras.has(str(F.shape["with"]), k)))
	print("Shapes: %s %s with %s: %d of %d" % [kind, sh.go, with_, out.size(), all.size()])
	for F in out:
		F["best"] = 0 if not F.has("arch") else F.arch.ends.map(func(e): return {"house": 2, "wall": 1}.get(str(e.kind), 0)).reduce(func(a, b): return a + b)
	out.sort_custom(func(a, b): return a.best > b.best or a.best == b.best and int(a.n) > int(b.n))
	return out


func run(m_) -> void:
	m = m_
	f = m.field
	Step.at_once()
	shots = QA.arg("stairshots")
	m.get_viewport().disable_3d = true
	await frames(12)
	f.finish_steps()
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 60
	await quay_()
	f.stairs().patience_ms = 1000.0
	f.ramps().on = false
	f.stairs().pick(true)
	QA.prep(m, float(QA.arg("hour", "15")))
	f.preview_mi.visible = true
	Growth.speed = "paused"
	for one_ in QA.arg("set", DSET).split(","):
		var w := one_.split(":")
		if not spots.has(w[0]):
			var all := places(w[0], 60, 2.0).map(func(e): return e[2])
			spots[w[0]] = (all + reds).filter(func(L): return L.has("edge"))
		with_ = ",".join(f.stairs().Extras.KINDS.filter(func(k): return k in w[4].split("+")))
		f.stairs().plan.pick["with"] = with_
		await picture(w[0], shape(w[1], w[2], w[3]))
	print("Shapes: pictures done")
	m.get_tree().quit()
