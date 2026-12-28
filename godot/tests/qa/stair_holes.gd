extends "res://tests/qa/stair_shapes.gd"
## ST2: is ground left out beside the stairs, where nothing stands over it? (a dark hole in the grass)


func _walk() -> void:
	Step.at_once()
	for kind in spots:
		for go in Shape.GO:
			var n := 0
			for F in fitting(kind, shape(go, "normal", "wall")).slice(0, 6):
				var was: PackedByteArray = f.cut.duplicate()
				f.stairs().build(F)
				await calm()
				if f.stairs().standing().is_empty():
					continue
				var G: Dictionary = f.stairs().standing()[0]
				var mr := PlotField.maps_rect()
				var wide := int(mr.size.x / PlotField.CUT_CELL)
				var sh := PlotField.map_spot(G.top) - (G.top as Vector2) - mr.position
				var far := 0.0
				var holes := 0
				for c in f.cut.size():
					if f.cut[c] > 0 and (c >= was.size() or was[c] == 0):
						var q := Vector2((c % wide + 0.5) * PlotField.CUT_CELL, (c / wide + 0.5) * PlotField.CUT_CELL) - sh
						var d := INF
						for p in Shape.parts(G):
							d = minf(d, Quay.away(Shape.strip(p), q))
						if d > 0.0 and d < 3.0:
							holes += 1
							far = maxf(far, d)
				n += 1
				if holes > 0:
					print("Shapes: %s %s: %d squares left out beside them, up to %.2f m, faces %s" % [kind, go, holes, far, f.stairs().Own.made.size()])
				await wipe()
			print("Shapes: %s %s: %d looked at" % [kind, go, n])
