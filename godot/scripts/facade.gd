class_name Facade
extends RefCounted
## Façade composer for the building kit. Given a wall run it chooses bays and returns the
## pieces to place; it never builds anything itself (Kit.place_all does that).
## Rules live in data/kit.json under "rules".


## One bay with everything that goes with it: its surround for the wealth level, shutter
## leaves (shut: one letter per leaf, O open, C closed, - none), window box, plinth.
## u = centre of the bay along the wall, v = its base height, sx = its stretch.
static func expand_bay(id: String, u: float, v: float, sx: float, opts: Dictionary = {}) -> Array:
	Kit.ready()
	var out := []
	var p: Dictionary = Kit.pieces[id]
	var wealth: String = opts.get("wealth", "middle")
	var nodes: Array = p.get("base", []).duplicate()
	var surround: String = opts.get("surround", wealth)
	if p.has("wealth") and surround != "none":
		nodes.append_array(p.wealth.get(surround, []))
	if opts.get("plinth", true) and p.get("options", {}).has("plinth"):
		nodes.append(p.options.plinth)
	for n in nodes:
		out.append({"piece": id, "node": n, "u": u, "v": v, "sx": sx})
	var att: Dictionary = p.get("attach", {})
	var shut: String = opts.get("shut", "OO")
	if att.has("shutter"):
		var a: Dictionary = att.shutter
		var sp: Dictionary = Kit.pieces[a.piece]
		var suffix: String = sp.suffix.get(opts.get("shutter_style", wealth), "")
		for i in 2:
			var st := shut[i]
			if st == "-":
				continue
			var node := "Shut%s_%s%s" % ["LR"[i], "Open" if st == "O" else "Closed", suffix]
			out.append({"piece": a.piece, "node": node, "u": u + float(a.at[0]) * sx, "v": v + float(a.at[1]), "sx": sx})
	if opts.get("box", false) and att.has("window_box"):
		var b: Dictionary = att.window_box
		out.append({"piece": b.piece, "node": b.node, "u": u + float(b.at[0]) * sx, "v": v + float(b.at[1]), "sx": 1.0})
	return out
