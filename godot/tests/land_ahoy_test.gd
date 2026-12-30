extends SceneTree
## AHOY1: land is sighted a little before the boat is there, once, by its real course; the good news waits for a click or two sunrises, goes into a save and is gone with a new game.
##   godot --headless --path godot --script res://tests/land_ahoy_test.gd

const News := preload("res://scripts/news.gd")
const Ahoy := preload("res://scripts/land_ahoy.gd")
var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


## Sail on in steps of so many seconds until land is sighted; how many metres of the course are left then (-1: never).
func left(t: Dictionary, step: float) -> float:
	var long := SeaLanes.length(t.path)
	for i in 100000:
		Chart.go(step)
		Ahoy.look()
		if News.has(Ahoy.key(str(t.isle))):
			return (1.0 - float(Chart.at(t).t)) * long if float(t.gone) < float(t.secs) else 0.0
		if float(t.gone) > float(t.secs):
			return -1.0
	return -1.0


func send(isle: String, long: float, boat := "gozzo") -> Dictionary:
	var S: Dictionary = Island.isles[Island.index_of(isle)]
	var b: Vector2 = S.at + Vector2(-300, 0)
	var way := PackedVector2Array([b + Vector2(-long * 0.5, long * 0.5), b + Vector2(-long * 0.5, 0), b])     # (round a corner: much nearer as the crow flies)
	return Chart.send(0, isle, boat, SeaSpeed.seconds(boat, SeaLanes.length(way)), way[0], b, way)


func _initialize() -> void:
	Island.ready()
	Chart.ready()
	Chart.on = true
	Chart.reset("capraia")
	News.ready()
	News.reset()
	var sight := float(News.cfg.land.sight)
	var far := send("giannutri", 2000.0)
	var m := left(far, 0.25)
	ok(m <= sight and m > sight - 3.0, "sighted with %.0f m of its course left (%.1f)" % [sight, m])
	ok(not Chart.known("giannutri"), "and not charted yet")
	ok(News.list.size() == 1 and News.fresh.size() == 1 and str(News.list[0].line) == "Giannutri", "one button, new, with its name: %s" % str(News.list))
	var S: Dictionary = Island.isles[Island.index_of("giannutri")]
	ok((News.list[0].at as Vector2).distance_to(S.at) < (far.b as Vector2).distance_to(S.at), "it leads to the shore, not to the sea")
	News.drop(Ahoy.key("giannutri"))
	Chart.go(1.0)
	Ahoy.look()
	ok(News.list.is_empty() and News.fresh.is_empty(), "clicked: it does not come again")
	Chart.go(float(far.secs) - float(far.gone))
	Ahoy.look()
	ok(Chart.news().charted == ["giannutri"] and Ahoy.told("giannutri"), "charted: the line of text need not say it")
	# two at once, a short way, long steps
	var a := send("palmaria", 700.0)
	var b := send("gorgona", 200.0)
	m = left(b, 0.25)
	ok(m > 0.0 and m <= 0.4 * 200.0 + 1.0, "a short way: not before %.0f %% of it is behind the boat (%.1f m left)" % [100.0 * float(News.cfg.land.half), m])
	m = left(a, 12.0)
	ok(m > 0.0 and m <= sight, "steps of twelve seconds: still before it is there (%.1f)" % m)
	ok(News.list.size() == 2, "two islands, two buttons")
	Chart.go(500.0)
	Ahoy.look()
	Chart.news()
	ok(Ahoy.told("palmaria") and str(News.list[1].line) == "Palmaria, charted", "the button that still stands says so: %s" % str(News.list))
	# there in one step
	Chart.reset("capraia")
	News.reset()
	var q := send("giannutri", 300.0)
	Chart.go(float(q.secs) + 1.0)
	Ahoy.look()
	ok(News.list.size() == 1, "there in one step: told all the same")
	# known meanwhile
	Chart.reset("capraia")
	News.reset()
	q = send("giannutri", 300.0)
	Chart.go(1.0)
	Chart.see("giannutri")
	Ahoy.look()
	Chart.go(float(q.secs))
	Ahoy.look()
	ok(News.list.is_empty(), "an island known before the boat sights it is no news")
	# N37: a boat called home is not out for land
	Chart.reset("capraia")
	Chart.call_home(0, "gozzo", q.path, true, 1)
	Chart.go(10000.0)
	Ahoy.look()
	ok(News.list.is_empty(), "a route's boat sailing home sights nothing")
	# sunrises, save, reset
	Records.today = 7
	News.tell("land", "a", Vector2(1, 2), "A")
	News.tell("land", "a", Vector2(1, 2), "A")
	News.tell("nothing of the kind", "b", Vector2.ZERO)
	ok(News.list.size() == 1, "the same news twice is one button; an unknown kind is none")
	Records.today = 8
	News.tidy()
	ok(News.list.size() == 1, "still there after one sunrise")
	var kept = str_to_var(var_to_str(News.to_save()))
	News.reset()
	ok(News.list.is_empty() and News.fresh.is_empty(), "a new game has none")
	News.from_save(kept)
	ok(News.has("a") and News.fresh.is_empty(), "loaded: it stands there, without the bell")
	Records.today = 9
	News.tidy()
	ok(News.list.is_empty(), "gone at the second sunrise")
	News.from_save(null)
	ok(News.list.is_empty(), "a save without news")
	for k in News.cfg.kinds:
		var K: Dictionary = News.cfg.kinds[k]
		ok(ResourceLoader.exists("res://ui/news/%s.svg" % K.picture) and ResourceLoader.exists("res://sounds/%s.ogg" % K.sound), "its picture and its sound are there: " + str(k))
		ok(FileAccess.get_file_as_string("res://sounds/licences.txt").contains(str(K.sound) + ".ogg"), "the maker of its sound is named")
	print("Land ahoy tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
