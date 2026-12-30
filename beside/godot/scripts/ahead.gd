class_name Ahead
extends Node
## Tool stops (29 Dec 2026): what a click will ask for is worked out before the click, in quiet moments: on another processor where it is only sums, else a little in a picture. The numbers: data/play.json "ahead".
## It decides nothing and changes nothing in the town: whoever asks before it is ready gets the same answer, only later in that picture.

const PicturesAhead := preload("res://scripts/pictures_ahead.gd")
var f: PlotField
var _t := 0.0
var _pictures := false                  # the cards' pictures are read
var _shade := true                      # the bare hill for the Cart road tool is still being worked out


func _init(field: PlotField) -> void:
	f = field
	name = "Ahead"


static func C() -> Dictionary:
	return Play.cfg.get("ahead", {})


## The town goes (the game closes): nothing may still be at work beside it.
func _exit_tree() -> void:
	Terraces.let_go = true                                    # (in the order in which they stand in line; the hill's height lines come before all of these)
	f._shade.settle()
	PiazzaShape.settle()
	CartRoads.settle()
	CartShade.settle()
	WorkerThreadPool.wait_for_task_completion(WorkerThreadPool.add_task(func() -> void: pass, false, "the line so far"))      # (BAKE1: whoever stands in line behind the height lines waits here, while they are broken off)
	Terraces.let_go = false


func _process(delta: float) -> void:
	var _fn := FreezeLog.now()
	var busy := f.click_ways(Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	_fn = FreezeLog.fine("clicks: ways", _fn)
	if not busy:
		f.look_on()
		FreezeLog.fine("in a pause: the new plan", _fn)
	if not f.soon() or f.land != "island":
		return
	if f.tool == "place":
		f.shade_ahead()
	_t += minf(delta, 0.1)
	if _t < float(C().get("after_s", 3.0)) or not f._steps.is_empty():
		return
	f.shade_ahead()
	PiazzaShape.ahead(f.springs())
	if not _pictures:
		_pictures = PicturesAhead.step()
	if CartRoads.on:
		if _shade:
			CartRoads.ahead()
			_shade = CartShade.ahead()
		var until := Time.get_ticks_usec() + int(float(C().get("ms", 6.0)) * 1000.0)
		for i in Island.isles.size():
			if CartRoads.catch_up(i, until):
				return
