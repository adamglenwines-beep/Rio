extends "res://tests/qa/stair_dress_shots.gd"
## LIGHT2: an arch over the player's stairs, old beside new: from its side and from the steps below, looking in under it.
##   --qa=res://tests/qa/shade_map_arch.gd --qasave=late --stairshots=<dir> --hour=12 --set=pad:straight:normal:wall:arch+pots     (PC renderer)

func shot(tag: String, what: String) -> void:
	if what != "side":
		return
	for F in f.stairs().standing():
		if not F.has("arch"):
			continue
		var A: Dictionary = F.arch
		var way := rad_to_deg(atan2(A.way.x, A.way.y))
		var looks := [["side", Vector3(A.c.x, float(A.ys), A.c.y), way + 55.0, -20.0, 14.0], ["eye", Vector3(A.c.x, float(A.ys) + 0.1, A.c.y), way + 14.0, -4.0, 5.6], ["in", Vector3(A.c.x, float(A.ys) - 0.4, A.c.y), way + 30.0, 8.0, 3.0]]
		var map = m.get_node("ShadeMap")
		f.stairs().pick(false)                                      # (no ribbon, no names)
		for l3 in m.find_children("*", "Label3D", true, false): l3.visible = false
		m.get_viewport().msaa_3d = Viewport.MSAA_4X
		ProjectSettings.set_setting("rendering/anti_aliasing/quality/msaa_3d", Viewport.MSAA_4X)
		for w in ["old", "new"]:
			for l in looks:
				QA.look(m, l[1], l[2], l[3], l[4])
				await frames(6)
				if w == "new":
					map.switch(true)
					map.cfg.work.points = 60000
					for i in 3000:
						if map.step == "ready": break
						await frames(1)
					map.weight = 1.0
					await frames(4)
					print("Shade map arch: %s, %s" % [map.step, map.why])
				RoofTiles.pump(-1.0)
				await frames(20)
				m.get_viewport().disable_3d = false
				await frames(8)
				await RenderingServer.frame_post_draw
				var im: Image = m.get_viewport().get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				im.save_jpg("%s/%s-%s-%s.jpg" % [shots, tag, l[0], w], 0.93)
				m.get_viewport().disable_3d = true
		map.switch(false)
