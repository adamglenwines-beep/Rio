class_name WaysNative
extends RefCounted
## N5c (28 Dec 2026), A TRIAL: the walking map, the ways on to it and the searches over it in C++ (native/ways/, made by native/ways/build.sh into godot/bin/).
## The scripts stay as they are and do the work wherever the library is missing, is switched off (--nocpp, or `on` = false) or the ground is not the island.
## This is all that crosses over: what the ground, the terraces, the shore and the houses by the sea are (sync, only what changed), the lanes, and the answers.

const FILE := "res://bin/rio_ways.gdextension"
static var on := true
static var tried := false
static var there := false              # the library could be loaded
static var world: RefCounted           # RioWorld: what it knows of the ground and the shore
static var _knows := {}                # what that was made from


static func ready() -> bool:
	if not tried:
		tried = true
		if OS.get_cmdline_user_args().has("--nocpp"):
			on = false
		elif FileAccess.file_exists(FILE):
			there = ClassDB.class_exists("RioWalk") or GDExtensionManager.load_extension(FILE) == GDExtensionManager.LOAD_STATUS_OK
	return on and there


## Turned off or on again while the game runs (for timing the two in turns): the maps made so far are forgotten.
static func switch(yes: bool) -> void:
	ready()
	on = yes
	Households._graphs = {}
	Households._graph_order = []
	Households._lanes_only = []


## The one that answers "is it dry" for the rules, or null where nobody was asked to (tests), or somebody else does.
static func _feet() -> FootWays:
	return Households.dry.get_object() as FootWays if Households.dry.is_valid() else null


static func may() -> bool:
	if not ready() or not StoneRun.on("walk") or Island.n == 0 and not Island.ready():
		return false
	return not Households.dry.is_valid() or (_feet() != null and PlotField.land == "island" and PlotField.hill)


## Whatever changed since it was last asked is told.
static func sync() -> void:
	if world == null:
		world = ClassDB.instantiate("RioWorld")
	var F := _feet()
	if PlotField.V.is_empty():
		PlotField.valley_parts(0.0, 0.0)
	FootWays.ready()
	Piers.ready()
	Terraces.ready()
	var numbers := [FootWays.cfg, Households.cfg.effort, PlotField.hill, PlotField.land, Terraces.H, Terraces.LEAN]
	if not _knows.has("numbers") or _knows.numbers != numbers:
		_knows["numbers"] = numbers.duplicate(true)
		var C := FootWays.cfg
		var E: Dictionary = Households.cfg.effort
		world.set_numbers({"deepest": float(C.deepest), "beside": float(C.beside), "keep": float(C.walls.keep), "climb": float(E.climb), "cart_span": float(E.get("cart_span", 4.0)),
			"walk_width": float(Piers.cfg.walk_width), "head_width": float(Piers.cfg.head_width), "deck_up": float(PlotField.harbour_cfg().deck_above_water),
			"max_grade": float(F.f.plots.cfg.lane.round.max_grade) if F != null else 1.2, "cell": float(C.round.cell), "metre": float(C.round.metre), "step": float(C.round.step),
			"steep": float(C.round.steep), "beyond": float(C.round.beyond), "wade": float(C.round.wade), "most": float(C.round.most), "tries": float(C.round.tries),
			"H": Terraces.H, "LEAN": Terraces.LEAN, "hill": PlotField.hill, "island": PlotField.land == "island"})
	if not _knows.has("isles") or not is_same(_knows.isles, Island.isles):
		_knows["isles"] = Island.isles
		world.set_isles(Island.isles, {"sea_depth": float(Island.cfg.sea_depth), "terrace_step": float(PlotField.V.terrace_step), "wall_from": float(PlotField.V.wall_from)})
	var t := [Terraces.version, Terraces.turn, Terraces.some]
	if _knows.get("terraces") != t:
		_knows["terraces"] = t
		world.set_terraces(Terraces.cells if Terraces.some else {}, Terraces._box, Terraces.some)
	var l := [Levelling.turn, Levelling.pads.size(), Levelling.stands.size()]
	if _knows.get("pads") != l:
		_knows["pads"] = l
		world.set_pads(Levelling.pads, Levelling.stands)
	if F == null:
		return
	var s := [F.get_instance_id(), F._seen]
	if _knows.get("shore") != s:
		_knows["shore"] = s
		world.set_shore(F._decks, F._sides, F._lines, F._joints, F.f.quays().standing().map(func(q): return q.poly))
	var w := [F.get_instance_id(), F.solid_key]
	if _knows.get("solid") != w:
		_knows["solid"] = w
		world.set_solid(F._solid)


## The walking map of these lanes and piazzas, made over there, and what the scripts read of it put in `hh`; null = the scripts have to do it.
static func build(hh: Households, lanes: Array, piazzas: Array) -> RefCounted:
	OpenGround.ready()
	Ramps.ready()
	sync()
	var E: Dictionary = Households.cfg.effort
	var O := OpenGround.cfg
	var W: RefCounted = ClassDB.instantiate("RioWalk")
	var G: Dictionary = W.build(world, lanes, piazzas, {"climb": float(E.climb), "off_lane": float(E.off_lane), "join": float(E.join), "max_off_lane": float(E.max_off_lane),
		"cart_span": float(E.get("cart_span", 4.0)), "piazza_edge": float(E.get("piazza_edge", 3.0)), "ramp_ends": float(E.ramp_ends), "join_up": float(Ramps.cfg.open.join_up),
		"kerb_over": float(Ramps.cfg.open.kerb_over), "reach": float(O.reach), "level": float(O.level), "touch": float(O.touch), "along": float(O.along), "step": float(O.step),
		"low_join": float(O.get("low_join", 0.0)), "inset": float(O.inset), "clear": float(O.clear), "corner": float(O.corner), "beside": float(O.beside),
		"tries": float(FootWays.cfg.round.tries)}, Households.dry.is_valid())
	hh._p = G.p
	hh._y = G.y
	hh._net = G.net
	hh._pz = G.pz
	hh._inner = G.inner
	hh._tips = G.tips
	hh._nb = []                                                # (made only for whoever asks: Households.links)
	hh._grounds = []
	for g in G.grounds:
		var o := OpenGround.new()
		for k in g:
			o.set(k, g[k])
		o.doors = piazzas[hh._grounds.size()].get("doors", [])     # (KA9)
		o.by_gate = piazzas[hh._grounds.size()].get("by_gate", o.by_gate)
		hh._grounds.append(o)
	told(W)
	return W


## Who is walled in: said once, as the scripts do.
static func told(W: RefCounted) -> void:
	for at in W.shut():
		OpenGround.shut_in(at)
