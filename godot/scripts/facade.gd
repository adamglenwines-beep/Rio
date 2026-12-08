class_name Facade
extends RefCounted
## Façade composer for the building kit. Given a wall run it chooses the bays and returns the
## pieces to place; it never builds anything itself (Kit.place_all does that).
## The rules it follows are data: data/kit.json, under "rules".
##
## A wall run is a Dictionary:
##   length   corner to corner, metres            floors   storeys including the ground floor
##   faces    piazza / lane / harbour / side / back / party (what the wall looks onto)
##   wealth   poor / middle / rich                seed     makes every choice repeatable
##   shop     true if shops are allowed here      leg0, leg1  wall taken up by the corner pieces
##   string, plinth   house-wide choices (bool)   cornice  poor / middle / rich
##   ground   optional fixed ground floor, one kind per bay: window door archdoor shop boat plain
##   balcony  optional fixed balconies: {floor: [bay, ...]}
##   door     optional: false = no door wanted, true = wanted even on a quiet wall
## compose() returns {"placements": [...], "bays": [...], "mix": [...], "stretch": s}.

const NARROW := 1.8
const NORMAL := 2.4


## Which bays fill a length exactly: widths in order along the wall, and the one stretch
## factor they all share. Prefers 2.4 m bays; narrow ones go to the ends or the middle.
static func fit(length: float, rng: RandomNumberGenerator = null) -> Dictionary:
	Kit.ready()
	var rs: Dictionary = Kit.rules.get("stretch", {})
	var lim: float = float(rs.get("max", 0.07)) + float(rs.get("slack", 0.01))
	var pen: float = rs.get("narrow_penalty", 0.06)
	var best := {}
	var best_score := 1e9
	for a in range(0, int(length / (NORMAL * 0.9)) + 2):
		for b in range(0, int(length / (NARROW * 0.9)) + 2):
			if a + b == 0:
				continue
			var total := NORMAL * a + NARROW * b
			var s := length / total
			var score := absf(s - 1.0) + pen * b
			if absf(s - 1.0) > lim:
				score += 10.0 + absf(s - 1.0) * 10.0     # outside the rule: only if nothing else fits
			if score < best_score:
				best_score = score
				best = {"a": a, "b": b, "stretch": s}
	var mix := []
	var a: int = best.a
	var b: int = best.b
	for i in a:
		mix.append(NORMAL)
	if b == 1:
		if a % 2 == 0:
			mix.insert(a / 2, NARROW)                    # in the middle: keeps the front symmetrical
		elif rng != null and rng.randf() < 0.5:
			mix.insert(0, NARROW)                        # a side position (stairs)
		else:
			mix.append(NARROW)
	else:
		var left := b
		var k := 0
		while left > 0:                                  # ends first, then inwards, in pairs
			if left >= 2:
				mix.insert(k, NARROW)
				mix.insert(mix.size() - k, NARROW)
				left -= 2
				k += 1
			else:
				mix.insert(mix.size() / 2, NARROW)
				left -= 1
	return {"mix": mix, "stretch": best.stretch, "ok": best_score < 10.0}


static func _pick(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for k in weights:
		total += float(weights[k])
	var r := rng.randf() * total
	for k in weights:
		r -= float(weights[k])
		if r <= 0.0:
			return k
	return weights.keys()[0]


static func _piece(kind: String, w: float, level: String) -> String:
	var id := "%s_%d_%s" % [kind, int(round(w * 1000.0)), level]
	if not Kit.pieces.has(id):
		id = "window_%d_%s" % [int(round(w * 1000.0)), level]     # e.g. no narrow shop: a window instead
	return id


static func compose(run: Dictionary) -> Dictionary:
	Kit.ready()
	var R: Dictionary = Kit.rules
	var rng := RandomNumberGenerator.new()
	rng.seed = int(run.get("seed", 1))
	var gh: float = Kit.dim("ground_h")
	var uh: float = Kit.dim("upper_h")
	var floors: int = run.get("floors", 3)
	var wealth: String = run.get("wealth", "middle")
	var faces: String = run.get("faces", "lane")
	var F: Dictionary = R.faces.get(faces, R.faces.lane)
	var leg0: float = run.get("leg0", 0.0)
	var leg1: float = run.get("leg1", 0.0)
	var fitted := fit(float(run.length) - leg0 - leg1, rng)
	var mix: Array = fitted.mix
	var s: float = fitted.stretch
	var n := mix.size()

	# where each bay sits
	var bays := []
	var u := leg0
	for i in n:
		var w: float = mix[i] * s
		bays.append({"i": i, "u": u + w * 0.5, "w": w, "nominal": mix[i], "ground": "plain", "column": true, "upper": []})
		u += w

	# ---- which columns have windows at all (quiet walls have blind columns; they stay blind all the way up)
	for bay in bays:
		bay.column = rng.randf() < float(F.column_chance)

	# ---- ground floor
	var want_door: bool = run.get("door", F.front)
	if run.has("ground"):
		for i in n:
			bays[i].ground = run.ground[i] if i < run.ground.size() else "window"
	elif faces != "party":
		var door_i := -1
		if want_door:
			var narrow := []
			for i in n:
				if is_equal_approx(mix[i], NARROW):
					narrow.append(i)
			if narrow.size() == 1:
				door_i = narrow[0]                           # the odd narrow bay is the door-and-stair bay
			elif n % 2 == 1:
				door_i = n / 2
			else:
				door_i = n / 2 - (1 if rng.randf() < 0.5 else 0)
			bays[door_i].ground = _pick(R.ground.door_kinds[wealth], rng)
		var shops := 0
		for i in n:
			if i == door_i:
				continue
			var wide: bool = is_equal_approx(mix[i], NORMAL)
			if faces == "harbour" and wide and rng.randf() < float(R.ground.boat_chance):
				bays[i].ground = "boat"
			elif run.get("shop", false) and wide and shops < int(R.ground.shop_max):
				bays[i].ground = "shop"
				shops += 1
			elif bays[i].column and rng.randf() < float(R.ground.window_else_plain.get(faces, 0.6)):
				bays[i].ground = "window"
			else:
				bays[i].ground = "plain"

	# ---- upper floors: windows in columns, balconies by rule
	var small_top: bool = floors >= int(R.upper.small_top_from_floors)
	var fixed_balc: Dictionary = run.get("balcony", {})
	var balc := {}                                           # floor -> [bay indices]
	if run.has("balcony"):
		for k in fixed_balc:
			balc[int(k)] = fixed_balc[k]
	elif float(F.balcony) > 0.0:
		var centre := n / 2
		for i in n:
			if bays[i].ground in ["door", "archdoor"]:
				centre = i                                   # over the door, if there is one
		var prev := -1
		for f in range(1, floors):
			if small_top and f == floors - 1:
				continue
			var chance: float = float(R.upper.balcony_first_floor[wealth] if f == 1 else R.upper.balcony_other_floor[wealth]) * float(F.balcony)
			if rng.randf() < chance:
				var at := centre
				if prev >= 0 and rng.randf() < float(R.upper.balcony_stack):
					at = prev                                # balconies like to stack
				elif f > 1 and n > 1:
					at = rng.randi() % n
				if bays[at].column:
					balc[f] = [at]
					prev = at
					if n >= 4 and rng.randf() < float(R.upper.balcony_second_same_floor):
						var other := (at + 2) % n
						if bays[other].column:
							balc[f].append(other)
	for f in range(1, floors):
		for bay in bays:
			var kind := "plain"
			if bay.column or (balc.has(f) and bay.i in balc[f]):
				kind = "window"
				if small_top and f == floors - 1:
					kind = "windowsmall"
				if balc.has(f) and bay.i in balc[f]:
					kind = "balcony"
			bay.upper.append(kind)

	# ---- turn it into placements
	var pls := []
	var cornice: String = run.get("cornice", wealth)
	var SH: Dictionary = R.shutters
	for bay in bays:
		var trim := "trim_%d" % int(round(float(bay.nominal) * 1000.0))
		for f in floors:
			var level := "ground" if f == 0 else "upper"
			var v := 0.0 if f == 0 else gh + uh * (f - 1)
			var kind: String = bay.ground if f == 0 else bay.upper[f - 1]
			var id := _piece(kind, bay.nominal, level)
			var opts := {"wealth": wealth, "plinth": run.get("plinth", true)}
			# a rich pediment would run into a balcony's corbels: plainer surround under a balcony
			if wealth == "rich" and balc.has(f + 1) and bay.i in balc[f + 1]:
				opts["surround"] = "middle"
			var r := rng.randf()
			var p_open: float = SH.ground_open if f == 0 else SH.open
			var p_closed: float = SH.ground_closed if f == 0 else SH.closed
			opts["shut"] = "OO" if r < p_open else ("CC" if r < p_open + p_closed else ("OC" if rng.randf() < 0.5 else "CO"))
			var box_chance: float = float(R.window_box[wealth]) * float(F.box) if f > 0 else float(R.window_box.ground)
			opts["box"] = kind in ["window", "windowsmall"] and rng.randf() < box_chance
			pls.append_array(expand_bay(id, bay.u, v, s, opts))
			if f == 0 and floors > 1 and run.get("string", true):
				pls.append({"piece": trim, "node": Kit.pieces[trim].string, "u": bay.u, "v": gh, "sx": s})
			if f == floors - 1:
				pls.append({"piece": trim, "node": Kit.pieces[trim].cornice[cornice], "u": bay.u, "v": v + (gh if f == 0 else uh), "sx": s})
	return {"placements": pls, "bays": bays, "mix": mix, "stretch": s, "ok": fitted.ok, "balconies": balc}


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
	for nd in nodes:
		out.append({"piece": id, "node": nd, "u": u, "v": v, "sx": sx})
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
		var bx: Dictionary = att.window_box
		out.append({"piece": bx.piece, "node": bx.node, "u": u + float(bx.at[0]) * sx, "v": v + float(bx.at[1]), "sx": 1.0})
	return out
