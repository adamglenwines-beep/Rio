extends SceneTree
## HELP1: the rules of the hints without a screen (hints.gd): every hint has its words, short enough, and pictures that are there; what a saved game keeps; a town saved without hints gets none; the switch; a new game.
##   godot --headless --path godot -s tests/hints_test.gd
var bad := 0
var n := 0


func check(yes: bool, what: String) -> void:
	print("%s %s" % ["ok:   " if yes else "WRONG:", what])
	n += 1
	bad += 0 if yes else 1


func _init() -> void:
	Hints.ready()
	GameUI.ready()
	var L: Array = Hints.cfg.hints
	check(L.size() <= 12, "%d hints, at most twelve" % L.size())
	for H in L:
		var pic := str(H.pic)
		check(pic == "{good}" or (ResourceLoader.exists(pic) if pic.begins_with("res://") else CardKit.pic(pic) != null or GameUI.icon(pic) != null), "%s has its picture: %s" % [H.id, pic])
		for st in H.words:
			var w := str(H.words[st])
			check(w != "" and w.split(" ").size() <= 8, "%s, %s: '%s' (%d words)" % [H.id, st, w, w.split(" ").size()])
		check(float(H.still) >= 3.0 and float(H.still) <= 20.0 and float(H["then"]) <= float(H.still), "%s comes after %s seconds, the next step after %s" % [H.id, H.still, H["then"]])
	for g in ["wood", "stone"]:
		check(Hints.words("homes", {"step": "spot", "what": g}).contains(g) and CardKit.pic(g) != null, "homes: '%s'" % Hints.words("homes", {"step": "spot", "what": g}))
	var file := str(Hints.cfg.file)
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	Hints.by_itself = false
	Hints.reset()
	check(not Hints.on, "a scripted game has none")
	Hints.by_itself = true
	Hints.reset()
	check(Hints.on and Hints.done.is_empty() and Hints.live(), "a new game has them all")
	Hints.done = {"well": true, "road": true}
	var kept = JSON.parse_string(JSON.stringify(Hints.to_save()))
	Hints.from_save(null)
	check(not Hints.on and not Hints.live(), "a town saved before there were hints gets none")
	Hints.from_save(kept)
	check(Hints.on and Hints.done.size() == 2 and Hints.done.has("well"), "saved and loaded: %s" % str(Hints.to_save()))
	Hints.again()
	check(Hints.on and Hints.done.is_empty(), "'Show them all again'")
	for H in L:
		Hints.done[str(H.id)] = true
	check(not Hints.live(), "all of them seen: nothing is looked at any more")
	Hints.switch_to(false)
	Hints.reset()
	check(not Hints.on, "switched off: off in the next new game too")
	Hints.switch_to(true)
	Hints.reset()
	check(Hints.on, "and on again")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	Hints.from_save(null)
	Towns.on = true
	Towns.reset_books()
	check(not Hints.did(null, "far") and not Hints.did(null, "grow"), "what can come only once a town lives is never taken as done before")
	print("Hints test: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
