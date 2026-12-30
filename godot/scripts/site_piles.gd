class_name SitePiles
extends Node3D
## O11 (28 Dec 2026): what has been carried to a building site lies there to be seen until it is built in: stone, timber, tiles and lime in small stacks before the front wall of a house going up or being
## made bigger, and where the carriers put them down at a quay, pier, breakwall or terrace. Drawing only: BuildLive has the crates. The stacks are the building kit's own (F4). Numbers: data/real_carry.json
## live_build.piles.

var field: PlotField
var shown := {}                        # site -> [what it was drawn for, its node]
var _wait := 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = float(BuildLive.cfg().get("piles", {}).get("look_s", 0.5))
	look()


## Every site as it is now: only one whose heap has changed is drawn again.
func look() -> void:
	var C: Dictionary = BuildLive.cfg().get("piles", {})
	var now := {}
	if BuildLive.on() and field.show_houses:
		for key in BuildLive.orders:
			var o: Dictionary = BuildLive.orders[key]
			if o.kind == "found":                                   # (a new town by land has heaps of its own)
				continue
			var T: Dictionary = LiveFish.towns.get(int(o.town), {})
			var n := {}
			for b in T.get("places", {}).get(key, []):
				n[LiveFish.food_of(b)] = int(n.get(LiveFish.food_of(b), 0)) + int(b[0])
			if not n.is_empty():
				now[key] = [o, n]
	for key in shown.keys():
		if not now.has(key):
			(shown[key][1] as Node).queue_free()
			shown.erase(key)
	for key in now:
		var sig := hash([now[key][1], now[key][0].at])
		if shown.has(key):
			if shown[key][0] == sig:
				continue
			(shown[key][1] as Node).queue_free()
		shown[key] = [sig, _draw(now[key][0], now[key][1], C)]


func _draw(o: Dictionary, n: Dictionary, C: Dictionary) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var stacks := []                                          # one for each `each` crates of a good, the first of every good before the second of any
	var yard: Array = o.get("yard", [])                         # HARB1: a roped yard has room for more
	for row in (int(C.most) if yard.is_empty() else 8):
		for g in C.kinds:
			if int(n.get(g, 0)) > row * int(C.each):
				stacks.append(g)
	var spots := _spots(o, C)
	for i in mini(stacks.size(), spots.size()):
		var at: Vector2 = spots[i][0]
		PropKit.add(root, "site_props", Vector3(at.x, field._ground_y(at) if PlotField.hill else 0.0, at.y), float(spots[i][1]), str(C.kinds[stacks[i]]))
	return root


## Where the stacks go: [spot, turned by], the best first.
func _spots(o: Dictionary, C: Dictionary) -> Array:
	var out := []
	if not (o.get("yard", []) as Array).is_empty():
		return WorksYard.stacks(o.yard)
	for h in field.plots.houses:                              # a house: left and right of its door, against the front wall
		if str(o.id) == "" or str(h.get("kind", "")) == "annex" or field.house_id(h) != str(o.id):
			continue
		var w := field._wall(h, 0)
		for u in C.beside_door_m:
			for side in [1.0, -1.0]:
				if float(u) <= float(w.len) * 0.5 - 0.3:
					out.append([(h.m as Vector2) + (w.dir as Vector2) * float(u) * side + (w.out as Vector2) * float(C.off_wall_m), rad_to_deg(atan2(-(w.dir as Vector2).y, (w.dir as Vector2).x))])
		return out
	for i in 6:                                               # no house: round the spot where the carriers put it down
		var a := TAU * i / 6.0
		out.append([(o.at as Vector2) + Vector2(cos(a), sin(a)) * float(C.round_m), rad_to_deg(-a)])
	return out
