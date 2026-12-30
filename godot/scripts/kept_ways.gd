class_name KeptWays
## LD1 (29 Dec 2026, Adam: "less route planning after loading": yes): the ways that took long to find are saved with the game, so that a town just loaded need not look for all of them again
## (town of 630 families: 40 s for the ways on foot and by cart, 75 s for the boats' sides and hours). Nothing of the rules hangs on it.
##   land   the ways on foot and by cart that field_daily.gd keeps (track_way, cart_way), with the ground looked at for each and its effort
##   boats  which side of its course each boat keeps to and how much later it sails (SeaTraffic.chosen)
## Each part is known by one number made of everything it depends on: the walking map with its heights, what stands, the levelled ground; the boats with their courses, hours and berths; and
## the scripts and numbers that work it out. If that number is another one after the load (another game version, something built in the same moment), the part is not used, and all is worked
## out as before. So a kept way can never be older than the town. --nokept: a load without them, to compare.

const LAND_RULES := ["res://scripts/foot_ways.gd", "res://scripts/movers.gd", "res://scripts/households.gd", "res://scripts/open_ground.gd", "res://scripts/track.gd", "res://scripts/field/field_live.gd", "res://scripts/field/field_daily.gd",
	"res://scripts/levelling.gd", "res://scripts/terraces.gd", "res://scripts/own_stairs.gd", "res://scripts/ramps.gd", "res://scripts/ramp_tool.gd", "res://scripts/salt_pans.gd", "res://scripts/kept_ways.gd",
	"res://data/foot_ways.json", "res://data/movers.json", "res://data/households.json", "res://data/carrying.json", "res://data/levelling.json"]
const BOAT_RULES := ["res://scripts/sea_traffic.gd", "res://scripts/boat_ways.gd", "res://scripts/comes_in.gd", "res://scripts/fish_trips.gd", "res://scripts/sea_lanes.gd", "res://scripts/kept_ways.gd",
	"res://scripts/lie_off.gd", "res://data/lie_off.json", "res://data/sea_traffic.json", "res://data/comes_in.json", "res://data/sea_lanes.json",
	"res://scripts/sail_pace.gd", "res://data/sea_speeds.json", "res://data/big_boats.json"]

static var land := {}                     # from the save, until the first walking map that fits: {"key", "ways", "near" (the ground looked at), "ends", "effort"}
static var boats := {}                    # the same for the boats: {"days": BoatWays._had, "alone"}
static var said := {}                     # what became of them, for the tests: "land" / "boats" -> how many were taken
static var _rules := {}                   # which files -> one number


## A new game, or another one loaded: nothing of the last one.
static func reset() -> void:
	land = {}
	boats = {}
	said = {}


# ------------------------------------------------------------------ into the save and out of it

## What a save keeps, as it lies in the game now. Copied only as far as the rest of the game changes it; pack() makes it small, beside the game.
static func to_save(f: PlotField) -> Dictionary:
	var out := {}
	f.walk_facts()
	if not f._land_ways.is_empty():
		out["land"] = {"key": land_key(f, int(f._walk.walk_key)), "of": land_parts(f, int(f._walk.walk_key)), "ways": f._land_ways.duplicate(), "near": f._led_near.duplicate(), "ends": f._way_ends.duplicate(), "effort": f._efforts.duplicate()}
	var b := f.boat_ways().to_keep()
	if not b.is_empty():
		out["boats"] = b
	return out


## As text for the save file: packed small.
static func pack(d: Dictionary) -> String:
	if d.has("land"):
		var L: Dictionary = d.land
		for k in L.ways.keys():                                  # (what a boat route by land keeps there too is found again; and no ends without a way)
			if not L.ways[k] is PackedVector2Array or not L.ends.has(k):
				L.ways.erase(k)
		for part in [L.near, L.ends]:
			for k in part.keys():
				if not L.ways.has(k):
					part.erase(k)
		var eff := {}
		for k in L.effort:                                       # (only of the very way that is kept)
			if L.ways.has(k) and L.effort[k][0] == L.ways[k]:
				eff[k] = L.effort[k][1]
		d = d.merged({"land": L.merged({"effort": eff}, true)}, true)
	var raw := var_to_bytes(d)
	return "%d:%s" % [raw.size(), Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_ZSTD))]   # (its length first: that is needed to unpack it)


static func from_save(v: Variant) -> void:
	reset()
	if typeof(v) != TYPE_STRING or v == "" or PlotField.flag("--nokept"):
		return
	var long := (v as String).get_slice(":", 0).to_int()
	if long <= 0:
		return
	var raw := Marshalls.base64_to_raw((v as String).get_slice(":", 1)).decompress(long, FileAccess.COMPRESSION_ZSTD)
	var d: Variant = bytes_to_var(raw) if not raw.is_empty() else null
	if typeof(d) == TYPE_DICTIONARY:
		land = d.get("land", {})
		boats = d.get("boats", {})


# ------------------------------------------------------------------ what they are known by

static func rules(files: Array) -> int:
	var k := hash(files)
	if not _rules.has(k):
		_rules[k] = hash(files.map(func(p): return words_mark(FileAccess.get_file_as_string(p))))
	return _rules[k]


## FPS2 (29 Dec 2026): a file is known by its words, not by how its lines end: Git on Windows ends them otherwise than on Linux, and a save from the one was then refused by the very same version on the other.
static func words_mark(text: String) -> String:
	return text.replace("\r", "").md5_text()


static func land_key(f: PlotField, walk_key: int) -> int:
	return hash(land_parts(f, walk_key).values())


## What the ways hang on, each part as one number, by name: so that the log can say which of them was another one after a load.
static func land_parts(f: PlotField, walk_key: int) -> Dictionary:
	return {"the rules' files": rules(LAND_RULES), "the island": hash([PlotField.land, PlotField.hill]), "the walking map": walk_key, "what stands": hash(f.feet().blocks_key()), "the ground walked on": hash(f.feet()._seen),
		"the levelled ground": hash([Levelling.pads, Levelling.stands]), "the terraces": hash(Terraces.mark()), "how wide a lane is": hash(f.plots.half_w), "the stairs": hash(f.stairs().gaps() if Terraces.some else []),
		"the salt pans": hash(SaltPans.list.map(func(s): return s.at)), "the goat pens": hash(Goats.list.map(func(s): return s.at))}


## Which parts are not what they were when it was saved? (An older save says only that something is.)
static func others(was: Dictionary, now: Dictionary) -> Array:
	return now.keys().filter(func(k): return was.get(k) != now[k]) if not was.is_empty() else ["something (this save does not say what)"]


## Into the log, once for each answer: were the save's ways taken over, and if not, why?
static func tell(what: String, words: String) -> void:
	if said.get(what + "_why", "") != words:
		said[what + "_why"] = words
		print("Kept ways: ", words)


## The walking map has just been made: are these its ways?
static func give_land(f: PlotField) -> void:
	if land.is_empty():
		return
	var now := land_parts(f, int(f._walk.walk_key))
	if hash(now.values()) != int(land.key):
		if f._frames_up > 5:                                    # (before that the town is not whole yet, and what it says would be wrong)
			tell("land", "none of %d ways on foot and by cart taken from the save: another now: %s" % [land.ways.size(), ", ".join(PackedStringArray(others(land.get("of", {}), now)))])
		return
	for k in land.ways:
		if not f._land_ways.has(k):
			f._land_ways[k] = land.ways[k]
			f._way_ends[k] = land.ends[k]
			f._way_unsure[k] = land.ends[k]
			if land.near.has(k):
				f._led_near[k] = land.near[k]
	f.efforts_known(land.effort, land.ways)
	said["land"] = land.ways.size()
	tell("land", "%d ways on foot and by cart taken from the save" % land.ways.size())
	land = {}


## One number for a thing made of plain values. How something points ("..yaw") counts to half a degree only: that comes out of a turned model and differs in its last digits from load to
## load; places, courses and hours do not. What cannot be written down is left out.
static func number(v: Variant) -> int:
	return hash(_plain(v))


static func _plain(v: Variant, named := "") -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			return roundi(v * (100.0 if named.ends_with("yaw") else 10000.0)) if is_finite(v) else str(v)
		TYPE_ARRAY:
			return v.map(func(x): return _plain(x))
		TYPE_DICTIONARY:
			var ks: Array = v.keys()
			ks.sort_custom(func(a, b): return str(a) < str(b))
			return ks.filter(func(k): return not typeof(v[k]) in [TYPE_CALLABLE, TYPE_OBJECT]).map(func(k): return [k, _plain(v[k], str(k))])
		TYPE_CALLABLE, TYPE_OBJECT:
			return null
	return v
