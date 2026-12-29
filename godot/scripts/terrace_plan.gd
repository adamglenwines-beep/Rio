extends RefCounted
## TH1 (29 Dec 2026, Adam: "you draw the length and then click on a couple of different height options to see what they would look like, and then when you're happy, click to
## build"): a terrace wall as a plan on the hill, for terrace_tool.gd. It is one he has just drawn, or one that stands and whose height he wants to change. Nothing is built and
## nothing paid; the plan stays where it is while he turns the view, until he builds or drops it. Here: what each height would be, and how it is shown. The buttons beside it are
## scripts/terrace_plan_ui.gd, the rules scripts/terraces.gd (Draft, at_height), words and numbers data/terraces.json (say, plan). Used by preload, without a class_name.

const Buttons := preload("res://scripts/terrace_plan_ui.gd")

var t: TerraceTool
var f: PlotField
var up := false
var from := {}                              # of one just drawn: {at, K (where it begins), end (where he clicked)}
var old := {}                               # of one that stands: the wall
var high := 0.0                             # the height that is chosen
var looks := {}                             # height -> what it would be (look)
var _for := ""                              # the town and the walls they were looked at in
var _stones: Node3D = null                  # the wall's own stones as they would stand
var _stones_for := ""
var _buttons: Buttons = null


func _init(tool: TerraceTool) -> void:
	t = tool
	f = tool.f


static func C() -> Dictionary:
	return Terraces.cfg.plan


func ui_key() -> String:
	return "%s%s" % ["p" if up else "", "o" if not old.is_empty() else ""]


# ---------------------------------------------------------------- its beginning and its end

## The second click: `plan` = what was drawn up to `end`.
func open_new(draft: Terraces.Draft, plan: Dictionary, end: Vector2, S: Dictionary) -> void:
	drop()
	from = {"at": draft.from.at, "K": draft.from.K, "end": end}
	high = draft.high
	looks[high] = _of_new(plan, high, S)                       # (what the click has worked out already)
	_open()


## A click with the button Height in hand: the terrace under the pointer.
func pick(p: Vector2) -> void:
	var w := Terraces.wall_at(p)
	if w.is_empty():
		t._say(t.say("no_wall"))
		return
	var why := t.say("at_works") if Terraces.under_way(w) else t.holds(w, "holds_high")
	if why != "":
		t._say(why)
		return
	drop()
	old = w
	high = Terraces.high_of(w)
	_open()
	look(high)
	t._redraw()


func _open() -> void:
	up = true
	_for = _key()
	f.note = ""
	t.lines()
	if f.game_ui:
		_buttons = Buttons.new(self)
		f.game_ui.add_child(_buttons)
		f.game_ui.move_child(_buttons, 0)


func drop() -> void:
	up = false
	from = {}
	old = {}
	looks = {}
	_no_stones()
	if _buttons != null:
		_buttons.visible = false
		_buttons.queue_free()
		_buttons = null


## Backspace: a new one goes back to its first click; one that stands is let go.
func back() -> void:
	var had := from
	drop()
	if not had.is_empty():
		t.draft = Terraces.Draft.new(had.at, t._stands(had.at), had.K, {}, null, high)
		if t.draft.why != "":
			t.draft = null
	f.note = ""
	t.lines()
	t._redraw()


func choose(h: float) -> void:
	if not up or str(look(h).why) != "":
		return
	high = h
	if old.is_empty():
		t.high = h                                             # (the next walls are begun so too, while the tool is in hand)
	t._redraw()


## Build it as it is shown. False: it cannot be.
func build() -> bool:
	if not up or not fresh():
		return false
	var L := look(high)
	if str(L.why) != "" or bool(L.same):
		t._say(L.why if str(L.why) != "" else t.say("same") % t.metres(high))
		return false
	var why := ""
	if old.is_empty():
		t._drawn = _mesh(L)
		why = t.build(L.plan)
	else:
		why = t.rebuild(old, L.plan)
	if why != "":
		t._say(why)
		return false
	var new := from.is_empty()
	drop()
	if new:                                                    # (one that stood: he picks the next terrace, or goes on drawing)
		f.note = ""
	t.lines()
	t._redraw()
	return true


# ---------------------------------------------------------------- what each height would be

func _key() -> String:
	return "%s|%d|%d|%s" % [f._zd_key(), f.plots.houses.size(), Terraces.version, t.crop]


## The town or the walls have changed since: everything is looked at anew. False when the wall that was to be changed is gone (then the plan is too).
func fresh() -> bool:
	if not up or _for == _key():
		return up
	_for = _key()
	looks = {}
	_stones_for = ""
	if not old.is_empty():
		var now := Terraces.wall(int(old.id))
		var why := "" if now.is_empty() or not Terraces.new_of(now).is_empty() else t.holds(now, "holds_high")
		if not is_same(now, old) and (now.is_empty() or Terraces.high_of(now) != Terraces.high_of(old)) or not Terraces.new_of(now).is_empty() or why != "":
			drop()
			if why != "":
				t._say(why)
			t.lines()
			t._redraw()
			return false
		old = now
	return true


## {high, plan, why ("" = it can be built, else in words), same (it is so high already), stone, back, area (flat ground, m2), was (the old one's), trees (that have to go), vines (some
## have to go), small (too small for a family then)}. Looked at once for each height.
func look(h: float) -> Dictionary:
	if looks.has(h):
		return looks[h]
	if old.is_empty():
		var d := Terraces.Draft.new(from.at, t._stands(from.at), from.K, {}, null, h)
		var P := d.to(from.end)
		looks[h] = _of_new(P, h)
	else:
		looks[h] = _of_old(h)
	return looks[h]


## `S`: its ground (Terraces.shape), when it was looked at already.
func _of_new(P: Dictionary, h: float, S := {}) -> Dictionary:
	var out := {"high": h, "plan": P, "why": "", "same": false, "stone": 0, "back": 0, "area": 0.0, "was": 0.0, "trees": 0, "vines": false, "small": false}
	if not P.ok:
		out.why = _no(str(P.stops) if str(P.get("stops", "")) != "" else str(P.why))
		return out
	if S.is_empty():
		S = Terraces.shape(P)
		P["soil"] = t.soil_of(P, S)
		out.why = t.check(P)
	out["ground"] = S
	out.stone = int(P.stone)
	out.area = Terraces.area(S)
	return out


func _of_old(h: float) -> Dictionary:
	var mid: Vector2 = old.line[old.line.size() / 2]
	var P := Terraces.at_height(old, h, Terraces.town_stop(f, mid, float(old.len) * 0.5 + 24.0))
	var out := {"high": h, "plan": P, "why": "", "same": absf(h - Terraces.high_of(old)) < 0.01, "stone": int(P.stone), "back": t.back_of(int(P.less)), "area": 0.0, "was": Terraces.area(old),
		"trees": 0, "vines": false, "small": false}
	if out.same:
		out.area = out.was
		return out
	if not P.ok:
		out.why = _no(str(P.why))
		return out
	var S := Terraces.shape(P)
	out["ground"] = S
	S.merge({"crop": old.crop, "root": old.get("root", old.line[0]), "keep": Terraces.keep_of(old)})
	out.area = Terraces.area(S)
	out["stairs"] = f.stairs().if_as(P, old)      # ST2
	if Terraces.is_crop(str(old.crop)):
		if Terraces.crop_of(str(old.crop)).has("tree"):
			out.trees = maxi(0, Terraces.rows(old).filter(Terraces.stands).size() - Terraces.rows(S).size())
		else:
			out.vines = out.area < out.was - 1.0
		out.small = Terraces.lack(old) == "" and Terraces.sown_area(S) < float(Terraces.cfg.crops.least_area)
	return out


func _no(what: String) -> String:
	var W: Dictionary = Terraces.cfg.say.high_no
	return t.say("not_here") % str(W.get(what, Terraces.word(what)))


## The row under the hint: what the chosen height means, in words.
func words() -> String:
	var L := look(high)
	if str(L.why) != "":
		return L.why
	if old.is_empty():
		return t.words(L.plan)
	if L.same:
		return t.say("same") % t.metres(high)
	var s := t.say("again") % [t.metres(high), t.metres(Terraces.high_of(old)), roundi(L.area), roundi(L.was), t.say("more") % L.stone if L.stone > 0 else (t.say("less") % L.back if L.back > 0 else t.say("nothing"))]
	var K := Terraces.crop_of(str(old.crop))
	if L.trees > 0:
		s += t.say("goes") % [L.trees, K.what]
	elif L.vines:
		s += t.say("goes_vines")
	for i in 2:                                                    # ST2: his stairs there
		if int((L.stairs as Array)[i]) > 0:
			s += t.say(["stairs_turn", "stairs_go"][i]) % int(L.stairs[i])
	if L.small:
		s += t.say("too_small") % [str(Trades.cfg.trades[K.trade].name).trim_suffix(" family"), int(Terraces.cfg.crops.least_area)]
	if t.short(L.plan):
		s += " " + HarbourSite.short_words(t.price(L.plan), Towns.book(int(old.town)).stock, t._payer())
	return s


## Is there too little stone for it now? (It is begun all the same: the rest is carried there.)
func short() -> bool:
	return str(look(high).why) == "" and t.short(look(high).plan)


# ---------------------------------------------------------------- how it is shown

func preview(mb: MeshBuilder) -> void:
	if not up:                                                 # (the button Height, and no terrace picked yet: the one under the pointer is outlined)
		var w := Terraces.wall_at(f._hover) if f._hover_ok else {}
		f.note = ""
		if not w.is_empty():
			var no := t.say("at_works") if Terraces.under_way(w) else ""
			t.mark(mb, w, t._col("lit") if no == "" else t._col("bad"))
			f.note = no
		return
	if not fresh():
		return
	var t0 := Time.get_ticks_usec()
	if old.is_empty():
		t.town = f.owner_town(from.at, true)
	else:
		t.town = int(old.town)
	var L := look(high)
	f.note = words()
	mb.merge(_mesh(L))
	if _stones != null and _stones_for != _stones_key():       # (the new ones come in the next picture: next)
		_no_stones()
	t.last["plan"] = (Time.get_ticks_usec() - t0) / 1000.0


## Its top edge as a line, the flat ground behind it as a pale sheet, a post at each end; where one is made lower, what goes, in red.
func _mesh(L: Dictionary) -> MeshBuilder:
	if L.has("mesh"):
		return L.mesh
	var mb := MeshBuilder.new()
	L["mesh"] = mb
	var P: Dictionary = L.plan
	var line: PackedVector2Array = P.get("line", PackedVector2Array())
	if line.size() < 2:
		return mb
	var acc := Terraces.lengths(line)
	var long := acc[acc.size() - 1]
	var E := Terraces.foot_of(P)
	var lower: bool = not old.is_empty() and float(P.high) < Terraces.high_of(old) - 0.01
	var short_: bool = str(L.why) == "" and t.short(P)
	var rim := t._col("amber" if short_ else "band").lerp(Color.WHITE, float(C().rim))
	rim.a = 1.0
	var high_at := func(s: float, h: float) -> float: return smoothstep(0.0, Terraces.TAPER, s) * smoothstep(0.0, Terraces.TAPER, long - s) * h
	var n := ceili(long / 0.75)
	var pa := line[0]
	var a := 0.0
	var half := t._thick(line[line.size() / 2], float(C().edge_px))
	for i in range(1, n + 1):
		var b := long * i / n
		var pb := Terraces.at_length(line, acc, b)
		if pa.distance_to(pb) > 1e-3:
			var ya: float = E + high_at.call(a, float(P.high))
			var yb: float = E + high_at.call(b, float(P.high))
			var out := (pb - pa).orthogonal().normalized() * float(C().before)      # (in front of the wall that stands there, so that it is seen: the hill is on the line's left)
			if out.dot(Terraces.grad(P.isle, pa)) > 0.0:
				out = -out
			if lower:
				var oa: float = E + high_at.call(a, Terraces.high_of(old))
				var ob: float = E + high_at.call(b, Terraces.high_of(old))
				mb.quad("preview", Vector3(pa.x + out.x, ya, pa.y + out.y), Vector3(pb.x + out.x, yb, pb.y + out.y), Vector3(pb.x + out.x, ob, pb.y + out.y), Vector3(pa.x + out.x, oa, pa.y + out.y), Vector3.UP, _goes())
			t._strip(mb, pa + (out if lower else Vector2.ZERO), pb + (out if lower else Vector2.ZERO), ya + 0.12, yb + 0.12, half, rim)
		pa = pb
		a = b
	for e in ([Terraces.TAPER, long - Terraces.TAPER] if long > 2.0 * Terraces.TAPER else [long * 0.5]):
		t._post(mb, Terraces.at_length(line, acc, e), E, rim, float(P.high))
	var pale := t._col("flat" if str(L.why) == "" else "bad")
	if not lower:
		_sheet(mb, P, L.ground if L.has("ground") else Terraces.shape(P), -1e9, pale, 0.0)
	else:                                                      # (the ground that stays flat lies under the old one: that one's own flat is marked, red where it goes)
		var O := {"isle": old.isle, "K": old.K, "high": Terraces.high_of(old)}
		_sheet(mb, O, old, Terraces.top_of(P), _goes(), 0.02)
	return mb


func _goes() -> Color:
	var c := t._col("bad")
	return Color(c.r, c.g, c.b, float(C().goes))


## The flat of a wall, or only what of it lies over hill that is higher than `over`.
func _sheet(mb: MeshBuilder, P: Dictionary, w: Dictionary, over: float, pale: Color, lift: float) -> void:
	for q in TerraceTool.flat_of(P, w, over):
		var c := []
		for e in q:
			c.append(Color(pale.r, pale.g, pale.b, pale.a * e[1]))
		var up_ := Vector3.UP * lift
		mb.tri3("preview", q[0][0] + up_, q[1][0] + up_, q[2][0] + up_, Vector3.UP, Vector3.UP, Vector3.UP, c[0], c[1], c[2])


func _no_stones() -> void:
	if _stones != null:
		_stones.visible = false
		_stones.queue_free()
		_stones = null
	_stones_for = ""


func _stones_key() -> String:
	return "%s|%s|%s" % [_for, high, old.get("id", 0)]


## One thing in each picture that no click should wait for: the stones of the wall as it is shown, then the heights nobody has asked for yet.
func next() -> void:
	if _stones_for != _stones_key():
		_show_stones(look(high))
		return
	for h in Terraces.heights():
		if not looks.has(h):
			look(h)
			return


## The stones the wall would have, laid by the code that lays the real ones. (A lower one is shown before the wall that stands.)
func _show_stones(L: Dictionary) -> void:
	_no_stones()
	_stones_for = _stones_key()
	if str(L.why) != "" or L.same or f.terrace_view == null or not f.terrace_view.walls.has(int(L.plan.isle)):
		return
	var W: TerraceWalls = f.terrace_view.walls[int(L.plan.isle)]
	var made := {}
	Terraces.as_if(L.plan, old, func(w: Dictionary) -> void: made.merge(W.works_lay(w)))
	_stones = Node3D.new()
	_stones.name = "PlannedWall"
	for k: String in made:
		if k.begins_with("Rock") and not old.is_empty():       # (the boulders at its ends lie there already)
			continue
		var b := W._batch(k, made[k])
		if b.is_empty():
			continue
		var mm: MultiMesh = b[1].mm
		for i in mm.instance_count:
			mm.set_instance_transform(i, made[k].xf[i])
		if k.begins_with("Wall") and not old.is_empty():
			var mat := TerraceLook.wall_material().duplicate() as ShaderMaterial
			mat.set_shader_parameter("stand_out", float(mat.get_shader_parameter("stand_out")) + float(C().before) * 0.5)
			(b[0] as MultiMeshInstance3D).material_override = mat
		_stones.add_child(b[0])
	(W as Node3D).get_parent().add_child(_stones)


## Where on the screen the buttons go: over the middle of its top edge; Vector2.INF when that is behind the camera.
func spot() -> Vector2:
	var P: Dictionary = look(high).plan
	var line: PackedVector2Array = P.get("line", PackedVector2Array())
	var cam := f.get_viewport().get_camera_3d()
	if cam == null or line.size() < 2:
		return Vector2.INF
	var p := Terraces.at_length(line, Terraces.lengths(line), Terraces.lengths(line)[-1] * 0.5)
	var at := Vector3(p.x, Terraces.top_of(P) + float(C().over), p.y)
	return Vector2.INF if cam.is_position_behind(at) else cam.unproject_position(at)
