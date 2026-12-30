extends RefCounted
## TOP20 (30 Dec 2026): what a drawn thing is called, in Adam's words, and what kind it is. Used by top20_count.gd; pc-tests/top20_test.gd carries the same list.
## Only names: nothing is changed.

## The start of a model file's name -> [the asset, its kind]. The first that fits counts, so the longer ones come first.
const FILES := [
	["shutter_", "Window shutters", "small parts of houses"],
	["windowbox_flowers", "Flowers in window boxes", "small parts of houses"], ["windowbox", "Window boxes (the box itself)", "small parts of houses"],
	["windowsmall_", "Small windows", "small parts of houses"], ["window_", "Windows (glass, frame, stone edge)", "small parts of houses"],
	["balcony_pots", "Pots and flowers on balconies", "small parts of houses"], ["balcony_rail_boxes", "Pots and flowers on balconies", "small parts of houses"],
	["balcony_", "Balconies", "small parts of houses"],
	["sill_pots", "Pots at doors, sills and walls", "small parts of houses"], ["doorstep_pots", "Pots at doors, sills and walls", "small parts of houses"],
	["wall_pot", "Pots at doors, sills and walls", "small parts of houses"], ["pots.", "Pots at doors, sills and walls", "small parts of houses"],
	["archdoor_", "House doors", "small parts of houses"], ["door_", "House doors", "small parts of houses"], ["boat_2400", "House doors", "small parts of houses"],
	["corner_", "Corner stones of houses", "walls of houses"], ["trim_", "Bands and trims on walls", "small parts of houses"], ["plain_", "Plain walls of houses", "walls of houses"],
	["base_", "Feet of houses (plinth, corner stones)", "walls of houses"], ["steps.", "House stairs", "small parts of houses"],
	["drainpipe", "Pipes and gutters", "small parts of houses"], ["gutter", "Pipes and gutters", "small parts of houses"],
	["walllamp", "Lamps and washing at houses", "small parts of houses"], ["washing", "Lamps and washing at houses", "small parts of houses"],
	["shrines", "Shrines", "buildings"], ["cottage_", "Cottages", "buildings"], ["site_scaffold", "Scaffolds of building sites", "buildings"], ["site_props", "Scaffolds of building sites", "buildings"],
	["market_stall", "Market stalls and their goods", "stalls and goods"], ["display_", "Market stalls and their goods", "stalls and goods"], ["stall_", "Market stalls and their goods", "stalls and goods"],
	["basket_stack", "Market stalls and their goods", "stalls and goods"], ["bread_board", "Market stalls and their goods", "stalls and goods"],
	["osteria", "Osteria", "buildings"], ["store_house", "Storehouse", "buildings"], ["mule_stable", "Stables", "buildings"], ["small_mule_stable", "Stables", "buildings"],
	["church_", "Churches", "buildings"], ["chapel", "Churches", "buildings"], ["trade_post", "Trade post", "buildings"], ["dockhouse", "Dockhouse", "buildings"],
	["cistern", "Wells and cisterns", "buildings"], ["well_", "Wells and cisterns", "buildings"], ["lime_kiln", "Lime kiln", "buildings"],
	["boatyard_", "Boatyard", "buildings"], ["boat_frame", "Boatyard", "buildings"], ["dock_", "Wooden dock", "buildings"], ["awning", "Market stalls and their goods", "stalls and goods"],
	["stone_pine", "Stone pines", "trees"], ["carob", "Carob trees", "trees"], ["fig.", "Fig trees", "trees"], ["cypress", "Cypresses", "trees"], ["oleander", "Oleanders", "trees"],
	["palm", "Palms", "trees"], ["lemon.", "Lemon trees", "trees"],
	["sea_rock_", "Rocks on the hills and in the sea", "rocks and cliffs"], ["capraia.res", "Cliff faces", "rocks and cliffs"], ["palmaria.res", "Cliff faces", "rocks and cliffs"], ["gorgona.res", "Cliff faces", "rocks and cliffs"],
	["giannutri.res", "Cliff faces", "rocks and cliffs"],
	["sail_gozzo", "Gozzi under sail and moored", "boats"], ["tartana", "Big boats", "boats"], ["leudo", "Big boats", "boats"], ["bigboats", "Big boats", "boats"],
	["net.res", "Fishing gozzi with net and crew", "boats"], ["haul", "Fishing gozzi with net and crew", "boats"], ["row_bones", "Fishing gozzi with net and crew", "boats"], ["row", "Fishing gozzi with net and crew", "boats"],
	["gozzo", "Fishing gozzi with net and crew", "boats"], ["lampara", "Fishing gozzi with net and crew", "boats"],
	["people", "People on the lanes", "people"], ["mule.res", "Mules and carts", "people"], ["mule", "Mules and carts", "people"], ["cart", "Mules and carts", "people"]]


static func file_of(me: Mesh) -> String:
	return me.resource_path.get_slice("::", 0).get_file() if me != null and me.resource_path != "" else ""


static func by_file(f: String) -> Array:
	for x in FILES:
		if f.begins_with(x[0]):
			return [x[1], x[2]]
	return []


static func shader_of(g: GeometryInstance3D, me: Mesh) -> String:
	var ma: Material = g.material_override
	if ma == null and me != null and me.get_surface_count() > 0:
		ma = me.surface_get_material(0)
	return (ma as ShaderMaterial).shader.resource_path.get_file().get_basename() if ma is ShaderMaterial and ma.shader != null else ""


static func mesh_of(g: GeometryInstance3D) -> Mesh:
	if g is MultiMeshInstance3D:
		return g.multimesh.mesh if g.multimesh != null else null
	return g.mesh if g is MeshInstance3D else null


static func name_of(g: GeometryInstance3D) -> Array:
	var nm := String(g.name)
	var p := g.get_parent()
	if nm == "ShadeTwin" and p is GeometryInstance3D:                       # (the plainer body that throws the shadow for a building)
		return name_of(p)
	var me := mesh_of(g)
	var f := file_of(me)
	if f != "":
		var a := by_file(f)
		if not a.is_empty():
			return [a[0], a[1], f]
		return ["Goods and gear in yards and on boats", "stalls and goods", f]
	var way := String(g.get_path())
	var sh := shader_of(g, me)
	var own := me.resource_name if me != null else ""
	for t in ["stone_pine", "carob", "fig", "cypress", "oleander", "palm", "lemon"]:
		if nm.begins_with(t + "_") or own.begins_with(t + "_") or own.begins_with("pine2_") and t == "stone_pine":
			return by_file(t + ("." if t in ["fig", "lemon"] else "_")) + [("leaves far off" if nm.contains("_far") or own.ends_with("Far") else "leaves") if nm.contains("leaves") or nm.contains("far") or own.contains("Leaves") else "other"]
	if way.contains("/Cliffs_"):
		return ["Bushes on the cliffs", "plants", "made in code"] if sh == "cliff_bush" else ["Loose stones on the cliffs", "rocks and cliffs", "made in code"]
	if nm.begins_with("Roof") or nm == "Chimney":
		return ["Roof tiles close by (every tile a shape)", "roofs", "made in code"] if nm == "RoofTilesNear" else ["Plain roofs and chimneys", "roofs", "made in code"]
	if nm == "ShadeSheet":
		return ["Plain walls of houses", "walls of houses", "shadow sheet"]
	if nm in ["Rig", "MooringLine"] or way.contains("/gozzo") or way.contains("Boat"):
		return ["Big boats" if way.contains("tartana") or way.contains("leudo") else "Gozzi under sail and moored" if nm == "Rig" or way.contains("Moored") else "Fishing gozzi with net and crew", "boats", nm]
	if sh == "stone_wall" or nm.begins_with("Stones") or nm.begins_with("StoneShadows"):
		var w := "Stairs" if way.contains("StepKit") else "Stones of quays and breakwalls" if way.contains("quay") or way.contains("Breakwall") else "Stones of terrace and garden walls"
		return ["House stairs", "small parts of houses", "made in code"] if w == "Stairs" else [w, "laid stones", "made in code"]
	if way.contains("PlayerWalls") or way.contains("PlayerTerraces"):
		return ["Terrace walls of the tool", "laid stones", "made in code"]
	if way.contains("HouseFeet"):
		return ["Plants at the foot of walls", "plants", "made in code"] if sh == "ground_plant" else ["Rubble at the foot of houses", "laid stones", "made in code"]
	if sh == "ground_plant" or sh == "wall_foot":
		return ["Plants at the foot of walls", "plants", "made in code"]
	if way.contains("GroundCover") or sh == "hill_plant" or way.contains("HillGrass"):
		return ["Grass and bushes on the hills", "plants", "made in code"]
	if way.contains("/Banks/"):
		return ["Rubble on earth banks", "laid stones", "made in code"]
	if nm == "Sea": return ["The sea", "sea and ground", "made in code"]
	if nm.begins_with("Boulders"): return ["Boulders", "rocks and cliffs", "made in code"]
	if sh in ["field", "terrace_face"] or nm.begins_with("Island") or nm == "Ground" or way.contains("/IslandGround"):
		return ["Cut earth faces" if way.contains("CutFaces") else "The ground", "sea and ground", "made in code"]
	if sh in ["paving", "yard_earth", "wall_mortar"] or nm in ["Paving", "Piazza", "Isle", "QuayTop", "Slip", "StoneBed"] or nm.begins_with("Isle"):
		return ["Paving of lanes, yards and piazzas", "sea and ground", "made in code"]
	if nm == "Press": return ["Oil press", "buildings", "made in code"]
	if way.contains("/Movers/"): return ["People on the lanes", "people", nm]
	if own.contains("_") and way.contains("FilledGaps"): return ["Goods and gear in yards and on boats", "stalls and goods", own]
	return ["Other small things made in code", "other", "%s %s" % [nm.left(20) if not nm.begins_with("@") else String(p.name).left(20) if not String(p.name).begins_with("@") else "", sh]]
