extends "res://tests/qa/house_card.gd"
## FIX1 (28 Dec 2026): what a card or a message lies over, with real clicks. HOUSE: the box beside the house card (Upgrade, the needs, the works) does not lie over the house itself, wherever it stands in the picture, and the
## mouse still reaches the box. HOLD: a box that is in use stays where it is when the card is filled anew.
## MESSAGE: a message of the game does not cover the title, the pages' names or the close button of the big cards.
##   godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/out_of_the_way.gd
## --out=<dir>: pictures; --look: with the town behind it; --parts=HOUSE,HOLD,MESSAGE; --asitwas: the box beside the house card as it was before (it must fail then)

func title() -> String:
	return "Out of the way"


func parts() -> Array:
	return ["HOUSE", "HOLD", "MESSAGE"]


## The building's place in the picture, from its own outline.
func _place(c: HomeCard) -> Rect2:
	var r := Rect2()
	for i in c.outline.size():
		var q: Vector2 = f.cam.unproject_position(c.outline[i])
		r = Rect2(q, Vector2.ZERO) if i == 0 else r.expand(q)
	return r


func _HOUSE() -> void:
	var up := houses(func(_h, id): return f.households.house_level_of(id) in [1, 2, 3, 4])
	check(not up.is_empty(), "houses to upgrade")
	var worst := 0.0
	var seen := 0
	if QA.has("asitwas"):
		SideCard.S()["cover"] = 99.0
	for h in up.slice(0, 6):
		f.show_town(int(h.town), true)
		for x in [380.0, 520.0, 700.0, 950.0]:                    # where it stands in the picture when it is clicked
			f.close_picker()
			f.cam.dist = [45.0, 70.0][seen % 2]
			f.cam.target = Vector3(h.c.x, f.height(h.c.x, h.c.y), h.c.y)
			await _frames(4)
			var right: Vector3 = f.cam.global_transform.basis.x
			var here: Vector3 = f.cam.target
			var per: float = absf(f.cam.unproject_position(here + right).x - f.cam.unproject_position(here).x)
			f.cam.target += Vector3(right.x, 0, right.z).normalized() * (f.cam.unproject_position(here).x - x) / maxf(per, 0.5)
			await _frames(4)
			var c := await show(h)
			await _frames(6)
			if c == null:
				continue
			for id in ["up", "works", "top"]:
				if not c._points.has(id):
					continue
				var btn: Control = c._points[id].c
				await pt._in_move(btn.get_global_rect().get_center() + Vector2(3, 0))
				await pt._in_move(btn.get_global_rect().get_center())
				await wait(0.3)
				check(c.side != null, "the box is open")
				if c.side == null:
					continue
				var H := _place(c)
				var over: float = c.side.get_global_rect().intersection(H).get_area() / maxf(H.get_area(), 1.0)
				worst = maxf(worst, over)
				seen += 1
				if over > 0.1:
					print("  covered: %d%% of the house at %s, the box at %s" % [int(over * 100.0), H, c.side.get_global_rect()])
				await _panel("house_%d" % seen)
				# across to the box, as slowly as a hand does it
				var from := btn.get_global_rect().get_center()
				var to := c.side.get_global_rect().get_center()
				to.y = clampf(from.y, c.side.get_global_rect().position.y + 8.0, c.side.get_global_rect().end.y - 8.0)
				for k in 21:
					await pt._in_move(from.lerp(to, k / 20.0))
				await wait(0.7)
				check(c.side != null and c.side_id == id, "and is still open when the mouse has come to it")
				await pt._in_move(Vector2(1500, 500))
				await wait(0.6)
	check(seen >= 12, "%d times looked at" % seen)
	check(worst <= 0.1, "never more than a tenth of the house under its box (at most %d%%)" % int(worst * 100.0))
	f.close_picker()


## A box that is kept open (or has the mouse in it) does not jump away when the card is filled anew while the view has moved: a click in it went beside it (house_card.gd UPGRADE, now and then).
func _HOLD() -> void:
	var up := houses(func(_h, id): return f.households.house_level_of(id) in [1, 2, 3, 4])
	for kept in [true, false]:
		f.close_picker()
		var h: Dictionary = up[0]
		f.show_town(int(h.town), true)
		f.cam.dist = 60.0
		f.cam.target = Vector3(h.c.x, f.height(h.c.x, h.c.y), h.c.y)
		await _frames(6)
		var c := await show(h)
		await wait(1.5)                                           # (the view has moved aside)
		await point("UpgradeHouse")
		check(c.side != null, "the box is open")
		if c.side == null:
			continue
		if kept:
			c.open_side(c.side_id, true)
		else:
			await pt._in_move(c.side.get_global_rect().get_center())
		await _frames(2)
		var was := c.side.global_position
		var mid := c.side.get_global_rect().get_center()
		# the view goes on until the house lies in the middle of the box
		var right: Vector3 = f.cam.global_transform.basis.x
		var here := Vector3(h.c.x, f.height(h.c.x, h.c.y) + 3.0, h.c.y)
		for k in 3:
			var per := absf(f.cam.unproject_position(here + right).x - f.cam.unproject_position(here).x)
			f.cam.target += Vector3(right.x, 0, right.z).normalized() * (f.cam.unproject_position(here).x - mid.x) / maxf(per, 0.5)
			await wait(0.5)
		var over := c.side.get_global_rect().intersection(_place(c)).get_area() / maxf(_place(c).get_area(), 1.0)
		f._fill_picker()
		await _frames(3)
		check(over > 0.1, "the view has moved so that a box opened now would step aside (%d%%)" % int(over * 100.0))
		check(c.side != null and c.side.global_position.distance_to(was) < 2.0, "%s: it stays (%s, before %s)" % ["kept open" if kept else "under the mouse", str(c.side.global_position) if c.side != null else "closed", str(was)])
	f.close_picker()


func _MESSAGE() -> void:
	for tab in ["routes", "boats", "found"]:
		f.dock_tab = tab
		var tid: int = Towns.ids()[0]
		if tab == "found":
			Chart.see("gorgona")
		f.open_dock_card(f._dock_of(tid), tid)
		await _frames(6)
		if f.spring_pick != null and f.picker_box.get_node_or_null("DockCard") == null:   # (New town asks for a place first)
			print("  picking a place first: no card")
			continue
		var c := f.picker_box.get_node_or_null("DockCard") as Control
		check(c != null, "the card with the page " + tab)
		if c != null:
			await _covered(c.find_child("Head", true, false), tab)
		f.close_picker()
		await _frames(3)
	await opened_production()
	await _covered(f.game_ui.production.find_child("Head", true, false), "production")
	f.game_ui.production.close()


func opened_production() -> void:
	await pt._in_click((f.game_ui.tool_buttons["production"] as Control).get_global_rect().get_center())
	await _frames(6)


func _covered(head: Control, name: String) -> void:
	check(head != null, name + ": it has a head")
	if head == null:
		return
	for words in ["Saved.", "The day's rent: 48 coin.", "No room: pier", "A house in the harbour lane was finished: two more families live there now, and one of them looks for work as a fisher."]:
		f.game_ui.toast(words)
		await _frames(4)
		var T: Rect2 = f.game_ui.toast_panel.get_global_rect()
		var hit := PackedStringArray()
		for n in head.find_children("*", "Control", true, false):
			if (n is Label or n is Button) and (n as Control).is_visible_in_tree() and T.intersects((n as Control).get_global_rect()):
				hit.append(str(n.name) + ":" + str(n.get("text")))
		check(hit.is_empty(), "%s: '%s' at %s lies over %s" % [name, words.left(20), T, ", ".join(hit)])
		check(not T.intersects(f.game_ui.clock_plate.get_global_rect()), "%s: nor over the clock %s" % [name, T])
		check(m.get_viewport().get_visible_rect().encloses(T), "%s: the message is on the screen %s" % [name, T])
	await _panel("message_" + name)
