extends "res://tests/qa/one_plot.gd"
## The Plots tool, several houses: the fourth click finishes the shape, Shift held goes on. Real clicks and keys, in a new town.
##   godot --headless --path godot -- --play --plotdraw --askplots --qa=res://tests/qa/four_clicks.gd


## Clicks these spots, with Shift held for those whose numbers are in `shift`.
func clicks(C: Array, shift := []) -> void:
	for i in C.size():
		await P._in_click(P._in_at(C[i]), MOUSE_BUTTON_LEFT, i in shift)


func ground(shape: Array) -> Array:
	if not PlotDraw.drawing.is_empty():
		await P._in_key(KEY_ESCAPE)
	var C := seek(shape)
	ok(C.size() == shape.size(), "a place to draw")
	if not C.is_empty():
		await look((C[0] + C[2]) * 0.5, 80.0)
	return C


## The corners of the shape that is picked, or 0.
func corners() -> int:
	return PlotDraw.zones[PlotDraw.picked].pts.size() if PlotDraw.zones.has(PlotDraw.picked) else 0


func run(main) -> void:
	m = main
	f = m.field
	S = f.singles()
	P = m.play("play_test")
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	await frames(6)
	f.finish_steps()
	country()
	_dice.seed = 7
	await frames(4)
	await tool()
	await P._in_press("Plot_many")
	await frames(3)
	var box := [[0, 0], [14, 0], [14, 12], [0, 12]]
	var C := await ground(box)
	await clicks(C)
	await frames(3)
	ok(PlotDraw.drawing.is_empty() and corners() == 4 and f._zd_list(PlotDraw.picked).size() > 0, "four clicks finish: %d corners, %d houses" % [corners(), f._zd_list(PlotDraw.picked).size()])
	if corners() != 4:
		print("FourClicks: %d corners drawn, tool %s, one %s, \"%s\"" % [PlotDraw.drawing.size(), f.tool, PlotDraw.one, f.note])
		m.get_tree().quit(1)
		return
	var z: Dictionary = PlotDraw.zones[PlotDraw.picked]
	var was: Vector2 = z.pts[2].p
	var win: Transform2D = m.get_viewport().get_final_transform()     # (_in_drag takes window points)
	await P._in_drag(win * P._in_at(was), win * P._in_at(was.lerp(z.at, 0.45)))
	await frames(3)
	ok((PlotDraw.zones[PlotDraw.picked].pts[2].p as Vector2).distance_to(was) > 0.5, "its corner is still pulled: %s to %s, %d houses" % [was, PlotDraw.zones[PlotDraw.picked].pts[2].p, f._zd_list(PlotDraw.picked).size()])

	C = await ground(box)                                          # Undo straight after the fourth click, and Redo
	var before := PlotDraw.zones.size()
	await clicks(C)
	await frames(3)
	ok(PlotDraw.zones.size() == before + 1, "a second shape")
	await P._in_press("Zone_undo")
	await frames(3)
	ok(PlotDraw.zones.size() == before and PlotDraw.drawing.size() == 3, "Undo straight after the fourth click: %d shapes, %d corners in the hand, \"%s\"" % [PlotDraw.zones.size(), PlotDraw.drawing.size(), f.note])
	await P._in_press("Zone_redo")
	await frames(3)
	ok(PlotDraw.zones.size() == before + 1, "Redo brings it back, \"%s\"" % f.note)
	await P._in_press("Zone_undo")
	await frames(3)
	await P._in_click(P._in_at(C[3]))
	await frames(3)
	ok(PlotDraw.zones.size() == before + 1 and PlotDraw.drawing.is_empty(), "and after Undo another fourth click finishes it")

	C = await ground(box)
	var five := [C[0], C[1], C[2], (C[2] + C[3]) * 0.5 + (C[3] - C[0]) * 0.2, C[3]]
	await clicks(five.slice(0, 4), [3])
	ok(PlotDraw.drawing.size() == 4, "the fourth with Shift goes on: %d corners" % PlotDraw.drawing.size())
	await clicks([five[4]])
	await frames(3)
	ok(PlotDraw.drawing.is_empty() and corners() == 5, "the fifth without it finishes: %d corners" % corners())

	C = await ground(box)
	await clicks(C.slice(0, 3))
	ok(PlotDraw.drawing.size() == 3, "three clicks wait")
	await P._in_key(KEY_ENTER)
	await frames(3)
	ok(PlotDraw.drawing.is_empty() and corners() == 3, "three and Enter: %d corners" % corners())

	C = await ground(box)
	var n := PlotDraw.zones.size()
	await clicks([C[0], C[2], C[1], C[3]])
	ok(PlotDraw.drawing.size() == 4 and PlotDraw.zones.size() == n and f.note == PlotDraw.say("cross"), "sides that cross: %d corners kept, \"%s\"" % [PlotDraw.drawing.size(), f.note])
	await P._in_click(P._in_at(C[3]), MOUSE_BUTTON_RIGHT)
	ok(PlotDraw.drawing.size() == 3, "a right-click takes the last one back")
	await P._in_key(KEY_ESCAPE)
	ok(PlotDraw.drawing.is_empty(), "Esc drops the shape")

	PlotDraw.snap_on = false                                       # on the well: no free ground
	var c: Vector2 = f.services[0].at
	await look(c, 30.0)
	await clicks([c + Vector2(-1, -1), c + Vector2(1, -1), c + Vector2(1, 1), c + Vector2(-1, 1)])
	ok(PlotDraw.drawing.size() == 4 and f.note == PlotDraw.say("no_ground"), "no free ground: %d corners kept, \"%s\"" % [PlotDraw.drawing.size(), f.note])
	print("FourClicks: DONE, wrong: %d" % bad)
	m.get_tree().quit(1 if bad > 0 else 0)
