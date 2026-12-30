class_name FreezeLog
extends RefCounted
## Plan Q1 (v1.216): a log of every freeze, written while the game is played. Measuring only: nothing here
## changes the game. Numbers in data/freeze_log.json.
##
## The game marks what happens (cause), times its main parts (part), and counts its redraws (redraw).
## main.gd calls frame() at the top of every frame: if the time since the last frame was over the limit,
## one line goes to the log with everything gathered since then; then the frame's gathering starts again.
## Lines are kept in memory and written out every few seconds and on quitting (flush), never in the
## middle of a frame being timed.

static var cfg := {}
static var on := true
static var _causes := {}            # cause -> frames it still counts for (a redraw can come a frame or two after its cause)
static var viewport := RID()        # the game's viewport, to measure the time spent drawing each picture
static var _pre := 0                # usec: drawing the picture began (RenderingServer.frame_pre_draw)
static var _post := 0               # usec: drawing the picture ended (frame_post_draw)
static var _hooked := false
static var _begun := 0              # usec: this picture's turn began (SceneTree.process_frame). SMOOTH1: whoever waits for the next picture goes on then, before anybody's _process: that was hidden in 'the rest'
static var _parts_then := 0         # ... and what the parts came to until then
static var _parts := {}            # part -> microseconds this frame
static var _redraws := 0
static var _replans := 0
static var _last := 0              # Time.get_ticks_usec() at the last frame
static var _lines := PackedStringArray()
static var _file := ""
static var _flush_t := 0.0
static var _minute_t := 0.0
static var _since := 0             # usec: the game opened, or a save loaded
static var _frames := 0            # (SMOOTH1: of these and the next two only what was counted: no loads, and only with the game in front)
static var _all := 0
static var _sum_ms := 0.0
static var _worst_ms := 0.0
static var _script_ms := 0.0
static var stats := Callable()     # () -> Dictionary of counts (main.gd sets it)
static var freezes := 0            # lines written for freezes this session (for tests)
static var last_line := ""         # the last freeze line (for tests)
static var cost_us := 0            # what frame() itself took the last time (for tests)
static var cost_sum := 0           # all frames' frame() time, and how many (for tests)
static var cost_n := 0
static var recent := PackedStringArray()   # the last freeze lines (for tests)

## SMOOTH1 (30 Dec 2026): how smooth it was. Each picture's time goes into a row of narrow boxes (box_ms wide): one write a picture, and the usual picture and the slowest 5% can be read from the boxes at any time.
const BOXES := 1000
static var _boxes := PackedInt32Array()     # this minute's pictures
static var _of := {}                        # speed -> {"boxes", "n", "ms", "stops", "worst"} since the last sum
static var _made_of := {}                   # what the stops were made of -> [how many, ms] since the last sum
static var _minute_stops := 0
static var _loading_ms := 0.0               # loads and the opening of the game, told apart: they are no stops
static var _last_ones := PackedFloat32Array()   # the last pictures, round and round, for the counter on the screen
static var _last_at := 0
static var _last_full := false
static var _version := ""                   # of the game, as the last picture told it
static var away := false                    # another window is in front (main.gd says so): such pictures say nothing about how the game feels
static var _sum_from := ""
static var _lately := ""                    # what happened last, and when: work that is spread over the next seconds stops the game long after its cause
static var _lately_t := 0


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/freeze_log.json"))
		_boxes.resize(BOXES)
		_last_ones.resize(int(cfg.counter_pictures))
		on = bool(cfg.on) and (bool(cfg.get("web", false)) or not OS.has_feature("web"))


static func _on_pre_draw() -> void:
	_pre = Time.get_ticks_usec()


static func _on_post_draw() -> void:
	_post = Time.get_ticks_usec()


static func _on_begin() -> void:
	_begun = Time.get_ticks_usec()
	_parts_then = 0
	for p in _parts:
		_parts_then += int(_parts[p])


## The log's file for this session, started once; older sessions' files beyond `keep` are deleted.
static func start(version: String) -> void:
	ready()
	if not _hooked:
		_hooked = true
		(Engine.get_main_loop() as SceneTree).process_frame.connect(_on_begin)
		RenderingServer.frame_pre_draw.connect(_on_pre_draw)      # A4: named functions, never "func(): ..." here. The drawing engine is taken down
		RenderingServer.frame_post_draw.connect(_on_post_draw)    # after the scripts, and a nameless function it still holds then crashes the game while it closes
	if not on or _file != "":
		return
	var folder := str(cfg.folder)
	DirAccess.make_dir_recursive_absolute(folder)
	var names := []
	var d := DirAccess.open(folder)
	if d != null:
		for f in d.get_files():
			if f.begins_with("freeze-") and f.ends_with(".log"):
				names.append(f)
	names.sort()
	while names.size() >= int(cfg.keep):
		DirAccess.remove_absolute(folder + "/" + str(names.pop_front()))
	var t := Time.get_datetime_dict_from_system()
	_file = folder + "/freeze-%04d%02d%02d-%02d%02d%02d.log" % [t.year, t.month, t.day, t.hour, t.minute, t.second]
	_lines.append("Freeze log of %s, started %s. A line for every frame over %d ms, and one every %d s. Times in ms." % [version + (", the program of its own" if OS.has_feature("template") else ""), Time.get_datetime_string_from_system(), int(cfg.limit_ms), int(cfg.every_s)])
	_since = Time.get_ticks_usec()
	_last = _since
	_sum_from = Time.get_time_string_from_system()
	cause("the game opens")


## The time that so many of all pictures (a share: 0.5 = the usual one, 0.95 = all but the slowest 5%) stayed under, from the boxes.
static func under(boxes: PackedInt32Array, n: int, share: float) -> float:
	var left := int(n * share)
	for i in BOXES:
		left -= boxes[i]
		if left < 0:
			return (i + 0.5) * float(cfg.box_ms)
	return BOXES * float(cfg.box_ms)


## "a usual picture 41.0 ms (24 a second), the slowest 5% over 52.0 (19 a second, 79% of the usual pace), stops over 100 ms: 3"
static func how_smooth(boxes: PackedInt32Array, n: int, stops: int) -> String:
	var u := under(boxes, n, 0.5)
	var s := under(boxes, n, 0.95)
	return "a usual picture %.1f ms (%.0f a second), the slowest 5%% over %.1f (%.0f a second, %.0f%% of the usual pace), stops over %d ms: %d" % [u, 1000.0 / u, s, 1000.0 / s, 100.0 * u / s, int(cfg.limit_ms), stops]


## The slowest 5% of the last pictures, as pictures a second (0 = nothing counted yet): the counter in Menu, Graphics. Asked twice a second, and only while the counter is shown.
static func slowest_now() -> int:
	var L := _last_ones.slice(0, _last_ones.size() if _last_full else _last_at)
	if not on or L.is_empty():
		return 0
	L.sort()
	return roundi(1000.0 / maxf(0.1, L[int(L.size() * 0.95)]))


## How smooth it was since the last sum, one line for each speed. Written when a town is left: another one is loaded, or the game closes (then these are the last lines of the file).
static func sum(version: String) -> void:
	if not on or _of.is_empty():
		return
	var head := "%s | %s | SUM since %s (loading, %.0f s, not counted)" % [Time.get_time_string_from_system(), version, _sum_from, _loading_ms / 1000.0]
	for speed in cfg.speeds:
		if _of.has(speed):
			var o: Dictionary = _of[speed]
			_lines.append("%s | %s, %.1f minutes: %s, the longest %.0f ms" % [head, str(cfg.speeds[speed]), o.ms / 60000.0, how_smooth(o.boxes, o.n, o.stops), o.worst])
	var ks := _made_of.keys()
	ks.sort_custom(func(a, b) -> bool: return _made_of[a][1] > _made_of[b][1])
	if not ks.is_empty():
		_lines.append("%s | the stops, by what took longest in them: %s" % [head, ", ".join(ks.slice(0, int(cfg.sum_most)).map(func(k) -> String: return "%s: %d, %.1f s" % [k, _made_of[k][0], _made_of[k][1] / 1000.0]))])
	_of = {}
	_made_of = {}
	_loading_ms = 0.0
	_last_at = 0
	_last_full = false
	_sum_from = Time.get_time_string_from_system()


static func _since_lately() -> bool:
	return _lately != "" and Time.get_ticks_msec() - _lately_t < int(cfg.lately_s) * 1000


## One picture, counted.
static func _count(ms: float, speed: String) -> void:
	if away:
		return
	if _causes.has("a load") or _causes.has("a new game") or _causes.has("the game opens"):
		_loading_ms += ms
		return
	var i := clampi(int(ms / float(cfg.box_ms)), 0, BOXES - 1)
	_boxes[i] += 1
	_frames += 1
	_sum_ms += ms
	_worst_ms = maxf(_worst_ms, ms)
	if not _of.has(speed):
		var b := PackedInt32Array()
		b.resize(BOXES)
		_of[speed] = {"boxes": b, "n": 0, "ms": 0.0, "stops": 0, "worst": 0.0}
	var o: Dictionary = _of[speed]
	o.boxes[i] += 1
	o.n += 1
	o.ms += ms
	if ms > o.worst:
		o.worst = ms
	if ms > float(cfg.limit_ms):
		o.stops += 1
		_minute_stops += 1
	_last_ones[_last_at] = ms
	_last_at += 1
	if _last_at >= _last_ones.size():
		_last_at = 0
		_last_full = true


## Something happened that may make this frame slow ("end of day", "a plot approved", ...).
static func cause(what: String) -> void:
	if on:
		_lately = what
		_lately_t = Time.get_ticks_msec()
		_causes[what] = int(cfg.get("cause_frames", 3))


## Adds the time since `since` (Time.get_ticks_usec()) to a part; returns now, to carry on from.
## O4 (28 Dec 2026): a part measured inside another one counts for itself only, not for both (the families' day was told twice over).
static func part(name: String, since: int) -> int:
	var t := Time.get_ticks_usec()
	if on:
		var inside := 0
		while not _spans.is_empty() and _spans[-1][0] >= since:
			inside += int((_spans.pop_back() as Array)[1])
		_spans.append([since, t - since])
		_parts[name] = int(_parts.get(name, 0)) + maxi(0, t - since - inside)
	return t


static var _spans := []            # this frame's parts so far, as [when it began, how long]: only those that lie in no other


## V3 (25 Dec 2026), for the timing script tests/qa/freezes.gd only: smaller pieces than the parts above, in the game's own computing time, so
## that other programs on the same machine do not count. Off in play, where now() and fine() do next to nothing.
static var fine_on := false
static var _apart := int(ProjectSettings.get_setting("rendering/driver/threads/thread_model", 1)) == 2
static var _linux := OS.get_name() == "Linux"
static var fine_parts := {}
static var usual := {}             # O4: part -> microseconds in all pictures under the limit, and how many those were
static var usual_n := 0

static func now() -> int:
	if not fine_on:
		return 0
	var f := FileAccess.open("/proc/self/schedstat", FileAccess.READ) if _linux else null     # (FPS2: elsewhere there is no such file, and asking for it thirty times a picture was measured along) (Linux: how long the game's main thread has really been computing, in ns)
	return int(f.get_line().get_slice(" ", 0)) / 1000 if f != null else Time.get_ticks_usec()


static func fine(name: String, since: int) -> int:
	if not fine_on:
		return 0
	var t := now()
	fine_parts[name] = int(fine_parts.get(name, 0)) + t - since
	return now()


## A whole redraw ran; `replanned` = it planned the plots again.
static func redraw(replanned: bool) -> void:
	if on:
		_redraws += 1
		_replans += 1 if replanned else 0


## A save was loaded, or a new game begun: the minutes are counted again from here, and the town that is left gets its sum (SMOOTH1).
static func loaded() -> void:
	sum(_version)
	_new_minute()
	_since = Time.get_ticks_usec()


static func _new_minute() -> void:
	_minute_t = 0.0
	_boxes.fill(0)
	_minute_stops = 0
	_all = 0
	_frames = 0
	_sum_ms = 0.0
	_worst_ms = 0.0
	_script_ms = 0.0


static func _counts() -> String:
	var c: Dictionary = stats.call() if stats.is_valid() else {}
	var parts := PackedStringArray()
	for k in c:
		parts.append("%s %s" % [k, str(c[k])])
	return ", ".join(parts)


## Called at the top of every frame. day, speed: the game's, for the line.
static func frame(day: int, speed: String, version: String, delta: float) -> void:
	if not on:
		return
	var t0 := Time.get_ticks_usec()
	_version = version
	if _last == 0:
		_last = t0
	var ms := float(t0 - _last) / 1000.0
	var update_ms := float(_pre - _last) / 1000.0 if _pre > _last else -1.0     # the last frame: its update (the scripts) ran from its top to the start of drawing,
	var draw_ms := float(_post - _pre) / 1000.0 if _post >= _pre and _pre > _last else 0.0   # then the picture was drawn
	_last = t0
	_count(ms, speed)
	_script_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var card_ms := 0.0                                        # the graphics card's own time (it works alongside, so it is not added to the sum)
	if viewport.is_valid() and not _apart:                     # (FPS2: with the engine drawing on a thread of its own this question would make the two wait for each other)
		card_ms = RenderingServer.viewport_get_measured_render_time_gpu(viewport)
	_all += 1
	if ms > float(cfg.limit_ms):
		var plist := PackedStringArray()
		var summed := 0.0
		var all := 0
		for p in _parts:
			all += int(_parts[p])
		var early := _begun > _post and _begun <= t0           # (the parts of what had waited for this picture are told by their own names)
		var in_parts := (_parts_then if early else all) / 1000.0
		var waited := maxf(0.0, (t0 - _begun - (all - _parts_then)) / 1000.0) if early else 0.0
		for p in cfg.parts:
			if int(_parts.get(p, 0)) >= 500:                          # (O4: under half a millisecond says nothing)
				plist.append("%s %.0f" % [p, float(_parts[p]) / 1000.0])
				summed += float(_parts[p]) / 1000.0
		for p in _parts:                                     # any part not in the list
			if not (cfg.parts as Array).has(p) and int(_parts[p]) >= 500:
				plist.append("%s %.0f" % [p, float(_parts[p]) / 1000.0])
				summed += float(_parts[p]) / 1000.0
		if update_ms >= 0.0:                                  # the frame's update outside the parts above (a part done while handling a click falls outside the update)
			var other := maxf(0.0, update_ms - in_parts)
			if other >= 0.5:
				plist.append("other game scripts %.0f" % other)
				summed += other
		if draw_ms >= 0.5:
			plist.append("drawing the picture %.0f" % draw_ms)
			summed += draw_ms
		if waited >= 0.5:
			plist.append("work that waited for the next picture %.0f" % waited)
			summed += waited
		plist.append("the rest (input, the engine, waiting) %.0f" % maxf(0.0, ms - summed))
		plist.append("(the graphics card's own time, alongside: %.0f)" % card_ms)
		last_line = "%s | %s | day %d, speed %s | FREEZE %.0f ms | set off by: %s | redraws %d (%d planned the plots again) | %s | %s" % [
			Time.get_time_string_from_system(), version, day, speed, ms, " + ".join(PackedStringArray(_causes.keys())) if not _causes.is_empty() else "not known" + (", %.1f s after: %s" % [(Time.get_ticks_msec() - _lately_t) / 1000.0, _lately] if _since_lately() else ""),
			_redraws, _replans, ", ".join(plist), _counts()]
		if away:
			last_line += ", another window in front"
		_lines.append(last_line)
		if not away and not _causes.has("a load") and not _causes.has("the game opens"):
			var most := ""
			for p in plist:                                      # (the last one is the card's own time, alongside)
				if not p.begins_with("(") and (most == "" or float(p.get_slice(" ", p.get_slice_count(" ") - 1)) > float(most.get_slice(" ", most.get_slice_count(" ") - 1))):
					most = p
			most = most.left(most.rfind(" ")) + (" (%s)" % " + ".join(PackedStringArray(_causes.keys())) if not _causes.is_empty() else " (after: %s)" % _lately if _since_lately() else "")
			var y: Array = _made_of.get_or_add(most, [0, 0.0])
			y[0] += 1
			y[1] += ms
		recent.append(last_line)
		if recent.size() > 40:
			recent.remove_at(0)
		freezes += 1
	for c in _causes.keys():
		_causes[c] = int(_causes[c]) - 1
		if int(_causes[c]) <= 0:
			_causes.erase(c)
	if ms > float(cfg.limit_ms):                          # a cause is told once: with the freeze it set off
		_causes = {}
	if fine_on and ms <= float(cfg.limit_ms):                # (what an ordinary picture costs, for tests/qa/frozen_minutes.gd)
		for p in _parts:
			usual[p] = int(usual.get(p, 0)) + int(_parts[p])
		usual_n += 1
	_parts = {}
	_spans = []
	_redraws = 0
	_replans = 0
	_minute_t += delta
	_flush_t += delta
	if _minute_t >= float(cfg.every_s):
		_lines.append("%s | %s | day %d, speed %s | the last %.0f s: %s, average %.1f ms, worst %.0f ms, script %.1f ms a frame | %.1f minutes since the game was opened or a save loaded | %s" % [
			Time.get_time_string_from_system(), version, day, speed, _minute_t, "%d frames, %s" % [_frames, how_smooth(_boxes, _frames, _minute_stops)] if _frames > 0 else "no frame counted", _sum_ms / maxf(1.0, _frames), _worst_ms, _script_ms / maxf(1.0, _all),
			float(t0 - _since) / 60000000.0, _counts()])
		_new_minute()
	if _flush_t >= float(cfg.flush_s):
		_flush_t = 0.0
		flush()
	cost_us = Time.get_ticks_usec() - t0
	cost_sum += cost_us
	cost_n += 1
	_last += cost_us                                         # the log's own time is not the game's


## Writes the lines kept in memory to the file.
static func flush() -> void:
	if _lines.is_empty() or _file == "":
		return
	var f := FileAccess.open(_file, FileAccess.READ_WRITE if FileAccess.file_exists(_file) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	for l in _lines:
		f.store_line(l)
	f.close()
	_lines = PackedStringArray()


## The folder, as a path the computer's file browser opens.
static func folder_path() -> String:
	ready()
	return ProjectSettings.globalize_path(str(cfg.folder))


static func file_path() -> String:
	return ProjectSettings.globalize_path(_file) if _file != "" else ""
