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
	"res://data/sea_traffic.json", "res://data/comes_in.json", "res://data/sea_lanes.json"]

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
		out["land"] = {"key": land_key(f, int(f._walk.walk_key)), "ways": f._land_ways.duplicate(), "near": f._led_near.duplicate(), "ends": f._way_ends.duplicate(), "effort": f._efforts.duplicate()}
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
		_rules[k] = hash(files.map(func(p): return FileAccess.get_md5(p)))
	return _rules[k]


static func land_key(f: PlotField, walk_key: int) -> int:
	return hash([rules(LAND_RULES), PlotField.land, PlotField.hill, walk_key, f.feet().blocks_key(), f.feet()._seen, Levelling.pads, Levelling.stands, Terraces.mark(), f.plots.half_w,
		f.stairs().gaps() if Terraces.some else [], SaltPans.list.map(func(s): return s.at)])


## The walking map has just been made: are these its ways?
static func give_land(f: PlotField) -> void:
	if land.is_empty() or land_key(f, int(f._walk.walk_key)) != int(land.key):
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
