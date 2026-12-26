extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## F3 (v1.315): the rocks along the side of Capraia from Cala to the north point: how many where, and pictures.

func run(m) -> void:
	var out := QA.arg("out", "/tmp/coast")
	QA.prep(m, 11.0)
	SeaRocks.place()
	var by := {}
	for r in SeaRocks.standing():
		var k := "%s z %d" % ["Cala" if int(r.spot) == 0 else "coast", int(floor((r.p as Vector2).y / 20.0)) * 20]
		by[k] = int(by.get(k, 0)) + 1
	print("QA coast: %d rocks, %d big: %s" % [SeaRocks.standing().size(), SeaRocks.standing().filter(func(r): return r.s >= 1.8).size(), str(by)])
	if QA.has("ways"):                                        # with a save: every way out and between docks, with the rocks and without
		var f = m.field
		var ways: Array = f._sea_ways()
		var got := {}
		for ig in [true, false]:
			SeaRocks.ignore = ig
			SeaLanes.set_blocks(f._pier_block_polys())
			got[ig] = ways.map(func(w): return SeaLanes.reaches(w[0], w[1]))
		var lost := 0
		for i in ways.size():
			lost += int(got[true][i] and not got[false][i])
		print("QA ways: %d ways, %d open without rocks, %d with; lost to rocks: %d; %d of %d rocks gave way to things built" % [ways.size(), got[true].count(true), got[false].count(true), lost, SeaRocks.cleared.size(), SeaRocks.all.size()])
		m.get_tree().quit()
		return
	for v in [["above-south", Vector3(100, 0, 15), 90.0, -55.0, 170.0], ["above-north", Vector3(70, 0, -110), 60.0, -55.0, 190.0], ["harbour", Vector3(76, 0, -86), 50.0, -32.0, 75.0], ["sea", Vector3(100, 2, -20), 90.0, -9.0, 60.0], ["point", Vector3(104, 0, -40), 130.0, -30.0, 40.0]]:
		if QA.arg("only") != "" and not v[0] in QA.arg("only").split(","):
			continue
		QA.look(m, v[1], v[2], v[3], v[4])
		await QA.snap(m, "%s/%s.jpg" % [out, v[0]], 10)
	print("QA coast: done")
	m.get_tree().quit()
