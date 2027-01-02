class_name Music
extends Node
## N12: a few old recordings, one at a time with minutes of quiet between, soft at both ends, silent while the game is paused.
## MUS2: the first piece is a chance one, then down the list and round again: each has its turn before one comes back.
## Numbers and the list: data/music.json. Who plays: data/credits.json and godot/music/. It reads the clock only to know of a pause.
## DEMO-MUSIC1: skip to the next piece, take a piece out of the round for good (kept in user://sound.json) and put it back,
## play one now. The name on screen and the list in the Menu: scripts/music_screen.gd.

signal began(i: int)                 # a piece starts (its number in cfg.pieces)
signal changed                       # a piece was taken out or put back

const FILE := "user://sound.json"
var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/music.json"))
var on := true
var volume := 0.7                    # the slider, 0 to 1
var player: AudioStreamPlayer
var at := -1                         # the piece that plays, or played last
var sounding := false                # a piece is under way (also while it waits through a pause)
var quiet := 0.0                     # seconds of quiet still to go
var held := 1.0                      # 1 = heard, 0 = hushed (pause, switched off)
var removed := {}                    # the file names taken out of the round: never played by themselves
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	name = "Music"
	on = bool(cfg.on)
	volume = float(cfg.volume)
	var was := kept()                        # the player's choice, not the saved town's (as Quality does)
	on = bool(was.get("on", on))
	volume = clampf(float(was.get("volume", volume)), 0.0, 1.0)
	for f in was.get("removed", []):
		removed[str(f)] = true
	if bool(cfg.chance_start):               # (real chance, not the seed's: another piece each time he plays)
		_rng.randomize()
		at = _rng.randi() % (cfg.pieces as Array).size()
	_rng.seed = int(cfg.seed)
	quiet = float(cfg.first_wait)
	player = AudioStreamPlayer.new()
	player.finished.connect(over)
	add_child(player)


func _exit_tree() -> void:                  # (or the piece still playing is counted as left in use when the game closes)
	player.stop()
	player.stream = null


func set_on(v: bool) -> void:
	on = v
	if on and not sounding:
		quiet = float(cfg.back_wait)
	_keep()


func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	_loudness()
	_keep()


func _keep() -> void:
	keep({"on": on, "volume": volume, "removed": removed.keys()})


func count() -> int:
	return (cfg.pieces as Array).size()


func file_of(i: int) -> String:
	return str(cfg.pieces[i].file).get_file()


func is_in(i: int) -> bool:
	return not removed.has(file_of(i))


## Skip: the piece that plays stops, and the next one in the round begins at once (softly, as every piece begins).
func skip() -> void:
	if sounding:
		player.stop()
		sounding = false
	_start()


## Taken out of the round for good (until put back). If it is playing, the next one begins.
func remove(i: int) -> void:
	removed[file_of(i)] = true
	_keep()
	changed.emit()
	if sounding and i == at:
		skip()


func put_back(i: int) -> void:
	removed.erase(file_of(i))
	_keep()
	changed.emit()


## From the list: this one now, even if it was taken out; the round goes on after it. It switches the music on.
func play(i: int) -> void:
	if not on:
		set_on(true)
	if sounding:
		player.stop()
		sounding = false
	at = (i - 1 + count()) % count()
	_start(true)


## What the player chose for the music and (SOUND1) for the sound of the place: one file for both.
static func kept() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	return d if d is Dictionary else {}


static func keep(what: Dictionary) -> void:
	var all := kept()
	all.merge(what, true)
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(all))


func _process(delta: float) -> void:
	step(delta, GameClock.paused())


## So many seconds go by (on its own for the rule test).
func step(delta: float, paused: bool) -> void:
	var heard := on and not paused
	held = move_toward(held, 1.0 if heard else 0.0, delta / maxf(float(cfg.hush), 0.01))
	if sounding:
		if held <= 0.0:
			if on:
				player.stream_paused = true      # a pause: the piece waits where it is
			else:
				player.stop()
				sounding = false
		else:
			player.stream_paused = false
		_loudness()
	elif heard:
		quiet -= delta
		if quiet <= 0.0:
			_start()


func _start(any := false) -> void:
	var n := count()
	var next := -1
	for k in n:
		var i := (at + 1 + k) % n
		if any or is_in(i):
			next = i
			break
	if next < 0:                              # every piece taken out: the music stays quiet
		quiet = float(cfg.first_wait)
		return
	at = next
	player.stream = load(str(cfg.pieces[at].file))
	held = 1.0
	sounding = true
	player.stream_paused = false
	_loudness()                               # silent at its first moment: no click
	player.play()
	began.emit(at)


## The piece is through: some minutes of quiet.
func over() -> void:
	sounding = false
	var q: Array = cfg.quiet_minutes
	quiet = _rng.randf_range(float(q[0]), float(q[1])) * 60.0


## Slider, pause and the soft ends together, as a share of full sound.
func gain(pos: float, length: float) -> float:
	var soft := clampf(minf(pos / float(cfg.fade_in), (length - pos) / float(cfg.fade_out)), 0.0, 1.0)
	return volume * volume * held * soft      # (squared: the ear hears the slider's middle as the middle)


func _loudness() -> void:
	if player.stream == null or not sounding:
		return
	var g := gain(player.get_playback_position(), player.stream.get_length())
	player.volume_db = linear_to_db(maxf(g, 0.00001)) + float(cfg.pieces[at].gain_db)
