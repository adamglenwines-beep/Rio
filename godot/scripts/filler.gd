class_name Filler
extends RefCounted
## Fills the small leftover wedges between plots, by what they touch (DESIGN.md, Building kit):
## "piazza" = setts and a kerb; "lane" = a wider lane with a couple of steps; "houses" = a few
## pots and a low wall. poly: the wedge's corners (Vector3, y = 0), in order round its edge.

const UP := Vector3.UP


static func _centre(poly: Array) -> Vector3:
	var c := Vector3.ZERO
	for p in poly:
		c += p
	return c / poly.size()


static func _fan(mb: MeshBuilder, mat: String, poly: Array, y: float, col := Color.WHITE) -> void:
	for i in range(1, poly.size() - 1):
		mb.tri(mat, poly[0] + UP * y, poly[i] + UP * y, poly[i + 1] + UP * y, UP, col)


static func wedge(mb: MeshBuilder, rng: RandomNumberGenerator, poly: Array, touches: String) -> void:
	var kerb := Color(0.80, 0.76, 0.69)
	var c := _centre(poly)
	match touches:
		"piazza":
			_fan(mb, "cobble_warm", poly, 0.022)
			for i in poly.size():
				var a: Vector3 = poly[i]
				var b: Vector3 = poly[(i + 1) % poly.size()]
				var dir := (b - a).normalized()
				mb.box("stone", (a + b) * 0.5 + UP * 0.015, Vector3(a.distance_to(b) + 0.2, 0.04, 0.26), Basis(dir, UP, dir.cross(UP)), kerb)
			Props.pot(mb, rng, c.lerp(poly[0], 0.55), 1.5, 0.2)
		"lane":
			# the lane widens into the wedge: pale flags, then two shallow steps up towards the back
			var a0: Vector3 = poly[0]
			var a1: Vector3 = poly[1]
			var b1: Vector3 = poly[2]
			var b0: Vector3 = poly[3]
			_fan(mb, "stone", [a0, a1, a1.lerp(b1, 0.5), a0.lerp(b0, 0.5)], 0.03, Color(0.74, 0.71, 0.66))
			for k in 2:
				var t0 := 0.5 + 0.25 * k
				var s0 := a0.lerp(b0, t0)
				var s1 := a1.lerp(b1, t0)
				var e0 := a0.lerp(b0, 1.0)
				var e1 := a1.lerp(b1, 1.0)
				var h := 0.16 * (k + 1)
				_fan(mb, "stone", [s0, s1, e1, e0], h, Color(0.78, 0.75, 0.69).darkened(0.04 * k))
				mb.quad("stone", s0 + UP * (h - 0.16), s1 + UP * (h - 0.16), s1 + UP * h, s0 + UP * h, (a0 - b0).normalized(), Color(0.66, 0.63, 0.58))
			Props.pot(mb, rng, a0.lerp(b0, 0.2).lerp(c, 0.25), 1.0, 0.15)
		_:
			# between houses: beaten earth, a low wall across the front and a cluster of pots
			_fan(mb, "stone", poly, 0.34, Color(0.60, 0.53, 0.44))
			var f0: Vector3 = poly[0]
			var f1: Vector3 = poly[1]
			var dir2 := (f1 - f0).normalized()
			mb.bbox("stone", (f0 + f1) * 0.5 + UP * 0.45, Vector3(f0.distance_to(f1), 0.9, 0.3), Basis(dir2, UP, dir2.cross(UP)), Color(0.72, 0.68, 0.62))
			var cnt := 5
			for k in cnt:
				var t := (k + 0.5) / cnt
				var along: Vector3 = (poly[0] as Vector3).lerp(poly[3], t).lerp((poly[1] as Vector3).lerp(poly[2], t), rng.randf_range(0.3, 0.7))
				Props.pot(mb, rng, along + UP * 0.34, rng.randf_range(0.8, 1.5), 0.2)
