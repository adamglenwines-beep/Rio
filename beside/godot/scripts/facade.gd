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
##   hang     optional: stretches [from, to] of the wall where the ground is no place for a wide door (KA6)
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
	var up_door := -1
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
			if run.has("door_u"):                            # v1.43: the bay nearest a given spot along the wall
				door_i = 0
				for i in n:
					if absf(float(bays[i].u) - float(run.door_u)) < absf(float(bays[door_i].u) - float(run.door_u)):
						door_i = i
			elif run.has("door_at"):                         # slope test (v1.17): door at the uphill end
				door_i = 0 if run.door_at == "first" else n - 1
			elif narrow.size() == 1:
				door_i = narrow[0]                           # the odd narrow bay is the door-and-stair bay
			elif n % 2 == 1:
				door_i = n / 2
			else:
				door_i = n / 2 - (1 if rng.randf() < 0.5 else 0)
			if int(run.get("door_floor", 0)) > 0 and int(run.door_floor) < floors:
				up_door = door_i                             # v1.43: the door is on an upper floor, off a higher lane
			else:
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
			elif run.get("workshop", false) and wide and shops < 1:
				bays[i].ground = "boat"                      # a workshop: one wide arched doorway (v1.29)
				shops += 1
			elif bays[i].column and rng.randf() < float(R.ground.window_else_plain.get(faces, 0.6)):
				bays[i].ground = "window"
			else:
				bays[i].ground = "plain"
		_to_the_ground(bays, run.get("hang", []))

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

	# hillside (v1.23, per bay since v1.26): floors that are below the ground or the lane outside
	# have no openings. "buried" is a count for the whole wall; "bury" lists stretches of it,
	# each [from, to, floors] measured along the wall.
	var bury_all: int = mini(int(run.get("buried", 0)), floors)
	for bay in bays:
		var under := bury_all
		for seg in run.get("bury", []):
			if float(bay.u) + float(bay.w) * 0.35 > float(seg[0]) and float(bay.u) - float(bay.w) * 0.35 < float(seg[1]):
				under = maxi(under, mini(int(seg[2]), floors))
		if under > 0:
			bay.ground = "plain"
			for f in range(1, under):
				bay.upper[f - 1] = "plain"
			for f in under:
				if balc.has(f) and bay.i in balc[f]:
					(balc[f] as Array).erase(bay.i)

	if up_door >= 0:
		var df: int = run.door_floor
		bays[up_door].upper[df - 1] = "door"
		bays[up_door]["door_floor"] = df
		for f in [df, df + 1]:                               # no balcony on or just over the door
			if balc.has(f) and up_door in balc[f]:
				(balc[f] as Array).erase(up_door)
				if f > df and f - 1 < (bays[up_door].upper as Array).size():
					bays[up_door].upper[f - 1] = "window"

	# a wall that is to carry a shrine needs one blank ground-floor bay
	if run.get("shrine", false):
		var blank := false
		for bay in bays:
			blank = blank or bay.ground == "plain"
		for k in n:
			var bay: Dictionary = bays[n - 1 - k]
			if not blank and bay.ground == "window":
				bay.ground = "plain"
				blank = true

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
			if f == 0 and bay.has("was"):                    # KA6: the number is drawn for what the bay was, so nothing else of the front changes
				var drawn: bool = str(bay.was) == "window" and rng.randf() < box_chance
				opts["box"] = drawn and kind == "window"
			else:
				opts["box"] = kind in ["window", "windowsmall"] and rng.randf() < box_chance
			bay["box%d" % f] = opts.box
			bay["shut%d" % f] = opts.shut
			pls.append_array(expand_bay(id, bay.u, v, s, opts))
			if f == 0 and floors > 1 and run.get("string", true):
				pls.append({"piece": trim, "node": Kit.pieces[trim].string, "u": bay.u, "v": gh, "sx": s})
			if f == floors - 1:
				pls.append({"piece": trim, "node": Kit.pieces[trim].cornice[cornice], "u": bay.u, "v": v + (gh if f == 0 else uh), "sx": s})
	pls.append_array(_fixings(run, bays, balc))
	return {"placements": pls, "bays": bays, "mix": mix, "stretch": s, "ok": fitted.ok, "balconies": balc}


## KA6 (27 Dec 2026, Adam's photo 16): a wide door or shop front stands on the ground, or one low stone step above it. Where the ground lies too far
## below its bay it changes places with the nearest window or blank bay of the same width where the ground is right; where there is none a window comes
## in its place (`lost` = what it was). `was` = what a changed bay would have been. Nothing else of the front is touched.
static func _to_the_ground(bays: Array, hang: Array) -> void:
	if hang.is_empty():
		return
	var bad := func(bay: Dictionary) -> bool:
		var half := minf(float(bay.w) * 0.5, 1.0)
		return hang.any(func(e): return float(bay.u) + half > float(e[0]) and float(bay.u) - half < float(e[1]))
	for bay in bays:
		if not str(bay.ground) in ["shop", "boat"] or bay.has("was") or not bad.call(bay):
			continue
		var to := {}
		for o in bays:
			if str(o.ground) in ["window", "plain"] and is_equal_approx(float(o.nominal), NORMAL) and not o.has("was") and not bad.call(o):
				if to.is_empty() or absi(int(o.i) - int(bay.i)) < absi(int(to.i) - int(bay.i)):
					to = o
		if to.is_empty():
			bay["lost"] = bay.ground
		else:
			to["was"] = to.ground
			to.ground = bay.ground
		bay["was"] = bay.ground
		bay.ground = "window"


## Small fixings hung on a finished wall: a lamp by the door, pots, washing lines, a shrine.
## Rules: kit.json -> rules.fixings. Nothing is put in front of a door or window: lamps and
## ground pots go on the strip of wall where two bays meet, washing below the sills between two
## windows, balcony pots to either side of the balcony door, the shrine only on a blank bay.
## Uses its own random numbers, so changing these rules never changes the bays.
static func _fixings(run: Dictionary, bays: Array, balc: Dictionary) -> Array:
	var X: Dictionary = Kit.rules.get("fixings", {})
	var out := []
	if X.is_empty() or not run.get("fixings", true):
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(run.get("seed", 1)), "fixings"])
	var faces: String = run.get("faces", "lane")
	var wealth: String = run.get("wealth", "middle")
	var floors: int = run.get("floors", 3)
	var gh: float = Kit.dim("ground_h")
	var uh: float = Kit.dim("upper_h")
	var n := bays.size()
	if n == 0 or faces == "party":
		return out
	# seam k is the line between bay k-1 and bay k (0 and n are the two ends by the corners)
	var seam := func(k: int) -> float:
		if k >= n:
			return float(bays[n - 1].u) + float(bays[n - 1].w) * 0.5
		return float(bays[k].u) - float(bays[k].w) * 0.5
	var door_i := -1
	for bay in bays:
		if bay.ground in ["door", "archdoor"]:
			door_i = bay.i

	# -- a lamp beside the front door
	if door_i >= 0 and (rng.randf() < float(X.lamp.chance.get(faces, 0.0)) or run.get("lamp", false)):
		var k := door_i + (1 if rng.randf() < 0.5 else 0)
		out.append({"piece": "walllamp", "node": "Lamp", "u": seam.call(k), "v": float(X.lamp.height)})

	# -- pots on the ground, on the seams between bays
	var P: Dictionary = X.pots
	var pots := 0
	for k in range(0, n + 1):
		var chance: float = float(P.ground[wealth]) * float(P.face.get(faces, 0.5))
		var tight := false                                   # wide arches leave little wall: small pots only
		for j in [k - 1, k]:
			if j >= 0 and j < n:
				if j == door_i:
					chance *= float(P.beside_door)
				if bays[j].ground in ["shop", "boat"]:
					tight = true
		if pots >= int(P.max_per_wall) or rng.randf() >= chance or not run.get("ground_pots", true):
			continue
		var node := _pick(P.sizes, rng)
		if tight and node in ["PotL", "PotJar"]:
			node = "PotM"
		var r: float = float(Kit.pieces.pots.sizes[node])
		var u: float = seam.call(k)
		if k == 0:
			u += r + 0.05
		elif k == n:
			u -= r + 0.05
		out.append({"piece": "pots", "node": node, "u": u, "v": 0.0, "out": r + 0.08, "yaw": rng.randf() * TAU})
		pots += 1
		if not tight and rng.randf() < float(P.second_pot):
			var side := -1.0 if (k == n or (k > 0 and rng.randf() < 0.5)) else 1.0
			out.append({"piece": "pots", "node": "PotS", "u": u + side * (r + 0.2), "v": 0.0, "out": 0.2 + rng.randf() * 0.12, "yaw": rng.randf() * TAU})
			pots += 1

	# -- pots on balconies, to either side of the door
	for f in balc:
		for i in balc[f]:
			if rng.randf() >= float(P.balcony[wealth]):
				continue
			var bay: Dictionary = bays[i]
			var v: float = gh + uh * (int(f) - 1) + 0.05
			var reach: float = float(bay.w) * 0.5 - 0.32
			var first := -1.0 if rng.randf() < 0.5 else 1.0
			out.append({"piece": "pots", "node": "PotM" if rng.randf() < 0.6 else "PotS", "u": float(bay.u) + first * reach,
				"v": v, "out": 0.5 + rng.randf() * 0.12, "yaw": rng.randf() * TAU})
			if rng.randf() < 0.55:
				out.append({"piece": "pots", "node": "PotS", "u": float(bay.u) - first * reach,
					"v": v, "out": 0.45 + rng.randf() * 0.2, "yaw": rng.randf() * TAU})

	# -- washing lines from one window to the next, under the sills
	var W: Dictionary = X.washing
	var lines := 0
	for f in range(1, floors):
		var i := 0
		while i < n - 1:
			var a: Dictionary = bays[i]
			var b: Dictionary = bays[i + 1]
			var ok: bool = a.upper[f - 1] in ["window", "windowsmall"] and b.upper[f - 1] == a.upper[f - 1]
			ok = ok and not a.get("box%d" % f, false) and not b.get("box%d" % f, false)
			if ok and lines < int(W.max_per_wall) and rng.randf() < float(W.chance[wealth]) * float(W.face.get(faces, 1.0)):
				var id := _piece(a.upper[f - 1], a.nominal, "upper")
				var sill: float = float(Kit.pieces[id].opening.sill)
				out.append({"piece": "washing", "node": "LineA" if rng.randf() < 0.5 else "LineB",
					"u": (float(a.u) + float(b.u)) * 0.5, "v": gh + uh * (f - 1) + sill - float(W.below_sill),
					"sx": (float(b.u) - float(a.u)) / float(Kit.pieces.washing.span)})
				lines += 1
				i += 1                                       # the next pair would share a window with this one
			i += 1

	# -- a wall shrine on a blank ground-floor bay
	var S: Dictionary = X.shrine
	if run.get("shrine", false) or rng.randf() < float(S.chance.get(faces, 0.0)):
		for bay in bays:
			if bay.ground == "plain":
				var kinds: Array = Kit.pieces["shrine"].get("wall_kinds", ["Shrine"]) if Kit.has("shrine") else ["Shrine"]   # v1.272: one of the four kinds
				out.append({"piece": "shrine", "node": str(kinds[rng.randi() % kinds.size()]), "u": bay.u, "v": float(S.height)})
				break
	return out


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
