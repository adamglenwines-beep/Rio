class_name Finds
extends RefCounted
## EXPLORE1, round 3 (3 Jan 2027; the job: "Eight to ten small finds along the coasts and at sea, each once: a wreck with some crates, a chest of coin, a whale, a sea cave"): what a boat that is out exploring may come
## upon. Rules only: where they are, who found which, what she brings home. How they look: finds_view.gd. Numbers and words: data/finds.json.
## Where they lie hangs on the game's own number (Chart.beasts) and on the land, so they lie elsewhere in each new game and need nothing in the save but what was found: {id: [the day, the town]}.

const News := preload("res://scripts/news.gd")

static var cfg := {}
static var got := {}                        # what was found: id -> [day, town]
static var version := 0
static var _spots := {}                     # id -> {"at": Vector2, "in": the way to the sea (coast), "isle"}
static var _spots_for := []


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/finds.json"))


static func reset() -> void:
	got = {}
	version += 1


static func to_save() -> Dictionary:
	return got


static func from_save(d) -> void:
	got = d if d is Dictionary else {}
	version += 1


## May there be any on this land?
static func on() -> bool:
	ready()
	return bool(cfg.on) and PlotField.land == "island" and Island.isles.size() > 1


static func name_of(id: String) -> String:
	return str(cfg.finds[id].name)


# ---------------------------------------------------------------- where they are

## Where each of them is in this game.
static func spots() -> Dictionary:
	if not on():
		return {}
	if Chart.beasts == 0:                                      # (the game's own number: the old sea chart may not have given it yet)
		Chart.beasts = 1 if OS.get_cmdline_user_args().has("--seachart") else randi_range(1, 1 << 30)
	var now := [Chart.beasts, Lands.home]
	if now != _spots_for:
		_spots_for = now
		_spots = places(Chart.beasts)
		version += 1
	return _spots


## The same for any number: every find has a place that suits it, or is left out (the test says that none ever is).
static func places(number: int) -> Dictionary:
	ready()
	UnknownSea.ready()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([number, "finds"])
	var out := {}
	for id in cfg.finds:
		var F: Dictionary = cfg.finds[id]
		var best := {}
		var most := -INF
		for k in int(cfg.tries) * 4:
			if k >= int(cfg.tries) and not best.is_empty():     # (it goes on looking only for one that has no place yet)
				break
			var p := _sea_spot(rng) if str(F.where) == "sea" else _coast_spot(rng, F)
			if p.is_empty():
				continue
			var apart := INF
			for o in out:
				apart = minf(apart, (out[o].at as Vector2).distance_to(p.at))
			if apart < float(cfg.apart):
				continue
			var good := float(p.good) + minf(apart, 400.0) * 0.01
			if good > most:
				most = good
				best = p
		if not best.is_empty():
			out[id] = best
	return out


## Somewhere on open water that nobody knows when the game begins.
static func _sea_spot(rng: RandomNumberGenerator) -> Dictionary:
	var R: Array = cfg.sea.rect
	var p := Vector2(rng.randf_range(R[0], R[0] + R[2]), rng.randf_range(R[1], R[1] + R[3]))
	for i in Island.isles.size():
		var to: Vector2 = p - Island.isles[i].at
		var off := to.length() - UnknownSea.reach(i, to)
		if off < float(cfg.sea.off if i > 0 else cfg.sea.home):
			return {}
	if NeighbourTown.can_be() and NeighbourTown.at().distance_to(p) < 260.0 or Island.parts(p.x, p.y).x > -3.0:
		return {}
	return {"at": p, "in": Vector2.from_angle(rng.randf() * TAU), "isle": "", "good": rng.randf()}


## A spot on the coast of one of the other islands, as this find wants it: how high the ground is there, and how steep behind it.
static func _coast_spot(rng: RandomNumberGenerator, F: Dictionary) -> Dictionary:
	var i := rng.randi_range(1, Island.isles.size() - 1)
	var s: Dictionary = Island.isles[i]
	var d := Vector2.from_angle(rng.randf() * TAU)
	var p: Vector2 = s.at + d * (UnknownSea.reach(i, d) + 12.0)
	var want := float(F.coast)                                   # metres inland from the water's edge (less than 0: in the water)
	var k := 0
	while Island.coast(p.x, p.y) < want and k < 200:
		p -= d * 0.5
		k += 1
	if k >= 200 or Island.which_at(p) != i:
		return {}
	var sea := Island.seaward(p.x, p.y)
	if sea.length() < 0.1:
		return {}
	sea = sea.normalized()
	var y := Island.parts(p.x, p.y).x
	if y < float(F.high[0]) or y > float(F.high[1]):
		return {}
	if F.has("flat"):                                         # (a thing that stands there: the ground under it is nearly level)
		for j in 6:
			var q := p + Vector2.from_angle(TAU * j / 6.0) * 1.2
			if absf(Island.parts(q.x, q.y).x - y) > float(F.flat):
				return {}
	for m: float in [20.0, 40.0]:                                  # open sea before it, or no boat ever passes near enough
		var q := p + sea * m
		if Island.parts(q.x, q.y).x > -1.0:
			return {}
	var back := p - sea * float(cfg.behind)
	var steep := (Island.parts(back.x, back.y).x - maxf(y, 0.0)) / float(cfg.behind)
	if steep < float(F.steep[0]) or steep > float(F.steep[1]):
		return {}
	return {"at": p, "in": sea, "isle": str(s.name), "good": rng.randf() + (steep if float(F.steep[0]) > 0.3 else 0.0)}


# ---------------------------------------------------------------- finding

## A boat away exploring is where it is now: has it come upon something?
static func look(t: Dictionary) -> void:
	if not on() or t.has("rough") or t.has("home") or got.size() >= (cfg.finds as Dictionary).size():
		return
	var p: Vector2 = Chart.at(t).at
	var S := spots()
	for id in S:
		if got.has(id) or p.distance_to(S[id].at) > float(cfg.finds[id].get("near", cfg.near)) or not UnknownSea.seen_at(S[id].at):
			continue
		found(id, int(t.from), t)


static func found(id: String, tid: int, t := {}) -> void:
	var F: Dictionary = cfg.finds[id]
	got[id] = [Records.today, tid]
	version += 1
	if F.has("gift") and not t.is_empty():
		var G: Dictionary = t.get_or_add("gifts", {})
		for g in F.gift:
			G[g] = int(G.get(g, 0)) + int(F.gift[g])
	News.tell("find", "find:" + id, spots()[id].at, str(F.name))


## What a boat that is home again brought along: it goes to its town. Words for it, or "".
static func bring(f, t: Dictionary) -> String:
	var G: Dictionary = t.get("gifts", {})
	if G.is_empty() or not Towns.books.has(int(t.from)):
		return ""
	var b := Towns.book(int(t.from))
	var parts := []
	for g in G:
		var n := int(G[g])
		if g == "coin":
			b.purse = int(b.purse) + n
			Records.note(int(b.id), "coin", "found", n)
		elif BoatsLive.on(int(t.from)):
			BoatsLive.land(f, int(t.from), str(g), n, "found")       # (the records are told when it is carried into the store)
		else:
			Stock.put(b, str(g), n, "boat_back")
			Records.note(int(b.id), str(g), "found", n)
		parts.append("%d %s" % [n, g])
	t.erase("gifts")
	return str(cfg.words.home) % [str(t.boat), " and ".join(PackedStringArray(parts)), str(b.name)]


## Which ones the boats of this town have found, for its book: [[id, where, the day]].
static func of_town(tid: int) -> Array:
	var out := []
	var S := spots() if not got.is_empty() else {}
	for id in got:
		if int(got[id][1]) == tid and S.has(id):
			out.append([id, S[id].at, int(got[id][0])])
	return out


## Is it still there? What she took aboard is gone some days later; the rest stays.
static func there(id: String) -> bool:
	return not got.has(id) or not bool(cfg.finds[id].get("goes", false)) or Records.today - int(got[id][0]) < int(cfg.stays)


## The find at this spot, for a click; "" = none that he knows.
static func at(p: Vector2) -> String:
	if got.is_empty() or not on():
		return ""
	var S := spots()
	for id in S:
		if got.has(id) and there(id) and p.distance_to(S[id].at) < float(cfg.click):
			return id
	return ""
