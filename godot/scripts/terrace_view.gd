class_name TerraceView
extends Node3D
const Pace := preload("res://scripts/pace.gd")
## K7: draws the terraces the player builds. The rules are scripts/terraces.gd; nobody has to tell this one that something changed: it looks at
## Terraces.new_ground in every picture. Then, so that no picture has to wait:
##   1. the tiles of ground a wall reaches are worked out beside the game, on the other processors (main.gd island_tile_parts);
##   2. they are made into meshes and the wall's stones are laid, a little in each picture, and all of it is shown at once;
##   3. what stands on that ground (plants, trees, the grass by the camera) is set again, only inside the piece that changed.
## all_now() does the same at once (tests, a game being loaded).

var main                                  # main.gd: makes the tiles
var grounds := {}                         # island -> {hf (the ground without the player's terraces), now (with them), parts, n, half, at, depth, rock, walled, tiles: {corner -> [near, far]}, near, far}
var mats := []                            # the ground's material and the walls'
var walls := {}                           # island -> TerraceWalls with all his walls there
var cover: GroundCover
var field: PlotField
var last := {}                            # for the timing notes: how long each part of the last change took (ms)
var _gcfg := {}
var _job := {}                            # being worked out: {ids, jobs, made, boxes, since}
var _steps := []                          # what is still to do, in order: [what, Callable]
var _set_up := false
var _pace: Pace = Pace.new()              # the plants: too long for one picture
var _going := false                       # they are being set
var _day := 0                             # GROW1: Records.today when last looked
var _seen := 0                            # Terraces.turn when last looked
var works := {}                           # N17: number of a wall that is being built -> TerraceLaying


## main.gd hands over one island's ground as it builds it. Gives back its heights with the terraces that already stand.
func know(i: int, G: Dictionary) -> PackedFloat32Array:
	Terraces.ready()
	var now: PackedFloat32Array = (G.hf as PackedFloat32Array).duplicate()
	lift_corners(now, Island.isles[i].h, G.n, Terraces.of_isle(i), Terraces.of_isle(i))
	G["now"] = now
	grounds[i] = G
	return now


## The heights at the corners of these squares.
static func lift_corners(now: PackedFloat32Array, h: PackedFloat32Array, n: int, grid: Dictionary, squares) -> void:
	for k in squares:
		var bands: Array = grid.get(k, [])
		if bands.is_empty():
			continue
		for e in [[k, 0], [k + 1, 1], [k + n + 1, 2], [k + n, 3]]:
			var y := Terraces.lift_corner(h[e[0]], bands, e[1])
			if y != h[e[0]]:
				now[e[0]] = y


## Once the plants and the town are there.
func setup(cover_: GroundCover, field_: PlotField, gcfg: Dictionary) -> void:
	cover = cover_
	field = field_
	field.terrace_view = self
	_gcfg = gcfg
	cover.terraces_rock = _in_rock
	for i in grounds:
		var W := TerraceWalls.new()
		W.name = "PlayerWalls"
		W.cfg = gcfg.terrace_walls
		W.vcfg = gcfg.vines
		W.mat = main.terrace_piece_mat
		W.cover = cover
		W.origin = grounds[i].at
		(grounds[i].near as Node3D if grounds[i].has("near") else self).add_child(W)      # (with the island's near ground: gone when it is far off)
		walls[i] = W
	_set_up = true
	var flats := FlatFieldView.new()                           # DEMO-TERR3: the vines of the flat fields
	flats.name = "FlatFields"
	add_child(flats)
	if Terraces.may.is_empty():
		get_tree().create_timer(3.0).timeout.connect(_lines_make)
	_seen = Terraces.turn
	Terraces.new_ground = []
	var keys := {}
	for i in walls:
		keys = {}
		for w in Terraces.walls:
			if w.isle == i and not Terraces.under_way(w):
				walls[i].own_lay(w, keys)
				if not Terraces.new_of(w).is_empty():             # TH1: it is being made higher or lower: its stones are the works' (TerraceLaying)
					walls[i].own_no_stones(int(w.id))
		if not keys.is_empty():
			walls[i].own_show(keys)


## After every change to the town: pieces that stand where something is built now are hidden, as on the island's own walls.
func rehide() -> void:
	for i in walls:
		if not (walls[i] as TerraceWalls).own.is_empty():
			walls[i].rehide()


func busy() -> bool:
	return not _job.is_empty() or _going or not _steps.is_empty() or Terraces.turn != _seen


var _stairs_for := -1
func _process(_dt: float) -> void:
	var _fz := Time.get_ticks_usec()                         # O4: a named part of the freeze log
	_some_walls(_dt)
	FreezeLog.part("terraces", _fz)


func _some_walls(_dt: float) -> void:
	if not _set_up:
		return
	if Terraces.at_work or not works.is_empty() or field.terraces().ground_due:
		_works()
	field.stairs().grew()                                      # ST2: his stairs go up and down with it
	if not _lines_job.is_empty() or _lines_now != (1.0 if _lines_want else 0.0):
		_lines_step()
	if not _job.is_empty():
		if (_job.ids as Array).all(func(id: int) -> bool: return WorkerThreadPool.is_task_completed(id)):
			_wait()
			_made()
		return
	if _going or not _steps.is_empty():
		var until := Time.get_ticks_usec() + int(float(Terraces.cfg.look.ms) * 1000.0)
		while _going or not _steps.is_empty():
			_one_step(until)
			if Time.get_ticks_usec() >= until:
				return
		return
	if _day != Records.today:                               # GROW1: what he planted has grown a little
		_day = Records.today
		_grown()
	var stairs_ := Ramps.version * 1000003 + Terraces.version
	if stairs_ != _stairs_for and not field.old_town():     # TERR1: his stairs were put there, changed or taken away: the wall's top stones make room, or close again
		_stairs_for = stairs_
		for i in walls:
			var W: TerraceWalls = walls[i]
			for w in Terraces.walls:
				if w.isle == i and not Terraces.under_way(w) and Terraces.new_of(w).is_empty() and W.cut_moved(w):
					_steps.append(["stones", func():
						var keys := {}
						_lay(W, w, keys)
						W.own_show(keys)])
	if Terraces.turn != _seen:                              # (a number: quicker to ask in every picture than a list)
		_seen = Terraces.turn
		_begin()


## GROW1: once a day, and only where something still grows. A plant is drawn bigger in steps, so on most days nothing changes.
func _grown() -> void:
	var young := Terraces.walls.filter(func(w) -> bool: return Terraces.young(w) or int(w.get("drawn", 0)) != 0)
	young = young.filter(func(w) -> bool: return int(w.get("drawn", -1)) != Terraces.look_of(w))
	if FlatFields.list.any(func(F): return FlatFields.size_of(F) < 1.0 or float(F.get("drawn", 1.0)) < 1.0) and field.trees != null:      # DEMO-TERR3: flat fields grow too
		for F in FlatFields.list:
			F["drawn"] = FlatFields.size_of(F)
		_steps.append(["trees", func(): field.trees.planted()])
	if young.is_empty():
		return
	var trees := false
	for w in young:
		w["drawn"] = Terraces.look_of(w)
		trees = trees or Terraces.crop_of(str(w.crop)).has("tree")
		if str(w.crop) == "vines" and walls.has(w.isle):
			_steps.append(["vines", func():
				var keys := {}
				walls[w.isle].own_vines_grow(w, keys)
				walls[w.isle].own_show(keys)])
	if trees and field.trees != null:
		_steps.append(["trees", func(): field.trees.planted()])


## N17: walls that are being built: their stones, and the ground behind them. A finished one is let go when the wall that takes its place is shown (_made).
func _works() -> void:
	if Terraces.at_work or field.terraces().ground_due:
		field.terraces().go_on(false, not busy())
	for w in Terraces.walls:
		if Terraces.under_way(w) and not works.has(w.id):
			var t0 := Time.get_ticks_usec()
			works[w.id] = TerraceLaying.new(field, w, walls[w.isle])
			(walls[w.isle] as Node3D).get_parent().add_child(works[w.id])
			last["works"] = (Time.get_ticks_usec() - t0) / 1000.0
	for id in works:
		if is_same(Terraces.wall(id), works[id].w):
			works[id].look()


## Those that are finished, or were given up.
func _works_gone() -> void:
	for id in works.keys():
		var now := Terraces.wall(id)
		if not is_same(now, works[id].w) or not Terraces.under_way(now):
			works[id].queue_free()
			works.erase(id)


func _exit_tree() -> void:
	if not _job.is_empty():
		_wait()
		_job = {}
	Terraces.let_go = true
	for id in _lines_job.get("ids", []):
		WorkerThreadPool.wait_for_task_completion(id)
	Terraces.let_go = false


func _wait() -> void:
	for id in _job.ids:
		WorkerThreadPool.wait_for_task_completion(id)


func _lay(W: TerraceWalls, w: Dictionary, keys: Dictionary) -> void:
	if Terraces.wall(w.id).is_empty():
		return
	W.own_lay(w, keys)
	if not Terraces.new_of(w).is_empty():                      # (TH1: its height is being changed since this was asked for)
		W.own_no_stones(int(w.id), keys)


## Everything at once.
func all_now() -> void:
	while _set_up and busy():
		if _job.is_empty() and not _going and _steps.is_empty():
			_seen = Terraces.turn
			_begin()
		if not _job.is_empty():
			_wait()
			_made()
		while _going or not _steps.is_empty():
			_one_step(0)


## The next thing to do, or the next part of the plants, until `until` (0: to its end).
func _one_step(until: int) -> void:
	var t := Time.get_ticks_usec()
	var s: Array = ["plants"] if _going else _steps.pop_front()
	if _going:
		_pace.share(until)
	elif s[0] == "plants":
		_going = true
		_pace.share(until, s[1])
	else:
		(s[1] as Callable).call()
	last[s[0]] = snappedf(float(last.get(s[0], 0.0)) + (Time.get_ticks_usec() - t) / 1000.0, 0.01)


# ---------------------------------------------------------------- 1. the tiles

func _begin() -> void:
	var t0 := Time.get_ticks_usec()
	var boxes := {}                                            # island -> [the pieces of its grid that changed]
	var soft := Terraces.new_ground.all(func(c) -> bool: return c.size() > 2)      # N17: only the ground behind the masons rose: plants, far copies and icons wait until the wall is finished
	for c in Terraces.new_ground:
		if (c[1] as Rect2i).size != Vector2i.ZERO and grounds.has(c[0]) and not (boxes.get_or_add(c[0], []) as Array).has(c[1]):
			boxes[c[0]].append(c[1])
	Terraces.new_ground = []
	last = {}
	if boxes.is_empty():
		return
	var T := int(Island.cfg.ground.tile)
	var jobs := []
	for i in boxes:
		var G: Dictionary = grounds[i]
		var n: int = G.n
		var grid := Terraces.of_isle(i)
		var now: PackedFloat32Array = G.now
		G.now = PackedFloat32Array()                           # (so that it is not copied when it is written to)
		var squares := []
		for r: Rect2i in boxes[i]:
			for z in range(r.position.y, r.end.y + 1):
				for x in range(r.position.x, r.end.x + 1):
					now[z * n + x] = G.hf[z * n + x]
			var about := r.grow(1)
			for z in range(about.position.y, about.end.y):
				for x in range(about.position.x, about.end.x):
					if grid.has(z * n + x):
						squares.append(z * n + x)
		lift_corners(now, Island.isles[i].h, n, grid, squares)
		G.now = now
		var own := grid.duplicate()                            # the other processors get their own list: this one may change under way
		for at: Vector2i in G.tiles:
			var r := Rect2i(at, Vector2i(T, T))
			if boxes[i].any(func(b: Rect2i) -> bool: return b.intersects(r)):
				jobs.append([i, at, G.hf, G.parts, n, G.half, G.at, at.x, at.y, mini(at.x + T, n - 1), mini(at.y + T, n - 1), G.depth, G.rock, G.walled, own])
	var made := []
	made.resize(jobs.size())
	var maker = main
	var work := func(k: int) -> void:
		var j: Array = jobs[k]
		made[k] = maker.island_tile_parts(j[2], j[3], j[4], j[5], j[6], j[7], j[8], j[9], j[10], j[11], j[12], j[13], j[14])
	_job = {"ids": range(jobs.size()).map(func(k: int) -> int: return WorkerThreadPool.add_task(work.bind(k), false, "terraces")), "jobs": jobs, "made": made, "boxes": boxes, "since": Time.get_ticks_usec(), "turn": Terraces.turn, "soft": soft}
	last["begin"] = (Time.get_ticks_usec() - t0) / 1000.0
	last["tiles"] = jobs.size()


# ---------------------------------------------------------------- 2. meshes and stones, then all of it at once

func _made() -> void:
	var J := _job
	_job = {}
	last["beside the game"] = (Time.get_ticks_usec() - int(J.since)) / 1000.0
	var ready_ := []                                           # [node, its new mesh]
	for k in J.jobs.size():
		_steps.append(["meshes", func(): ready_.append([grounds[J.jobs[k][0]].tiles[J.jobs[k][1]][0], main.island_tile_mesh(J.made[k], mats[0], mats[1])])])
	var F: Dictionary = Island.cfg.ground
	var cc := int(F.coarse_cell)
	for i in (J.boxes if not J.soft else {}):
		var G: Dictionary = grounds[i]
		if G.has("far"):                                       # another island: from far off it is one piece
			var S: Dictionary = Island.sea.far
			_steps.append(["far copies", func(): ready_.append([G.far, main._island_coarse(G.now, G.n, G.half, G.at, 0, 0, G.n - 1, G.n - 1, int(S.cell), float(S.drop), mats[0], G.rock)])])
		else:
			for at: Vector2i in G.tiles:
				var r := Rect2i(at, Vector2i(int(F.tile), int(F.tile))).grow(cc + 1)
				if J.boxes[i].any(func(b: Rect2i) -> bool: return b.intersects(r)):
					_steps.append(["far copies", func(): ready_.append([G.tiles[at][1], main._island_coarse(G.now, G.n, G.half, G.at, at.x, at.y, mini(at.x + int(F.tile), G.n - 1), mini(at.y + int(F.tile), G.n - 1), cc, float(F.coarse_drop), mats[0], G.rock)])])
	var keys := {}
	for i in J.boxes:
		var W: TerraceWalls = walls[i]
		keys[i] = {}
		for id in W.own.keys():
			if Terraces.wall(id).is_empty() or Terraces.under_way(Terraces.wall(id)):
				W.own_drop(id, keys[i])
			elif not Terraces.new_of(Terraces.wall(id)).is_empty():      # TH1: (what grows on it stays, as high as the ground is there now)
				W.own_no_stones(id, keys[i])
				W.own_vines_up(id, keys[i])
		for w in Terraces.walls:
			# (one beside or above it too: the ground at its foot is another)
			if w.isle == i and not J.soft and not Terraces.under_way(w) and Terraces.new_of(w).is_empty() and (not W.own.has(w.id) or W.own[w.id].mark != TerraceWalls.own_mark(w) or J.boxes[i].any(func(b: Rect2i) -> bool: return b.intersects((w.box as Rect2i).grow(1)))):
				_steps.append(["stones", func(): _lay(W, w, keys[i])])
	_steps.append(["shown", func():
		for e in ready_:
			(e[0] as MeshInstance3D).mesh = e[1]
		for i in J.boxes:
			DrawnGround.raised(i, grounds[i].now)
			walls[i].own_show(keys[i])
		_works_gone()
		if Terraces.turn == J.turn:                            # (else another wall was built meanwhile: it is next)
			field.terraces().stands()])
	# ---- 3. what stands on it
	for i in J.boxes:
		var G: Dictionary = grounds[i]
		for b: Rect2i in J.boxes[i]:
			var r := Rect2(Vector2(b.position) + (G.at as Vector2) - Vector2(G.half, G.half), Vector2(b.size)).grow(1.5)
			if J.soft:
				if main.hill_grass != null:
					_steps.append(["grass by the camera", func(): main.hill_grass.on_new_ground(r)])
				if field.trees != null and Terraces.walls.any(func(w) -> bool: return w.has("instead")):      # TH1: the trees on it go up or down with the ground
					_steps.append(["trees", func(): field.trees.on_new_ground(r)])
				continue
			if main.hill_grass != null:
				_steps.append(["grass by the camera", func(): main.hill_grass.on_new_ground(r)])
			_steps.append(["plants", func():
				await cover.on_new_ground(r, _pace, J.turn)
				_going = false])
			_steps.append(["rings", func(): main.marks_on_new_ground(i, r)])
			if field.trees != null:
				_steps.append(["trees", func():
					field.trees.on_new_ground(r)
					field.trees.planted()])
			_steps.append(["the town", func(): field.on_new_ground(r)])
	if not J.soft:
		_steps.append(["map icons", main.terrace_icons])            # K7, step 4


# ---------------------------------------------------------------- the height lines while the tool is in hand

var _lines_job := {}                      # where a wall may run, being worked out beside the game: {ids, lines, out}. What comes out is kept in Terraces.may
var _lines_set := false                   # the ground's shader has it
var _lines_want := false
var _lines_now := 0.0


## Shown or not. They come and go softly; if the tool is picked in the first seconds of a game, as soon as it is known where a wall may run.
func show_lines(yes: bool) -> void:
	if yes == _lines_want or mats.is_empty():
		return
	_lines_want = yes
	if yes:
		_lines_make()
	_lines_step()


## About a second's work for the other processors, once: the hill itself never changes. Begun by itself a little after the game (setup), so that it is there when he picks the tool.
func _lines_make() -> void:
	if not Terraces.may.is_empty() or not _lines_job.is_empty():
		return
	Terraces.map_ready()
	var lines := []
	lines.resize(Island.isles.size())
	_lines_job = {"lines": lines, "ids": range(lines.size()).map(func(i: int) -> int: return WorkerThreadPool.add_task(func() -> void: lines[i] = Terraces.may_lines(i), false, "height lines"))}


## The next bit of their coming or going; at once where time stands still (pictures).
func _lines_step() -> void:
	if not _lines_job.is_empty() and (_lines_job.ids as Array).all(func(id: int) -> bool: return WorkerThreadPool.is_task_completed(id)):
		for id in _lines_job.ids:
			WorkerThreadPool.wait_for_task_completion(id)
		if _lines_job.has("out"):
			Terraces.may = _lines_job.out
			_lines_job = {}
		else:
			var out := {}
			var lines: Array = _lines_job.lines
			_lines_job["out"] = out
			_lines_job["ids"] = [WorkerThreadPool.add_task(func() -> void: out.merge(Terraces.may_map(lines)), false, "height lines")]
	if _lines_want and not _lines_set and not Terraces.may.is_empty():
		_lines_set = true
		var M := Terraces.may
		var L: Dictionary = Terraces.cfg.lines
		var mat: ShaderMaterial = mats[0]
		mat.set_shader_parameter("lines_may", ImageTexture.create_from_image(Image.create_from_data(M.w, M.h, false, Image.FORMAT_RG8, M.bytes)))
		mat.set_shader_parameter("lines_box", Vector4(M.from.x, M.from.y, M.w * M.cell, M.h * M.cell))
		mat.set_shader_parameter("lines_every", Terraces.H)
		mat.set_shader_parameter("lines_good", Color(L.good[0], L.good[1], L.good[2]))
		mat.set_shader_parameter("lines_bad", Color(L.bad[0], L.bad[1], L.bad[2]))
		mat.set_shader_parameter("lines_dim", Vector2(L.dim, L.dim_bad))
		mat.set_shader_parameter("lines_wide", float(L.wide))
	var to := 1.0 if _lines_want and _lines_set else 0.0
	if _lines_now != to:
		_lines_now = move_toward(_lines_now, to, 0.016 / maxf(float(Terraces.cfg.lines.fade), 0.01))
		(mats[0] as ShaderMaterial).set_shader_parameter("lines_on", _lines_now)


func lines_ready() -> bool:
	return _lines_now == (1.0 if _lines_want else 0.0)


## Is this spot inside one of the boulders at the ends of his walls?
func _in_rock(p: Vector2, wide: float) -> bool:
	for i in walls:
		for id in walls[i].own:
			for r: Vector3 in walls[i].own[id].rocks:
				if Vector2(r.x, r.z).distance_to(p) < r.y + wide:
					return true
	return false
