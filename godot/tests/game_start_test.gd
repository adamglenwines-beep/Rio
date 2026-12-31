extends SceneTree
## START1: what is chosen when a new game begins (scripts/game_start.gd, data/game_start.json).

var bad := 0
var n := 0


func ok(v: bool, what: String) -> void:
	n += 1
	if not v:
		bad += 1
		print("FAILED: ", what)


func eq(a, b, what: String) -> void:
	ok(a == b, "%s: %s, not %s" % [what, str(a), str(b)])


func _init() -> void:
	NewGame.forget()
	eq(GameStart.card_of(GameStart.now), "normal", "a game nobody chose for is Normal")
	eq(Towns.book(0).stock, Founding.store(), "Normal: the store of data/towns.json, nothing more or less")
	ok(not GameStart.anywhere() and not GameStart.heathens(), "Normal: wells on springs only, and Faith")
	eq(GameStart.cfg.cards.map(func(c): return c.key), ["calm", "normal", "hard"], "the three cards")
	for c in GameStart.cfg.cards:
		for r in GameStart.cfg.rows:
			ok(not GameStart.choice(r.key, c.set).is_empty(), "%s knows the row %s" % [c.key, r.key])
	# each card's store, and not carried over
	for k in ["calm", "hard"]:
		GameStart.next = GameStart.card(k)
		NewGame.forget()
		var t := 2.0 if k == "calm" else 0.5
		eq(GameStart.card_of(GameStart.now), k, "the game asked for")
		eq(int(Towns.book(0).stock.stone), int(round(Founding.store().stone * t)), k + ": stone")
		eq(int(Towns.book(0).stock.wood), int(round(Founding.store().wood * t)), k + ": wood")
		eq([Founding.store_homes(0), Founding.store_homes(1)], [int(Founding.store_homes() * t), Founding.store_homes()], k + ": homes the store pays for, in the first town and in a later one")
		eq(Founding.needs(), {"stone": int(Founding.cfg().stone) + int(Founding.store().stone), "wood": int(Founding.store().wood), "coin": int(Founding.cfg().coin)}, k + ": a later town is sent what it always was")
		NewGame.forget()
		eq(GameStart.card_of(GameStart.now), "normal", "after %s the next game is Normal again" % k)
		eq(Towns.book(0).stock, Founding.store(), "and has its store")
	ok(GameStart.card("calm").sea == "none" and GameStart.card("normal").sea == "wait" and GameStart.card("hard").sea == "wait", "Calm has no rough seas (ROUGH1)")
	GameStart.next = GameStart.card("calm")
	NewGame.forget()
	ok(not GameStart.rough_sea(), "a Calm game: never rough")
	NewGame.forget()
	ok(GameStart.rough_sea(), "a Normal one: ships wait")
	# his own mix
	var own := {"supplies": "double", "wells": "any", "faith": "none", "sea": "none"}
	eq(GameStart.card_of(own), "", "a changed row: no card")
	eq(GameStart.name_of(own), "My own", "but My own")
	GameStart.next = own
	NewGame.forget()
	ok(GameStart.anywhere() and GameStart.heathens(), "wells anywhere, HEATHENS!")
	var kept: Dictionary = bytes_to_var(var_to_bytes(GameStart.to_save()))
	NewGame.forget()
	GameStart.from_save(kept)
	eq(GameStart.now, own, "saved and loaded")
	GameStart.from_save(null)
	eq(GameStart.card_of(GameStart.now), "normal", "a save that knows nothing of it is Normal")
	GameStart.from_save({"supplies": "a mountain", "wells": "any"})
	eq(GameStart.now, {"supplies": "normal", "wells": "any", "faith": "yes", "sea": "wait"}, "a choice that is not there any more is as on Normal")
	# the program's start
	for w in [own, GameStart.card("calm"), GameStart.card("normal"), GameStart.card("hard")]:
		eq(GameStart.read(GameStart.flag_of(w).trim_prefix("--begin=")), w, "said with a flag and read again")
	ok(Lands.mine("--begin=calm"), "that flag says nothing about how the game is played")
	# where a well may stand
	NewGame.forget()
	var sp := [Vector2(50, 50.3)]
	var well := str(Towns.cfg.well)
	ok(not Households.place_check(well, Vector2(90, 50), sp, []).ok, "Normal: no well off a spring")
	GameStart.from_save(own)
	var c := Households.place_check(well, Vector2(90.2, 50.4), sp, [])
	ok(c.ok and c.at == Vector2(90, 50), "anywhere: it stands where the click was")
	eq(Households.place_check(well, c.at, sp, []).at, c.at, "asked again with that place: the same")
	eq(Households.place_check(well, Vector2(55, 50), sp, []).at, sp[0], "near a free spring: on the spring")
	eq(Households.place_check(well, sp[0], sp, []).at, sp[0], "and that place asked again")
	ok(not Households.place_check(well, Vector2(55, 50), sp, [{"kind": well, "at": sp[0]}]).ok, "not beside another well")
	ok(Households.place_check(well, Vector2(90, 50), sp, [{"kind": well, "at": sp[0]}]).ok, "40 m from it")
	GameStart.now = {}
	print("Game start test: %d checks, %d failed" % [n, bad])
	quit(0 if bad == 0 else 1)
