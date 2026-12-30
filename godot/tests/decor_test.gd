extends SceneTree
## Tests for the decorations' list and lines (scripts/decor.gd; DECO1). Run from the repo root:
##   godot --headless --path godot -s tests/decor_test.gd
## The tool, the walls and what the town does to them, in a real town: tests/qa/decor.gd.
const D := preload("res://scripts/decor.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	D.ready()
	# the file: every kind of the menu is there, has a picture and what its way of placing needs
	ok(D.cfg.order.size() == D.cfg.kinds.size(), "every kind is in the menu once")
	for k in D.cfg.order:
		var K: Dictionary = D.kind(k)
		ok(not K.is_empty() and str(K.get("name", "")) != "", "%s has a name" % k)
		ok(FileAccess.file_exists("res://ui/decor/%s.png" % k), "%s has a picture" % k)
		ok({"line": ["cloth", "bulb"], "wall": ["half", "high", "least", "lamp"], "ground": ["r", "turn"]}.has(str(K.how)), "%s: how it is put" % k)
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
	print("decor: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
