extends RefCounted
## DEMO-LIGHT2 (2 Jan 2027): Menu, Graphics, Light, with the real mouse, PC renderer:
##   the page has two tabs; the Light tab holds the ten light sliders, the three hours and Keep this (no Close of its own); the light sliders'
##   button is gone from Test tools, Look; Colours (Filmic, ACES) and Far haze from the sky start as the game was and change the engine at once;
##   the tab counts as the panel being open; data/light.json is untouched. --list: prints every switch left in Test tools, Look.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver vulkan --rendering-method forward_plus --resolution 1600x900 --
##     --play --plotdraw --askplots --qa=res://tests/qa/light_tab.gd [--list]

const QA := preload("res://tests/qa/qa.gd")
var m
var ui
var page
var bad := 0
var n := 0


func _check(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("LIGHT2 FAILED: " + what)


func _frames(k: int) -> void:
	for i in k:
		await m.get_tree().process_frame


func _click(b: Control) -> void:
	var at := b.get_global_rect().get_center()
	_check(b.is_visible_in_tree() and Rect2(Vector2.ZERO, m.get_viewport().get_visible_rect().size).has_point(at), "%s can be clicked" % b.name)
	for down in [null, true, false]:
		var ev: InputEventMouse = InputEventMouseMotion.new() if down == null else InputEventMouseButton.new()
		if down != null:
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = down
		ev.position = m.get_viewport().get_final_transform() * at
		ev.global_position = ev.position
		Input.parse_input_event(ev)
		await _frames(2)


func run(main) -> void:
	m = main
	ui = m.field.game_ui
	page = ui.graphics_page
	var light_before := FileAccess.get_file_as_string("res://data/light.json")
	await _frames(30)
	_check(page != null, "the Graphics page is there (PC renderer)")
	if page == null:
		_end()
		return
	var s: LightSliders = m.get_node("LightSliders")
	var look: Node = ui.test_tabs.get_node("Look").get_child(0)
	_check(look.find_child("LightSlidersButton", false, false) == null, "the light sliders' button is gone from Test tools, Look")
	_check(m.env.tonemap_mode == Environment.TONE_MAPPER_FILMIC and m.env.fog_aerial_perspective == 0.0, "as before: Filmic, no haze from the sky")
	page.open()
	await _frames(3)
	_check(page.tabs.current_tab == 0 and not s.seen(), "the page opens at Settings; the sliders are not seen")
	await _click(page.tabs.get_tab_bar())                      # (a click in the middle of the bar lands on one of its two tabs)
	page.tabs.current_tab = 1
	await _frames(3)
	_check(s.seen() and s.panel.get_parent() == page.light_box, "the Light tab shows the sliders")
	_check(s.rows.size() == 10, "ten sliders (%d)" % s.rows.size())
	for k in ["Hour_morning", "Hour_noon", "Hour_late", "Keep", "Back", "OldNew"]:
		_check(s.panel.find_child(k, true, false) != null, "on the tab: " + k)
	var x: Control = s.panel.find_child("Close", true, false)
	_check(x == null or not x.visible, "no Close of the sliders' own (the page has one)")
	await _click(s.hours.noon)
	await _frames(3)
	_check(not s._held.is_empty() and not m.sun_follows, "a click on Noon holds the sun")
	await _click(page.find_child("Tone_aces", true, false))
	_check(m.env.tonemap_mode == Environment.TONE_MAPPER_ACES and LightLook.tone == "aces", "ACES is put on at once")
	await _click(page.find_child("Haze_on", true, false))
	_check(absf(m.env.fog_aerial_perspective - float(LightLook.cfg.haze.haze_on)) < 0.001, "far haze from the sky is on (%.2f)" % m.env.fog_aerial_perspective)
	await _click(page.find_child("Tone_filmic", true, false))
	await _click(page.find_child("Haze_off", true, false))
	_check(m.env.tonemap_mode == Environment.TONE_MAPPER_FILMIC and m.env.fog_aerial_perspective == 0.0, "back to as before")
	var d = JSON.parse_string(FileAccess.get_file_as_string(LightLook.FILE))
	_check(d is Dictionary and str(d.tone) == "filmic" and not bool(d.haze), "the choice is kept for next time")
	page.tabs.current_tab = 0
	await _frames(3)
	_check(not s.seen() and s._held.is_empty(), "leaving the tab lets the sun go")
	page.tabs.current_tab = 1
	await _frames(2)
	await _click(page.find_child("CloseGraphics", true, false))
	_check(not page.visible and s._held.is_empty(), "closing the page lets the sun go")
	s.open()
	await _frames(3)
	_check(page.visible and page.tabs.current_tab == 1 and s.seen(), "opening the sliders (as the fault report and the sea chart do) opens the Light tab")
	page.visible = false
	_check(FileAccess.get_file_as_string("res://data/light.json") == light_before, "data/light.json is untouched")
	if QA.has("list"):
		for c in look.get_children():
			if c is BaseButton:
				print("LOOK SWITCH: %s | %s" % [str(c.get("text")).strip_edges(), str(c.get("tooltip_text")).replace("\n", " ")])
	_end()


func _end() -> void:
	print("LIGHT2: %d checks, %d failed" % [n, bad])
	m.get_tree().quit(0 if bad == 0 else 1)
