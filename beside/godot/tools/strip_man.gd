extends SceneTree
## O3 (28 Dec 2026): takes the man in his old clothes out of gozzo.res, net.res and haul.res: since then his movements are row_bones.res, net_bones.res and haul_bones.res (scripts/rope_man.gd). Run once after
## one of the three was made anew (bake_gozzo.gd, bake_net.gd, bake_haul.gd):
##   godot --headless --path godot -s res://tools/strip_man.gd
## The two oars stay where they were, in "rower" and "sit" of gozzo.res; of his hauling "clips" stay (what the rope and the ground under him are worked out from).


func _initialize() -> void:
	var did := {}
	for n in ["gozzo", "net", "haul"]:
		var path := "res://kit/props/gozzo/%s.res" % n
		var P: Dictionary = (load(path) as Resource).get_meta(n)
		match n:
			"gozzo":
				for m: ArrayMesh in (P.rower as Array) + [P.sit]:
					if m.get_surface_count() == 2:
						m.surface_remove(0)
			"net":
				for k in ["man", "places", "turns", "man_points"]:
					P.erase(k)
			"haul":
				for k in ["mesh", "places", "turns", "points"]:
					P.man.erase(k)
		var res := Resource.new()
		res.set_meta(n, P)
		print(n, " saved ", ResourceSaver.save(res, path, ResourceSaver.FLAG_COMPRESS))
	quit()
