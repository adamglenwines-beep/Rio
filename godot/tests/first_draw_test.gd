extends SceneTree
## FIRST1: the list of kinds of things that are made ready while the game opens (scripts/first_draw.gd, data/first_draw.json): every line still names something that
## is there, its hidden sample is of the very same kind, and the edges of the little house picture are the ones the list says.
## (Whether a new kind is missing: tools/run/first_seen.sh, which plays.)
##   godot --headless --path godot -s tests/first_draw_test.gd
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


func _init() -> void:
	FirstDraw.ready()
	var K: Array = FirstDraw.cfg.kinds
	ok(bool(FirstDraw.cfg.on) and K.size() > 50, "it is on, with a list")
	var had := {}
	for k: String in K:
		ok(not had.has(k), "twice on the list: %s" % k)
		had[k] = true
		var s := FirstDraw.sample(k)
		ok(s != null, "no longer in the game: %s" % k)
		if s == null: continue
		ok(not s.visible, "hidden: %s" % k)
		ok(FirstDraw.kinds_of(s) == [k], "its sample is another kind: %s -> %s" % [k, FirstDraw.kinds_of(s)])
		s.free()
	ok(FirstDraw.sample("shaders/no_such_thing.gdshader | 23 | 3") == null and FirstDraw.sample("nonsense") == null, "a line that names nothing makes nothing")
	# the forms of a mesh: what goes in comes out
	for bits in [1, 0x17, 0x1f, 0x3f, 0x2000001f, 0x37, 0x7]:
		ok((FirstDraw.mesh(bits, 3).surface_get_format(0) & FirstDraw.FORM) == bits, "a mesh of the form %d" % bits)
	ok(FirstDraw.mesh(9, Mesh.PRIMITIVE_LINES).surface_get_primitive_type(0) == Mesh.PRIMITIVE_LINES, "lines")
	ok(FileAccess.get_file_as_string("res://scripts/cards/home_card.gd").contains("_shot.msaa_3d = Viewport.MSAA_4X") and int(FirstDraw.cfg.card_edges) == Viewport.MSAA_4X, "card_edges is what the house card's picture has")
	FirstDraw.kept.clear()
	print("First draw test: %d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
