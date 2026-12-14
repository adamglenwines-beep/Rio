class_name Track
extends RefCounted
## Plan T3 (v1.203): track a good on the map. Rules only: which good is tracked, and from a town's plain
## facts, the marks to stand over places and the lines for loads on the move. Numbers and words in
## data/track.json. track_view.gd draws what this returns; plot_field.track_facts gathers the facts
## from what the day's rules already worked out.

static var cfg := {}
static var good := ""                  # the key being tracked ("" = none), as the Production screen names goods
static var version := 0                # goes up on every change, so drawing code can follow it
static var off := false                # --notrack


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/track.json"))


static func on() -> bool:
	ready()
	return bool(cfg.on) and not off


static func can(key: String) -> bool:
	return on() and key != "" and not (key in cfg.no_track)


## Switch tracking of this good on, or off if it is the one tracked. Returns the good now tracked.
static func toggle(key: String) -> String:
	if not can(key):
		return good
	good = "" if good == key else key
	version += 1
	return good


static func stop() -> bool:
	if good == "":
		return false
	good = ""
	version += 1
	return true


## The picture's name (in data/icons.json) for a good.
static func icon_of(key: String) -> String:
	ready()
	return str(cfg.icons.get(key, key))


static func _say(what: String, n: int, more := {}) -> String:
	var t := str(cfg.words[what]).replace("{n}", str(n))
	for k in more:
		t = t.replace("{" + str(k) + "}", str(more[k]))
	return t


## The marks and lines for one town. F (all optional):
##  makers [{at, made}], users [{at, used}], stalls [{at, stock, sold}], stores [{at, n}], doors [{at, sold}],
##  pool {at, n} (a stored good's heap), sites [{at, n}], queue [{at, n}] (lying at a maker's house),
##  idle [{at, reason, n, words, soft}], reasons {reason: short words},
##  hauls [{path: PackedVector2Array, n, sea}].
## Returns {"marks": [{at, lines: [String], count, head? ("3 side by side, each:"), stuck: bool, roles: [maker/user/holder/site/stuck]}], "lines": [{path, n, sea}]}. One mark a
## place: what happens at one spot is listed together, the stuck lines first.
static func marks(F: Dictionary) -> Dictionary:
	ready()
	var by := {}
	var order := []
	var add := func(at: Vector2, role: String, text: String, stuck: bool) -> void:
		var k := str(at.snapped(Vector2(0.5, 0.5)))
		if not by.has(k):
			by[k] = {"at": at, "lines": [], "stuck": false, "roles": []}
			order.append(k)
		var m: Dictionary = by[k]
		if not (role in m.roles):
			m.roles.append(role)
		if text in m.lines:
			return
		if stuck:
			var first := 0
			while first < m.lines.size() and first < int(m.get("n_stuck", 0)):
				first += 1
			m.lines.insert(first, text)
			m["n_stuck"] = int(m.get("n_stuck", 0)) + 1
			m.stuck = true
		else:
			m.lines.append(text)
	var told := {}                                            # places whose waiting goods an idle line already tells
	var queued := {}
	for q in F.get("queue", []):
		if int(q.n) > 0:
			queued[str((q.at as Vector2).snapped(Vector2(0.5, 0.5)))] = true
	for w in F.get("idle", []):
		if not w.has("at"):
			continue
		if str(w.reason) in cfg.left_reasons and int(w.get("n", 0)) <= 0 and queued.has(str((w.at as Vector2).snapped(Vector2(0.5, 0.5)))):
			continue                                          # the queue's line says it with the amount
		var reason := str(F.get("reasons", {}).get(str(w.reason), str(w.reason)))
		var text := reason
		if str(w.reason) in cfg.left_reasons and int(w.get("n", 0)) > 0:
			text = _say("left", int(w.n), {"reason": reason})
			told[str((w.at as Vector2).snapped(Vector2(0.5, 0.5)))] = true
		add.call(w.at, "stuck", text, true)
	for q in F.get("queue", []):
		if int(q.n) > 0 and not told.has(str((q.at as Vector2).snapped(Vector2(0.5, 0.5)))):
			add.call(q.at, "stuck", _say("queue", int(q.n)), true)
	for m in F.get("makers", []):
		if int(m.get("made", 0)) > 0:
			add.call(m.at, "maker", _say("maker", int(m.made)), false)
	for u in F.get("users", []):
		if int(u.get("used", 0)) > 0:
			add.call(u.at, "user", _say("user", int(u.used)), false)
	for s in F.get("stalls", []):
		var left := int(s.stock) - int(s.get("sold", 0))
		if int(s.stock) <= 0:
			continue
		add.call(s.at, "holder", _say("stall_sold", int(s.get("sold", 0)), {"left": left}) if int(s.get("sold", 0)) > 0 else _say("stall", int(s.stock)), false)
	for s in F.get("stores", []):
		if int(s.n) > 0:
			add.call(s.at, "holder", _say("store", int(s.n)), false)
	for d in F.get("doors", []):
		if int(d.get("sold", 0)) > 0:
			add.call(d.at, "holder", _say("door", int(d.sold)), false)
	var pool: Dictionary = F.get("pool", {})
	if not pool.is_empty() and int(pool.n) > 0:
		add.call(pool.at, "holder", _say("pool", int(pool.n)), false)
	for s in F.get("sites", []):
		if int(s.n) > 0:
			add.call(s.at, "site", _say("site", int(s.n)), false)
	var lines := []
	for h in F.get("hauls", []):
		if int(h.n) > 0 and (h.path as PackedVector2Array).size() >= 2:
			lines.append({"path": h.path, "n": int(h.n), "sea": bool(h.get("sea", false))})
	var out := []
	for k in order:                                           # neighbours that say the same become one mark, so they do not pile up
		var m: Dictionary = by[k]
		m.erase("n_stuck")
		m["count"] = 1
		var joined := false
		for o in out:
			if o.lines == m.lines and o.stuck == m.stuck and (o.first as Vector2).distance_to(m.at) <= float(cfg.merge_m):
				o.at = ((o.at as Vector2) * float(o.count) + (m.at as Vector2)) / float(int(o.count) + 1)
				o.count = int(o.count) + 1
				for r in m.roles:
					if not (r in o.roles):
						o.roles.append(r)
				joined = true
				break
		if not joined:
			m["first"] = m.at
			out.append(m)
	for o in out:
		o.erase("first")
		if int(o.count) > 1:
			o["head"] = str(cfg.words.many).replace("{k}", str(int(o.count)))
	return {"marks": out, "lines": lines}


## How many marks of each role, and how many are stuck (for tests and the report).
static func tally(res: Dictionary) -> Dictionary:
	var t := {"marks": 0, "lines": (res.lines as Array).size(), "stuck": 0, "maker": 0, "holder": 0, "site": 0, "user": 0}
	for m in res.marks:                                       # a joined mark counts as the places it stands for
		var k := int(m.get("count", 1))
		t.marks += k
		if bool(m.stuck):
			t.stuck += k
		for r in m.roles:
			if str(r) != "stuck" and t.has(str(r)):
				t[str(r)] += k
	return t
