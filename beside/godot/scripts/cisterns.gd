class_name Cisterns
## Plan W2 (v1.208): cisterns. Rules and words only: no drawing, no mouse. A cistern feeds the
## houses nearest to it by walking effort, at most `serves` of them, and only houses no well reaches.
## The walking measure is the water need's own (scripts/households.gd calls share() from house_efforts).

const KIND := "cistern"

static var cfg := {}
static var off := false               # flag --nocisterns, and the Test tools button


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/cisterns.json"))


static func on() -> bool:
	ready()
	return bool(cfg.on) and not off


static func serves() -> int:
	ready()
	return int(cfg.serves)


static func level_most() -> int:
	ready()
	return int(cfg.level_most)


## The effort that counts as in reach of a cistern (0 in the data = a well's reach).
static func reach() -> float:
	ready()
	if float(cfg.reach) > 0.0:
		return float(cfg.reach)
	Households.ready()
	return float(Households.cfg.needs.water.reach)


## Who draws from which cistern. `asks`: one per house no well reaches,
## {"id", "e": [effort to each cistern], "rank": 0 a house that stands or is approved, 1 a suggested
## plot, 2 a spot that only asks (takes no place)}. Houses choose first, nearest first; then the
## suggested plots take what room is left. Returns {"from": {id: cistern index}, "full": {id: index
## of the nearest cistern in reach, which has no room}, "count": [houses and plots on each cistern]}.
static func share(asks: Array, cisterns: int) -> Dictionary:
	var lim := reach()
	var most := serves()
	var pairs := []
	for a in asks:
		for ci in mini(cisterns, (a.e as Array).size()):
			if float(a.e[ci]) <= lim:
				pairs.append([int(a.get("rank", 0)), float(a.e[ci]), str(a.id), ci])
	pairs.sort_custom(func(p, q):
		if p[0] != q[0]:
			return p[0] < q[0]
		if p[1] != q[1]:
			return p[1] < q[1]
		return p[2] < q[2] if p[2] != q[2] else p[3] < q[3])
	var count := []
	count.resize(cisterns)
	count.fill(0)
	var from := {}
	var full := {}
	for p in pairs:
		if from.has(p[2]):
			continue
		if count[p[3]] < most:
			from[p[2]] = p[3]
			full.erase(p[2])
			if p[0] < 2:
				count[p[3]] += 1
		elif not full.has(p[2]):
			full[p[2]] = p[3]
	return {"from": from, "full": full, "count": count}


## Is a house fed by a cistern held at this level? (`by` = "well", "cistern", "full" or "".)
static func capped(by: String, level: int) -> bool:
	return on() and by == KIND and level >= level_most()


static func say(key: String, vals := {}) -> String:
	ready()
	var s := str(cfg.words.get(key, key))
	for k in vals:
		s = s.replace("{%s}" % k, str(vals[k]))
	return s


## The cistern's own card lines: `n` houses draw from it.
static func card(n: int) -> String:
	if not on():
		return say("card_off")
	var most := serves()
	var v := {"n": n, "most": most, "room": maxi(0, most - n)}
	var first := say("card_none", v) if n == 0 else (say("card_full", v) if n >= most else say("card_some", v))
	return first + " " + say("card_cap", {"n": level_most()})
