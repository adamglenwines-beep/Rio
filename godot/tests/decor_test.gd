extends SceneTree
## Tests for the decorations' list and lines (scripts/decor.gd; DECO1). Run from the repo root:
##   godot --headless --path godot -s tests/decor_test.gd
## The tool, the walls and what the town does to them, in a real town: tests/qa/decor.gd.
const D := preload("res://scripts/decor.gd")
const View := preload("res://scripts/decor_view.gd")
const Tool := preload("res://scripts/decor_tool.gd")
var fails := 0
var checks := 0


## Flat ground, one long wall along x = 0 (the town side is x > 0), a way people walk at x = 6.
class Ground extends PlotField:
	func _ready() -> void: pass
	func _process(_d: float) -> void: pass
	func walk_y(_p: Vector2) -> float: return 5.0

class Hand extends Tool:
	var door := false                        # is all of the wall doors and windows?
	func around(_p: Vector2) -> Dictionary:
		var P := PackedVector2Array([Vector2(-6, -40), Vector2(0, -40), Vector2(0, 40), Vector2(-6, 40)])
		return {"polys": [[P, Quay.box_of(P), "house"]], "ways": [[Vector2(6, -40), Vector2(6, 40), Rect2()]], "decks": [], "fronts": []}
	func _wall_meant(near: float) -> Dictionary:
		return {"p": Vector3(0, 9.0, f._hover.y), "o": Vector2(1, 0), "node": null} if f._hover.x < near else {}
	func _bits(_n: Array, _at := Vector3.INF, _r := 0.0) -> Array: return [0]
	func _candidates(_a: Vector3, _b: Vector3, _c: float) -> Array: return []
	func inside(at: Vector3) -> bool: return at.x < 0.0
	func _waits(_e: Dictionary) -> bool: return false
	func hit(from: Vector3, _dir: Vector3, _far := 700.0, _only: Array = [], _n := false) -> Dictionary:
		return {} if door else {"p": Vector3(0, from.y, from.z), "d": from.x, "n": Vector3(1, 0, 0), "node": null}


## Open ground with one long wall along z = wall, and nothing else for a ray to meet.
class Air extends Hand:
	var wall := 100.0
	func hit(from: Vector3, dir: Vector3, far := 700.0, _only: Array = [], _n := false) -> Dictionary:
		var d := (wall - from.z) / dir.z if absf(dir.z) > 0.0001 else -1.0
		return {"p": from + dir * d, "d": d, "n": Vector3(0, 0, -1), "node": null} if d >= 0.0 and d <= far else {}


## Washing on its line: the cloths side by side, the room under and beside them; put, saved, taken away and taken back.
func washing() -> void:
	var K := D.kind("washing")
	var kinds := {}
	for id in range(1, 40):
		var a := Vector3(0, 9, 0)
		var b := Vector3(1.6 + id * 0.55, 9.0 - (id % 4) * 0.4, 1)
		var row := D.hung(a, b, K, id)
		ok(not row.is_empty(), "washing hangs on a line of %.1f m" % a.distance_to(b))
		for i in row.size():
			kinds[row[i][2]] = true
			var w := float(K.hang[row[i][2]][0]) * 0.5
			ok((row[i][0] as Vector3).distance_to(a) > w + 0.2 and (row[i][0] as Vector3).distance_to(b) > w + 0.2, "it keeps off the ends")
			if i > 0:
				ok((row[i][0] as Vector3).distance_to(row[i - 1][0]) >= w + float(K.hang[row[i - 1][2]][0]) * 0.5 - 0.01, "no cloth over another")
		ok(str(row) == str(D.hung(a, b, K, id)), "the same washing every time")
	ok(kinds.size() == (K.hang as Dictionary).size(), "sheets, shirts and towels")
	for k: String in K.hang:
		var box := View.linen(k).get_aabb()
		ok(absf(box.size.x - float(K.hang[k][0])) < 0.03 and -box.position.y <= float(K.drop) + 0.01 and box.size.z < 0.12, "%s: as big as it says %s" % [k, box.size])
	var f := Ground.new()
	var T := Air.new(f)
	f.tool = "decor"
	T.kind = "washing"
	D.reset()
	var line := func(k: String, y: float) -> Dictionary: return {"k": k, "a": {"on": "pole", "p": Vector3(2, y, 0)}, "b": {"on": "pole", "p": Vector3(8, y, 0)}, "look": 0}
	ok(T.line_fit(line.call("washing", 9.0)) == "", "washing between two posts")
	ok(T.line_fit(line.call("bunting", 8.5)) == "" and T.line_fit(line.call("washing", 8.5)) == "low", "too low for cloth where bunting may hang")
	T.wall = 0.15
	ok(T.line_fit(line.call("bunting", 9.0)) == "" and T.line_fit(line.call("washing", 9.0)) == "through", "not into a wall beside it")
	T.wall = 0.4
	ok(T.line_fit(line.call("washing", 9.0)) == "", "along a wall with room")
	var m: Dictionary = T.put(line.call("washing", 9.0))
	ok(D.made.size() == 1, "washing: put")
	var kept := JSON.stringify(D.to_save())
	D.from_save(JSON.parse_string(kept))
	ok(D.made.size() == 1 and JSON.stringify(D.to_save()) == kept, "washing: saved and read again")
	D.reset()
	T.last.clear()
	m = T.put(line.call("washing", 9.0))
	T.remove(m)
	ok(D.made.is_empty(), "washing: taken away with the tool")
	T.take_back()
	ok(D.made.size() == 1, "washing: and taken back")
	T.take_back()
	ok(D.made.is_empty(), "washing: putting it taken back")
	f.free()


## The new things that stand (OWN): put, turned, taken away and taken back with the tool itself.
func by_hand() -> void:
	var f := Ground.new()
	var T := Hand.new(f)
	f.tool = "decor"
	f._hover_ok = true
	D.reset()
	for k: String in D.cfg.order:
		var K := D.kind(k)
		if not K.has("model") or K.has("looks"):
			continue
		T.kind = k
		T.turn = 0
		f._hover = Vector2(1.0, 3.0)
		var q := T.make()
		ok(q.why == "", "%s: may stand by a wall (%s)" % [k, q.why])
		if q.why != "":
			continue
		var m: Dictionary = T.put(q.m)
		ok(T.stays(m), "%s: stays there" % k)
		ok(T.make().m.at.distance_to(m.at) > 0.3 or T.make().why != "", "%s: not two in one place" % k)
		if K.has("lean"):
			ok(absf(m.at.x - float(K.lean.out)) < 0.01 and absf(m.yaw - 90.0) < 0.1, "%s: its back to the wall" % k)
			T.door = true
			ok(T.make().why != "" and not T.stays(m), "%s: not before a door or a window" % k)
			T.door = false
			f._hover = Vector2(4.0, 3.0)
			ok(T.make().why == "wall", "%s: not in the open" % k)
		else:
			if K.has("back"):
				ok(absf(m.yaw - 90.0) < 0.1 and m.at.x < 0.5, "%s: its back to the wall, right up to it (%.2f)" % [k, m.at.x])
			f._hover = Vector2(3.0, 3.0)
			var before: float = T.make().m.yaw
			T.turned(1)
			ok(absf(angle_difference(deg_to_rad(before), deg_to_rad(T.make().m.yaw))) > 0.7, "%s: turns" % k)
			f._hover = Vector2(6.0, 3.0)
			q = T.make()
			for foot in Tool.feet_of(q.m):
				ok(q.why != "" or absf((foot[0] as Vector2).x - 6.0) >= float(foot[1]) + float(D.cfg.ground.way) - 0.001, "%s: not where people walk" % k)
		T.remove(m)
		ok(D.made.is_empty(), "%s: taken away with the tool" % k)
		T.take_back()
		ok(D.made.size() == 1, "%s: and taken back" % k)
		T.take_back()
		ok(D.made.is_empty(), "%s: putting it taken back" % k)
	f.free()


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	D.ready()
	PropKit.ready()
	# the file: every kind of the menu is there, has a picture and what its way of placing needs
	ok(D.cfg.order.size() == D.cfg.kinds.size(), "every kind is in the menu once")
	for k in D.cfg.order:
		var K: Dictionary = D.kind(k)
		ok(not K.is_empty() and str(K.get("name", "")) != "", "%s has a name" % k)
		ok(FileAccess.file_exists("res://ui/decor/%s.png" % k), "%s has a picture" % k)
		ok({"line": ["cloth", "bulb"], "wall": ["half", "high", "least", "lamp"], "ground": ["r", "turn"]}.has(str(K.how)), "%s: how it is put" % k)
		if K.has("model"):
			ok(PropKit.pieces.has(str(K.model)) and (not K.has("var") or str(K.var) in PropKit.variants(str(K.model))), "%s: the prop kit has it" % k)
			ok(not View.parts(k).is_empty(), "%s can be drawn" % k)
			ok(K.has("turn") or K.has("lean"), "%s turns, or leans on a wall" % k)
			var box := AABB()
			for q in View.parts(k):
				box = box.merge((q.at as Transform3D) * (q.mesh as Mesh).get_aabb())
			var room := float(K.r) + float(K.get("long", 0.0))
			ok(absf(box.get_center().y * 2.0) < 3.4 and maxf(box.size.x, box.size.z) * 0.5 < room + 0.2 or K.has("lean") or K.has("looks"), "%s: its room is as wide as it is (%.2f)" % [k, room])
			D.reset()
			D.add({"k": k, "at": Vector2(5, 6), "yaw": 45.0, "size": 1.0, "look": 0})
			var kept := JSON.stringify(D.to_save())
			D.from_save(JSON.parse_string(kept))
			ok(D.made.size() == 1 and JSON.stringify(D.to_save()) == kept, "%s: saved and read again" % k)
			ok(Tool.feet_of(D.made[0]).size() == (3 if K.has("long") else 1), "%s: its room on the ground" % k)
			D.drop(D.made[0])
			ok(D.made.is_empty(), "%s: taken away" % k)
		if str(K.how) == "wall":
			ok(K.has("half") and K.has("high") and float(K.least) >= 2.4, "%s hangs over heads" % k)
	for w in ["gone", "gone1", "lane", "house", "sea", "wall", "flat", "low", "through", "short", "long"]:
		ok(D.words(w) != "", "a word for: %s" % w)
	# how a line hangs
	var a := Vector3(0, 6, 0)
	var b := Vector3(9, 5, 3)
	var c := D.curve(a, b)
	ok(c[0].is_equal_approx(a) and c[c.size() - 1].is_equal_approx(b), "a line begins and ends where it is tied")
	var mid := c[c.size() / 2]
	ok(mid.y < a.lerp(b, 0.5).y - 0.1 and mid.y > a.lerp(b, 0.5).y - 2.0, "and hangs in between (%.2f)" % (a.lerp(b, 0.5).y - mid.y))
	var s := D.along(a, b, 0.5)
	ok(s.size() > 12, "flags along it: %d" % s.size())
	for i in range(1, s.size()):
		if absf((s[i][0] as Vector3).distance_to(s[i - 1][0]) - 0.5) > 0.03:
			ok(false, "evenly apart: %.3f" % (s[i][0] as Vector3).distance_to(s[i - 1][0]))
	ok(absf((s[0][0] as Vector3).distance_to(a) - (s[-1][0] as Vector3).distance_to(b)) < 0.06, "as much free at both ends")
	# the list
	D.reset()
	var post := D.add({"k": "lamp_post", "at": Vector2(1, 2), "yaw": 30.0, "look": 0})
	var pot := D.add({"k": "pot_lemon", "at": Vector2(3, 4), "yaw": 0.0, "size": 1.05, "look": 1})
	var line := D.add({"k": "bulbs", "a": {"on": "post", "id": post.id, "p": Vector3(1, 3, 2)}, "b": {"on": "wall", "p": Vector3(6, 4, 2), "o": Vector2(-1, 0)}, "look": 0})
	ok(D.made.size() == 3 and post.id != pot.id and pot.id != line.id, "each has a number of its own")
	ok(D.tied(post.id) == [line] and D.tied(pot.id).is_empty(), "the string is tied to the post")
	var was := JSON.stringify(D.to_save())
	D.from_save(JSON.parse_string(was))
	ok(JSON.stringify(D.to_save()) == was and D.made.size() == 3, "saved and read again")
	ok(D.made[2].a.p is Vector3 and D.made[2].b.o is Vector2 and D.made[0].at is Vector2 and typeof(D.made[0].id) == TYPE_INT, "as spots and numbers")
	ok(D.add({"k": "pot_bay", "at": Vector2.ZERO}).id == 4, "the next number goes on after a load")
	var v := D.version
	D.drop(D.made[0])
	ok(D.made.size() == 3 and D.version > v and D.by_id(1).is_empty(), "one taken away")
	D.from_save([{"k": "a kind that is no more", "at": [0, 0]}, "nonsense"])
	ok(D.made.is_empty(), "what the game does not know is left out")
	D.from_save(null)
	ok(D.made.is_empty(), "an older save has none")
	D.reset()
	by_hand()
	washing()
	print("decor: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
