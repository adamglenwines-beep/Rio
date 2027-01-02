extends SceneTree
## DEMO-ROTATE (2 Jan 2027): R always tilts the camera, as F does, whatever is in hand. Shift + wheel turns what is in hand, and the camera does not
## zoom then; with nothing in hand that turns, Shift + wheel zooms as the wheel does. A building in hand turns by data/play.json place.turn_step_deg
## a notch, to any angle (PlaceRules.turned), and its footprint and door turn with it.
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


## How far the camera zooms with one notch of the wheel, Shift held or not.
func _zooms(cam, shift: bool) -> float:
	cam.dist = 40.0
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_UP
	e.pressed = true
	e.shift_pressed = shift
	cam._unhandled_input(e)
	return cam.dist - 40.0


func _go() -> void:
	var cam = load("res://scripts/orbit_camera.gd").new()
	root.add_child(cam)
	ok(_tilts(cam, KEY_R) < -0.01, "R tilts when no field is asked")
	ok(_zooms(cam, true) < -0.01, "Shift + wheel zooms when no field is asked")
	var f := PlotField.new()                                   # (not in the tree: only its tools are asked)
	cam.hand_turns = f.hand_turns
	var says := func(turns: bool, what: String) -> void:
		ok(f.hand_turns() == turns, what)
		ok(_tilts(cam, KEY_R) < -0.01, what + ": R tilts the camera")
		ok(_tilts(cam, KEY_F) > 0.01, what + ": F tilts")
		ok((absf(_zooms(cam, true)) < 0.0001) == turns, what + ": Shift + wheel %s" % ("turns it, no zoom" if turns else "zooms"))
		ok(_zooms(cam, false) < -0.01, what + ": the wheel alone zooms")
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
	_angles(f)
	print("r_key_test: %d checks, %d failed" % [n, bad])
	f.free()
	cam.free()
	quit(1 if bad else 0)


## The turn by hand for a building: any angle, and everything that stands by the turn follows it.
func _angles(f) -> void:
	Play.ready()
	var step := float(Play.cfg.place.turn_step_deg)
	ok(step > 0.0 and step < 90.0, "a notch is less than a quarter turn (%.0f degrees)" % step)
	var t := [0, 0.0]
	var seen := {}
	for i in int(round(360.0 / step)):
		t = PlaceRules.turned(int(t[0]), float(t[1]), 1, step)
		seen[snappedf(int(t[0]) * 90.0 + rad_to_deg(float(t[1])), 0.01)] = true
		ok(int(t[0]) >= 0 and int(t[0]) < 4 and float(t[1]) >= 0.0 and float(t[1]) < PI * 0.5 - 1e-6, "notch %d: quarters 0..3 and less than a quarter left over" % (i + 1))
	ok(int(t[0]) == 0 and float(t[1]) == 0.0, "a whole way round comes back square")
	ok(seen.size() == int(round(360.0 / step)), "more than four ways: %d" % seen.size())
	t = PlaceRules.turned(0, 0.0, -1, step)
	ok(absf(int(t[0]) * 90.0 + rad_to_deg(float(t[1])) - (360.0 - step)) < 0.01, "the other way round too")
	t = PlaceRules.turned(0, 0.0, 6, 15.0)
	ok(int(t[0]) == 1 and float(t[1]) == 0.0, "six notches of 15 are a quarter turn")
	# a building in hand turned 30 degrees: the ghost keeps it, its footprint and its door are turned 30 degrees
	var kinds: Array = Households.cfg.services.keys().filter(func(k): return Households.cfg.services[k] is Dictionary and PlotField.can_turn(k) and Households.cfg.services[k].has("half") and not OwnPlot.has(k))
	var k: String = kinds[0]
	f.tool = "place"
	f.place_kind = k
	f.place_turn = 0
	f.place_rest = 0.0
	ok(f.turn_in_hand(1) and f.turn_in_hand(1), "Shift + wheel turns %s" % k)
	ok(f.place_turn == 0 and absf(rad_to_deg(f.place_rest) - 2.0 * step) < 0.01, "two notches: %.0f degrees" % (2.0 * step))
	f.turn_in_hand(-1)
	f.turn_in_hand(-1)
	ok(f.place_turn == 0 and f.place_rest == 0.0, "and back")
	var yaw := deg_to_rad(30.0)
	var s := {"kind": k, "at": Vector2.ZERO, "face": yaw}
	ok(absf(PlotField.svc_yaw(s) - yaw) < 1e-5, "a building placed at 30 degrees stands at 30 degrees")
	var hf := PlotField.svc_half(k)
	var foot: Array = PlotField.service_shape(s)
	var side: Vector2 = (foot[1] as Vector2) - (foot[0] as Vector2)
	ok(absf(side.length() - float(hf[0]) * 2.0) < 1e-4 and absf(angle_difference(side.angle(), -yaw)) < 1e-4, "its footprint is turned with it")
	var d0 := PlotField.door_dir(k, 0.0)
	ok(absf(angle_difference(PlotField.door_dir(k, yaw).angle(), d0.angle() - yaw)) < 1e-4, "and its door")
	var sq: Dictionary = {"kind": k, "at": Vector2.ZERO, "turn": 1}
	var sf := {"kind": k, "at": Vector2.ZERO, "face": 0.0, "turn": 1}
	var a: Array = PlotField.service_shape(sq)
	var b: Array = PlotField.service_shape(sf)
	var same := true
	for p in a:
		same = same and b.any(func(q): return (q as Vector2).distance_to(p) < 1e-4)
	ok(same, "a quarter turn kept as a facing stands where the old quarter turn stood")
	f.place_turn = 0
	f.place_rest = 0.0
