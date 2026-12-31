extends SceneTree
## SHADOW1 (31 Dec 2026): how much sun a boat gets over the hills (scripts/boat_shade.gd), and the sea's numbers for one shadow.
##   godot --headless --path godot --script res://tests/boat_shade_test.gd
const BoatShade := preload("res://scripts/boat_shade.gd")
const TILT := 0.6747            # SUN_TILT in main.gd

var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func _sun(h: float) -> Vector3:
	var a := (h - 6.0) / 12.0 * PI
	return Vector3(cos(a), sin(a) * cos(TILT), sin(a) * sin(TILT)).normalized()


func _initialize() -> void:
	Island.ready()
	var cala := Vector2(80, 70)
	var land := func(x: float, z: float) -> float: return Island.parts(x, z).x
	ok(BoatShade.sun_at(cala, _sun(12.5), land) == 1.0, "at noon the sun reaches a boat at Cala")
	ok(BoatShade.sun_at(cala, _sun(14.5), land) == 1.0, "and at half past two")
	ok(BoatShade.sun_at(cala, _sun(16.5), land) == 0.0, "at half past four it lies in the hill's shade")
	ok(BoatShade.sun_at(cala, _sun(23.0), land) == 0.0, "no sun at night")
	ok(BoatShade.sun_at(Vector2(330, 60), _sun(14.5), land) == 1.0, "far out nothing stands before the sun")
	var last := 1.0
	var back := false
	for i in 60:
		var now := BoatShade.sun_at(cala, _sun(14.5 + i / 30.0), land)
		back = back or now > last + 0.001
		last = now
	ok(not back, "in the afternoon the shade comes once and stays")
	var boat := Node3D.new()
	var mast := MeshInstance3D.new()
	mast.mesh = BoxMesh.new()
	(mast.mesh as BoxMesh).size = Vector3(0.2, 9.0, 0.2)
	mast.position = Vector3(0, 4.5, 0)
	boat.add_child(mast)
	get_root().add_child(boat)
	boat.position = Vector3(cala.x, 0, cala.y)
	await process_frame
	var f := {"half_wid": 1.1}
	var r := BoatShade.of(f, boat, _sun(14.5), 0.02)
	ok(absf(r.y - 9.0) < 0.01 and r.w == 1.0, "a boat's mast is measured, and it stands in the sun")
	f.sun_to = 0.0
	ok(BoatShade.of(f, boat, _sun(14.5), 0.02).w > 0.9, "the shade does not come at a stroke")
	var fl: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/water.json")) as Dictionary).floor
	ok(fl.boat_one == 1.0 and fl.boat_face < 0.2 and (fl.boat_cloud as Array).size() == 3, "the numbers of one shadow are there")
	print("Boat shade tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
