extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## D1 (plots, checks and cliffs run): the sea cliffs from fixed places, so that every try can be laid beside the last one and beside
## v1.339. Eight pictures (two cliffs, from 150 m and 40 m, at midday and in the evening), one from 20 m, and one where the rock meets
## the terraces. Each prints its triangles and drawing calls.
## --only=a,b  --out=<dir>  --frames=N  --view=name,x,y,z,yaw,pitch,dist,hour (one more)  --no-fixed: only those  --time=N: the middle
## frame of N in each view instead of a picture, and the work of the processor for one (on Linux; it counts only this game, so other
## programs disturb it less)  --look=own_light:0.2:0.15:0.1,grain:0.5 (may be given again and again: every view is
## also taken with these numbers in place of those in data/cliff_look.json solid.look; the pictures end in _1, _2 ...)
## --start: first the view the game opens with (the town, as Adam sees it), called "start".

const VIEWS := {                                              # x, y, z looked at; yaw, pitch, metres off; hour
	"west-150-noon": [-66, 20, -60, -70, -14, 150, 11.5],
	"west-150-evening": [-66, 20, -60, -70, -14, 150, 17.5],
	"west-40-noon": [-69, 20, -60, -75, -8, 40, 11.5],
	"west-40-evening": [-69, 20, -60, -75, -8, 40, 17.5],
	"cala-150-noon": [8, 12, 120, 50, -20, 150, 11.5],
	"cala-150-evening": [8, 12, 120, 50, -20, 150, 17.5],
	"cala-40-noon": [6, 12, 124, 50, -16, 40, 11.5],
	"cala-40-evening": [6, 12, 124, 50, -16, 40, 17.5],
	"west-20-evening": [-70, 14, -62, -80, -6, 20, 16.5],
	"terraces-noon": [16, 14, 80, 45, -30, 70, 11.5],
}


func run(m) -> void:
	var out := QA.arg("out", "/tmp/cliffs")
	print("QA view opened: the game stood after %.1f s, %.1f s of the processor" % [Time.get_ticks_msec() / 1000.0, _work()])
	QA.prep(m, 11.5)
	for i in 6:
		await m.get_tree().process_frame
	var views := []
	if QA.has("start"):
		views.append(["start", 0, 0, 0, 0, 0, 0, 11.5])
	if not QA.has("no-fixed"):
		for k in VIEWS:
			views.append([k] + VIEWS[k])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			var b: PackedStringArray = a.trim_prefix("--view=").split(",")
			views.append([b[0], float(b[1]), float(b[2]), float(b[3]), float(b[4]), float(b[5]), float(b[6]), float(b[7]) if b.size() > 7 else 11.5])
	for v in views:
		if QA.arg("only") != "" and v[0] != "start" and not v[0] in QA.arg("only").split(","):
			continue
		m._set_time(float(v[7]))
		if v[0] != "start":
			QA.look(m, Vector3(v[1], v[2], v[3]), v[4], v[5], v[6])
		var t0 := Time.get_ticks_msec()
		var said := ""
		if QA.arg("time") != "":
			for i in 8:
				await m.get_tree().process_frame
			var fr := []
			var work := _work()
			for i in int(QA.arg("time")):
				var t1 := Time.get_ticks_usec()
				await RenderingServer.frame_post_draw
				await m.get_tree().process_frame
				fr.append((Time.get_ticks_usec() - t1) / 1000.0)
			fr.sort()
			said = "middle frame %.0f ms (%.0f to %.0f), work %.2f s for a frame" % [fr[fr.size() / 2], fr[0], fr[-1], (_work() - work) / fr.size()]
		else:
			await QA.snap(m, "%s/%s.jpg" % [out, v[0]], int(QA.arg("frames", "8")))
			said = "%d ms" % (Time.get_ticks_msec() - t0)
			var n := 0
			var rock: Variant = load("res://scripts/cliffs.gd")          # not by its name, so that this file also runs on v1.339
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--look=") and not rock.mats.is_empty():
					n += 1
					for isle in rock.mats:
						rock.look_solid(rock.mats[isle], isle)
					for one in a.trim_prefix("--look=").split(","):
						var b: PackedStringArray = one.split(":")
						for mat in rock.mats.values():
							mat.set_shader_parameter(b[0], float(b[1]) if b.size() == 2 else Vector3(float(b[1]), float(b[2]), float(b[3])))
					await QA.snap(m, "%s/%s_%d.jpg" % [out, v[0], n], int(QA.arg("frames", "8")))
			if n > 0:
				for isle in rock.mats:
					rock.look_solid(rock.mats[isle], isle)
		print("QA view %s: %s; %d draw calls, %.3f million triangles, %d objects" % [v[0], said, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])
	print("QA view memory: %d MB of the program's own, on the card %d MB of pictures and %d MB of shapes" % [OS.get_static_memory_usage() / 1048576,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576])
	print("QA cliffs: done")
	m.get_tree().quit()


## How many seconds of the processor this game has used so far, all its threads together (0 where the system does not say).
func _work() -> float:
	var f := FileAccess.open("/proc/self/stat", FileAccess.READ)
	if f == null:
		return 0.0
	var b := f.get_line().get_slice(") ", 1).split(" ")
	return (float(b[11]) + float(b[12])) / 100.0
