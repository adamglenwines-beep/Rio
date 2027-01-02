class_name PlacePlayer
extends Node
## SOUND1: plays what PlaceSound finds round the view. Soft at both ends, never cut; a sound that is silent has no player going. In a pause only sea and wind go on; faster than normal too: the rest belongs
## to hands and hours. While a piece of music plays all of it steps back a little. Slider and switch: the Menu, kept in user://sound.json beside the music's. Numbers: data/place_sound.json.

const GOES_ON := ["cove", "open", "far", "wind"]     # what a pause and the fast speeds leave
const LOOPS := ["cove", "open", "far", "wind", "cicadas", "crickets", "people"]

var cfg := {}
var rules: PlaceSound
var music: Music = null
var on := true
var volume := 0.7
var held := 1.0                        # 1 = heard, 0 = switched off
var back := 0.0                        # 0 to 1: how far it has stepped back for the music
var still := 0.0                       # 0 to 1: how far it has gone down for a pause
var hands := 1.0                       # 0 to 1: how much of what belongs to hands and hours is heard (0 in a pause and faster than normal)
var loops := {}                        # sound -> {"g": how strong now (0 to 1), "p": [players]}
var spots := {}                        # key of a spot -> {"kind", "p": player, "g", "wait": seconds to the next phrase, "n": turns, "near", "at"}
var ringing := {}                      # the bell: {"p", "g", "near", "first"}
var us := 0.0                          # microseconds a picture, on average (for the timing)
var looking := true                    # (a test does the looking by itself)
var _pic := 0
var _rng := RandomNumberGenerator.new()
var _files := {}


func _init() -> void:
	name = "PlaceSounds"
	PlaceSound.ready()
	cfg = PlaceSound.cfg
	on = bool(cfg.on)
	volume = float(cfg.volume)
	var kept := Music.kept()
	on = bool(kept.get("place_on", on))
	volume = clampf(float(kept.get("place_volume", volume)), 0.0, 1.0)
	held = 1.0 if on else 0.0
	_rng.seed = int(cfg.seed)


func setup(f, m: Music) -> void:
	rules = PlaceSound.new(f)
	music = m
	for k in cfg.mix:                                          # all files now, while the game starts (46 ms in all): fetched when first heard, one costs up to 12 ms in the middle of a picture
		if cfg.mix[k] is Dictionary:
			for n in cfg.mix[k].files:
				_file(str(n), k in LOOPS)
	for k in cfg.bell.kinds:
		_file(str(cfg.bell.kinds[k]), false)


func _exit_tree() -> void:                  # (or what still plays is counted as left in use when the game closes)
	for p in find_children("*", "", true, false):
		if p is AudioStreamPlayer or p is AudioStreamPlayer3D:
			p.stop()
			p.stream = null
	_files = {}
	loops = {}
	spots = {}
	ringing = {}


func set_on(v: bool) -> void:
	on = v
	Music.keep({"place_on": on})


func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	Music.keep({"place_volume": volume})


func _process(delta: float) -> void:
	var t := Time.get_ticks_usec()
	_pic += 1
	if looking and rules != null and (on or held > 0.0) and _pic % int(cfg.every) == 0:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var mid: Vector3 = cam.cur_target if "cur_target" in cam else cam.global_position - cam.global_basis.z * 40.0
			rules.look(mid, cam.global_position)
	step(delta, GameClock.times())
	us = lerpf(us, Time.get_ticks_usec() - t, 0.02)


## So many seconds go by at this speed of the game (on its own for the rule test).
func step(delta: float, times: float) -> void:
	var hush := delta / maxf(0.01, float(cfg.hush))
	held = move_toward(held, 1.0 if on else 0.0, hush)
	still = move_toward(still, 1.0 if times <= 0.0 else 0.0, hush)
	hands = move_toward(hands, 1.0 if times > 0.0 and times <= 1.0 else 0.0, hush)
	back = move_toward(back, 1.0 if music != null and music.sounding and music.held > 0.0 else 0.0, delta / float(cfg.music_s))
	var all := volume * volume * held * db_to_linear(float(cfg.db) + back * float(cfg.music_db) + still * float(cfg.pause_db))
	for k in LOOPS:
		_loop(k, float(rules.level.get(k, 0.0)) if rules != null else 0.0, all * (1.0 if k in GOES_ON else hands), delta)
	_points(all * hands, delta)
	_ring(all * hands, delta)


# ---------------------------------------------------------------- what goes on

func _loop(k: String, want: float, all: float, delta: float) -> void:
	var L: Dictionary = loops.get(k, {})
	if L.is_empty():
		if want < 0.004 or all <= 0.0:
			return
		L = {"g": 0.0, "p": []}
		loops[k] = L
		for f in cfg.mix[k].files:
			var p = AudioStreamPlayer.new() if k != "people" else _at_a_place()
			p.stream = _file(str(f), true)
			p.volume_db = -80.0
			add_child(p)
			p.play(_rng.randf() * p.stream.get_length() * 0.95)
			L.p.append(p)
	L.g = move_toward(float(L.g), want, delta / float(cfg.mix[k].s))
	var loud: float = float(L.g) * all * db_to_linear(float(cfg.mix[k].db)) / sqrt((L.p as Array).size())
	for p in L.p:
		p.volume_db = linear_to_db(maxf(loud, 0.0001))
		if k == "people" and rules.level.has("_people_at"):
			p.global_position = rules.level["_people_at"]
	if (float(L.g) <= 0.0 and want < 0.004) or all <= 0.0:        # (silent by now: nothing is cut)
		for p in L.p:
			_away(p)
		loops.erase(k)


# ---------------------------------------------------------------- what is at a place

func _points(all: float, delta: float) -> void:
	var here := {}
	if rules != null:
		for s in rules.spots:
			here[s.key] = true
			if not spots.has(s.key):
				if all <= 0.0:
					continue
				var first: Array = cfg[_of(s.kind)].get("first", [0.0, 1.5])     # (DEMO-SOUNDS1: the shore's gulls let one wait a while first)
				spots[s.key] = {"kind": s.kind, "p": null, "g": 0.0, "wait": _rng.randf_range(float(first[0]), float(first[1])), "n": _rng.randi() % 3, "near": 0.0, "at": s.at}
			spots[s.key].merge({"kind": s.kind, "near": s.near, "at": s.at}, true)
	for key in spots.keys():
		var P: Dictionary = spots[key]
		var kind := str(P.get("plays", P.kind))
		P.g = move_toward(float(P.g), float(P.near) if here.has(key) and all > 0.0 else 0.0, delta / float(cfg.mix[kind].s))
		if P.p != null:
			P.p.volume_db = linear_to_db(maxf(float(P.g) * all * db_to_linear(float(cfg.mix[kind].db) + float(P.get("vary", 0.0))), 0.0001))
			P.p.global_position = P.at
			if not P.p.playing or float(P.g) <= 0.0 or all <= 0.0:
				_away(P.p)
				P.p = null
				var gap: Array = cfg[_of(str(P.kind))].gap
				P.wait = _rng.randf_range(float(gap[0]), float(gap[1]))
		elif not here.has(key) or all <= 0.0:
			spots.erase(key)
		else:
			P.wait = float(P.wait) - delta
			if float(P.wait) <= 0.0:
				_phrase(P)


## The part of data/place_sound.json that says how often a kind of spot sounds.
static func _of(kind: String) -> String:
	return {"hooves": "hooves", "gulls": "gulls", "shore_gulls": "shore_gulls"}.get(kind, "work")


## Some blows, some steps, some calls: another take than the one before.
func _phrase(P: Dictionary) -> void:
	P.n = int(P.n) + 1
	P["plays"] = "saw" if P.kind == "wood" and int(P.n) % int(cfg.work.saw) == 0 else P.kind
	var files: Array = cfg.mix[P.plays].files
	var i := _rng.randi() % files.size()
	if files.size() > 1 and str(files[i]) == str(P.get("last", "")):
		i = (i + 1) % files.size()
	P["last"] = files[i]
	P.p = _at_a_place()
	P.p.stream = _file(str(files[i]), false)
	P.p.volume_db = -80.0                                      # (its loudness comes with the next picture, softly)
	var D: Dictionary = cfg[_of(str(P.kind))]
	if D.has("pitch"):                                         # DEMO-SOUNDS1: each call a little higher or lower, a little louder or softer
		P.p.pitch_scale = _rng.randf_range(float(D.pitch[0]), float(D.pitch[1]))
	P["vary"] = _rng.randf_range(float(D.vary[0]), float(D.vary[1])) if D.has("vary") else 0.0
	P.g = 0.0
	add_child(P.p)
	P.p.global_position = P.at
	P.p.play()


func _ring(all: float, delta: float) -> void:
	if rules != null and not rules.bell.is_empty():
		var b := rules.take_bell()
		if ringing.is_empty() and all > 0.0 and float(b.near) > 0.0:
			var p := _at_a_place()
			p.stream = _file(str(b.file), false)
			ringing = {"p": p, "g": 1.0, "near": b.near, "first": b.first, "at": b.at}
			p.volume_db = -80.0
			add_child(p)
			p.global_position = b.at
			p.play()
	if ringing.is_empty():
		return
	if rules != null and not ringing.first:                    # (who turns away from it while it rings hears it from further off)
		ringing.near = move_toward(float(ringing.near), PlaceSound.near(rules.ear.distance_to(ringing.at), cfg.bell), delta / float(cfg.mix.people.s))
	ringing.g = move_toward(float(ringing.g), 1.0 if all > 0.0 else 0.0, delta / float(cfg.mix.bell.s))
	var loud: float = float(ringing.near) * float(ringing.g) * all * db_to_linear(float(cfg.mix.bell.db) + (float(cfg.bell.first_db) if ringing.first else 0.0))
	ringing.p.volume_db = linear_to_db(maxf(loud, 0.0001))
	if not ringing.p.playing or all <= 0.0:
		_away(ringing.p)
		ringing = {}


# ---------------------------------------------------------------- players

## A player at a spot of the map: the engine only puts it to its side; how loud it is, is worked out here.
func _at_a_place() -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	p.attenuation_filter_db = 0.0
	p.panning_strength = float(cfg.pan)
	p.max_db = 6.0
	return p


func _away(p: Node) -> void:
	p.stop()
	p.stream = null
	p.queue_free()


func _file(n: String, goes_round: bool) -> AudioStream:
	if not _files.has(n):
		var s: AudioStreamOggVorbis = load("res://sounds/%s.ogg" % n)
		s.loop = goes_round
		_files[n] = s
	return _files[n]
