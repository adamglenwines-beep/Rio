extends SceneTree
## BAKE1 (29 Dec 2026): makes the ready-made bare hills for the Cart road rules, data/islands/<name>_hill.bin (scripts/cart_hills.gd says what is in them), with the game's own sums.
##   godot --headless --path godot -s res://tools/bake_hills.gd
## Run it after a change to an island's ground, or to `smooth`, `land`, `grade` or `cross` in data/cart_roads.json, and commit the files. A few seconds. A file that would come out the same is left alone.


func _initialize() -> void:
	Island.ready()                                            # (CT1: with -- --land=vernazza that land in Capraia's place)
	CartRoads.ready()
	for i in Island.isles.size():
		var M := CartRoads._bare(i)
		CartRoads._work_out(i, M, Rect2i(0, 0, M.n, M.n), {})
		var b := CartHills.pack(i, M)
		var p := ProjectSettings.globalize_path(CartHills.path(i))
		var same := FileAccess.file_exists(p) and FileAccess.get_file_as_bytes(p) == b
		if not same:
			var f := FileAccess.open(p, FileAccess.WRITE)
			if f == null:
				print("bake_hills: cannot write %s" % p)
				quit(1)
				return
			f.store_buffer(b)
			f.close()
		print("bake_hills: %s, %d x %d cells, %d bytes%s" % [p, M.n, M.n, b.size(), ", as it was" if same else ""])
	quit()
