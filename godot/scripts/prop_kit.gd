class_name PropKit
extends RefCounted
## The prop kit: reads data/kit_props.json (plus kit_market, kit_goods, kit_plants, kit_textured, kit_dockhouse, kit_dock and kit_boats) and puts the Blender-made props (tools/kit/props/)
## into the scene. Every copy of a prop shares the meshes of its .glb; materials are shared per
## slot name (Wood, Stone, HullPaint, ...) and can be recoloured per copy.

static var data := {}
static var pieces := {}       # prop id -> its entry in kit_props.json (with "group" added)
static var _scenes := {}      # prop id -> PackedScene
static var _mats := {}        # slot + colour -> material
static var textured := {}     # slots that carry their own image textures (kit_textured.json): keep them
const PLANTS := preload("res://kit/props/plants/plants.tres")
const PLANT_SLOTS := {"FlowerRed": &"red", "FlowerPink": &"pink", "Terracotta": &"clay", "TerracottaAged": &"aged", "PotBlue": &"blue", "PotGreen": &"green", "PotYellow": &"yellow", "PotWhite": &"white"}
static var lamp_glow: Array[StandardMaterial3D] = []   # brightened at dusk by main.gd
static var hull_profile := PackedFloat32Array()        # the gozzo's half-width along its length, at the waterline
const PROFILE_STEP := 0.25
const PROFILE_N := 29         # samples from -3.5 m to +3.5 m along the boat

const ROUGH := {"Water": 0.08, "Iron": 0.5, "Marble": 0.35, "Glass": 0.1, "GlassGreen": 0.12, "GlassBlue": 0.12, "Brass": 0.4, "HullPaint": 0.55, "HullTrim": 0.55}
# Scene colours where the Blender preview colour sits badly in this scene's light.
const TINT := {
	"Stone": Color(0.66, 0.63, 0.58), "Wood": Color(0.50, 0.37, 0.25), "Rope": Color(0.70, 0.60, 0.43),
	"Cloth": Color(0.74, 0.66, 0.50), "Wicker": Color(0.66, 0.50, 0.30), "Terracotta": Color(0.76, 0.42, 0.27),
	"Plant": Color(0.27, 0.45, 0.20), "Iron": Color(0.10, 0.10, 0.11), "Bark": Color(0.33, 0.26, 0.19),
}


static func ready() -> void:
	if not data.is_empty():
		return
	var f := FileAccess.open("res://data/kit_props.json", FileAccess.READ)
	data = JSON.parse_string(f.get_as_text())
	for slot in data.get("textured_slots", []):          # v1.305: the sack, fish crate and trough carry picture textures
		textured[slot] = true
	# The later packs keep their own lists (v1.35): the market pack and the goods props.
	# The plants pack and the textured props (v1.38) are on display in the prop row only.
	for extra in ["res://data/kit_market.json", "res://data/kit_goods.json", "res://data/kit_plants.json", "res://data/kit_textured.json", "res://data/kit_dockhouse.json", "res://data/kit_dock.json", "res://data/kit_boats.json", "res://data/kit_buildings.json", "res://data/kit_buildings2.json", "res://data/kit_buildings3.json", "res://data/kit_buildings4.json", "res://data/kit_buildings5.json", "res://data/kit_buildings6.json", "res://data/kit_buildings7.json", "res://data/kit_buildings8.json", "res://data/kit_buildings9.json", "res://data/kit_buildings10.json", "res://data/kit_buildings11.json", "res://data/kit_camp.json", "res://data/kit_cottages.json", "res://data/kit_shrines.json", "res://data/kit_press.json", "res://data/kit_furniture.json"]:
		if not FileAccess.file_exists(extra):
			continue
		var more: Dictionary = JSON.parse_string(FileAccess.open(extra, FileAccess.READ).get_as_text())
		for g in more.groups:
			data.groups[g] = {}
			for id in more.groups[g]:
				if not String(id).ends_with("_far"):         # hand-made far versions are not used: Godot makes its own
					data.groups[g][id] = more.groups[g][id]
		if more.has("placing"):
			data["placing_plants" if extra.ends_with("kit_plants.json") else "placing"] = more.placing
		for slot in more.get("textured_slots", []):
			textured[slot] = true
	data["surfaces"] = JSON.parse_string(FileAccess.get_file_as_string("res://data/prop_surfaces.json"))
	for g in data.groups:
		for id in data.groups[g]:
			var p: Dictionary = data.groups[g][id]
			p["group"] = g
			pieces[id] = p


static func ids(group: String) -> Array:
	ready()
	return data.groups[group].keys()


static func variants(id: String) -> Array:
	ready()
	return pieces[id].get("variants", {}).keys()


## Width, depth and height in metres of a prop (or of one of its variants).
static func size(id: String, variant := "") -> Vector3:
	ready()
	var s: Dictionary = pieces[id].size_m
	if variant != "" and pieces[id].get("variants", {}).has(variant):
		s = pieces[id].variants[variant].size_m
	return Vector3(s.w, s.h, s.d) * BoatSizes.scale(id)


## Put a prop in the scene. variant: which child to show ("Fill2", "Open", "Afloat", ...; the
## first one if left empty). colours: slot name -> Color, to repaint this copy.
static func add(parent: Node3D, id: String, at: Vector3, yaw_deg := 0.0, variant := "", colours := {}, scale := 1.0) -> Node3D:
	ready()
	if not pieces.has(id):
		push_warning("PropKit: no prop '%s'" % id)
		return null
	if not _scenes.has(id):
		_scenes[id] = load("res://" + pieces[id].file)
	var big := BigBoats.has(id)                               # T1: the new tartana or leudo in place of the old model
	var sail := SailGozzo.has(id)                             # T4: the new sailing gozzo, on the same hull
	var post := id == "bollard_stone" and BoatRamp.on()        # Y6: the new bollard
	var newer := big or sail or (id == "gozzo" and GozzoNew.on())    # H1: the new gozzo
	var half := id == "boat_frame" and variant == "Tartana" and BigBoats.half_ready()   # T1: the half-built tartana at the boatyard, of the same shape
	newer = newer or half or post
	var inst: Node3D = BoatRamp.bollard(variant, at) if post else BigBoats.make_half() if half else BigBoats.make(id, variant, colours) if big else SailGozzo.make(variant, colours) if sail else (GozzoNew.make(variant, colours) if newer else _scenes[id].instantiate())
	var vs := variants(id)
	if vs.size() > 0 and not newer:
		if variant == "" or not (variant in vs):
			variant = vs[0]
		for c in inst.get_children():
			if String(c.name) in vs and String(c.name) != variant:
				inst.remove_child(c)
				c.free()
	_id = id
	_paint(inst, colours)
	inst.position = at
	inst.rotation_degrees.y = yaw_deg
	inst.scale = Vector3.ONE * scale * (1.0 if big else BoatSizes.scale(id))   # (the new ones are made at their true size) B1: a shrunk boat model (boats.json sizes) is shrunk wherever it is drawn
	inst.name = id
	parent.add_child(inst, true)
	if rough().props.has(id):                                # T1: no two blocks of stone on a deck are quite alike
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			mi.set_instance_shader_parameter("own", fposmod(at.x * 3.71 + at.z * 7.13 + at.y * 1.7, 1.0))
	SunReach.prop(inst)                                    # V4: what throws its shadow once he is high up
	return inst


## T1: the look of a quarried block of stone (data/rough_stone.json), and the material in one colour.
static var _rough := {}
static func rough() -> Dictionary:
	if _rough.is_empty():
		_rough = JSON.parse_string(FileAccess.get_file_as_string("res://data/rough_stone.json"))
	return _rough


static func _rough_mat(m: StandardMaterial3D) -> ShaderMaterial:
	var key := "rough|" + m.albedo_color.to_html()
	if not _mats.has(key):
		var R := rough()
		var w := ShaderMaterial.new()
		w.resource_name = "Stone"
		w.shader = load("res://shaders/rough_stone.gdshader")
		w.set_shader_parameter("col", m.albedo_color)
		w.set_shader_parameter("stone_c", load(R.colour))
		w.set_shader_parameter("stone_n", load(R.bumps))
		for k in ["tile", "deep", "uneven", "worn", "strong", "bright", "differ"]:
			w.set_shader_parameter(k, float(R[k]))
		_mats[key] = w
	return _mats[key]


static var _id := ""                     # the prop being painted (L2: which building's plaster)
static func _paint(node: Node, colours: Dictionary) -> void:
	for c in node.get_children():
		_paint(c, colours)
	if not (node is MeshInstance3D):
		return
	var mi: MeshInstance3D = node
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var only := mi.mesh.surface_get_material(0)
	if only != null and only.resource_name == "Plants":          # AS1: the potted plants: one material for all, the colours of the house given to each piece
		mi.set_surface_override_material(0, PLANTS)
		plant_colours(mi, colours)
		return
	var S: Dictionary = data.surfaces
	var better: bool = (S.pieces as Array).has(_id)
	for i in mi.mesh.get_surface_count():
		var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
		if src == null:
			continue
		var slot := src.resource_name
		if slot == "Plants":                                     # AS1: real leaves and fruit in a crate or a basket
			mi.set_surface_override_material(i, PLANTS)
			continue
		if better and S.slots.has(slot):                         # AS1: a picture of wood, wicker or iron in place of one plain colour
			mi.set_surface_override_material(i, _surface(slot, src, colours))
			continue
		if slot == "WaterMask":      # not for display: main.gd cuts the sea out inside the boat instead
			mi.visible = false
			continue
		var m := _mat(slot, src, colours)
		mi.set_surface_override_material(i, _rough_mat(m) if slot == "Stone" and rough().props.has(_id) else Weathering.material(_id, slot, m))


## AS1: wood, wicker or iron with a picture (data/prop_surfaces.json), shifted to a colour of its own where the copy asks for one.
static func _surface(slot: String, src: StandardMaterial3D, colours: Dictionary) -> StandardMaterial3D:
	var key := "surface|%s|%d|%s" % [slot, src.cull_mode, str(colours[slot]) if colours.has(slot) else ""]
	if _mats.has(key):
		return _mats[key]
	var L: Dictionary = data.surfaces.slots[slot]
	var m := StandardMaterial3D.new()
	m.resource_name = slot
	m.cull_mode = src.cull_mode                                  # (many of these models are open: seen from both sides, as before)
	m.albedo_texture = load(L.c)
	m.normal_enabled = true
	m.normal_texture = load(L.n)
	m.normal_scale = float(L.bumps)
	m.roughness = float(L.rough)
	m.metallic_specular = 0.35
	m.vertex_color_use_as_albedo = true                          # the baked contact shading, and each plank's own shade
	m.albedo_color = Color(L.tint[0], L.tint[1], L.tint[2])
	if colours.has(slot):
		var c: Color = colours[slot]
		m.albedo_color = Color(c.r / float(L.mean[0]), c.g / float(L.mean[1]), c.b / float(L.mean[2]))
	_mats[key] = m
	return m


## AS1: the colours of one house on a plant piece (or on a MultiMeshInstance3D of them): flowers, clay and glazed pots.
static func plant_colours(on: GeometryInstance3D, colours: Dictionary) -> void:
	for slot: String in PLANT_SLOTS:
		if colours.has(slot):
			var c := (colours[slot] as Color).srgb_to_linear()
			on.set_instance_shader_parameter(PLANT_SLOTS[slot], Vector3(c.r, c.g, c.b))


static func _mat(slot: String, src: StandardMaterial3D, colours: Dictionary) -> StandardMaterial3D:
	var col: Color = src.albedo_color
	var slate: bool = colours.has("_slate") and (colours._slate as Array).has(slot)   # M2: a slate roof in place of tiles
	if colours.has(slot):
		col = colours[slot]
	elif slate:
		col = Color(0.92, 0.95, 1.0)
	elif colours.has("_tint") and (colours._slots as Array).has(slot):   # M2: the building's own stone
		col = col * (colours._tint as Color)
	elif TINT.has(slot):
		col = TINT[slot]
	if not slate and not colours.has(slot) and not RoofTiles.cfg.is_empty() and RoofTiles.model_slots().has(slot):   # R3: clay roofs on models match the tiled roofs' colour
		col = RoofTiles.model_tint(src, col)
	var key := "%s|%s%s|%s" % [slot, col.to_html() if maxf(col.r, maxf(col.g, col.b)) <= 1.0 else str(col), "|slate" if slate else "", src.albedo_texture.resource_path if src.albedo_texture else ""]   # v1.308: two packs may use one slot name with different pictures; E2: a colour brighter than white (flour's sack) is not taken for white
	if _mats.has(key):
		return _mats[key]
	var m: StandardMaterial3D = src.duplicate()
	m.albedo_color = col
	if slate:
		m.albedo_texture = load("res://kit/props/buildings/tex/BldSlate_c.jpg")
		m.normal_texture = load("res://kit/props/buildings/tex/BldSlate_n.jpg")
	if not textured.has(slot):                    # textured slots keep their own roughness map
		m.roughness = ROUGH.get(slot, maxf(src.roughness, 0.8))
	m.metallic = 0.0
	if slot != "Net":
		m.vertex_color_use_as_albedo = true      # the baked contact shading
	if slot == "LampGlow":
		m.emission_enabled = true
		m.emission = Color(1.0, 0.75, 0.4)
		m.emission_energy_multiplier = 1.5
		lamp_glow.append(m)
	_mats[key] = m
	return m


## Half-width of the gozzo's hull at the waterline, sampled along its length, read from the
## boat's own WaterMask mesh. The water shader uses it to leave the sea out inside each boat.
static func profile() -> PackedFloat32Array:
	if hull_profile.size() > 0:
		return hull_profile
	hull_profile.resize(PROFILE_N)
	var inst: Node3D = load("res://kit/props/boat/gozzo.glb").instantiate()
	var m := inst.find_child("Afloat_watermask", true, false) as MeshInstance3D
	if m:
		var vs: PackedVector3Array = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for v in vs:
			var k := int(round(v.z / PROFILE_STEP)) + PROFILE_N / 2
			if k >= 0 and k < PROFILE_N:
				hull_profile[k] = maxf(hull_profile[k], absf(v.x))
	inst.free()
	return hull_profile
