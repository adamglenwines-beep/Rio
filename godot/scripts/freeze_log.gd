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
static var _parts := {}            # part -> microseconds this frame
static var _redraws := 0
static var _replans := 0
static var _last := 0              # Time.get_ticks_usec() at the last frame
static var _lines := PackedStringArray()
static var _file := ""
static var _flush_t := 0.0
static var _minute_t := 0.0
static var _since := 0             # usec: the game opened, or a save loaded
static var _frames := 0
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


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/freeze_log.json"))
		on = bool(cfg.on) and (bool(cfg.get("web", false)) or not OS.has_feature("web"))


static func _on_pre_draw() -> void:
	_pre = Time.get_ticks_usec()


static func _on_post_draw() -> void:
	_post = Time.get_ticks_usec()


## The log's file for this session, started once; older sessions' files beyond `keep` are deleted.
static func start(version: String) -> void:
	ready()
	if not _hooked:
		_hooked = true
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


## Something happened that may make this frame slow ("end of day", "a plot approved", ...).
static func cause(what: String) -> void:
	if on:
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


## A save was loaded: the minutes are counted again from here.
static func loaded() -> void:
	_since = Time.get_ticks_usec()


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
	if _last == 0:
		_last = t0
	var ms := float(t0 - _last) / 1000.0
	var update_ms := float(_pre - _last) / 1000.0 if _pre > _last else -1.0     # the last frame: its update (the scripts) ran from its top to the start of drawing,
	var draw_ms := float(_post - _pre) / 1000.0 if _post >= _pre and _pre > _last else 0.0   # then the picture was drawn
	_last = t0
	_frames += 1
	_sum_ms += ms
	_worst_ms = maxf(_worst_ms, ms)
	_script_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var card_ms := 0.0                                        # the graphics card's own time (it works alongside, so it is not added to the sum)
	if viewport.is_valid() and not _apart:                     # (FPS2: with the engine drawing on a thread of its own this question would make the two wait for each other)
		card_ms = RenderingServer.viewport_get_measured_render_time_gpu(viewport)
	if ms > float(cfg.limit_ms):
		var plist := PackedStringArray()
		var summed := 0.0
		var in_parts := 0.0
		for p in _parts:
			in_parts += float(_parts[p]) / 1000.0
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
		plist.append("the rest (input, the engine, waiting) %.0f" % maxf(0.0, ms - summed))
		plist.append("(the graphics card's own time, alongside: %.0f)" % card_ms)
		last_line = "%s | %s | day %d, speed %s | FREEZE %.0f ms | set off by: %s | redraws %d (%d planned the plots again) | %s | %s" % [
			Time.get_time_string_from_system(), version, day, speed, ms, " + ".join(PackedStringArray(_causes.keys())) if not _causes.is_empty() else "not known",
			_redraws, _replans, ", ".join(plist), _counts()]
		_lines.append(last_line)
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
		_lines.append("%s | %s | day %d, speed %s | the last %.0f s: %d frames, average %.1f ms, worst %.0f ms, script %.1f ms a frame | %.1f minutes since the game was opened or a save loaded | %s" % [
			Time.get_time_string_from_system(), version, day, speed, _minute_t, _frames, _sum_ms / maxf(1.0, _frames), _worst_ms, _script_ms / maxf(1.0, _frames),
			float(t0 - _since) / 60000000.0, _counts()])
		_minute_t = 0.0
		_frames = 0
		_sum_ms = 0.0
		_worst_ms = 0.0
		_script_ms = 0.0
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
