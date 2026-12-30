extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## FOG1: what the cover over the unknown sea costs, with the switch on and off in turns in ONE run, only the home island known.
##   ... -- --play --plotdraw --askplots [--qasave=<slot>] --qa=res://tests/qa/fog_speed.gd [--rounds=4] [--frames=60]
const VIEWS := [
	["the usual view over the town", Vector3(20, 4, -60), 200.0, -34.0, 170.0],
	["over the harbour, sea behind", Vector3(110, 2, -54), 262.0, -24.0, 190.0],
	["low, out to sea", Vector3(150, 2, -54), 262.0, -8.0, 110.0],
	["the whole island from high", Vector3(0, 0, 0), 330.0, -42.0, 720.0],
]

func run(m) -> void:
	Chart.reset(str(Island.isles[0].name))
	UnknownSea.reset()
	QA.prep(m, 10.5)
	var vp: RID = m.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for i in 30:
		await m.get_tree().process_frame
	var rounds := int(QA.arg("rounds", "4"))
	var n := int(QA.arg("frames", "60"))
	for v in VIEWS:
		QA.look(m, v[1], v[2], v[3], v[4])
		var got := {true: [], false: []}
		var cpu := {true: [], false: []}
		for r in rounds * 2:
			var yes: bool = (r % 4) in [0, 3]                    # (on off off on: a slow drift falls on both alike)
			StoneRun.set_on("fog", yes)
			m._stone_switched("fog")
			for i in maxi(6, n / 4):
				await m.get_tree().process_frame
			var g := 0.0
			var c := 0.0
			for i in n:
				await m.get_tree().process_frame
				g += RenderingServer.viewport_get_measured_render_time_gpu(vp) / n
				c += (RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()) / n
			got[yes].append(g)
			cpu[yes].append(c)
		print("FOG speed, %s: card %.2f ms with the cover, %.2f without (rounds %s | %s); processor's part %.2f and %.2f; draw calls %d" % [v[0], _mid(got[true]), _mid(got[false]), _row(got[true]), _row(got[false]), _mid(cpu[true]), _mid(cpu[false]), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	StoneRun.set_on("fog", true)
	print("FOG speed: done")
	m.get_tree().quit()


func _mid(a: Array) -> float:
	var b := a.duplicate()
	b.sort()
	return (b[(b.size() - 1) / 2] + b[b.size() / 2]) * 0.5


func _row(a: Array) -> String:
	return " ".join(a.map(func(x): return "%.2f" % x))
