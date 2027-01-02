extends RefCounted
## AHOY1 (30 Dec 2026): when an exploring boat sights its island: a little before it is there, by the course it really sails. Rules only; numbers: data/news.json "land". The trip itself remembers that it was told
## ("ahoy"), so it is told once, and a saved game knows it too.

const News := preload("res://scripts/news.gd")


## After every step of the rules' clock, before the chart hears who has arrived.
static func look() -> void:
	for t in Chart.trips:
		if str(t.isle) == "" or t.has("ahoy"):
			continue
		if Chart.seen.has(str(t.isle)) and float(t.gone) < float(t.secs) and not t.has("round"):
			t["ahoy"] = false                                      # known already (a town was founded there meanwhile): no news
		elif sighted(t):
			t["ahoy"] = true
			var S: Dictionary = Island.isles[Island.index_of(str(t.isle))]
			News.tell("land", key(str(t.isle)), (t.b as Vector2).move_toward(S.at, float(News.cfg.land.inland)), _seen_from_afar(str(t.isle)))


static func sighted(t: Dictionary) -> bool:
	News.ready()
	if t.has("round"):                                          # EXPLORE1: she sails on round it
		return Lookout.near(Island.index_of(str(t.isle)), Chart.at(t).at)
	if float(t.gone) >= float(t.secs):
		return float(t.gone) < Chart.whole(t)                      # (there in one step; not one that is home)
	var L: Dictionary = News.cfg.land
	var long := SeaLanes.length(t.path) if t.has("path") else (t.a as Vector2).distance_to(t.b)
	return (1.0 - float(Chart.at(t).t)) * long <= minf(float(L.sight), (1.0 - float(L.half)) * long)


## The island is charted: true if its button has told of it, and nothing more need be said.
static func told(isle: String) -> bool:
	if not News.has(key(isle)) and not Chart.trips.any(func(t): return str(t.isle) == isle and t.get("ahoy", false)):
		return false
	News.say(key(isle), "%s, charted" % name_of(isle))
	return true


static func key(isle: String) -> String:
	return "land:" + isle


## FOG1: nobody knows its name before the boat is there: "The north-east". With the cover switched off, its name.
static func _seen_from_afar(isle: String) -> String:
	var w := UnknownSea.called(isle)
	return w.left(1).to_upper() + w.substr(1)


static func name_of(isle: String) -> String:
	return str(Island.isles[Island.index_of(isle)].cfg.get("name", isle)).get_slice(" (", 0)
