extends RefCounted
## DEMO-TERR3 (3 Jan 2027): in the game itself, with a saved town (v1.620 or any): a flat field sown with the Terraces tool's own click handling, then the game saved and
## opened again, and the field is still there and worked out. Prints "Flat field play: PASS" or a FAIL line.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=<slot> --qa=res://tests/qa/flat_field_play.gd
const SLOT := "flatfieldqa"
static var again := false
static var had := {}


func _frames(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame


func run(m) -> void:
	var f = m.field
	m.get_viewport().disable_3d = true
	Play.cfg["autosave"] = false
	await _frames(90)
	if again:
		var F: Dictionary = FlatFields.list[0] if FlatFields.list.size() == 1 else {}
		var ok_ := not F.is_empty() and str(F.crop) == str(had.crop) and Array(F.squares) == Array(had.squares)
		print("Flat field play: after opening again: %d field(s) %s" % [FlatFields.list.size(), "as it was" if ok_ else "NOT as it was"])
		print("Flat field play: %s" % ("PASS" if ok_ else "FAIL: the field did not come back"))
		(Engine.get_main_loop() as SceneTree).quit(0 if ok_ else 1)
		return
	print("Flat field play: the saved town stands: %d houses, %d terrace walls, %d flat fields" % [f.plots.houses.size(), Terraces.walls.size(), FlatFields.list.size()])
	var t: TerraceTool = f.terraces()
	var found := Vector2.INF
	var crop := ""
	for z in range(-200, 200, 4):
		for x in range(-200, 200, 4):
			var p := Vector2(x, z)
			if Island.which(p.x, p.y) != 0 or not f.charted_at(p):
				continue
			for k in ["lemons", "vines", "olives"]:
				if found == Vector2.INF and FlatFields.plan(p, k, t._stands(p)).ok:
					found = p
					crop = k
	if found == Vector2.INF:
		print("Flat field play: FAIL: no flat ground for a field on this island")
		(Engine.get_main_loop() as SceneTree).quit(1)
		return
	f.set_tool("terrace")
	t.choose(crop)
	f._hover = found
	var n := FlatFields.list.size()
	t.click()                                                  # (as a click on the ground does)
	await _frames(10)
	if FlatFields.list.size() != n + 1:
		print("Flat field play: FAIL: the click sowed nothing at %s (%s): %s" % [str(found), crop, t.said])
		(Engine.get_main_loop() as SceneTree).quit(1)
		return
	had = FlatFields.list[-1].duplicate()
	print("Flat field play: sowed %s at %s: %s" % [crop, str(found), t.said])
	print("Flat field play: hint with a crop in hand: %s" % t.hint())
	again = true
	SaveGame.save(f, SLOT)
	f.load_game(SLOT)
