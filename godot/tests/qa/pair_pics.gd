extends RefCounted
## PAIR1: pictures of people who set out together, in a saved town. In a window (PC renderer):
##   ... -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/pair_pics.gd --out=DIR --set=late
## A shot: name;who;clock;yaw;pitch;dist;hour. who: a carrier's name ("p2:zone:4:7/1"), "boat:<a part of the boat's key>" (its man on foot) or "at:x:z". clock: seconds of the day. yaw counts from the way he walks (0 = from behind). hour: the sun's.
const SETS := {"late": [
	"morning;boat:1:5:0;700;20;-22;7;10", "morning2;boat:1:5:0;690;150;-22;7;10", "evening;p1:zone:2:1;534;0;-26;8;11",
	"shoppers;p2:zone:4:7/1;240;25;-22;8;11", "porters;porter:8;150;25;-22;8;11", "corner;at:72:-56;300;40;-30;14;11"]}
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f: PlotField = m.field
	var tree: SceneTree = m.get_tree()
	for i in 10:
		await tree.process_frame
	Play.ready(); Play.cfg["autosave"] = false
	DirAccess.make_dir_recursive_absolute(QA.arg("out"))
	for shot in SETS[QA.arg("set", "late")]:
		var a: PackedStringArray = shot.split(";")
		QA.prep(m, float(a[6]))
		m.get_viewport().disable_3d = true
		MoversView.on = true
		Growth.speed = "slow"
		Coin.clock = float(a[2]) - 4.0
		var at := Vector3.ZERO
		var dir := Vector2(0, 1)
		while Coin.clock < float(a[2]) and Coin.clock > float(a[2]) - 5.0:
			await tree.process_frame
			var was := at
			if a[1].begins_with("at:"):
				at = Vector3(float(a[1].get_slice(":", 1)), 0, float(a[1].get_slice(":", 2)))
				at.y = PlotField.height(at.x, at.z)
			elif a[1].begins_with("boat:"):
				for b: Node3D in f.boats_node.get_children():
					if b.has_meta("haul") and BoatWays.key_of(b).contains(a[1].trim_prefix("boat:")) and (b.get_meta("haul") as BeachHaulShow)._who.has("man"):
						at = (b.get_meta("haul") as BeachHaulShow)._who.man.position
			else:
				for c in f.live_view.carriers:
					if str(c.carrier) == a[1]:
						at = c.at
			var d := Vector2(at.x - was.x, at.z - was.z)
			if d.length() > 0.005 and d.length() < 2.0:
				dir = dir.lerp(d.normalized(), 0.2)
			QA.look(m, at + Vector3(0, 0.9, 0), rad_to_deg(atan2(-dir.x, -dir.y)) + float(a[3]), float(a[4]), float(a[5]))
		Growth.speed = "paused"
		print("PAIRPIC %s: %s at %s, clock %.1f" % [a[0], a[1], at, Coin.clock])
		m.get_viewport().disable_3d = false
		await QA.snap(m, "%s/%s.png" % [QA.arg("out"), a[0]])
	tree.quit()
