extends SceneTree
## MASON1: a big harbour with stonemasons stays whole over two years; one without gets slower and recovers; a small one needs nothing.
##   godot --headless --path godot -s tests/harbour_upkeep_test.gd

const U := preload("res://scripts/harbour_upkeep.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## So many sunrises: how many of them it was slow, and what was used.
func _play(book: Dictionary, built: Dictionary, men: int, from: int, to: int) -> Dictionary:
	var out := {"slow": 0, "stone": 0, "wood": 0, "said": []}
	for d in range(from, to):
		var r := U.step(book, built, men, d > 0 and d % 16 == 0)
		for g in ["stone", "wood"]:
			book.stock[g] -= int(r[g])
			out[g] += int(r[g])
		if r.said != "":
			out.said.append(r.said)
		out.slow += 1 if U.slow(book) else 0
	return out


func _init() -> void:
	U.ready()
	var big := {"stone": 300, "wood": 60}
	ok(U.wanted(big) == 2 and U.wanted({"stone": 39, "wood": 90}) == 0 and U.wanted({"stone": 40, "wood": 0}) == 1, "one family for 200 stone, none for a small harbour")
	var a := {"stock": {"stone": 100, "wood": 100}}
	var r := _play(a, big, 2, 0, 48)
	ok(r.slow == 0 and r.stone == 30 and r.wood == 12 and not a.has("mend"), "two years with masons: whole, and a twentieth of the stone and a tenth of the wood each year: %s" % str(r))
	var b := {"stock": {"stone": 100, "wood": 100}}
	r = _play(b, big, 0, 0, 32)
	ok(r.slow > 0 and r.stone == 0 and U.times(b) == 1.25 and r.said == ["slow"], "without masons it gets slower, and says so once")
	r = _play(b, big, 2, 33, 40)
	ok(U.times(b) == 1.0 and r.said == ["mended"], "and mending puts it right")
	_play(b, big, 0, 40, 400)
	ok(int(b.mend.stone) == 30 and int(b.mend.wood) == 12, "never more than two years' worth")
	var c := {"stock": {"stone": 0, "wood": 0}}
	_play(c, big, 2, 0, 30)
	ok(int(c.stock.stone) == 0 and U.slow(c), "no stone in the stock: nothing is mended, and the stock does not fall below nothing")
	var d := {"stock": {"stone": 50, "wood": 50}}
	r = _play(d, {"stone": 39, "wood": 90}, 1, 0, 64)
	ok(r.stone + r.wood + r.slow == 0, "a small harbour needs none")
	print("harbour_upkeep_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
