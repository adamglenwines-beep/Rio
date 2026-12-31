extends SceneTree
## R tilts the camera, but not while something is in hand that R turns. F always tilts.
##   godot --headless --path godot -s tests/r_key_test.gd

const Decor := preload("res://scripts/decor.gd")
const OwnPlot := preload("res://scripts/own_plot.gd")

var bad := 0
var n := 0


func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("  FAILED: ", what)


func _initialize() -> void:
	_go.call_deferred()


func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## How far the camera tilts in a tenth of a second with this key down.
func _tilts(cam, code: Key) -> float:
	cam.pitch = -0.7
	_key(code, true)
	cam._process(0.1)
	_key(code, false)
	return cam.pitch + 0.7


func _go() -> void:
	var cam = load("res://scripts/orbit_camera.gd").new()
	root.add_child(cam)
	ok(_tilts(cam, KEY_R) < -0.01, "R tilts when no field is asked")
	var f := PlotField.new()                                   # (not in the tree: only its tools are asked)
	cam.hand_turns = f.hand_turns
	var says := func(turns: bool, what: String) -> void:
		ok(f.hand_turns() == turns, what)
		ok((absf(_tilts(cam, KEY_R)) < 0.0001) == turns, what + ": the camera")
		ok(_tilts(cam, KEY_F) > 0.01, what + ": F tilts")
	Households.ready()
	Decor.ready()
	PlotDraw.mode = "on"
	PlotField.hill = true
	PlotField.land = "island"
	f.tool = "select"
	says.call(false, "nothing in hand")
	f.tool = "place"
	var kinds: Array = Households.cfg.services.keys().filter(func(k): return Households.cfg.services[k] is Dictionary)
	var yes: Array = kinds.filter(func(k): return PlotField.can_turn(k) and not OwnPlot.has(k))
	var no: Array = kinds.filter(func(k): return not PlotField.can_turn(k) and not OwnPlot.has(k))
	ok(not yes.is_empty() and not no.is_empty(), "there are buildings of both sorts")
	f.place_kind = yes[0]
	says.call(true, "a building that turns (%s)" % yes[0])
	f.place_kind = no[0]
	says.call(false, "one that does not (%s)" % no[0])
	var own: Array = kinds.filter(func(k): return OwnPlot.has(k))
	f.place_kind = own[0]
	f.own_plots().with_plot[own[0]] = true
	says.call(true, "a plot of its own shape (%s)" % own[0])
	f.tool = "decor"
	for turns: bool in [true, false]:
		for k in Decor.cfg.kinds:
			var K: Dictionary = Decor.kind(k)
			if (K.has("looks") or K.has("cloth") or K.has("turn")) == turns:
				f.decor().kind = k
				says.call(turns, "a decoration (%s)" % k)
				break
	f.tool = "zone"
	PlotDraw.one = true
	says.call(false, "the Plots tool, nothing drawn yet")
	PlotDraw.drawing = [{"p": Vector2.ZERO}]
	says.call(true, "a house being drawn")
	PlotDraw.drawing = []
	PlotDraw.zones[1] = {"one": true, "fronts": 2}
	PlotDraw.picked = 1
	says.call(true, "a chosen house with two fronts")
	PlotDraw.zones[1].fronts = 1
	says.call(false, "a chosen house with one front")
	print("r_key_test: %d checks, %d failed" % [n, bad])
	f.free()
	cam.free()
	quit(1 if bad else 0)
