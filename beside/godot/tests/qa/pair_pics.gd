extends RefCounted
## PAIR1: pictures of people who set out together, in a saved town. In a window (PC renderer):
##   ... -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/pair_pics.gd --out=DIR --set=late
## A shot: name;who;clock;metres off;the sun's hour. who: a carrier's name, or "boat:<part of the boat's key>" (its man on foot). clock: seconds of the day; the picture is taken there, or 5 seconds after he is out.
const SETS := {"late": [
	"fuel;p1:zone:2:3#fuel;75;8;10", "porters;porter:8;115;8;10", "stone;p1:zone:1:2#stone;185;8;10", "family;p2:zone:4:1/0;225;8;11", "shoppers;p2:zone:4:7/1;240;8;11",
	"evening;p1:zone:2:1;534;7;17.5", "morning;boat:1:5:0;694;7;8"]}
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f: PlotField = m.field
	var tree: SceneTree = m.get_tree()
	for i in 10:
		await tree.process_frame
	Play.ready(); Play.cfg["autosave"] = false
	DirAccess.make_dir_recursive_absolute(QA.arg("out"))
	var roofs = load("res://scripts/one_day_roofs.gd").new(f)
	MoversView.on = true
	f.live_view.cfg["off_every"] = 1                           # (everybody, wherever the camera looks)
	f.movers._off_m = 1e9
	for shot in SETS[QA.arg("set", "late")]:
		var a: PackedStringArray = shot.split(";")
		QA.prep(m, float(a[4]))
		m.get_viewport().disable_3d = true
		Growth.speed = "slow"
		Coin.clock = float(a[2]) - 5.0
		var at = null
		var way: Array[Vector3] = []
		var seen := 0
		for i in 2400:                                           # (two minutes at the most)
			await tree.process_frame
			at = null
			if a[1].begins_with("boat:"):
				for b: Node3D in f.boats_node.get_children():
					if b.has_meta("haul") and BoatWays.key_of(b).contains(a[1].trim_prefix("boat:")) and (b.get_meta("haul") as BeachHaulShow)._who.has("man"):
						at = (b.get_meta("haul") as BeachHaulShow)._who.man.position
			else:
				for t in f.live_view._rides:                       # (everybody on the way, whether the camera sees him or not)
					for R in f.live_view._rides[t].values():
						if R.has("ld") and str(R.ld.get("carrier", "")) == a[1] and f.live_hour() > float(R.left) and f.live_hour() < float(R.arrive):
							var w: Dictionary = f.live_view._rides_at(R, f.live_hour())
							at = Vector3(w.at.x, float(w.w.y) if w.has("w") else PlotField.height(w.at.x, w.at.y), w.at.y)
			if at == null:
				continue
			seen += 1
			if way.is_empty() or way[-1].distance_to(at) > 0.4:
				way.append(at)
			QA.look(m, at, 0.0, -50.0, 12.0)
			if seen > 100 and Coin.clock >= float(a[2]):
				break
		Growth.speed = "paused"
		if at == null:
			print("PAIRPIC %s: %s is not out" % [a[0], a[1]])
			continue
		var d: Vector3 = way[-1] - way[maxi(0, way.size() - 6)]
		var v: Array = roofs.best(at + Vector3(0, 0.9, 0), atan2(-d.x, -d.z) + 0.5, deg_to_rad(-30.0), float(a[3]))
		QA.look(m, at + Vector3(0, 0.9, 0), rad_to_deg(v[1]), rad_to_deg(v[2]), v[3])
		print("PAIRPIC %s: %s at %s, clock %.1f, view %s" % [a[0], a[1], at, Coin.clock, str(v)])
		if QA.has("dry"):
			continue
		m.get_viewport().disable_3d = false
		await QA.snap(m, "%s/%s.png" % [QA.arg("out"), a[0]])
	tree.quit()
