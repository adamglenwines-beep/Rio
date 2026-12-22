class_name ShopFronts
## Plan OS2 (17 Dec 2026): a general "shop front" rule. Each shop type in data/shop_fronts.json has a door, and a list
## of pieces, each with where it goes (on the wall, over the door, beside the door, out on the paving), the wall width
## and clear space it needs, the house levels it belongs to and how likely it is. The osteria is the first user; a Sali
## e Tabacchi and other shops can use the same rule later.
##
## Game rules only, no drawing: `pick` gets the house's walls and a test for free ground and returns the pieces with
## their places. Space decides first, then chance; the choice comes from the house's place on the map and its level,
## so it stays the same on a redraw, a load or a new day, and the town's other fronts are avoided where they can be.

static var cfg := {}
static var on := true


static func ready() -> void:
	if not cfg.is_empty():
		return
	var f := FileAccess.open("res://data/shop_fronts.json", FileAccess.READ)
	if f == null:
		cfg = {"on": false, "shops": {}}
		on = false
		return
	cfg = JSON.parse_string(f.get_as_text())
	on = bool(cfg.get("on", true))
	if "--noshopfronts" in OS.get_cmdline_user_args():
		on = false


## A stable random number source for this house and level (and the "try another look" count).
static func rng_for(key: String, level: int, tries: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s|%d|%d" % [key, level, tries])
	return r


static func _pick_w(r: RandomNumberGenerator, items: Array, avoid: Array) -> Variant:
	## A weighted pick, preferring items not in `avoid` (the town's other fronts).
	var pool := items.filter(func(x): return not avoid.has(_key_of(x)))
	if pool.is_empty():
		pool = items
	var tot := 0.0
	for x in pool:
		tot += float(x.get("chance", 1.0)) if x is Dictionary else 1.0
	var t := r.randf() * tot
	for x in pool:
		t -= float(x.get("chance", 1.0)) if x is Dictionary else 1.0
		if t <= 0.0:
			return x
	return pool[pool.size() - 1]


static func _key_of(x: Variant) -> String:
	return str(x.get("key", x.get("variant", ""))) if x is Dictionary else str(x)


static func _lv_ok(P: Dictionary, level: int) -> bool:
	for x in P.get("levels", [1, 2, 3, 4, 5]):              # JSON numbers are floats
		if int(x) == level:
			return true
	return false


## Choose a front.
##   shop:   the shop type in data ("osteria")
##   walls:  the house's walls that face the paving, best first: [{"a": Vector2, "b": Vector2, "n": outward Vector2,
##           "rise": metres from the paving at the wall's foot up to the house's floor (negative: the paving is higher)}]
##   free:   Callable(at: Vector2, r: float) -> bool: may a piece of radius r stand at `at` on the paving?
##   level:  the house's level (1 to 5)
##   used:   {"sign": [...], "awning": [...], "main": [...]}: what the town's other fronts of this shop already have
## Returns {"wall": index, "door": {...}, "pieces": [{"prop", "variant", "colours", "at": Vector2, "n": Vector2,
## "kind": "wall"|"floor", "lift": metres up from the door's foot, "steps": n}], "keys": [...], "note": ""}.
static func pick(shop: String, key: String, walls: Array, free: Callable, level: int, used: Dictionary, tries := 0) -> Dictionary:
	ready()
	var S: Dictionary = cfg.shops.get(shop, {})
	var out := {"wall": -1, "pieces": [], "keys": [], "note": ""}
	if S.is_empty() or walls.is_empty():
		out.note = "no wall faces the paving"
		return out
	var r := rng_for(key, level, tries)
	var D: Dictionary = S.door
	# 1. the door: on the first wall that can take one (steps up if the floor is above the paving)
	var wi := -1
	var steps := 0
	for i in walls.size():
		var W: Dictionary = walls[i]
		var L := (W.a as Vector2).distance_to(W.b)
		var rise := float(W.rise)
		if L < float(D.min_wall):
			continue
		if rise > float(D.max_rise):
			continue
		var n := 0 if rise <= float(D.step_rise) * 0.5 else int(ceil(rise / float(D.step_rise)))
		var foot: Vector2 = ((W.a as Vector2) + (W.b as Vector2)) * 0.5 + (W.n as Vector2) * (0.3 + n * float(D.step_run))
		if n > 0 and not free.call(foot, -0.5):
			continue
		wi = i
		steps = n
		break
	if wi < 0:
		out.note = "no wall can take a door (too narrow, or the floor is too far above the paving)"
		return out
	out.wall = wi
	var W: Dictionary = walls[wi]
	var a: Vector2 = W.a
	var b: Vector2 = W.b
	var nrm: Vector2 = W.n
	var L := a.distance_to(b)
	var t_dir := (b - a) / L
	var mid := (a + b) * 0.5
	var wide := L >= float(D.wide_from) and level >= int(D.wide_level)
	var dw := float(D.wide_w) if wide else float(D.narrow_w)
	var room := L * 0.5 - float(D.corner_clear) - dw * 0.5
	var dpos := clampf(r.randf_range(-1.0, 1.0) * float(D.wander), -maxf(room, 0.0), maxf(room, 0.0))
	var opened := r.randf() < float(D.open_chance)
	var dvar := (str(D.wide_open) if opened else str(D.wide_shut)) if wide else (str(D.narrow_open) if opened else str(D.narrow_shut))
	var lift := maxf(float(W.rise), 0.0)
	out.pieces.append({"prop": str(D.prop), "variant": dvar, "colours": {}, "at": mid + t_dir * dpos, "n": nrm, "kind": "wall", "lift": lift, "steps": steps, "step_w": dw + 0.2})
	out.keys.append("door:" + dvar)
	out["door_along"] = dpos
	# the wall's free stretches, by layer: [from, to] in metres along the wall from its middle
	var lo := -L * 0.5 + float(D.corner_clear)
	var hi := L * 0.5 - float(D.corner_clear)
	var taken := {"high": [], "mid": [], "floor": [[dpos - dw * 0.5 - float(S.door_path), dpos + dw * 0.5 + float(S.door_path)]]}
	var fits := func(layer: String, x0: float, x1: float) -> bool:
		if x0 < lo or x1 > hi:
			return false
		for iv in taken[layer]:
			if x0 < float(iv[1]) and x1 > float(iv[0]):
				return false
		return true
	var placed_floor := []                                   # [at, r] of floor pieces placed
	var has_sign := false
	var has_awning_over := false
	var over_w := dw                                         # v1.308: how wide the thing over the door is; signs and lamps beside the door keep outside a pergola
	var main := ""
	# 2. the pieces, most important first
	var P_all: Array = (S.pieces as Array).duplicate()
	P_all.sort_custom(func(x, y): return int(x.prio) < int(y.prio))
	for P in P_all:
		if not _lv_ok(P, level):
			continue
		if P.has("needs") and not (str(P.needs) == "sign" and has_sign) and not (str(P.needs) == "no_sign" and not has_sign):
			continue
		if P.has("group") and str(P.group) == "sign" and has_sign and not bool(P.get("extra", false)):
			continue
		var chance := float(P.get("chance", 1.0))
		if P.has("chance_by_level"):
			chance = float((P.chance_by_level as Array)[clampi(level - 1, 0, (P.chance_by_level as Array).size() - 1)])
		if r.randf() > chance and not (str(P.get("group", "")) == "sign" and not has_sign and bool(P.get("fallback", false))):
			continue
		var count := int(P.get("count", 1))
		if P.has("count_by_level"):
			count = int((P.count_by_level as Array)[clampi(level - 1, 0, (P.count_by_level as Array).size() - 1)])
		for c in count:
			var choice: Variant = _pick_w(r, P.variants, used.get(str(P.get("vary", "")), []))
			var vname := _key_of(choice)
			var w := float(choice.get("w", P.get("w", 1.0))) if choice is Dictionary else float(P.get("w", 1.0))
			var cols := {}
			if P.has("colours"):
				var cc: Dictionary = _pick_w(r, P.colours, used.get("awning", []))
				for slot in cc.slots:
					var v: Array = cc.slots[slot]
					cols[slot] = Color(float(v[0]), float(v[1]), float(v[2]))
				vname += "/" + str(cc.key)
			var place := str(P.at)
			var ok := false
			var at := Vector2.ZERO
			var p_lift := lift
			var x := 0.0
			match place:
				"over_door":
					x = clampf(dpos, lo + w * 0.5, hi - w * 0.5)
					var lay := str(P.layer)
					var legs := []                                  # v1.308: a pergola's posts, each on clear paving; only on a wall level with it
					var stands := true
					for g in P.get("legs", []):
						var gp: Vector2 = mid + t_dir * (x + float(g[0])) + nrm * float(g[1])
						legs.append(gp)
						if steps > 0 or absf(float(W.rise)) > float(P.get("max_rise", 0.15)) or not free.call(gp, 0.25):
							stands = false
					if stands and L >= w + 2.0 * float(D.corner_clear) - 0.01 and fits.call(lay, x - w * 0.5, x + w * 0.5):
						ok = true
						for gp in legs:
							placed_floor.append([gp, 0.12])
						if not legs.is_empty():
							over_w = w + 2.0 * absf(x - dpos)
						taken[lay].append([x - w * 0.5, x + w * 0.5])
						p_lift += float(P.get("lift", 0.0))              # v1.308: the signboard hangs clear above the arch
						if lay == "mid":
							has_awning_over = true
						elif has_awning_over:
							p_lift += float(P.get("lift_if_awning", 0.0))
				"beside_door", "wall":
					var gap := float(P.get("gap", 0.4))
					var xs := []
					if place == "beside_door":
						xs = [dpos + over_w * 0.5 + gap + w * 0.5, dpos - over_w * 0.5 - gap - w * 0.5]
					else:
						xs = [hi - w * 0.5, lo + w * 0.5, (dpos + hi) * 0.5, (dpos + lo) * 0.5]
					if r.randf() < 0.5:
						xs.reverse()
					for xx in xs:
						x = float(xx)
						if str(P.layer) == "mid" and absf(x - dpos) < (dw + w) * 0.5 + 0.15:   # v1.308: clear of the door and its open leaves
							continue
						if fits.call(str(P.layer), x - w * 0.5, x + w * 0.5):
							ok = true
							break
					if ok:
						taken[str(P.layer)].append([x - w * 0.5, x + w * 0.5])
				"against":                                      # v1.308: stands on the paving with its back to the wall
					var dp := float(P.get("d", 0.5))
					var lays: Array = P.get("layers", ["floor"])
					var gx := float(P.get("ground_w", w)) * 0.5      # what it takes at the foot (a climber's leaves are wider than its stem)
					var spots := [hi - w * 0.5, lo + w * 0.5, r.randf_range(lo + w * 0.5, maxf(lo + w * 0.5, hi - w * 0.5))]
					if r.randf() < 0.5:
						spots = [spots[1], spots[0], spots[2]]
					for xx in spots:
						x = float(xx)
						var good := true
						for ly in lays:
							var hw := gx if str(ly) == "floor" else w * 0.5
							if str(ly) == "floor":                       # it hugs the wall, so it may stand nearer the door than a table
								var near := dw * 0.5 + float(S.get("against_path", 0.25))
								if x - hw < lo or x + hw > hi or (x - hw < dpos + near and x + hw > dpos - near):
									good = false
								for iv in taken.floor.slice(1):
									if x - hw < float(iv[1]) and x + hw > float(iv[0]):
										good = false
							elif not fits.call(str(ly), x - hw, x + hw):
								good = false
						for k in 3:                                  # its middle and both ends stand on clear paving
							var c0: Vector2 = mid + t_dir * (x + gx * 0.8 * (k - 1)) + nrm * (dp * 0.5 + 0.15)
							if good and not free.call(c0, dp * 0.4):
								good = false
							for q in placed_floor:
								if good and (q[0] as Vector2).distance_to(c0) < float(q[1]) + dp * 0.5:
									good = false
						if good:
							ok = true
							break
					if ok:
						for ly in lays:
							var hw2 := gx if str(ly) == "floor" else w * 0.5
							taken[str(ly)].append([x - hw2, x + hw2])
						for k in 3:
							placed_floor.append([mid + t_dir * (x + gx * 0.7 * (k - 1)) + nrm * dp * 0.5, dp * 0.5])
				"out":
					var pr := float(P.get("r", 0.8))
					var tries_ := 10
					while tries_ > 0 and not ok:
						tries_ -= 1
						x = r.randf_range(lo + pr * 0.4, hi - pr * 0.4)
						var o := float(P.get("out", 1.0)) + r.randf_range(-0.2, 0.5) + steps * float(D.step_run) * (1.0 if absf(x - dpos) < dw else 0.0)
						at = mid + t_dir * x + nrm * o
						if not fits.call("floor", x - pr * 0.6, x + pr * 0.6) and o < pr + 0.6:
							continue
						if absf(x - dpos) < dw * 0.5 + float(S.door_path) + pr * 0.5:
							continue
						var clash := false
						for q in placed_floor:
							if (q[0] as Vector2).distance_to(at) < float(q[1]) + pr:
								clash = true
						if clash or not free.call(at, pr):
							continue
						ok = true
					if ok:
						placed_floor.append([at, pr])
						if o_wall(P):
							taken.floor.append([x - pr, x + pr])
			if not ok:
				continue
			if place != "out":
				at = mid + t_dir * x + nrm * float(P.get("off", 0.0))
			var yaw_extra := r.randf_range(-1.0, 1.0) * float(P.get("turn", 0.0))
			out.pieces.append({"prop": str(P.prop), "variant": _key_of(choice), "colours": cols, "at": at, "n": nrm, "kind": "floor" if place == "out" else "wall",
				"lift": p_lift if place != "out" else 0.0, "turn": yaw_extra, "foot": place == "against", "up": p_lift - lift})
			out.keys.append(str(P.id) + ":" + vname)
			if str(P.get("group", "")) == "sign":
				has_sign = true
			if P.has("vary"):
				(used.get_or_add(str(P.vary), []) as Array).append(_key_of(choice))
			if P.has("colours"):
				(used.get_or_add("awning", []) as Array).append(vname.get_slice("/", 1))
			if bool(P.get("main", false)) and main == "":
				main = str(P.id)
	if main != "":
		(used.get_or_add("main", []) as Array).append(main)
	if not has_sign:
		out.note = "no room for a sign"
	return out


static func o_wall(P: Dictionary) -> bool:
	return float(P.get("out", 1.0)) < 0.7


## A short words-only summary of a front, for the test and the card.
static func look_key(f: Dictionary) -> String:
	var k: Array = (f.get("keys", []) as Array).duplicate()
	k.sort()
	return ",".join(k)
