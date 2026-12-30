extends SceneTree
## HEATHEN1: a game begun as HEATHENS! has no Faith: no family and no town level asks for a shrine, a chapel or a church, and approval does not know them. With Faith all is as it was.

const FAITH := ["faith", "chapel", "church"]
var bad := 0
var n := 0


func ok(v: bool, what: String) -> void:
	n += 1
	if not v:
		bad += 1
		print("FAILED: ", what)


func begin(faith: String) -> void:
	GameStart.next = GameStart.usual()
	GameStart.next.faith = faith
	NewGame.forget()


## What a town of this level needs, all but the landmark of Faith.
func counts_for(level: int) -> Dictionary:
	var W: Dictionary = Towns.cfg.town_levels.levels[level - 1]
	return {"families": int(W.get("families", 0)), "l2": 99, "l3": 99, "l4": 99, "l5": 99, "piazza_area": 9999, "piazza_front": 1.0, "portoro": 99}


func _init() -> void:
	Households.ready()
	Towns.ready()
	var H := Households
	var borgo := 0
	for i in (Towns.cfg.town_levels.levels as Array).size():
		if str(Towns.cfg.town_levels.levels[i].name) == "Borgo":
			borgo = i + 1
	var dock := {str(Towns.cfg.town_levels.levels[borgo - 1].landmark.kinds[0]): true}
	var town := {"lanes": [{"pts": [Vector2(0, 0), Vector2(60, 0)], "ys": [0.0, 0.0], "closed": false}],
		"houses": [{"id": "a", "at": Vector2(20, 4), "y": 0.0, "home_floors": 1}],
		"services": [{"kind": "fountain", "at": Vector2(0, 3), "y": 0.0}], "supply": {"food": {"a/0": "x"}, "fuel": {"a/0": "x"}}}

	# --- with Faith: as before
	begin("yes")
	ok(not GameStart.heathens(), "a game with Faith")
	for l in range(1, H.top_level() + 1):
		ok(H.asks(l) == H.cfg.levels[str(l)].needs and H.asks(l).any(func(k): return k in FAITH), "with Faith, level %d asks for all it did" % l)
	ok(Towns.level_for(counts_for(borgo), dock) == 1, "with Faith, a town without a shrine stays a Landing")
	ok(Towns.level_for(counts_for(borgo), {"church": true}.merged(dock)) == borgo, "and with a church it becomes a Borgo")
	ok(H.serves("shrine") == str(H.cfg.services.shrine.serves), "a shrine serves Faith")
	var with_ := H.new().evaluate(town)[0] as Dictionary
	ok(with_.needs.has("faith") and int(with_.met) == int(with_.of) - 1, "with Faith a family lacks its shrine: %d of %d" % [with_.met, with_.of])
	var none := Approval.score({"families": 10, "wealth": 1.0, "faith_step": 0})

	# --- HEATHENS!
	begin("none")
	ok(GameStart.heathens() and GameStart.name_of(GameStart.now) == "My own", "HEATHENS!, and so My own")
	for l in range(1, H.top_level() + 1):
		var all: Array = H.cfg.levels[str(l)].needs
		ok(H.asks(l) == all.filter(func(k): return not k in FAITH) and H.asks(l).size() == all.size() - 1, "level %d asks for the rest, in the same order" % l)
	var fam := H.new().evaluate(town)[0] as Dictionary
	ok(not fam.needs.has("faith") and int(fam.met) == int(fam.of) and float(fam.wealth) == 1.0 and int(fam.of) == int(with_.of) - 1, "a family without a shrine has all it asks for")
	ok(Towns.level_for(counts_for(borgo), dock) == borgo, "a town without shrine, chapel or church becomes a Borgo")
	ok(Towns.level_for(counts_for(borgo), {}) == borgo - 1, "but not without its harbour")
	for l in range(2, borgo):
		ok(Towns.level_wants(l, {}, {}).map(func(w): return w.id) == Towns.level_wants(l, {}, {"church": true}).map(func(w): return w.id), "level %d: a church makes no difference" % l)
		ok(not Towns.level_wants(l, {}, {}).is_empty(), "level %d still asks for the rest" % l)
	for k in ["shrine", "chapel", "church", "church_rustic"]:
		ok(H.for_looks(k) and H.serves(k) == str(H.cfg.heathens.serves), "a %s is there for its looks" % k)
	ok(not H.for_looks("fountain") and H.serves("fountain") == str(H.cfg.services.fountain.serves), "a well is not")
	var free := Approval.score({"families": 10, "wealth": 1.0, "faith_step": -1})
	ok(int(free.score) == int(none.score) - int(Approval.cfg.faith[0]) and not str(free.parts).contains("church"), "approval says nothing of it, and takes nothing off")

	# --- it stays with its game
	var kept: Dictionary = bytes_to_var(var_to_bytes(GameStart.to_save()))
	NewGame.forget()
	ok(not GameStart.heathens() and H.asks(1).has("faith"), "the next game has Faith again")
	GameStart.from_save(kept)
	ok(GameStart.heathens() and not H.asks(1).has("faith"), "saved and loaded")
	GameStart.from_save({"supplies": "normal", "wells": "springs"})
	ok(not GameStart.heathens() and GameStart.card_of(GameStart.now) == "normal", "a save from before has Faith, and is Normal")
	GameStart.now = {}
	print("Heathens test: %d checks, %d failed" % [n, bad])
	quit(0 if bad == 0 else 1)
