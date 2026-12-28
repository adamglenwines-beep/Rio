extends RefCounted
## What the player clicks is followed over the next pictures (PlotField.refresh_soon). The same roads and buildings, five ways: whole (all in the click), soon (each followed to its end), save (saved N pictures after the click), click (the next thing done N pictures after it), other (somebody else's refresh then).
## After each thing what a save would hold must be the same ("Click word": one number for each part of it; put the lines of two runs side by side).
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/click.gd --mode=whole|soon|save|other|click
const QA := preload("res://tests/qa/qa.gd")
const TIMES := ["when", "coin_clock", "clock_owed", "version", "_head"]
var m
var f
var tried := 0
var lanes := 0
var bad := 0

func settled() -> bool:
	return f._steps.is_empty() and not f.town_behind()

func quiet() -> void:
	var n := 0
	for i in 1500:
		await m.get_tree().process_frame
		n = n + 1 if settled() else 0
		if n > 8:
			return
	print("Click mid: NOT QUIET")

func word(d: Dictionary) -> String:
	var out := []
	for k in d:
		if not TIMES.has(k):
			out.append("%s %08x" % [k, var_to_str(d[k]).hash() & 0xffffffff])
	out.append("drawnplots %08x" % [var_to_str(f.plots.houses.map(func(h): return [f.house_id(h), h.poly, h.get("use", ""), h.get("shore", 0), h.get("near", 0)])).hash()])
	out.append("lanes %08x" % [var_to_str([f.lane_ys, f.walk_facts().walk_key]).hash()])
	out.append("paving %08x" % [var_to_str([f.plots.wedges.size(), f.plots.strips.size(), f._empty.size(), f._planned.size()]).hash()])
	return ", ".join(out)

## When all is done: the first looks (a lane, a building) are gone, and the marks along the lanes are what they are when worked out in one go.
func left(n: int) -> void:
	if not "_laid" in f:
		return
	var first: int = f._laid.size() + f.stonework_mi.get_children().filter(func(c): return not c.is_queued_for_deletion()).size()
	f.set_tool("draw")
	for i in 1500:
		await m.get_tree().process_frame
		if not f._marks_on and not f._marks_late:
			break
	var was := var_to_str(f.water_marks)
	var many: int = f.water_marks.size()
	f._marks_hang = 0
	f._marks_find(Callable())
	var same: bool = was == var_to_str(f.water_marks)
	bad += (1 if first > 0 else 0) + (0 if same else 1)
	print("Click left %d: first looks %d, marks %d, the same in one go: %s" % [n, first, many, str(same)])


func shrine() -> bool:
	var well: Vector2 = Towns.book(int(Towns.ids()[0])).at
	while tried < 400:
		tried += 1
		var q: Vector2 = f.place_spot("shrine", well + Vector2.from_angle(tried * 0.7) * (12.0 + tried * 0.8))
		if f.place_service("shrine", q, false, true) == "":
			f.set_tool("place")
			f.place_service("shrine", q)
			tried += 9
			return true
	return false

func road() -> bool:
	while lanes < f.plots.paths.size():
		var path: Dictionary = f.plots.paths[lanes]
		lanes += 1
		var pts: Array = path.pts
		if bool(path.closed) or pts.size() < 2 or path.has("own"):
			continue
		f.set_tool("draw")
		f.drawing = [pts[-1], (pts[-1] as Vector2) + ((pts[-1] as Vector2) - (pts[-2] as Vector2)).normalized() * 20.0]
		f.finish_path()
		if f.drawing.is_empty():
			return true
	return false

func gone() -> bool:                                         # the last road drawn is deleted again
	f.set_tool("delete")
	f.plan_near = f.isle_at(f.plots.paths[-1].pts[0])
	f.plots.remove_path(f.plots.paths.size() - 1)
	if f.has_method("soon"):
		f.refresh_soon(true)
	else:
		f.refresh()
	return true

func act(n: int) -> bool:
	return shrine() if n % 5 in [0, 2] else (gone() if n % 5 == 4 else road())

func run(m_) -> void:
	m = m_
	f = m.field
	var mode := QA.arg("mode", "soon")
	PlotField.spread = mode != "whole"
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	for i in 40:
		await m.get_tree().process_frame
	await quiet()
	print("Click word %s start: %s" % [mode, word(SaveGame.collect(f, true))])
	var waits := [0, 1, 2, 3, 4, 5, 6, 8, 10, 12, 15, 20]
	for n in 12:
		if not act(n):
			print("Click mid: nothing to do at ", n)
		var w: int = waits[n]
		if mode in ["save", "other", "click"]:
			for i in w:
				await m.get_tree().process_frame
			print("Click mid %s %d: %d pictures later, behind %s, steps %s" % [mode, n, w, str(f.town_behind()), str(f._steps.map(func(s): return s[2] if s.size() > 2 else s[1]).slice(0, 4))])
		if mode == "save":
			print("Click word %s %d: %s" % [mode, n, word(SaveGame.collect(f, true))])
		elif mode == "other":
			f.refresh(false)
		elif mode == "click":                                  # (a key first, as _input has it; then at once the next thing)
			var e := InputEventKey.new()
			e.pressed = true
			e.keycode = KEY_B
			f._input(e)
			if n % 2 == 0:
				continue
		await quiet()
		print("Click word %s %d: %s" % [mode, n, word(SaveGame.collect(f, true))])
		await left(n)
	print("Click mid %s done, faults %s, left over or other marks: %d" % [mode, str(f.f2_faults), bad])
	m.get_tree().quit()
