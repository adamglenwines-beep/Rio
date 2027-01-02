extends SceneTree
## DEMO-TIME1 (Adam, 2 Jan 2027: "game SHOULD go to 1x speed after unpaused"): the pause button and the space bar
## (PlotField.pause_or_go) always set the game going again at 1x, whatever speed it had before the pause.
## Clicking 5x or 10x while paused still starts at that speed.
##   godot --headless --path godot -s tests/time_after_pause_test.gd
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


func _init() -> void:
	var f := PlotField.new()
	for sp in ["slow", "fast", "fastest"]:
		f.set_speed(sp)
		ok(Growth.speed == sp, "runs at " + sp)
		f.pause_or_go()
		ok(Growth.speed == "paused", "paused from " + sp)
		f.pause_or_go()
		ok(Growth.speed == "slow", "after a pause at %s it goes on at 1x (it is %s)" % [sp, Growth.speed])
	# paused, then 10x clicked: that speed
	f.pause_or_go()
	f.set_speed("fastest")
	ok(Growth.speed == "fastest", "10x clicked while paused starts at 10x")
	# a save that was paused: the game loads paused, then space: 1x
	f.set_speed("fast")
	Growth.speed = "paused"                                    # as save_game.gd sets it from a paused save
	f.pause_or_go()
	ok(Growth.speed == "slow", "a paused save goes on at 1x")
	f.free()
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
