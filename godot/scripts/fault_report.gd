class_name FaultReport
extends CanvasLayer
## FR1 (Adam, 28 Dec 2026): a fault report with one key (F1). The picture is taken first, then a copy of the town in memory, then a small box asks for a
## few words while the game stands still. Enter keeps the report, Esc keeps nothing (until Enter nothing is written). One folder for each report in the
## game's own data folder: picture.jpg, town.save, report.txt. It takes none of the ten slots, leaves the autosave alone and does not touch which slot
## he saved to last. The Menu's button packs the new ones into one zip file; nothing is sent anywhere.
##
## Opening one:  godot --path godot -- --report=<a report's folder, or a zip file, or a zip file/the name of a report in it>
## loads its town, puts the camera there and stops the clock; the autosave is off for that run. The report's words are printed.
##
## main.gd adds this node as its last child: so it sees every key before the game's own screens do. Numbers and words: data/fault_report.json.

const PICTURE := "picture.jpg"
const TOWN := "town.save"
const TEXT := "report.txt"                # written last: a folder without it is no report
const PACKED := "packed.txt"              # put beside a report that is in a zip file

static var cfg := {}
static var asking := false                # the box is open: the game's own keys are off
static var delivered := []                # what the switches said when the game was first opened
static var opened := {}                   # the report this game was started with (--report)
static var show_file := Callable()        # (tests: instead of opening the folder)

var main: Node3D
var field: PlotField
var line: LineEdit
var last := ""                            # the folder of the report kept last
var cost := {}                            # what the last press of the key took, in ms (for tests)
var _box: Control
var _sign: PanelContainer
var _sign_t := 0.0
var _taken := {}                          # what was taken when the key was pressed
var _speed := ""
var _focus: Control
var _task := -1
var _down_at := Vector2.INF
var _light := ""                          # LOOK1: the light just kept, to be packed when it is written


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/fault_report.json"))
		LastActs.minutes = float(cfg.minutes)
		LastActs.most = int(cfg.most)


static func start(m: Node3D, f: PlotField) -> FaultReport:
	ready()
	var r := FaultReport.new()
	r.name = "FaultReport"
	r.layer = 80                                               # over everything, a question too
	r.main = m
	r.field = f
	m.add_child(r)
	if not opened.is_empty():
		f._speed_was = str(opened.speed)                          # the space bar lets it go on as he had it
	r._first.call_deferred()
	return r


func _first() -> void:
	for i in 3:
		if not is_inside_tree():                                   # (the scene is being built again: a load)
			return
		await get_tree().process_frame
	if is_inside_tree() and delivered.is_empty():
		delivered = _switches()


func _exit_tree() -> void:
	_settle()
	if asking:
		asking = false
		if Growth.speed == "paused":
			Growth.speed = _speed


func _settle() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


# ---------------------------------------------------------------- the key and the box

func _input(e: InputEvent) -> void:
	if e is InputEventKey:
		if OS.get_keycode_string(e.keycode) == str(cfg.key):
			if e.pressed and not e.echo and not asking:
				take()
			get_viewport().set_input_as_handled()
		elif asking:
			if e.pressed and e.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
				if not e.echo and _box != null:
					close(e.keycode != KEY_ESCAPE)
				get_viewport().set_input_as_handled()
			elif _box == null or e.keycode in [KEY_TAB, KEY_UP, KEY_DOWN]:
				get_viewport().set_input_as_handled()
		elif e.pressed and not e.echo and not (get_viewport().gui_get_focus_owner() is LineEdit) and e.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_BACKSPACE, KEY_Z, KEY_Y]:
			LastActs.did("key " + e.as_text_keycode())
	elif e is InputEventMouseButton and not asking and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_clicked(e)


## What the line for his words does not use of the keyboard stops here.
func _shortcut_input(e: InputEvent) -> void:
	if asking and e is InputEventKey:
		get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if asking and e is InputEventKey:
		get_viewport().set_input_as_handled()


## A click, for the list of what he did: the button's words, or the tool in hand and the place on the map.
func _clicked(e: InputEventMouseButton) -> void:
	var c := get_viewport().gui_get_hovered_control()
	if e.pressed:
		_down_at = e.position if c == null else Vector2.INF
		if c is BaseButton and not (c as BaseButton).disabled and e.button_index == MOUSE_BUTTON_LEFT:
			LastActs.did("button: " + _control_words(c))
	elif _down_at != Vector2.INF:
		var far := e.position.distance_to(_down_at) >= 6.0
		if not far or e.button_index == MOUSE_BUTTON_LEFT:
			var on = _ground(e.position)
			var from = _ground(_down_at) if far else null
			LastActs.did("%s%s, tool %s" % ["left" if e.button_index == MOUSE_BUTTON_LEFT else "right", " drag from %.1f, %.1f" % [from.x, from.y] if from != null else (" drag" if far else " click"), _tool()], on)
		_down_at = Vector2.INF


func _ground(at: Vector2):
	var g = main.cam.ground_under(at)
	return Vector2(g.x, g.z) if g != null else null


func _tool() -> String:
	return "%s (%s)" % [field.tool, field.place_kind] if field.tool == "place" else field.tool


static func _control_words(c: Control) -> String:
	var t := str(c.get("text")).strip_edges() if c.get("text") != null else ""
	var tip := c.tooltip_text.get_slice("\n", 0).left(70)
	return ("%s '%s' (%s)" % [c.name, t if t != "" else tip, c.get_class()]).replace("\n", " ")


## The key was pressed: the picture first, before anything opens over it; then the town as it is, in memory; then the box.
func take() -> void:
	if field == null or not SaveGame.pending.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	var tex := get_viewport().get_texture()
	var shot: Image = tex.get_image() if DisplayServer.get_name() != "headless" and tex != null else null
	var t1 := Time.get_ticks_usec()
	field.finish_day()                                          # (as a save does: never in the middle of a day's end)
	var town := SaveGame.collect(field, true)
	var t2 := Time.get_ticks_usec()
	_taken = {"shot": shot, "town": town, "facts": _facts(), "did": LastActs.lines()}
	asking = true
	_speed = Growth.speed
	Growth.speed = "paused"                                     # it stands still, and goes on at the speed it had
	if field.game_ui:
		field.game_ui.speed_show()
	main.cam.set_process(false)                                 # (the camera asks the keyboard itself: W, A, S, D would move it)
	_focus = get_viewport().gui_get_focus_owner()
	if Input.get_mouse_button_mask() == 0:
		_open()                                                   # else once he lets go of the mouse (_process), so that what he drags is not left hanging
	var t3 := Time.get_ticks_usec()
	cost = {"picture": (t1 - t0) / 1000.0, "town": (t2 - t1) / 1000.0, "rest": (t3 - t2) / 1000.0, "all": (t3 - t0) / 1000.0}


func _open() -> void:
	var dark := ColorRect.new()
	dark.name = "Box"
	dark.color = Color(0, 0, 0, float(cfg.dim))
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dark)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.add_child(mid)
	var p := PanelContainer.new()
	var sb := GameUI.panel_style(true)
	sb.bg_color.a = 1.0
	sb.set_content_margin_all(14)
	p.add_theme_stylebox_override("panel", sb)
	mid.add_child(p)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	p.add_child(row)
	row.add_child(_icon())
	line = LineEdit.new()
	line.name = "Words"
	line.placeholder_text = str(cfg.words.ask)
	line.max_length = int(cfg.longest)
	line.context_menu_enabled = false
	line.custom_minimum_size = Vector2(float(cfg.width), 38)
	line.add_theme_font_size_override("font_size", int(GameUI.cfg.sizes.heading))
	row.add_child(line)
	for k in [["Keep", " ✓  Enter ", str(cfg.words.keep_tip), true], ["Drop", " ×  Esc ", str(cfg.words.drop_tip), false]]:
		var b := GameUI.style_button(Button.new(), bool(k[3]))
		b.name = str(k[0])
		b.text = str(k[1])
		b.tooltip_text = str(k[2])
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(close.bind(bool(k[3])))
		row.add_child(b)
	_box = dark
	line.grab_focus()


func _icon() -> TextureRect:
	var i := TextureRect.new()
	i.texture = load(str(cfg.icon))
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	i.custom_minimum_size = Vector2.ONE * float(cfg.icon_size)
	i.modulate = GameUI.col("heading")
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


## The box goes; the game goes on. `keep`: the report is written, beside the game.
func close(keep: bool) -> void:
	if _box == null:
		return
	var words := line.text.strip_edges()
	remove_child(_box)
	_box.queue_free()
	_box = null
	line = null
	asking = false
	main.cam.set_process(true)
	if Growth.speed == "paused":
		Growth.speed = _speed
	if field.game_ui:
		field.game_ui.speed_show()
	if is_instance_valid(_focus) and _focus.is_visible_in_tree():
		_focus.grab_focus()
	_focus = null
	if keep:
		_settle()
		last = _new_folder()
		_task = WorkerThreadPool.add_task(_write.bind(last, words, _taken))
	_taken = {}


## LOOK1: "Keep this" of the light sliders: a report like the others (picture, town, words), with more pictures beside it (file name -> picture). When it
## is written it is packed by itself, and its folder opens.
func keep_light(shot: Image, more: Dictionary) -> void:
	if field == null or asking or not SaveGame.pending.is_empty():
		return
	_settle()
	field.finish_day()
	last = _new_folder()
	_light = last
	var words := "the light he likes: " + (LightSet.told() if LightSet.moved() else "as delivered")
	_task = WorkerThreadPool.add_task(_write.bind(last, words, {"shot": shot, "more": more, "town": SaveGame.collect(field, true), "facts": _facts(), "did": LastActs.lines()}))


func _process(delta: float) -> void:
	if asking and _box == null and Input.get_mouse_button_mask() == 0:
		_open()
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		_settle()
		var ok := is_report(last)
		if ok:
			LastActs.did("kept a fault report")
		if ok and _light == last:
			pack([last], "light")                                    # LOOK1: at once, and by itself
		else:
			say(str(cfg.words.kept if ok else cfg.words.failed))
		_light = ""
	if _sign_t > 0.0:
		_sign_t -= delta
		if _sign_t <= 0.0:
			_sign.visible = false


## The short sign: the picture first, then a word or two.
func say(words: String) -> void:
	if _sign == null:
		_sign = PanelContainer.new()
		_sign.name = "Sign"
		_sign.anchor_left = 0.5
		_sign.anchor_right = 0.5
		_sign.anchor_top = 0.5
		_sign.anchor_bottom = 0.5
		_sign.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_sign.grow_vertical = Control.GROW_DIRECTION_BOTH
		_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sign.add_theme_stylebox_override("panel", GameUI.panel_style(true))
		add_child(_sign)
		var row := HBoxContainer.new()
		row.name = "Row"
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sign.add_child(row)
		row.add_child(_icon())
		var l := GameUI.style_label(Label.new(), "heading")
		l.name = "Said"
		row.add_child(l)
	(_sign.get_node("Row/Said") as Label).text = words
	_sign.reset_size()
	_sign.visible = true
	_sign_t = float(cfg.sign_seconds)


# ---------------------------------------------------------------- what goes into a report

static func folder() -> String:
	ready()
	return str(cfg.folder)


func _new_folder() -> String:
	var t := Time.get_datetime_dict_from_system()
	var name := "%04d-%02d-%02d_%02d-%02d-%02d" % [t.year, t.month, t.day, t.hour, t.minute, t.second]
	var to := folder() + "/" + name
	var n := 2
	while DirAccess.dir_exists_absolute(to):
		to = "%s/%s-%d" % [folder(), name, n]
		n += 1
	return to


## (On a worker, beside the game.) The words of the report come last: without them the folder is no report.
static func _write(to: String, words: String, taken: Dictionary) -> void:
	if DirAccess.make_dir_recursive_absolute(to) != OK:
		return
	if taken.shot != null and (taken.shot as Image).save_jpg(to + "/" + PICTURE, float(cfg.picture_quality)) != OK:
		return
	for k in taken.get("more", {}):
		if taken.more[k] != null:
			(taken.more[k] as Image).save_jpg(to + "/" + k, float(cfg.picture_quality))
	SaveGame._write(to + "/" + TOWN, taken.town)
	if not FileAccess.file_exists(to + "/" + TOWN):
		return
	var f := FileAccess.open(to + "/" + TEXT, FileAccess.WRITE)
	if f == null:
		return
	f.store_line("words: " + words.replace("\n", " "))
	for k in taken.facts:
		var v = taken.facts[k]
		if v is PackedStringArray or v is Array:
			f.store_line("\n%s:%s" % [k, " none" if v.is_empty() else ""])
			for x in v:
				f.store_line("  " + str(x))
		else:
			f.store_line("%s: %s" % [k, str(v).replace("\n", " ")])
	f.store_line("\nwhat he did, the newest last (real time ago | day and hour in the game | place on the map | what):")
	for x in taken.did:
		f.store_line("  " + str(x))
	f.close()


func _facts() -> Dictionary:
	var c: Camera3D = main.cam
	var at := get_viewport().get_mouse_position()
	var size := get_viewport().get_visible_rect().size
	var on = _ground(at)
	var h := field.day_hour()
	var towns := PackedStringArray()
	for t in Towns.ids():
		towns.append("%s (%d families)" % [str(Towns.book(t).name), Play.families(int(t))])
	FreezeLog.ready()
	return {
		"version": PlotField.version_text,
		"made": Time.get_datetime_string_from_system(false, true),
		"day": Records.today,
		"hour": "%02d:%02d%s" % [int(h), int(fmod(h, 1.0) * 60.0), " (" + NewTime.month_words(Records.today) + ")" if NewTime.on else ""],
		"speed": Growth.speed,
		"town": "%s; all: %s" % [str(Towns.book().name), ", ".join(towns)],
		"camera": JSON.stringify({"x": c.cur_target.x, "y": c.cur_target.y, "z": c.cur_target.z, "yaw": rad_to_deg(c.cur_yaw), "pitch": rad_to_deg(c.cur_pitch), "dist": c.cur_dist, "fov": c.fov}, "", true, true),
		"tool": _tool(),
		"mouse": "%d, %d of %d, %d%s" % [at.x, at.y, size.x, size.y, "; on the ground at %.1f, %.1f" % [on.x, on.y] if on != null else ""],
		"pointed at": _pointed(at),
		"card open for": "the house at %s" % str(field.picked) if field.picked != null else ("the place at %s" % str(field.popup_at) if field.popup_at != null else "none"),
		"the game last said": field.note,
		"machine": "%s, %s, window %s, %d pictures a second" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method(), str(DisplayServer.window_get_size()), Engine.get_frames_per_second()],
		"started with": ("the program of its own " if OS.has_feature("template") else "") + " ".join(OS.get_cmdline_user_args()),   # EXE1
		"light": JSON.stringify(LightSet.now()),                 # LOOK1: these go into data/light.json, own, to be the game's own light
		"switches not as delivered": _changed_switches(),
		"last freezes": FreezeLog.recent.slice(maxi(0, FreezeLog.recent.size() - int(cfg.freezes))),
	}


## What is under the mouse: a button, else the house or building whose box the line of sight meets first.
func _pointed(at: Vector2) -> String:
	var c := get_viewport().gui_get_hovered_control()
	if c != null:
		return _control_words(c)
	var from: Vector3 = main.cam.project_ray_origin(at)
	var dir: Vector3 = main.cam.project_ray_normal(at)
	var best = null
	var bd := INF
	for h in field.plots.houses:
		var lo := float(h.get("low_y", 0.0))
		var box := AABB(Vector3(h.c.x, lo, h.c.y), Vector3(0, float(h.get("floor_y", 0.0)) + float(h.get("floors", 2)) * 3.0 + 1.0 - lo, 0))
		for q in h.poly:
			box = box.expand(Vector3(q.x, lo, q.y))
		var hit = box.intersects_ray(from, dir)
		if hit != null and from.distance_squared_to(hit) < bd:
			best = h
			bd = from.distance_squared_to(hit)
	if best != null:
		return "the house at %.1f, %.1f (%s, town %d)" % [best.c.x, best.c.y, str(best.get("use", "home")), int(best.get("town", 0))]
	var s = field.service_under(at)
	return "the %s at %.1f, %.1f" % [str(s.kind), s.at.x, s.at.y] if s != null else "the ground or the sea"


## Every switch of the Test tools and the Menu, in the words on its button.
func _switches() -> Array:
	var out := []
	var u := field.game_ui
	if u == null or u.test_tabs == null:
		return out
	for page in u.test_tabs.get_children():
		for b in page.get_child(0).get_children():
			if b is BaseButton:
				out.append(str(b.get("text")).strip_edges())
	for b in [u.movers_btn, u.marks_btn, u.reach_btn]:
		if b != null:
			out.append(str(b.text).strip_edges())
	return out


func _changed_switches() -> PackedStringArray:
	var out := PackedStringArray()
	var now := _switches()
	if now.size() == delivered.size():
		for i in now.size():
			if now[i] != delivered[i]:
				out.append("%s   (delivered: %s)" % [now[i], delivered[i]])
	Quality.ready()
	if Quality.told() != "":
		out.append("Graphics: %s   (delivered: all as now)" % Quality.told())
	if LightSet.moved():
		out.append("Light sliders: %s%s" % [LightSet.told(), " (he looks at the old light)" if LightSet.old else ""])
	return out


# ---------------------------------------------------------------- handing over

static func is_report(dir: String) -> bool:
	return FileAccess.file_exists(dir + "/" + TEXT)


## The reports not packed before, the oldest first.
static func unpacked() -> Array:
	var out := []
	for d in DirAccess.get_directories_at(folder()) if DirAccess.dir_exists_absolute(folder()) else PackedStringArray():
		var dir := folder() + "/" + d
		if is_report(dir) and not FileAccess.file_exists(dir + "/" + PACKED):
			out.append(dir)
	out.sort()
	return out


static func menu_tip() -> String:
	ready()
	return str(cfg.words.menu_tip) % str(cfg.key)


static func menu_words() -> String:
	return str(cfg.words.menu) % unpacked().size()


## The Menu's button: all new reports into one zip file, and its folder opens. Nothing is deleted; each packed one is marked. Returns the file, "" for none.
## only: just these (LOOK1), in a file with this name.
func pack(only := [], name_ := "fault-reports") -> String:
	_settle()
	DirAccess.make_dir_recursive_absolute(folder())
	var todo := only if not only.is_empty() else unpacked()
	var file := ""
	if not todo.is_empty():
		file = _zip(todo, name_)
		say(str(cfg.words.packed) % todo.size() if file != "" else str(cfg.words.pack_failed))
	var at := ProjectSettings.globalize_path(file if file != "" else folder())
	if show_file.is_valid():
		show_file.call(at)
	else:
		OS.shell_show_in_file_manager(at)
	return file


func _zip(todo: Array, name_ := "fault-reports") -> String:
	var file := "%s/%s_%s.zip" % [folder(), name_, _new_folder().get_file()]
	var z := ZIPPacker.new()
	if z.open(file) != OK:
		return ""
	var good := true
	for dir in todo:
		for f in DirAccess.get_files_at(dir):
			var bytes := FileAccess.get_file_as_bytes(dir + "/" + f)
			good = good and FileAccess.get_open_error() == OK and z.start_file(str(dir).get_file() + "/" + f) == OK and z.write_file(bytes) == OK and z.close_file() == OK
	good = z.close() == OK and good
	if not good:
		DirAccess.remove_absolute(file)                             # (only the zip file that was just begun)
		return ""
	for dir in todo:
		var m := FileAccess.open(dir + "/" + PACKED, FileAccess.WRITE)
		if m != null:
			m.store_line(file.get_file())
			m.close()
	return file


# ---------------------------------------------------------------- opening one (--report=)

static func asked() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--report="):
			return a.trim_prefix("--report=").replace("\\", "/")
	return ""


## A report's folder for what was asked: the folder itself, or one unpacked from a zip file (the newest in it, or the one named after it). "" if there is none.
static func find(what: String) -> String:
	if is_report(what):
		return what
	var cut := what.to_lower().find(".zip")
	if cut < 0:
		return ""
	var z := ZIPReader.new()
	if z.open(what.left(cut + 4)) != OK:
		return ""
	var names := []
	for f in z.get_files():
		if f.get_file() == TEXT:
			names.append(f.get_base_dir())
	names.sort()
	print("Fault report: in this file: ", ", ".join(PackedStringArray(names)))
	var want := what.substr(cut + 5)
	if names.is_empty() or (want != "" and not names.has(want)):
		z.close()
		return ""
	var from: String = want if want != "" else names[-1]
	var to := "user://fault_opened/" + from.get_file().validate_filename()
	DirAccess.make_dir_recursive_absolute(to)
	for k in [PICTURE, TOWN, TEXT]:                               # (these three and nothing else that such a file may hold)
		if z.file_exists((from + "/" if from != "" else "") + k):
			var f := FileAccess.open(to + "/" + k, FileAccess.WRITE)
			f.store_buffer(z.read_file((from + "/" if from != "" else "") + k))
			f.close()
	z.close()
	return to


## One line of report.txt: what stands behind `key`.
static func fact(dir: String, key: String) -> String:
	for l in FileAccess.get_file_as_string(dir + "/" + TEXT).split("\n"):
		if l.begins_with(key + ": "):
			return l.substr(key.length() + 2)
	return ""


## --report, as the game opens: the town is loaded, the camera put there and the clock stopped. true = the scene is being built again with that town.
static func open_from_start(m: Node3D, f: PlotField) -> bool:
	if asked() == "" or not opened.is_empty() or f == null:
		return false
	ready()
	var dir := find(asked())
	if dir == "":
		printerr("Fault report: there is none at ", asked())
		return false
	f.load_game(dir + "/" + TOWN)                                 # (the scene is built again after this frame, with the view it has now)
	if SaveGame.pending.is_empty():
		printerr("Fault report: ", SaveGame.last_note)
		return false
	var v = JSON.parse_string(fact(dir, "camera"))
	if v is Dictionary:
		m.cam.set_view({"target": Vector3(v.x, v.y, v.z), "yaw": v.yaw, "pitch": v.pitch, "dist": v.dist, "fov": v.fov})
	var sets = JSON.parse_string(fact(dir, "light")) if fact(dir, "light") != "" else null
	if sets is Dictionary:                                         # LOOK1: and the light he had, for this run only
		LightSet.ready()
		LightSet.keeps = false
		LightSet.at = LightSet.sound(sets)
		LightSet.old = false
		LightSet.before = false
		LightSet.first = false
	opened = {"dir": dir, "speed": fact(dir, "speed")}
	Growth.speed = "paused"
	Play.cfg["autosave"] = false
	print("Fault report: ", ProjectSettings.globalize_path(dir), "\n", FileAccess.get_file_as_string(dir + "/" + TEXT))
	return true
