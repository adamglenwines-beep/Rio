extends SceneTree
## O11 step 2, one door to the stock: the door does what the old lines did, and no script under scripts/ writes a
## town's stock anywhere else (scripts/stock_place.gd).
##   godot --headless --path godot --script res://tests/stock_place_test.gd

const DOOR := "res://scripts/stock_place.gd"
## Lines that write something called `stock` that is NOT a town's stock: a stall's, a store house's day, a record's.
## [file, how the line begins]. A new one goes here only if it is no town's stock.
const NOT_A_TOWNS := [
	["trades.gd", "stalls[open[i]].stock +="], ["trades.gd", "stalls[to].stock +="], ["trades.gd", "stalls[to_stalls[i].stall].stock +="],
	["trades.gd", "st0.stock[g] ="], ["trades.gd", "stores[store].stock[T.good] ="], ["trades.gd", "d.stock ="],
	["records.gd", "e.stock = now"], ["chain.gd", "last.stock ="], ["chain.gd", "s.stock ="]]
var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


## Every line of a script that writes to a stock: [line number, the line]. Found: `...stock[..] =` (and += -=),
## `x.stock =`, `x.stock.stone =`, `x.stock.erase()` and the like, and a write through a name given to a stock
## (`var st: Dictionary = b.stock` ... `st[g] =`) until the next function.
func writes(text: String) -> Array:
	var direct := RegEx.create_from_string("(stock(\"\\])?(\\[[^\\]]*(\\[[^\\]]*\\])?[^\\]]*\\])+\\s*[-+*/]?=(?!=))|(\\.stock(\"\\])?(\\.\\w+)?\\s*[-+*/]?=(?!=))|(\\bstock\\.(erase|clear|merge|assign|get_or_add)\\()")
	var alias := RegEx.create_from_string("\\bvar\\s+(\\w+)\\s*(:\\s*\\w*\\s*)?=\\s*[^#]*\\.stock(\\s+as\\s+Dictionary)?\\)?\\s*(#.*)?$")
	var names := {}
	var out := []
	var lines := text.split("\n")
	for i in lines.size():
		var line := lines[i].strip_edges()
		if line.begins_with("#"):
			continue
		if line.begins_with("func ") or line.begins_with("static func "):
			names = {}
		var code := line.get_slice("   #", 0)
		var hit := direct.search(code) != null
		for n in names:
			if RegEx.create_from_string("(^|[^.\\w])%s(\\[.*\\]|\\.\\w+)\\s*[-+*/]?=(?!=)|(^|[^.\\w])%s\\.(erase|clear|merge|assign|get_or_add)\\(" % [n, n]).search(code) != null:
				hit = true
		var a := alias.search(line)
		if a != null:
			names[a.get_string(1)] = true
		if hit:
			out.append([i + 1, line])
	return out


func scripts(dir: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(scripts(dir.path_join(d)))
	return out


func _initialize() -> void:
	# the scan itself sees each way of writing, and leaves reading alone
	for bad in ["b.stock[g] = 1", "Towns.book(t).stock[\"stone\"] -= 2", "stock[g] = int(stock[g]) - 1", "book.stock = {}",
			"b.stock.stone = 3", "b.stock.erase(g)", "book[\"stock\"][g] += 1",
			"var st: Dictionary = Towns.book(tid).stock\n\tst[g] = 2", "var held := b.stock\n\tif x:\n\t\theld.wood -= 1"]:
		ok(writes(bad).size() == 1, "the scan sees a write: %s" % bad.replace("\n", " / "))
	for fine in ["var n := int(b.stock.get(g, 0))", "if b.stock[g] == 0:", "var left := stock.duplicate()\n\tleft[g] = 1",
			"var stock := 0", "stock = int(st.stock)", "out[\"stock\"] <= 0", "## b.stock[g] = 1",
			"var st := b.stock\n\nfunc other() -> void:\n\tst[g] = 1"]:
		ok(writes(fine).is_empty(), "the scan lets a read be: %s" % fine.replace("\n", " / "))
	# no script writes a town's stock but the door
	var used := {}
	for path in scripts("res://scripts"):
		if path == DOOR:
			continue
		for w in writes(FileAccess.get_file_as_string(path)):
			var known := -1
			for k in NOT_A_TOWNS.size():
				if path.get_file() == NOT_A_TOWNS[k][0] and str(w[1]).begins_with(NOT_A_TOWNS[k][1]):
					known = k
			if known >= 0:
				used[known] = true
			ok(known >= 0, "%s:%d writes the stock outside stock_place.gd: %s" % [path, w[0], w[1]])
	for k in NOT_A_TOWNS.size():
		ok(used.has(k), "no line begins \"%s\" in %s any more: take it off the list" % [NOT_A_TOWNS[k][1], NOT_A_TOWNS[k][0]])
	# the door
	var st := {"wood": 5}
	var book := {"stock": st}
	for of in [book, st]:
		st.clear()
		st["wood"] = 5
		Stock.put(of, "wine", 0, "test")
		ok(st.has("wine") and st.wine == 0, "putting nothing still writes the good down, as the old lines did")
		Stock.put(of, "wood", 3, "test")
		Stock.take(of, "wood", 2, "test")
		ok(Stock.lying(of, "wood") == 6 and st.wood == 6, "put and take change the number: %d" % st.wood)
		Stock.set_aside(of, "wood", 4, "test")
		ok(st.wood == 2, "what is set aside is not free")
		Stock.give_back(of, "wood", 4, "test")
		ok(st.wood == 6, "given back, it is free again")
		Stock.take(of, "lime", 2, "test")
		ok(st.lime == -2, "nothing is clamped")
	Stock.set_all(book, {"salt": 1})
	ok(book.stock == {"salt": 1}, "the whole stock at once")
	Stock.clear(book)
	ok(book.stock.is_empty(), "cleared")
	# stone's origins go through the door
	Origins.ready()
	var was := Origins.on
	Origins.on = true
	var b := {"stock": {}, "stone_origin": "plain"}
	Stock.put(b, "stone", 6, "test", "plain")
	Stock.put(b, "stone", 4, "test", {"elba": 4})
	ok(b.stock.stone == 10 and Origins.total(Origins.heap(b)) == 10, "the heap adds up to the stock after stone comes in")
	var parts := Stock.take(b, "stone", 5, "test", true)
	ok(Origins.total(parts) == 5 and Origins.total(Origins.heap(b)) == 5 and b.stock.stone == 5, "stone taken by origin comes off the heap")
	ok(Stock.take(b, "stone", 1, "test").is_empty() and Stock.take(b, "wood", 1, "test", true).is_empty(), "no origins unless asked, and none for wood")
	Origins.on = was
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
