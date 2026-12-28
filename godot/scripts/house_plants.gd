class_name HousePlants
## Plants on a kit house (v1.45): flowered window boxes in place of the plain ones, pots on
## sills, boxes and pots on balconies, pots by doors, pots hung on the wall. Rules and amounts:
## data/plants.json. Pieces: the plants pack (data/kit_plants.json), put in by PropKit.
## Everything goes in the group "house_plants"; the plain pieces it stands in for go in
## "house_plain", so the switch only shows one group or the other.

static var cfg := {}
static var on := true


static func ready() -> void:
	if not cfg.is_empty():
		return
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/plants.json"))
	on = bool(cfg.on) and not OS.get_cmdline_user_args().has("--noplants")


## Show the plants (and hide the plain boxes), or the other way round.
static func show_all(tree: SceneTree) -> void:
	for n in tree.get_nodes_in_group("house_plants"):
		(n as Node3D).visible = on
	for n in tree.get_nodes_in_group("house_plain"):
		(n as Node3D).visible = not on


static func _put(parent: Node3D, kind: String, id: String, variant: String, at: Vector3, colours: Dictionary, yaw_deg := 0.0, scale := 1.0) -> Node3D:
	var n := PropKit.add(parent, id, at, yaw_deg, variant, colours, scale)
	if n == null:
		return null
	n.add_to_group("house_plants")
	n.visible = on
	var far: float = cfg.range_m[kind]
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if mi.layers == SunReach.SHEET:                      # V4: a shadow's twin: nobody may see it, and these throw no shadow
			mi.visible = false
			continue
		Quality.reach(mi, &"small", far)                      # GS1
		(mi as MeshInstance3D).visibility_range_end_margin = float(cfg.range_margin_m)
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## The colours one house paints its flowers and glazed pots.
static func colours(seed: int) -> Dictionary:
	ready()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7919 + 3
	var pick := func(list: Array) -> Color:
		var c: Array = list[rng.randi() % list.size()]
		return Color(c[0], c[1], c[2])
	var out := {}
	out["FlowerRed"] = pick.call(cfg.flowers)
	out["FlowerPink"] = pick.call(cfg.flowers)
	for slot in ["PotBlue", "PotYellow", "PotGreen", "PotWhite"]:
		out[slot] = pick.call(cfg.pots)
	return out


## Hide a plain kit piece (a window box, old balcony pots) that a plant piece replaces.
static func _retire(wall: Node3D, meshes: Array, near: Vector3, reach: Vector3) -> void:
	for c in wall.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh in meshes:
			var d: Vector3 = (c as Node3D).position - near
			if absf(d.x) <= reach.x and absf(d.y) <= reach.y:
				c.add_to_group("house_plain")
				(c as Node3D).visible = not on


## H3: which row of `wealth` a house uses: a poor bare stone house has a row of its own, with fewer plants.
static func band(wealth: String, bare: bool) -> String:
	return "poor_level1" if bare and wealth == "poor" and cfg.wealth.has("poor_level1") else wealth


static func dress(info: Dictionary, spec: Dictionary) -> void:
	ready()
	PropKit.ready()
	if not PropKit.pieces.has("windowbox_flowers"):
		return
	var wealth: String = band(str(spec.get("wealth", "middle")), spec.has("bare_tint"))
	var W: Dictionary = cfg.wealth[wealth]
	var floors: int = spec.floors
	var gh: float = Kit.dim("ground_h")
	var uh: float = Kit.dim("upper_h")
	var seed := int(spec.get("seed", 1))
	var cols := colours(seed)
	var pot_slots: Dictionary = spec.get("pot_slots", {})   # V2: the town's clay colour on the terracotta
	cols.merge(pot_slots, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 4649 + 11
	var plain_boxes := [Kit.mesh("windowbox", "Box760"), Kit.mesh("windowbox", "Box1000")]
	var old_pots := [Kit.mesh("pots", "PotS"), Kit.mesh("pots", "PotM")]
	var box_style: String = ["Geranium", "Trailing", "Mixed", "Herbs"][rng.randi() % 4]     # one habit per house, mostly
	var rail_style: String = ["Trailing", "Geranium", "Mixed"][rng.randi() % 3]
	for w in info.walls:
		if w.faces == "party":
			continue
		var wn: Node3D = w.node
		var s: float = w.stretch
		var bays: Array = w.bays
		for bay in bays:
			var mm := int(round(float(bay.nominal) * 1000.0))
			for f in floors:
				var kind: String = bay.ground if f == 0 else bay.upper[f - 1]
				var v := 0.0 if f == 0 else gh + uh * (f - 1)
				if kind == "window":
					var id := "window_%d_%s" % [mm, "ground" if f == 0 else "upper"]
					var att: Dictionary = Kit.pieces.get(id, {}).get("attach", {})
					if not att.has("window_box"):
						continue
					var a: Array = att.window_box.at
					var size := "Box760" if mm < 2000 else "Box1000"
					var at := Vector3(float(bay.u) + float(a[0]) * s, v + float(a[1]), 0.0)
					var had: bool = bay.get("box%d" % f, false)
					if had or (f > 0 and rng.randf() < float(W.box_extra)):
						if not had or rng.randf() < float(W.box_flowers):
							var style: String = box_style if rng.randf() < 0.7 else ["Geranium", "Trailing", "Mixed", "Herbs"][rng.randi() % 4]
							_put(wn, "box", "windowbox_flowers", "%s_%s" % [size, style], at, cols)
							_retire(wn, plain_boxes, at, Vector3(0.1, 0.1, 0))
					elif bay.get("shut%d" % f, "") == "OO" and rng.randf() < float(W.sill):
						_put(wn, "sill", "sill_pots", "%s_%s" % ["Sill760" if mm < 2000 else "Sill1000", "A" if rng.randf() < 0.5 else "B"], at, cols)
				elif kind == "balcony":
					var bw := "1720" if mm < 2000 else "2200"
					var at := Vector3(float(bay.u), v, 0.0)
					if rng.randf() < float(W.rail):
						var style: String = rail_style if rng.randf() < 0.7 else ["Trailing", "Geranium", "Mixed"][rng.randi() % 3]
						_put(wn, "rail", "balcony_rail_boxes", "Rail%s_%s" % [bw, style], at, cols)
					if rng.randf() < float(W.balcony):
						_put(wn, "balcony", "balcony_pots", "Floor%s_%s" % [bw, "A" if rng.randf() < 0.5 else "B"], at, cols)
						_retire(wn, old_pots, at + Vector3(0, 0.1, 0), Vector3(float(bay.w) * 0.5, 0.4, 0))
				elif f == 0 and kind in ["door", "archdoor", "shop", "boat"] and w.get("ground_pots", true):
					doorstep(wn, bay, wealth, seed, pot_slots)
		# pots hung on the wall between two ground-floor bays, clear of doors (lamps hang there)
		for k in range(1, bays.size()):
			var l: Dictionary = bays[k - 1]
			var r: Dictionary = bays[k]
			if l.ground in ["door", "archdoor", "shop", "boat"] or r.ground in ["door", "archdoor", "shop", "boat"]:
				continue
			if (l.ground != "plain" and float(l.nominal) < 2.0) or (r.ground != "plain" and float(r.nominal) < 2.0):
				continue
			if rng.randf() < float(W.wall_pot):
				var u: float = float(r.u) - float(r.w) * 0.5
				_put(wn, "wall_pot", "wall_pot", ["Geranium", "Petunia", "Ivy"][rng.randi() % 3], Vector3(u, rng.randf_range(1.3, 1.9), 0.0), cols)


## Pots either side of a door. Called from dress() on flat ground, and by the hillside drawing
## for a door that is level with its lane. Once only per door.
static func doorstep(wall: Node3D, bay: Dictionary, wealth: String, seed: int, pot_slots := {}) -> void:
	ready()
	var key := "doorstep%d" % int(bay.i)
	if wall.has_meta(key):
		return
	wall.set_meta(key, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, int(bay.i), "doorstep"])
	if rng.randf() >= float(cfg.wealth[wealth].doorstep):
		return
	var mm := int(round(float(bay.nominal) * 1000.0))
	var wide: bool = bay.ground in ["shop", "boat"] or (bay.ground == "archdoor" and mm >= 2000)
	var sets: Array = cfg.doorstep_sets[wealth]
	var dcols := colours(seed)
	dcols.merge(pot_slots, true)
	var pots := _put(wall, "doorstep", "doorstep_pots", "%s_%s" % ["Wide" if wide else "Narrow", sets[rng.randi() % sets.size()]], Vector3(float(bay.u), 0.0, 0.0), dcols)
	if pots != null:
		wall.set_meta(key + "pots", pots)


## X2: the door has steps in front of it now: the pots beside it go.
static func no_doorstep(wall: Node3D, bay: Dictionary) -> void:
	var key := "doorstep%d" % int(bay.i)
	if wall.has_meta(key + "pots"):
		(wall.get_meta(key + "pots") as Node3D).queue_free()
		wall.remove_meta(key + "pots")
	if wall.has_meta(key):
		wall.remove_meta(key)

