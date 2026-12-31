class_name Lands
extends RefCounted
## CT1 (30 Dec 2026, Adam: "Copy cinque terre town topography"): which ground the game stands on. Usually Capraia; data/lands.json lists the others,
## and each lies in Capraia's place, with the other three islands where they always are.
## The land is chosen when the program starts (--land=vernazza) and does not change while it runs: very much is worked out from the ground once and kept.
## So a new game on another land, chosen in the Menu, and loading a town that stands on another land, close the game and open it again with the right flag.

static var cfg := {}
static var home := ""                      # the land of this run: "capraia", "vernazza", "manarola", "riomaggiore"


static func ready() -> void:
	if home != "":
		return
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/lands.json"))
	home = str(cfg.usual)
	var want := _flag("--land=")
	if (cfg.other as Dictionary).has(want):
		home = want
	elif want != "" and want != home and not FileAccess.file_exists("res://data/islands/%s.json" % want):
		push_warning("There is no land called " + want)


## Is this a land other than the usual one? Then what was made for spots on Capraia alone (its springs, the rocks and the painted sea floor at Cala) stays away.
static func other() -> bool:
	ready()
	return home != str(cfg.usual)


## The lands for the Menu, always in the same order: [[key, its name, what the pointer says, does the game stand on it now]].
static func all() -> Array:
	ready()
	var out := [[str(cfg.usual), str(cfg.usual_name), str(cfg.usual_tip), not other()]]
	for k in cfg.other:
		out.append([k, str(cfg.other[k].name), str(cfg.other[k].tip), k == home])
	for L in out:
		if L[3]:
			L[2] = str(cfg.here_tip) % L[1]
	return out


## The lands that the game does not stand on now.
static func others() -> Array:
	return all().filter(func(L): return not L[3])


## The save to open once the game stands (--open=<slot>; load() on another land sends it), or "".
static func to_open() -> String:
	return _flag("--open=")


## A flag of this file's: it chooses the ground and says nothing about how the game is played (main.gd: a run with other flags is a scripted one).
static func mine(arg: String) -> bool:
	return arg.begins_with("--land=") or arg.begins_with("--open=") or GameStart.mine(arg)


static func _flag(name: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name):
			return a.trim_prefix(name)
	return ""


## What the program is started with to stand on `land`, with the save `slot` opened ("" = a new game).
static func start_words(land: String, slot := "", begin := {}) -> PackedStringArray:
	ready()
	var out := PackedStringArray()
	if not OS.has_feature("template"):
		out.append_array(["--path", ProjectSettings.globalize_path("res://")])
	if DisplayServer.get_name() == "headless":                               # (as this run was started)
		out.append("--headless")
	else:
		out.append_array(["--rendering-method", RenderingServer.get_current_rendering_method(), "--rendering-driver", RenderingServer.get_current_rendering_driver_name()])
	out.append("--")
	for a in OS.get_cmdline_user_args():
		if not mine(a):
			out.append(a)
	if land != str(cfg.usual):
		out.append("--land=" + land)
	if slot != "":
		out.append("--open=" + slot)
	if not begin.is_empty():                                                 # START1: what was chosen for the new game there
		out.append(GameStart.flag_of(begin))
	return out


## Close the game and open it again on another land.
static func go(tree: SceneTree, land: String, slot := "", begin := {}) -> void:
	SaveGame.settle()                                          # (a save still being written is finished first: the new game may read it)
	var words := start_words(land, slot, begin)
	if by_editor():
		_again = words
	else:
		OS.set_restart_on_exit(true, words)
	tree.quit()


## v1.603: started with F5, from Godot's own window? Then Godot does not open the game again by itself (its documentation, OS.set_restart_on_exit). The reason: its window stops a game
## the moment that game no longer talks to it, and Godot would open the new one only after that. So the game does it, as its last act before.
static func by_editor() -> bool:
	return EngineDebugger.is_active()


static var _again := PackedStringArray()      # what the game is to be opened again with, once this one has put everything away

## The last thing the game does (main.gd, _exit_tree).
static func gone() -> void:
	if _again.is_empty():
		return
	var words := _again
	_again = PackedStringArray()
	if OS.create_process(OS.get_executable_path(), words) <= 0:
		push_warning("The game could not be opened again on the other land")
