# Code index

This page lists every script under `godot/scripts`, with its size, its description and the line of each function. Search it with grep and do not read it whole; it is made by `tools/run/code_index.py`, so do not edit it by hand.

## godot/scripts/abreast.gd
3.4 KB, 69 lines. PAIR1 (29 Dec 2026): people who set out together do not walk in one another. The rules send those of one house, or the porters of one store, off in the same moment (or a blink apart), on the same way and at the
```
godot/scripts/abreast.gd:11 static func doors(lists: Array) -> Dictionary
godot/scripts/abreast.gd:22 static func door_of(from: String) -> String
godot/scripts/abreast.gd:28 static func places(D: Dictionary, far: Callable, N: Dictionary) -> Dictionary
godot/scripts/abreast.gd:65 static func spot(p: int, behind: float, side: float) -> Array
```

## godot/scripts/ahead.gd
2.1 KB, 58 lines. Tool stops (29 Dec 2026): what a click will ask for is worked out before the click, in quiet moments: on another processor where it is only sums, else a little in a picture. The numbers: data/play.json "ahead".
```
godot/scripts/ahead.gd:13 func _init(field: PlotField) -> void
godot/scripts/ahead.gd:18 static func C() -> Dictionary
godot/scripts/ahead.gd:23 func _exit_tree() -> void
godot/scripts/ahead.gd:33 func _process(delta: float) -> void
```

## godot/scripts/angler_man.gd
9.4 KB, 232 lines. N1 (28 Dec 2026): draws one man who fishes from the shore, his rod, line and cork, the fish he lands, and the basket and forked stick beside him. How he moves: rod_pose.gd; when he is
```
godot/scripts/angler_man.gd:24 static func ready() -> void
godot/scripts/angler_man.gd:57 static func _paint(c: Array, rough: float) -> StandardMaterial3D
godot/scripts/angler_man.gd:66 static func _tapered(long: float, r0: float, r1: float, mat: Material) -> ArrayMesh
godot/scripts/angler_man.gd:94 static func _a_fish() -> ArrayMesh
godot/scripts/angler_man.gd:134 static func make(clothes: Vector3, high: float, down := 0.0) -> AnglerMan
godot/scripts/angler_man.gd:171 func _add(name_: String, mesh: Mesh) -> MeshInstance3D
godot/scripts/angler_man.gd:179 static func fork_at() -> Vector3
godot/scripts/angler_man.gd:184 func _laid() -> Array
godot/scripts/angler_man.gd:191 func show_as(row: float, there: float, wet: bool, near: bool, clock: float) -> void
```

## godot/scripts/angler_show.gd
6.0 KB, 154 lines. N1 (28 Dec 2026): the men who fish from the shore with a rod, drawn (angler_man.gd) by what the rules say of them (angling.gd). Who is far from view costs nothing a frame: every
```
godot/scripts/angler_show.gd:15 func _process(delta: float) -> void
godot/scripts/angler_show.gd:49 func forget() -> void
godot/scripts/angler_show.gd:58 func _read() -> void
godot/scripts/angler_show.gd:86 func _who_is_near(eye: Vector3) -> void
godot/scripts/angler_show.gd:110 func _step(m: Dictionary, hour: float, real: float, eye: Vector3) -> void
godot/scripts/angler_show.gd:152 func _next_fish(m: Dictionary, hour: float, s: Dictionary) -> float
```

## godot/scripts/angling.gd
11.0 KB, 251 lines. N1 (28 Dec 2026): a fishing family without a boat fishes from the shore with a rod. Rules only, no drawing: where its man stands, what he brings ashore and when (one more landing of
```
godot/scripts/angling.gd:15 func _init(field: PlotField) -> void
godot/scripts/angling.gd:19 static func is_rod(key: String) -> bool
godot/scripts/angling.gd:24 func plan(w: Dictionary, landings: Array, key_of: Callable, at_key: Dictionary, at_of: Dictionary, eff: Callable, tid := 0) -> void
godot/scripts/angling.gd:68 static func part(R: Dictionary, n: int) -> int
godot/scripts/angling.gd:75 func _look_again() -> void
godot/scripts/angling.gd:83 func spot(hid: String, home: Vector2, i: int) -> Dictionary
godot/scripts/angling.gd:101 func _find(home: Vector2, boats: Array) -> Dictionary
godot/scripts/angling.gd:133 func _good(p: Vector2, home: Vector2, boats: Array, tried := [0]) -> Dictionary
godot/scripts/angling.gd:157 func _out(p: Vector2, C: Dictionary, feet: FootWays, boats: Array) -> Vector2
godot/scripts/angling.gd:179 static func hours(L: Dictionary, i: int) -> Dictionary
godot/scripts/angling.gd:191 static func now(T: Dictionary, L: Dictionary, i: int, t: float) -> Dictionary
godot/scripts/angling.gd:208 static func clothes(house: String, i: int) -> Vector3
godot/scripts/angling.gd:214 func walking(hour: float) -> Array
godot/scripts/angling.gd:237 static func stands(T: Dictionary, rest: String)
godot/scripts/angling.gd:246 static func looks(carrier: String) -> Dictionary
```

## godot/scripts/approval.gd
4.6 KB, 93 lines. Approval (G6): how content a town is, 0 to 100. Rules only; numbers in data/approval.json.
```
godot/scripts/approval.gd:13 static func ready() -> void
godot/scripts/approval.gd:25 static func score(f: Dictionary) -> Dictionary
godot/scripts/approval.gd:54 static func rate(n_families: int, approval: float) -> float
godot/scripts/approval.gd:65 static func arrival_seconds(n_families: int, approval: float, speed: String) -> float
godot/scripts/approval.gd:73 static func day(book: Dictionary, approval: float, n_families: int) -> int
godot/scripts/approval.gd:85 static func lines(result: Dictionary, n_families: int) -> String
```

## godot/scripts/arch_stone.gd
14.7 KB, 290 lines. ST4 (29 Dec 2026): the arch over the player's stairs in stone. Drawing only; where it stands and how large it is: scripts/stair_arch.gd. After the archway in Alassio (Adam's picture): rough
```
godot/scripts/arch_stone.gd:10 static func look() -> Dictionary
godot/scripts/arch_stone.gd:15 static func _c(a: Array) -> Color
godot/scripts/arch_stone.gd:19 static func draw(root: Node3D, A: Dictionary, tint: Color, works: StepLaying = null) -> void
godot/scripts/arch_stone.gd:46 static func _one(W: Dictionary, x: float, y: float, face: float, l: float, h: float, col: Color, proud := 0.0) -> void
godot/scripts/arch_stone.gd:54 static func _vary(W: Dictionary, col: Color, by := 1.0) -> Color
godot/scripts/arch_stone.gd:61 static func _rows(W: Dictionary, low: float) -> void
godot/scripts/arch_stone.gd:91 static func _row(W: Dictionary, x0: float, x1: float, y: float, h: float, face: float, long: Array) -> void
godot/scripts/arch_stone.gd:112 static func _ring(W: Dictionary, D: Dictionary) -> void
godot/scripts/arch_stone.gd:139 static func _cap(W: Dictionary, D: Dictionary) -> void
godot/scripts/arch_stone.gd:156 static func _mass(root: Node3D, W: Dictionary, works: StepLaying) -> void
godot/scripts/arch_stone.gd:205 static func _timber(root: Node3D, W: Dictionary, works: StepLaying) -> void
godot/scripts/arch_stone.gd:242 static func block(sw: StoneWall, c: Vector2, x: Vector2, wide: float, deep: float, y0: float, y1: float, tint: Color, key: int, sloped := false) -> void
godot/scripts/arch_stone.gd:268 static func ghost(mb: MeshBuilder, A: Dictionary, c: Color, dark: Color) -> void
```

## godot/scripts/ask_box.gd
3.2 KB, 91 lines. N32 (Part N, Adam's feedback on v1.455): one question in the middle of the screen, before something that cannot be undone: deleting a pier, loading a
```
godot/scripts/ask_box.gd:13 static func open(parent: Node, title: String, words: String, answers: Array, done: Callable) -> AskBox
godot/scripts/ask_box.gd:76 func answer(i: int) -> void
godot/scripts/ask_box.gd:87 func _input(e: InputEvent) -> void
```

## godot/scripts/beach_haul.gd
22.0 KB, 429 lines. P2 (26 Dec 2026): how a gozzo comes up a beach or a ramp in heaves, and goes down again. Rules only: nothing here draws. Numbers: data/beach_haul.json.
```
godot/scripts/beach_haul.gd:10 static func ready() -> void
godot/scripts/beach_haul.gd:16 static func on() -> bool
godot/scripts/beach_haul.gd:22 static func backs(sp: Dictionary) -> float
godot/scripts/beach_haul.gd:29 static func launch(beach: Dictionary, height := Callable()) -> float
godot/scripts/beach_haul.gd:38 static func ground(at: Vector2, dir: Vector2, height: Callable, from := -8.0, to := 18.0, step := 0.5) -> Dictionary
godot/scripts/beach_haul.gd:49 static func high(G: Dictionary, d: float) -> float
godot/scripts/beach_haul.gd:56 static func pose(G: Dictionary, d: float) -> Dictionary
godot/scripts/beach_haul.gd:77 static func plan(G: Dictionary, rest := 0.0, all := NAN) -> Dictionary
godot/scripts/beach_haul.gd:104 static func _rests(i: int, n: int) -> float
godot/scripts/beach_haul.gd:110 static func _besides(P: Dictionary) -> float
godot/scripts/beach_haul.gd:114 static func _plan(G: Dictionary, rest: float, most: int) -> Dictionary
godot/scripts/beach_haul.gd:137 static func round_child(at: Vector2, from: Vector2, child: Vector2) -> Vector2
godot/scripts/beach_haul.gd:145 static func winch_way(b: Vector2, there: bool) -> PackedVector2Array
godot/scripts/beach_haul.gd:164 static func comes(t: float, hold: float, far: float, v: float, boy: bool) -> float
godot/scripts/beach_haul.gd:174 static func beside(to_boat: float, left: float, here: float, other: float, room: float, room_other: float) -> Array
godot/scripts/beach_haul.gd:188 static func sets_out(far: float, v: float) -> float
godot/scripts/beach_haul.gd:193 static func _long(p: PackedVector2Array) -> float
godot/scripts/beach_haul.gd:201 static func seconds(P: Dictionary, morning := false) -> float
godot/scripts/beach_haul.gd:212 static func _one(P: Dictionary) -> float
godot/scripts/beach_haul.gd:219 static func at(P: Dictionary, t: float, morning := false) -> Dictionary
godot/scripts/beach_haul.gd:240 static func _heaves(P: Dictionary, t: float) -> Dictionary
godot/scripts/beach_haul.gd:263 static func _winds(P: Dictionary, t: float) -> Dictionary
godot/scripts/beach_haul.gd:281 static func in_step(f: float) -> float
godot/scripts/beach_haul.gd:309 static func gone(u: float) -> float
godot/scripts/beach_haul.gd:318 static func afloat(P: Dictionary) -> float
godot/scripts/beach_haul.gd:323 static func whole(P: Dictionary) -> float
godot/scripts/beach_haul.gd:328 static func whole_home(P: Dictionary) -> float
godot/scripts/beach_haul.gd:337 static func whole_at(P: Dictionary, t: float, have: float, gather: float, morning := false) -> Dictionary
godot/scripts/beach_haul.gd:361 static func _way(t: float, T: float, g: float, X: float, v0: float) -> float
godot/scripts/beach_haul.gd:375 static func piece(P: Dictionary, a: Dictionary, boy: bool, side: int, starts: float, morning := false) -> Dictionary
godot/scripts/beach_haul.gd:411 static func goes_astern(P: Dictionary, d: float) -> float
godot/scripts/beach_haul.gd:418 static func rollers(G: Dictionary, d: float) -> Array
```

## godot/scripts/beach_haul_show.gd
33.7 KB, 717 lines. P2 (26 Dec 2026): draws the man and the child who pull their gozzo up the beach, or up a boat ramp, and push it down again in the morning; the rope at its bow and
```
godot/scripts/beach_haul_show.gd:37 static func ready() -> void
godot/scripts/beach_haul_show.gd:86 static func make(to: Node3D, rests: Vector2, out: Vector2, high: Callable, land: Vector2, logs := true, rest_ := 0.0) -> BeachHaulShow
godot/scripts/beach_haul_show.gd:116 func afloat() -> Vector2
godot/scripts/beach_haul_show.gd:121 func lies(d: float) -> Transform3D
godot/scripts/beach_haul_show.gd:130 func go(S: Dictionary, ph: float, day_s: float, crew: GozzoNew, real: float, fast: float, late: bool, move: Callable) -> bool
godot/scripts/beach_haul_show.gd:185 func _pull(d: float, crew: GozzoNew, real: float, move: Callable, morning := false) -> bool
godot/scripts/beach_haul_show.gd:201 func _put(d: float, move: Callable) -> void
godot/scripts/beach_haul_show.gd:219 func _seat(crew: GozzoNew, real: float) -> void
godot/scripts/beach_haul_show.gd:224 func _stop(crew: GozzoNew) -> void
godot/scripts/beach_haul_show.gd:234 func _draw(a: Dictionary, morning: bool, crew: GozzoNew) -> void
godot/scripts/beach_haul_show.gd:277 func _comes(t: float, crew: GozzoNew) -> bool
godot/scripts/beach_haul_show.gd:292 func _came(who: String, t: float, crew: GozzoNew) -> bool
godot/scripts/beach_haul_show.gd:329 func sets_out() -> float
godot/scripts/beach_haul_show.gd:339 static func pace() -> float
godot/scripts/beach_haul_show.gd:344 func holds(boy: bool) -> Vector2
godot/scripts/beach_haul_show.gd:350 func on_map(p: Vector2) -> Vector2
godot/scripts/beach_haul_show.gd:354 func own(p: Vector2) -> Vector2
godot/scripts/beach_haul_show.gd:359 static func row_of(clip: String, t: float) -> float
godot/scripts/beach_haul_show.gd:365 func _figure(who: String, c: Dictionary, crew: GozzoNew) -> void
godot/scripts/beach_haul_show.gd:436 func leaves_from(boy: bool) -> Vector2
godot/scripts/beach_haul_show.gd:446 func walk(who: String, where: Transform3D, steps: float, still: bool, load_: bool, k: float, clothes: Color) -> Vector3
godot/scripts/beach_haul_show.gd:477 func _stood(mi: MeshInstance3D, from: Vector2, f: Vector2) -> void
godot/scripts/beach_haul_show.gd:486 func _on_ramp(p: Vector3) -> Vector2
godot/scripts/beach_haul_show.gd:490 func _winch_looks() -> Vector2
godot/scripts/beach_haul_show.gd:496 func _to_the_winch(a: Dictionary, c: Dictionary, crew: GozzoNew) -> bool
godot/scripts/beach_haul_show.gd:527 func _goes(c: Dictionary, b: Vector2, fb: Vector2, w: Vector2, fw: Vector2, t: float, T: float, out_: float, in_: float, crew: GozzoNew) -> void
godot/scripts/beach_haul_show.gd:568 func _walks(who: String, p: Vector2, looks: Vector2, steps: float, crank: float, at_boat: float, y: float) -> void
godot/scripts/beach_haul_show.gd:582 func _at_crank(crew: GozzoNew) -> void
godot/scripts/beach_haul_show.gd:589 func turned_so_far() -> float
godot/scripts/beach_haul_show.gd:594 func _winch(on_: float, loose: float) -> void
godot/scripts/beach_haul_show.gd:639 func walked(who: String) -> void
godot/scripts/beach_haul_show.gd:646 func leaves_facing(boy: bool) -> Vector2
godot/scripts/beach_haul_show.gd:653 func high(p: Vector2) -> float
godot/scripts/beach_haul_show.gd:658 func _along(p: Vector3) -> float
godot/scripts/beach_haul_show.gd:666 func _fists(C: Dictionary, m: Array, t: Transform3D, base: float, tilt: float) -> void
godot/scripts/beach_haul_show.gd:683 func _rope(held: float) -> void
godot/scripts/beach_haul_show.gd:709 static func moment(C: Dictionary, t: float) -> Array
```

## godot/scripts/berthing.gd
2.7 KB, 67 lines. Y2 (26 Dec 2026): how long a fishing boat takes to berth, and that no fish comes ashore before it has. Rules only: nothing here draws. Numbers: data/berthing.json.
```
godot/scripts/berthing.gd:10 static func ready() -> void
godot/scripts/berthing.gd:17 static func kind(sp: Dictionary) -> String
godot/scripts/berthing.gd:27 static func old_kind(park: String) -> String
godot/scripts/berthing.gd:32 static func seconds(kind_: String) -> float
godot/scripts/berthing.gd:39 static func wait(kinds: Array, apart: float) -> float
godot/scripts/berthing.gd:47 static func ashore(hour: float, wait_: float) -> float
godot/scripts/berthing.gd:52 static func words(service: String) -> String
godot/scripts/berthing.gd:66 static func _num(s: float) -> String
```

## godot/scripts/big_boats.gd
12.9 KB, 276 lines. T1: draws the new tartana and leudo. make() gives the boat for PropKit.add, in place of kit/props/boats/tartana.glb and leudo.glb: two parts,
```
godot/scripts/big_boats.gd:19 static func on() -> bool
godot/scripts/big_boats.gd:24 static func has(id: String) -> bool
godot/scripts/big_boats.gd:28 static func numbers() -> Dictionary
godot/scripts/big_boats.gd:34 static func ready(id: String) -> void
godot/scripts/big_boats.gd:59 static func _skin(id: String) -> ShaderMaterial
godot/scripts/big_boats.gd:70 static func half_ready() -> bool
godot/scripts/big_boats.gd:74 static func make_half() -> Node3D
godot/scripts/big_boats.gd:91 static func _rollers(id: String) -> ArrayMesh
godot/scripts/big_boats.gd:121 static func _ashore(B: Dictionary) -> Transform3D
godot/scripts/big_boats.gd:126 static func _bilge(id: String, y: float, z: float) -> float
godot/scripts/big_boats.gd:136 static func _log(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, sides: int) -> void
godot/scripts/big_boats.gd:160 static func lie(boat: Node3D, ground: Callable) -> void
godot/scripts/big_boats.gd:178 static func _part(to: Node, name: String, mesh: Mesh, sooner: float) -> MeshInstance3D
godot/scripts/big_boats.gd:188 static func make(id: String, variant: String, colours: Dictionary) -> Node3D
godot/scripts/big_boats.gd:216 static func kind_of(boat: Node3D) -> String
godot/scripts/big_boats.gd:222 static func is_new(boat: Node3D) -> bool
godot/scripts/big_boats.gd:227 static func bitt(boat: Node3D, bow: bool, x: float) -> Vector3
godot/scripts/big_boats.gd:234 static func round_stem(boat: Node3D, x: float) -> Vector3
godot/scripts/big_boats.gd:246 static func rig_of(boat: Node3D) -> MeshInstance3D
godot/scripts/big_boats.gd:251 static func stand(boat: Node3D, state: String) -> void
godot/scripts/big_boats.gd:259 static func set_sail(boat: Node3D, w: Dictionary) -> void
godot/scripts/big_boats.gd:268 static func tick(seconds: float) -> void
godot/scripts/big_boats.gd:275 static func wind(_sea: Sea = null) -> Vector2
```

## godot/scripts/big_rig.gd
18.9 KB, 357 lines. T1: makes the one mesh and the one material of a tartana's or leudo's yard, sails and ropes, from the places in data/big_boats.json
```
godot/scripts/big_rig.gd:25 static func v3(a: Array) -> Vector3
godot/scripts/big_rig.gd:30 static func at(p: Vector3, how := 0) -> Vector4
godot/scripts/big_rig.gd:34 static func make(D: Dictionary) -> ArrayMesh
godot/scripts/big_rig.gd:39 func _corner(what: int, p: Vector3, norm: Vector3, t: Vector2, x2 := 0.0, a := Vector4.ZERO, b := Vector4.ZERO, c := Vector4.ZERO) -> int
godot/scripts/big_rig.gd:51 func _tri(a: int, b: int, c: int, from := 0, to := 2) -> void
godot/scripts/big_rig.gd:57 func _face(a: int, b: int, c: int, out: Vector3, from := 0, to := 2) -> void
godot/scripts/big_rig.gd:64 func _made(what: String, before: int) -> int
godot/scripts/big_rig.gd:71 static func _some(n: int, each: int, keep: Array) -> Array
godot/scripts/big_rig.gd:76 func _cloth(kind: int, ties: int, rows: int, rest: Callable) -> void
godot/scripts/big_rig.gd:107 func _rope(a: Vector4, b: Vector4, thick: float, sag := 0.0, pieces := 4, seen := 0, last := 2, runs := 0) -> void
godot/scripts/big_rig.gd:119 func _stick(rings: Array, frame: Array, long: float, rope := false, last := 2, sides := 8) -> void
godot/scripts/big_rig.gd:156 func _block(p: Vector3, up: Vector3, r: float, high: float) -> void
godot/scripts/big_rig.gd:175 func _cleat(p: Vector3, way: Vector3, k: float) -> void
godot/scripts/big_rig.gd:181 func _turns(p: Vector3, a: Vector3, b: Vector3, thick: float, rounds := 1, sides := 6) -> void
godot/scripts/big_rig.gd:201 func _make(R: Dictionary, S: Dictionary) -> ArrayMesh
godot/scripts/big_rig.gd:321 static func paint(D: Dictionary, L: Dictionary) -> ShaderMaterial
```

## godot/scripts/big_toss.gd
8.6 KB, 223 lines. 26 Dec 2026 (Adam: "Yes, give it to the bigger boats"): a tartana or a leudo that comes alongside a quay with a bollard in reach of her bow: one of her own crew tosses the rope over it. The man, his
```
godot/scripts/big_toss.gd:18 static func numbers() -> Dictionary
godot/scripts/big_toss.gd:24 static func place(kind_: String, stone_: Vector2) -> Dictionary
godot/scripts/big_toss.gd:36 static func rail(kind_: String, sd: float, a: Vector2, b: Vector2) -> Vector3
godot/scripts/big_toss.gd:49 static func fit(boat_: Node3D, sp: Dictionary, at_: Vector2, deck: float, look: Material) -> BigToss
godot/scripts/big_toss.gd:91 func free_nodes() -> void
godot/scripts/big_toss.gd:97 func rest_on(line: Node3D, home: Transform3D) -> void
godot/scripts/big_toss.gd:107 func go(left: float, fast: float, t: Transform3D, eye: Vector3) -> void
godot/scripts/big_toss.gd:147 static func _has_it() -> float
godot/scripts/big_toss.gd:152 func _who() -> int
godot/scripts/big_toss.gd:161 func _holder() -> Node3D
godot/scripts/big_toss.gd:165 func _has_rope() -> bool
godot/scripts/big_toss.gd:169 func _coil_at() -> Vector3
godot/scripts/big_toss.gd:173 func _post_at() -> Vector3
godot/scripts/big_toss.gd:177 func _lead_at() -> Vector3
godot/scripts/big_toss.gd:181 func _past(bow: Vector3, lead: Vector3) -> Vector3
godot/scripts/big_toss.gd:185 func _has_stem() -> bool
godot/scripts/big_toss.gd:189 func _slant() -> float
godot/scripts/big_toss.gd:193 func _held(c_: float) -> float
godot/scripts/big_toss.gd:199 func _taken(c_: float) -> float
godot/scripts/big_toss.gd:203 func _holds(c_: float) -> float
godot/scripts/big_toss.gd:208 func _lies_down(a: Vector3, rear: Vector3, front: Vector3, tie: float) -> Array
godot/scripts/big_toss.gd:213 func strands(c_: float, to_boat: Transform3D, fine: bool) -> Array
```

## godot/scripts/boat_ramp.gd
35.0 KB, 719 lines. Y6 (26 Dec 2026): a boat ramp and the mooring bollards after Adam's pictures (docs/mockups/boat-ramp): uneven setts with dark joints, a row of big worn stones along each side,
```
godot/scripts/boat_ramp.gd:16 static func ready() -> void
godot/scripts/boat_ramp.gd:22 static func done_at_once() -> void
godot/scripts/boat_ramp.gd:28 static func half() -> float
godot/scripts/boat_ramp.gd:33 static func on() -> bool
godot/scripts/boat_ramp.gd:37 static func _col(a: Array) -> Color
godot/scripts/boat_ramp.gd:42 static func material(calm := "", grain := 0.0) -> ShaderMaterial
godot/scripts/boat_ramp.gd:72 static func rope_material() -> StandardMaterial3D
godot/scripts/boat_ramp.gd:96 func put(p: Vector3, n: Vector3, c: Color, own: Vector3, kind: float, uv := Vector2.ZERO) -> void
godot/scripts/boat_ramp.gd:106 func tri(a: int, b: int, c: int) -> void
godot/scripts/boat_ramp.gd:112 func quad(a: int, b: int, c: int, d: int) -> void
godot/scripts/boat_ramp.gd:118 func block(mid: Vector3, b: Basis, edge: float, knock: float, rng: RandomNumberGenerator, col: Color, kind: float, chip := Vector2.ZERO, open_ := true, grain := 0) -> void
godot/scripts/boat_ramp.gd:188 func box(mid: Vector3, b: Basis, col: Color, own: Vector3, kind: float) -> void
godot/scripts/boat_ramp.gd:200 func rod(a: Vector3, b_: Vector3, r: float, sides: int, col: Color, own: Vector3, kind: float, ends := true) -> void
godot/scripts/boat_ramp.gd:223 func tube(line: PackedVector3Array, thick: float, sides: int, col: Color, own: Vector3, kind: float, along := 0.045, closed := false) -> void
godot/scripts/boat_ramp.gd:247 func arrays() -> Array
godot/scripts/boat_ramp.gd:262 static func _mesh(parts: Array) -> ArrayMesh
godot/scripts/boat_ramp.gd:281 static func groove(x: float) -> float
godot/scripts/boat_ramp.gd:287 static func step_up(x: float, z: float, slope: float) -> float
godot/scripts/boat_ramp.gd:301 static func lay(parent: Node3D, top: Vector2, dir: Vector2, deck: float, slope: float, length: float, tint: Color, calm: String, works: RampLaying = null) -> MeshInstance3D
godot/scripts/boat_ramp.gd:329 static func _tone(a: Array) -> Color
godot/scripts/boat_ramp.gd:333 static func _setts(b: Bits, rng: RandomNumberGenerator, deck: float, slope: float, length: float, tint: Color, works: RampLaying = null) -> void
godot/scripts/boat_ramp.gd:405 static func _stone(rng: RandomNumberGenerator, tint: Color, S: Dictionary) -> Color
godot/scripts/boat_ramp.gd:416 static func _sett(b: Bits, rng: RandomNumberGenerator, q: Array, jo: float, y_at: Callable, up: Vector3, col: Color, half: float, R: Dictionary) -> void
godot/scripts/boat_ramp.gd:454 static func _kerbs(b: Bits, rng: RandomNumberGenerator, deck: float, slope: float, length: float, tint: Color, works: RampLaying = null) -> void
godot/scripts/boat_ramp.gd:484 static func _runners(b: Bits, rng: RandomNumberGenerator, deck: float, slope: float, works: RampLaying = null) -> void
godot/scripts/boat_ramp.gd:525 static func _rings(b: Bits, rng: RandomNumberGenerator, deck: float) -> void
godot/scripts/boat_ramp.gd:548 static func bollard(variant: String, at: Vector3) -> Node3D
godot/scripts/boat_ramp.gd:564 static func _bollard(kind: int, roped: bool) -> Mesh
godot/scripts/boat_ramp.gd:635 static func _waist(y: float) -> float
godot/scripts/boat_ramp.gd:644 static func landing(root: Node3D, deck: float, top: Vector2) -> void
godot/scripts/boat_ramp.gd:656 static func trestle(axle: float) -> Mesh
godot/scripts/boat_ramp.gd:684 static func turning(arm: float, aside: float) -> Mesh
```

## godot/scripts/boat_routes.gd
10.3 KB, 178 lines. Where a fishing boat is at each part of the day (C1). Rules only: nothing here draws.
```
godot/scripts/boat_routes.gd:12 static func plan(home: Vector2, out: Vector2, deep: Callable, S: Dictionary, pick := 0, route := Callable()) -> Dictionary
godot/scripts/boat_routes.gd:18 static func plan_slowly(home: Vector2, out: Vector2, deep: Callable, S: Dictionary, pick: int, route: Callable, breathe: Callable, ahead := Callable()) -> Dictionary
godot/scripts/boat_routes.gd:50 static func along(way: PackedVector2Array, u: float) -> Dictionary
godot/scripts/boat_routes.gd:67 static func length(way: PackedVector2Array) -> float
godot/scripts/boat_routes.gd:75 static func clear(a: Vector2, b: Vector2, deep: Callable, step: float) -> bool
godot/scripts/boat_routes.gd:84 static func state(phase: float, S: Dictionary) -> String
godot/scripts/boat_routes.gd:96 static func at(phase: float, home: Vector2, home_yaw: float, spot: Vector2, S: Dictionary, seconds := 0.0, way := PackedVector2Array(), first := 0.0) -> Dictionary
godot/scripts/boat_routes.gd:126 static func points(way: PackedVector2Array, u: float, back: bool, home_yaw: float, first: float, rounds: float) -> float
godot/scripts/boat_routes.gd:147 static func ramp(phase: float, S: Dictionary) -> Dictionary
godot/scripts/boat_routes.gd:173 static func ramp_pose(u: float, R: Dictionary) -> Dictionary
```

## godot/scripts/boat_shade.gd
3.1 KB, 63 lines. SHADOW1 (31 Dec 2026): what the sea has to know of a boat to give it one shadow (shaders/water.gdshader, "one shadow for a boat"): how high its hull and
```
godot/scripts/boat_shade.gd:14 static func of(f: Dictionary, nd: Node3D, sun: Vector3, delta: float) -> Vector4
godot/scripts/boat_shade.gd:33 static func sun_at(at: Vector2, sun: Vector3, land := Callable()) -> float
godot/scripts/boat_shade.gd:48 static func _rig(nd: Node3D, half_wid: float) -> Vector3
```

## godot/scripts/boat_sizes.gd
2.0 KB, 48 lines. B1 (piazza look plan, 20 Dec 2026): how big each boat model is drawn, as one number. Rules only;
```
godot/scripts/boat_sizes.gd:14 static func ready() -> void
godot/scripts/boat_sizes.gd:39 static func scale(model: String) -> float
godot/scripts/boat_sizes.gd:45 static func length(model: String) -> float
```

## godot/scripts/boat_ways.gd
29.9 KB, 548 lines. E3: the town's side of sea_traffic.gd: which boats sail today, from where to where and when, and the ways they were given. The five
```
godot/scripts/boat_ways.gd:31 func _init(field: PlotField) -> void
godot/scripts/boat_ways.gd:36 static func on() -> bool
godot/scripts/boat_ways.gd:41 func way(key: String, leg: String, usual: PackedVector2Array) -> PackedVector2Array
godot/scripts/boat_ways.gd:56 func _keeps(key: String, leg: String, usual: PackedVector2Array) -> bool
godot/scripts/boat_ways.gd:60 func _keep(key: String, leg: String, usual: PackedVector2Array, side: float) -> void
godot/scripts/boat_ways.gd:66 func late(key: String, leg: String, usual: float) -> float
godot/scripts/boat_ways.gd:74 func look(all := false) -> void
godot/scripts/boat_ways.gd:152 func _ways_ready() -> void
godot/scripts/boat_ways.gd:168 func _key_of(bs: Array) -> int
godot/scripts/boat_ways.gd:178 func _parts_of(bs: Array) -> Dictionary
godot/scripts/boat_ways.gd:192 func to_keep() -> Dictionary
godot/scripts/boat_ways.gd:201 func _hand_out(all: bool) -> void
godot/scripts/boat_ways.gd:217 func _signature() -> String
godot/scripts/boat_ways.gd:238 func _trips_today() -> Array
godot/scripts/boat_ways.gd:255 func _ships() -> Array
godot/scripts/boat_ways.gd:267 func _trip(e: Array) -> Dictionary
godot/scripts/boat_ways.gd:293 func waits(key: String) -> float
godot/scripts/boat_ways.gd:297 func _facts(e: Array, p: PackedVector2Array, wait: float, tomorrow := false) -> Dictionary
godot/scripts/boat_ways.gd:332 func _boats() -> Array
godot/scripts/boat_ways.gd:481 func _comes_in(key: String, boat: String, L: Dictionary, from: float, to: float, berth: Dictionary) -> Dictionary
godot/scripts/boat_ways.gd:498 static func _lates(u: float, list: Array, least := 0.0, most := 1.0) -> Array
godot/scripts/boat_ways.gd:508 static func key_of(boat: Node3D) -> String
godot/scripts/boat_ways.gd:516 func may() -> Callable
```

## godot/scripts/boats_live.gd
52.6 KB, 1116 lines. O11 step 7 (28 Dec 2026): boats and roads. What a boat takes lies on the quay first, brought there by carriers; what it lands lies on the quay until it is fetched. Numbers: data/real_carry.json live_boats.
```
godot/scripts/boats_live.gd:18 static func cfg() -> Dictionary
godot/scripts/boats_live.gd:24 static func on(tid: int) -> bool
godot/scripts/boats_live.gd:28 static func key_at(at: Vector2, whose := "") -> String
godot/scripts/boats_live.gd:33 static func places_of_route(T: Dictionary, id: int) -> Array
godot/scripts/boats_live.gd:38 static func is_landed(key: String) -> bool
godot/scripts/boats_live.gd:43 static func on_quay(T: Dictionary, good: String) -> Array
godot/scripts/boats_live.gd:52 static func _stock_good(g: String) -> bool
godot/scripts/boats_live.gd:59 static func plan(f, tid: int, w: Dictionary, P: Dictionary, stores: Array, way: Callable, breathe := Callable()) -> void
godot/scripts/boats_live.gd:88 static func _sketch(T: Dictionary) -> Dictionary
godot/scripts/boats_live.gd:100 static func kept(T: Dictionary) -> void
godot/scripts/boats_live.gd:106 static func _place(P: Dictionary, key: String, spot: Vector2) -> void
godot/scripts/boats_live.gd:112 static func _link(f, P: Dictionary, from: String, a: Vector2, to: String, b: Vector2, good: String, way: Callable, more := {}) -> void
godot/scripts/boats_live.gd:123 static func cart_ways(f, P: Dictionary, li: Dictionary, a: Vector2, b: Vector2, on_foot := true) -> void
godot/scripts/boats_live.gd:135 static func hand_carts(f, T: Dictionary) -> void
godot/scripts/boats_live.gd:149 static func _lands(f, tid: int, T: Dictionary) -> Dictionary
godot/scripts/boats_live.gd:174 static func _named(f, tid: int, store: String) -> String
godot/scripts/boats_live.gd:183 static func _ways_from(f, tid: int, T: Dictionary, P: Dictionary, stores: Array, stalls: Array, q: Vector2, way: Callable, breathe := Callable()) -> void
godot/scripts/boats_live.gd:241 static func _by_store(f, P: Dictionary, key: String, q: Vector2, good: String, stores: Array, stalls: Array, way: Callable) -> bool
godot/scripts/boats_live.gd:270 static func _fetch_here(f, tid: int, P: Dictionary, key: String, q: Vector2, good: String, way: Callable) -> void
godot/scripts/boats_live.gd:289 static func not_needed(tid: int, work: Dictionary) -> Dictionary
godot/scripts/boats_live.gd:316 static func _want(T: Dictionary, work: Dictionary, good: String) -> float
godot/scripts/boats_live.gd:332 static func _home(f, door: Vector2, q: Vector2, eff: float) -> float
godot/scripts/boats_live.gd:337 static func _shop_here(f, S: Dictionary, key: String, door: Vector2, q: Vector2, eff: float, foods: Array) -> void
godot/scripts/boats_live.gd:348 static func _ways_to(f, tid: int, T: Dictionary, w: Dictionary, P: Dictionary, stores: Array, stalls: Array, q: Vector2, way: Callable, breathe := Callable()) -> void
godot/scripts/boats_live.gd:406 static func _spot(key: String) -> Vector2
godot/scripts/boats_live.gd:411 static func _asides(T: Dictionary, id: int, dest: String) -> Array
godot/scripts/boats_live.gd:416 static func _ways_of(f, T: Dictionary, P: Dictionary, key: String, at: Vector2, good: String, from: Array, stalls: Array, way: Callable, why: String, over: Dictionary) -> void
godot/scripts/boats_live.gd:435 static func _boat(f, T: Dictionary, r: Dictionary, key: String, docks: Dictionary) -> Dictionary
godot/scripts/boats_live.gd:459 static func sig(tid: int) -> int
godot/scripts/boats_live.gd:476 static func _mix(h: int, n: int) -> int
godot/scripts/boats_live.gd:481 static func _ours(tid: int, q: Vector2) -> Dictionary
godot/scripts/boats_live.gd:493 static func tidy(T: Dictionary, O: Dictionary, P := {}) -> void
godot/scripts/boats_live.gd:524 static func _over(T: Dictionary, from: String, to: String, which: Callable) -> void
godot/scripts/boats_live.gd:536 static func hours(T: Dictionary) -> Array
godot/scripts/boats_live.gd:553 static func fetch_hour(T: Dictionary, key: String, good: String) -> float
godot/scripts/boats_live.gd:586 static func _piles(T: Dictionary, D: LiveDay) -> Piles
godot/scripts/boats_live.gd:621 static func moment(T: Dictionary, t: float, D: LiveDay) -> void
godot/scripts/boats_live.gd:694 static func _wants(T: Dictionary, t: float, D: LiveDay, A: Piles, day: int) -> void
godot/scripts/boats_live.gd:766 static func rots(good: String) -> bool
godot/scripts/boats_live.gd:771 static func fresh_from(sails: int) -> int
godot/scripts/boats_live.gd:776 static func _gone(T: Dictionary, good: String, items: Array) -> void
godot/scripts/boats_live.gd:782 static func _loads_to(T: Dictionary, key: String) -> int
godot/scripts/boats_live.gd:789 static func _shares(T: Dictionary, P: Dictionary) -> void
godot/scripts/boats_live.gd:827 static func _to_spare(T: Dictionary, good: String, from: int, left: int) -> int
godot/scripts/boats_live.gd:834 static func _fresh_at(T: Dictionary, good: String, from: int, only := "") -> int
godot/scripts/boats_live.gd:851 static func land(f, tid: int, good: String, n: int, why: String, parts := {}, store := "") -> void
godot/scripts/boats_live.gd:883 static func _yard(f, tid: int, T: Dictionary, name: String, n: int, why: String, parts: Dictionary) -> int
godot/scripts/boats_live.gd:899 static func _came(T: Dictionary, good: String, why: String, n: int) -> void
godot/scripts/boats_live.gd:905 static func fetched(T: Dictionary, items: Array) -> void
godot/scripts/boats_live.gd:928 static func before(f, tid: int, T: Dictionary, _book: Dictionary) -> void
godot/scripts/boats_live.gd:934 static func stale(tid: int, T: Dictionary) -> bool
godot/scripts/boats_live.gd:949 static func _plan_anew(f, tid: int, T: Dictionary) -> void
godot/scripts/boats_live.gd:956 static func after(f, tid: int, T: Dictionary, book: Dictionary) -> void
godot/scripts/boats_live.gd:1014 static func _there(f, r: Dictionary, n: int, parts := {}) -> void
godot/scripts/boats_live.gd:1029 static func ashore(f, r: Dictionary) -> bool
godot/scripts/boats_live.gd:1040 static func unload_h(f, r: Dictionary) -> float
godot/scripts/boats_live.gd:1046 static func turn_back(f, r: Dictionary) -> void
godot/scripts/boats_live.gd:1055 static func dawn(T: Dictionary) -> void
godot/scripts/boats_live.gd:1060 static func today(f) -> void
godot/scripts/boats_live.gd:1080 static func order(f, tid: int, what) -> void
godot/scripts/boats_live.gd:1088 static func _put_by(f, T: Dictionary, v: Dictionary) -> bool
godot/scripts/boats_live.gd:1113 static func given_up(f, tid: int, stone: Dictionary) -> void
```

## godot/scripts/boatyard.gd
5.1 KB, 141 lines. S3: boats are built at a boatyard and belong to their home town (rules only, no drawing).
```
godot/scripts/boatyard.gd:17 static func ready() -> void
godot/scripts/boatyard.gd:24 static func fleet(book: Dictionary, first := false) -> Dictionary
godot/scripts/boatyard.gd:31 static func owned(book: Dictionary, kind: String) -> int
godot/scripts/boatyard.gd:36 static func spare(book: Dictionary, kind: String, used: Dictionary) -> int
godot/scripts/boatyard.gd:41 static func cannot_take(book: Dictionary, kind: String, used: Dictionary) -> String
godot/scripts/boatyard.gd:52 static func add(book: Dictionary, kind: String, n := 1) -> void
godot/scripts/boatyard.gd:57 static func orders(book: Dictionary) -> Array
godot/scripts/boatyard.gd:64 static func cannot_order(book: Dictionary, kind: String, yards: int) -> String
godot/scripts/boatyard.gd:82 static func order(book: Dictionary, kind: String, yards: int) -> String
godot/scripts/boatyard.gd:97 static func day(book: Dictionary, staffed_yards: int, ready_for := Callable()) -> Array
godot/scripts/boatyard.gd:118 static func sail_away(home: Dictionary, kind: String) -> void
godot/scripts/boatyard.gd:124 static func found(new_book: Dictionary, kind: String) -> void
godot/scripts/boatyard.gd:134 static func words(book: Dictionary, used: Dictionary) -> String
```

## godot/scripts/book_art.gd
19.5 KB, 553 lines. BOOK3 (29 Dec 2026): when the town's book gets a drawing, and where the drawings are kept. The town's rare moments, at most a few a year (data/town_book.json, drawing); each year's end the whole town, always
```
godot/scripts/book_art.gd:45 static func C() -> Dictionary
godot/scripts/book_art.gd:50 func setup(field) -> void
godot/scripts/book_art.gd:66 func _exit_tree() -> void
godot/scripts/book_art.gd:72 func forget() -> void
godot/scripts/book_art.gd:87 func _look() -> void
godot/scripts/book_art.gd:103 static func next_one(today: int, but := {}) -> Dictionary
godot/scripts/book_art.gd:124 static func shows(e: Dictionary) -> String
godot/scripts/book_art.gd:134 static func _rank(e: Dictionary) -> int
godot/scripts/book_art.gd:139 static func has_room(E: Array, e: Dictionary) -> bool
godot/scripts/book_art.gd:151 static func all_up(f) -> bool
godot/scripts/book_art.gd:156 static func good_now(f) -> bool
godot/scripts/book_art.gd:161 func _begin(W: Dictionary) -> bool
godot/scripts/book_art.gd:192 func _find_boat() -> Dictionary
godot/scripts/book_art.gd:212 func _still_there() -> bool
godot/scripts/book_art.gd:216 func _wait_for_boat() -> bool
godot/scripts/book_art.gd:224 func _process(_d: float) -> void
godot/scripts/book_art.gd:255 static func _apart(found: Array, not_from = null) -> Array
godot/scripts/book_art.gd:268 func _take() -> void
godot/scripts/book_art.gd:280 func _open_eye(size: Vector2i, eye: Vector3, aim: Vector3, lens: float) -> void
godot/scripts/book_art.gd:310 static func isles_near(m, cam: Camera3D, eye: Vector3, aim: Vector3) -> Array
godot/scripts/book_art.gd:336 static func isles_back(changed: Array) -> void
godot/scripts/book_art.gd:347 static func isles_free(m) -> bool
godot/scripts/book_art.gd:351 func _put_isles_back() -> void
godot/scripts/book_art.gd:356 func _shut_eye() -> void
godot/scripts/book_art.gd:367 func _draw() -> void
godot/scripts/book_art.gd:388 static func _work(raws: Array, stop: Array, out: Array, dir: String) -> void
godot/scripts/book_art.gd:410 func _done(r) -> void
godot/scripts/book_art.gd:434 func _none(why: String) -> void
godot/scripts/book_art.gd:445 static func keep(d: PackedByteArray, dir := DIR, ext := ".pen", first := "") -> String
godot/scripts/book_art.gd:465 static func fetch(id: String, dir := DIR) -> Dictionary
godot/scripts/book_art.gd:473 static func size_of(id: String) -> Vector2
godot/scripts/book_art.gd:480 static func names(books: Dictionary) -> Array
godot/scripts/book_art.gd:490 static func tidy(saves: String, before: float, sub := "drawings", key := "_pens") -> int
godot/scripts/book_art.gd:526 func shape(id: String, ink: Color, dot: float) -> ArrayMesh
godot/scripts/book_art.gd:537 static func _shape_aside(id: String, key: String, ink: Color, dot: float, me: int) -> void
```

## godot/scripts/book_eye.gd
3.4 KB, 96 lines. BOOK3 (29 Dec 2026): what the one who draws for the town's book sees: the colours as they are painted (the small view has no light) and how far off everything is, taken after the solid things and before
```
godot/scripts/book_eye.gd:15 func _init() -> void
godot/scripts/book_eye.gd:21 static func can() -> bool
godot/scripts/book_eye.gd:25 static func _make(rd: RenderingDevice) -> bool
godot/scripts/book_eye.gd:35 static func prepare() -> void
godot/scripts/book_eye.gd:39 func _render_callback(_type: int, data: RenderData) -> void
godot/scripts/book_eye.gd:74 func _here(d: PackedByteArray) -> void
godot/scripts/book_eye.gd:79 func let_go() -> void
godot/scripts/book_eye.gd:87 static func clear() -> void
```

## godot/scripts/book_pdf.gd
15.7 KB, 393 lines. BOOK3 (29 Dec 2026): the town's book as a PDF that can be printed and put on a shelf, written here without any other program: small pages (A5), an old letter that is packed into the file, text that stays
```
godot/scripts/book_pdf.gd:23 static func make(book: Dictionary, fonts: Dictionary, cfg: Dictionary, stop := [false]) -> PackedByteArray
godot/scripts/book_pdf.gd:40 func _letter(font: FontFile) -> Dictionary
godot/scripts/book_pdf.gd:53 static func _u16(d: PackedByteArray, at: int) -> int
godot/scripts/book_pdf.gd:57 static func _i16(d: PackedByteArray, at: int) -> int
godot/scripts/book_pdf.gd:62 static func _u32(d: PackedByteArray, at: int) -> int
godot/scripts/book_pdf.gd:67 static func _wide(L: Dictionary, glyph: int) -> float
godot/scripts/book_pdf.gd:72 func _spell(which: String, text: String) -> Dictionary
godot/scripts/book_pdf.gd:96 func _show(which: String, line: Dictionary) -> String
godot/scripts/book_pdf.gd:106 func _write(which: String, size: float, text: String, x: float, y: float, mid := false) -> void
godot/scripts/book_pdf.gd:114 func _lines(which: String, size: float, text: String, wide: float) -> PackedStringArray
godot/scripts/book_pdf.gd:147 static func _n(v: float) -> String
godot/scripts/book_pdf.gd:153 func _page_wide() -> float
godot/scripts/book_pdf.gd:157 func _page_high() -> float
godot/scripts/book_pdf.gd:161 func _over() -> void
godot/scripts/book_pdf.gd:166 func _title(book: Dictionary) -> void
godot/scripts/book_pdf.gd:181 func _rule(mid: float, y: float) -> void
godot/scripts/book_pdf.gd:188 func _year(Y: Dictionary) -> void
godot/scripts/book_pdf.gd:240 func _block(b: Dictionary, side: float, wide: float) -> void
godot/scripts/book_pdf.gd:254 func _ends(book: Dictionary) -> void
godot/scripts/book_pdf.gd:264 func _object(words: String, stream = null) -> int
godot/scripts/book_pdf.gd:278 static func _words(t: String) -> String
godot/scripts/book_pdf.gd:286 func _font(k: String) -> int
godot/scripts/book_pdf.gd:310 func _file(book: Dictionary) -> PackedByteArray
godot/scripts/book_pdf.gd:349 static func safe(name: String) -> String
godot/scripts/book_pdf.gd:362 static func put(d: PackedByteArray, dir: String, name: String) -> String
godot/scripts/book_pdf.gd:382 static func work(book: Dictionary, fonts: Dictionary, cfg: Dictionary, dirs: Array, name: String, drawings: String, stop: Array, out: Array) -> void
```

## godot/scripts/book_pen.gd
31.1 KB, 910 lines. BOOK3 (29 Dec 2026): the hand that draws for the town's book. It is given how far off everything is and what colour it is painted (no light, no shadow), and answers with pen strokes: lines where forms end,
```
godot/scripts/book_pen.gd:41 static func draw(raw: PackedByteArray, V: Dictionary, stop_ := [false]) -> Dictionary
godot/scripts/book_pen.gd:56 static func judge(raw: PackedByteArray, V: Dictionary, C: Dictionary) -> Array
godot/scripts/book_pen.gd:101 func _soft(img: Image, times: int) -> Image
godot/scripts/book_pen.gd:108 func _soften(a: PackedFloat32Array, times: int) -> PackedFloat32Array
godot/scripts/book_pen.gd:112 func _soften_mask(a: PackedByteArray, times: int) -> PackedByteArray
godot/scripts/book_pen.gd:117 func _patches(cell: float, no: int) -> PackedFloat32Array
godot/scripts/book_pen.gd:130 func _see(raw: PackedByteArray, V: Dictionary) -> void
godot/scripts/book_pen.gd:188 func _faces(V: Dictionary) -> void
godot/scripts/book_pen.gd:221 func _lines() -> void
godot/scripts/book_pen.gd:320 func _mark(m: PackedByteArray, i: int) -> void
godot/scripts/book_pen.gd:329 func _closed(m: PackedByteArray) -> PackedByteArray
godot/scripts/book_pen.gd:342 func _thin(m: PackedByteArray) -> PackedByteArray
godot/scripts/book_pen.gd:392 func _follow(m: PackedByteArray, pen: float, least: float, sure: float, where: float, eps: float, wobble: float, over: bool, jump := 9.0) -> void
godot/scripts/book_pen.gd:430 func _walk(m: PackedByteArray, from: int, way: Vector2) -> PackedVector2Array
godot/scripts/book_pen.gd:457 static func _even(p: PackedVector2Array) -> PackedVector2Array
godot/scripts/book_pen.gd:472 static func _simple(p: PackedVector2Array, eps: float) -> PackedVector2Array
godot/scripts/book_pen.gd:506 func _shade(V: Dictionary) -> void
godot/scripts/book_pen.gd:557 func _hatching() -> void
godot/scripts/book_pen.gd:569 func _hatch(T: PackedFloat32Array, angle: float, gap: float, thr: float, pen: float, least: float) -> void
godot/scripts/book_pen.gd:618 func _leaves() -> void
godot/scripts/book_pen.gd:638 func _tiles(V: Dictionary) -> void
godot/scripts/book_pen.gd:660 func _sea() -> void
godot/scripts/book_pen.gd:691 func _ink() -> Dictionary
godot/scripts/book_pen.gd:739 static func _trimmed(art: Dictionary) -> Dictionary
godot/scripts/book_pen.gd:767 static func _put(run: Array, P: PackedVector2Array, T: PackedFloat32Array, E: PackedInt32Array) -> void
godot/scripts/book_pen.gd:781 static func pack(art: Dictionary) -> PackedByteArray
godot/scripts/book_pen.gd:813 static func size_of(first: PackedByteArray) -> Vector2
godot/scripts/book_pen.gd:820 static func unpack(d: PackedByteArray) -> Dictionary
godot/scripts/book_pen.gd:851 static func _sides(art: Dictionary, from: int, to: int, more := 0.0) -> Array
godot/scripts/book_pen.gd:865 static func shape(art: Dictionary, ink: Color, dot: float, bold := 1.0) -> Array
godot/scripts/book_pen.gd:894 static func pdf(art: Dictionary) -> String
```

## godot/scripts/book_spot.gd
16.9 KB, 404 lines. BOOK3 (29 Dec 2026): from where somebody would draw a thing for the town's book: what it is (subject), and the places from which it is seen well (look, best). Never through a wall, a roof or a hill, never from
```
godot/scripts/book_spot.gd:20 func _init(field, subject: Dictionary, before = null) -> void
godot/scripts/book_spot.gd:33 func step(ms: float) -> bool
godot/scripts/book_spot.gd:60 func _stands(x) -> void
godot/scripts/book_spot.gd:94 static func box_of(n: Node3D) -> AABB
godot/scripts/book_spot.gd:110 func _at(x: float, z: float) -> Vector2
godot/scripts/book_spot.gd:124 func open_at(p: Vector3, by: float) -> bool
godot/scripts/book_spot.gd:133 func reach(eye: Vector3, to: Vector3, short := 1.0) -> float
godot/scripts/book_spot.gd:150 func _places() -> Array
godot/scripts/book_spot.gd:161 func _try(e: Array) -> void
godot/scripts/book_spot.gd:208 func _before(eye: Vector3, aim: Vector3, lens: float, i := -1) -> Array
godot/scripts/book_spot.gd:222 func stand(eye: Vector3) -> Dictionary
godot/scripts/book_spot.gd:259 func _judge(T: Dictionary) -> bool
godot/scripts/book_spot.gd:285 static func subject(field, tid: int, what: String, at) -> Dictionary
godot/scripts/book_spot.gd:324 static func _house(field, h: Dictionary) -> Dictionary
godot/scripts/book_spot.gd:335 static func _box(b: AABB) -> Dictionary
godot/scripts/book_spot.gd:344 static func boat(b: Node3D) -> Dictionary
godot/scripts/book_spot.gd:353 static func _spot(field, at: Vector2, r: float, high: float) -> Dictionary
godot/scripts/book_spot.gd:362 static func _line(field, line: PackedVector2Array, high: float) -> Dictionary
godot/scripts/book_spot.gd:379 static func town(field, tid: int) -> Dictionary
```

## godot/scripts/breakwall.gd
8.6 KB, 210 lines. Live goods plan L4 (v1.221): a stone breakwall in the sea, drawn by clicks as straight runs (an L, say).
```
godot/scripts/breakwall.gd:12 static func ready() -> void
godot/scripts/breakwall.gd:18 static func length(pts: Array) -> float
godot/scripts/breakwall.gd:26 static func cost(metres: float) -> Dictionary
godot/scripts/breakwall.gd:32 static func back(paid: Dictionary, share: float) -> Dictionary
godot/scripts/breakwall.gd:37 static func line(clicks: Array, bent: Array) -> Array
godot/scripts/breakwall.gd:43 static func plain(pts: Array) -> PackedVector2Array
godot/scripts/breakwall.gd:57 static func shapes(pts_: Array, extra := 0.0) -> Array
godot/scripts/breakwall.gd:77 static func _corner(pts: PackedVector2Array, i: int, half: float) -> Vector2
godot/scripts/breakwall.gd:89 static func dist(pts: Array, q: Vector2) -> float
godot/scripts/breakwall.gd:99 static func why(pts: Array, height: Callable, others: Array, start_ok: bool, clicks := []) -> String
godot/scripts/breakwall.gd:144 static func tight(pts: Array) -> bool
godot/scripts/breakwall.gd:155 static func meets_itself(pts: Array) -> bool
godot/scripts/breakwall.gd:173 static func join(pts: PackedVector2Array, side: float, inner: float, outer: float, from: float, open_end: bool, click: Vector2, to: Vector2) -> Dictionary
```

## godot/scripts/breakwall_stone.gd
19.2 KB, 393 lines. S4 (stone and quay run, 23 Dec 2026): a breakwall drawn as one: an upright wall of separate stones with caps on the
```
godot/scripts/breakwall_stone.gd:12 static func ready() -> void
godot/scripts/breakwall_stone.gd:17 static func reset() -> void
godot/scripts/breakwall_stone.gd:22 static func rock_material() -> ShaderMaterial
godot/scripts/breakwall_stone.gd:38 static func rock_meshes() -> Array
godot/scripts/breakwall_stone.gd:48 static func beside(pts: PackedVector2Array, d: float) -> PackedVector2Array
godot/scripts/breakwall_stone.gd:61 static func unfold(q: PackedVector2Array, mid: PackedVector2Array) -> PackedVector2Array
godot/scripts/breakwall_stone.gd:79 static func harbour_side(pts: PackedVector2Array, share: Callable) -> float
godot/scripts/breakwall_stone.gd:97 static func draw(root: Node3D, pts: PackedVector2Array, half: float, top: float, height: Callable, side: float, joined: Array, tint: Color, floor_mat: Material, way := {}, bare := Callable(), piers := [], lay_out := []) -> void
godot/scripts/breakwall_stone.gd:227 static func _rows(mb: MeshBuilder, lay: WallLaying, a: Vector2, b: Vector2, ya: float, yb: float, za: float, zb: float, n: Vector3, col: Color) -> void
godot/scripts/breakwall_stone.gd:239 static func make_room(all: Array, L: Dictionary) -> void
godot/scripts/breakwall_stone.gd:248 static func _low_enough(B: Dictionary, line: PackedVector2Array, top_at: Callable, height: Callable, top: float) -> bool
godot/scripts/breakwall_stone.gd:260 static func sideways(line: PackedVector2Array, side: float) -> Vector2
godot/scripts/breakwall_stone.gd:270 static func boulders(line: PackedVector2Array, half: float, height: Callable, side: float, joined: Array, kinds := 8) -> Array
godot/scripts/breakwall_stone.gd:324 static func _keep(B: Dictionary, line: PackedVector2Array, half: float, height: Callable, side: float, end: Vector2, dir: Vector2, sea: Vector2) -> bool
godot/scripts/breakwall_stone.gd:355 static func _boulders(root: Node3D, all: Array, tint: Color, lay: WallLaying = null) -> void
```

## godot/scripts/breakwall_way.gd
24.0 KB, 551 lines. G5 (plots, checks and cliffs run, 24 Dec 2026): the way on to a breakwall from the land. Its top comes down (or goes up) in a slope no
```
godot/scripts/breakwall_way.gd:17 func _init(field: PlotField) -> void
godot/scripts/breakwall_way.gd:21 static func cfg() -> Dictionary
godot/scripts/breakwall_way.gd:34 static func find(pts: PackedVector2Array, side: float, half: float, top_out: float, top: float, ground: Callable, on: Callable, near: Callable, blocked: Callable, at_once := []) -> Dictionary
godot/scripts/breakwall_way.gd:102 static func _rise(y0: float, under: PackedFloat32Array, top: float, step: float, long: float, flat := []) -> Array
godot/scripts/breakwall_way.gd:127 static func _bends(line: PackedVector2Array, half: float) -> Array
godot/scripts/breakwall_way.gd:139 static func _more_above(under: PackedFloat32Array, from: int, top: float) -> bool
godot/scripts/breakwall_way.gd:147 static func height_at(w: Dictionary, s: float) -> float
godot/scripts/breakwall_way.gd:159 static func along(line: PackedVector2Array, p: Vector2) -> Array
godot/scripts/breakwall_way.gd:173 static func _beyond(line: PackedVector2Array, p: Vector2) -> bool
godot/scripts/breakwall_way.gd:179 static func at(line: PackedVector2Array, s: float) -> Vector2
godot/scripts/breakwall_way.gd:191 func all() -> Array
godot/scripts/breakwall_way.gd:221 func _near_by(s: Dictionary, before: Array) -> int
godot/scripts/breakwall_way.gd:244 func look(pts: PackedVector2Array) -> Dictionary
godot/scripts/breakwall_way.gd:254 func waits() -> bool
godot/scripts/breakwall_way.gd:261 func of(corners: PackedVector2Array, before: Array, own_side := 0.0) -> Dictionary
godot/scripts/breakwall_way.gd:268 func _of(corners: PackedVector2Array, before: Array, own_side := 0.0) -> Dictionary
godot/scripts/breakwall_way.gd:312 func _on(p: Vector2) -> Array
godot/scripts/breakwall_way.gd:324 func _near(p: Vector2) -> float
godot/scripts/breakwall_way.gd:335 func _walked(w: Dictionary, half: float, out: float, blocked: Callable) -> void
godot/scripts/breakwall_way.gd:376 func _cart_over_quay(w: Dictionary) -> bool
godot/scripts/breakwall_way.gd:390 static func _length(line: PackedVector2Array) -> float
godot/scripts/breakwall_way.gd:398 func _link(foot: Vector2, blocked: Callable) -> Array
godot/scripts/breakwall_way.gd:438 static func outline(w: Dictionary) -> Array
godot/scripts/breakwall_way.gd:449 func y_at(p: Vector2) -> float
godot/scripts/breakwall_way.gd:464 static func y_on(w: Dictionary, p: Vector2) -> float
godot/scripts/breakwall_way.gd:474 func at_spot(p: Vector2, near: float) -> Array
godot/scripts/breakwall_way.gd:485 func join(e: Array, click: Vector2, to: Vector2) -> Dictionary
godot/scripts/breakwall_way.gd:500 func piers_on(s: Dictionary) -> Array
godot/scripts/breakwall_way.gd:505 func holds(s: Dictionary, seen := []) -> String
godot/scripts/breakwall_way.gd:516 func to_pier(L: Dictionary) -> Dictionary
godot/scripts/breakwall_way.gd:530 func lanes() -> Array
godot/scripts/breakwall_way.gd:539 func words(w: Dictionary) -> String
```

## godot/scripts/brush.gd
2.5 KB, 58 lines. BRUSH1 (30 Dec 2026): brush marks on the painted walls (shaders/brush.gdshaderinc). Here: the numbers for all walls together, and every house's own
```
godot/scripts/brush.gd:10 static func ready() -> void
godot/scripts/brush.gd:19 static func settings() -> Dictionary
godot/scripts/brush.gd:25 static func apply() -> void
godot/scripts/brush.gd:31 static func turn(yes: bool) -> void
godot/scripts/brush.gd:38 static func of(seed: int, wear: float) -> Dictionary
godot/scripts/brush.gd:53 static func paint(m: ShaderMaterial, seed: int, wear: float) -> void
```

## godot/scripts/build_live.gd
21.2 KB, 505 lines. O11 step 6 (28 Dec 2026): building is supplied by the town's own carriers: homes going up, houses made bigger, quays, piers, breakwalls and terraces begun before all their stone is there, new towns by land.
```
godot/scripts/build_live.gd:21 static func cfg() -> Dictionary
godot/scripts/build_live.gd:26 static func on() -> bool
godot/scripts/build_live.gd:30 static func reset() -> void
godot/scripts/build_live.gd:36 static func to_save() -> Dictionary
godot/scripts/build_live.gd:40 static func from_save(d) -> void
godot/scripts/build_live.gd:49 static func rekey(moved: Dictionary) -> void
godot/scripts/build_live.gd:57 static func _name(at: Vector2) -> String
godot/scripts/build_live.gd:62 static func order(town: int, kind: String, id: String, at: Vector2, need: Dictionary, more := {}) -> String
godot/scripts/build_live.gd:75 static func ask(key: String, need: Dictionary, parts := {}) -> void
godot/scripts/build_live.gd:86 static func supplied(key: String) -> bool
godot/scripts/build_live.gd:91 static func share(key: String) -> float
godot/scripts/build_live.gd:102 static func home(id: String) -> Dictionary
godot/scripts/build_live.gd:110 static func housed(town: int, id: String, at: Vector2, stands: bool) -> void
godot/scripts/build_live.gd:120 static func used(key: String) -> void
godot/scripts/build_live.gd:131 static func pour(key: String, only := {}) -> Dictionary
godot/scripts/build_live.gd:152 static func lies(key: String) -> Dictionary
godot/scripts/build_live.gd:160 static func brought(f, tid: int, T: Dictionary, key: String, good: String, n: int, parts := {}) -> void
godot/scripts/build_live.gd:173 static func stores_of(f, tid: int) -> Array
godot/scripts/build_live.gd:187 static func _by_way(f, stores: Array, at: Vector2, id := "") -> Array
godot/scripts/build_live.gd:191 static func _aside(store: Vector2, key: String) -> String
godot/scripts/build_live.gd:196 static func _asides(T: Dictionary, key: String) -> Array
godot/scripts/build_live.gd:202 static func waits(key: String) -> int
godot/scripts/build_live.gd:215 static func late(tid: int) -> Array
godot/scripts/build_live.gd:225 static func _any_fresh() -> bool
godot/scripts/build_live.gd:233 static func before(f, tid: int, T: Dictionary, book: Dictionary) -> void
godot/scripts/build_live.gd:255 static func _set_aside(f, tid: int, T: Dictionary, book: Dictionary, key: String) -> void
godot/scripts/build_live.gd:278 static func _rehome(f, tid: int, T: Dictionary) -> void
godot/scripts/build_live.gd:298 static func after(f, tid: int, T: Dictionary, _book: Dictionary) -> void
godot/scripts/build_live.gd:334 static func plan(f, tid: int, _w: Dictionary, P: Dictionary, _stores: Array, _way: Callable) -> void
godot/scripts/build_live.gd:343 static func gone(f, tid: int) -> bool
godot/scripts/build_live.gd:365 static func _lay(f, tid: int, T: Dictionary, P: Dictionary, key: String) -> Array
godot/scripts/build_live.gd:408 static func _own(f, o: Dictionary, key: String) -> Array
godot/scripts/build_live.gd:419 static func _patch(f, tid: int, T: Dictionary, key: String) -> void
godot/scripts/build_live.gd:429 static func call_off(f, key: String) -> Dictionary
godot/scripts/build_live.gd:465 static func _turn_round(T: Dictionary, key: String, store: String) -> void
godot/scripts/build_live.gd:492 static func parts_of(T: Dictionary, key: String, n: int, book: Dictionary) -> Dictionary
godot/scripts/build_live.gd:504 static func moment(_T: Dictionary, _t: float, _D: LiveDay) -> void
```

## godot/scripts/building_works.gd
5.0 KB, 147 lines. Live goods plan U1 (v1.222): a house approved to move up a level is built bigger over about a game day.
```
godot/scripts/building_works.gd:13 static func ready() -> void
godot/scripts/building_works.gd:18 static func on() -> bool
godot/scripts/building_works.gd:23 static func reset() -> void
godot/scripts/building_works.gd:29 static func has(id: String) -> bool
godot/scripts/building_works.gd:34 static func start(id: String, level: int, town: int, need := {}, coin := 0, at := Vector2.ZERO) -> void
godot/scripts/building_works.gd:45 static func done(id: String) -> bool
godot/scripts/building_works.gd:50 static func tick(days: float) -> Array
godot/scripts/building_works.gd:67 static func finish(id: String) -> void
godot/scripts/building_works.gd:75 static func hours_left(id: String) -> int
godot/scripts/building_works.gd:82 static func words(id: String) -> String
godot/scripts/building_works.gd:96 static func rekey(moved: Dictionary) -> void
godot/scripts/building_works.gd:104 static func to_save() -> Dictionary
godot/scripts/building_works.gd:108 static func from_save(d) -> void
godot/scripts/building_works.gd:124 static func came(id: String) -> Dictionary
godot/scripts/building_works.gd:132 static func supplied(id: String) -> bool
godot/scripts/building_works.gd:137 static func carried_words(id: String) -> String
```

## godot/scripts/calm.gd
10.4 KB, 265 lines. How calm the water is, one answer for the rule and for the picture (BW1 part 2, 28 Dec 2026; before it the rule looked out in every direction and did not know
```
godot/scripts/calm.gd:12 static func ready() -> void
godot/scripts/calm.gd:23 static func isles() -> Dictionary
godot/scripts/calm.gd:67 static func fresh() -> void
godot/scripts/calm.gd:75 static func segments(services: Array, to_map: Callable) -> PackedVector2Array
godot/scripts/calm.gd:94 static func pieces(ring: PackedVector2Array, to_map: Callable, quay := false) -> PackedVector2Array
godot/scripts/calm.gd:112 static func kept_out(p: Vector2, segs: PackedVector2Array, S: Dictionary, W: Dictionary) -> float
godot/scripts/calm.gd:176 static func share(q: Vector2, segs: PackedVector2Array, known: Dictionary) -> float
godot/scripts/calm.gd:197 static func bare(q: Vector2) -> float
godot/scripts/calm.gd:207 static func open_share(at: Vector2, blocked: Callable) -> float
godot/scripts/calm.gd:228 static func band(share: float) -> String
godot/scripts/calm.gd:239 static func speed(b: String) -> float
godot/scripts/calm.gd:245 static func unload_h(b: String) -> float
godot/scripts/calm.gd:250 static func words(b: String) -> String
godot/scripts/calm.gd:256 static func wall_words(b: String) -> String
godot/scripts/calm.gd:261 static func times(b: String) -> String
```

## godot/scripts/cards/card_kit.gd
29.1 KB, 654 lines. UI1 (28 Dec 2026): the parts the new dark cards are made of (docs/mockups/new-cards): the frame with its blue head, round
```
godot/scripts/cards/card_kit.gd:14 static func ready() -> void
godot/scripts/cards/card_kit.gd:19 static func col(name: String) -> Color
godot/scripts/cards/card_kit.gd:25 static func say(path: String) -> String
godot/scripts/cards/card_kit.gd:34 static func font(weight := "500", spaced := false) -> Font
godot/scripts/cards/card_kit.gd:48 static func pic(name: String) -> Texture2D
godot/scripts/cards/card_kit.gd:58 static func mark(name: String, colour: String, px: int) -> Texture2D
godot/scripts/cards/card_kit.gd:93 static func box_style(fill: String, edge := "", width := 1, pad := 0) -> StyleBoxFlat
godot/scripts/cards/card_kit.gd:103 static func label(parent: Node, text: String, size := 20, weight := "500", colour := "ink") -> Label
godot/scripts/cards/card_kit.gd:118 static func heading(parent: Node, text: String) -> Label
godot/scripts/cards/card_kit.gd:125 static func band(parent: Node, text: String) -> Control
godot/scripts/cards/card_kit.gd:137 static func _fade(colours: Array) -> GradientTexture2D
godot/scripts/cards/card_kit.gd:149 static func rule(parent: Node, plain := false) -> Control
godot/scripts/cards/card_kit.gd:161 static func picture(parent: Node, name_or_texture, px := 58, strength := 1.0) -> TextureRect
godot/scripts/cards/card_kit.gd:176 static func row(parent: Node, gap := 8) -> HBoxContainer
godot/scripts/cards/card_kit.gd:185 static func column(parent: Node, gap := 8) -> VBoxContainer
godot/scripts/cards/card_kit.gd:194 static func spacer(parent: Node) -> Control
godot/scripts/cards/card_kit.gd:206 static func bare(parent: Node, name: String, action: Callable, normal: StyleBox, over: StyleBox = null) -> Button
godot/scripts/cards/card_kit.gd:222 static func _written(b: Button, text: String, size: int, colour: String) -> Button
godot/scripts/cards/card_kit.gd:232 static func bar(parent: Node, name: String, text: String, sort: String, action: Callable, high := 54) -> Button
godot/scripts/cards/card_kit.gd:247 static func small(parent: Node, name: String, text: String, action: Callable, colour := "ink", on := true) -> Button
godot/scripts/cards/card_kit.gd:261 static func square(parent: Node, name: String, sign: String, action: Callable, on := true, px := 44, colour := "ink") -> Button
godot/scripts/cards/card_kit.gd:272 static func choice(parent: Node, name: String, picture_name: String, text: String, lit: bool, action: Callable, on := true, size := Vector2(122, 92), px := 62) -> Button
godot/scripts/cards/card_kit.gd:287 static func choice_line(parent: Node, name: String, text: String, lit: bool, action: Callable, on := true, high := 46) -> Button
godot/scripts/cards/card_kit.gd:309 static func round_pic(parent: Node, name: String, picture_name: String, state: String, action := Callable(), count := "", px := 46) -> Button
godot/scripts/cards/card_kit.gd:343 static func need_have(parent: Node, rows: Array, wide := 60) -> bool
godot/scripts/cards/card_kit.gd:369 static func fact(parent: Node, picture_name: String, name: String, value: String, colour := "ink") -> HBoxContainer
godot/scripts/cards/card_kit.gd:381 static func head_two(parent: Node, title: String, beside: String, under: String, close: Callable, wide := 400.0) -> void
godot/scripts/cards/card_kit.gd:412 static func pips(parent: Node, n: int, of: int, most: int) -> Control
godot/scripts/cards/card_kit.gd:430 static func tick_line(parent: Node, name: String, text: String, on: bool, action: Callable) -> Button
godot/scripts/cards/card_kit.gd:452 static func frame(size: Vector2, title: String, tabs := [], now := "", on_tab := Callable(), close := Callable()) -> Dictionary
godot/scripts/cards/card_kit.gd:493 static func head_tab(parent: Node, name: String, text: String, lit: bool, action: Callable, thin := false) -> Button
godot/scripts/cards/card_kit.gd:512 static func tab_wide(text: String) -> float
godot/scripts/cards/card_kit.gd:516 static func close_button(parent: Node, name: String, action: Callable) -> Button
godot/scripts/cards/card_kit.gd:530 static func _head_style() -> StyleBox
godot/scripts/cards/card_kit.gd:544 static func over_box(parent: Node, name: String, title: String, wide: float, close: Callable) -> VBoxContainer
godot/scripts/cards/card_kit.gd:568 static func hover(c: Control, fill: Callable, wide := 0.0) -> void
godot/scripts/cards/card_kit.gd:577 static func why(c: Control, words: String) -> void
godot/scripts/cards/card_kit.gd:588 static func tip(c: Control, words: String) -> void
godot/scripts/cards/card_kit.gd:592 static func _host(c: Node) -> Control
godot/scripts/cards/card_kit.gd:601 static func _close_hover(c: Control) -> void
godot/scripts/cards/card_kit.gd:610 static func _open_hover(c: Control, fill: Callable, wide: float, red: bool) -> void
```

## godot/scripts/cards/carrier_list.gd
13.7 KB, 375 lines. IDLE1 (31 Dec 2026): the list in Logistics: a row for every porter, mule, cart and boat of the town: his picture, his load, from where to where; or why he stands still. Those who stand come first, and those who
```
godot/scripts/cards/carrier_list.gd:23 static func add(ui_) -> CarrierList
godot/scripts/cards/carrier_list.gd:45 static func C() -> Dictionary
godot/scripts/cards/carrier_list.gd:49 static func W(key: String) -> String
godot/scripts/cards/carrier_list.gd:53 static func kind_name(k: String) -> String
godot/scripts/cards/carrier_list.gd:57 func _build() -> void
godot/scripts/cards/carrier_list.gd:97 func _count(k: String) -> Array
godot/scripts/cards/carrier_list.gd:102 func open_now() -> bool
godot/scripts/cards/carrier_list.gd:106 func _process(delta: float) -> void
godot/scripts/cards/carrier_list.gd:123 func look() -> void
godot/scripts/cards/carrier_list.gd:155 func rows() -> Array
godot/scripts/cards/carrier_list.gd:183 func _fill(R: Array, T: Dictionary, tid: int) -> void
godot/scripts/cards/carrier_list.gd:210 func _row(q: Dictionary, T: Dictionary, tid: int) -> Control
godot/scripts/cards/carrier_list.gd:268 func _cut(l: Label) -> Label
godot/scripts/cards/carrier_list.gd:274 static func _ink(why: String) -> String
godot/scripts/cards/carrier_list.gd:278 func _mark(h: Control, why: String) -> void
godot/scripts/cards/carrier_list.gd:282 func _way(h: Control, from: String, to: String, T: Dictionary, tid: int) -> void
godot/scripts/cards/carrier_list.gd:289 static func place(f, key: String, T: Dictionary, tid: int) -> Array
godot/scripts/cards/carrier_list.gd:305 func _more(box: VBoxContainer, c: Dictionary, T: Dictionary, tid: int) -> void
godot/scripts/cards/carrier_list.gd:326 static func _short(t: String) -> String
godot/scripts/cards/carrier_list.gd:331 func _show(key: String) -> void
godot/scripts/cards/carrier_list.gd:344 func _init() -> void
godot/scripts/cards/carrier_list.gd:347 func _slot() -> float
godot/scripts/cards/carrier_list.gd:350 func _get_tooltip(at: Vector2) -> String
godot/scripts/cards/carrier_list.gd:354 func _draw() -> void
```

## godot/scripts/cards/carrier_signs.gd
3.2 KB, 73 lines. IDLE1: while Logistics is open: a small picture over everybody who stands still, where he stands (a mule at its stable, a cart in its shed, a porter at home, a boat at its berth; who is kept for a building, there), and in its
```
godot/scripts/cards/carrier_signs.gd:11 func _init() -> void
godot/scripts/cards/carrier_signs.gd:18 func tell(all: Array) -> void
godot/scripts/cards/carrier_signs.gd:38 func _process(_delta: float) -> void
godot/scripts/cards/carrier_signs.gd:43 func _draw() -> void
```

## godot/scripts/cards/dock_boats.gd
19.1 KB, 508 lines. UI5 (28 Dec 2026): the Boats page of the dock card, after docs/mockups/new-cards/dock-boats.png and dock-boats-order.png: every boat of the town and its job, those that do
```
godot/scripts/cards/dock_boats.gd:16 func _init(c: DockCard) -> void
godot/scripts/cards/dock_boats.gd:21 func picked() -> Dictionary
godot/scripts/cards/dock_boats.gd:29 func one() -> Dictionary
godot/scripts/cards/dock_boats.gd:39 func fill() -> void
godot/scripts/cards/dock_boats.gd:48 func _look_up() -> void
godot/scripts/cards/dock_boats.gd:62 func _state() -> String
godot/scripts/cards/dock_boats.gd:74 func look() -> bool
godot/scripts/cards/dock_boats.gd:83 func _why_no_order() -> String
godot/scripts/cards/dock_boats.gd:89 func pick(key: String, id := "") -> void
godot/scripts/cards/dock_boats.gd:97 func _list() -> void
godot/scripts/cards/dock_boats.gd:142 func _into_sight(b: Control) -> void
godot/scripts/cards/dock_boats.gd:150 static func _cut(l: Label) -> Label
godot/scripts/cards/dock_boats.gd:157 func details(box: VBoxContainer, r: Dictionary) -> void
godot/scripts/cards/dock_boats.gd:204 func _foot() -> void
godot/scripts/cards/dock_boats.gd:242 func _steer(why: String, take: Callable) -> void
godot/scripts/cards/dock_boats.gd:253 func _of(r: Dictionary, b: Dictionary) -> String
godot/scripts/cards/dock_boats.gd:259 func _who(pic: String, title: String, sub: String, strength := 1.0) -> VBoxContainer
godot/scripts/cards/dock_boats.gd:269 func _nearest(isles: Array) -> String
godot/scripts/cards/dock_boats.gd:284 func _isle(isle: String) -> void
godot/scripts/cards/dock_boats.gd:294 func _exploring() -> Dictionary
godot/scripts/cards/dock_boats.gd:301 func _foot_isle() -> void
godot/scripts/cards/dock_boats.gd:335 func _changed() -> void
godot/scripts/cards/dock_boats.gd:342 func _map() -> void
godot/scripts/cards/dock_boats.gd:378 func _lit(r: Dictionary) -> bool
godot/scripts/cards/dock_boats.gd:383 func _boats() -> void
godot/scripts/cards/dock_boats.gd:420 func _boat(id: String) -> void
godot/scripts/cards/dock_boats.gd:434 func _town(id: int) -> void
godot/scripts/cards/dock_boats.gd:442 func _take(what: Dictionary) -> void
godot/scripts/cards/dock_boats.gd:447 func _box() -> void
```

## godot/scripts/cards/dock_card.gd
11.1 KB, 283 lines. UI1 (28 Dec 2026): the dock card, after docs/mockups/new-cards/dock-routes.png: one dark card with three pages. This file is what the pages share:
```
godot/scripts/cards/dock_card.gd:25 static func open(field, parent: Control, dock_, town: int) -> DockCard
godot/scripts/cards/dock_card.gd:41 func close() -> void
godot/scripts/cards/dock_card.gd:46 func bare_left() -> void
godot/scripts/cards/dock_card.gd:52 func go(to: String) -> void
godot/scripts/cards/dock_card.gd:63 func title() -> String
godot/scripts/cards/dock_card.gd:69 func _build() -> void
godot/scripts/cards/dock_card.gd:134 static func clear(box: Node) -> void
godot/scripts/cards/dock_card.gd:140 func _process(delta: float) -> void
godot/scripts/cards/dock_card.gd:155 func _input(e: InputEvent) -> void
godot/scripts/cards/dock_card.gd:160 func _point_again() -> void
godot/scripts/cards/dock_card.gd:172 func _said_top() -> void
godot/scripts/cards/dock_card.gd:195 func _count(picture: String, n: String, of: String, has: bool, action := Callable()) -> Button
godot/scripts/cards/dock_card.gd:211 func _here() -> void
godot/scripts/cards/dock_card.gd:255 func towns(more := []) -> Array
godot/scripts/cards/dock_card.gd:266 func set_sea(points: Array) -> void
```

## godot/scripts/cards/dock_facts.gd
30.7 KB, 663 lines. UI1 (28 Dec 2026): what the dock card says, read from the game (routes, boats, berths); no drawing and nothing kept. f = the PlotField.
```
godot/scripts/cards/dock_facts.gd:7 static func _say(path: String) -> String
godot/scripts/cards/dock_facts.gd:12 static func fleet(f, tid: int) -> Array
godot/scripts/cards/dock_facts.gd:25 static func routes(f, tid: int) -> Array
godot/scripts/cards/dock_facts.gd:64 static func clock(secs: float) -> String
godot/scripts/cards/dock_facts.gd:69 static func stuck(r: Dictionary, docks: Dictionary, names: Dictionary) -> String
godot/scripts/cards/dock_facts.gd:85 static func no_boat(f, tid: int, kind: String) -> String
godot/scripts/cards/dock_facts.gd:92 static func others(f, tid: int) -> Array
godot/scripts/cards/dock_facts.gd:99 static func no_new(f, tid: int, once := false) -> String
godot/scripts/cards/dock_facts.gd:109 static func day_good(g: String) -> bool
godot/scripts/cards/dock_facts.gd:114 static func here_now(f, tid: int, g: String) -> int
godot/scripts/cards/dock_facts.gd:125 static func lacks(f, tid: int) -> Array
godot/scripts/cards/dock_facts.gd:148 static func offer(f, tid: int, P: Dictionary) -> Dictionary
godot/scripts/cards/dock_facts.gd:251 static func compare(f, tid: int, P: Dictionary, kind: String) -> Dictionary
godot/scripts/cards/dock_facts.gd:269 static func town_at(f, tid: int) -> Vector2
godot/scripts/cards/dock_facts.gd:277 static func about(word: String, secs: float) -> String
godot/scripts/cards/dock_facts.gd:286 static func boats(f, tid: int) -> Array
godot/scripts/cards/dock_facts.gd:293 static func _row(key: String, job: String, kind: String, title: String, more := {}) -> Dictionary
godot/scripts/cards/dock_facts.gd:297 static func _free(f, tid: int) -> Array
godot/scripts/cards/dock_facts.gd:319 static func _fishing(f, tid: int) -> Array
godot/scripts/cards/dock_facts.gd:357 static func _on_routes(f, tid: int) -> Array
godot/scripts/cards/dock_facts.gd:403 static func _camps(f, tid: int) -> Array
godot/scripts/cards/dock_facts.gd:441 static func _trips(f, tid: int) -> Array
godot/scripts/cards/dock_facts.gd:461 static func isle_words(isle: String) -> String
godot/scripts/cards/dock_facts.gd:465 static func _at_sea(f, id: String, v: Dictionary, trip: bool) -> Vector2
godot/scripts/cards/dock_facts.gd:473 static func _founding(f, tid: int) -> Array
godot/scripts/cards/dock_facts.gd:495 static func off_words() -> String
godot/scripts/cards/dock_facts.gd:500 static func _lies_off(r: Dictionary, v: Dictionary, gone: float) -> void
godot/scripts/cards/dock_facts.gd:508 static func _aboard(r: Dictionary, cargo: Dictionary) -> void
godot/scripts/cards/dock_facts.gd:516 static func _ordered(f, tid: int) -> Array
godot/scripts/cards/dock_facts.gd:556 static func in_days(word: String, n: int) -> String
godot/scripts/cards/dock_facts.gd:561 static func ready_in(left: Array, men: int) -> Array
godot/scripts/cards/dock_facts.gd:582 static func yards(f, tid: int) -> Array
godot/scripts/cards/dock_facts.gd:590 static func no_order(f, tid: int) -> String
godot/scripts/cards/dock_facts.gd:602 static func no_orders(Y: Array) -> String
godot/scripts/cards/dock_facts.gd:613 static func order(f, tid: int, P: Dictionary) -> Dictionary
godot/scripts/cards/dock_facts.gd:640 static func exploring(f, tid: int, isle: String, want: String, way: Dictionary) -> Dictionary
```

## godot/scripts/cards/dock_found.gd
18.8 KB, 522 lines. UI6 (28 Dec 2026): the New town page of the dock card, after docs/mockups/new-cards/new-town-too-few-boats.png and new-town-ready.png: the place (chosen in the world, spring_pick.gd), what to
```
godot/scripts/cards/dock_found.gd:15 func _init(c: DockCard) -> void
godot/scripts/cards/dock_found.gd:20 func fill() -> void
godot/scripts/cards/dock_found.gd:32 func on() -> bool
godot/scripts/cards/dock_found.gd:37 func look() -> bool
godot/scripts/cards/dock_found.gd:45 func _state() -> String
godot/scripts/cards/dock_found.gd:58 func _show() -> void
godot/scripts/cards/dock_found.gd:76 func pick() -> void
godot/scripts/cards/dock_found.gd:80 func _nowhere() -> void
godot/scripts/cards/dock_found.gd:90 func _place() -> void
godot/scripts/cards/dock_found.gd:106 func _goods() -> void
godot/scripts/cards/dock_found.gd:141 func _number(parent: Node, name: String, text: String, wide: float, colour: String, weight: String) -> void
godot/scripts/cards/dock_found.gd:148 func take(g: String, by: int) -> void
godot/scripts/cards/dock_found.gd:158 func _stay() -> void
godot/scripts/cards/dock_found.gd:170 func _boats() -> void
godot/scripts/cards/dock_found.gd:221 func _in_sizes(m: Dictionary) -> Array
godot/scripts/cards/dock_found.gd:230 func _bar(parent: Node, name: String, picture: Texture2D, n: Array) -> void
godot/scripts/cards/dock_found.gd:261 static func _crate() -> Texture2D
godot/scripts/cards/dock_found.gd:269 func _kind(parent: Node, k: String, n: int, free: int, has: bool) -> void
godot/scripts/cards/dock_found.gd:294 func boats(k: String, by: int) -> void
godot/scripts/cards/dock_found.gd:301 func _enough(w: Node) -> void
godot/scripts/cards/dock_found.gd:314 func _short(w: Node) -> void
godot/scripts/cards/dock_found.gd:351 func _way_out(parent: Node, name: String, text: String, sub: String, ok: bool, action: Callable) -> HBoxContainer
godot/scripts/cards/dock_found.gd:369 func _sail() -> void
godot/scripts/cards/dock_found.gd:383 func sail() -> void
godot/scripts/cards/dock_found.gd:417 func _busy() -> Array
godot/scripts/cards/dock_found.gd:421 func _fish(kind: String) -> int
godot/scripts/cards/dock_found.gd:425 func _busy_box() -> void
godot/scripts/cards/dock_found.gd:467 func let_go(r: Dictionary) -> void
godot/scripts/cards/dock_found.gd:480 func _map() -> void
godot/scripts/cards/dock_found.gd:506 func _cut_sea(at: Array) -> void
```

## godot/scripts/cards/dock_routes.gd
23.0 KB, 529 lines. UI1 (28 Dec 2026): the Routes page of the dock card, after docs/mockups/new-cards/dock-routes.png: one row a route, the chart with the ways, and the picked route's
```
godot/scripts/cards/dock_routes.gd:12 func _init(c: DockCard) -> void
godot/scripts/cards/dock_routes.gd:17 func picked() -> Dictionary
godot/scripts/cards/dock_routes.gd:24 func fill() -> void
godot/scripts/cards/dock_routes.gd:36 func _state() -> String
godot/scripts/cards/dock_routes.gd:44 func look() -> bool
godot/scripts/cards/dock_routes.gd:55 func when(g: Dictionary) -> String
godot/scripts/cards/dock_routes.gd:67 static func every(n: int) -> String
godot/scripts/cards/dock_routes.gd:71 func _list() -> void
godot/scripts/cards/dock_routes.gd:128 static func _times(p: Control, n: int) -> void
godot/scripts/cards/dock_routes.gd:136 func details(g: Dictionary, box: VBoxContainer) -> void
godot/scripts/cards/dock_routes.gd:173 func _foot() -> void
godot/scripts/cards/dock_routes.gd:260 static func _says(b: Control, tip: String, why: String) -> void
godot/scripts/cards/dock_routes.gd:267 func _changed() -> void
godot/scripts/cards/dock_routes.gd:274 func _map() -> void
godot/scripts/cards/dock_routes.gd:295 func _boats() -> void
godot/scripts/cards/dock_routes.gd:314 func _town(id: int) -> void
godot/scripts/cards/dock_routes.gd:332 func _take(what: Dictionary) -> void
godot/scripts/cards/dock_routes.gd:337 func _box() -> void
godot/scripts/cards/dock_routes.gd:499 static func _toggle(parent: Node, name: String, sign: String, lit: bool, action: Callable) -> Button
godot/scripts/cards/dock_routes.gd:508 static func _first_big(t: String) -> String
godot/scripts/cards/dock_routes.gd:513 func _compares(box: VBoxContainer, kind: String) -> void
```

## godot/scripts/cards/fix_facts.gd
10.5 KB, 222 lines. FOOD1 (28 Dec 2026): "To fix it" on the Production screen takes its cause from the finder of the first cause (first_cause.gd), in the lines the screen had already (cards.json production.mend): same place, same
```
godot/scripts/cards/fix_facts.gd:11 static func better(ids: Array, R: Dictionary, old: Dictionary) -> Dictionary
godot/scripts/cards/fix_facts.gd:56 static func new_ones(ids: Array, short: float) -> bool
godot/scripts/cards/fix_facts.gd:71 static func _left(tid: int, foods: Array) -> float
godot/scripts/cards/fix_facts.gd:78 static func _over(day: Dictionary, good: String) -> float
godot/scripts/cards/fix_facts.gd:84 static func line(ids: Array, R: Dictionary, A: Dictionary, old: Dictionary) -> Dictionary
godot/scripts/cards/fix_facts.gd:116 static func reason(ids: Array, R: Dictionary) -> Dictionary
godot/scripts/cards/fix_facts.gd:181 static func need_of(key: String) -> String
godot/scripts/cards/fix_facts.gd:193 static func has_enough(C: Dictionary, tid: int, key: String, need: String, g: String) -> bool
godot/scripts/cards/fix_facts.gd:216 static func lies_plenty(w: Dictionary) -> bool
```

## godot/scripts/cards/found_facts.gd
8.5 KB, 168 lines. UI6 (28 Dec 2026): what the New town page of the dock card says, read from the game and the plan (field.fleet_plan, found_fleet.gd). No drawing. Asked only while the page is open.
```
godot/scripts/cards/found_facts.gd:11 static func _say(path: String) -> String
godot/scripts/cards/found_facts.gd:16 static func still_good(f, tid: int) -> bool
godot/scripts/cards/found_facts.gd:35 static func have(f, tid: int, P: Dictionary) -> Dictionary
godot/scripts/cards/found_facts.gd:42 static func stepped(P: Dictionary, H: Dictionary, g: String, by: int) -> int
godot/scripts/cards/found_facts.gd:55 static func kinds(f, tid: int) -> Array
godot/scripts/cards/found_facts.gd:61 static func page(f, tid: int, way: Dictionary, rows: Array) -> Dictionary
godot/scripts/cards/found_facts.gd:144 static func when(f, tid: int, P: Dictionary, way: Dictionary) -> String
godot/scripts/cards/found_facts.gd:158 static func words(aboard: Dictionary) -> String
godot/scripts/cards/found_facts.gd:167 static func many(kind: String, n: int) -> String
```

## godot/scripts/cards/goal_rows.gd
9.0 KB, 210 lines. GOAL1 (30 Dec 2026): the lines under the goal at the top left: a picture, a few words, and how much there is of what is missing. A click takes the tool in hand or goes there (WhyGo.go). What they say: goal_box.gd.
```
godot/scripts/cards/goal_rows.gd:18 func _init() -> void
godot/scripts/cards/goal_rows.gd:24 func words() -> String
godot/scripts/cards/goal_rows.gd:29 func tell() -> void
godot/scripts/cards/goal_rows.gd:51 func _fill() -> void
godot/scripts/cards/goal_rows.gd:67 func any() -> bool
godot/scripts/cards/goal_rows.gd:72 func _level() -> void
godot/scripts/cards/goal_rows.gd:100 static func _want(parent: Node, w: Dictionary) -> void
godot/scripts/cards/goal_rows.gd:118 func _row(R: Dictionary, nth: int) -> void
godot/scripts/cards/goal_rows.gd:152 static func goods(r: HBoxContainer, need: Dictionary) -> void
godot/scripts/cards/goal_rows.gd:160 static func price_row(r: HBoxContainer, P: Dictionary) -> void
godot/scripts/cards/goal_rows.gd:174 func _price() -> void
godot/scripts/cards/goal_rows.gd:200 static func pill(P: Dictionary) -> PanelContainer
```

## godot/scripts/cards/hint_view.gd
18.3 KB, 458 lines. HELP1 (30 Dec 2026): a hint on the screen: a small pale note with a picture and a few words, and a short arrow to the thing itself. One at a time. Which one and when it is over: hints.gd, data/hints.json.
```
godot/scripts/cards/hint_view.gd:36 func _init() -> void
godot/scripts/cards/hint_view.gd:48 func forget() -> void
godot/scripts/cards/hint_view.gd:64 func _process(delta: float) -> void
godot/scripts/cards/hint_view.gd:81 func _mouse(d: float) -> void
godot/scripts/cards/hint_view.gd:107 func _look(d: float) -> void
godot/scripts/cards/hint_view.gd:167 func _drop(pause: float) -> void
godot/scripts/cards/hint_view.gd:178 func away() -> void
godot/scripts/cards/hint_view.gd:187 func _button() -> Control
godot/scripts/cards/hint_view.gd:207 func _spot() -> Vector2
godot/scripts/cards/hint_view.gd:238 func _at_screen(m: Vector2, up: float) -> Vector2
godot/scripts/cards/hint_view.gd:248 func _rects() -> void
godot/scripts/cards/hint_view.gd:291 func _room() -> bool
godot/scripts/cards/hint_view.gd:346 static func _edge_of(r: Rect2, p: Vector2) -> Vector2
godot/scripts/cards/hint_view.gd:356 static func _short_of(from: Vector2, thing: Rect2, p: Vector2) -> Vector2
godot/scripts/cards/hint_view.gd:366 static func _crosses(r: Rect2, a: Vector2, b: Vector2) -> bool
godot/scripts/cards/hint_view.gd:373 func _place() -> void
godot/scripts/cards/hint_view.gd:392 func _fill() -> bool
godot/scripts/cards/hint_view.gd:443 func _draw() -> void
```

## godot/scripts/cards/home_card.gd
45.9 KB, 1001 lines. UI3 (28 Dec 2026): the house card, after docs/mockups/new-cards/house-ready.png and house-not-ready.png: the kind of house and its level, a picture of the
```
godot/scripts/cards/home_card.gd:27 static func C() -> Dictionary
godot/scripts/cards/home_card.gd:31 static func say(path: String) -> String
godot/scripts/cards/home_card.gd:36 static func per(n: String) -> String
godot/scripts/cards/home_card.gd:41 static func open(field, parent: Control, house: Dictionary) -> HomeCard
godot/scripts/cards/home_card.gd:59 func fill() -> void
godot/scripts/cards/home_card.gd:63 func _fill() -> void
godot/scripts/cards/home_card.gd:91 func _size_of(what: String) -> float
godot/scripts/cards/home_card.gd:96 func _changes() -> String
godot/scripts/cards/home_card.gd:109 func _process(delta: float) -> void
godot/scripts/cards/home_card.gd:118 func look() -> void
godot/scripts/cards/home_card.gd:130 func _place_house() -> void
godot/scripts/cards/home_card.gd:140 func _picture(many: bool) -> void
godot/scripts/cards/home_card.gd:188 func _strip(box: Control) -> void
godot/scripts/cards/home_card.gd:207 func _chip(r: HBoxContainer, nm: String, pic: Texture2D, text: String, colour: String) -> void
godot/scripts/cards/home_card.gd:226 static func _pic(name: String) -> Texture2D
godot/scripts/cards/home_card.gd:235 func _take_shot(high: float) -> Texture2D
godot/scripts/cards/home_card.gd:273 func _shoot(shot: SubViewport) -> void
godot/scripts/cards/home_card.gd:287 func _families(many: bool) -> void
godot/scripts/cards/home_card.gd:326 func _say_doing(d: Label, i: int) -> void
godot/scripts/cards/home_card.gd:336 func _whys() -> Dictionary
godot/scripts/cards/home_card.gd:349 func _why_of(r: Dictionary) -> Dictionary
godot/scripts/cards/home_card.gd:356 func _why_line(parent: Control, L: Dictionary) -> void
godot/scripts/cards/home_card.gd:375 func _needs(rows: Array, many: bool) -> void
godot/scripts/cards/home_card.gd:430 func _far(r: Dictionary) -> Dictionary
godot/scripts/cards/home_card.gd:446 func _row_of(need: String) -> Dictionary
godot/scripts/cards/home_card.gd:454 func _need_box(v: VBoxContainer, s: Dictionary) -> void
godot/scripts/cards/home_card.gd:504 func _go_button(v: VBoxContainer, to: Dictionary) -> void
godot/scripts/cards/home_card.gd:508 func _arc(at: Vector2, text: String, bad := false) -> void
godot/scripts/cards/home_card.gd:513 func _build_button(v: VBoxContainer, need: String) -> void
godot/scripts/cards/home_card.gd:523 static func words(v: Node, text: String, colour := "quiet", size := 18) -> Label
godot/scripts/cards/home_card.gd:532 func _upgrade() -> void
godot/scripts/cards/home_card.gd:572 func _short_row(rows: Array, colour: String) -> void
godot/scripts/cards/home_card.gd:589 func _missing(b: Button) -> void
godot/scripts/cards/home_card.gd:609 func _approve() -> void
godot/scripts/cards/home_card.gd:617 func _up_box(v: VBoxContainer) -> void
godot/scripts/cards/home_card.gd:671 func _auto_changed() -> void
godot/scripts/cards/home_card.gd:677 static func _row(v: VBoxContainer, name: String, pic: String, text: String, need: int, have: int) -> void
godot/scripts/cards/home_card.gd:694 func _works_box(v: VBoxContainer) -> void
godot/scripts/cards/home_card.gd:710 func _next_needs() -> void
godot/scripts/cards/home_card.gd:744 static func _line(v: VBoxContainer, pic, head: String, text: String, walk := {}, colour := "ink") -> HBoxContainer
godot/scripts/cards/home_card.gd:761 func _house_box(v: VBoxContainer) -> void
godot/scripts/cards/home_card.gd:776 func _family_box(v: VBoxContainer, i: int) -> void
godot/scripts/cards/home_card.gd:825 func _work_box(v: VBoxContainer) -> void
godot/scripts/cards/home_card.gd:864 func _deliver_row(v: VBoxContainer, good: String) -> void
godot/scripts/cards/home_card.gd:889 static func _good_of(use: String) -> String
godot/scripts/cards/home_card.gd:895 func _carried(v: VBoxContainer) -> void
godot/scripts/cards/home_card.gd:900 func _mules(v: VBoxContainer) -> void
godot/scripts/cards/home_card.gd:927 func work_facts(use: String) -> Dictionary
godot/scripts/cards/home_card.gd:945 static func _count(b: Control, W: Dictionary) -> void
godot/scripts/cards/home_card.gd:960 func _pick_box(v: VBoxContainer) -> void
```

## godot/scripts/cards/home_facts.gd
13.0 KB, 286 lines. UI3 (28 Dec 2026): what the new house card says beyond HouseFacts (scripts/house_facts.gd): the families' names, what each of them is doing now, the
```
godot/scripts/cards/home_facts.gd:10 static func C() -> Dictionary
godot/scripts/cards/home_facts.gd:15 static func say(path: String) -> String
godot/scripts/cards/home_facts.gd:20 static func surname(id: String, floor: int) -> String
godot/scripts/cards/home_facts.gd:28 static func first_floor(f, id: String) -> int
godot/scripts/cards/home_facts.gd:34 static func families(f, id: String) -> Array
godot/scripts/cards/home_facts.gd:40 static func town(h: Dictionary) -> Dictionary
godot/scripts/cards/home_facts.gd:48 static func doing(f, h: Dictionary, fam: Dictionary, i: int) -> Dictionary
godot/scripts/cards/home_facts.gd:120 static func plain(words: String) -> String
godot/scripts/cards/home_facts.gd:126 static func need_pic(need: String) -> String
godot/scripts/cards/home_facts.gd:130 static func need_name(need: String) -> String
godot/scripts/cards/home_facts.gd:137 static func is_market(need: String) -> bool
godot/scripts/cards/home_facts.gd:143 static func needs(h: Dictionary, id: String, fam: Dictionary) -> Dictionary
godot/scripts/cards/home_facts.gd:171 static func _plot_slot(slots: Array, fk: String) -> void
godot/scripts/cards/home_facts.gd:190 static func kinds_of(T: Dictionary, fk: String) -> Array
godot/scripts/cards/home_facts.gd:206 static func kinds_for(need: String, good := "") -> Array
godot/scripts/cards/home_facts.gd:216 static func place(f, h: Dictionary, need: String, good := "") -> Dictionary
godot/scripts/cards/home_facts.gd:242 static func metres(f, a: Vector2, b: Vector2) -> int
godot/scripts/cards/home_facts.gd:247 static func to_build(f, h: Dictionary, need: String) -> String
godot/scripts/cards/home_facts.gd:261 static func price(f, h: Dictionary, F: Dictionary, fams: Array) -> Array
```

## godot/scripts/cards/light_sign.gd
3.1 KB, 81 lines. LH1 (30 Dec 2026): a small sign over a lighthouse that nobody keeps: a dark lamp, a family that is missing, and few words. It stands over one lighthouse at a time, the nearest to the middle of the picture,
```
godot/scripts/cards/light_sign.gd:10 func _init() -> void
godot/scripts/cards/light_sign.gd:21 func look() -> void
godot/scripts/cards/light_sign.gd:40 func _process(_delta: float) -> void
godot/scripts/cards/light_sign.gd:50 func _at_screen(s: Dictionary) -> Vector2
godot/scripts/cards/light_sign.gd:61 func _fill() -> void
godot/scripts/cards/light_sign.gd:79 func _draw() -> void
```

## godot/scripts/cards/prod_chart.gd
7.0 KB, 154 lines. UI2 (28 Dec 2026): the graph of the production screen: made (a line with dots) against wanted (a dashed line), the band where families go without,
```
godot/scripts/cards/prod_chart.gd:17 func _init() -> void
godot/scripts/cards/prod_chart.gd:22 func show_lines(l: Array, first_day: int, b := {}, m := [], nothing := "") -> void
godot/scripts/cards/prod_chart.gd:32 func count() -> int
godot/scripts/cards/prod_chart.gd:39 func _point(i: int) -> void
godot/scripts/cards/prod_chart.gd:45 func _gui_input(ev: InputEvent) -> void
godot/scripts/cards/prod_chart.gd:51 func _x(i: int, n: int) -> float
godot/scripts/cards/prod_chart.gd:55 func _draw() -> void
godot/scripts/cards/prod_chart.gd:142 func _draw_day(i: int, x: float, r: Rect2) -> void
```

## godot/scripts/cards/prod_facts.gd
21.1 KB, 455 lines. UI2 (28 Dec 2026): the numbers of the production screen, read from the towns' records (records.gd) when it asks. Nothing is drawn here and nothing is kept.
```
godot/scripts/cards/prod_facts.gd:13 static func num(e: Dictionary, key: String, field: String) -> float
godot/scripts/cards/prod_facts.gd:23 static func serves(key: String) -> float
godot/scripts/cards/prod_facts.gd:28 static func made(e: Dictionary, key: String) -> float
godot/scripts/cards/prod_facts.gd:32 static func taken(e: Dictionary, key: String) -> float
godot/scripts/cards/prod_facts.gd:37 static func _salted(e: Dictionary, key: String, how: String) -> float
godot/scripts/cards/prod_facts.gd:41 static func missed(e: Dictionary, key: String) -> float
godot/scripts/cards/prod_facts.gd:46 static func want(e: Dictionary, key: String) -> float
godot/scripts/cards/prod_facts.gd:51 static func barred(e: Dictionary, key: String) -> bool
godot/scripts/cards/prod_facts.gd:59 static func who_wants(ids: Array, key: String) -> Dictionary
godot/scripts/cards/prod_facts.gd:71 static func asked(e: Dictionary, key: String) -> float
godot/scripts/cards/prod_facts.gd:75 static func other(key: String) -> bool
godot/scripts/cards/prod_facts.gd:80 static func without(e: Dictionary, key: String) -> float
godot/scripts/cards/prod_facts.gd:86 static func last(ids: Array) -> Array
godot/scripts/cards/prod_facts.gd:101 static func keys(ids: Array, sort: String) -> Array
godot/scripts/cards/prod_facts.gd:113 static func level(key: String, among: Array) -> int
godot/scripts/cards/prod_facts.gd:118 static func waiting(ids: Array, key: String) -> int
godot/scripts/cards/prod_facts.gd:130 static func rows(ids: Array, keys_: Array) -> Array
godot/scripts/cards/prod_facts.gd:165 static func over(ids: Array, key: String, days: int) -> Dictionary
godot/scripts/cards/prod_facts.gd:208 static func a_day(ids: Array, key: String, what: String, days: int) -> float
godot/scripts/cards/prod_facts.gd:220 static func lasts(ids: Array, key: String, store: float) -> float
godot/scripts/cards/prod_facts.gd:226 static func trade_of(key: String) -> String
godot/scripts/cards/prod_facts.gd:237 static func job_of(trade: String) -> String
godot/scripts/cards/prod_facts.gd:244 static func mend(ids: Array, R: Dictionary) -> Dictionary
godot/scripts/cards/prod_facts.gd:252 static func said(ids: Array, R: Dictionary) -> Dictionary
godot/scripts/cards/prod_facts.gd:305 static func one_more(line: String, word: String) -> String
godot/scripts/cards/prod_facts.gd:310 static func more_of(ids: Array, R: Dictionary) -> Dictionary
godot/scripts/cards/prod_facts.gd:353 static func _begun(B: Dictionary, key: String) -> Dictionary
godot/scripts/cards/prod_facts.gd:358 static func growing(ids: Array, key: String) -> Dictionary
godot/scripts/cards/prod_facts.gd:377 static func maker_pic(key: String) -> String
godot/scripts/cards/prod_facts.gd:383 static func makers(ids: Array, key: String) -> int
godot/scripts/cards/prod_facts.gd:391 static func carried(ids: Array, key: String) -> Dictionary
godot/scripts/cards/prod_facts.gd:406 static func causes(ids: Array, key: String, O: Dictionary) -> Array
godot/scripts/cards/prod_facts.gd:439 static func people(ids: Array, key: String, way: String) -> Array
```

## godot/scripts/cards/prod_work.gd
11.2 KB, 243 lines. NUM1 (31 Dec 2026): who works at a good now, for the Production screen, the chain and "Change work": who has only just begun (and when that shows), who stands idle and why, what one family makes and uses,
```
godot/scripts/cards/prod_work.gd:13 static func together(c: Callable) -> void
godot/scripts/cards/prod_work.gd:19 static func _once(what: String, c: Callable) -> Variant
godot/scripts/cards/prod_work.gd:27 static func _facts(tid: int) -> Dictionary
godot/scripts/cards/prod_work.gd:34 static func _then(e: Dictionary, id: String, key: String, sides := ["makers", "idle"]) -> int
godot/scripts/cards/prod_work.gd:52 static func begun(ids: Array, key: String, house := "") -> Dictionary
godot/scripts/cards/prod_work.gd:56 static func _begun(ids: Array, key: String, house: String) -> Dictionary
godot/scripts/cards/prod_work.gd:90 static func slow(key: String) -> bool
godot/scripts/cards/prod_work.gd:94 static func key_of(m: Dictionary) -> String
godot/scripts/cards/prod_work.gd:99 static func begun_words(B: Dictionary) -> String
godot/scripts/cards/prod_work.gd:104 static func when(B: Dictionary) -> String
godot/scripts/cards/prod_work.gd:112 static func idle(ids: Array, key: String) -> Dictionary
godot/scripts/cards/prod_work.gd:130 static func why_words(w: Dictionary) -> String
godot/scripts/cards/prod_work.gd:137 static func works(ids: Array, key: String) -> int
godot/scripts/cards/prod_work.gd:150 static func makes(trade: String, near := {}, tid := -1) -> Array
godot/scripts/cards/prod_work.gd:168 static func uses(trade: String) -> Array
godot/scripts/cards/prod_work.gd:174 static func here(tid: int, trade: String) -> int
godot/scripts/cards/prod_work.gd:182 static func more(tid: int, trade: String, near := {}) -> Dictionary
godot/scripts/cards/prod_work.gd:218 static func _per(key: String, tid: int, other := -1.0) -> float
godot/scripts/cards/prod_work.gd:237 static func _waited_for(ids: Array, key: String) -> float
```

## godot/scripts/cards/sea_chart.gd
12.8 KB, 327 lines. UI1 (28 Dec 2026): the sea chart of the dock card: the islands (ui/cards/chart.png), the towns, the ways between them and boats, each at its
```
godot/scripts/cards/sea_chart.gd:33 static func rect_of_sea() -> Rect2
godot/scripts/cards/sea_chart.gd:39 func _init() -> void
godot/scripts/cards/sea_chart.gd:52 func show_these() -> void
godot/scripts/cards/sea_chart.gd:58 func to_px(p: Vector2) -> Vector2
godot/scripts/cards/sea_chart.gd:67 func _fog() -> Texture2D
godot/scripts/cards/sea_chart.gd:76 func _soft(way: PackedVector2Array) -> PackedVector2Array
godot/scripts/cards/sea_chart.gd:96 func _boat_px() -> float
godot/scripts/cards/sea_chart.gd:101 func _sheet(sea: Rect2) -> void
godot/scripts/cards/sea_chart.gd:116 func _draw() -> void
godot/scripts/cards/sea_chart.gd:191 func _word(text: String, px: int) -> Vector2
godot/scripts/cards/sea_chart.gd:195 func _plate(r: Rect2, text: String, px: int, colour: String) -> void
godot/scripts/cards/sea_chart.gd:202 func _dots(w: PackedVector2Array, c: Color) -> void
godot/scripts/cards/sea_chart.gd:213 func _place_names() -> void
godot/scripts/cards/sea_chart.gd:249 func boat_px(b: Dictionary) -> Vector2
godot/scripts/cards/sea_chart.gd:254 func _place_beside() -> void
godot/scripts/cards/sea_chart.gd:294 func under(p: Vector2) -> String
godot/scripts/cards/sea_chart.gd:312 func _gui_input(e: InputEvent) -> void
```

## godot/scripts/cards/side_card.gd
11.4 KB, 312 lines. UI3 (28 Dec 2026): a narrow dark card at the left of the screen with a box beside it: what the house card (home_card.gd) is made on, and meant for the
```
godot/scripts/cards/side_card.gd:27 static func S() -> Dictionary
godot/scripts/cards/side_card.gd:32 func begin(field) -> void
godot/scripts/cards/side_card.gd:46 func fresh(title: String, beside: String, under: String, close: Callable) -> void
godot/scripts/cards/side_card.gd:66 func filled() -> void
godot/scripts/cards/side_card.gd:79 func part(text: String, name := "") -> void
godot/scripts/cards/side_card.gd:86 static func margin(parent: Node, sides: float, top := 0.0, bottom := 0.0) -> MarginContainer
godot/scripts/cards/side_card.gd:98 func point(c: Control, id: String, fill: Callable, wide := 0.0, click := true) -> void
godot/scripts/cards/side_card.gd:114 func page(id: String, c: Control, fill: Callable, wide := 0.0) -> void
godot/scripts/cards/side_card.gd:118 func open_side(id: String, stay := false) -> void
godot/scripts/cards/side_card.gd:127 func close_side() -> void
godot/scripts/cards/side_card.gd:139 func again() -> void
godot/scripts/cards/side_card.gd:144 func _show(id: String) -> void
godot/scripts/cards/side_card.gd:180 func _place_side() -> void
godot/scripts/cards/side_card.gd:198 func _step_aside(low: float) -> void
godot/scripts/cards/side_card.gd:221 func on_screen() -> Rect2
godot/scripts/cards/side_card.gd:234 static func title(v: VBoxContainer, text: String, colour := "ink", right := []) -> void
godot/scripts/cards/side_card.gd:249 func _input(event: InputEvent) -> void
godot/scripts/cards/side_card.gd:254 func _process(delta: float) -> void
godot/scripts/cards/side_card.gd:276 func _draw_arcs() -> void
```

## godot/scripts/cards/spring_pick.gd
10.1 KB, 281 lines. UI6 (28 Dec 2026): a place for a new town is chosen in the world, after docs/mockups/new-cards/new-town-spring.png: the dock card steps aside, a small bar lists the islands with their free
```
godot/scripts/cards/spring_pick.gd:18 static func begin(field, town: int, dock_) -> void
godot/scripts/cards/spring_pick.gd:45 func back() -> void
godot/scripts/cards/spring_pick.gd:49 func _nearest(at: Vector2) -> Dictionary
godot/scripts/cards/spring_pick.gd:58 func _look() -> bool
godot/scripts/cards/spring_pick.gd:67 func jump(to: Vector2) -> void
godot/scripts/cards/spring_pick.gd:74 func make() -> void
godot/scripts/cards/spring_pick.gd:87 func _make_bar() -> void
godot/scripts/cards/spring_pick.gd:125 func _isle_tab(r: Node, i: String, n: String) -> void
godot/scripts/cards/spring_pick.gd:153 func _go(i: String, n: String) -> void
godot/scripts/cards/spring_pick.gd:169 func _sign(i: int) -> Button
godot/scripts/cards/spring_pick.gd:195 func choose(s: Dictionary) -> void
godot/scripts/cards/spring_pick.gd:201 func near(at: Vector2) -> void
godot/scripts/cards/spring_pick.gd:216 func _process(_delta: float) -> void
godot/scripts/cards/spring_pick.gd:241 func _by_eye() -> String
godot/scripts/cards/spring_pick.gd:246 func _on_ground(p: Vector2) -> Vector3
godot/scripts/cards/spring_pick.gd:250 func _top(i: int) -> Vector2
godot/scripts/cards/spring_pick.gd:256 func _draw() -> void
```

## godot/scripts/cards/store_arcs.gd
4.3 KB, 120 lines. UI4 (28 Dec 2026): what the store house's card draws in the town while it is open: the arcs of the good that is picked (blue comes in, gold goes out, red = no way there) with how far it is, a ring round the store,
```
godot/scripts/cards/store_arcs.gd:17 func _init(field, at_: Vector2) -> void
godot/scripts/cards/store_arcs.gd:37 func metres(p: Dictionary) -> int
godot/scripts/cards/store_arcs.gd:50 func say(R: Array) -> void
godot/scripts/cards/store_arcs.gd:71 func _px(p: Vector2, up := 0.0) -> Vector2
godot/scripts/cards/store_arcs.gd:77 func _process(_d: float) -> void
godot/scripts/cards/store_arcs.gd:87 func _draw_all() -> void
godot/scripts/cards/store_arcs.gd:115 func _ring(p: Vector2, c: Color, k: float) -> void
```

## godot/scripts/cards/store_card.gd
29.5 KB, 754 lines. UI4 (28 Dec 2026): the store house's card, after docs/mockups/new-cards/store-house.png and store-house-warnings.png; the dockhouse, a store too, has the same. What it says: StoreFacts; what a click does: StoreRules
```
godot/scripts/cards/store_card.gd:27 static func open(field, parent: Control, sv: Dictionary) -> StoreCard
godot/scripts/cards/store_card.gd:40 func _exit_tree() -> void
godot/scripts/cards/store_card.gd:46 func C() -> Dictionary
godot/scripts/cards/store_card.gd:50 func _build() -> void
godot/scripts/cards/store_card.gd:128 func book() -> Dictionary
godot/scripts/cards/store_card.gd:132 func _part(parent: Control, nm: String, high: float) -> void
godot/scripts/cards/store_card.gd:140 func _head(v: Control) -> void
godot/scripts/cards/store_card.gd:171 func _draw_space() -> void
godot/scripts/cards/store_card.gd:181 func good_(g: String) -> Dictionary
godot/scripts/cards/store_card.gd:190 func _tile(grid: Control, g: String) -> void
godot/scripts/cards/store_card.gd:235 func changed() -> void
godot/scripts/cards/store_card.gd:240 func beside(what: Dictionary) -> void
godot/scripts/cards/store_card.gd:247 func _process(delta: float) -> void
godot/scripts/cards/store_card.gd:258 func _input(e: InputEvent) -> void
godot/scripts/cards/store_card.gd:264 func _ask() -> void
godot/scripts/cards/store_card.gd:282 func _look() -> void
godot/scripts/cards/store_card.gd:291 func _show() -> void
godot/scripts/cards/store_card.gd:317 func _new(part: String, said: String) -> bool
godot/scripts/cards/store_card.gd:325 func _point_again() -> void
godot/scripts/cards/store_card.gd:337 func _town() -> void
godot/scripts/cards/store_card.gd:341 func _town_now() -> void
godot/scripts/cards/store_card.gd:374 static func _in_group(p: Dictionary, key: String) -> bool
godot/scripts/cards/store_card.gd:379 func _in_place(k: String, R: Array) -> Array
godot/scripts/cards/store_card.gd:403 static func _group_key(p: Dictionary) -> String
godot/scripts/cards/store_card.gd:407 static func _groups(L: Array) -> Array
godot/scripts/cards/store_card.gd:420 func _routes(box: Control, k: String, R: Array) -> void
godot/scripts/cards/store_card.gd:455 func pick_on_map(k: String) -> void
godot/scripts/cards/store_card.gd:460 func _pick_now(k: String) -> void
godot/scripts/cards/store_card.gd:485 func _crew(box: Control) -> void
godot/scripts/cards/store_card.gd:512 func _up(box: Control) -> void
godot/scripts/cards/store_card.gd:535 func _beside() -> void
godot/scripts/cards/store_card.gd:571 func _beside_again() -> void
godot/scripts/cards/store_card.gd:576 func _place_side() -> void
godot/scripts/cards/store_card.gd:589 func _side_top(v: Control, title: String) -> HBoxContainer
godot/scripts/cards/store_card.gd:596 func _side_good(v: Control) -> void
godot/scripts/cards/store_card.gd:632 static func step(n: int, by: int) -> int
godot/scripts/cards/store_card.gd:638 func set_range(g: String, end: int, n: int) -> void
godot/scripts/cards/store_card.gd:643 func _side_warn(v: Control) -> void
godot/scripts/cards/store_card.gd:650 func _far(p: Dictionary) -> String
godot/scripts/cards/store_card.gd:655 func _side_route(v: Control) -> void
godot/scripts/cards/store_card.gd:689 func _then(do: Callable) -> void
godot/scripts/cards/store_card.gd:695 func _side_crew(v: Control) -> void
godot/scripts/cards/store_card.gd:718 func _top() -> float
godot/scripts/cards/store_card.gd:721 func _x(n: float) -> float
godot/scripts/cards/store_card.gd:724 func _ready() -> void
godot/scripts/cards/store_card.gd:727 func _gui_input(e: InputEvent) -> void
godot/scripts/cards/store_card.gd:743 func _draw() -> void
```

## godot/scripts/cards/trade_card.gd
10.2 KB, 236 lines. TRADE1 (29 Dec 2026): the trading post's card, in the store house card's style (store_card.gd): pictures and numbers, hardly a word. At the top the ship: when it calls, how full its hold will be with what is asked for,
```
godot/scripts/cards/trade_card.gd:17 static func open(field, parent: Control, sv: Dictionary) -> TradeCard
godot/scripts/cards/trade_card.gd:31 static func facts(field, tid: int) -> Dictionary
godot/scripts/cards/trade_card.gd:53 static func order() -> Array
godot/scripts/cards/trade_card.gd:59 func C() -> Dictionary
godot/scripts/cards/trade_card.gd:63 func _build() -> void
godot/scripts/cards/trade_card.gd:108 static func boat_pic(boat: String) -> Texture2D
godot/scripts/cards/trade_card.gd:112 func _draw_strip() -> void
godot/scripts/cards/trade_card.gd:131 func short_of_coin() -> bool
godot/scripts/cards/trade_card.gd:137 func _line(o: Dictionary) -> void
godot/scripts/cards/trade_card.gd:190 func _gap(r: Control, px: float) -> void
godot/scripts/cards/trade_card.gd:197 func _price(on: Control, t: String, at: Vector2, lit: bool) -> void
godot/scripts/cards/trade_card.gd:204 func changed() -> void
godot/scripts/cards/trade_card.gd:209 func _process(delta: float) -> void
godot/scripts/cards/trade_card.gd:220 func _look() -> void
godot/scripts/cards/trade_card.gd:225 func _show() -> void
```

## godot/scripts/cards/why_go.gd
15.6 KB, 384 lines. WHY2 (30 Dec 2026): the first cause (first_cause.gd) on the screen: one plain line, and what a click on it does. Words and clicks: data/why.json. Nothing is worked out here that the finder does not know, and nothing
```
godot/scripts/cards/why_go.gd:12 static func ready() -> void
godot/scripts/cards/why_go.gd:17 static func line(f, tid: int, A: Dictionary, need: String) -> Dictionary
godot/scripts/cards/why_go.gd:65 static func cause(C: Dictionary, fam: Dictionary, what: String) -> Dictionary
godot/scripts/cards/why_go.gd:71 static func can_buy(f, tid: int, g: String) -> bool
godot/scripts/cards/why_go.gd:81 static func grows(f, tid: int, g: String) -> Dictionary
godot/scripts/cards/why_go.gd:113 static func new_here(T: Dictionary, f: String) -> bool
godot/scripts/cards/why_go.gd:117 static func need(f, tid: int, what: String) -> Dictionary
godot/scripts/cards/why_go.gd:141 static func material(f, tid: int, g: String) -> Dictionary
godot/scripts/cards/why_go.gd:154 static func button(G: Dictionary) -> String
godot/scripts/cards/why_go.gd:166 static func entry(f, tid: int, e: Dictionary) -> Dictionary
godot/scripts/cards/why_go.gd:177 static func lacking(cost: Dictionary, stock: Dictionary, coin := 0, purse := 0) -> Array
godot/scripts/cards/why_go.gd:188 static func names(goods: Array, cost := {}, stock := {}) -> String
godot/scripts/cards/why_go.gd:195 static func maker_of(g: String) -> String
godot/scripts/cards/why_go.gd:199 static func maker_name(maker: String) -> String
godot/scripts/cards/why_go.gd:204 static func family_name(trade: String) -> String
godot/scripts/cards/why_go.gd:208 static func place_name(kind: String) -> String
godot/scripts/cards/why_go.gd:213 static func seller(f, need: String, g: String) -> String
godot/scripts/cards/why_go.gd:226 static func _go_of(f, tid: int, what: String, A: Dictionary, kind: String, maker: String, g: String) -> Dictionary
godot/scripts/cards/why_go.gd:246 static func _work(f, tid: int, maker: String, g: String) -> Dictionary
godot/scripts/cards/why_go.gd:259 static func free_home(f, tid: int, use: String)
godot/scripts/cards/why_go.gd:273 static func go(f, G: Dictionary) -> void
godot/scripts/cards/why_go.gd:359 static func _jump(f, at) -> void
godot/scripts/cards/why_go.gd:365 static func _open(f, at) -> void
```

## godot/scripts/cards/why_sign.gd
4.7 KB, 104 lines. WHY2 (30 Dec 2026): three first-time players out of three waited for families that could not come: a home needs stone and wood, and nothing said so where they looked, at the free plots. So one small sign stands over
```
godot/scripts/cards/why_sign.gd:13 func _init() -> void
godot/scripts/cards/why_sign.gd:22 func tell(homes: Dictionary) -> void
godot/scripts/cards/why_sign.gd:46 func _process(_delta: float) -> void
godot/scripts/cards/why_sign.gd:56 func _may() -> bool
godot/scripts/cards/why_sign.gd:60 func _free() -> Array
godot/scripts/cards/why_sign.gd:65 func _at_screen(m: Vector2) -> Vector2
godot/scripts/cards/why_sign.gd:75 func _fill() -> void
godot/scripts/cards/why_sign.gd:101 func _draw() -> void
```

## godot/scripts/cargo.gd
4.0 KB, 99 lines. K4: what a boat shows on its deck. Rules only, no drawing: given a boat's model and its load
```
godot/scripts/cargo.gd:10 static func ready() -> void
godot/scripts/cargo.gd:17 static func boat(model: String) -> Dictionary
godot/scripts/cargo.gd:30 static func count(model: String, units: int) -> int
godot/scripts/cargo.gd:42 static func pieces(model: String, cargo: Dictionary) -> Array
godot/scripts/cargo.gd:86 static func signature(model: String, cargo: Dictionary) -> String
```

## godot/scripts/carriers_now.gd
9.0 KB, 207 lines. IDLE1 (31 Dec 2026): every porter, mule and cart of a town at this moment: out with what, from where to where; or standing still, and why. What Logistics shows (cards/carrier_list.gd, cards/carrier_signs.gd)
```
godot/scripts/carriers_now.gd:10 static func ready() -> void
godot/scripts/carriers_now.gd:17 static func roster(T: Dictionary) -> Array
godot/scripts/carriers_now.gd:34 static func until(T: Dictionary, c: Dictionary) -> float
godot/scripts/carriers_now.gd:45 static func free_kinds(T: Dictionary, t: float) -> Dictionary
godot/scripts/carriers_now.gd:54 static func all(T: Dictionary, waits: Array) -> Array
godot/scripts/carriers_now.gd:87 static func _why(c: Dictionary, heaps: Array, waits: Array) -> Dictionary
godot/scripts/carriers_now.gd:108 static func _his(groups: Array, id: String) -> bool
godot/scripts/carriers_now.gd:116 static func room(kind: String, good: String) -> int
godot/scripts/carriers_now.gd:123 static func at_home(f, tid: int, kind: String) -> Array
godot/scripts/carriers_now.gd:144 static func where(f, tid: int, c: Dictionary) -> Variant
godot/scripts/carriers_now.gd:154 static func place(f, tid: int, T: Dictionary, list: Array) -> void
godot/scripts/carriers_now.gd:175 static func boats(f, tid: int) -> Array
godot/scripts/carriers_now.gd:202 static func weeks(tid: int, n: int) -> Array
```

## godot/scripts/carry_choices.gd
8.1 KB, 149 lines. O12 (28 Dec 2026): the player's choices as the map and the cards use them: which ways there are, who could go on each, where a house's goods could go, and what one click does. It knows the running town (f, the
```
godot/scripts/carry_choices.gd:9 static func ways(f, tid: int) -> Dictionary
godot/scripts/carry_choices.gd:43 static func click(f, tid: int, good: String, key: String, kind: String, every := false) -> Dictionary
godot/scripts/carry_choices.gd:67 static func back(f, tid: int, good: String, key: String, every := false) -> void
godot/scripts/carry_choices.gd:75 static func start_of(f, h: Dictionary) -> Vector2
godot/scripts/carry_choices.gd:86 static func places(f, h: Dictionary) -> Array
godot/scripts/carry_choices.gd:116 static func chosen(f, h: Dictionary) -> String
godot/scripts/carry_choices.gd:122 static func goes_to(f, h: Dictionary) -> String
godot/scripts/carry_choices.gd:134 static func send(f, h: Dictionary, name_at: String) -> void
godot/scripts/carry_choices.gd:139 static func choose(f, h: Dictionary, name_at: String) -> void
```

## godot/scripts/carry_now.gd
22.4 KB, 464 lines. O11 step 8 (28 Dec 2026): what the screens say about carrying: the ONE place that is asked. Everything comes from the live count (LiveFish.towns[town] = T): crates that lie somewhere, loads that are
```
godot/scripts/carry_now.gd:15 static func goods() -> Array
godot/scripts/carry_now.gd:25 static func is_live(good: String) -> bool
godot/scripts/carry_now.gd:29 static func town(tid: int) -> Dictionary
godot/scripts/carry_now.gd:36 static func kind_of(id: String) -> String
godot/scripts/carry_now.gd:49 static func carriers(T: Dictionary, mules := -1) -> Dictionary
godot/scripts/carry_now.gd:66 static func went(T: Dictionary, id: String, items: Array, from: float, until: float, to: String, first := true) -> void
godot/scripts/carry_now.gd:82 static func _day(T: Dictionary, day: int) -> Dictionary
godot/scripts/carry_now.gd:94 static func evening(T: Dictionary) -> void
godot/scripts/carry_now.gd:130 static func last_day(T: Dictionary) -> Dictionary
godot/scripts/carry_now.gd:139 static func short_of(T: Dictionary) -> Dictionary
godot/scripts/carry_now.gd:146 static func short_words(T: Dictionary) -> String
godot/scripts/carry_now.gd:155 static func keepers(T: Dictionary, places: Array) -> Array
godot/scripts/carry_now.gd:166 static func fetches(T: Dictionary, hid: String) -> Dictionary
godot/scripts/carry_now.gd:175 static func record(T: Dictionary, mules: int) -> Dictionary
godot/scripts/carry_now.gd:195 static func lying(T: Dictionary, places: Array) -> Dictionary
godot/scripts/carry_now.gd:208 static func _fetched(T: Dictionary, ld: Dictionary) -> bool
godot/scripts/carry_now.gd:213 static func coming(T: Dictionary, places: Array) -> Dictionary
godot/scripts/carry_now.gd:218 static func leaving(T: Dictionary, places: Array) -> Dictionary
godot/scripts/carry_now.gd:222 static func _road(T: Dictionary, places: Array, end: String) -> Dictionary
godot/scripts/carry_now.gd:233 static func on_road(T: Dictionary, to: String) -> Dictionary
godot/scripts/carry_now.gd:251 static func waiting(T: Dictionary) -> Array
godot/scripts/carry_now.gd:300 static func _by_night(night: bool, why: String) -> String
godot/scripts/carry_now.gd:304 static func _put(out: Array, seen: Dictionary, T: Dictionary, at: String, good: String, n: int, to: String, why: String, groups := []) -> void
godot/scripts/carry_now.gd:316 static func _why(T: Dictionary, groups: Array, t: float, helped: bool, may := {}) -> String
godot/scripts/carry_now.gd:338 static func _who_may(T: Dictionary, groups: Array, t: float) -> String
godot/scripts/carry_now.gd:357 static func _look(T: Dictionary) -> LiveDay
godot/scripts/carry_now.gd:372 static func waits_of(tid: int) -> Array
godot/scripts/carry_now.gd:385 static func want(tid: int, good := "", places := []) -> Dictionary
godot/scripts/carry_now.gd:395 static func forget() -> void
godot/scripts/carry_now.gd:402 static func by_spot(place: String, spot) -> String
godot/scripts/carry_now.gd:409 static func places_of(T: Dictionary, at: Vector2, i := -1, hid := "") -> Array
godot/scripts/carry_now.gd:435 static func given_up(key: String) -> Dictionary
godot/scripts/carry_now.gd:447 static func _near(spot: String, at: Vector2) -> bool
godot/scripts/carry_now.gd:453 static func card(tid: int, at: Vector2, i := -1, hid := "") -> Dictionary
```

## godot/scripts/carry_rows.gd
6.7 KB, 171 lines. O11 step 8: the live lines of a card: what lies at a building, what is on its way there, what waits and why; and a town's carriers. Pictures and numbers, few words (data/real_carry.json waits). It looks
```
godot/scripts/carry_rows.gd:15 static func building(parent: Control, field, tid: int, at: Vector2, i := -1, hid := "", on_dark := false, sells := "") -> CarryRows
godot/scripts/carry_rows.gd:20 static func carriers(parent: Control, field, tid: int) -> CarryRows
godot/scripts/carry_rows.gd:24 static func _new(parent: Control, f: Callable, on_dark: bool) -> CarryRows
godot/scripts/carry_rows.gd:35 static func cfg() -> Dictionary
godot/scripts/carry_rows.gd:40 static func _building(field, tid: int, at: Vector2, i: int, hid: String, sells := "") -> Array
godot/scripts/carry_rows.gd:71 static func _waits(list: Array) -> Array
godot/scripts/carry_rows.gd:84 static func _carriers(field, tid: int) -> Array
godot/scripts/carry_rows.gd:92 func _process(delta: float) -> void
godot/scripts/carry_rows.gd:98 func _look() -> void
godot/scripts/carry_rows.gd:116 func _line(f: Dictionary) -> void
godot/scripts/carry_rows.gd:148 func _pic(row: Control, icon: String, tip: String) -> bool
godot/scripts/carry_rows.gd:162 func _words(row: Control, text: String, tone := "") -> Label
```

## godot/scripts/carrying.gd
3.2 KB, 96 lines. C1: what carrying on land is made of: how many mules a stable has and carts a shed, how steep a cart can go, what a good weighs, which mules are given to one building. Numbers: data/carrying.json.
```
godot/scripts/carrying.gd:9 static func ready() -> void
godot/scripts/carrying.gd:14 static func weight(good: String) -> float
godot/scripts/carrying.gd:20 static func is_stable(kind: String) -> bool
godot/scripts/carrying.gd:24 static func stable_mules(kind: String) -> int
godot/scripts/carrying.gd:31 static func mules_of(kinds: Array) -> int
godot/scripts/carrying.gd:38 static func carts(sheds: int) -> int
godot/scripts/carrying.gd:44 static func key_house(id) -> String
godot/scripts/carrying.gd:48 static func key_service(at: Vector2) -> String
godot/scripts/carrying.gd:53 static func locked_count(book: Dictionary, kind := "mule") -> int
godot/scripts/carrying.gd:60 static func locks(book: Dictionary, kind := "mule") -> Dictionary
godot/scripts/carrying.gd:66 static func lock(book: Dictionary, kind: String, key: String, steps: int, all: int) -> int
godot/scripts/carrying.gd:81 static func drop_locks(book: Dictionary, kind: String, keys: Dictionary, all: int) -> void
godot/scripts/carrying.gd:94 static func queue_most(a_day: int) -> int
```

## godot/scripts/cart_hills.gd
3.2 KB, 60 lines. BAKE1 (29 Dec 2026): the smoothed ground, the steepness and the class of every island's bare hill come with the game: data/islands/<name>_hill.bin. The hills never change, so no
```
godot/scripts/cart_hills.gd:14 static func path(i: int) -> String
godot/scripts/cart_hills.gd:18 static func _md5(b: PackedByteArray) -> PackedByteArray
godot/scripts/cart_hills.gd:26 static func mark(i: int) -> PackedByteArray
godot/scripts/cart_hills.gd:33 static func pack(i: int, M: Dictionary) -> PackedByteArray
godot/scripts/cart_hills.gd:39 static func read(i: int, M: Dictionary) -> bool
```

## godot/scripts/cart_loads.gd
9.7 KB, 233 lines. v1.339: the load in each mule cart, as the props the boats and stalls use: what it is, and roughly how much (empty,
```
godot/scripts/cart_loads.gd:15 static func ready_() -> void
godot/scripts/cart_loads.gd:21 static func level(n: int, room: int, good := "") -> int
godot/scripts/cart_loads.gd:33 static func plan(good: String, lev: int, part := 0, parts := 1) -> Array
godot/scripts/cart_loads.gd:74 func clear() -> void
godot/scripts/cart_loads.gd:81 func add_mix(where: Transform3D, mix: Array, lev: int) -> void
godot/scripts/cart_loads.gd:91 func add(where: Transform3D, good: String, lev: int, part := 0, parts := 1) -> void
godot/scripts/cart_loads.gd:111 func done() -> void
godot/scripts/cart_loads.gd:127 func _made(p: Dictionary) -> Array
godot/scripts/cart_loads.gd:150 func _drawn(mesh: Mesh, sit: Transform3D) -> Dictionary
godot/scripts/cart_loads.gd:162 static func open_sack(fill: Color) -> ArrayMesh
```

## godot/scripts/cart_roads.gd
22.3 KB, 621 lines. Carts plan D1 (v1.194): where a cart road may run. Rules only: nothing here draws.
```
godot/scripts/cart_roads.gd:25 static func ready() -> void
godot/scripts/cart_roads.gd:31 static func reset() -> void
godot/scripts/cart_roads.gd:40 static func ahead() -> void
godot/scripts/cart_roads.gd:51 static func _fill(i: int, M: Dictionary) -> void
godot/scripts/cart_roads.gd:59 static func settle() -> void
godot/scripts/cart_roads.gd:68 static func there(i: int) -> bool
godot/scripts/cart_roads.gd:75 static func hill(i: int) -> PackedByteArray
godot/scripts/cart_roads.gd:79 static func _take(i: int) -> void
godot/scripts/cart_roads.gd:85 static func _bare(i: int) -> Dictionary
godot/scripts/cart_roads.gd:95 static func catch_up(i: int, until: int) -> bool
godot/scripts/cart_roads.gd:128 static func _town() -> Vector3i
godot/scripts/cart_roads.gd:134 static func map(i: int) -> Dictionary
godot/scripts/cart_roads.gd:179 static func _built(i: int) -> Dictionary
godot/scripts/cart_roads.gd:197 static func _shown(i: int, M: Dictionary, r: Rect2i) -> void
godot/scripts/cart_roads.gd:218 static func _raised(i: int, M: Dictionary, r: Rect2i) -> Dictionary
godot/scripts/cart_roads.gd:234 static func _work_out(i: int, M: Dictionary, box: Rect2i, raised: Dictionary) -> void
godot/scripts/cart_roads.gd:319 static func shares(i: int) -> Array
godot/scripts/cart_roads.gd:324 static func _cell(i: int, p: Vector2) -> Vector2
godot/scripts/cart_roads.gd:331 static func spot(i: int, row: int, c: int) -> Vector2
godot/scripts/cart_roads.gd:337 static func _lerp_of(a: PackedFloat32Array, m: int, f: Vector2) -> float
godot/scripts/cart_roads.gd:347 static func klass(p: Vector2) -> int
godot/scripts/cart_roads.gd:358 static func ground(p: Vector2) -> Vector2
godot/scripts/cart_roads.gd:370 static func check(a: Vector2, b: Vector2) -> Dictionary
godot/scripts/cart_roads.gd:423 static func _by_wall(p: Vector2) -> bool
godot/scripts/cart_roads.gd:438 static func check_line(pts: Array) -> Dictionary
godot/scripts/cart_roads.gd:452 static func words(c: Dictionary) -> String
godot/scripts/cart_roads.gd:472 static func route(i: int, from: Vector2, to: Vector2, as_script := false) -> Dictionary
godot/scripts/cart_roads.gd:586 static func _snap(i: int, p: Vector2) -> int
godot/scripts/cart_roads.gd:607 static func thin(pts: Array, longest := 40.0) -> Array
```

## godot/scripts/cart_shade.gd
10.3 KB, 247 lines. D1 (v1.194): the ground shaded by the hillside rule while the Cart road tool is picked: green where a cart road may run any way, amber where only across
```
godot/scripts/cart_shade.gd:25 func _init() -> void
godot/scripts/cart_shade.gd:29 static func reset() -> void
godot/scripts/cart_shade.gd:38 static func settle() -> void
godot/scripts/cart_shade.gd:47 static func ahead() -> bool
godot/scripts/cart_shade.gd:77 func lay(whole := false) -> void
godot/scripts/cart_shade.gd:94 func _note(_i: int, M: Dictionary, n: int, size: int) -> void
godot/scripts/cart_shade.gd:104 func _process(_delta: float) -> void
godot/scripts/cart_shade.gd:112 func _go_on(until: int) -> void
godot/scripts/cart_shade.gd:162 func _piece(key: Array, size: int, J: Dictionary, until: int) -> bool
godot/scripts/cart_shade.gd:206 static func rows(i: int, n: int, cls: PackedByteArray, q: Vector2i, size: int, near: Array, bare: bool, J: Dictionary, until: int) -> bool
```

## godot/scripts/chain.gd
17.9 KB, 370 lines. One resource chain in numbers, for the chain screen (chain_ui.gd draws it, after Adam's locked template).
```
godot/scripts/chain.gd:21 static func title(key: String) -> String
godot/scripts/chain.gd:27 static func num(v: float) -> String
godot/scripts/chain.gd:32 static func avg(ids: Array, key: String, what: String, days: int) -> float
godot/scripts/chain.gd:43 static func covered(ids: Array, key: String, days: int) -> int
godot/scripts/chain.gd:49 static func recipe(good: String) -> Dictionary
godot/scripts/chain.gd:74 static func users_of(key: String) -> Array
godot/scripts/chain.gd:86 static func _kept(key: String) -> Dictionary
godot/scripts/chain.gd:93 static func sold(ids: Array, key: String, days: int) -> float
godot/scripts/chain.gd:100 static func need_met(ids: Array, key: String, days: int) -> bool
godot/scripts/chain.gd:105 static func market_line(ids: Array, key: String, days: int) -> Dictionary
godot/scripts/chain.gd:114 static func too_little(ids: Array, key: String, days: int) -> bool
godot/scripts/chain.gd:122 static func source(ids: Array, key: String, days: int) -> Dictionary
godot/scripts/chain.gd:161 static func stores_today(field, tid: int) -> Dictionary
godot/scripts/chain.gd:176 static func carry_today(field, tid: int) -> Dictionary
godot/scripts/chain.gd:182 static func _kept_days(field, ids: Array, days: int, what: String) -> Array
godot/scripts/chain.gd:199 static func store(field, ids: Array, key: String, days: int) -> Dictionary
godot/scripts/chain.gd:223 static func carriers(field, ids: Array, days: int) -> Dictionary
godot/scripts/chain.gd:250 static func _waited(field, ids: Array, key: String, days: int) -> float
godot/scripts/chain.gd:259 static func quiet_own(key: String) -> bool
godot/scripts/chain.gd:270 static func also(ids: Array, key: String, days: int, drawn: Array) -> String
godot/scripts/chain.gd:288 static func build(field, ids: Array, good: String, days := 1) -> Dictionary
```

## godot/scripts/chain_ui.gd
17.7 KB, 370 lines. The resource chain screen, after Adam's locked template (14 Dec 2026; v1.170, put back in v1.172 with store
```
godot/scripts/chain_ui.gd:22 func _ready() -> void
godot/scripts/chain_ui.gd:26 func build() -> void
godot/scripts/chain_ui.gd:85 func open(with_good: String, towns: Array) -> void
godot/scripts/chain_ui.gd:95 func refresh() -> void
godot/scripts/chain_ui.gd:126 func _c(name: String) -> Color
godot/scripts/chain_ui.gd:130 func _box(r: Rect2, kind: String) -> void
godot/scripts/chain_ui.gd:140 func _text(at: Vector2, words: String, size: int, colour: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void
godot/scripts/chain_ui.gd:144 func _width(words: String, size: int) -> float
godot/scripts/chain_ui.gd:149 func _arrow(pts: Array, ok: bool) -> void
godot/scripts/chain_ui.gd:161 func _arrow_words(mid: Vector2, label: String, amount: float, ok: bool, beside := false) -> void
godot/scripts/chain_ui.gd:175 func _maker(at: Vector2, w: float, who: String, n: int, good_name: String, made: float, ok: bool, without := false) -> Rect2
godot/scripts/chain_ui.gd:189 func _under(s: Dictionary, low: Rect2, wide: float) -> float
godot/scripts/chain_ui.gd:200 func _stop(sr: Rect2, head: String, what: String, held: float, bad: bool) -> void
godot/scripts/chain_ui.gd:209 func _paint() -> void
```

## godot/scripts/chart.gd
9.8 KB, 214 lines. X3: the unexplored sea chart. Rules only; numbers and the account in data/chart.json. Which
```
godot/scripts/chart.gd:23 static func ready() -> void
godot/scripts/chart.gd:39 static func reset(home: String) -> void
godot/scripts/chart.gd:50 static func known(isle: String) -> bool
godot/scripts/chart.gd:55 static func see(isle: String) -> bool
godot/scripts/chart.gd:64 static func charts(isle: String) -> void
godot/scripts/chart.gd:70 static func going(isle: String) -> bool
godot/scripts/chart.gd:75 static func boats_away(tid: int) -> Dictionary
godot/scripts/chart.gd:85 static func call_home(from: int, boat: String, path: PackedVector2Array, turns: bool, whose: int) -> Dictionary
godot/scripts/chart.gd:94 static func cannot(isle: String, boat: String, has: int, purse: int, dock: bool) -> String
godot/scripts/chart.gd:104 static func cannot_sail(boat: String, has: int, purse: int, dock: bool) -> String
godot/scripts/chart.gd:116 static func send(from: int, isle: String, boat: String, secs: float, a: Vector2, b: Vector2, path := PackedVector2Array()) -> Dictionary
godot/scripts/chart.gd:127 static func whole(t: Dictionary) -> float
godot/scripts/chart.gd:135 static func told_whole(t: Dictionary) -> float
godot/scripts/chart.gd:140 static func turns(t: Dictionary) -> float
godot/scripts/chart.gd:146 static func way_home(t: Dictionary) -> PackedVector2Array
godot/scripts/chart.gd:151 static func course(t: Dictionary) -> PackedVector2Array
godot/scripts/chart.gd:158 static func go(seconds: float) -> bool
godot/scripts/chart.gd:169 static func news() -> Dictionary
godot/scripts/chart.gd:182 static func legs(t: Dictionary, course: PackedVector2Array, back: bool) -> Vector2
godot/scripts/chart.gd:191 static func at(t: Dictionary, more := 0.0, course := PackedVector2Array(), waits := 0.0, ends := {}, way_in := PackedVector2Array(), ends_in := {}) -> Dictionary
```

## godot/scripts/choices.gd
9.1 KB, 223 lines. O12 (28 Dec 2026): what the player has decided about carrying in a town: where goods go, where they come from, and who may carry them. ONE table, kept in the town's book (and saved with it), and only this
```
godot/scripts/choices.gd:18 static func of(book: Dictionary) -> Dictionary
godot/scripts/choices.gd:23 static func any(book: Dictionary) -> bool
godot/scripts/choices.gd:28 static func name_at(kind: String, at: Vector2) -> String
godot/scripts/choices.gd:35 static func picked(book: Dictionary, side: String, place: String, good := "") -> Array
godot/scripts/choices.gd:41 static func pick(book: Dictionary, side: String, place: String, good: String, other: String, on := true) -> void
godot/scripts/choices.gd:52 static func only(book: Dictionary, side: String, place: String, good: String, other: String) -> void
godot/scripts/choices.gd:58 static func clear(book: Dictionary, side: String, place: String, good := "") -> void
godot/scripts/choices.gd:64 static func clear_place(book: Dictionary, side: String, place: String) -> void
godot/scripts/choices.gd:70 static func stops(book: Dictionary, place: String, other: String) -> bool
godot/scripts/choices.gd:74 static func set_stop(book: Dictionary, place: String, other: String, on: bool) -> void
godot/scripts/choices.gd:84 static func allows(book: Dictionary, good: String, from: String, to: String) -> bool
godot/scripts/choices.gd:97 static func targets(book: Dictionary, good: String, from: String, options: Array) -> Array
godot/scripts/choices.gd:106 static func sources(book: Dictionary, good: String, to: String, options: Array) -> Array
godot/scripts/choices.gd:111 static func steers(book: Dictionary, place: String) -> bool
godot/scripts/choices.gd:115 static func _name(o: Variant) -> String
godot/scripts/choices.gd:120 static func _maker(place: String) -> String
godot/scripts/choices.gd:127 static func way_key(key: String) -> String
godot/scripts/choices.gd:136 static func may(book: Dictionary, good: String, key: String) -> Dictionary
godot/scripts/choices.gd:141 static func set_may(book: Dictionary, good: String, key: String, kind: String, state: int) -> void
godot/scripts/choices.gd:151 static func clear_may(book: Dictionary, good: String, key := "") -> void
godot/scripts/choices.gd:161 static func is_last(set_: Dictionary, kind: String, can: Dictionary) -> bool
godot/scripts/choices.gd:166 static func next(set_: Dictionary, kind: String, can: Dictionary) -> Array
godot/scripts/choices.gd:178 static func gone(book: Dictionary, place: String) -> void
godot/scripts/choices.gd:183 static func tidy(book: Dictionary, stands: Callable) -> void
godot/scripts/choices.gd:205 static func _table(book: Dictionary, side: String) -> Dictionary
godot/scripts/choices.gd:210 static func _clean(book: Dictionary) -> void
```

## godot/scripts/cisterns.gd
3.0 KB, 98 lines. Plan W2 (v1.208): cisterns. Rules and words only: no drawing, no mouse. A cistern feeds the
```
godot/scripts/cisterns.gd:12 static func ready() -> void
godot/scripts/cisterns.gd:17 static func on() -> bool
godot/scripts/cisterns.gd:22 static func serves() -> int
godot/scripts/cisterns.gd:27 static func level_most() -> int
godot/scripts/cisterns.gd:33 static func reach() -> float
godot/scripts/cisterns.gd:46 static func share(asks: Array, cisterns: int) -> Dictionary
godot/scripts/cisterns.gd:79 static func capped(by: String, level: int) -> bool
godot/scripts/cisterns.gd:83 static func say(key: String, vals := {}) -> String
godot/scripts/cisterns.gd:92 static func card(n: int) -> String
```

## godot/scripts/cliff_bush.gd
5.7 KB, 115 lines. D1 (plots, checks and cliffs run): the bushes of the sea cliffs (lentisk, caper, spurge): thick green cushions that grow out of the rock
```
godot/scripts/cliff_bush.gd:9 static func shapes(C: Dictionary) -> Array
godot/scripts/cliff_bush.gd:16 static func _bush(C: Dictionary, which: int) -> ArrayMesh
godot/scripts/cliff_bush.gd:56 static func _lumps(A: Dictionary, lumps: Array, c: Color, big: float, rng: RandomNumberGenerator) -> PackedInt32Array
godot/scripts/cliff_bush.gd:77 static func _leaves(A: Dictionary, lumps: Array, leaf: Color, C: Dictionary, set_: int, rng: RandomNumberGenerator) -> PackedInt32Array
```

## godot/scripts/cliff_stone.gd
3.1 KB, 66 lines. D1 (plots, checks and cliffs run): broken pieces of the cliffs' own rock: blocks with flat faces and sharp corners, as they come off
```
godot/scripts/cliff_stone.gd:7 static func shapes(C: Dictionary) -> Array
godot/scripts/cliff_stone.gd:14 static func _block(C: Dictionary, which: int) -> ArrayMesh
```

## godot/scripts/cliffs.gd
20.3 KB, 458 lines. C2 (stone and quay run): one island's skin of rock, with fallen stones at its foot and shrubs on its ledges. Drawing only.
```
godot/scripts/cliffs.gd:18 static func on() -> bool
godot/scripts/cliffs.gd:22 static func R() -> Dictionary
godot/scripts/cliffs.gd:29 static func solid() -> bool
godot/scripts/cliffs.gd:35 static func S() -> Dictionary
godot/scripts/cliffs.gd:40 static func _file(isle: String) -> String
godot/scripts/cliffs.gd:47 static func rock_map(isle: String, n: int) -> PackedByteArray
godot/scripts/cliffs.gd:55 func build(isle: String, cover_: GroundCover, ground: ShaderMaterial) -> void
godot/scripts/cliffs.gd:87 static func _rock(isle: String) -> ShaderMaterial
godot/scripts/cliffs.gd:107 func _grow(at: PackedVector3Array, what: String, lists: Dictionary) -> void
godot/scripts/cliffs.gd:144 func _scatter(at: PackedVector3Array, what: String) -> void
godot/scripts/cliffs.gd:166 func _draw_many(lists: Dictionary, meshes: Array, C: Dictionary, m: Material) -> void
godot/scripts/cliffs.gd:186 static func _bushes() -> Array
godot/scripts/cliffs.gd:198 static func _blocks() -> Array
godot/scripts/cliffs.gd:221 func _stone() -> ShaderMaterial
godot/scripts/cliffs.gd:230 static func look(m: ShaderMaterial) -> void
godot/scripts/cliffs.gd:243 static func look_solid(m: ShaderMaterial, isle: String) -> void
godot/scripts/cliffs.gd:273 static func daylight(day: float, low: float) -> void
godot/scripts/cliffs.gd:285 static func fill_other(v: float) -> void
godot/scripts/cliffs.gd:291 static func _light(m: ShaderMaterial) -> void
godot/scripts/cliffs.gd:306 static func keep_clear(services: Array) -> void
godot/scripts/cliffs.gd:346 static func _in_works(p: Vector2, far: float, low: bool) -> bool
godot/scripts/cliffs.gd:361 func follow(ground: ShaderMaterial, pace = null) -> bool
godot/scripts/cliffs.gd:425 func _squares(all: Array, mesh: Mesh) -> PackedInt32Array
godot/scripts/cliffs.gd:450 func _wet(all: Array) -> PackedByteArray
```

## godot/scripts/cloud_shadows.gd
4.2 KB, 99 lines. V5 (26 Dec 2026): large soft shadows of clouds that drift over land, houses, trees and sea with the one wind (wind.gd). One sheet over the finished
```
godot/scripts/cloud_shadows.gd:12 static func cfg() -> Dictionary
godot/scripts/cloud_shadows.gd:18 static func light(sun_up: float) -> float
godot/scripts/cloud_shadows.gd:23 static func drift(which: String, clock: float) -> Vector2
godot/scripts/cloud_shadows.gd:28 static func turn(which: String) -> Transform2D
godot/scripts/cloud_shadows.gd:34 static func edge(clock: float) -> Vector2
godot/scripts/cloud_shadows.gd:41 static func dark(much: float) -> float
godot/scripts/cloud_shadows.gd:45 func _init() -> void
godot/scripts/cloud_shadows.gd:65 func again() -> void
godot/scripts/cloud_shadows.gd:75 func hour(sun_up: float) -> void
godot/scripts/cloud_shadows.gd:81 func _show() -> void
godot/scripts/cloud_shadows.gd:88 func _process(_delta: float) -> void
```

## godot/scripts/coin.gd
12.2 KB, 274 lines. Coin and goals for the first playable (v1.60). Rules only: this file draws nothing and
```
godot/scripts/coin.gd:36 static func ready() -> void
godot/scripts/coin.gd:43 static func reset() -> void
godot/scripts/coin.gd:52 static func goals_of(tid := -1) -> Array
godot/scripts/coin.gd:57 static func cost(kind: String) -> int
godot/scripts/coin.gd:63 static func cost_stone(kind: String) -> int
godot/scripts/coin.gd:69 static func cost_lime(kind: String) -> int
godot/scripts/coin.gd:75 static func price(kind: String) -> String
godot/scripts/coin.gd:93 static func cannot_afford(kind: String, tid := -1) -> String
godot/scripts/coin.gd:111 static func pay(kind: String, tid := -1) -> bool
godot/scripts/coin.gd:132 static func upkeep(kinds: Array) -> int
godot/scripts/coin.gd:141 static func upkeep_text(kind: String) -> String
godot/scripts/coin.gd:150 static func upkeep_town(n: int) -> int
godot/scripts/coin.gd:159 static func hour(phase: float) -> float
godot/scripts/coin.gd:169 static func refund(kind: String, tid := -1) -> int
godot/scripts/coin.gd:178 static func of_family(fam: Dictionary) -> int
godot/scripts/coin.gd:188 static func rent(fams: Array) -> int
godot/scripts/coin.gd:198 static func rent_day(fams: Array, tid := -1) -> int
godot/scripts/coin.gd:212 static func goal_state(g: Dictionary, fams: Array) -> Dictionary
godot/scripts/coin.gd:241 static func check_goals(fams: Array, tid := -1) -> Array
godot/scripts/coin.gd:255 static func panel(fams: Array, speed_factor := 1.0) -> String
```

## godot/scripts/comes_in.gd
15.7 KB, 363 lines. N35 (28 Dec 2026): a boat comes in to its place like a boat: it loses its way over the last metres, begins a wide bend early, its stern slides outwards in it, it goes
```
godot/scripts/comes_in.gd:16 static func ready() -> void
godot/scripts/comes_in.gd:22 static func reset() -> void
godot/scripts/comes_in.gd:31 static func on() -> bool
godot/scripts/comes_in.gd:40 static func pace(secs: float, metres: float, gather: float, kind: String) -> Vector2
godot/scripts/comes_in.gd:61 static func gone(t: float, gather: float, secs: float, metres: float, kind := "gozzo") -> float
godot/scripts/comes_in.gd:89 static func when(w: Dictionary, ph: float, from: float, to: float, day_s: float, gather: float, metres: float, kind := "gozzo", tossed := false) -> float
godot/scripts/comes_in.gd:98 static func behind(w: Dictionary, t: float, gather: float, secs: float, metres: float, kind := "gozzo") -> float
godot/scripts/comes_in.gd:105 static func old_share(w: Dictionary, u: float, metres: float) -> float
godot/scripts/comes_in.gd:113 static func costs(metres: float, speed: float, kind := "gozzo") -> float
godot/scripts/comes_in.gd:125 static func bend(course: PackedVector2Array, yaw: float, kind: String, hard: Array, deep: Callable, sides := false) -> Dictionary
godot/scripts/comes_in.gd:168 static func _sharp(c: Array) -> float
godot/scripts/comes_in.gd:183 static func _may(c: Array, size: Vector2, hard: Array, deep: Callable, keeps: float) -> bool
godot/scripts/comes_in.gd:212 static func _laid(c: Array, from: float, yaw: float, size: Vector2) -> Dictionary
godot/scripts/comes_in.gd:256 static func _clear(w: Dictionary, size: Vector2, hard: Array, deep: Callable, keeps: float) -> bool
godot/scripts/comes_in.gd:292 static func pose(w: Dictionary, left: float, before: float) -> Dictionary
godot/scripts/comes_in.gd:301 static func turns(w: Dictionary, left: float) -> float
godot/scripts/comes_in.gd:311 static func rock(since: float, fast: float) -> Vector2
godot/scripts/comes_in.gd:323 static func into(f: PlotField, course: PackedVector2Array, sp: Dictionary, kind: String, own: Array) -> Dictionary
```

## godot/scripts/coming.gd
5.2 KB, 143 lines. COMING1 (30 Dec 2026): what is about to happen in the town that is shown, and in how many sunrises. Rules only, no drawing (coming_row.gd), and nothing is
```
godot/scripts/coming.gd:11 static func ready() -> void
godot/scripts/coming.gd:19 static func list(f, tid: int) -> Array
godot/scripts/coming.gd:45 static func first(all: Array) -> Array
godot/scripts/coming.gd:54 static func ship_in(post_days: int, phase: float) -> int
godot/scripts/coming.gd:62 static func feast_in(today: int, clock: float) -> int
godot/scripts/coming.gd:72 static func tuna_in(today: int) -> int
godot/scripts/coming.gd:82 static func next_home() -> Dictionary
godot/scripts/coming.gd:90 static func home_in(t: Dictionary, clock: float) -> int
godot/scripts/coming.gd:95 static func year() -> int
godot/scripts/coming.gd:101 static func tartanas(f, tid: int) -> int
godot/scripts/coming.gd:110 static func place(f, tid: int, e: Dictionary) -> Vector2
godot/scripts/coming.gd:130 static func _site(f, tid: int, kind: String) -> Vector2
godot/scripts/coming.gd:138 static func words(e: Dictionary) -> String
```

## godot/scripts/coming_row.gd
5.7 KB, 158 lines. COMING1 (30 Dec 2026): the small row of pictures left of the clock: what is coming, each with the sunrises still to go over a rising sun; today's has a frame
```
godot/scripts/coming_row.gd:13 static func add(row: Control, ui_: GameUI) -> ComingRow
godot/scripts/coming_row.gd:38 func tell() -> void
godot/scripts/coming_row.gd:51 func _fits(all: Array) -> int
godot/scripts/coming_row.gd:70 func _go(b: Item) -> void
godot/scripts/coming_row.gd:81 func _init() -> void
godot/scripts/coming_row.gd:89 static func _num(n: int) -> float
godot/scripts/coming_row.gd:92 static func wide(e: Dictionary) -> float
godot/scripts/coming_row.gd:98 func set_to(e: Dictionary) -> void
godot/scripts/coming_row.gd:109 func _draw() -> void
godot/scripts/coming_row.gd:135 func _sun(c: Vector2) -> void
godot/scripts/coming_row.gd:146 func _moon(c: Vector2, rad: float) -> void
```

## godot/scripts/cottages.gd
14.6 KB, 371 lines. Country cottages round a cistern (v1.217, Adam): stand-alone houses that are not fitted to a lane's plots.
```
godot/scripts/cottages.gd:17 static func ready() -> void
godot/scripts/cottages.gd:22 static func on() -> bool
godot/scripts/cottages.gd:27 static func reset() -> void
godot/scripts/cottages.gd:33 static func to_save() -> Dictionary
godot/scripts/cottages.gd:37 static func from_save(d: Dictionary) -> void
godot/scripts/cottages.gd:42 static func say(key: String, vals := {}) -> String
godot/scripts/cottages.gd:50 static func is_one(h: Dictionary) -> bool
godot/scripts/cottages.gd:55 static func is_id(id: String) -> bool
godot/scripts/cottages.gd:60 static func capped(id: String, level: int) -> bool
godot/scripts/cottages.gd:65 static func spot(at: Vector2, yaw: float, x: float, z: float) -> Vector2
godot/scripts/cottages.gd:70 static func rect(at: Vector2, yaw: float, r: Array, more := 0.0) -> Array
godot/scripts/cottages.gd:79 static func ground(at: Vector2, yaw: float, r: Array, height: Callable) -> Array
godot/scripts/cottages.gd:92 static func level(lo: float, hi: float) -> float
godot/scripts/cottages.gd:101 static func _squares(pts: PackedVector2Array) -> Dictionary
godot/scripts/cottages.gd:109 static func _near(p: Vector2, pts: PackedVector2Array, squares: Dictionary, most: float) -> Array
godot/scripts/cottages.gd:131 static func plan(at: Vector2, room: int, lanes: PackedVector2Array, half_w: float, height: Callable, keep: Array, water: Callable) -> Array
godot/scripts/cottages.gd:136 static func plan_ahead(at: Vector2, room: int, lanes: PackedVector2Array, half_w: float, height: Callable, keep: Array, water: Callable, breathe: Callable)
godot/scripts/cottages.gd:245 static func _cheapest(list: Array) -> int
godot/scripts/cottages.gd:254 static func _box(poly: Array) -> Rect2
godot/scripts/cottages.gd:262 static func _measure(c: Array, ways: Dictionary, names: Array, half_w: float, height: Callable, lanes: PackedVector2Array, squares: Dictionary) -> bool
godot/scripts/cottages.gd:303 static func room_at(p: Vector2, lanes: PackedVector2Array, squares: Dictionary, half_w: float, height: Callable, keep: Array) -> Dictionary
godot/scripts/cottages.gd:325 static func yaw_of(c: Dictionary) -> float
godot/scripts/cottages.gd:330 static func yard_of(c: Dictionary) -> Array
godot/scripts/cottages.gd:334 static func _on_lane(poly: Array, lanes: PackedVector2Array, squares: Dictionary) -> bool
godot/scripts/cottages.gd:347 static func door_of(c: Dictionary) -> Vector2
godot/scripts/cottages.gd:353 static func plot(c: Dictionary, tints: int, trims: int, shutters: int) -> Dictionary
```

## godot/scripts/cut_face.gd
11.7 KB, 281 lines. KA3 (27 Dec 2026): the hill is not drawn where lanes, pavings, steps and the banks beside them lie lower than it (PlotField.cut). Where a floor stops short of the edge of such a cut one
```
godot/scripts/cut_face.gd:25 func _init() -> void
godot/scripts/cut_face.gd:29 func begin() -> void
godot/scripts/cut_face.gd:33 func has(key: int) -> bool
godot/scripts/cut_face.gd:40 func say(key: int, cells: PackedInt32Array, ys, wide: int) -> void
godot/scripts/cut_face.gd:57 func forget() -> void
godot/scripts/cut_face.gd:67 func make(map: PackedByteArray, wide: int, land: Callable, ground: int, pace, me: int) -> bool
godot/scripts/cut_face.gd:126 func put(mat: Material) -> void
godot/scripts/cut_face.gd:147 func _piece(t: Vector2i, cells: PackedInt32Array, low: Dictionary, map: PackedByteArray, wide: int, land: Callable, pace, me: int)
godot/scripts/cut_face.gd:237 static func _spot(q: Vector2) -> Vector2
godot/scripts/cut_face.gd:241 func _land(corner: Dictionary, s: Vector2, mr: Rect2, size: float, land: Callable) -> Array
godot/scripts/cut_face.gd:249 func _face(T: Array, corner: Dictionary, a: Vector2, b: Vector2, out: Vector2, y: float, mr: Rect2, size: float, land: Callable) -> void
godot/scripts/cut_face.gd:266 func _bed(T: Array, s: Vector2, y: float, mr: Rect2, size: float) -> void
godot/scripts/cut_face.gd:274 static func _quad(T: Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void
```

## godot/scripts/day_length.gd
4.9 KB, 126 lines. WINTER1 (31 Dec 2026): dark earlier in winter, later in summer. Rules only: nothing here draws. Numbers: data/day_length.json.
```
godot/scripts/day_length.gd:17 static func ready() -> void
godot/scripts/day_length.gd:30 static func next_mode() -> void
godot/scripts/day_length.gd:36 static func evening(day := -1) -> float
godot/scripts/day_length.gd:59 static func _of(names: Array, n: int, u: float) -> float
godot/scripts/day_length.gd:68 static func light(hour: float, day := -1) -> float
godot/scripts/day_length.gd:78 static func clock(light_hour: float, day := -1) -> float
godot/scripts/day_length.gd:88 static func window(hour: float, day := -1) -> float
godot/scripts/day_length.gd:105 static func _from_six(hour: float) -> float
godot/scripts/day_length.gd:110 static func dark_from(day := -1) -> float
godot/scripts/day_length.gd:119 static func sunset_words(day := -1) -> String
godot/scripts/day_length.gd:124 static func button_words() -> String
```

## godot/scripts/decor.gd
5.7 KB, 179 lines. DECO1 (30 Dec 2026, Adam: "Decorations button ... lots of decorations around town"): the decorations the player put round the town, as a list, and what is saved of them. Rules only.
```
godot/scripts/decor.gd:16 static func ready() -> void
godot/scripts/decor.gd:21 static func words(k: String) -> String
godot/scripts/decor.gd:26 static func kind(k: String) -> Dictionary
godot/scripts/decor.gd:31 static func how(m: Dictionary) -> String
godot/scripts/decor.gd:35 static func reset() -> void
godot/scripts/decor.gd:41 static func add(m: Dictionary) -> Dictionary
godot/scripts/decor.gd:50 static func drop(m: Dictionary) -> void
godot/scripts/decor.gd:58 static func by_id(id: int) -> Dictionary
godot/scripts/decor.gd:66 static func tied(id: int) -> Array
godot/scripts/decor.gd:73 static func curve(a: Vector3, b: Vector3, pieces := 0) -> PackedVector3Array
godot/scripts/decor.gd:86 static func along(a: Vector3, b: Vector3, every: float) -> Array
godot/scripts/decor.gd:107 static func hung(a: Vector3, b: Vector3, K: Dictionary, id: int) -> Array
godot/scripts/decor.gd:147 static func to_save() -> Array
godot/scripts/decor.gd:151 static func out_of(m: Dictionary) -> Dictionary
godot/scripts/decor.gd:158 static func _num(v: Variant) -> Variant
godot/scripts/decor.gd:166 static func from_save(list) -> void
godot/scripts/decor.gd:174 static func _into(o: Dictionary) -> Dictionary
```

## godot/scripts/decor_bar.gd
3.0 KB, 81 lines. DECO1 (30 Dec 2026): the pictures of the Decorations tab in the Build menu. The tool: scripts/decor_tool.gd. Numbers and words: data/decorations.json.
```
godot/scripts/decor_bar.gd:8 static func tab(ui: GameUI) -> void
godot/scripts/decor_bar.gd:20 static func picture(b: Button, which: String, wide: int) -> void
godot/scripts/decor_bar.gd:30 static func cards(ui: GameUI) -> void
godot/scripts/decor_bar.gd:70 static func _row(rows: VBoxContainer) -> HBoxContainer
godot/scripts/decor_bar.gd:78 static func _space(ui: GameUI, row: HBoxContainer) -> void
```

## godot/scripts/decor_tool.gd
38.9 KB, 1092 lines. DECO1 (30 Dec 2026): the Decorations tab of the Build menu: where a decoration may go, putting it there, turning it, taking it away, Ctrl+Z, and what becomes of it when the house, the lane
```
godot/scripts/decor_tool.gd:25 func _init(field: PlotField) -> void
godot/scripts/decor_tool.gd:32 func on() -> bool
godot/scripts/decor_tool.gd:37 func picked(t: String) -> void
godot/scripts/decor_tool.gd:52 func pick(k: String) -> void
godot/scripts/decor_tool.gd:60 func bin_now() -> void
godot/scripts/decor_tool.gd:66 func _again() -> void
godot/scripts/decor_tool.gd:72 func ui_key() -> String
godot/scripts/decor_tool.gd:76 func hint() -> String
godot/scripts/decor_tool.gd:85 func around(p: Vector2) -> Dictionary
godot/scripts/decor_tool.gd:126 func _all_there() -> void
godot/scripts/decor_tool.gd:193 func stand_why(p: Vector2, K: Dictionary, but := {}, hard := false) -> String
godot/scripts/decor_tool.gd:241 func _sure_not(p: Vector2, K: Dictionary, but: Dictionary, hard: bool) -> bool
godot/scripts/decor_tool.gd:285 static func rounds(p: Vector2, K: Dictionary, yaw: float) -> Array
godot/scripts/decor_tool.gd:293 static func _round_of(K: Dictionary) -> Dictionary
godot/scripts/decor_tool.gd:300 static func _looking(K: Dictionary, yaw: float) -> Dictionary
godot/scripts/decor_tool.gd:309 static func feet_of(m: Dictionary) -> Array
godot/scripts/decor_tool.gd:318 func free_near(p: Vector2, K: Dictionary, far: float, but := {}, hard := false) -> Vector2
godot/scripts/decor_tool.gd:340 func _facing(p: Vector2) -> float
godot/scripts/decor_tool.gd:358 static func _shapes(node: Node3D) -> Array
godot/scripts/decor_tool.gd:373 func hit(from: Vector3, dir: Vector3, far := 700.0, only: Array = [], narrowed := false) -> Dictionary
godot/scripts/decor_tool.gd:403 func _bits(nodes: Array, at := Vector3.INF, r := 0.0) -> Array
godot/scripts/decor_tool.gd:415 func _candidates(from: Vector3, dir: Vector3, far: float) -> Array
godot/scripts/decor_tool.gd:431 func flat(p: Vector3, o: Vector2, half: Array, bits := []) -> bool
godot/scripts/decor_tool.gd:447 func inside(at: Vector3) -> bool
godot/scripts/decor_tool.gd:458 func _wall_meant(near: float) -> Dictionary
godot/scripts/decor_tool.gd:473 func _front(p: Vector2, near: float, of: Node3D = null) -> Dictionary
godot/scripts/decor_tool.gd:497 func wall_spot(w: Dictionary, half: Array, high: float, least: float, seek: Array, apart := 0.0, but := {}) -> Dictionary
godot/scripts/decor_tool.gd:543 func lean_spot(w: Dictionary, K: Dictionary, far: float, but := {}) -> Dictionary
godot/scripts/decor_tool.gd:568 func _wall_behind(m: Dictionary, K: Dictionary) -> Dictionary
godot/scripts/decor_tool.gd:577 func make() -> Dictionary
godot/scripts/decor_tool.gd:635 func end_here() -> Dictionary
godot/scripts/decor_tool.gd:669 static func _pole() -> Dictionary
godot/scripts/decor_tool.gd:673 func _to_post(m: Dictionary) -> Dictionary
godot/scripts/decor_tool.gd:678 func line_fit(m: Dictionary) -> String
godot/scripts/decor_tool.gd:708 func _hangs(m: Dictionary) -> String
godot/scripts/decor_tool.gd:749 func preview() -> void
godot/scripts/decor_tool.gd:771 func click() -> void
godot/scripts/decor_tool.gd:797 func put(m: Dictionary) -> Dictionary
godot/scripts/decor_tool.gd:806 func remove(m: Dictionary) -> void
godot/scripts/decor_tool.gd:816 func take_back() -> bool
godot/scripts/decor_tool.gd:834 func turned(by: int) -> bool
godot/scripts/decor_tool.gd:847 func turns() -> bool
godot/scripts/decor_tool.gd:855 func closes() -> bool
godot/scripts/decor_tool.gd:865 func delete_click() -> bool
godot/scripts/decor_tool.gd:873 static func _where(m: Dictionary) -> Vector2
godot/scripts/decor_tool.gd:878 func under() -> Dictionary
godot/scripts/decor_tool.gd:912 func _say(t: String) -> void
godot/scripts/decor_tool.gd:926 func after() -> void
godot/scripts/decor_tool.gd:964 static func _mark(s: Dictionary) -> Array
godot/scripts/decor_tool.gd:968 static func _box(m: Dictionary) -> Rect2
godot/scripts/decor_tool.gd:973 func look_again(ms := 0.0) -> void
godot/scripts/decor_tool.gd:998 func stays(m: Dictionary) -> bool
godot/scripts/decor_tool.gd:1023 func _stand_again(m: Dictionary, what: String, K: Dictionary) -> bool
godot/scripts/decor_tool.gd:1045 func _hang_again(e: Dictionary, half: Array, high: float, least: float, seek: Array, but := {}) -> bool
godot/scripts/decor_tool.gd:1066 func _waits(e: Dictionary) -> bool
godot/scripts/decor_tool.gd:1075 func forget() -> void
```

## godot/scripts/decor_view.gd
30.8 KB, 807 lines. DECO1 (30 Dec 2026): the decorations as they are seen (scripts/decor.gd says which there are, scripts/decor_tool.gd where they may go). Drawing only.
```
godot/scripts/decor_view.gd:22 func _init(field: PlotField) -> void
godot/scripts/decor_view.gd:31 static func mat(which: String) -> Material
godot/scripts/decor_view.gd:82 static func burn(how: float) -> void
godot/scripts/decor_view.gd:89 static func dyes() -> PackedVector3Array
godot/scripts/decor_view.gd:103 static func dye_of(kind: String) -> int
godot/scripts/decor_view.gd:114 static func own(which: String) -> Mesh
godot/scripts/decor_view.gd:126 static func parts(k: String) -> Array
godot/scripts/decor_view.gd:157 static func _block(st: SurfaceTool, at: Vector3, size: Vector3, c: Color) -> void
godot/scripts/decor_view.gd:174 static func linen(which: String) -> Mesh
godot/scripts/decor_view.gd:240 static func small(which: String) -> Mesh
godot/scripts/decor_view.gd:279 func get_ready() -> void
godot/scripts/decor_view.gd:285 func _fetch_one() -> void
godot/scripts/decor_view.gd:303 func place(m: Dictionary) -> Transform3D
godot/scripts/decor_view.gd:315 func slope(p: Vector2) -> float
godot/scripts/decor_view.gd:320 func _gather(m: Dictionary, G: Dictionary, ropes: Array, flames: Array, glows: Array) -> void
godot/scripts/decor_view.gd:389 static func rope_colour(K: Dictionary) -> Color
godot/scripts/decor_view.gd:397 func tie(e: Dictionary, other: Dictionary) -> Vector3
godot/scripts/decor_view.gd:405 static func _chance(of: Variant) -> float
godot/scripts/decor_view.gd:414 func _one(m: Dictionary) -> Array
godot/scripts/decor_view.gd:432 func again(m: Dictionary) -> void
godot/scripts/decor_view.gd:438 func draw(afresh := false) -> void
godot/scripts/decor_view.gd:483 static func _into(G: Dictionary, what: String, mid: Vector3, q: Variant) -> void
godot/scripts/decor_view.gd:491 func _one_mesh(what: String, list: Array) -> Array
godot/scripts/decor_view.gd:504 func _many(key: String, list: Array, under: Node3D = self) -> Array
godot/scripts/decor_view.gd:571 static func rope_mesh(ropes: Array) -> ArrayMesh
godot/scripts/decor_view.gd:593 static func _tube(A: Array, pts: PackedVector3Array, w: float, n: int, c: Color) -> void
godot/scripts/decor_view.gd:620 static func _pool_key(q: Array) -> String
godot/scripts/decor_view.gd:625 func _pool(q: Array) -> PackedVector3Array
godot/scripts/decor_view.gd:639 func _pool_mesh(list: Array) -> ArrayMesh
godot/scripts/decor_view.gd:679 func _now() -> float
godot/scripts/decor_view.gd:683 func _process(delta: float) -> void
godot/scripts/decor_view.gd:706 func _real_lights(lit: float) -> void
godot/scripts/decor_view.gd:760 func show_ghost(m: Dictionary, ok: bool) -> void
godot/scripts/decor_view.gd:783 static func red() -> Material
godot/scripts/decor_view.gd:793 func forget() -> void
```

## godot/scripts/deliver_view.gd
28.4 KB, 766 lines. O12 (28 Dec 2026, Adam): "Deliver to" on the map. A click on the button of a house's card opens it: the map loses most of its colour, only the places this house's goods can go to keep theirs, each with
```
godot/scripts/deliver_view.gd:42 static func ready() -> void
godot/scripts/deliver_view.gd:47 static func W(key: String) -> String
godot/scripts/deliver_view.gd:52 static func col(name: String) -> Color
godot/scripts/deliver_view.gd:59 static func pace_col(pace: String) -> Color
godot/scripts/deliver_view.gd:65 static func panel() -> Color
godot/scripts/deliver_view.gd:69 func _init(field_ = null) -> void
godot/scripts/deliver_view.gd:75 func is_open() -> bool
godot/scripts/deliver_view.gd:80 func only_now() -> String
godot/scripts/deliver_view.gd:88 func open(h: Dictionary) -> void
godot/scripts/deliver_view.gd:116 func open_job(J: Dictionary) -> void
godot/scripts/deliver_view.gd:154 func finish() -> void
godot/scripts/deliver_view.gd:162 func _words() -> void
godot/scripts/deliver_view.gd:168 func _make_items(h: Dictionary) -> void
godot/scripts/deliver_view.gd:187 static func _pace(p: String) -> String
godot/scripts/deliver_view.gd:191 func _make_nodes() -> void
godot/scripts/deliver_view.gd:228 func _make_mask(h: Dictionary) -> void
godot/scripts/deliver_view.gd:300 func _shape(root: Node3D, code: Array) -> void
godot/scripts/deliver_view.gd:343 static func drags(field_, e: InputEvent) -> bool
godot/scripts/deliver_view.gd:351 func put_away(back := false) -> bool
godot/scripts/deliver_view.gd:374 func leave() -> bool
godot/scripts/deliver_view.gd:389 func forget() -> void
godot/scripts/deliver_view.gd:398 func choose(id: String) -> void
godot/scripts/deliver_view.gd:425 func _item(id: String) -> Dictionary
godot/scripts/deliver_view.gd:432 func _house()
godot/scripts/deliver_view.gd:442 func takes(e: InputEvent) -> bool
godot/scripts/deliver_view.gd:468 func at_mouse(pos: Vector2) -> String
godot/scripts/deliver_view.gd:483 func _point(id: String) -> void
godot/scripts/deliver_view.gd:496 func _process(delta: float) -> void
godot/scripts/deliver_view.gd:540 func _place(cam: Camera3D, see: Vector2) -> void
godot/scripts/deliver_view.gd:576 func _still(on: Array, see: Vector2) -> bool
godot/scripts/deliver_view.gd:587 func _lay() -> void
godot/scripts/deliver_view.gd:599 func way_of(it: Dictionary) -> PackedVector3Array
godot/scripts/deliver_view.gd:611 static func chevrons(ci: CanvasItem, at: Vector2, pace: String, c: Color, big := 12.0) -> void
godot/scripts/deliver_view.gd:620 static func leader(ci: CanvasItem, from: Vector2, to: Vector2, c: Color, wide: float, r: float) -> void
godot/scripts/deliver_view.gd:630 func _draw() -> void
godot/scripts/deliver_view.gd:665 static func box(fill: Color, corner: int, rim := Color.TRANSPARENT, wide := 0.0, grow := 0.0) -> StyleBoxFlat
godot/scripts/deliver_view.gd:680 func _ready() -> void
godot/scripts/deliver_view.gd:691 func _gui_input(e: InputEvent) -> void
godot/scripts/deliver_view.gd:706 func _draw() -> void
godot/scripts/deliver_view.gd:744 static func _fit(t: Texture2D, r: Rect2) -> Rect2
godot/scripts/deliver_view.gd:752 static func faint(key: String, t: Texture2D) -> Texture2D
```

## godot/scripts/depth_shade.gd
5.9 KB, 156 lines. H2: the water round a town shaded by how deep it is, while the Pier tool is in hand (harbour.json berths.shade): where only a gozzo can lie, where a tartana can, where any boat can.
```
godot/scripts/depth_shade.gd:13 static func Z() -> Dictionary
godot/scripts/depth_shade.gd:17 static func _nn() -> int
godot/scripts/depth_shade.gd:21 static func _key(mid: Vector2) -> String
godot/scripts/depth_shade.gd:26 func there(mid: Vector2, wait := false) -> bool
godot/scripts/depth_shade.gd:46 func settle() -> void
godot/scripts/depth_shade.gd:53 static func _colours() -> Array
godot/scripts/depth_shade.gd:57 static func _band(B: Dictionary, deep: float) -> int
godot/scripts/depth_shade.gd:61 static func _spot(B: Dictionary, i: int, j: int) -> Vector2
godot/scripts/depth_shade.gd:66 static func _work_out(B: Dictionary) -> void
godot/scripts/depth_shade.gd:83 static func _lay(B: Dictionary, bands: PackedByteArray) -> void
godot/scripts/depth_shade.gd:107 func _look_fixed() -> void
godot/scripts/depth_shade.gd:131 func mesh() -> ArrayMesh
godot/scripts/depth_shade.gd:155 func forget() -> void
```

## godot/scripts/door_lamps.gd
2.0 KB, 51 lines. U3 (25 Dec 2026): the lamp beside a house's door lights the ground at night. Drawing only. Numbers: data/door_lamps.json.
```
godot/scripts/door_lamps.gd:13 static func ready() -> void
godot/scripts/door_lamps.gd:20 static func hang(wall: Node3D, at: Vector3) -> void
godot/scripts/door_lamps.gd:39 static func _shine(l: OmniLight3D) -> void
godot/scripts/door_lamps.gd:45 static func light(tree: SceneTree, how: float, afresh := false) -> void
```

## godot/scripts/door_steps.gd
23.9 KB, 524 lines. X1 and X2 (25 Dec 2026): how somebody gets from the lane up to a house door. The sums only; scripts/door_steps_view.gd draws
```
godot/scripts/door_steps.gd:20 static func ready() -> void
godot/scripts/door_steps.gd:26 static func on() -> bool
godot/scripts/door_steps.gd:31 static func kind_of(seed: int, drop: float, upf := 0, rails := true, lows := true) -> String
godot/scripts/door_steps.gd:47 static func picked(seed: int) -> float
godot/scripts/door_steps.gd:53 static func T() -> Dictionary
godot/scripts/door_steps.gd:59 static func _from() -> float
godot/scripts/door_steps.gd:67 static func rows(drop: float, n := 0, way := -1, half := 0.0) -> Array
godot/scripts/door_steps.gd:85 static func flight(D: Dictionary, sgn: float, landing: float, riser: float, pave: Callable) -> Dictionary
godot/scripts/door_steps.gd:103 static func deep_of(D: Dictionary, S: Dictionary, lane: Callable) -> float
godot/scripts/door_steps.gd:124 static func box(c: Vector2, d: Vector2, hx: float, hz: float, y0: float, y1: float, what := "") -> Dictionary
godot/scripts/door_steps.gd:129 static func into(a: Dictionary, b: Dictionary) -> float
godot/scripts/door_steps.gd:146 static func blocks(D: Dictionary, S: Dictionary) -> Array
godot/scripts/door_steps.gd:168 static func within(D: Dictionary, things: Array, along: float, out: float) -> Array
godot/scripts/door_steps.gd:185 static func trouble(D: Dictionary, S: Dictionary, things: Array, lane: Callable, enough := INF) -> float
godot/scripts/door_steps.gd:209 static func lane_in(b: Dictionary, out: Vector2, lane: Callable) -> float
godot/scripts/door_steps.gd:232 static func fit(D: Dictionary, kind: String, things: Array, pave: Callable, lane: Callable) -> Dictionary
godot/scripts/door_steps.gd:268 static func _fit_low(D: Dictionary, things: Array, pave: Callable, lane: Callable) -> Dictionary
godot/scripts/door_steps.gd:288 static func foot(D: Dictionary, list: Array, pave: Callable) -> float
godot/scripts/door_steps.gd:304 static func reset() -> void
godot/scripts/door_steps.gd:309 static func stood(D: Dictionary, pave: Callable, lane: Callable) -> PackedFloat32Array
godot/scripts/door_steps.gd:321 static func again(id: String, D: Dictionary, now: PackedFloat32Array, pave: Callable, lane: Callable) -> Dictionary
godot/scripts/door_steps.gd:346 static func keep(id: String, D: Dictionary, now: PackedFloat32Array, S: Dictionary) -> void
godot/scripts/door_steps.gd:355 static func height(D: Dictionary, S: Dictionary, p: Vector2) -> float
godot/scripts/door_steps.gd:373 static func way(D: Dictionary, S: Dictionary) -> PackedVector2Array
godot/scripts/door_steps.gd:389 static func from_door(steps: PackedVector2Array, path: PackedVector2Array, cum: PackedFloat32Array) -> Dictionary
godot/scripts/door_steps.gd:429 static func bend(path: PackedVector2Array, cum: PackedFloat32Array, ways: Dictionary, a := Vector2.INF, b := Vector2.INF) -> Dictionary
godot/scripts/door_steps.gd:458 static func footprint(D: Dictionary, S: Dictionary) -> Dictionary
godot/scripts/door_steps.gd:471 static func _on_print(F: Dictionary, p: Vector2, r: float) -> bool
godot/scripts/door_steps.gd:480 static func past(path: PackedVector2Array, cum: PackedFloat32Array, prints: Callable, half: float, free: Callable) -> Dictionary
```

## godot/scripts/door_steps_view.gd
34.5 KB, 779 lines. X1 and X2 (25 Dec 2026): draws the ways up to house doors that scripts/door_steps.gd works out: thresholds, the plain flights of kit pieces,
```
godot/scripts/door_steps_view.gd:25 func doors() -> Array
godot/scripts/door_steps_view.gd:58 static func half_of(bay: Dictionary) -> float
godot/scripts/door_steps_view.gd:65 func things(near: Array) -> Dictionary
godot/scripts/door_steps_view.gd:95 func _of_house(h: Dictionary, node: Node, R: Dictionary, gh: float, pipe: Mesh) -> Array
godot/scripts/door_steps_view.gd:121 static func about(grid: Dictionary, at: Vector2) -> Array
godot/scripts/door_steps_view.gd:131 func lane_away(p: Vector2) -> float
godot/scripts/door_steps_view.gd:145 func _pid(h: Dictionary) -> String
godot/scripts/door_steps_view.gd:153 func _walled_up(D: Dictionary) -> bool
godot/scripts/door_steps_view.gd:163 func plan() -> Array
godot/scripts/door_steps_view.gd:249 func _put_down(D: Dictionary, S: Dictionary) -> void
godot/scripts/door_steps_view.gd:256 func steps_beside(D: Dictionary) -> bool
godot/scripts/door_steps_view.gd:264 func _fit(D: Dictionary) -> Dictionary
godot/scripts/door_steps_view.gd:291 func forget() -> void
godot/scripts/door_steps_view.gd:301 func clear() -> void
godot/scripts/door_steps_view.gd:312 func draw(field, parent: Node3D) -> void
godot/scripts/door_steps_view.gd:413 func _cellars() -> void
godot/scripts/door_steps_view.gd:427 func _cellars_back(field) -> void
godot/scripts/door_steps_view.gd:432 func _batch(parent: Node3D, called: String, mesh: Mesh, places: Array, colours: Array, own: Array, mat: Material) -> void
godot/scripts/door_steps_view.gd:456 func _tint(stone: String) -> Color
godot/scripts/door_steps_view.gd:468 func _slab(slabs: Array, rng: RandomNumberGenerator, at: Vector3, along: Vector3, out: Vector3, size: Vector3, tint: Color) -> void
godot/scripts/door_steps_view.gd:480 func _row(slabs: Array, rng: RandomNumberGenerator, a: Vector2, b: Vector2, y: float, out: Vector2, tint: Color, depth: float, tall: float, lens: Array) -> void
godot/scripts/door_steps_view.gd:496 func _low(slabs: Array, rng: RandomNumberGenerator, D: Dictionary, S: Dictionary, tint: Color) -> void
godot/scripts/door_steps_view.gd:514 func _stairs(slabs: Array, side: Array, own: Color, rng: RandomNumberGenerator, D: Dictionary, S: Dictionary, tint: Color) -> void
godot/scripts/door_steps_view.gd:543 func _rail(bars: Array, D: Dictionary, S: Dictionary) -> void
godot/scripts/door_steps_view.gd:590 func _pots(parent: Node3D, D: Dictionary, S: Dictionary) -> void
godot/scripts/door_steps_view.gd:613 func height(p: Vector2) -> float
godot/scripts/door_steps_view.gd:629 func on_steps(p: Vector2, r: float) -> bool
godot/scripts/door_steps_view.gd:639 func outlines() -> Array
godot/scripts/door_steps_view.gd:650 func _lay_prints() -> void
godot/scripts/door_steps_view.gd:665 func walked(path: PackedVector2Array, cum: PackedFloat32Array, half: float, foot: bool) -> Dictionary
godot/scripts/door_steps_view.gd:681 func round_them(path: PackedVector2Array, cum: PackedFloat32Array, half: float, own := []) -> Dictionary
godot/scripts/door_steps_view.gd:695 func _room_at(p: Vector2, r: float) -> bool
godot/scripts/door_steps_view.gd:720 static func side_mesh() -> ArrayMesh
godot/scripts/door_steps_view.gd:727 static func bar_mesh() -> ArrayMesh
godot/scripts/door_steps_view.gd:733 static func _box_mesh(closed: bool) -> ArrayMesh
godot/scripts/door_steps_view.gd:767 static func iron() -> ShaderMaterial
```

## godot/scripts/drawn_ground.gd
19.7 KB, 494 lines. D4 (plots, checks and cliffs run): the height of the ground as it is DRAWN. PlotField.height is the ground the rules know. What he sees
```
godot/scripts/drawn_ground.gd:50 static func know(k: int, top: PackedFloat32Array, rock: PackedByteArray, bare := PackedFloat32Array()) -> void
godot/scripts/drawn_ground.gd:70 static func raised(k: int, top: PackedFloat32Array) -> void
godot/scripts/drawn_ground.gd:75 static func _forget(g: Isle) -> void
godot/scripts/drawn_ground.gd:83 static func town(cover: GroundCover) -> void
godot/scripts/drawn_ground.gd:89 static func maps(r: Rect2, wear: PackedByteArray, ww: int, wh: int, cut: PackedByteArray, cw: int, ch: int, works: PackedByteArray, kw: int, kh: int) -> void
godot/scripts/drawn_ground.gd:109 static func _changed(same: bool) -> void
godot/scripts/drawn_ground.gd:136 static func isle(p: Vector2) -> Isle
godot/scripts/drawn_ground.gd:145 static func _all() -> void
godot/scripts/drawn_ground.gd:162 static func at(p: Vector2) -> Vector4
godot/scripts/drawn_ground.gd:170 static func whole(p: Vector2) -> float
godot/scripts/drawn_ground.gd:176 static func at_bare(p: Vector2) -> Vector4
godot/scripts/drawn_ground.gd:182 static func on_grid(g: Isle, fx: float, fz: float, bare := false, whole := false) -> Vector4
godot/scripts/drawn_ground.gd:227 static func drop(g: Isle, k: int) -> float
godot/scripts/drawn_ground.gd:243 static func square(x0: float, z0: float, m: int) -> Array
godot/scripts/drawn_ground.gd:304 static func near_cliff(p: Vector2, far: float) -> bool
godot/scripts/drawn_ground.gd:321 static func _gives_in(g: Isle, x: int, z: int, w: int, d: int) -> bool
godot/scripts/drawn_ground.gd:334 static func block(p: Vector2) -> Vector2i
godot/scripts/drawn_ground.gd:339 static func busy(b: Vector2i) -> bool
godot/scripts/drawn_ground.gd:344 static func _busy_at(s: Vector2) -> bool
godot/scripts/drawn_ground.gd:355 static func holds(p: Vector2, here: Vector4, limit: float, far: float) -> bool
godot/scripts/drawn_ground.gd:371 static func steep(slope: float) -> float
godot/scripts/drawn_ground.gd:378 static func _stepped(g: Isle, k: int, u: float, v: float) -> Vector4
godot/scripts/drawn_ground.gd:409 static func _pieces(g: Isle, k: int, first: bool) -> PackedVector3Array
godot/scripts/drawn_ground.gd:426 static func _clip(poly: Array, level: float, side: float) -> Array
godot/scripts/drawn_ground.gd:445 static func gone(p: Vector2, y: float) -> float
godot/scripts/drawn_ground.gd:466 static func _read(map: PackedByteArray, w: int, h: int, uv: Vector2, each: int, which: int) -> float
godot/scripts/drawn_ground.gd:481 static func _any(b: Vector2i) -> bool
```

## godot/scripts/dressing.gd
0.7 KB, 18 lines. V2: the colour of a town's pots: the clay it digs. Numbers: data/dressing.json. (The pots that stood on piazzas, on their steps and round
```
godot/scripts/dressing.gd:8 static func ready() -> void
godot/scripts/dressing.gd:14 static func clay_slots(clay: Color) -> Dictionary
```

## godot/scripts/facade.gd
18.9 KB, 452 lines. Façade composer for the building kit. Given a wall run it chooses the bays and returns the
```
godot/scripts/facade.gd:25 static func fit(length: float, rng: RandomNumberGenerator = null) -> Dictionary
godot/scripts/facade.gd:71 static func _pick(weights: Dictionary, rng: RandomNumberGenerator) -> String
godot/scripts/facade.gd:83 static func _piece(kind: String, w: float, level: String) -> String
godot/scripts/facade.gd:90 static func compose(run: Dictionary) -> Dictionary
godot/scripts/facade.gd:287 static func _to_the_ground(bays: Array, hang: Array) -> void
godot/scripts/facade.gd:315 static func _fixings(run: Dictionary, bays: Array, balc: Dictionary) -> Array
godot/scripts/facade.gd:424 static func expand_bay(id: String, u: float, v: float, sx: float, opts: Dictionary = {}) -> Array
```

## godot/scripts/fault_report.gd
22.5 KB, 586 lines. FR1 (Adam, 28 Dec 2026): a fault report with one key (F1). The picture is taken first, then a copy of the town in memory, then a small box asks for a
```
godot/scripts/fault_report.gd:40 static func ready() -> void
godot/scripts/fault_report.gd:47 static func start(m: Node3D, f: PlotField) -> FaultReport
godot/scripts/fault_report.gd:61 func _first() -> void
godot/scripts/fault_report.gd:70 func _exit_tree() -> void
godot/scripts/fault_report.gd:78 func _settle() -> void
godot/scripts/fault_report.gd:86 func _input(e: InputEvent) -> void
godot/scripts/fault_report.gd:106 func _shortcut_input(e: InputEvent) -> void
godot/scripts/fault_report.gd:111 func _unhandled_input(e: InputEvent) -> void
godot/scripts/fault_report.gd:117 func _clicked(e: InputEventMouseButton) -> void
godot/scripts/fault_report.gd:132 func _ground(at: Vector2)
godot/scripts/fault_report.gd:137 func _tool() -> String
godot/scripts/fault_report.gd:141 static func _control_words(c: Control) -> String
godot/scripts/fault_report.gd:148 func take() -> void
godot/scripts/fault_report.gd:172 func _open() -> void
godot/scripts/fault_report.gd:212 func _icon() -> TextureRect
godot/scripts/fault_report.gd:224 func close(keep: bool) -> void
godot/scripts/fault_report.gd:250 func keep_light(shot: Image, more: Dictionary) -> void
godot/scripts/fault_report.gd:261 func _process(delta: float) -> void
godot/scripts/fault_report.gd:281 func say(words: String) -> void
godot/scripts/fault_report.gd:311 static func folder() -> String
godot/scripts/fault_report.gd:316 func _new_folder() -> String
godot/scripts/fault_report.gd:328 static func _write(to: String, words: String, taken: Dictionary) -> void
godot/scripts/fault_report.gd:357 func _facts() -> Dictionary
godot/scripts/fault_report.gd:389 func _pointed(at: Vector2) -> String
godot/scripts/fault_report.gd:413 func _switches() -> Array
godot/scripts/fault_report.gd:428 func _changed_switches() -> PackedStringArray
godot/scripts/fault_report.gd:445 static func is_report(dir: String) -> bool
godot/scripts/fault_report.gd:450 static func unpacked() -> Array
godot/scripts/fault_report.gd:460 static func menu_tip() -> String
godot/scripts/fault_report.gd:465 static func menu_words() -> String
godot/scripts/fault_report.gd:471 func pack(only := [], name_ := "fault-reports") -> String
godot/scripts/fault_report.gd:487 func _zip(todo: Array, name_ := "fault-reports") -> String
godot/scripts/fault_report.gd:511 static func asked() -> String
godot/scripts/fault_report.gd:519 static func find(what: String) -> String
godot/scripts/fault_report.gd:551 static func fact(dir: String, key: String) -> String
godot/scripts/fault_report.gd:559 static func open_from_start(m: Node3D, f: PlotField) -> bool
```

## godot/scripts/feast.gd
47.4 KB, 1093 lines. FEAST1 (29 Dec 2026, Claude's own project; claude/the-feast.md): the one evening a year on which a town with a church or a chapel sets lights on the water. Rules of it only: which evening, who comes, where they
```
godot/scripts/feast.gd:21 static func ready() -> void
godot/scripts/feast.gd:31 static func forget() -> void
godot/scripts/feast.gd:40 static func is_week(day: int) -> bool
godot/scripts/feast.gd:49 static func is_day(day: int) -> bool
godot/scripts/feast.gd:55 static func by_button(on_: bool) -> void
godot/scripts/feast.gd:62 static func why_not(f, tid: int) -> String
godot/scripts/feast.gd:77 static func button_words(f, tid: int) -> String
godot/scripts/feast.gd:88 static func bell() -> float
godot/scripts/feast.gd:93 static func first_light() -> float
godot/scripts/feast.gd:99 static func bell_hour(tid: int) -> float
godot/scripts/feast.gd:106 static func pick(R: Array, k: float) -> float
godot/scripts/feast.gd:110 static func rnd(what) -> float
godot/scripts/feast.gd:117 static func may(f, tid: int) -> bool
godot/scripts/feast.gd:122 static func pieces(f, tid: int) -> Array
godot/scripts/feast.gd:127 static func middle(f, tid: int) -> Vector2
godot/scripts/feast.gd:147 static func _along(pts: Array, s: float) -> Vector2
godot/scripts/feast.gd:157 static func _things(f, p: Vector2, r: float) -> Array
godot/scripts/feast.gd:176 static func _boats(f, p: Vector2, r: float) -> Array
godot/scripts/feast.gd:187 static func _beach(f, p: Vector2, things: Array, boats: Array) -> bool
godot/scripts/feast.gd:200 static func _in_a_boat(p: Vector2, boats: Array) -> bool
godot/scripts/feast.gd:210 static func front_jobs(f, tid: int, P: Dictionary) -> Array
godot/scripts/feast.gd:242 static func _on_quay(f, s: Dictionary, F: Dictionary, had: Dictionary) -> void
godot/scripts/feast.gd:267 static func _row(f, F: Dictionary, had: Dictionary, row: int, n: int, cell: float) -> void
godot/scripts/feast.gd:290 static func _gathers(f, F: Dictionary) -> void
godot/scripts/feast.gd:307 static func _straight(f, a: Vector2, b: Vector2) -> bool
godot/scripts/feast.gd:324 static func away(f, tid: int) -> Dictionary
godot/scripts/feast.gd:346 static func families(f, tid: int) -> Array
godot/scripts/feast.gd:363 static func way(f, home: Vector2, spot: Vector2) -> PackedVector2Array
godot/scripts/feast.gd:376 static func way_jobs(f, tid: int, P: Dictionary) -> Array
godot/scripts/feast.gd:401 static func _find_way(f, m: Vector2, spots: Array) -> Array
godot/scripts/feast.gd:409 static func _keep_way(f, P: Dictionary, hid: String, got: Array) -> void
godot/scripts/feast.gd:420 static func folk_jobs(f, tid: int, P: Dictionary) -> Array
godot/scripts/feast.gd:462 static func _free(P: Dictionary, p: Vector2) -> bool
godot/scripts/feast.gd:470 static func _kinds(who: Array) -> Array
godot/scripts/feast.gd:483 static func _keep_ways_free(f, P: Dictionary) -> void
godot/scripts/feast.gd:512 static func _passes(P: Dictionary, a: Vector2, b: Vector2) -> bool
godot/scripts/feast.gd:521 static func _leaves(f, P: Dictionary, W: Dictionary, from: Array, at: Vector2) -> int
godot/scripts/feast.gd:545 static func _family(f, P: Dictionary, q: Dictionary) -> void
godot/scripts/feast.gd:609 static func _own_way(f, P: Dictionary, k: int) -> void
godot/scripts/feast.gd:630 static func joined(A: Dictionary, i: int, B: Dictionary) -> Dictionary
godot/scripts/feast.gd:667 static func _goes_home(P: Dictionary, k: int) -> void
godot/scripts/feast.gd:687 static func _slot(P: Dictionary, G: Dictionary, want: float, from: float, to: float, home: bool) -> float
godot/scripts/feast.gd:740 static func _person(f, G: Dictionary, who: Array, kinds: Array, i: int, sp: Dictionary) -> Dictionary
godot/scripts/feast.gd:757 static func _set_by(P: Dictionary) -> Array
godot/scripts/feast.gd:776 static func open_water(f, F: Dictionary, p: Vector2) -> bool
godot/scripts/feast.gd:781 static func _in_a_hull(hulls: Array, p: Vector2, keep: float) -> bool
godot/scripts/feast.gd:790 static func hulls(sea: Sea, p: Vector2, r: float) -> Array
godot/scripts/feast.gd:803 static func _stops(f, F: Dictionary, r: float) -> void
godot/scripts/feast.gd:816 static func free_way(f, F: Dictionary, from: Vector2, d: Vector2, most: float) -> float
godot/scripts/feast.gd:824 static func _light(f, P: Dictionary, k: int) -> void
godot/scripts/feast.gd:893 static func _last_one(P: Dictionary) -> void
godot/scripts/feast.gd:905 static func lines(f, tid: int, P: Dictionary) -> void
godot/scripts/feast.gd:993 static func _hang(P: Dictionary, a: Vector3, b: Vector3, L: Dictionary) -> int
godot/scripts/feast.gd:1011 static func light_at(q: Dictionary, t: float) -> Array
godot/scripts/feast.gd:1029 static func breeze(p: Vector2, t: float, wind: float) -> Vector2
godot/scripts/feast.gd:1036 static func _drifted(q: Dictionary, s: float) -> Vector2
godot/scripts/feast.gd:1042 static func lit(q: Dictionary, t: float) -> float
godot/scripts/feast.gd:1047 static func there(G: Dictionary, F: Dictionary, speed: float) -> float
godot/scripts/feast.gd:1051 static func leaves(G: Dictionary, F: Dictionary, speed: float) -> float
godot/scripts/feast.gd:1056 static func where(G: Dictionary, F: Dictionary, t: float, speed: float) -> Dictionary
godot/scripts/feast.gd:1075 static func watch(tid: int, hour: float) -> void
godot/scripts/feast.gd:1088 static func for_book(tid: int, week: int) -> Dictionary
```

## godot/scripts/feast_folk.gd
3.8 KB, 93 lines. FEAST2 (30 Dec 2026; claude/the-feast.md): the people of the evening of lights on the water while they stand at the water: they look about, bend down to set a light, sit on the quay's edge. Feast says what each of
```
godot/scripts/feast_folk.gd:15 static func soon() -> void
godot/scripts/feast_folk.gd:20 func made(M: MoversView, many: int) -> bool
godot/scripts/feast_folk.gd:32 func _make(M: MoversView, r: Resource) -> void
godot/scripts/feast_folk.gd:67 func begin() -> void
godot/scripts/feast_folk.gd:72 func put(kind: String, where: Transform3D, look: Color, from: int, to: int, on: float, far: bool, warm := 0.0) -> void
godot/scripts/feast_folk.gd:85 func done() -> void
godot/scripts/feast_folk.gd:92 func hand(kind: String, from: int, to: int, on: float) -> Vector3
```

## godot/scripts/feast_life.gd
14.2 KB, 324 lines. FEAST2 (30 Dec 2026; claude/the-feast.md): what the people of the evening of lights on the water do while they stand there. Rules only, like Feast: seeded chance and the game's clock, nothing kept, nothing saved.
```
godot/scripts/feast_life.gd:21 static func num(k: String) -> float
godot/scripts/feast_life.gd:26 static func ahead(f, P: Dictionary, F: Dictionary) -> float
godot/scripts/feast_life.gd:50 static func before(step: float) -> float
godot/scripts/feast_life.gd:54 static func _ready_() -> void
godot/scripts/feast_life.gd:62 static func done_at(q: Dictionary) -> float
godot/scripts/feast_life.gd:67 static func plan(f, P: Dictionary) -> void
godot/scripts/feast_life.gd:115 static func seat(F: Dictionary) -> bool
godot/scripts/feast_life.gd:120 static func _sitters(f, P: Dictionary, all: Array) -> void
godot/scripts/feast_life.gd:152 static func _points(P: Dictionary, all: Array) -> void
godot/scripts/feast_life.gd:172 static func _talks(all: Array) -> void
godot/scripts/feast_life.gd:196 static func _free(busy: Array, a: float, b: float) -> bool
godot/scripts/feast_life.gd:200 static func _does(who: Array, act: Dictionary) -> void
godot/scripts/feast_life.gd:206 static func _looks(who: Array, at: Dictionary, a: float, b: float) -> void
godot/scripts/feast_life.gd:218 static func _turn(from: Vector2, to: Vector2) -> float
godot/scripts/feast_life.gd:222 static func _soft(a: float, b: float, t: float) -> float
godot/scripts/feast_life.gd:228 static func how(F: Dictionary, t: float, eyes: Vector2) -> Dictionary
godot/scripts/feast_life.gd:302 static func _head(face: Vector2, to: Vector2) -> float
godot/scripts/feast_life.gd:308 static func _goes(r: Dictionary, F: Dictionary, q: Dictionary, step: float, a: float, back: float, t: float) -> void
godot/scripts/feast_life.gd:318 static func _chain(r: Dictionary, base: String, what: String, n: int, k: float) -> Dictionary
```

## godot/scripts/feast_pass.gd
14.3 KB, 329 lines. FEAST2, third round (30 Dec 2026; claude/the-feast.md): on the evening of lights on the water, whoever still works goes round the people who stand there or come along, as people do. Only how they are drawn: the
```
godot/scripts/feast_pass.gd:19 func _init(field) -> void
godot/scripts/feast_pass.gd:23 static func num(k: String) -> float
godot/scripts/feast_pass.gd:27 static func half(F: Dictionary) -> float
godot/scripts/feast_pass.gd:34 func family(G: Dictionary) -> void
godot/scripts/feast_pass.gd:53 func _stands(e: Array) -> void
godot/scripts/feast_pass.gd:58 func _grow(p: Vector2) -> void
godot/scripts/feast_pass.gd:62 func _walks(F: Dictionary, from: float, to: float, r: float, speed: float, home: bool) -> void
godot/scripts/feast_pass.gd:80 static func _room(W: Dictionary, i: int, u: float, back: bool, by: float) -> float
godot/scripts/feast_pass.gd:93 func way(W: Dictionary, start: float, v: float, back: bool, aside: float, kind: String, n: int, done: float, me := {}) -> Dictionary
godot/scripts/feast_pass.gd:141 func goes_on(J: Dictionary) -> bool
godot/scripts/feast_pass.gd:173 func seen_by_them(J: Dictionary, start: float, v: float) -> FeastPass
godot/scripts/feast_pass.gd:195 func _near(p: Vector2, d: Vector2, side: Vector2, t: float, reach: float, wide: float, fore: float, aft: float, me: Dictionary) -> Array
godot/scripts/feast_pass.gd:220 static func _in(o: Array, x: float, B: Array) -> float
godot/scripts/feast_pass.gd:228 func _past(J: Dictionary) -> void
godot/scripts/feast_pass.gd:309 func _may(W: Dictionary, gone: float, x: float, back: bool, aside: float, wide: float) -> bool
```

## godot/scripts/feast_view.gd
31.9 KB, 855 lines. FEAST1 (29 Dec 2026, Claude's own project; claude/the-feast.md): draws the evening on which lights are set on the water (Feast has the rules). On every other day of the year this node does one comparison a picture
```
godot/scripts/feast_view.gd:48 func _init(f: PlotField) -> void
godot/scripts/feast_view.gd:54 func forget() -> void
godot/scripts/feast_view.gd:64 func _clear() -> void
godot/scripts/feast_view.gd:98 func _process(_delta: float) -> void
godot/scripts/feast_view.gd:123 func put_button(page: Node, at: int) -> void
godot/scripts/feast_view.gd:136 func _pressed() -> void
godot/scripts/feast_view.gd:143 func say() -> void
godot/scripts/feast_view.gd:151 func _mark() -> int
godot/scripts/feast_view.gd:156 func _soon() -> bool
godot/scripts/feast_view.gd:160 func _plan() -> void
godot/scripts/feast_view.gd:195 func _begin(tid: int) -> void
godot/scripts/feast_view.gd:209 func _who(tid: int, P: Dictionary) -> void
godot/scripts/feast_view.gd:214 func _first(more: Array) -> void
godot/scripts/feast_view.gd:220 func _ready_now() -> void
godot/scripts/feast_view.gd:261 func _walker(G: Dictionary, F: Dictionary, no: int) -> Walker
godot/scripts/feast_view.gd:276 func _walk(M: MoversView, near_sq: float) -> int
godot/scripts/feast_view.gd:337 func _go_round(M: MoversView, t: float) -> void
godot/scripts/feast_view.gd:358 func _leg(R: Dictionary, t: float) -> void
godot/scripts/feast_view.gd:374 func _look_leg(R: Dictionary, key: String) -> void
godot/scripts/feast_view.gd:386 func _they_too(J: Dictionary, start: float, v: float) -> void
godot/scripts/feast_view.gd:403 func _go_on(J: Dictionary, then: Callable, by: FeastPass = past) -> void
godot/scripts/feast_view.gd:412 func _trip(w: Walker) -> void
godot/scripts/feast_view.gd:429 func _warm(e: Array, t: float) -> void
godot/scripts/feast_view.gd:452 func _stands(w: Walker, e: Array, F: Dictionary, t: float) -> void
godot/scripts/feast_view.gd:479 func _float(t: float) -> void
godot/scripts/feast_view.gd:516 func _round_boats(t: float) -> void
godot/scripts/feast_view.gd:553 static func _lantern() -> ArrayMesh
godot/scripts/feast_view.gd:573 static func _quad() -> ArrayMesh
godot/scripts/feast_view.gd:583 func _many(what: String, mesh: Mesh, shader: String, n: int, after: int) -> MultiMeshInstance3D
godot/scripts/feast_view.gd:611 func _rope(ropes: Array) -> MeshInstance3D
godot/scripts/feast_view.gd:637 func _look_boats(t: float) -> void
godot/scripts/feast_view.gd:658 func _draw() -> void
godot/scripts/feast_view.gd:793 func _let_go(e: Array) -> Vector3
godot/scripts/feast_view.gd:802 static func _paper_of(k: float) -> Color
godot/scripts/feast_view.gd:809 func _real_lights(t: float, glow: float) -> void
```

## godot/scripts/fertility.gd
8.8 KB, 220 lines. O13 (28 Dec 2026): what grows where. Rules only: nothing here draws (scripts/fertility_view.gd does). For each crop every spot of an island gives a full
```
godot/scripts/fertility.gd:18 static func ready() -> void
godot/scripts/fertility.gd:24 static func kinds() -> Array
godot/scripts/fertility.gd:29 static func title(kind: String) -> String
godot/scripts/fertility.gd:33 static func icon(kind: String) -> String
godot/scripts/fertility.gd:40 static func value(kind: String, p: Vector2) -> float
godot/scripts/fertility.gd:46 static func value_on(i: int, kind: String, p: Vector2) -> float
godot/scripts/fertility.gd:70 static func level_of(v: float) -> int
godot/scripts/fertility.gd:75 static func level(kind: String, p: Vector2) -> int
godot/scripts/fertility.gd:80 static func on_isle(i: int, kind: String) -> int
godot/scripts/fertility.gd:89 static func harvest(kind: String, near: Dictionary) -> float
godot/scripts/fertility.gd:95 static func rank(kind: String, d: float, soil: float) -> float
godot/scripts/fertility.gd:103 static func of_wall(w: Dictionary, kind: String) -> Dictionary
godot/scripts/fertility.gd:127 static func _salt_at(i: int, p: Vector2) -> bool
godot/scripts/fertility.gd:135 static func salt_map(i: int) -> PackedByteArray
godot/scripts/fertility.gd:144 static func _salt_made(i: int) -> PackedByteArray
godot/scripts/fertility.gd:194 static func make_picture() -> Dictionary
```

## godot/scripts/fertility_view.gd
13.9 KB, 379 lines. O13 (28 Dec 2026): shows what grows where (scripts/fertility.gd has the rule; numbers and words: data/fertility.json). Drawing and buttons only.
```
godot/scripts/fertility_view.gd:31 func setup(field_: PlotField) -> void
godot/scripts/fertility_view.gd:42 func _ready() -> void
godot/scripts/fertility_view.gd:55 func planting(kind: String) -> void
godot/scripts/fertility_view.gd:64 func toggle() -> void
godot/scripts/fertility_view.gd:74 func put_away() -> bool
godot/scripts/fertility_view.gd:82 func choose(kind: String) -> void
godot/scripts/fertility_view.gd:91 func _first() -> String
godot/scripts/fertility_view.gd:101 func _look() -> void
godot/scripts/fertility_view.gd:121 func _make() -> void
godot/scripts/fertility_view.gd:130 func _exit_tree() -> void
godot/scripts/fertility_view.gd:136 func _process(dt: float) -> void
godot/scripts/fertility_view.gd:173 func _give() -> void
godot/scripts/fertility_view.gd:190 static func soil_icon(level: int) -> Texture2D
godot/scripts/fertility_view.gd:194 static func _pic(tex: Texture2D, px: float) -> TextureRect
godot/scripts/fertility_view.gd:205 static func badge(b: Control, level: int, px := 15.0) -> void
godot/scripts/fertility_view.gd:216 func _make_column() -> void
godot/scripts/fertility_view.gd:247 func _column_place() -> void
godot/scripts/fertility_view.gd:257 func _make_chip() -> void
godot/scripts/fertility_view.gd:275 func _pointer() -> void
godot/scripts/fertility_view.gd:294 static func grows_row(isle: int, px := 30.0) -> HBoxContainer
godot/scripts/fertility_view.gd:314 static func grows_picture(isle: int) -> Texture2D
godot/scripts/fertility_view.gd:331 static func _put(img: Image, tex: Texture2D, to: Rect2i) -> void
godot/scripts/fertility_view.gd:343 func _isle_signs() -> void
```

## godot/scripts/field/field_base.gd
48.9 KB, 806 lines. The field, lowest part (F3): what more than one of its files uses: the variables and constants they share, and the list of what a lower file asks of a higher one.
```
godot/scripts/field/field_base.gd:463 static func maps_rect() -> Rect2
godot/scripts/field/field_base.gd:472 static func map_spot(p: Vector2) -> Vector2
godot/scripts/field/field_base.gd:479 static func isle_at(p: Vector2) -> int
godot/scripts/field/field_base.gd:486 static func maps_to_shader(m: ShaderMaterial, which_map := 0) -> void
godot/scripts/field/field_base.gd:498 static func service_square(at: Vector2, extra := 0.0) -> Array
godot/scripts/field/field_base.gd:505 static func service_keep(kind: String, at: Vector2, extra := 0.0, turn := 0) -> Array
godot/scripts/field/field_base.gd:518 static func faces_lane(kind: String) -> bool
godot/scripts/field/field_base.gd:525 static func svc_half(kind: String) -> Array
godot/scripts/field/field_base.gd:532 static func svc_yaw(s: Dictionary) -> float
godot/scripts/field/field_base.gd:537 static func turned_rect(at: Vector2, hx: float, hz: float, yaw: float) -> Array
godot/scripts/field/field_base.gd:544 static func service_shape(s: Dictionary, extra := 0.0) -> Array
godot/scripts/field/field_base.gd:551 static func service_solid(s: Dictionary, extra := 0.0) -> Array
godot/scripts/field/field_base.gd:573 static func service_shapes(s: Dictionary, extra := 0.0) -> Array
godot/scripts/field/field_base.gd:585 static func harbour_cfg() -> Dictionary
godot/scripts/field/field_base.gd:592 static func flag(name: String) -> bool
godot/scripts/field/field_base.gd:599 static func dockhouse_size(level: int) -> Array
godot/scripts/field/field_base.gd:606 static func dockhouse_rect(s: Dictionary, extra := 0.0, trim := 0.0) -> Array
godot/scripts/field/field_base.gd:617 static func _route_late(nth: int) -> float
godot/scripts/field/field_base.gd:624 static func isle_name(at: Vector2) -> String
godot/scripts/field/field_base.gd:631 static func stone_spot_origin(at: Vector2) -> String
godot/scripts/field/field_base.gd:645 static func piazza_model(s: Dictionary) -> Dictionary
godot/scripts/field/field_base.gd:664 static func house_id(h: Dictionary) -> String
godot/scripts/field/field_base.gd:671 static func can_turn(kind: String) -> bool
godot/scripts/field/field_base.gd:679 static func door_dir(kind: String, yaw: float) -> Vector2
godot/scripts/field/field_base.gd:686 static func piazzetta_rect(a: Vector2, b: Vector2, c: Vector2) -> PackedVector2Array
godot/scripts/field/field_base.gd:703 static func wall_ashore(at: Vector2, ground: Callable) -> bool
godot/scripts/field/field_base.gd:710 static func height(x: float, z: float) -> float
godot/scripts/field/field_base.gd:717 static func height_afresh(x: float, z: float) -> float
godot/scripts/field/field_base.gd:723 static func height_raw(x: float, z: float) -> float
godot/scripts/field/field_base.gd:751 static func valley_height(x: float, z: float) -> float
godot/scripts/field/field_base.gd:761 static func bare_height(x: float, z: float) -> float
godot/scripts/field/field_base.gd:770 static func valley_parts(x: float, z: float) -> Vector3
godot/scripts/field/field_base.gd:800 static func terraced(h0: float, tw: float) -> float
```

## godot/scripts/field/field_boats.gd
63.5 KB, 1308 lines. The field: the boats of the towns (S2, out of field_harbour.gd). Where they lie, the fishing boats going out and coming home, their sails, nets and catch, and the boatyard's book.
```
godot/scripts/field/field_boats.gd:31 func boat_book(tid: int) -> Dictionary
godot/scripts/field/field_boats.gd:39 func boats_held(tid: int, skip = null) -> Dictionary
godot/scripts/field/field_boats.gd:54 func boats_used(tid: int) -> Dictionary
godot/scripts/field/field_boats.gd:63 func hulls_for_fishing(tid: int) -> Dictionary
godot/scripts/field/field_boats.gd:73 func boat_free_why(tid: int, kind: String) -> String
godot/scripts/field/field_boats.gd:77 func town_boatyards(tid: int) -> Array
godot/scripts/field/field_boats.gd:83 func boatwrights(tid: int) -> Dictionary
godot/scripts/field/field_boats.gd:104 func boatyard_day(tid: int) -> void
godot/scripts/field/field_boats.gd:115 func order_boat(tid: int, kind: String) -> String
godot/scripts/field/field_boats.gd:129 func _second_of(hour: float) -> float
godot/scripts/field/field_boats.gd:135 func _sea_leg(gone: float, left: float, sp: Dictionary) -> Dictionary
godot/scripts/field/field_boats.gd:141 func _pose_ramp_boat(boat: Node3D, u: float) -> void
godot/scripts/field/field_boats.gd:157 func _draw_boats() -> void
godot/scripts/field/field_boats.gd:253 func night_house(h: Dictionary) -> bool
godot/scripts/field/field_boats.gd:261 func _harbour_ahead() -> void
godot/scripts/field/field_boats.gd:302 func _boats_step() -> void
godot/scripts/field/field_boats.gd:323 func _boats_aside() -> void
godot/scripts/field/field_boats.gd:348 func _boats_now() -> String
godot/scripts/field/field_boats.gd:352 func _draw_boats_moored() -> void
godot/scripts/field/field_boats.gd:400 func _beach_boat(boat: Node3D, sp: Dictionary) -> void
godot/scripts/field/field_boats.gd:412 func _haul_boat(boat: Node3D, at: Vector2, dir: Vector2, high: Callable, land: Vector2, rest: float) -> void
godot/scripts/field/field_boats.gd:434 func _ramp_high(s: Dictionary) -> Callable
godot/scripts/field/field_boats.gd:447 func _haul_move(boat: Node3D, t: Transform3D, dry: float) -> void
godot/scripts/field/field_boats.gd:459 func _rig_lampara(boat: Node3D) -> void
godot/scripts/field/field_boats.gd:521 func _ramp_boat(h: Dictionary, s: Dictionary, B: Dictionary, HS: Dictionary) -> bool
godot/scripts/field/field_boats.gd:574 func moored_boats() -> Array
godot/scripts/field/field_boats.gd:587 func _draw_moored(delta: float) -> void
godot/scripts/field/field_boats.gd:701 func moored_under(pos: Vector2)
godot/scripts/field/field_boats.gd:720 func net_room(p: Vector2, wide: float) -> bool
godot/scripts/field/field_boats.gd:732 func redraw_big_boats() -> void
godot/scripts/field/field_boats.gd:744 func _sail_boats() -> void
godot/scripts/field/field_boats.gd:901 func _sails_fishing(boat: Node3D) -> Vector2
godot/scripts/field/field_boats.gd:908 func _comes_home(ph: float, S: Dictionary, course: PackedVector2Array, boat: Node3D, yaw0: float, sort: String) -> Dictionary
godot/scripts/field/field_boats.gd:916 func _bend_to(course: PackedVector2Array, home: bool, sp: Dictionary, sort: String, own: Array) -> Dictionary
godot/scripts/field/field_boats.gd:927 func _comes_in(w: Dictionary, B: Dictionary, course: PackedVector2Array, yaw0: float, rounds: float) -> float
godot/scripts/field/field_boats.gd:940 func _on_bend(B: Dictionary, course: PackedVector2Array, along: float, home: bool, at: Vector2, head: Vector2) -> Array
godot/scripts/field/field_boats.gd:951 func _touches(boat: Node3D, t: Transform3D, since: float) -> Transform3D
godot/scripts/field/field_boats.gd:968 func _tosses(boat: Node3D, sp: Dictionary, left: float, t: Transform3D) -> void
godot/scripts/field/field_boats.gd:980 func _tar_net(boat: Node3D) -> TarNet
godot/scripts/field/field_boats.gd:1000 func _tar_works(net: TarNet, t: Transform3D, w: Dictionary, S: Dictionary, ph: float, real: float) -> Transform3D
godot/scripts/field/field_boats.gd:1017 func tar_room(p: Vector2, yaw: float, drift: float) -> bool
godot/scripts/field/field_boats.gd:1057 func _sea_clock(delta: float) -> void
godot/scripts/field/field_boats.gd:1072 func _sails(node: Node3D, t: Transform3D, tied: bool) -> bool
godot/scripts/field/field_boats.gd:1082 func _under_sail(node: Node3D, key: String, t: Transform3D, doing: String, phase: float, from: float, to: float, course: PackedVector2Array, gather: float, ends: Vector2) -> void
godot/scripts/field/field_boats.gd:1107 func _show_catch(delta: float) -> void
godot/scripts/field/field_boats.gd:1152 func fleet_needs(tid: int, function: String, level: int) -> Array
godot/scripts/field/field_boats.gd:1174 func fleet_cost(function: String, level: int) -> Dictionary
godot/scripts/field/field_boats.gd:1183 func fleet_upgraded(tid: int, function: String, level: int) -> void
godot/scripts/field/field_boats.gd:1192 func fleet_dropped(tid: int, function: String, from: int, to: int) -> Dictionary
godot/scripts/field/field_boats.gd:1211 func berth_wait(hid: String, park := "") -> float
godot/scripts/field/field_boats.gd:1226 func _live_park(hid: String, home: Vector2, drop, tid: int, eff: Callable, taken: Dictionary) -> Dictionary
godot/scripts/field/field_boats.gd:1277 func boats_catch(good: String) -> Array
```

## godot/scripts/field/field_buildings.gd
75.2 KB, 1503 lines. The field: the buildings, drawn (S2, out of field_drawing.gd). Houses and what they are built from, building sites and scaffolding, placed buildings, shop fronts, yards.
```
godot/scripts/field/field_buildings.gd:21 func _draw_water() -> void
godot/scripts/field/field_buildings.gd:42 func town_cobble(s: Dictionary) -> Material
godot/scripts/field/field_buildings.gd:47 func _draw_slip(root: Node3D, s: Dictionary, SL: Dictionary) -> void
godot/scripts/field/field_buildings.gd:78 func shop_walls(h: Dictionary, pc: Vector2) -> Array
godot/scripts/field/field_buildings.gd:103 func shop_free(at: Vector2, r: float, pc: Vector2, own: Dictionary) -> bool
godot/scripts/field/field_buildings.gd:133 func shop_front_for(h: Dictionary, sv: Dictionary, used: Dictionary) -> Dictionary
godot/scripts/field/field_buildings.gd:148 func _draw_shop_front(root: Node3D, s: Dictionary, f: Dictionary, mb: MeshBuilder) -> void
godot/scripts/field/field_buildings.gd:185 func _draw_osteria_front(root: Node3D, s: Dictionary) -> void
godot/scripts/field/field_buildings.gd:197 func _draw_town_site(root: Node3D, s: Dictionary) -> void
godot/scripts/field/field_buildings.gd:234 func house_bare(h: Dictionary) -> bool
godot/scripts/field/field_buildings.gd:239 func house_roof(h: Dictionary) -> String
godot/scripts/field/field_buildings.gd:247 func look_stone(h: Dictionary) -> String
godot/scripts/field/field_buildings.gd:253 func town_clay(tid: int) -> Dictionary
godot/scripts/field/field_buildings.gd:266 func clay_colour(tid: int) -> Color
godot/scripts/field/field_buildings.gd:274 func building_colours(s: Dictionary) -> Dictionary
godot/scripts/field/field_buildings.gd:284 func stages_on() -> bool
godot/scripts/field/field_buildings.gd:289 func _start_site(h: Dictionary, key: String, t := 0.0) -> Dictionary
godot/scripts/field/field_buildings.gd:312 func _kit_run(parent: Node3D, id: String, a: Vector2, b: Vector2, n: Vector2, y: float, variant := "") -> void
godot/scripts/field/field_buildings.gd:332 func _kit_site(root: Node3D, poly: Array, mid: Vector2, y0: float, top: float, h: Dictionary) -> Array
godot/scripts/field/field_buildings.gd:420 func _show_site(s: Dictionary) -> void
godot/scripts/field/field_buildings.gd:438 func _build_sites(delta: float) -> void
godot/scripts/field/field_buildings.gd:463 func _front_finished() -> void
godot/scripts/field/field_buildings.gd:474 func fit_fronts() -> void
godot/scripts/field/field_buildings.gd:481 func stage_demo() -> void
godot/scripts/field/field_buildings.gd:494 func pot_slots(at: Vector2) -> Dictionary
godot/scripts/field/field_buildings.gd:499 func stands_plain(s: Dictionary) -> bool
godot/scripts/field/field_buildings.gd:504 func show_now(s: Dictionary) -> void
godot/scripts/field/field_buildings.gd:516 func _stonework_mats() -> Dictionary
godot/scripts/field/field_buildings.gd:532 func services_changed() -> void
godot/scripts/field/field_buildings.gd:648 func _breath() -> bool
godot/scripts/field/field_buildings.gd:655 func _draw_service(s: Dictionary, si: int, mb: MeshBuilder) -> Node3D
godot/scripts/field/field_buildings.gd:837 func _draw_dressing() -> void
godot/scripts/field/field_buildings.gd:899 func _draw_empty() -> void
godot/scripts/field/field_buildings.gd:928 func _draw_trade_props() -> void
godot/scripts/field/field_buildings.gd:965 func _before_a_door(h: Dictionary, p: Vector2) -> bool
godot/scripts/field/field_buildings.gd:974 func _works_top(h: Dictionary) -> float
godot/scripts/field/field_buildings.gd:981 func _draw_works() -> void
godot/scripts/field/field_buildings.gd:1045 func _draw_life() -> void
godot/scripts/field/field_buildings.gd:1154 func _sync_houses() -> void
godot/scripts/field/field_buildings.gd:1255 func window_facts(h: Dictionary, key: String) -> void
godot/scripts/field/field_buildings.gd:1261 func window_facts_all() -> void
godot/scripts/field/field_buildings.gd:1268 func _drop_sites() -> void
godot/scripts/field/field_buildings.gd:1281 func _neighbour_shade(h: Dictionary, key: String, want: Dictionary) -> int
godot/scripts/field/field_buildings.gd:1294 func house_spec(h: Dictionary, key: String, avoid := -1) -> Dictionary
godot/scripts/field/field_buildings.gd:1367 func door_ground(p: Vector2) -> float
godot/scripts/field/field_buildings.gd:1384 func no_wide_door(h: Dictionary) -> Array
godot/scripts/field/field_buildings.gd:1412 func _house_stage(h: Dictionary, key: String) -> void
godot/scripts/field/field_buildings.gd:1432 func _cottage_node(h: Dictionary) -> Node3D
```

## godot/scripts/field/field_cards.gd
94.6 KB, 1734 lines. The field: the cards (S2, out of field_screens.gd). What the card of a house, a placed building, a carrier, a dock or a store house says, and the picker of functions.
```
godot/scripts/field/field_cards.gd:18 func cistern_lines(s: Dictionary) -> String
godot/scripts/field/field_cards.gd:44 func cistern_words(h: Dictionary) -> String
godot/scripts/field/field_cards.gd:51 func open_carrier(tid: int, who: String) -> void
godot/scripts/field/field_cards.gd:57 func _carrier_card() -> void
godot/scripts/field/field_cards.gd:93 func _which_day(book: Dictionary, last: Dictionary) -> String
godot/scripts/field/field_cards.gd:99 func carrier_lines(c: Dictionary) -> PackedStringArray
godot/scripts/field/field_cards.gd:155 func deliver_key(hid: String, good: String, tid: int) -> String
godot/scripts/field/field_cards.gd:179 static func _stall_takes(kind: String, good: String) -> bool
godot/scripts/field/field_cards.gd:185 func live_good_of(use: String) -> String
godot/scripts/field/field_cards.gd:194 func town_lines(tid: int) -> String
godot/scripts/field/field_cards.gd:211 func lockable(kind: String) -> bool
godot/scripts/field/field_cards.gd:217 func mule_lock(tid: int, key: String, by: int) -> void
godot/scripts/field/field_cards.gd:225 func mule_lock_row(parent: Control, tid: int, key: String, again: Callable) -> void
godot/scripts/field/field_cards.gd:252 func mule_lock_lines(tid: int) -> String
godot/scripts/field/field_cards.gd:272 func needed_a_day(tid: int, key: String) -> int
godot/scripts/field/field_cards.gd:281 func _place_name(at: Vector2) -> String
godot/scripts/field/field_cards.gd:289 func is_live_food(key: String) -> bool
godot/scripts/field/field_cards.gd:294 func place_text() -> String
godot/scripts/field/field_cards.gd:301 func function_list() -> Array
godot/scripts/field/field_cards.gd:306 func service_order() -> Array
godot/scripts/field/field_cards.gd:311 func picked_house()
godot/scripts/field/field_cards.gd:318 func choose_function(use: String) -> String
godot/scripts/field/field_cards.gd:336 func close_picker() -> void
godot/scripts/field/field_cards.gd:352 func _card_room() -> float
godot/scripts/field/field_cards.gd:359 func _fill_picker() -> void
godot/scripts/field/field_cards.gd:393 func open_terrace(w: Dictionary) -> void
godot/scripts/field/field_cards.gd:458 func is_dock_card(s: Dictionary) -> bool
godot/scripts/field/field_cards.gd:463 func sends_from_beach(s: Dictionary) -> bool
godot/scripts/field/field_cards.gd:469 func open_dock_card(s, tid: int) -> void
godot/scripts/field/field_cards.gd:495 func open_new_town(tid: int, dock = null) -> void
godot/scripts/field/field_cards.gd:503 func open_store_card(s: Dictionary) -> void
godot/scripts/field/field_cards.gd:528 func _fill_service_popup(s: Dictionary) -> void
godot/scripts/field/field_cards.gd:1047 func _lime_limit(parent: Control, s: Dictionary) -> void
godot/scripts/field/field_cards.gd:1069 func _label_in(parent: Control, words: String) -> Label
godot/scripts/field/field_cards.gd:1077 func _carry_rows(s: Dictionary) -> void
godot/scripts/field/field_cards.gd:1089 func seller_line(s: Dictionary) -> String
godot/scripts/field/field_cards.gd:1098 func _fill_site_popup(s: Dictionary, body: Label) -> void
godot/scripts/field/field_cards.gd:1110 func store_link_words(_st: Dictionary, l: Dictionary) -> String
godot/scripts/field/field_cards.gd:1123 func house_facts(h: Dictionary) -> String
godot/scripts/field/field_cards.gd:1150 func _salting_lines(s: Dictionary) -> void
godot/scripts/field/field_cards.gd:1155 func open_garden(g: Dictionary) -> void
godot/scripts/field/field_cards.gd:1180 func garden_lines(g: Dictionary) -> Array
godot/scripts/field/field_cards.gd:1203 func goat_lines(s: Dictionary) -> Array
godot/scripts/field/field_cards.gd:1215 func _picture_lines(lines: Array, called: String, tip: String) -> void
godot/scripts/field/field_cards.gd:1240 func _live_place_words(key: String) -> String
godot/scripts/field/field_cards.gd:1249 func card_tabs(h: Dictionary) -> Dictionary
godot/scripts/field/field_cards.gd:1395 func rest_words(y: Dictionary, tid: int) -> Dictionary
godot/scripts/field/field_cards.gd:1409 func walk_effort(a: Vector2, b: Vector2) -> float
godot/scripts/field/field_cards.gd:1417 func work_place(h: Dictionary) -> Dictionary
godot/scripts/field/field_cards.gd:1459 func card_facts(h: Dictionary) -> Dictionary
godot/scripts/field/field_cards.gd:1617 func house_lines(h: Dictionary) -> String
godot/scripts/field/field_cards.gd:1655 func _goods_words(goods: Dictionary) -> String
godot/scripts/field/field_cards.gd:1665 func need_tally(tids: Array, key: String) -> Dictionary
godot/scripts/field/field_cards.gd:1691 func need_context(need: String, h: Dictionary) -> Dictionary
godot/scripts/field/field_cards.gd:1732 static func need_words(needs: Array) -> Array
```

## godot/scripts/field/field_daily.gd
93.7 KB, 1970 lines. The field: the daily rules (F3). Families, needs, trade, building works, building sites and the end of the day.
```
godot/scripts/field/field_daily.gd:31 func cistern_houses(s: Dictionary) -> Array
godot/scripts/field/field_daily.gd:36 func house_capped(id: String, level: int) -> bool
godot/scripts/field/field_daily.gd:41 func capped_words(id: String) -> String
godot/scripts/field/field_daily.gd:48 func osteria_front(h: Dictionary) -> Dictionary
godot/scripts/field/field_daily.gd:68 func _point_uses_here() -> void
godot/scripts/field/field_daily.gd:85 func _touches_piazza(h: Dictionary) -> bool
godot/scripts/field/field_daily.gd:90 func _sync_osteria_houses() -> void
godot/scripts/field/field_daily.gd:116 func job_of(hid: String) -> String
godot/scripts/field/field_daily.gd:124 func _house_of(hid: String) -> String
godot/scripts/field/field_daily.gd:129 func _osteria_looks() -> Dictionary
godot/scripts/field/field_daily.gd:149 func households_town() -> Dictionary
godot/scripts/field/field_daily.gd:172 func site_connected(s: Dictionary) -> bool
godot/scripts/field/field_daily.gd:185 func carry_for(tid: int, svs: Array) -> Dictionary
godot/scripts/field/field_daily.gd:207 func town_mules(tid: int) -> int
godot/scripts/field/field_daily.gd:215 func jobless_homes(tid: int) -> Array
godot/scripts/field/field_daily.gd:235 func records_day() -> void
godot/scripts/field/field_daily.gd:317 func _live_told(tid: int, entry: Dictionary) -> void
godot/scripts/field/field_daily.gd:325 func sites_day() -> String
godot/scripts/field/field_daily.gd:379 func found_ask(s: Dictionary) -> Dictionary
godot/scripts/field/field_daily.gd:397 func found_got(key: String) -> void
godot/scripts/field/field_daily.gd:411 func _waiting_in(tid: int) -> Array
godot/scripts/field/field_daily.gd:416 func has_site(tid: int) -> bool
godot/scripts/field/field_daily.gd:421 func site_list(tid := -1) -> Array
godot/scripts/field/field_daily.gd:433 func works_name(s: Dictionary) -> String
godot/scripts/field/field_daily.gd:439 func _clicked_before() -> void
godot/scripts/field/field_daily.gd:454 func houses_want(tid: int) -> Dictionary
godot/scripts/field/field_daily.gd:469 func site_spare(tid: int) -> Dictionary
godot/scripts/field/field_daily.gd:475 func _into_site(s: Dictionary, good: String, n: int) -> void
godot/scripts/field/field_daily.gd:487 func ask_site(s: Dictionary, good: String, n: int) -> void
godot/scripts/field/field_daily.gd:503 func yard_got(s: Dictionary, good: String, n: int, why: String, parts := {}) -> void
godot/scripts/field/field_daily.gd:518 func begin_site(placed: Dictionary) -> String
godot/scripts/field/field_daily.gd:556 func harbour_sites_day() -> void
godot/scripts/field/field_daily.gd:610 func works_go_on() -> void
godot/scripts/field/field_daily.gd:650 func _built_in(s: Dictionary, came: Dictionary) -> void
godot/scripts/field/field_daily.gd:658 func site_foot(s: Dictionary) -> Vector2
godot/scripts/field/field_daily.gd:668 func _site_done(s: Dictionary) -> void
godot/scripts/field/field_daily.gd:692 func ramp_secs() -> float
godot/scripts/field/field_daily.gd:698 func ramps_done() -> void
godot/scripts/field/field_daily.gd:716 func town_names() -> Dictionary
godot/scripts/field/field_daily.gd:726 func town_stores(tid: int) -> Array
godot/scripts/field/field_daily.gd:735 func store_name(tid: int, key: String, none: String) -> String
godot/scripts/field/field_daily.gd:744 func stone_day(tid: int, stock_before: int) -> void
godot/scripts/field/field_daily.gd:762 func _quarried(b: Dictionary, at: Vector2, n: int) -> Dictionary
godot/scripts/field/field_daily.gd:775 func house_stone(h: Dictionary) -> String
godot/scripts/field/field_daily.gd:786 func approve_upgrade(id: String) -> String
godot/scripts/field/field_daily.gd:806 func approve_all_upgrades(tid: int) -> int
godot/scripts/field/field_daily.gd:822 func ready_houses(tid: int) -> Array
godot/scripts/field/field_daily.gd:832 func lime_day(tid: int) -> void
godot/scripts/field/field_daily.gd:850 func kiln_smoke_update(tid := -1) -> void
godot/scripts/field/field_daily.gd:877 func upgrade_cost_in(tid: int, level: int) -> Dictionary
godot/scripts/field/field_daily.gd:887 func works_day(tid: int) -> void
godot/scripts/field/field_daily.gd:908 func day_phase() -> float
godot/scripts/field/field_daily.gd:914 func day_hour() -> float
godot/scripts/field/field_daily.gd:919 func sells_direct(tid: int) -> bool
godot/scripts/field/field_daily.gd:930 func _live_goods() -> Dictionary
godot/scripts/field/field_daily.gd:940 func _trade_input(tid: int, town: Dictionary, svs: Array) -> Dictionary
godot/scripts/field/field_daily.gd:949 func _trade_picks(tid: int) -> Dictionary
godot/scripts/field/field_daily.gd:955 func _trade_input_of(tid: int, town: Dictionary, svs: Array) -> Dictionary
godot/scripts/field/field_daily.gd:961 func _trade_sig(w_in: Dictionary) -> int
godot/scripts/field/field_daily.gd:971 func night_pump() -> void
godot/scripts/field/field_daily.gd:1009 func _trades_ahead(houses_new: Array) -> void
godot/scripts/field/field_daily.gd:1033 static func _ahead_sig(w_in: Dictionary) -> int
godot/scripts/field/field_daily.gd:1040 func _households_turn() -> void
godot/scripts/field/field_daily.gd:1051 func _households_trades() -> void
godot/scripts/field/field_daily.gd:1154 func _households_needs() -> void
godot/scripts/field/field_daily.gd:1170 func _households_after() -> void
godot/scripts/field/field_daily.gd:1249 func town_counts(tid: int) -> Dictionary
godot/scripts/field/field_daily.gd:1287 func take_perk(tid: int, id: String) -> String
godot/scripts/field/field_daily.gd:1298 func town_kinds(tid: int) -> Dictionary
godot/scripts/field/field_daily.gd:1307 func _well_looks() -> Dictionary
godot/scripts/field/field_daily.gd:1325 func _play_tick(delta: float, played := false) -> void
godot/scripts/field/field_daily.gd:1368 func _by_parts() -> bool
godot/scripts/field/field_daily.gd:1373 func _rules_wait() -> bool
godot/scripts/field/field_daily.gd:1378 func _only_ground() -> bool
godot/scripts/field/field_daily.gd:1383 func _rules_step(seconds: float, day_ends: bool) -> void
godot/scripts/field/field_daily.gd:1419 func sea_step(seconds: float, day_ends: bool) -> void
godot/scripts/field/field_daily.gd:1449 func _input(e: InputEvent) -> void
godot/scripts/field/field_daily.gd:1463 func _is_act(e: InputEvent) -> bool
godot/scripts/field/field_daily.gd:1470 func finish_day() -> void
godot/scripts/field/field_daily.gd:1486 func _day_part() -> void
godot/scripts/field/field_daily.gd:1493 func _day_sums() -> void
godot/scripts/field/field_daily.gd:1521 func _day_saved() -> void
godot/scripts/field/field_daily.gd:1533 func _exit_tree() -> void
godot/scripts/field/field_daily.gd:1538 func _day_routes() -> void
godot/scripts/field/field_daily.gd:1558 func _day_boats() -> void
godot/scripts/field/field_daily.gd:1569 func _day_told_all() -> void
godot/scripts/field/field_daily.gd:1603 func _day_sites() -> void
godot/scripts/field/field_daily.gd:1613 func _day_done(seconds: float) -> void
godot/scripts/field/field_daily.gd:1620 func _day_arrivals(seconds: float) -> void
godot/scripts/field/field_daily.gd:1637 func arrival_wait(tid: int) -> float
godot/scripts/field/field_daily.gd:1642 func arrive(coming: Dictionary) -> void
godot/scripts/field/field_daily.gd:1678 func drop_house_level(id: String) -> String
godot/scripts/field/field_daily.gd:1691 func _level_floors() -> void
godot/scripts/field/field_daily.gd:1703 func _calm_walls() -> Array
godot/scripts/field/field_daily.gd:1719 func calm_share(q: Vector2, more := PackedVector2Array()) -> float
godot/scripts/field/field_daily.gd:1729 func _calm_now() -> void
godot/scripts/field/field_daily.gd:1743 func calm_at(q: Vector2) -> String
godot/scripts/field/field_daily.gd:1752 func wall_calm(s: Dictionary) -> String
godot/scripts/field/field_daily.gd:1766 func town_calm(tid: int) -> String
godot/scripts/field/field_daily.gd:1776 func _works_start(hid: String, level: int, tid: int, cost := {}, coin := 0) -> bool
godot/scripts/field/field_daily.gd:1789 func works_tick(days: float) -> void
godot/scripts/field/field_daily.gd:1815 func build_way(a: Vector2, b: Vector2, kind := "") -> float
godot/scripts/field/field_daily.gd:1829 func works_spot(tid: int) -> Vector2
godot/scripts/field/field_daily.gd:1837 func lane_reaches(a: Vector2, b: Vector2) -> bool
godot/scripts/field/field_daily.gd:1842 func works_call_off(id: String) -> bool
godot/scripts/field/field_daily.gd:1861 func _works_after() -> void
godot/scripts/field/field_daily.gd:1869 func _pay_upgrade(fam: Dictionary, level: int) -> bool
godot/scripts/field/field_daily.gd:1915 func upgrade_price(hid: String, level: int) -> Dictionary
godot/scripts/field/field_daily.gd:1944 func _upgrade_waits(hid: String, level: int, cost: Dictionary, coin: int, tid: int) -> void
godot/scripts/field/field_daily.gd:1956 func family_leaves(tid: int) -> bool
```

## godot/scripts/field/field_drawing.gd
60.1 KB, 1260 lines. The field: what is drawn over the town (F3). The outlines and colours of a plan, the plots, the preview of what is being drawn, drawn plots, the reach view,
```
godot/scripts/field/field_drawing.gd:51 func _draw_ready_marks() -> void
godot/scripts/field/field_drawing.gd:99 func ready_words() -> String
godot/scripts/field/field_drawing.gd:128 func marks_wanted() -> bool
godot/scripts/field/field_drawing.gd:133 func ready_at(sp: Vector2) -> String
godot/scripts/field/field_drawing.gd:152 func _edit_outline(mb: MeshBuilder, poly: Array, half: float, y: float, col: Color) -> void
godot/scripts/field/field_drawing.gd:162 func _edit_col(name: String) -> Color
godot/scripts/field/field_drawing.gd:169 func _draw_edit() -> void
godot/scripts/field/field_drawing.gd:208 func _piazzetta_preview(mb: MeshBuilder) -> void
godot/scripts/field/field_drawing.gd:214 func _piazzetta_draw(mb: MeshBuilder) -> void
godot/scripts/field/field_drawing.gd:243 func _draw_reach() -> void
godot/scripts/field/field_drawing.gd:288 func whole_outline(h: Dictionary, annexes: Array = []) -> Array
godot/scripts/field/field_drawing.gd:309 func _draw_plots() -> void
godot/scripts/field/field_drawing.gd:397 func box_colour(h: Dictionary) -> Color
godot/scripts/field/field_drawing.gd:402 func _view_labels() -> void
godot/scripts/field/field_drawing.gd:408 func repaint() -> void
godot/scripts/field/field_drawing.gd:421 func _ribbon(mb: MeshBuilder, pts: PackedVector2Array, half: float, y: float, col: Color) -> void
godot/scripts/field/field_drawing.gd:430 func _dot(mb: MeshBuilder, p: Vector2, r: float, col: Color) -> void
godot/scripts/field/field_drawing.gd:439 func _draw_preview() -> void
godot/scripts/field/field_drawing.gd:612 func _press_preview(mb: MeshBuilder) -> void
godot/scripts/field/field_drawing.gd:632 func _cart_shade_show() -> void
godot/scripts/field/field_drawing.gd:645 func _no_paving(r: Dictionary, closed: bool) -> Dictionary
godot/scripts/field/field_drawing.gd:677 func _zd_mats() -> void
godot/scripts/field/field_drawing.gd:698 func _zd_draw_all() -> void
godot/scripts/field/field_drawing.gd:705 func _zd_y(q: Vector2) -> float
godot/scripts/field/field_drawing.gd:720 func _zd_ys_check() -> void
godot/scripts/field/field_drawing.gd:728 func _zd_tint(mb: MeshBuilder, poly: PackedVector2Array, holes: Array, col: Color, lift: float) -> void
godot/scripts/field/field_drawing.gd:767 func _zd_draw_fill() -> void
godot/scripts/field/field_drawing.gd:793 func _zd_house(mb: MeshBuilder, h: Dictionary) -> void
godot/scripts/field/field_drawing.gd:821 func _zd_line(mb: MeshBuilder, pts: PackedVector2Array, w: float, col: Color, on := 0.0, gap := 0.0, lift := 0.15, closed := false) -> void
godot/scripts/field/field_drawing.gd:851 func _zd_disc(mb: MeshBuilder, p: Vector2, r: float, col: Color, lift := 0.2) -> void
godot/scripts/field/field_drawing.gd:863 func _zd_draw_lines() -> void
godot/scripts/field/field_drawing.gd:916 func _zd_preview_tint(mb: MeshBuilder, shape: PackedVector2Array) -> void
godot/scripts/field/field_drawing.gd:931 func _zd_spot_draw(sc: PackedVector2Array, bb: Rect2, mouse: Vector2) -> Vector2
godot/scripts/field/field_drawing.gd:967 func _f2_begin() -> void
godot/scripts/field/field_drawing.gd:1013 func _place_ground() -> void
godot/scripts/field/field_drawing.gd:1028 func _f2_skip(step: String, key: String) -> bool
godot/scripts/field/field_drawing.gd:1055 func _f2_key_uphill(all := true) -> String
godot/scripts/field/field_drawing.gd:1060 func _f2_keep_uphill() -> void
godot/scripts/field/field_drawing.gd:1066 func _f2_restore_uphill() -> void
godot/scripts/field/field_drawing.gd:1074 func _f2_key_lanes() -> String
godot/scripts/field/field_drawing.gd:1087 func _lane_edges_key() -> int
godot/scripts/field/field_drawing.gd:1094 func _f2_key_yards() -> String
godot/scripts/field/field_drawing.gd:1099 func _life_step() -> void
godot/scripts/field/field_drawing.gd:1106 func _f2_key_life() -> String
godot/scripts/field/field_drawing.gd:1110 func _f2_key_buildings() -> String
godot/scripts/field/field_drawing.gd:1121 func _f2_key_ground() -> String
godot/scripts/field/field_drawing.gd:1130 func _f2_digest(n: Node) -> String
godot/scripts/field/field_drawing.gd:1150 func _f2_mesh(m: Mesh) -> String
godot/scripts/field/field_drawing.gd:1158 func _f2_outputs() -> Dictionary
godot/scripts/field/field_drawing.gd:1178 static func f2_every() -> int
godot/scripts/field/field_drawing.gd:1188 func _f2_whole() -> bool
godot/scripts/field/field_drawing.gd:1192 func houses_stale() -> Array
godot/scripts/field/field_drawing.gd:1228 func _f2_check() -> void
```

## godot/scripts/field/field_ground.gd
91.2 KB, 1950 lines. The field: the ground between the houses, drawn (S2, out of field_drawing.gd). Lanes with their edges and walls, the paving before houses, back yards,
```
godot/scripts/field/field_ground.gd:50 func _pad_floor(L: Dictionary, ys: PackedFloat32Array, i: int) -> bool
godot/scripts/field/field_ground.gd:62 func _seam_mat(lvl: int, s: Dictionary) -> ShaderMaterial
godot/scripts/field/field_ground.gd:77 func _v3(p: Vector2, y := 0.0) -> Vector3
godot/scripts/field/field_ground.gd:81 func _g3(p: Vector2, dy := 0.0) -> Vector3
godot/scripts/field/field_ground.gd:89 func _uphill() -> void
godot/scripts/field/field_ground.gd:148 func _cut_key() -> int
godot/scripts/field/field_ground.gd:155 func _cut_out() -> void
godot/scripts/field/field_ground.gd:194 func _uphill_id(h: Dictionary) -> String
godot/scripts/field/field_ground.gd:199 func _uphill_house(h: Dictionary, all: Array, K: Dictionary) -> void
godot/scripts/field/field_ground.gd:275 func _burial(h: Dictionary) -> Array
godot/scripts/field/field_ground.gd:341 func _steps_have_room(h: Dictionary, w: Dictionary, u: float, over: float, UD: Dictionary) -> bool
godot/scripts/field/field_ground.gd:357 func _cut_cells(poly: Array) -> PackedInt32Array
godot/scripts/field/field_ground.gd:379 func cut_at(p: Vector2) -> bool
godot/scripts/field/field_ground.gd:393 func _stone_yards(H: Dictionary, mine: Array, me: int) -> bool
godot/scripts/field/field_ground.gd:448 func _clear_of_houses(line: PackedVector2Array, bot: PackedFloat32Array, top: PackedFloat32Array, face: float, caps: bool, mid: Vector2) -> Array
godot/scripts/field/field_ground.gd:479 func _draw_backyards(mb: MeshBuilder, mine: Array, me: int) -> bool
godot/scripts/field/field_ground.gd:531 func _wall(h: Dictionary, i: int) -> Dictionary
godot/scripts/field/field_ground.gd:548 func _foot_y(at: Vector2, face: String, fy: float) -> float
godot/scripts/field/field_ground.gd:557 func _draw_bases() -> void
godot/scripts/field/field_ground.gd:581 func _bases_key() -> int
godot/scripts/field/field_ground.gd:591 func _on_a_base(h: Dictionary) -> bool
godot/scripts/field/field_ground.gd:597 func _base_most(h: Dictionary) -> float
godot/scripts/field/field_ground.gd:613 func _kit_km() -> Dictionary
godot/scripts/field/field_ground.gd:625 func _kit_bases(into: Node3D, houses: Array, me: int) -> bool
godot/scripts/field/field_ground.gd:772 func _stone_km(km: Dictionary, origin: String) -> Dictionary
godot/scripts/field/field_ground.gd:792 func _kit_batches(many: Dictionary, km_all: Dictionary, parent: Node3D, customs := {}) -> void
godot/scripts/field/field_ground.gd:831 func _draw_house_feet() -> void
godot/scripts/field/field_ground.gd:874 func _earth_foot(foot: LaneStone.Foot, h: Dictionary, solid: Dictionary, piazzas: Array, part := {}) -> void
godot/scripts/field/field_ground.gd:942 func _foot_open(p: Vector2, solid: Dictionary, piazzas: Array) -> bool
godot/scripts/field/field_ground.gd:959 func _ground_line(mb: MeshBuilder, a: Vector2, b: Vector2, half: float, lift: float, col: Color) -> void
godot/scripts/field/field_ground.gd:981 func _draw_steps() -> void
godot/scripts/field/field_ground.gd:1083 func _draw_lanes() -> void
godot/scripts/field/field_ground.gd:1134 func _lanes_of(isle_no: int, me: int, by_lane: Dictionary, J: Dictionary, met: Meets) -> MeshInstance3D
godot/scripts/field/field_ground.gd:1379 static func _lane_ribs(pts: PackedVector2Array, nrm: PackedVector2Array, ys: PackedFloat32Array, from: int, to: int) -> Array
godot/scripts/field/field_ground.gd:1391 func _lane_floor(lvl: int, s: Dictionary) -> ShaderMaterial
godot/scripts/field/field_ground.gd:1407 func _hill_drawn(p: Vector2) -> float
godot/scripts/field/field_ground.gd:1411 func _ground_drawn(p: Vector2) -> float
godot/scripts/field/field_ground.gd:1417 func _earth_beside(p: Vector2, y: float, qs: Array) -> bool
godot/scripts/field/field_ground.gd:1427 func _lane_ends(p: Vector2, way: Vector2, others: int, beside: Dictionary, y: float, qs: Array) -> bool
godot/scripts/field/field_ground.gd:1437 func _met_edges(wedges: Array) -> Dictionary
godot/scripts/field/field_ground.gd:1447 func _front_pave_y(p: Vector2, rec: Meets, kept: Dictionary) -> float
godot/scripts/field/field_ground.gd:1472 func _pave_gaps(wedges: Array, lone: Dictionary, beside: Dictionary) -> Array
godot/scripts/field/field_ground.gd:1527 func _pave_hems(mb: MeshBuilder, mat: String, w: Array, at: Array, lone: Dictionary, houses: Dictionary) -> void
godot/scripts/field/field_ground.gd:1547 func _open_edges(w: Array, beside: Dictionary, met: Dictionary, qs: Array) -> PackedByteArray
godot/scripts/field/field_ground.gd:1576 func _foot_steps(isle_no: int) -> Dictionary
godot/scripts/field/field_ground.gd:1620 static func _lane_edge() -> Dictionary
godot/scripts/field/field_ground.gd:1625 func _edge_codes(met: Meets, li: int, side: int) -> Array
godot/scripts/field/field_ground.gd:1650 static func _code_mid(S0: Array) -> int
godot/scripts/field/field_ground.gd:1659 func _meet_edges(E: Dictionary, S0: Array, met: Meets, li: int, side: int, tails: Array, ys: PackedFloat32Array, beside: Dictionary) -> void
godot/scripts/field/field_ground.gd:1733 func _shore_wall(pts: PackedVector2Array, top: PackedFloat32Array, bot: PackedFloat32Array, kind: PackedInt32Array, own: PackedInt32Array, met: Meets, li: int, sd: float) -> void
godot/scripts/field/field_ground.gd:1777 func _lane_runs(E: Dictionary, _others: int) -> void
godot/scripts/field/field_ground.gd:1793 func _rows_from(p: Vector2) -> float
godot/scripts/field/field_ground.gd:1804 func _hangs(w: Array, built: Dictionary) -> bool
godot/scripts/field/field_ground.gd:1823 func _beside_lanes(paving := true, of := {}) -> Dictionary
godot/scripts/field/field_ground.gd:1839 func _note_beside(out: Dictionary, w: PackedVector2Array) -> void
godot/scripts/field/field_ground.gd:1852 func _paved_beside(grid: Dictionary, p: Vector2) -> bool
godot/scripts/field/field_ground.gd:1859 func _draw_yards() -> void
```

## godot/scripts/field/field_harbour.gd
58.0 KB, 1344 lines. The field: the harbour (F3). What is built at the shore: docks, dockhouses, piers and quays, where they fit, what they cost and how they are drawn. Breakwalls and boat ramps: field_shore.gd.
```
godot/scripts/field/field_harbour.gd:28 func shore_dist(h: Dictionary) -> float
godot/scripts/field/field_harbour.gd:50 static func near_all() -> Dictionary
godot/scripts/field/field_harbour.gd:56 static func near_dists(at: Vector2, all := near_all()) -> Dictionary
godot/scripts/field/field_harbour.gd:95 func _near_with_landing(h: Dictionary) -> Dictionary
godot/scripts/field/field_harbour.gd:109 func shore_snap(at: Vector2) -> Dictionary
godot/scripts/field/field_harbour.gd:142 static func _plank_mat() -> Material
godot/scripts/field/field_harbour.gd:156 static func _board(mb: MeshBuilder, at: Vector3, size: Vector3, b: Basis, no: float) -> void
godot/scripts/field/field_harbour.gd:169 func _gangway(root: Node3D, lip: float, deck: float) -> void
godot/scripts/field/field_harbour.gd:192 func _draw_harbour(root: Node3D, s: Dictionary) -> void
godot/scripts/field/field_harbour.gd:331 static func wood_rules() -> bool
godot/scripts/field/field_harbour.gd:337 func shore_point(from: Vector2)
godot/scripts/field/field_harbour.gd:357 func quays() -> QuayTool
godot/scripts/field/field_harbour.gd:365 func salts() -> SaltTool
godot/scripts/field/field_harbour.gd:371 func terraces() -> TerraceTool
godot/scripts/field/field_harbour.gd:380 func gaps() -> GapTool
godot/scripts/field/field_harbour.gd:389 func own_plots() -> OwnPlotTool
godot/scripts/field/field_harbour.gd:398 func singles() -> SinglePlotTool
godot/scripts/field/field_harbour.gd:407 func decor() -> DecorTool
godot/scripts/field/field_harbour.gd:416 func stairs() -> StairsTool
godot/scripts/field/field_harbour.gd:422 func stairs_gone() -> void
godot/scripts/field/field_harbour.gd:428 func ramps() -> RampTool
godot/scripts/field/field_harbour.gd:435 func quays_changed() -> void
godot/scripts/field/field_harbour.gd:441 func moorings() -> Mooring
godot/scripts/field/field_harbour.gd:448 func _apply_layers() -> void
godot/scripts/field/field_harbour.gd:466 func in_sea_block(p: Vector2) -> bool
godot/scripts/field/field_harbour.gd:471 func sea_blocks() -> Array
godot/scripts/field/field_harbour.gd:483 func sea_route(a: Vector2, b: Vector2) -> PackedVector2Array
godot/scripts/field/field_harbour.gd:490 func _by_dock(p: Vector2, keep: float) -> bool
godot/scripts/field/field_harbour.gd:502 func docks_by_town() -> Dictionary
godot/scripts/field/field_harbour.gd:513 static func is_landing(s: Dictionary) -> bool
godot/scripts/field/field_harbour.gd:518 func _dockhouse_of(tid: int)
godot/scripts/field/field_harbour.gd:528 func sea_end_of(dock: Dictionary, extra: float) -> Vector2
godot/scripts/field/field_harbour.gd:538 func dockhouse_spot(click: Vector2, level := 1) -> Dictionary
godot/scripts/field/field_harbour.gd:579 func _dockhouse_why(h: Dictionary) -> String
godot/scripts/field/field_harbour.gd:588 func _dockhouse_hits(h: Dictionary, but := {}) -> String
godot/scripts/field/field_harbour.gd:611 func dockhouse_bigger(s: Dictionary) -> Dictionary
godot/scripts/field/field_harbour.gd:631 static func dock_reach(s: Dictionary) -> float
godot/scripts/field/field_harbour.gd:638 func berth_depths(tid: int) -> Array
godot/scripts/field/field_harbour.gd:669 func _berths_tell(docks: Dictionary) -> void
godot/scripts/field/field_harbour.gd:689 func berths_of(tid: int) -> Dictionary
godot/scripts/field/field_harbour.gd:706 func berth_words(tid: int) -> String
godot/scripts/field/field_harbour.gd:715 func raise_dockhouse(s: Dictionary) -> String
godot/scripts/field/field_harbour.gd:743 static func no_room_words(hits: String) -> String
godot/scripts/field/field_harbour.gd:749 func store_cost(s: Dictionary) -> Array
godot/scripts/field/field_harbour.gd:762 func raise_store(s: Dictionary) -> String
godot/scripts/field/field_harbour.gd:791 func raise_boatyard(s: Dictionary) -> String
godot/scripts/field/field_harbour.gd:801 func raise_lighthouse(s: Dictionary) -> String
godot/scripts/field/field_harbour.gd:811 func dockhouse_level(tid: int) -> int
godot/scripts/field/field_harbour.gd:821 func pier_plan(first: Vector2, to: Vector2) -> Dictionary
godot/scripts/field/field_harbour.gd:979 func place_pier(plan: Dictionary) -> String
godot/scripts/field/field_harbour.gd:1016 func harbours() -> Array
godot/scripts/field/field_harbour.gd:1033 func harbour_of(s: Dictionary) -> Dictionary
godot/scripts/field/field_harbour.gd:1045 func _pier_block_polys() -> Array
godot/scripts/field/field_harbour.gd:1061 func _sea_ways() -> Array
godot/scripts/field/field_harbour.gd:1085 func _sync_pier_blocks() -> void
godot/scripts/field/field_harbour.gd:1117 func _depth_shade_show() -> void
godot/scripts/field/field_harbour.gd:1145 func _shade_mid() -> Vector2
godot/scripts/field/field_harbour.gd:1150 func shade_ahead() -> void
godot/scripts/field/field_harbour.gd:1161 func site_busy(p: Vector2) -> String
godot/scripts/field/field_harbour.gd:1169 func site_under(kind: String, at: Vector2, dir: Vector2, own: Array) -> String
godot/scripts/field/field_harbour.gd:1199 func terrace_works() -> Array
godot/scripts/field/field_harbour.gd:1208 func harbour_site_at(p: Vector2, near := 0.0) -> Dictionary
godot/scripts/field/field_harbour.gd:1230 func _open_sea(s: Dictionary, berth: Vector2, dir: Vector2) -> Vector2
godot/scripts/field/field_harbour.gd:1243 func boats_get_in(berth: Vector2, dir: Vector2) -> bool
godot/scripts/field/field_harbour.gd:1254 func pier_again() -> bool
godot/scripts/field/field_harbour.gd:1266 func pier_here() -> Vector2
godot/scripts/field/field_harbour.gd:1276 func _pier_click() -> void
godot/scripts/field/field_harbour.gd:1306 func _pier_preview(mb: MeshBuilder) -> void
```

## godot/scripts/field/field_live.gd
107.0 KB, 2122 lines. The field: the live goods (S2, out of field_daily.gd). The ways that carriers go, the plan of each town's day for its goods, and that plan going on hour by hour.
```
godot/scripts/field/field_live.gd:11 func _carry_place(key: String, _tid: int) -> String
godot/scripts/field/field_live.gd:51 func _trees_of(good: String) -> String
godot/scripts/field/field_live.gd:59 func _cart_way(a: Vector2, b: Vector2) -> bool
godot/scripts/field/field_live.gd:71 func heap_spot(tid: int) -> Vector2
godot/scripts/field/field_live.gd:80 func track_way(a: Vector2, b: Vector2) -> PackedVector2Array
godot/scripts/field/field_live.gd:99 func _way_known(key: String, a: Vector2, b: Vector2) -> bool
godot/scripts/field/field_live.gd:113 func _way_found(key: String, w: PackedVector2Array, a: Vector2, b: Vector2) -> void
godot/scripts/field/field_live.gd:125 func ways_missing(who: Callable) -> Array
godot/scripts/field/field_live.gd:151 func when_known(id: String, who: Callable, then: Callable) -> void
godot/scripts/field/field_live.gd:171 func ask_ways(id: String, ways: Array, then: Callable) -> void
godot/scripts/field/field_live.gd:198 func late(a: Vector2, b: Vector2) -> bool
godot/scripts/field/field_live.gd:208 func looking_for_ways() -> bool
godot/scripts/field/field_live.gd:214 func click_ways(held := false) -> bool
godot/scripts/field/field_live.gd:240 func way_ahead(a: Vector2, b: Vector2, breathe: Callable) -> void
godot/scripts/field/field_live.gd:261 func cart_ahead(a: Vector2, b: Vector2, breathe: Callable) -> void
godot/scripts/field/field_live.gd:287 func _as_long_as(seen: int, breathe: Callable) -> Callable
godot/scripts/field/field_live.gd:308 func _ways_go(list: Array, patient := false) -> bool
godot/scripts/field/field_live.gd:326 func _find_ways(list: Array) -> void
godot/scripts/field/field_live.gd:358 func way_effort(a: Vector2, b: Vector2) -> float
godot/scripts/field/field_live.gd:362 func cart_effort(a: Vector2, b: Vector2) -> float
godot/scripts/field/field_live.gd:366 func _effort_of(key: String, p: PackedVector2Array) -> float
godot/scripts/field/field_live.gd:376 func back_effort(a: Vector2, b: Vector2, cart := false) -> float
godot/scripts/field/field_live.gd:388 func _home_eff(door: Vector2, stall: Vector2, there: float) -> float
godot/scripts/field/field_live.gd:396 func way_back(T: Dictionary, from: String, to: String, eff: float, who: String) -> float
godot/scripts/field/field_live.gd:416 func walk_legs(T: Dictionary, from: String, to: String, eff: float) -> Array
godot/scripts/field/field_live.gd:429 func cart_way(a: Vector2, b: Vector2) -> PackedVector2Array
godot/scripts/field/field_live.gd:452 func _way_key(a: Vector2, b: Vector2) -> String
godot/scripts/field/field_live.gd:457 func seen_way(a: Vector2, b: Vector2) -> PackedVector2Array
godot/scripts/field/field_live.gd:477 func way_wanted(a: Vector2, b: Vector2, cart: bool) -> Array
godot/scripts/field/field_live.gd:489 func haul_spot(tid: int) -> Vector2
godot/scripts/field/field_live.gd:517 func land_effort_between(a: int, b: int) -> float
godot/scripts/field/field_live.gd:526 func no_land_way(a: Vector2, b: Vector2) -> bool
godot/scripts/field/field_live.gd:536 func route_end(tid: int, store_key := "") -> Vector2
godot/scripts/field/field_live.gd:546 func land_way_at(a: Vector2, b: Vector2) -> Dictionary
godot/scripts/field/field_live.gd:556 func land_way_between(from_t: int, to_t: int, from_store := "", to_store := "") -> Dictionary
godot/scripts/field/field_live.gd:573 func town_has_carts(tid: int) -> bool
godot/scripts/field/field_live.gd:578 func land_who(from_t: int, to_t: int, good: String, from_store := "", to_store := "") -> String
godot/scripts/field/field_live.gd:596 func town_has_mules(tid: int) -> bool
godot/scripts/field/field_live.gd:611 func _live_join(tid: int, w: Dictionary) -> void
godot/scripts/field/field_live.gd:662 func _efforts_ground() -> int
godot/scripts/field/field_live.gd:667 func efforts_known(of: Dictionary, ways: Dictionary) -> void
godot/scripts/field/field_live.gd:677 func day_plan_due() -> bool
godot/scripts/field/field_live.gd:684 func live_plan(tid: int) -> Dictionary
godot/scripts/field/field_live.gd:693 func _plan_ready(tid: int) -> void
godot/scripts/field/field_live.gd:706 func _live_plan_of(tid: int, out: Dictionary, breathe: Callable) -> void
godot/scripts/field/field_live.gd:963 func _lay_stores(tid: int, w: Dictionary, plan: Dictionary, idx: Array, key_of: Callable, at_key: Dictionary, eff: Callable, carts: bool, breathe: Callable) -> void
godot/scripts/field/field_live.gd:1078 func _lay_choices(tid: int, plan: Dictionary, at_key: Dictionary) -> void
godot/scripts/field/field_live.gd:1102 func lay_who(tid: int, _plan: Dictionary, W: Dictionary, a: Vector2, b: Vector2) -> void
godot/scripts/field/field_live.gd:1115 func _lay_salting(tid: int, plan: Dictionary, at_key: Dictionary) -> void
godot/scripts/field/field_live.gd:1140 func _stands(place: String) -> bool
godot/scripts/field/field_live.gd:1157 func _live_near(tid: int, plan: Dictionary, stall_keys: Array, at_key: Dictionary, eff: Callable, carts: bool, breathe: Callable) -> void
godot/scripts/field/field_live.gd:1186 func angling() -> Angling
godot/scripts/field/field_live.gd:1194 func tuna_more(w: Dictionary, hid: String) -> int
godot/scripts/field/field_live.gd:1199 func _way_eff(a: Vector2, b: Vector2, eff: Callable) -> float
godot/scripts/field/field_live.gd:1206 static func _eff_key(a: Vector2, b: Vector2) -> String
godot/scripts/field/field_live.gd:1211 func _cart_eff(a: Vector2, b: Vector2) -> float
godot/scripts/field/field_live.gd:1221 func _live_plan_foods(tid: int, w: Dictionary, plan: Dictionary, idx: Array, key_of: Callable, at_key: Dictionary, at_of: Dictionary, eff: Callable, breathe: Callable, taken := {}) -> void
godot/scripts/field/field_live.gd:1378 func live_porters(w: Dictionary) -> int
godot/scripts/field/field_live.gd:1384 func _live_plan_town(tid: int, w: Dictionary, plan: Dictionary, idx: Array, key_of: Callable, at_key: Dictionary) -> void
godot/scripts/field/field_live.gd:1430 func _live_caps(tid: int, w: Dictionary, idx: Array, key_of: Callable) -> Dictionary
godot/scripts/field/field_live.gd:1450 func _live_marks(F: Dictionary, tid: int, key := "fish") -> void
godot/scripts/field/field_live.gd:1539 func ship_brings(tid: int) -> Dictionary
godot/scripts/field/field_live.gd:1547 func lands_soon(tid: int, key: String) -> Array
godot/scripts/field/field_live.gd:1575 func live_spot(key: String, T: Dictionary)
godot/scripts/field/field_live.gd:1600 func live_replan(tid: int) -> void
godot/scripts/field/field_live.gd:1611 func gatherers(tid: int) -> Array
godot/scripts/field/field_live.gd:1639 func live_look() -> void
godot/scripts/field/field_live.gd:1651 func look_on() -> void
godot/scripts/field/field_live.gd:1662 func _place_gone(i: int) -> void
godot/scripts/field/field_live.gd:1704 func _say_gone(nm: String, moved: Dictionary, lost: Dictionary, stored: bool) -> void
godot/scripts/field/field_live.gd:1722 func moving_on(ln: Dictionary, on_the_way: Dictionary) -> bool
godot/scripts/field/field_live.gd:1733 func moving_ends() -> Dictionary
godot/scripts/field/field_live.gd:1757 func gather_now(good: String) -> Array
godot/scripts/field/field_live.gd:1775 func live_hour() -> float
godot/scripts/field/field_live.gd:1782 func live_tick(new_day: bool, only := -1) -> void
godot/scripts/field/field_live.gd:1793 func plans_ahead() -> bool
godot/scripts/field/field_live.gd:1808 func _live_plans_ahead(in_a_pause := false) -> bool
godot/scripts/field/field_live.gd:1869 func _harbour_first() -> bool
godot/scripts/field/field_live.gd:1880 func _live_key() -> String
godot/scripts/field/field_live.gd:1890 func _fish_berths() -> int
godot/scripts/field/field_live.gd:1911 func _dawn_evening(tid: int) -> void
godot/scripts/field/field_live.gd:1934 func _dawn_plan(tid: int) -> void
godot/scripts/field/field_live.gd:1953 func _plan_in_parts(tid: int, until: int, look := false) -> bool
godot/scripts/field/field_live.gd:1973 func _dawn_day(tid: int) -> void
godot/scripts/field/field_live.gd:1988 func _dawn_on() -> Array
godot/scripts/field/field_live.gd:1992 func _dawn_begin(tid: int, out: Dictionary) -> void
godot/scripts/field/field_live.gd:2016 func _look_on(look: Dictionary) -> void
godot/scripts/field/field_live.gd:2026 func _look_off(look: Dictionary) -> void
godot/scripts/field/field_live.gd:2037 func _live_tick(new_day: bool, only := -1) -> void
godot/scripts/field/field_live.gd:2073 func _live_kept(tid: int, given: Dictionary, idx: Array) -> Array
godot/scripts/field/field_live.gd:2091 func _live_hours(tid: int, T: Dictionary, hour: float) -> void
```

## godot/scripts/field/field_piazzas.gd
52.4 KB, 1069 lines. The field: the piazzas, drawn (S2, out of field_drawing.gd). Their floors, gates and tracks, the kerb, walls and steps of a levelled one, and the hill cut away for it.
```
godot/scripts/field/field_piazzas.gd:13 func _draw_piazza_model(root: Node3D, s: Dictionary, lvl: int) -> void
godot/scripts/field/field_piazzas.gd:80 func _paving_mat(lvl: int, apron: bool) -> ShaderMaterial
godot/scripts/field/field_piazzas.gd:103 func _floor_mat(lvl: int, apron: bool, kind := "", tread := false, s: Dictionary = {}) -> ShaderMaterial
godot/scripts/field/field_piazzas.gd:128 func stone_floors_reset() -> void
godot/scripts/field/field_piazzas.gd:147 func piazza_gates(s: Dictionary) -> Array
godot/scripts/field/field_piazzas.gd:184 func _floor_tracks(m: ShaderMaterial, s: Dictionary) -> void
godot/scripts/field/field_piazzas.gd:199 func floor_tracks_refresh() -> void
godot/scripts/field/field_piazzas.gd:209 func _land_before(at: Vector2, R: float) -> Callable
godot/scripts/field/field_piazzas.gd:225 func pad_fronts(s: Dictionary, finished := 1) -> Array
godot/scripts/field/field_piazzas.gd:279 func fronts_changed() -> void
godot/scripts/field/field_piazzas.gd:287 func fronts_sig(finished := 1) -> int
godot/scripts/field/field_piazzas.gd:297 func apron_y(p: Vector2) -> float
godot/scripts/field/field_piazzas.gd:325 func front_y(at: Vector2, y: float, f: Dictionary, p: Vector2) -> float
godot/scripts/field/field_piazzas.gd:338 func _draw_pad(pm: MeshBuilder, s: Dictionary, off: Vector3, root: Node3D) -> bool
godot/scripts/field/field_piazzas.gd:498 func _rim_kinds(met: Meets, me: int, at: Vector2, turns: PackedFloat32Array) -> Array
godot/scripts/field/field_piazzas.gd:528 func _skirt(met: Meets, me: int, p: Vector2, out: Vector2) -> float
godot/scripts/field/field_piazzas.gd:536 func pad_turns(segs: int, fronts: Array) -> PackedFloat32Array
godot/scripts/field/field_piazzas.gd:553 func _back_to(rim: PackedVector2Array, p: Vector2, out: Vector2) -> Vector2
godot/scripts/field/field_piazzas.gd:568 func _pad_stones(s: Dictionary, root: Node3D, off: Vector3, rim_pt: PackedVector2Array, rim_g: PackedFloat32Array, rim_kind: PackedInt32Array, flights: Array, legs := {}, ends := [], blocks := []) -> bool
godot/scripts/field/field_piazzas.gd:714 func cut_check() -> Array
godot/scripts/field/field_piazzas.gd:766 func _cut_lanes(me: int) -> bool
godot/scripts/field/field_piazzas.gd:833 func _cut_pads(me: int) -> bool
godot/scripts/field/field_piazzas.gd:948 func _edge_stones(s: Dictionary, root: Node3D, r_out: float, skm: float) -> void
godot/scripts/field/field_piazzas.gd:974 func _draw_well(root: Node3D, s: Dictionary, lvl: int, with_well := true) -> bool
godot/scripts/field/field_piazzas.gd:1059 func _well_floor_mat(lvl: int, s: Dictionary) -> ShaderMaterial
```

## godot/scripts/field/field_placing.gd
72.9 KB, 1458 lines. The field: placing and taking away (S2, out of plot_field.gd). Buildings and their ghost, piazzas and their levels, piazzettas, the olive press, and the boats' ways that come with them.
```
godot/scripts/field/field_placing.gd:14 func fishing_day() -> FishingDay
godot/scripts/field/field_placing.gd:24 func boat_ways() -> BoatWays
godot/scripts/field/field_placing.gd:32 func _fishing_boat(key: String, sp: Dictionary, hid: String, big: bool, night: bool, hull: Array, pick: int) -> Node3D
godot/scripts/field/field_placing.gd:64 func route_ends() -> Array
godot/scripts/field/field_placing.gd:83 func level_heights(at: Vector2) -> Array
godot/scripts/field/field_placing.gd:88 func level_cost(at: Vector2, y := NAN) -> int
godot/scripts/field/field_placing.gd:96 func sync_pads() -> void
godot/scripts/field/field_placing.gd:131 func pad_of(at: Vector2, y: float, sh := PackedVector2Array()) -> Dictionary
godot/scripts/field/field_placing.gd:147 func piazza_entrances(s: Dictionary) -> Array
godot/scripts/field/field_placing.gd:173 func entrance_lead(p: Vector2, cart: bool) -> Dictionary
godot/scripts/field/field_placing.gd:207 func piazza_ents(s: Dictionary, came := []) -> Array
godot/scripts/field/field_placing.gd:215 func _shape_piazzas() -> void
godot/scripts/field/field_placing.gd:265 func piazza_met(base: PackedVector2Array, at: Vector2, ents: Array) -> Array
godot/scripts/field/field_placing.gd:281 func _set_piazza_fronts() -> void
godot/scripts/field/field_placing.gd:327 func _ramp_ground() -> Array
godot/scripts/field/field_placing.gd:332 func piazza_lanes() -> Array
godot/scripts/field/field_placing.gd:346 func enlarge_piazza(s: Dictionary) -> String
godot/scripts/field/field_placing.gd:392 func nudge_piazza(s: Dictionary, up: bool) -> String
godot/scripts/field/field_placing.gd:417 func trade_ship_way(tid: int) -> Dictionary
godot/scripts/field/field_placing.gd:452 func fish_hours() -> Dictionary
godot/scripts/field/field_placing.gd:470 func boat_hours(boat: Node3D, S0: Dictionary, ways := true) -> Dictionary
godot/scripts/field/field_placing.gd:481 func boat_turn(boat: Node3D) -> float
godot/scripts/field/field_placing.gd:490 func springs() -> Array
godot/scripts/field/field_placing.gd:501 func _well_ground(at: Vector2) -> String
godot/scripts/field/field_placing.gd:522 func place_service(kind: String, at: Vector2, take_plots := false, dry := false) -> String
godot/scripts/field/field_placing.gd:535 func _place_service(kind: String, at: Vector2, take_plots := false, dry := false) -> String
godot/scripts/field/field_placing.gd:870 func second_town(at: Vector2) -> Dictionary
godot/scripts/field/field_placing.gd:879 func _update_ghost() -> void
godot/scripts/field/field_placing.gd:940 func place_spot(kind: String, at: Vector2) -> Vector2
godot/scripts/field/field_placing.gd:969 func dry_quay_under(kind: String, at: Vector2) -> bool
godot/scripts/field/field_placing.gd:975 func _place_spot(kind: String, at: Vector2) -> Vector2
godot/scripts/field/field_placing.gd:1016 static func whole_building(kind: String) -> bool
godot/scripts/field/field_placing.gd:1022 func approved_under(sq: Array) -> Array
godot/scripts/field/field_placing.gd:1031 func _named_places() -> Array
godot/scripts/field/field_placing.gd:1041 func _save_services() -> void
godot/scripts/field/field_placing.gd:1058 func _service_km() -> Dictionary
godot/scripts/field/field_placing.gd:1070 func placed_at(at: Vector2, that := {}) -> int
godot/scripts/field/field_placing.gd:1100 func cannot_remove(i: int) -> String
godot/scripts/field/field_placing.gd:1131 func ask_remove(at: Vector2, that := {}, after := Callable()) -> bool
godot/scripts/field/field_placing.gd:1151 func remove_service(at: Vector2, that := {}) -> bool
godot/scripts/field/field_placing.gd:1251 func piazzetta_plan(poly: PackedVector2Array) -> Dictionary
godot/scripts/field/field_placing.gd:1342 static func piazzetta_price(plan: Dictionary) -> String
godot/scripts/field/field_placing.gd:1354 func place_piazzetta(poly: PackedVector2Array) -> String
godot/scripts/field/field_placing.gd:1384 func piazzetta_again() -> bool
godot/scripts/field/field_placing.gd:1395 func _piazzetta_click() -> void
godot/scripts/field/field_placing.gd:1433 func presses() -> PressYard
godot/scripts/field/field_placing.gd:1439 func press_hover(h) -> void
godot/scripts/field/field_placing.gd:1451 func press_click(h) -> void
```

## godot/scripts/field/field_plots.gd
76.3 KB, 2105 lines. The field: plots by the player's hand (S2, out of plot_field.gd). Asking for plots, changing them, painting on houses, drawn plots, country cottages.
```
godot/scripts/field/field_plots.gd:13 func _plot_spots(plan: Array) -> Dictionary
godot/scripts/field/field_plots.gd:21 func follow_plots(moved: Dictionary) -> void
godot/scripts/field/field_plots.gd:34 func _by_site(h: Dictionary) -> bool
godot/scripts/field/field_plots.gd:41 func _keep_clear(list: Array) -> Array
godot/scripts/field/field_plots.gd:78 func _drop_plots(list: Array, gone: Dictionary, count: bool) -> Array
godot/scripts/field/field_plots.gd:104 func _plan_fixed() -> Array
godot/scripts/field/field_plots.gd:114 func _after_plan() -> void
godot/scripts/field/field_plots.gd:135 func ask_line(at: Vector2, to = null) -> Dictionary
godot/scripts/field/field_plots.gd:157 func ask_drag_to(at: Vector2) -> void
godot/scripts/field/field_plots.gd:163 func ask_drop(at: Vector2) -> void
godot/scripts/field/field_plots.gd:180 func ask_click(at: Vector2) -> void
godot/scripts/field/field_plots.gd:202 func _ask(st: Dictionary) -> void
godot/scripts/field/field_plots.gd:230 func _ask_say(t: String) -> void
godot/scripts/field/field_plots.gd:238 func ask_clear() -> void
godot/scripts/field/field_plots.gd:245 func _ask_lines() -> void
godot/scripts/field/field_plots.gd:255 func asked_only(list: Array) -> Array
godot/scripts/field/field_plots.gd:278 func _own_lane(h: Dictionary) -> PackedVector2Array
godot/scripts/field/field_plots.gd:284 func plot_town(h: Dictionary, wells := []) -> int
godot/scripts/field/field_plots.gd:296 func replan_plots() -> void
godot/scripts/field/field_plots.gd:334 func edit_can_pick(h: Dictionary) -> bool
godot/scripts/field/field_plots.gd:339 func edit_plot_at(at: Vector2)
godot/scripts/field/field_plots.gd:350 func edit_picked() -> Array
godot/scripts/field/field_plots.gd:365 func _edit_others(mine: Array) -> Array
godot/scripts/field/field_plots.gd:381 func edit_why(h: Dictionary, poly: Array, also_mine: Array = []) -> String
godot/scripts/field/field_plots.gd:388 func edit_click(at: Vector2) -> void
godot/scripts/field/field_plots.gd:403 func edit_grab(screen: Vector2) -> void
godot/scripts/field/field_plots.gd:423 func edit_drag_to(at: Vector2) -> void
godot/scripts/field/field_plots.gd:436 func edit_drop() -> void
godot/scripts/field/field_plots.gd:457 func edit_reshape(h: Dictionary, poly: Array) -> String
godot/scripts/field/field_plots.gd:474 func edit_merge_why() -> String
godot/scripts/field/field_plots.gd:482 func edit_merge() -> String
godot/scripts/field/field_plots.gd:504 func edit_recut_why(step: int) -> String
godot/scripts/field/field_plots.gd:514 func _edit_recut_plan(step: int) -> Dictionary
godot/scripts/field/field_plots.gd:527 func edit_recut(step: int) -> String
godot/scripts/field/field_plots.gd:544 func edit_delete() -> int
godot/scripts/field/field_plots.gd:558 func edit_undo() -> bool
godot/scripts/field/field_plots.gd:570 func edit_approve() -> int
godot/scripts/field/field_plots.gd:600 func edit_restore() -> bool
godot/scripts/field/field_plots.gd:613 func edit_key() -> String
godot/scripts/field/field_plots.gd:626 func _plan_key() -> String
godot/scripts/field/field_plots.gd:638 func plan_stale() -> bool
godot/scripts/field/field_plots.gd:646 func paint_flush() -> void
godot/scripts/field/field_plots.gd:653 func _paint(shift: bool) -> void
godot/scripts/field/field_plots.gd:678 func paint_use() -> void
godot/scripts/field/field_plots.gd:696 func end_stroke() -> String
godot/scripts/field/field_plots.gd:720 func cottages_of(s: Dictionary) -> Array
godot/scripts/field/field_plots.gd:726 func _grow_cottages() -> int
godot/scripts/field/field_plots.gd:752 func _cot_stand(h: Dictionary, s: Dictionary) -> void
godot/scripts/field/field_plots.gd:766 func _cottages_ahead(breathe: Callable) -> void
godot/scripts/field/field_plots.gd:780 func _cot_cisterns() -> Array
godot/scripts/field/field_plots.gd:788 func _cot_ask(s: Dictionary) -> Dictionary
godot/scripts/field/field_plots.gd:841 func _drop_cottages(s: Dictionary) -> void
godot/scripts/field/field_plots.gd:864 func zd_on() -> bool
godot/scripts/field/field_plots.gd:869 func _zd_ppm(at: Vector2) -> float
godot/scripts/field/field_plots.gd:881 func _zd_key() -> String
godot/scripts/field/field_plots.gd:886 func zd_rings() -> Array
godot/scripts/field/field_plots.gd:927 func zd_obstacles() -> Array
godot/scripts/field/field_plots.gd:965 func _zd_in_lane(p: Vector2)
godot/scripts/field/field_plots.gd:976 func _zd_snapped() -> Dictionary
godot/scripts/field/field_plots.gd:983 func _zd_dots() -> Array
godot/scripts/field/field_plots.gd:991 func _zd_screen(q: Vector2) -> Vector2
godot/scripts/field/field_plots.gd:1000 func zd_hit(sp: Vector2) -> Dictionary
godot/scripts/field/field_plots.gd:1025 func _zd_cursor(hand: bool) -> void
godot/scripts/field/field_plots.gd:1032 func zone_input(e: InputEvent) -> bool
godot/scripts/field/field_plots.gd:1095 func _zd_changed() -> void
godot/scripts/field/field_plots.gd:1105 func zd_click(sp: Vector2, go_on := false) -> void
godot/scripts/field/field_plots.gd:1140 func zd_zone_under(q: Vector2) -> int
godot/scripts/field/field_plots.gd:1149 func zd_right(key := false) -> void
godot/scripts/field/field_plots.gd:1167 func zd_escape() -> void
godot/scripts/field/field_plots.gd:1183 func zd_snap_toggle() -> void
godot/scripts/field/field_plots.gd:1190 func zd_undo() -> bool
godot/scripts/field/field_plots.gd:1199 func zd_redo() -> bool
godot/scripts/field/field_plots.gd:1210 func _zd_after_undo() -> void
godot/scripts/field/field_plots.gd:1221 func zd_ground_free(h: Dictionary, knew: Dictionary) -> bool
godot/scripts/field/field_plots.gd:1251 func zd_stands() -> Dictionary
godot/scripts/field/field_plots.gd:1263 func _lane_number(i: int) -> int
godot/scripts/field/field_plots.gd:1267 func _zd_say(t: String) -> void
godot/scripts/field/field_plots.gd:1275 func _zd_grab(sp: Vector2) -> void
godot/scripts/field/field_plots.gd:1298 func _zd_move_dot(sp: Dictionary) -> void
godot/scripts/field/field_plots.gd:1312 func _zd_drop() -> void
godot/scripts/field/field_plots.gd:1332 func _zd_outside(hp: PackedVector2Array, zp: PackedVector2Array) -> float
godot/scripts/field/field_plots.gd:1340 func zd_reshape(zid: int) -> void
godot/scripts/field/field_plots.gd:1387 func zd_finish() -> void
godot/scripts/field/field_plots.gd:1437 func zd_plan(ids: Array) -> String
godot/scripts/field/field_plots.gd:1454 func zd_plan_again() -> void
godot/scripts/field/field_plots.gd:1466 func zd_faces(z: Dictionary) -> Array
godot/scripts/field/field_plots.gd:1533 func _zd_plan_zone(zid: int, keep: Dictionary) -> Dictionary
godot/scripts/field/field_plots.gd:1621 func _zd_watch_camera() -> void
godot/scripts/field/field_plots.gd:1632 func zd_button_spot() -> Dictionary
godot/scripts/field/field_plots.gd:1671 func zd_spot_settled() -> bool
godot/scripts/field/field_plots.gd:1675 func _zd_spot_by(bb: Rect2, away := Vector2(-1e5, -1e5)) -> Vector2
godot/scripts/field/field_plots.gd:1690 func zd_switch(want_on: bool) -> void
godot/scripts/field/field_plots.gd:1708 func zd_ui_key() -> String
godot/scripts/field/field_plots.gd:1715 func zd_house_spot(pid: String) -> Dictionary
godot/scripts/field/field_plots.gd:1737 func _zd_list(zid: int) -> Array
godot/scripts/field/field_plots.gd:1747 func zd_reached(h: Dictionary, back := false) -> bool
godot/scripts/field/field_plots.gd:1770 func zd_approve(list: Array) -> String
godot/scripts/field/field_plots.gd:1812 func zd_approve_all() -> String
godot/scripts/field/field_plots.gd:1816 func zd_approve_one(pid: String) -> String
godot/scripts/field/field_plots.gd:1825 func zd_bin(pids: Array, empty_too := false) -> void
godot/scripts/field/field_plots.gd:1858 func zd_bin_all() -> void
godot/scripts/field/field_plots.gd:1862 func zd_bin_one(pid: String) -> void
godot/scripts/field/field_plots.gd:1867 func _zd_runs(zid: int) -> Array
godot/scripts/field/field_plots.gd:1883 func _zd_recut(zid: int, step: int) -> Dictionary
godot/scripts/field/field_plots.gd:1902 func zd_more_why(step: int) -> String
godot/scripts/field/field_plots.gd:1910 func zd_more(step: int) -> String
godot/scripts/field/field_plots.gd:1957 func _zd_pieces(zid: int) -> void
godot/scripts/field/field_plots.gd:1990 func zd_rotate() -> void
godot/scripts/field/field_plots.gd:2012 func _zd_roads_arrive() -> bool
godot/scripts/field/field_plots.gd:2039 func zd_can_rotate() -> bool
godot/scripts/field/field_plots.gd:2057 func _generate_near() -> void
```

## godot/scripts/field/field_routes.gd
83.9 KB, 1681 lines. The field: boats to other places (S2, out of field_harbour.gd). Outposts, founding and exploring, the routes between towns, the trading ship, and the ways by sea they all take.
```
godot/scripts/field/field_routes.gd:12 func outpost_resource(at: Vector2) -> Dictionary
godot/scripts/field/field_routes.gd:25 func outpost_ends(s: Dictionary) -> Array
godot/scripts/field/field_routes.gd:49 func outpost_metres(s: Dictionary) -> float
godot/scripts/field/field_routes.gd:55 func shipped_today(tid: int) -> Dictionary
godot/scripts/field/field_routes.gd:66 func outposts_day() -> String
godot/scripts/field/field_routes.gd:80 func camps_home() -> void
godot/scripts/field/field_routes.gd:122 func camp_waits(s: Dictionary) -> bool
godot/scripts/field/field_routes.gd:130 func _sail_outposts() -> void
godot/scripts/field/field_routes.gd:201 func sea_path(a: Vector2, b: Vector2) -> PackedVector2Array
godot/scripts/field/field_routes.gd:218 func boat_courses() -> Array
godot/scripts/field/field_routes.gd:224 func boat_ends() -> Array
godot/scripts/field/field_routes.gd:245 func _draw_courses() -> void
godot/scripts/field/field_routes.gd:267 func landing_for(site: Vector2, from: Vector2) -> Vector2
godot/scripts/field/field_routes.gd:291 func founding_sails(v: Dictionary) -> void
godot/scripts/field/field_routes.gd:312 func isle_name_at(at: Vector2) -> String
godot/scripts/field/field_routes.gd:320 func charted_at(at: Vector2) -> bool
godot/scripts/field/field_routes.gd:326 func uncharted() -> Array
godot/scripts/field/field_routes.gd:339 func cast_off_at(tid: int, to: Vector2) -> Vector2
godot/scripts/field/field_routes.gd:391 func _lay_at(_tid: int, key: String) -> Dictionary
godot/scripts/field/field_routes.gd:397 func _from_mooring(v: Dictionary, sp: Dictionary) -> void
godot/scripts/field/field_routes.gd:412 func _open_way(a: Vector2, b: Vector2) -> PackedVector2Array
godot/scripts/field/field_routes.gd:418 func explore_way(tid: int, isle: String) -> Dictionary
godot/scripts/field/field_routes.gd:442 func _way_home(t: Dictionary, from: Vector2) -> PackedVector2Array
godot/scripts/field/field_routes.gd:451 func turn_home(t: Dictionary, since := 0.0) -> void
godot/scripts/field/field_routes.gd:465 func cannot_sail(tid: int, boat: String) -> String
godot/scripts/field/field_routes.gd:470 func _own_way(from: Vector2, points: PackedVector2Array) -> PackedVector2Array
godot/scripts/field/field_routes.gd:481 func _own_reach(way: PackedVector2Array, free: float) -> Array
godot/scripts/field/field_routes.gd:487 func _own_trip(t: Dictionary, way: PackedVector2Array, free: float) -> void
godot/scripts/field/field_routes.gd:510 func sail_out(tid: int, boat: String, points: PackedVector2Array) -> String
godot/scripts/field/field_routes.gd:541 func sail_on(t: Dictionary, points: PackedVector2Array) -> String
godot/scripts/field/field_routes.gd:564 func sail_home(t: Dictionary) -> void
godot/scripts/field/field_routes.gd:582 func _look_out() -> void
godot/scripts/field/field_routes.gd:610 func explore(tid: int, isle: String, boat: String) -> String
godot/scripts/field/field_routes.gd:649 func charts_day() -> String
godot/scripts/field/field_routes.gd:679 func voyages_landed(parts := false) -> String
godot/scripts/field/field_routes.gd:729 func _town_founded(s: Dictionary, from: int, parts := false) -> String
godot/scripts/field/field_routes.gd:747 func _since_step() -> float
godot/scripts/field/field_routes.gd:752 func _sail_voyages() -> void
godot/scripts/field/field_routes.gd:840 func _anchored(node: Node3D, v: Dictionary, off_: String) -> void
godot/scripts/field/field_routes.gd:856 func _sail_colours(model: String, owner: String, number := 0) -> Dictionary
godot/scripts/field/field_routes.gd:861 func _moored_colours(model: String, e: Dictionary, nth: int) -> Dictionary
godot/scripts/field/field_routes.gd:867 func _show_cargo(boat: Node3D, model: String, cargo: Dictionary, fishes := false) -> void
godot/scripts/field/field_routes.gd:901 func _berthed(node: Node3D, key: String, t: Transform3D, since := INF, stay := 0.0, pier := false, came := false, more := {}) -> void
godot/scripts/field/field_routes.gd:933 func _hoist_late() -> HoistShow.Late
godot/scripts/field/field_routes.gd:942 func _move_settlers(usable: Array) -> void
godot/scripts/field/field_routes.gd:976 func live_held(tid: int, good: String) -> int
godot/scripts/field/field_routes.gd:987 func _put_by(tid: int, good: String) -> int
godot/scripts/field/field_routes.gd:991 func routes_day() -> String
godot/scripts/field/field_routes.gd:1051 func end_route(r: Dictionary) -> void
godot/scripts/field/field_routes.gd:1076 func route_now(r: Dictionary) -> Dictionary
godot/scripts/field/field_routes.gd:1111 func route_more(r: Dictionary) -> String
godot/scripts/field/field_routes.gd:1127 func send_once(tid: int, P: Dictionary, opts: Dictionary, prefer := "") -> Dictionary
godot/scripts/field/field_routes.gd:1143 func outpost_now(s: Dictionary) -> Dictionary
godot/scripts/field/field_routes.gd:1163 static func _first_of(c: PackedVector2Array, share: float) -> PackedVector2Array
godot/scripts/field/field_routes.gd:1176 func plan_routes(only := {}) -> void
godot/scripts/field/field_routes.gd:1200 func _route_course(r: Dictionary) -> PackedVector2Array
godot/scripts/field/field_routes.gd:1216 func _routes_ashore(phase: float, parts := false) -> void
godot/scripts/field/field_routes.gd:1224 func _route_ashore(r: Dictionary, parts := false) -> void
godot/scripts/field/field_routes.gd:1230 func _route_landed_at_once(r: Dictionary, parts := false) -> void
godot/scripts/field/field_routes.gd:1245 func town_sites() -> Dictionary
godot/scripts/field/field_routes.gd:1253 func site_name(tid: int) -> String
godot/scripts/field/field_routes.gd:1258 func site_wants(tid: int) -> String
godot/scripts/field/field_routes.gd:1263 func site_wants_left(tid: int) -> Dictionary
godot/scripts/field/field_routes.gd:1281 func site_wants_line(tid: int) -> String
godot/scripts/field/field_routes.gd:1289 func can_beach(tid: int) -> bool
godot/scripts/field/field_routes.gd:1307 func _sail_route_boats() -> void
godot/scripts/field/field_routes.gd:1495 func _dock_of(tid: int)
godot/scripts/field/field_routes.gd:1509 func has_trade_post(tid: int) -> bool
godot/scripts/field/field_routes.gd:1518 func trade_post_day(tid: int) -> String
godot/scripts/field/field_routes.gd:1544 func size_ship(tid: int) -> void
godot/scripts/field/field_routes.gd:1554 func ship_waits(tid: int) -> bool
godot/scripts/field/field_routes.gd:1559 func _ship_way(tid: int) -> Dictionary
godot/scripts/field/field_routes.gd:1573 func _sail_trade_ships() -> void
```

## godot/scripts/field/field_screens.gd
88.6 KB, 1508 lines. The field: screens (F3). The top bar, the panel of buttons, the hints and the words that the player reads; the questions that the game asks.
```
godot/scripts/field/field_screens.gd:69 func water_shown() -> bool
godot/scripts/field/field_screens.gd:74 func well_shown() -> String
godot/scripts/field/field_screens.gd:83 func water_hint(at: Vector2) -> String
godot/scripts/field/field_screens.gd:99 func shown() -> Dictionary
godot/scripts/field/field_screens.gd:106 func shown_fams() -> Array
godot/scripts/field/field_screens.gd:113 func shown_trade() -> Dictionary
godot/scripts/field/field_screens.gd:120 func show_town(tid: int, jump := false) -> void
godot/scripts/field/field_screens.gd:137 func _group_test_switches() -> void
godot/scripts/field/field_screens.gd:164 func bar_promised(tid: int) -> Dictionary
godot/scripts/field/field_screens.gd:171 func edit_hint() -> String
godot/scripts/field/field_screens.gd:182 func promised_places(tid: int) -> Array
godot/scripts/field/field_screens.gd:203 func food_panel_lines(tid: int) -> Array
godot/scripts/field/field_screens.gd:248 func food_at_home(tid: int) -> Array
godot/scripts/field/field_screens.gd:269 func _short_yesterday(tid: int, key: String) -> bool
godot/scripts/field/field_screens.gd:279 func used_goods(tid: int, only_fuel := false) -> Array
godot/scripts/field/field_screens.gd:300 func track_trip_words(at: Vector2, here: String) -> PackedStringArray
godot/scripts/field/field_screens.gd:323 func track_facts(tid: int, key: String) -> Dictionary
godot/scripts/field/field_screens.gd:446 func bar_facts(tid: int) -> Dictionary
godot/scripts/field/field_screens.gd:565 func home_lack(tid: int) -> Dictionary
godot/scripts/field/field_screens.gd:574 static func _cap1(t: String) -> String
godot/scripts/field/field_screens.gd:578 func route_lines(r: Dictionary, names: Dictionary) -> String
godot/scripts/field/field_screens.gd:626 func show_frame_time() -> bool
godot/scripts/field/field_screens.gd:643 func _frame_time(delta: float) -> void
godot/scripts/field/field_screens.gd:657 func _households_panel() -> void
godot/scripts/field/field_screens.gd:664 func second_question(kind: String, at: Vector2) -> Dictionary
godot/scripts/field/field_screens.gd:680 func answer_second(at: Vector2, choice: String) -> String
godot/scripts/field/field_screens.gd:686 func _over_sea(spot: Vector2) -> bool
godot/scripts/field/field_screens.gd:707 func _ask_second(spot: Vector2) -> void
godot/scripts/field/field_screens.gd:744 func _close_second() -> void
godot/scripts/field/field_screens.gd:751 func shown_room() -> int
godot/scripts/field/field_screens.gd:755 func shown_waiting() -> int
godot/scripts/field/field_screens.gd:760 func wood_lines() -> String
godot/scripts/field/field_screens.gd:775 func stone_lines() -> String
godot/scripts/field/field_screens.gd:788 func fish_lines() -> String
godot/scripts/field/field_screens.gd:818 func good_lines(good: String) -> String
godot/scripts/field/field_screens.gd:850 func shown_stock() -> Dictionary
godot/scripts/field/field_screens.gd:855 func other_goods_lines() -> String
godot/scripts/field/field_screens.gd:864 func other_food_lines() -> String
godot/scripts/field/field_screens.gd:873 func approval_facts(tid: int) -> Dictionary
godot/scripts/field/field_screens.gd:894 func shown_approval() -> Dictionary
godot/scripts/field/field_screens.gd:902 func set_speed(id: String) -> void
godot/scripts/field/field_screens.gd:917 func pause_or_go() -> void
godot/scripts/field/field_screens.gd:922 func arrivals_line() -> String
godot/scripts/field/field_screens.gd:948 static func pace_word(rate: float) -> String
godot/scripts/field/field_screens.gd:952 func stroke_text() -> String
godot/scripts/field/field_screens.gd:960 func _drawn_box(n: Node) -> AABB
godot/scripts/field/field_screens.gd:977 func _button(parent: Control, text: String, tip: String, action: Callable) -> Button
godot/scripts/field/field_screens.gd:988 func _ui() -> void
godot/scripts/field/field_screens.gd:1316 func how_to_play() -> String
godot/scripts/field/field_screens.gd:1321 func terraces_next() -> String
godot/scripts/field/field_screens.gd:1342 func terraces_growing() -> Dictionary
godot/scripts/field/field_screens.gd:1355 func plots_line() -> String
godot/scripts/field/field_screens.gd:1361 func plots_of(tid: int) -> Array
godot/scripts/field/field_screens.gd:1368 func tool_hint() -> String
godot/scripts/field/field_screens.gd:1435 func _status() -> void
godot/scripts/field/field_screens.gd:1491 func zd_hint() -> String
```

## godot/scripts/field/field_shore.gd
54.5 KB, 1154 lines. The field: breakwalls and boat ramps (ARCH2, out of field_harbour.gd). Where they fit, how they are drawn and built up, and the Breakwall tool.
```
godot/scripts/field/field_shore.gd:16 func ramp_out(at: Vector2, dir: Vector2) -> float
godot/scripts/field/field_shore.gd:31 func ramp_spot(p: Vector2, dir: Vector2, s := {}) -> Vector2
godot/scripts/field/field_shore.gd:62 func _ramp_room(at: Vector2, dir: Vector2, out: float, s: Dictionary) -> bool
godot/scripts/field/field_shore.gd:92 func ramps_out() -> void
godot/scripts/field/field_shore.gd:120 static func dock_length() -> float
godot/scripts/field/field_shore.gd:132 func draw_wall_works(whole: Node3D, s: Dictionary) -> WallLaying
godot/scripts/field/field_shore.gd:157 func wall_works_way(s: Dictionary) -> Dictionary
godot/scripts/field/field_shore.gd:162 func wall_works_over(s: Dictionary) -> void
godot/scripts/field/field_shore.gd:169 func _wall_joined(s: Dictionary, line: PackedVector2Array) -> Array
godot/scripts/field/field_shore.gd:180 func _lay_wall(laid: Node3D, line: PackedVector2Array, side: float, joined: Array, way: Dictionary, from_it: Array, works := []) -> void
godot/scripts/field/field_shore.gd:186 func _draw_breakwall(root: Node3D, s: Dictionary) -> void
godot/scripts/field/field_shore.gd:243 func _warm_setts(slip: Node3D) -> void
godot/scripts/field/field_shore.gd:258 func _ramp_run(s: Dictionary) -> Dictionary
godot/scripts/field/field_shore.gd:264 func _ramp_run_new(s: Dictionary) -> Dictionary
godot/scripts/field/field_shore.gd:335 func _ramp_new(root: Node3D, s: Dictionary, deck: float) -> void
godot/scripts/field/field_shore.gd:361 func _lip_open(r: Dictionary, ground: Callable) -> bool
godot/scripts/field/field_shore.gd:377 func _lip_free(p: Vector2) -> bool
godot/scripts/field/field_shore.gd:383 func draw_ramp_works(whole: Node3D, s: Dictionary) -> RampLaying
godot/scripts/field/field_shore.gd:411 static func height_raw_at(p: Vector2) -> float
godot/scripts/field/field_shore.gd:416 func _lay_ramp(node: Node3D, s: Dictionary, r: Dictionary, deck: float, open_end := false, works: RampLaying = null) -> void
godot/scripts/field/field_shore.gd:669 func _hold_laid() -> Node3D
godot/scripts/field/field_shore.gd:683 func _ramp_stone(root: Node3D, deck: float) -> void
godot/scripts/field/field_shore.gd:768 func wall_start(at: Vector2)
godot/scripts/field/field_shore.gd:793 func wall_drawing() -> bool
godot/scripts/field/field_shore.gd:798 func wall_line(to := Vector2.INF) -> Array
godot/scripts/field/field_shore.gd:805 func wall_here() -> Vector2
godot/scripts/field/field_shore.gd:815 func wall_check(pts: Array, clicks := []) -> String
godot/scripts/field/field_shore.gd:853 func wall_short(pts: Array) -> String
godot/scripts/field/field_shore.gd:862 func wall_shuts(pts: Array) -> bool
godot/scripts/field/field_shore.gd:867 static func pier_berth(s: Dictionary) -> Vector2
godot/scripts/field/field_shore.gd:872 func sea_shut_by(shapes: Array, wall := false) -> bool
godot/scripts/field/field_shore.gd:916 func _wall_click() -> void
godot/scripts/field/field_shore.gd:957 func _wall_key(line: Array) -> int
godot/scripts/field/field_shore.gd:962 func wall_finish() -> bool
godot/scripts/field/field_shore.gd:1023 func _built_out(s: Dictionary) -> void
godot/scripts/field/field_shore.gd:1032 func _wall_tint_make() -> void
godot/scripts/field/field_shore.gd:1066 func wall_undo() -> bool
godot/scripts/field/field_shore.gd:1078 func wall_again() -> bool
godot/scripts/field/field_shore.gd:1091 func _wall_preview(mb: MeshBuilder) -> void
godot/scripts/field/field_shore.gd:1144 func _ramp_way_y(s: Dictionary, p: Vector2) -> float
```

## godot/scripts/field/field_walks.gd
66.3 KB, 1514 lines. The field: walking (S2, out of plot_field.gd). The one walking map and what stands in the way on it, the height of whatever somebody stands on, the heights of lanes and floors,
```
godot/scripts/field/field_walks.gd:11 static func on_maps(p: Vector2) -> bool
godot/scripts/field/field_walks.gd:33 func _walk_marks() -> int
godot/scripts/field/field_walks.gd:40 func services_still() -> Array
godot/scripts/field/field_walks.gd:47 func pads_still() -> Array
godot/scripts/field/field_walks.gd:54 func harbour_sites() -> HarbourSiteView
godot/scripts/field/field_walks.gd:60 func _stand(list: Array) -> void
godot/scripts/field/field_walks.gd:65 func walk_facts() -> Dictionary
godot/scripts/field/field_walks.gd:102 func _forget_ways(blocks: Array) -> void
godot/scripts/field/field_walks.gd:114 func walk_map(on: Households = null) -> Households
godot/scripts/field/field_walks.gd:122 func _hh_lanes(piers := true) -> Array
godot/scripts/field/field_walks.gd:181 static func _all_ramp(n: int) -> PackedByteArray
godot/scripts/field/field_walks.gd:189 func _lanes_open() -> int
godot/scripts/field/field_walks.gd:197 func feet() -> FootWays
godot/scripts/field/field_walks.gd:204 static func ramp_joins_on() -> bool
godot/scripts/field/field_walks.gd:217 func ramp_joins() -> Dictionary
godot/scripts/field/field_walks.gd:264 func houses_near(at: Vector2, far: float) -> int
godot/scripts/field/field_walks.gd:273 func ramp_join_at(at: Vector2, dir: Vector2, own := {}, only_flat := false) -> Dictionary
godot/scripts/field/field_walks.gd:314 func ramp_stand(at: Vector2, within: float, own := {}) -> Array
godot/scripts/field/field_walks.gd:335 func _hh_services() -> Array
godot/scripts/field/field_walks.gd:366 func stand_y(p: Vector2) -> float
godot/scripts/field/field_walks.gd:375 func pad_stairs(s: Dictionary) -> Array
godot/scripts/field/field_walks.gd:383 func pad_flights_all(s: Dictionary) -> Array
godot/scripts/field/field_walks.gd:409 func pad_flight_places(s: Dictionary, rim := PackedVector2Array()) -> Array
godot/scripts/field/field_walks.gd:416 func _flight_tops(s: Dictionary, pins: Array, edge := PackedVector2Array()) -> Array
godot/scripts/field/field_walks.gd:456 func flight_down(y: float, top: Vector2, way: Vector2) -> Array
godot/scripts/field/field_walks.gd:470 func _ramp_takes(at: Vector2, top: Vector2, out: Vector2) -> bool
godot/scripts/field/field_walks.gd:488 func shut_in_by(new: Dictionary, shape: Array) -> String
godot/scripts/field/field_walks.gd:534 func ground_blocks(at: Vector2, far: float) -> Array
godot/scripts/field/field_walks.gd:596 func water_efforts(spots: Array, held: Array = [], free := false) -> Array
godot/scripts/field/field_walks.gd:614 func _water_held(list: Array) -> Array
godot/scripts/field/field_walks.gd:631 func _keep_watered(list: Array) -> Array
godot/scripts/field/field_walks.gd:693 func _marks_key() -> String
godot/scripts/field/field_walks.gd:697 func water_marks_now() -> Array
godot/scripts/field/field_walks.gd:714 func _marks_find(breathe: Callable) -> void
godot/scripts/field/field_walks.gd:782 func _marks_ahead() -> void
godot/scripts/field/field_walks.gd:803 func breakwalls() -> BreakwallWay
godot/scripts/field/field_walks.gd:810 func wall_side(pts: PackedVector2Array) -> float
godot/scripts/field/field_walks.gd:829 static func forget_heights() -> void
godot/scripts/field/field_walks.gd:837 func on_new_ground(r: Rect2) -> void
godot/scripts/field/field_walks.gd:898 func _lane_heights() -> void
godot/scripts/field/field_walks.gd:924 func lanes_moved_up(were: Array) -> void
godot/scripts/field/field_walks.gd:963 func outlines() -> Meets
godot/scripts/field/field_walks.gd:979 func meets() -> Meets
godot/scripts/field/field_walks.gd:998 func _lane_heights_floor(feet_: Array) -> Array
godot/scripts/field/field_walks.gd:1065 func _led_to_ramps(ys_all: Array, feet_: Array, tilts: Dictionary, lines := plots.lines) -> Array
godot/scripts/field/field_walks.gd:1114 func lane_y_at(p: Vector2) -> float
godot/scripts/field/field_walks.gd:1125 func _door_y(li: int, p: Vector2, out: Vector2, old := false) -> float
godot/scripts/field/field_walks.gd:1143 func walk_y(p: Vector2) -> float
godot/scripts/field/field_walks.gd:1148 func paved_y(p: Vector2, lanes := true) -> float
godot/scripts/field/field_walks.gd:1166 func stand_height(p: Vector2) -> float
godot/scripts/field/field_walks.gd:1213 func _on_lane_y(li: int, i: int, p: Vector2) -> float
godot/scripts/field/field_walks.gd:1246 func _walk_look() -> void
godot/scripts/field/field_walks.gd:1274 func walk_heights(path: PackedVector2Array, cum: PackedFloat32Array) -> Dictionary
godot/scripts/field/field_walks.gd:1344 func _spots_now() -> Dictionary
godot/scripts/field/field_walks.gd:1358 func spots_stale() -> Array
godot/scripts/field/field_walks.gd:1384 static func path_box(path: PackedVector2Array) -> Rect2
godot/scripts/field/field_walks.gd:1391 static func _strides(ys: PackedFloat32Array) -> PackedFloat32Array
godot/scripts/field/field_walks.gd:1399 func _pave_y(p: Vector2) -> float
godot/scripts/field/field_walks.gd:1412 func _front_ends(h: Dictionary, old := false) -> Array
godot/scripts/field/field_walks.gd:1426 func _floor_today(h: Dictionary) -> Dictionary
godot/scripts/field/field_walks.gd:1446 func _floors_before(s: Dictionary, by: float) -> Dictionary
godot/scripts/field/field_walks.gd:1463 func _floors() -> void
godot/scripts/field/field_walks.gd:1500 func _ground_y(p: Vector2) -> float
godot/scripts/field/field_walks.gd:1505 func _on_pad(p: Vector2) -> bool
godot/scripts/field/field_walks.gd:1510 func _pad_at(p: Vector2) -> float
```

## godot/scripts/finds.gd
7.6 KB, 212 lines. EXPLORE1, round 3 (3 Jan 2027; the job: "Eight to ten small finds along the coasts and at sea, each once: a wreck with some crates, a chest of coin, a whale, a sea cave"): what a boat that is out exploring may come
```
godot/scripts/finds.gd:16 static func ready() -> void
godot/scripts/finds.gd:21 static func reset() -> void
godot/scripts/finds.gd:26 static func to_save() -> Dictionary
godot/scripts/finds.gd:30 static func from_save(d) -> void
godot/scripts/finds.gd:36 static func on() -> bool
godot/scripts/finds.gd:41 static func name_of(id: String) -> String
godot/scripts/finds.gd:48 static func spots() -> Dictionary
godot/scripts/finds.gd:62 static func places(number: int) -> Dictionary
godot/scripts/finds.gd:93 static func _sea_spot(rng: RandomNumberGenerator) -> Dictionary
godot/scripts/finds.gd:107 static func _coast_spot(rng: RandomNumberGenerator, F: Dictionary) -> Dictionary
godot/scripts/finds.gd:145 static func look(t: Dictionary) -> void
godot/scripts/finds.gd:156 static func found(id: String, tid: int, t := {}) -> void
godot/scripts/finds.gd:168 static func bring(f, t: Dictionary) -> String
godot/scripts/finds.gd:190 static func of_town(tid: int) -> Array
godot/scripts/finds.gd:200 static func there(id: String) -> bool
godot/scripts/finds.gd:205 static func at(p: Vector2) -> String
```

## godot/scripts/finds_view.gd
12.1 KB, 294 lines. EXPLORE1, round 3: how the small finds look (rules: finds.gd). Each is put together once from things the game has already (rocks, casks, crates, timber, jars, the shrine, the ribs of a boat), the chest and the
```
godot/scripts/finds_view.gd:17 func _init(field_ = null) -> void
godot/scripts/finds_view.gd:23 func forget() -> void
godot/scripts/finds_view.gd:31 func _process(dt: float) -> void
godot/scripts/finds_view.gd:42 func _look() -> void
godot/scripts/finds_view.gd:59 func _make(id: String, s: Dictionary) -> Node3D
godot/scripts/finds_view.gd:98 func _prop(n: Node3D, id: String, at: Vector3, yaw := 0.0, size := 1.0, lean := Vector3.ZERO) -> Node3D
godot/scripts/finds_view.gd:106 func _foot(n: Node3D, off: Vector2, over := 0.0) -> Vector3
godot/scripts/finds_view.gd:112 func _rock(n: Node3D, k: int, at: Vector3, yaw: float, wide: float, high: float) -> void
godot/scripts/finds_view.gd:126 func _mat(name_: String, col: Color, rough := 0.9) -> StandardMaterial3D
godot/scripts/finds_view.gd:135 func _put(n: Node3D, mb: MeshBuilder, mats: Dictionary) -> MeshInstance3D
godot/scripts/finds_view.gd:143 func _wreck(n: Node3D) -> void
godot/scripts/finds_view.gd:151 func _chest(n: Node3D) -> void
godot/scripts/finds_view.gd:176 func _cave(n: Node3D) -> void
godot/scripts/finds_view.gd:191 func _whale(n: Node3D) -> void
godot/scripts/finds_view.gd:253 static func _soft() -> Texture2D
godot/scripts/finds_view.gd:268 func _ride(id: String, n: Node3D) -> void
```

## godot/scripts/first_cause.gd
37.1 KB, 778 lines. WHY1 (29 Dec 2026): why does a family go without something? The one place that follows the way of a good back, from the family's door to the first thing that is stuck: the stall, the store house,
```
godot/scripts/first_cause.gd:18 static func ready() -> void
godot/scripts/first_cause.gd:24 static func num(key: String) -> float
godot/scripts/first_cause.gd:31 static func of(C: Dictionary, fam: Dictionary, need: String) -> Dictionary
godot/scripts/first_cause.gd:49 static func town(C: Dictionary) -> Dictionary
godot/scripts/first_cause.gd:76 static func good_of(need: String) -> String
godot/scripts/first_cause.gd:85 static func _answer(cause: String, sure: bool, good := "", at = null, key := "", more := {}) -> Dictionary
godot/scripts/first_cause.gd:91 static func _unsure(known: String, good := "", more := {}) -> Dictionary
godot/scripts/first_cause.gd:97 static func _place(C: Dictionary, fam: Dictionary, need: String, e: Dictionary, N: Dictionary) -> Dictionary
godot/scripts/first_cause.gd:115 static func _reached(C: Dictionary, fam: Dictionary, places: Array, eff: float, reach: float, good := "") -> Dictionary
godot/scripts/first_cause.gd:128 static func _home(C: Dictionary, fam: Dictionary)
godot/scripts/first_cause.gd:132 static func _name(fam: Dictionary) -> String
godot/scripts/first_cause.gd:138 static func _bought(C: Dictionary, fam: Dictionary, g: String, need: String) -> Dictionary
godot/scripts/first_cause.gd:159 static func _one_of(C: Dictionary, fam: Dictionary, goods: Array, need: String) -> Dictionary
godot/scripts/first_cause.gd:208 static func _kinds(C: Dictionary, fam: Dictionary, want: int) -> Dictionary
godot/scripts/first_cause.gd:245 static func _can_have(C: Dictionary, fam: Dictionary) -> Array
godot/scripts/first_cause.gd:262 static func _uneven(C: Dictionary, want: int) -> Dictionary
godot/scripts/first_cause.gd:280 static func _nobody(q: Dictionary, g: String) -> bool
godot/scripts/first_cause.gd:284 static func _makes(C: Dictionary, fam: Dictionary, g: String) -> bool
godot/scripts/first_cause.gd:292 static func _foods(C: Dictionary) -> Array
godot/scripts/first_cause.gd:299 static func _known(C: Dictionary, fam: Dictionary, goods: Array) -> String
godot/scripts/first_cause.gd:310 static func _stalls(C: Dictionary, g: String) -> Array
godot/scripts/first_cause.gd:324 static func stalls(C: Dictionary, g: String) -> Array
godot/scripts/first_cause.gd:330 static func _door(C: Dictionary, fam: Dictionary, g: String) -> Dictionary
godot/scripts/first_cause.gd:339 static func _door_of(C: Dictionary, fam: Dictionary, hid: String, g: String) -> Dictionary
godot/scripts/first_cause.gd:375 static func _to_door(C: Dictionary, fam: Dictionary, g: String, reach: float) -> Dictionary
godot/scripts/first_cause.gd:381 static func _buyers(C: Dictionary, g: String) -> Dictionary
godot/scripts/first_cause.gd:397 static func supply(C: Dictionary, g: String) -> Dictionary
godot/scripts/first_cause.gd:405 static func _supply(C: Dictionary, g: String, deep := 0) -> Dictionary
godot/scripts/first_cause.gd:413 static func _supply_of(C: Dictionary, g: String, deep: int) -> Dictionary
godot/scripts/first_cause.gd:570 static func _ship(C: Dictionary, sum: String) -> Dictionary
godot/scripts/first_cause.gd:581 static func _input(C: Dictionary, g: String, deep: int) -> Dictionary
godot/scripts/first_cause.gd:600 static func _works(C: Dictionary, g: String, deep: int) -> Dictionary
godot/scripts/first_cause.gd:633 static func _is(_C: Dictionary, y: Dictionary, g: String) -> bool
godot/scripts/first_cause.gd:639 static func _trade(g: String) -> String
godot/scripts/first_cause.gd:649 static func _each(trade: String, g: String) -> float
godot/scripts/first_cause.gd:659 static func _no_outlet(C: Dictionary, g: String, hid: String) -> String
godot/scripts/first_cause.gd:669 static func _stopped(C: Dictionary, service: int, sum: String) -> bool
godot/scripts/first_cause.gd:679 static func _range_cause(C: Dictionary, w: Dictionary, g: String) -> String
godot/scripts/first_cause.gd:691 static func _in_stores(C: Dictionary, g: String) -> int
godot/scripts/first_cause.gd:700 static func _stairs(C: Dictionary, from: String, to: String, g: String) -> bool
godot/scripts/first_cause.gd:721 static func _spot(C: Dictionary, key: String)
godot/scripts/first_cause.gd:733 static func _lying(list: Array, g: String) -> Array
godot/scripts/first_cause.gd:738 static func _want(C: Dictionary, need: String) -> float
godot/scripts/first_cause.gd:742 static func _short(C: Dictionary, need: String) -> int
godot/scripts/first_cause.gd:746 static func _tally(C: Dictionary, need: String) -> Array
godot/scripts/first_cause.gd:760 static func _rank(q: Dictionary) -> int
godot/scripts/first_cause.gd:766 static func _pick(faults: Array, short: int, g: String) -> Dictionary
```

## godot/scripts/first_pass.gd
3.2 KB, 78 lines. HI1 (28 Dec 2026): tells the materials which of its two paintings of the solid things Godot is at (shaders/first_pass.gdshaderinc). With the soft dark in corners on, the first one works out the
```
godot/scripts/first_pass.gd:16 static func begin(we: WorldEnvironment) -> void
godot/scripts/first_pass.gd:34 static func set_on(yes: bool) -> void
godot/scripts/first_pass.gd:46 static func _make() -> void
godot/scripts/first_pass.gd:58 static func _before() -> void
godot/scripts/first_pass.gd:72 static func _paint(c: Color) -> void
godot/scripts/first_pass.gd:76 func _render_callback(_type: int, _data: RenderData) -> void
```

## godot/scripts/fish_trips.gd
6.9 KB, 126 lines. H1 (second half): the hours of one fishing boat's trip. Rules only: nothing here draws, and nothing here changes a catch or when it
```
godot/scripts/fish_trips.gd:9 static func cfg() -> Dictionary
godot/scripts/fish_trips.gd:15 static func rows_for(metres: float, pace := 0.0) -> float
godot/scripts/fish_trips.gd:22 static func gone(t: float, share: float) -> float
godot/scripts/fish_trips.gd:41 static func day(lands: float, metres: float, who: int, nth := 0, slides := false, haul := 0.0, back := -1.0, rests := 0.0) -> Dictionary
godot/scripts/fish_trips.gd:74 static func night(leave: float, home: float, metres: float, slides := false, haul := 0.0, back := -1.0, rests := 0.0) -> Dictionary
godot/scripts/fish_trips.gd:90 static func sail(D: Dictionary, day_s: float, base: Dictionary) -> Dictionary
godot/scripts/fish_trips.gd:106 static func cut(way: PackedVector2Array, share: float) -> PackedVector2Array
godot/scripts/fish_trips.gd:122 static func out_then(leave: float, home: float, a: float, b: float, day_s: float) -> bool
```

## godot/scripts/fishing_day.gd
15.9 KB, 308 lines. H1 (second half): the town's side of fish_trips.gd: when each fishing boat is out, and who of its house is ashore meanwhile. It reads the
```
godot/scripts/fishing_day.gd:17 func _init(field: PlotField) -> void
godot/scripts/fishing_day.gd:21 static func on() -> bool
godot/scripts/fishing_day.gd:26 func look() -> void
godot/scripts/fishing_day.gd:66 static func seconds(hour: float) -> float
godot/scripts/fishing_day.gd:70 static func day_s() -> float
godot/scripts/fishing_day.gd:76 func _of(b: Node3D) -> Dictionary
godot/scripts/fishing_day.gd:144 func berth_of(b: Node3D) -> float
godot/scripts/fishing_day.gd:153 func carry_on() -> void
godot/scripts/fishing_day.gd:174 func _now(D: Dictionary) -> float
godot/scripts/fishing_day.gd:181 func _night(b: Node3D) -> Vector2
godot/scripts/fishing_day.gd:192 func _usual(hid: String) -> float
godot/scripts/fishing_day.gd:202 func hours(b: Node3D, base: Dictionary, late := 0.0, sooner := 0.0) -> Dictionary
godot/scripts/fishing_day.gd:221 func sooner(b: Node3D) -> Array
godot/scripts/fishing_day.gd:232 static func _nth(b: Node3D) -> int
godot/scripts/fishing_day.gd:238 func waits(b: Node3D) -> Array
godot/scripts/fishing_day.gd:257 func fishing(b: Node3D) -> Dictionary
godot/scripts/fishing_day.gd:271 func catch_hours(b: Node3D) -> Dictionary
godot/scripts/fishing_day.gd:280 func catch_hours_lately(b: Node3D) -> Dictionary
godot/scripts/fishing_day.gd:292 func crew(hid: String) -> Dictionary
godot/scripts/fishing_day.gd:301 func who_walks(hid: String, a: float, b: float) -> String
```

## godot/scripts/fit_scroll.gd
1.7 KB, 40 lines. FIT1 (31 Dec 2026): the inside of a panel that is never higher than the room there is: as high as what is in it while that fits; else it stops at the room and the wheel moves it.
```
godot/scripts/fit_scroll.gd:10 static func between(panel: Container, box: Control) -> FitScroll
godot/scripts/fit_scroll.gd:25 func fit(new_room := room) -> void
```

## godot/scripts/flat_field_view.gd
2.3 KB, 60 lines. DEMO-TERR3: the vines of the flat fields (scripts/flat_fields.gd), as the vines of a terrace are drawn (TerraceLook.vines, one batch for each of its shapes and
```
godot/scripts/flat_field_view.gd:11 func _process(_dt: float) -> void
godot/scripts/flat_field_view.gd:19 func redraw() -> void
```

## godot/scripts/flat_fields.gd
9.8 KB, 257 lines. DEMO-TERR3 (3 Jan 2027, Adam: "regions that are flat enough and fertile don't need terraces (eg up from manarola is an area that's pretty flat and suitable for
```
godot/scripts/flat_fields.gd:17 static func C() -> Dictionary
godot/scripts/flat_fields.gd:22 static func reset() -> void
godot/scripts/flat_fields.gd:28 static func any() -> bool
godot/scripts/flat_fields.gd:35 static func rise_at(i: int, p: Vector2) -> float
godot/scripts/flat_fields.gd:45 static func may_at(i: int, p: Vector2) -> String
godot/scripts/flat_fields.gd:64 static func plan(p: Vector2, crop: String, stop := Callable()) -> Dictionary
godot/scripts/flat_fields.gd:110 static func add(P: Dictionary, town := 0) -> Dictionary
godot/scripts/flat_fields.gd:118 static func remove(id: int) -> void
godot/scripts/flat_fields.gd:123 static func field(id: int) -> Dictionary
godot/scripts/flat_fields.gd:131 static func field_at(p: Vector2) -> int
godot/scripts/flat_fields.gd:147 static func spot_of(F: Dictionary, k: int) -> Vector2
godot/scripts/flat_fields.gd:155 static func soil(F: Dictionary) -> float
godot/scripts/flat_fields.gd:167 static func ground_of(F: Dictionary) -> Dictionary
godot/scripts/flat_fields.gd:176 static func spots(F: Dictionary) -> Array
godot/scripts/flat_fields.gd:183 static func grounds(kind := "") -> Array
godot/scripts/flat_fields.gd:194 static func growing_all() -> Array
godot/scripts/flat_fields.gd:199 static func size_of(F: Dictionary) -> float
godot/scripts/flat_fields.gd:204 static func rows(F: Dictionary) -> Array
godot/scripts/flat_fields.gd:241 static func to_save() -> Dictionary
godot/scripts/flat_fields.gd:246 static func from_save(d) -> void
```

## godot/scripts/flight_stone.gd
6.6 KB, 105 lines. A flight of public steps in stone. The stones are those of a piazza's steps (PL2, KA3; they stood in PlotField._pad_stones until N5 needed them for the
```
godot/scripts/flight_stone.gd:13 static func stones(sw: StoneWall, head: Vector2, out: Vector2, steps: int, y: float, rise: float, tread: float, half: float, tint: Color, key: int, land: Callable, rim := PackedVector2Array()) -> void
godot/scripts/flight_stone.gd:43 static func draw(root: Node3D, F: Dictionary, land: Callable, tint: Color, tread_mat: Material, works: StepLaying = null) -> void
```

## godot/scripts/foot_ways.gd
82.0 KB, 1934 lines. P1 (24 Dec 2026): on foot from the boat. Piers and docks as ways of the walking map (plot_field.gd, _hh_lanes), and the one rule that nobody
```
godot/scripts/foot_ways.gd:29 func _init(field: PlotField) -> void
godot/scripts/foot_ways.gd:35 func forget() -> void
godot/scripts/foot_ways.gd:73 func blocks_key() -> int
godot/scripts/foot_ways.gd:77 static func ready() -> void
godot/scripts/foot_ways.gd:84 func _docks() -> Array
godot/scripts/foot_ways.gd:88 static func _box(poly: PackedVector2Array, by := 0.0) -> Rect2
godot/scripts/foot_ways.gd:96 func look() -> void
godot/scripts/foot_ways.gd:150 func look_walls() -> void
godot/scripts/foot_ways.gd:179 func _stands(h: Dictionary) -> bool
godot/scripts/foot_ways.gd:184 func _walls_in(box: Rect2, a: Vector2, b: Vector2) -> Array
godot/scripts/foot_ways.gd:189 static func _in_walls(p: Vector2, walls: Array, keep: float) -> bool
godot/scripts/foot_ways.gd:201 func clear(a: Vector2, b: Vector2) -> bool
godot/scripts/foot_ways.gd:213 func beside(p: Vector2) -> Vector2
godot/scripts/foot_ways.gd:229 func steepest(way: PackedVector2Array) -> float
godot/scripts/foot_ways.gd:248 func depth(p: Vector2) -> float
godot/scripts/foot_ways.gd:255 func _on_deck(p: Vector2) -> bool
godot/scripts/foot_ways.gd:264 func dry(a: Vector2, b: Vector2) -> bool
godot/scripts/foot_ways.gd:285 func _next_dry(a: Vector2, ya: float, b: Vector2, yb: float) -> bool
godot/scripts/foot_ways.gd:291 func _near_side(box: Rect2) -> bool
godot/scripts/foot_ways.gd:298 func _over_side(a: Vector2, b: Vector2) -> bool
godot/scripts/foot_ways.gd:322 func shorter(a: Vector2, b: Vector2, way: PackedVector2Array) -> PackedVector2Array
godot/scripts/foot_ways.gd:345 func _on_ramp(p: Vector2) -> bool
godot/scripts/foot_ways.gd:352 func _at_joint(x: Vector2) -> bool
godot/scripts/foot_ways.gd:359 func _on_paving(x: Vector2) -> bool
godot/scripts/foot_ways.gd:366 func round_terraces(way: PackedVector2Array) -> PackedVector2Array
godot/scripts/foot_ways.gd:372 func led_round(way: PackedVector2Array, cart := false) -> PackedVector2Array
godot/scripts/foot_ways.gd:385 func _keep_done(way: PackedVector2Array, cart: bool, w: PackedVector2Array, wide: bool) -> void
godot/scripts/foot_ways.gd:398 func _look_done() -> void
godot/scripts/foot_ways.gd:441 func led_ahead(way: PackedVector2Array, cart: bool, breathe: Callable) -> void
godot/scripts/foot_ways.gd:462 func is_led(way: PackedVector2Array, cart: bool) -> bool
godot/scripts/foot_ways.gd:466 func _round_them(way: PackedVector2Array, breathe: Callable) -> PackedVector2Array
godot/scripts/foot_ways.gd:523 func round_pans(way: PackedVector2Array) -> PackedVector2Array
godot/scripts/foot_ways.gd:545 func round_houses(way: PackedVector2Array) -> PackedVector2Array
godot/scripts/foot_ways.gd:549 func _round_houses(way: PackedVector2Array, breathe: Callable) -> PackedVector2Array
godot/scripts/foot_ways.gd:647 func _around(a: Vector2) -> Around
godot/scripts/foot_ways.gd:685 func _bin(p: Vector2) -> Array
godot/scripts/foot_ways.gd:689 func _look_at(A: Around, i: int) -> int
godot/scripts/foot_ways.gd:721 func _grow(A: Around, enough: float, breathe: Callable) -> bool
godot/scripts/foot_ways.gd:799 static func _squares_of(p: Vector2, q: Vector2, wide: int) -> PackedInt32Array
godot/scripts/foot_ways.gd:809 func _round_from(a: Vector2, goals: Array, breathe: Callable) -> Dictionary
godot/scripts/foot_ways.gd:880 func _hit(way: PackedVector2Array) -> Array
godot/scripts/foot_ways.gd:895 func _goes_through(hit: Array, p: Vector2, q: Vector2) -> bool
godot/scripts/foot_ways.gd:910 func _bit(p: Vector2, q: Vector2) -> Array
godot/scripts/foot_ways.gd:931 func _stand_y(p: Vector2) -> float
godot/scripts/foot_ways.gd:947 func look_blocks() -> Array
godot/scripts/foot_ways.gd:953 func _look_blocks() -> Array
godot/scripts/foot_ways.gd:1003 static func _comes_out(poly: PackedVector2Array, p: Vector2) -> bool
godot/scripts/foot_ways.gd:1013 func _through(blocks: Array, p: Vector2, q: Vector2) -> bool
godot/scripts/foot_ways.gd:1033 static func _walls_round(box: Rect2) -> Rect2
godot/scripts/foot_ways.gd:1047 func climbs(a: Vector2, b: Vector2, most := -1.0) -> bool
godot/scripts/foot_ways.gd:1053 func rise_of(a: Vector2, b: Vector2, enough := INF) -> float
godot/scripts/foot_ways.gd:1084 func _round_walls(a: Vector2, goals: Array, box: Rect2, walls: Array, breathe: Callable) -> Dictionary
godot/scripts/foot_ways.gd:1199 func _pulled_round(p: PackedVector2Array, walls: Array, rise: float, breathe: Callable) -> PackedVector2Array
godot/scripts/foot_ways.gd:1228 static func _steep(ya: float, yb: float, d: float) -> bool
godot/scripts/foot_ways.gd:1232 static func _ground(p: Vector2) -> float
godot/scripts/foot_ways.gd:1239 func _is_wall(ys: Dictionary, c: Vector2i, a: Vector2, cell: float) -> bool
godot/scripts/foot_ways.gd:1250 func over_ground(a: Vector2, goals: Array, far: float, blocked := Callable(), most := -1, step_up := -1.0) -> Dictionary
godot/scripts/foot_ways.gd:1332 func _pulled(p: PackedVector2Array, blocked: Callable) -> PackedVector2Array
godot/scripts/foot_ways.gd:1346 func _straight(a: Vector2, b: Vector2, blocked: Callable) -> bool
godot/scripts/foot_ways.gd:1362 func round(a: Vector2, ya: float, b: Vector2, yb: float) -> Array
godot/scripts/foot_ways.gd:1384 func _by_ground(a: Vector2, b: Vector2, yb: float, far: float, most := -1) -> Dictionary
godot/scripts/foot_ways.gd:1392 func across(a: Vector2, b: Vector2) -> PackedVector2Array
godot/scripts/foot_ways.gd:1408 func _across(a: Vector2, b: Vector2) -> PackedVector2Array
godot/scripts/foot_ways.gd:1423 func _by_lanes(a: Vector2, b: Vector2) -> PackedVector2Array
godot/scripts/foot_ways.gd:1436 func _to_a_lane(hh: Households, a: Vector2) -> PackedVector2Array
godot/scripts/foot_ways.gd:1452 func note(a: Vector2, b: Vector2) -> void
godot/scripts/foot_ways.gd:1456 func _name(p: Vector2) -> String
godot/scripts/foot_ways.gd:1470 func lanes(others: Array) -> Array
godot/scripts/foot_ways.gd:1549 func lanes_ahead(others: Array, breathe: Callable) -> void
godot/scripts/foot_ways.gd:1565 func _on_other(i: int) -> int
godot/scripts/foot_ways.gd:1579 func _from_quay(L: Dictionary) -> bool
godot/scripts/foot_ways.gd:1584 func _foot(L: Dictionary, others: Array, deck: float) -> Dictionary
godot/scripts/foot_ways.gd:1661 func gaps(but := []) -> Array
godot/scripts/foot_ways.gd:1676 func ways_up() -> Array
godot/scripts/foot_ways.gd:1681 static func deck_y(L: Dictionary, p: Vector2) -> float
godot/scripts/foot_ways.gd:1697 func stand(p: Vector2) -> float
godot/scripts/foot_ways.gd:1702 func deck_at(p: Vector2) -> float
godot/scripts/foot_ways.gd:1712 func _look_up() -> void
godot/scripts/foot_ways.gd:1719 func _on_wall(p: Vector2) -> float
godot/scripts/foot_ways.gd:1728 func heights(p: PackedVector2Array) -> PackedFloat32Array
godot/scripts/foot_ways.gd:1751 func narrow(path: PackedVector2Array, room: Array) -> void
godot/scripts/foot_ways.gd:1782 func _narrow_sea(path: PackedVector2Array, room: Array) -> void
godot/scripts/foot_ways.gd:1800 func _narrow_boxes() -> Array
godot/scripts/foot_ways.gd:1820 func step_out(sp: Dictionary, b: Dictionary) -> Vector2
godot/scripts/foot_ways.gd:1853 func seen_to_land(p: Vector2) -> Vector2
godot/scripts/foot_ways.gd:1869 func past_bow(p: Vector2) -> PackedVector2Array
godot/scripts/foot_ways.gd:1887 func ashore_ahead(sp: Dictionary, b: Dictionary, breathe: Callable) -> bool
godot/scripts/foot_ways.gd:1906 func _ashore(at: Vector2, home: Vector2, drop: Vector2, breathe: Callable)
```

## godot/scripts/found_fleet.gd
10.9 KB, 223 lines. UI6 (28 Dec 2026): a town founded from the dock card: first the place, then what to take, then the boats, any mix. This is what is done with the plan
```
godot/scripts/found_fleet.gd:11 static func families(f, tid: int) -> int
godot/scripts/found_fleet.gd:20 static func due(tid: int) -> int
godot/scripts/found_fleet.gd:30 static func spots(f, tid: int) -> Array
godot/scripts/found_fleet.gd:46 static func spot(f, tid: int, at: Vector2) -> Dictionary
godot/scripts/found_fleet.gd:57 static func _may(f, tid: int, at: Vector2, plots: bool) -> String
godot/scripts/found_fleet.gd:65 static func choose(f, tid: int, s: Dictionary) -> void
godot/scripts/found_fleet.gd:83 static func well_at(f, at: Vector2)
godot/scripts/found_fleet.gd:91 static func usable(f, tid: int, extra := {}, fish_home := {}) -> Dictionary
godot/scripts/found_fleet.gd:104 static func cannot(f, tid: int, take: Dictionary, settlers: int, boats: Dictionary) -> String
godot/scripts/found_fleet.gd:130 static func send(f, tid: int, at: Vector2, take: Dictionary, settlers: int, boats: Dictionary, plots := false) -> Dictionary
godot/scripts/found_fleet.gd:189 static func call_off(f, v: Dictionary) -> String
godot/scripts/found_fleet.gd:217 static func way(f, tid: int, at: Vector2) -> Dictionary
```

## godot/scripts/founding.gd
7.3 KB, 173 lines. Founding a second town (T2). Rules only: nothing here draws.
```
godot/scripts/founding.gd:17 static func cfg() -> Dictionary
godot/scripts/founding.gd:23 static func is_site(s: Dictionary) -> bool
godot/scripts/founding.gd:27 static func new_site() -> Dictionary
godot/scripts/founding.gd:32 static func store() -> Dictionary
godot/scripts/founding.gd:38 static func store_homes(tid := -1) -> int
godot/scripts/founding.gd:50 static func needs(level_stone := 0) -> Dictionary
godot/scripts/founding.gd:56 static func first_store(b: Dictionary) -> void
godot/scripts/founding.gd:64 static func by_well(kind: String) -> bool
godot/scripts/founding.gd:69 static func price_words(level_stone := 0) -> String
godot/scripts/founding.gd:79 static func store_words() -> String
godot/scripts/founding.gd:89 static func list_words(w: Dictionary) -> String
godot/scripts/founding.gd:100 static func wants(site: Dictionary) -> Dictionary
godot/scripts/founding.gd:108 static func lacking(site: Dictionary, stock: Dictionary, purse: int) -> Array
godot/scripts/founding.gd:113 static func done(site: Dictionary) -> bool
godot/scripts/founding.gd:120 static func deliver(site: Dictionary, stone: int, wood: int, coin: int, connected: bool) -> Dictionary
godot/scripts/founding.gd:134 static func settlers(jobless: int) -> int
godot/scripts/founding.gd:140 static func found(b: Dictionary, jobless: int, site := {}) -> void
godot/scripts/founding.gd:157 static func move(b: Dictionary, homes: Dictionary, from: String, to: String) -> bool
godot/scripts/founding.gd:170 static func eat(b: Dictionary, hungry: int) -> int
```

## godot/scripts/freeze_log.gd
17.6 KB, 395 lines. Plan Q1 (v1.216): a log of every freeze, written while the game is played. Measuring only: nothing here
```
godot/scripts/freeze_log.gd:60 static func ready() -> void
godot/scripts/freeze_log.gd:68 static func _on_pre_draw() -> void
godot/scripts/freeze_log.gd:72 static func _on_post_draw() -> void
godot/scripts/freeze_log.gd:76 static func _on_begin() -> void
godot/scripts/freeze_log.gd:84 static func start(version: String) -> void
godot/scripts/freeze_log.gd:114 static func under(boxes: PackedInt32Array, n: int, share: float) -> float
godot/scripts/freeze_log.gd:124 static func how_smooth(boxes: PackedInt32Array, n: int, stops: int) -> String
godot/scripts/freeze_log.gd:131 static func slowest_now() -> int
godot/scripts/freeze_log.gd:140 static func sum(version: String) -> void
godot/scripts/freeze_log.gd:160 static func _since_lately() -> bool
godot/scripts/freeze_log.gd:165 static func _count(ms: float, speed: String) -> void
godot/scripts/freeze_log.gd:197 static func cause(what: String) -> void
godot/scripts/freeze_log.gd:206 static func part(name: String, since: int) -> int
godot/scripts/freeze_log.gd:229 static func now() -> int
godot/scripts/freeze_log.gd:236 static func fine(name: String, since: int) -> int
godot/scripts/freeze_log.gd:245 static func redraw(replanned: bool) -> void
godot/scripts/freeze_log.gd:252 static func loaded() -> void
godot/scripts/freeze_log.gd:258 static func _new_minute() -> void
godot/scripts/freeze_log.gd:269 static func _counts() -> String
godot/scripts/freeze_log.gd:278 static func frame(day: int, speed: String, version: String, delta: float) -> void
godot/scripts/freeze_log.gd:375 static func flush() -> void
godot/scripts/freeze_log.gd:389 static func folder_path() -> String
godot/scripts/freeze_log.gd:394 static func file_path() -> String
```

## godot/scripts/fresh_plots.gd
20.5 KB, 476 lines. C1 (v1.354): the scripted player's hand on the Plots tool, for the fresh-start game played the way Adam plays (Draw plots on, no
```
godot/scripts/fresh_plots.gd:29 func room(tid: int) -> int
godot/scripts/fresh_plots.gd:34 func draw(tid: int, free: int) -> String
godot/scripts/fresh_plots.gd:66 func next_part(tid: int, need: int) -> Dictionary
godot/scripts/fresh_plots.gd:91 func _free_along(li: int, side: float, taken: Array, tid: int) -> Array
godot/scripts/fresh_plots.gd:99 func _free_at(li: int, along: float, side: float, taken: Array, tid: int) -> bool
godot/scripts/fresh_plots.gd:115 func _too_steep(edge: Vector2, c: Vector2) -> bool
godot/scripts/fresh_plots.gd:129 func _taken() -> Array
godot/scripts/fresh_plots.gd:138 func _runs(free: Array) -> Array
godot/scripts/fresh_plots.gd:153 func _over(free: Array, a: float, b: float) -> Array
godot/scripts/fresh_plots.gd:163 func _nearest_part(li: int, run: Array, well: Vector2, most: float) -> Dictionary
godot/scripts/fresh_plots.gd:178 func beside(li: int, along: float, side: float, out: float) -> Vector2
godot/scripts/fresh_plots.gd:191 func _spots(p: Dictionary) -> Array
godot/scripts/fresh_plots.gd:216 func _back(li: int, side: float, a: float, b: float, deep: float) -> Array
godot/scripts/fresh_plots.gd:234 func _fewer(pts: Array, off: float) -> Array
godot/scripts/fresh_plots.gd:254 func stand() -> String
godot/scripts/fresh_plots.gd:278 func _same(p: Array, q: Array) -> bool
godot/scripts/fresh_plots.gd:288 func places() -> String
godot/scripts/fresh_plots.gd:298 func _shape(tid: int, part: Dictionary) -> void
godot/scripts/fresh_plots.gd:363 func _nothing(spots: Array, words: String) -> void
godot/scripts/fresh_plots.gd:379 func _click_round(spots: Array, dist: float) -> String
godot/scripts/fresh_plots.gd:401 func wall(from: Vector2, to: Vector2, crop: String) -> String
godot/scripts/fresh_plots.gd:441 func _clear_tool() -> void
godot/scripts/fresh_plots.gd:449 func _put_away() -> void
godot/scripts/fresh_plots.gd:458 func _press(name: String) -> void
godot/scripts/fresh_plots.gd:470 func _frames(n: int) -> void
godot/scripts/fresh_plots.gd:475 func _near(spots: Array) -> String
```

## godot/scripts/fresh_start.gd
83.1 KB, 1490 lines. K1 (depth run): the fresh-start game. A scripted player that starts a new game and plays
```
godot/scripts/fresh_start.gd:77 static func ready() -> void
godot/scripts/fresh_start.gd:86 static func _one_of(flags: Array, args: Array) -> String
godot/scripts/fresh_start.gd:94 static func old_why(args: Array) -> String
godot/scripts/fresh_start.gd:104 static func his_way(args: Array) -> bool
godot/scripts/fresh_start.gd:109 static func goes_on(args: Array) -> bool
godot/scripts/fresh_start.gd:114 func broken() -> String
godot/scripts/fresh_start.gd:120 func _step_words() -> String
godot/scripts/fresh_start.gd:128 func _draw(tid: int, free: int, about := "") -> String
godot/scripts/fresh_start.gd:144 func _more_room() -> void
godot/scripts/fresh_start.gd:166 func _stuck_for_ground() -> void
godot/scripts/fresh_start.gd:183 func _v(q: Array, isle := "") -> Vector2
godot/scripts/fresh_start.gd:190 func _tid(s: Dictionary) -> int
godot/scripts/fresh_start.gd:198 func _free_hands(tid: int, wanted: int, what: String) -> void
godot/scripts/fresh_start.gd:221 func _say(what: String) -> void
godot/scripts/fresh_start.gd:226 func _mark(name: String) -> void
godot/scripts/fresh_start.gd:233 func _plain(tid: int, near: Vector2) -> Array
godot/scripts/fresh_start.gd:241 func _place(kind: String, at: Vector2, tid: int, step_m: float, rings: int) -> String
godot/scripts/fresh_start.gd:258 func _brush_lane(lane: Array, side: float, step_m: float) -> void
godot/scripts/fresh_start.gd:276 func _want_boat(tid: int, kind: String) -> String
godot/scripts/fresh_start.gd:296 func _terrace(s: Dictionary, tid: int) -> String
godot/scripts/fresh_start.gd:342 func _do(s: Dictionary) -> String
godot/scripts/fresh_start.gd:660 func _store_room(tid: int, S: Dictionary) -> void
godot/scripts/fresh_start.gd:687 func _reflex() -> void
godot/scripts/fresh_start.gd:803 func _waited(tid: int) -> int
godot/scripts/fresh_start.gd:808 func _look_at_carriers() -> void
godot/scripts/fresh_start.gd:863 func _carry_line(tid: int) -> String
godot/scripts/fresh_start.gd:891 func _staff_wanted(tid: int) -> int
godot/scripts/fresh_start.gd:897 func _stall_for(tid: int, trade: String) -> bool
godot/scripts/fresh_start.gd:911 func _keep_back(plan: Array) -> void
godot/scripts/fresh_start.gd:928 func _try_number(what: String) -> void
godot/scripts/fresh_start.gd:941 func _approve_but(tid: int) -> int
godot/scripts/fresh_start.gd:956 func _coin_words(home: int) -> void
godot/scripts/fresh_start.gd:982 func _food_day() -> void
godot/scripts/fresh_start.gd:998 func _ahead(plan: Array) -> void
godot/scripts/fresh_start.gd:1018 func _record() -> void
godot/scripts/fresh_start.gd:1065 func run(f: PlotField, days_most := -1) -> bool
godot/scripts/fresh_start.gd:1198 func _over() -> void
godot/scripts/fresh_start.gd:1206 func _broke() -> bool
godot/scripts/fresh_start.gd:1214 func _drawn_words() -> void
godot/scripts/fresh_start.gd:1218 func _report(ms: int, plan_done: bool) -> bool
godot/scripts/fresh_start.gd:1486 func _all_days(tid: int, good: String, why: String) -> int
```

## godot/scripts/function_menu.gd
11.4 KB, 312 lines. O17 (28 Dec 2026, Adam: "smaller building functions menu ... icons that you can hover over"): the house functions
```
godot/scripts/function_menu.gd:20 static func C() -> Dictionary
godot/scripts/function_menu.gd:26 static func groups(offered: Array) -> Array
godot/scripts/function_menu.gd:43 static func short_why(h: Dictionary, use: String) -> String
godot/scripts/function_menu.gd:58 static func counts(houses: Array, tid: int) -> Dictionary
godot/scripts/function_menu.gd:69 static func picture(use: String) -> Texture2D
godot/scripts/function_menu.gd:79 func setup(ui_: GameUI) -> void
godot/scripts/function_menu.gd:144 func _group(level: int) -> VBoxContainer
godot/scripts/function_menu.gd:168 func _plain(b: Button, side: float) -> void
godot/scripts/function_menu.gd:178 func _hovers(b: Button, id: String) -> void
godot/scripts/function_menu.gd:189 func press(use: String) -> void
godot/scripts/function_menu.gd:202 func hint() -> String
godot/scripts/function_menu.gd:210 func refresh() -> void
godot/scripts/function_menu.gd:231 func _look(b: Button, use: String, lit: bool, no: bool) -> void
godot/scripts/function_menu.gd:255 func _show_card() -> void
godot/scripts/function_menu.gd:302 func _small(row: Control, picture_name: String) -> void
```

## godot/scripts/furniture.gd
11.7 KB, 236 lines. O16 (28 Dec 2026): goods that last: a family needs a new one only every so many sunrises (trades.json goods.<good>.lasts; furniture: 4, about once a month). The furniture maker makes them at home from timber that is carried to
```
godot/scripts/furniture.gd:14 static func _good(good: String) -> Dictionary
godot/scripts/furniture.gd:21 static func lasts(good: String) -> int
godot/scripts/furniture.gd:25 static func goods() -> Array
godot/scripts/furniture.gd:31 static func a_day(good: String, families: int) -> int
godot/scripts/furniture.gd:38 static func made(out: Dictionary, h: Dictionary, good: String, job: String, n: int, rest: int, pieces: int, live := -1) -> void
godot/scripts/furniture.gd:47 static func sum(out: Dictionary, town: Dictionary, hh: Households, at: Dictionary, stores: Array) -> void
godot/scripts/furniture.gd:93 static func plan(T: Dictionary, w: Dictionary, P: Dictionary, key_for: Callable) -> void
godot/scripts/furniture.gd:129 static func due(T: Dictionary, good: String, fam: String, ahead := 0) -> bool
godot/scripts/furniture.gd:134 static func has_one(T: Dictionary, good: String, fam: String) -> bool
godot/scripts/furniture.gd:139 static func hours(P: Dictionary) -> Array
godot/scripts/furniture.gd:150 static func moment(T: Dictionary, t: float, D: LiveDay) -> void
godot/scripts/furniture.gd:191 static func arrived(T: Dictionary, ld: Dictionary) -> bool
godot/scripts/furniture.gd:215 static func new_day(T: Dictionary) -> void
godot/scripts/furniture.gd:229 static func join(T: Dictionary, w: Dictionary) -> void
```

## godot/scripts/game_clock.gd
3.8 KB, 97 lines. U1 (25 Dec 2026): the game's clock: paused, 1x, 5x and 10x. Rules only: this file draws nothing. Numbers: data/play.json -> arrivals.speeds, clock.
```
godot/scripts/game_clock.gd:15 static func cfg() -> Dictionary
godot/scripts/game_clock.gd:21 static func times(name := "") -> float
godot/scripts/game_clock.gd:26 static func paused() -> bool
godot/scripts/game_clock.gd:30 static func day() -> float
godot/scripts/game_clock.gd:36 static func at() -> float
godot/scripts/game_clock.gd:40 static func step() -> float
godot/scripts/game_clock.gd:46 static func go(real: float, whole := false) -> void
godot/scripts/game_clock.gd:58 static func next() -> Dictionary
godot/scripts/game_clock.gd:73 static func due() -> float
godot/scripts/game_clock.gd:79 static func stand() -> void
godot/scripts/game_clock.gd:84 static func done() -> void
godot/scripts/game_clock.gd:90 static func to_save() -> float
godot/scripts/game_clock.gd:94 static func from_save(behind: float) -> void
```

## godot/scripts/game_start.gd
4.1 KB, 146 lines. START1 (30 Dec 2026, Adam: "Game settings at start, similar to how manor lords does it"): what the player chose when this game began. Rules only: nothing is drawn here.
```
godot/scripts/game_start.gd:12 static func _read() -> void
godot/scripts/game_start.gd:17 static func ready() -> void
godot/scripts/game_start.gd:24 static func card(key: String) -> Dictionary
godot/scripts/game_start.gd:32 static func usual() -> Dictionary
godot/scripts/game_start.gd:38 static func card_of(what: Dictionary) -> String
godot/scripts/game_start.gd:46 static func name_of(what: Dictionary) -> String
godot/scripts/game_start.gd:55 static func choice(row: String, what := {}) -> Dictionary
godot/scripts/game_start.gd:67 static func whole(what) -> Dictionary
godot/scripts/game_start.gd:77 static func reset() -> void
godot/scripts/game_start.gd:83 static func to_save() -> Dictionary
godot/scripts/game_start.gd:88 static func from_save(d) -> void
godot/scripts/game_start.gd:95 static func mine(arg: String) -> bool
godot/scripts/game_start.gd:99 static func flag_of(what: Dictionary) -> String
godot/scripts/game_start.gd:104 static func from_flag() -> Dictionary
godot/scripts/game_start.gd:111 static func read(words: String) -> Dictionary
godot/scripts/game_start.gd:123 static func store(what := {}) -> Dictionary
godot/scripts/game_start.gd:132 static func anywhere() -> bool
godot/scripts/game_start.gd:138 static func rough_sea() -> bool
godot/scripts/game_start.gd:144 static func heathens() -> bool
```

## godot/scripts/game_ui.gd
63.7 KB, 1412 lines. The game's screen (island-run-plan.md, U1). Layout and colours: data/ui.json.
```
godot/scripts/game_ui.gd:34 func _ready() -> void
godot/scripts/game_ui.gd:70 func _goal_card() -> void
godot/scripts/game_ui.gd:93 func tool_press(id: String) -> void
godot/scripts/game_ui.gd:120 func tool_key(code: int) -> bool
godot/scripts/game_ui.gd:133 func water_ready() -> bool
godot/scripts/game_ui.gd:143 func locked(id: String, group := false) -> bool
godot/scripts/game_ui.gd:151 func grey(b: Button, on: bool) -> void
godot/scripts/game_ui.gd:166 func inner_shown(id: String) -> bool
godot/scripts/game_ui.gd:173 func _key_hint(keys: Array, word: String, action: Callable, row: HBoxContainer = strip_box) -> void
godot/scripts/game_ui.gd:194 func _quay_row() -> void
godot/scripts/game_ui.gd:210 func _tall_card(k: String, s: Dictionary, action: Callable) -> Button
godot/scripts/game_ui.gd:278 func _tool_bar() -> void
godot/scripts/game_ui.gd:354 func _hover() -> void
godot/scripts/game_ui.gd:369 func _toast() -> void
godot/scripts/game_ui.gd:388 func toast(text: String) -> void
godot/scripts/game_ui.gd:399 func _toast_size() -> void
godot/scripts/game_ui.gd:410 func new_town() -> void
godot/scripts/game_ui.gd:428 func _need_share(need: String) -> float
godot/scripts/game_ui.gd:434 func _need_count(need: String) -> Array
godot/scripts/game_ui.gd:444 func _of_town() -> String
godot/scripts/game_ui.gd:449 func detail(id: String) -> String
godot/scripts/game_ui.gd:467 func update() -> void
godot/scripts/game_ui.gd:473 func _update() -> void
godot/scripts/game_ui.gd:495 func update_soon() -> void
godot/scripts/game_ui.gd:504 func _calm() -> bool
godot/scripts/game_ui.gd:508 func _all_parts() -> Array
godot/scripts/game_ui.gd:515 func update_parts() -> void
godot/scripts/game_ui.gd:520 func _words_update() -> void
godot/scripts/game_ui.gd:526 func _words_clock() -> void
godot/scripts/game_ui.gd:545 func _words_tools() -> void
godot/scripts/game_ui.gd:556 func _tool_style(id: String) -> void
godot/scripts/game_ui.gd:569 func _fill_goal() -> void
godot/scripts/game_ui.gd:596 func carriers_here() -> CarrierList
godot/scripts/game_ui.gd:603 func _fill_strip() -> void
godot/scripts/game_ui.gd:874 func _tool_cfg(id: String) -> Dictionary
godot/scripts/game_ui.gd:882 func _gaps_tab(t: String) -> void
godot/scripts/game_ui.gd:898 func menu_extra() -> float
godot/scripts/game_ui.gd:907 func build_groups() -> Array
godot/scripts/game_ui.gd:928 func _process(delta: float) -> void
godot/scripts/game_ui.gd:934 func _each_picture(delta: float) -> void
godot/scripts/game_ui.gd:987 func _fit_panels() -> void
godot/scripts/game_ui.gd:1000 func foot(p: Control) -> float
godot/scripts/game_ui.gd:1010 func covered(c: Control) -> bool
godot/scripts/game_ui.gd:1018 func _panels() -> Array
godot/scripts/game_ui.gd:1024 func takes_wheel(e: InputEvent) -> bool
godot/scripts/game_ui.gd:1051 func _big_card(open_: bool) -> void
godot/scripts/game_ui.gd:1065 func _toast_clear() -> void
godot/scripts/game_ui.gd:1073 func _toast_aside() -> void
godot/scripts/game_ui.gd:1089 func _toast_beside(x: float) -> void
godot/scripts/game_ui.gd:1096 func _place_popup() -> void
godot/scripts/game_ui.gd:1173 func slide_back() -> void
godot/scripts/game_ui.gd:1185 func check(root: Node) -> int
godot/scripts/game_ui.gd:1220 func _in_scroll(c: Node) -> bool
godot/scripts/game_ui.gd:1229 func _input(e: InputEvent) -> void
godot/scripts/game_ui.gd:1244 func _zone_icon(n: String) -> Texture2D
godot/scripts/game_ui.gd:1250 func _round(nm: String, icon: String, size: float, col: Color, tip: String, action: Callable) -> Button
godot/scripts/game_ui.gd:1275 func zone_buttons_place() -> void
godot/scripts/game_ui.gd:1323 func _zone_build(what: String) -> void
godot/scripts/game_ui.gd:1347 func _zone_build_zone(clay: Color, dark: Color) -> void
godot/scripts/game_ui.gd:1387 func _held_now(tid: int) -> Dictionary
godot/scripts/game_ui.gd:1407 func _fix_grows(tid: int, g: String) -> Dictionary
godot/scripts/game_ui.gd:1411 func _fix_facts(tid: int) -> Dictionary
```

## godot/scripts/gap_fills.gd
5.9 KB, 123 lines. N14, N15 (28 Dec 2026): the gaps the player filled, as a list, and what is saved of them. Rules only. The tool: scripts/gap_tool.gd. Used by preload, without a class_name.
```
godot/scripts/gap_fills.gd:16 static func ready() -> void
godot/scripts/gap_fills.gd:24 static func reset() -> void
godot/scripts/gap_fills.gd:30 static func words(k: String) -> String
godot/scripts/gap_fills.gd:36 static func all() -> Array
godot/scripts/gap_fills.gd:40 static func look(fill: String) -> Dictionary
godot/scripts/gap_fills.gd:44 static func add(m: Dictionary) -> void
godot/scripts/gap_fills.gd:49 static func drop(m: Dictionary) -> void
godot/scripts/gap_fills.gd:54 static func covers(m: Dictionary, p: Vector2) -> bool
godot/scripts/gap_fills.gd:59 static func at(p: Vector2) -> Dictionary
godot/scripts/gap_fills.gd:67 static func pads(m: Dictionary) -> Array
godot/scripts/gap_fills.gd:81 static func price(fill: String, area: float) -> Array
godot/scripts/gap_fills.gd:87 static func _flat(q: PackedVector2Array) -> Array
godot/scripts/gap_fills.gd:94 static func _poly(a: Array) -> PackedVector2Array
godot/scripts/gap_fills.gd:101 static func to_save() -> Array
godot/scripts/gap_fills.gd:112 static func from_save(list) -> void
```

## godot/scripts/gap_ground.gd
37.1 KB, 1024 lines. N14, N15 (28 Dec 2026): finds the gap under the pointer: free ground that houses, walls, lanes or a piazza shut in; and cuts it into small level terraces with steps between
```
godot/scripts/gap_ground.gd:26 func _init(field: PlotField, c: Dictionary) -> void
godot/scripts/gap_ground.gd:31 func forget() -> void
godot/scripts/gap_ground.gd:39 func _mark(mid: Vector2) -> int
godot/scripts/gap_ground.gd:44 func look(p: Vector2, most_ms := 3.0) -> Dictionary
godot/scripts/gap_ground.gd:82 func _gather() -> void
godot/scripts/gap_ground.gd:112 static func by_the_sea(p: Vector2, F: Dictionary, quay := Callable(), more := 0.0) -> bool
godot/scripts/gap_ground.gd:137 func _sea(until: int) -> bool
godot/scripts/gap_ground.gd:170 func _quay_here() -> Callable
godot/scripts/gap_ground.gd:175 func _add(poly, what: int) -> void
godot/scripts/gap_ground.gd:184 func _grown(poly, by: float) -> PackedVector2Array
godot/scripts/gap_ground.gd:189 func _houses() -> void
godot/scripts/gap_ground.gd:215 func know_doors() -> void
godot/scripts/gap_ground.gd:223 func _others() -> void
godot/scripts/gap_ground.gd:283 static func _strip(at: Vector2, way: Vector2, long: float, half: float) -> PackedVector2Array
godot/scripts/gap_ground.gd:288 func _lanes() -> void
godot/scripts/gap_ground.gd:308 static func _fill(map: PackedByteArray, n: int, c: float, from: Vector2, poly: PackedVector2Array, what: int) -> void
godot/scripts/gap_ground.gd:328 func _shut_in(part: int) -> void
godot/scripts/gap_ground.gd:387 func _find(p: Vector2) -> Dictionary
godot/scripts/gap_ground.gd:452 func _pools(loop: PackedVector2Array) -> void
godot/scripts/gap_ground.gd:479 func _find_rest() -> Dictionary
godot/scripts/gap_ground.gd:515 static func _outline(inside: Dictionary, n: int, c: float, from: Vector2) -> PackedVector2Array
godot/scripts/gap_ground.gd:564 func _exact(loop: PackedVector2Array, p: Vector2) -> PackedVector2Array
godot/scripts/gap_ground.gd:593 static func _less(q: PackedVector2Array, o: PackedVector2Array) -> Array
godot/scripts/gap_ground.gd:608 static func _plain(ring: PackedVector2Array, off: float) -> PackedVector2Array
godot/scripts/gap_ground.gd:639 static func _edge_points(poly: PackedVector2Array, every: float) -> Array
godot/scripts/gap_ground.gd:656 func _touches(p: Vector2, what: int, by: float) -> bool
godot/scripts/gap_ground.gd:666 func plan(g: Dictionary, all := true) -> void
godot/scripts/gap_ground.gd:682 func _cut(g: Dictionary) -> void
godot/scripts/gap_ground.gd:779 func _one_level(g: Dictionary, hs: PackedFloat32Array, flat: Dictionary) -> void
godot/scripts/gap_ground.gd:820 static func anew(g: Dictionary, one_level: bool) -> Dictionary
godot/scripts/gap_ground.gd:828 static func whole(floors: Array) -> PackedVector2Array
godot/scripts/gap_ground.gd:856 func _on_flat(pts: PackedVector2Array, hs: PackedFloat32Array) -> Dictionary
godot/scripts/gap_ground.gd:883 func outside(p: Vector2, out: Vector2, floors: Array) -> float
godot/scripts/gap_ground.gd:894 func _level_in(g: Dictionary) -> void
godot/scripts/gap_ground.gd:926 func _flights(g: Dictionary, way: Vector2) -> void
godot/scripts/gap_ground.gd:963 func _walls(g: Dictionary) -> void
godot/scripts/gap_ground.gd:1002 func know_edges(g: Dictionary) -> void
godot/scripts/gap_ground.gd:1019 static func over(floors: Array, q: PackedVector2Array, more := 0.12) -> bool
```

## godot/scripts/gap_plants.gd
4.5 KB, 112 lines. N15 (28 Dec 2026), AS1: the plants of the vegetable plot that fills a gap: chard, tomatoes, cabbages, beans, lettuce and basil, three of each. Made by tools/kit/props/plants.py
```
godot/scripts/gap_plants.gd:9 static func _plant(kind: String, seed_: int) -> Mesh
godot/scripts/gap_plants.gd:20 static func hay_plain() -> Mesh
godot/scripts/gap_plants.gd:61 static func hay() -> Mesh
```

## godot/scripts/gap_tool.gd
21.6 KB, 605 lines. N14, N15 (28 Dec 2026): one tool that fills the gaps between houses. He points at free ground that houses, walls, lanes or a piazza shut in; the gap is outlined; a click opens
```
godot/scripts/gap_tool.gd:28 func _init(field: PlotField) -> void
godot/scripts/gap_tool.gd:37 func on() -> bool
godot/scripts/gap_tool.gd:44 func look(all := false) -> Dictionary
godot/scripts/gap_tool.gd:66 func surroundings(at: Vector2) -> Dictionary
godot/scripts/gap_tool.gd:74 func offers(area: float, at: Vector2, shore := false) -> Array
godot/scripts/gap_tool.gd:80 static func one_level(fill: String) -> bool
godot/scripts/gap_tool.gd:85 static func too_steep(g: Dictionary) -> String
godot/scripts/gap_tool.gd:90 func short_of(fill: String, area: float, at: Vector2, was := {}) -> String
godot/scripts/gap_tool.gd:101 static func _back(m: Dictionary, share := -1.0) -> Array
godot/scripts/gap_tool.gd:109 func build(fill: String, g: Dictionary, was := {}) -> Dictionary
godot/scripts/gap_tool.gd:145 static func furnish(F: Dictionary, g: Dictionary, T: Dictionary, seed_: int) -> Dictionary
godot/scripts/gap_tool.gd:163 static func _round(t: Dictionary, more := 0.12) -> PackedVector2Array
godot/scripts/gap_tool.gd:174 static func _orchard(C: Dictionary, g: Dictionary, keep: Array, seed_: int) -> Array
godot/scripts/gap_tool.gd:197 static func _long_way(P: PackedVector2Array) -> Vector2
godot/scripts/gap_tool.gd:209 static func _rows(C: Dictionary, g: Dictionary, keep: Array, seed_: int) -> Array
godot/scripts/gap_tool.gd:237 func _take_away(m: Dictionary, share: float) -> Array
godot/scripts/gap_tool.gd:250 func remove(m: Dictionary) -> void
godot/scripts/gap_tool.gd:258 func take_back() -> bool
godot/scripts/gap_tool.gd:277 func delete_click() -> bool
godot/scripts/gap_tool.gd:285 func _changed(t: String) -> void
godot/scripts/gap_tool.gd:295 func _say(t: String) -> void
godot/scripts/gap_tool.gd:304 func under(q: Array) -> Array
godot/scripts/gap_tool.gd:310 func lift(list: Array) -> void
godot/scripts/gap_tool.gd:316 func put_back(list: Array) -> void
godot/scripts/gap_tool.gd:323 func gave_way(list: Array) -> void
godot/scripts/gap_tool.gd:335 func stands_there(s: Dictionary) -> void
godot/scripts/gap_tool.gd:350 func tidy() -> void
godot/scripts/gap_tool.gd:376 func _know_lanes() -> void
godot/scripts/gap_tool.gd:383 func _taken(m: Dictionary) -> String
godot/scripts/gap_tool.gd:428 func walked() -> Array
godot/scripts/gap_tool.gd:438 func solid() -> Array
godot/scripts/gap_tool.gd:447 func gates() -> Array
godot/scripts/gap_tool.gd:458 func fences() -> Array
godot/scripts/gap_tool.gd:466 func covers(p: Vector2) -> bool
godot/scripts/gap_tool.gd:471 func beside(p: Vector2, by: float) -> Array
godot/scripts/gap_tool.gd:481 func by_line(pts: PackedVector2Array, by: float) -> Array
godot/scripts/gap_tool.gd:492 func marks() -> Array
godot/scripts/gap_tool.gd:498 func hint() -> String
godot/scripts/gap_tool.gd:502 func ui_key() -> String
godot/scripts/gap_tool.gd:506 func click() -> void
godot/scripts/gap_tool.gd:519 func close() -> void
godot/scripts/gap_tool.gd:529 func closes() -> bool
godot/scripts/gap_tool.gd:536 func open(g: Dictionary) -> void
godot/scripts/gap_tool.gd:548 func choose(fill: String) -> void
godot/scripts/gap_tool.gd:582 func preview(mb: MeshBuilder) -> void
```

## godot/scripts/gap_view.gd
30.2 KB, 701 lines. N14, N15 (28 Dec 2026): draws the filled gaps (scripts/gap_fills.gd): their paving or trodden earth, the low walls and steps between the floors (the stones N26's terraces are built
```
godot/scripts/gap_view.gd:21 func _init(field: PlotField) -> void
godot/scripts/gap_view.gd:25 func clear() -> void
godot/scripts/gap_view.gd:38 func ahead() -> void
godot/scripts/gap_view.gd:63 func _key(m: Dictionary, edges: Array) -> int
godot/scripts/gap_view.gd:68 func draw(soon := false) -> void
godot/scripts/gap_view.gd:114 func _by(m: Dictionary) -> int
godot/scripts/gap_view.gd:136 func _edges(m: Dictionary, me := -1)
godot/scripts/gap_view.gd:225 static func _hill(p: Vector2, o: Vector2, thick: float) -> float
godot/scripts/gap_view.gd:229 func _ground(m: Dictionary, p: Vector2, o: Vector2, lane: bool) -> float
godot/scripts/gap_view.gd:240 func _floor(m: Dictionary, edges: Array, me := -1)
godot/scripts/gap_view.gd:348 static func _surface(root: Node3D, poly: PackedVector2Array, y: float, off: Vector3, mat: Material, cobbles: bool) -> void
godot/scripts/gap_view.gd:373 func _beds(hold: Node3D, m: Dictionary, off: Vector3) -> void
godot/scripts/gap_view.gd:425 static func pieces(id: String, variant: String, colours: Dictionary) -> Array
godot/scripts/gap_view.gd:467 func _things() -> void
godot/scripts/gap_view.gd:515 static func _put(by: Dictionary, side: float, what: String, made_of: Array, how: String, at: Transform3D) -> void
godot/scripts/gap_view.gd:525 static func _group(node: Node3D, piece: Array, how: String, ats: Array) -> void
godot/scripts/gap_view.gd:568 func outline(mb: MeshBuilder, g: Dictionary, k: String) -> void
godot/scripts/gap_view.gd:607 func _process(_dt: float) -> void
godot/scripts/gap_view.gd:616 func panel(tool, g: Dictionary) -> void
godot/scripts/gap_view.gd:690 static func _cost(to: Control, icon: String, words: String, short: bool) -> void
```

## godot/scripts/gardens.gd
7.6 KB, 204 lines. VEG1 (30 Dec 2026): the vegetable gardens people eat from: the vegetable plots of "Fill a gap" and the garden of a cottage on a plot of four corners. Rules only, no drawing; numbers in data/gardens.json.
```
godot/scripts/gardens.gd:16 static func ready() -> void
godot/scripts/gardens.gd:21 static func reset() -> void
godot/scripts/gardens.gd:27 static func good() -> String
godot/scripts/gardens.gd:32 static func words(k: String) -> String
godot/scripts/gardens.gd:37 static func is_garden(m: Dictionary) -> bool
godot/scripts/gardens.gd:43 static func area_of(m: Dictionary) -> float
godot/scripts/gardens.gd:52 static func rate(area: float, season := -1) -> float
godot/scripts/gardens.gd:58 static func crates(area: float, day: int, seed_: int) -> int
godot/scripts/gardens.gd:65 static func for_town(tid: int, day: int, houses: Array, services: Array) -> Dictionary
godot/scripts/gardens.gd:79 static func know(houses: Array, services: Array) -> void
godot/scripts/gardens.gd:100 static func _tend(houses: Array, services: Array) -> void
godot/scripts/gardens.gd:133 static func houses_of(area: float) -> int
godot/scripts/gardens.gd:142 static func _help(houses: Array) -> void
godot/scripts/gardens.gd:171 static func helps(fk: String) -> bool
godot/scripts/gardens.gd:177 static func kinds_over(fk: String, ate: Array, want: int) -> Dictionary
godot/scripts/gardens.gd:187 static func helps_house(id: String) -> bool
godot/scripts/gardens.gd:192 static func of_home(id: String) -> Dictionary
godot/scripts/gardens.gd:200 static func at(p: Vector2) -> Dictionary
```

## godot/scripts/gather.gd
4.4 KB, 88 lines. v1.281: goods that come from where they really are (roadmap 20 Dec 2026, item A2; lemons are the test good).
```
godot/scripts/gather.gd:11 static func ready() -> void
godot/scripts/gather.gd:17 static func has(good: String) -> bool
godot/scripts/gather.gd:23 static func straight(good: String) -> bool
godot/scripts/gather.gd:30 static func done_hour(good: String, metres: float, up := 0.0) -> float
godot/scripts/gather.gd:49 static func spot(home: Vector2, good: String, resources: Array)
godot/scripts/gather.gd:79 static func count(trip: Dictionary, now: float, total: int, beat := 0.0) -> int
```

## godot/scripts/goal_box.gd
19.2 KB, 393 lines. GOAL1 (30 Dec 2026): what the box at the top left says under the goal. Four first-time players out of four were sent to the wrong tool by it, and then told of lemons while their people had no food and no homes could
```
godot/scripts/goal_box.gd:13 static func ready() -> void
godot/scripts/goal_box.gd:20 static func rows(f, homes := {}, asked := {}, level := {}) -> Array
godot/scripts/goal_box.gd:34 static func goals_done() -> bool
godot/scripts/goal_box.gd:38 static func at_top() -> bool
godot/scripts/goal_box.gd:43 static func level(facts: Dictionary) -> Dictionary
godot/scripts/goal_box.gd:65 static func steps(f) -> Array
godot/scripts/goal_box.gd:107 static func _step(id: String, go: Dictionary, hand: bool) -> Dictionary
godot/scripts/goal_box.gd:113 static func old_plots(f) -> bool
godot/scripts/goal_box.gd:118 static func _planned(zid: int) -> int
godot/scripts/goal_box.gd:131 static func forget() -> void
godot/scripts/goal_box.gd:135 static func _reached(f) -> Dictionary
godot/scripts/goal_box.gd:159 static func _zone(f) -> int
godot/scripts/goal_box.gd:172 static func _woods(f, tid: int, has: int, room: int) -> Dictionary
godot/scripts/goal_box.gd:190 static func without_wood(tid: int, has: int) -> int
godot/scripts/goal_box.gd:196 static func _cuts(at: Vector2) -> bool
godot/scripts/goal_box.gd:201 static func _to_woods(f, tid: int) -> Dictionary
godot/scripts/goal_box.gd:223 static func lacks(f, homes: Dictionary, asked := {}, level := {}) -> Array
godot/scripts/goal_box.gd:246 static func _poor(need: Dictionary, purse: int) -> bool
godot/scripts/goal_box.gd:250 static func _homes(f, tid: int, homes: Dictionary) -> Dictionary
godot/scripts/goal_box.gd:270 static func _plots(tid: int, level := {}, f = null) -> Dictionary
godot/scripts/goal_box.gd:285 static func _need(f, tid: int, need: String, asked := {}) -> Dictionary
godot/scripts/goal_box.gd:315 static func _why(f, tid: int, need: String, n: Array, asked: Dictionary) -> Dictionary
godot/scripts/goal_box.gd:338 static func _after(f) -> Dictionary
godot/scripts/goal_box.gd:360 static func price(f, approved := false) -> Dictionary
godot/scripts/goal_box.gd:379 static func _price_of(tid: int, from: int, n: int, there: Dictionary) -> Dictionary
```

## godot/scripts/goat_herd.gd
27.0 KB, 729 lines. GOAT1 (30 Dec 2026): what the goats of one pen do. Rules only, no drawing: where each one stands, which way it looks, how it moves. They graze, walk about, climb on a rock, lie down at
```
godot/scripts/goat_herd.gd:30 static func cfg() -> Dictionary
godot/scripts/goat_herd.gd:35 func _init(pen: Dictionary, n: int, of_seed: int, height: Callable) -> void
godot/scripts/goat_herd.gd:73 func _add_young(n: int) -> void
godot/scripts/goat_herd.gd:87 func _by_her(g: Dictionary) -> Vector2
godot/scripts/goat_herd.gd:92 func _strayed(g: Dictionary) -> bool
godot/scripts/goat_herd.gd:98 func on_floor(p: Vector2) -> bool
godot/scripts/goat_herd.gd:102 func height(p: Vector2) -> float
godot/scripts/goat_herd.gd:107 func open_at(p: Vector2, by := -1.0) -> bool
godot/scripts/goat_herd.gd:136 func _outlines(r: float) -> Array
godot/scripts/goat_herd.gd:144 func clear(a: Vector2, b: Vector2) -> bool
godot/scripts/goat_herd.gd:161 func _find_hop() -> void
godot/scripts/goat_herd.gd:212 func _lay_net() -> void
godot/scripts/goat_herd.gd:226 func _net_step() -> float
godot/scripts/goat_herd.gd:231 func _seen(p: Vector2) -> Array
godot/scripts/goat_herd.gd:240 func _sees(of: Dictionary, p: Vector2) -> bool
godot/scripts/goat_herd.gd:248 func _all_from(first: Array) -> Dictionary
godot/scripts/goat_herd.gd:262 func _linked(i: int, j: int) -> bool
godot/scripts/goat_herd.gd:270 func can_go_home(p: Vector2) -> bool
godot/scripts/goat_herd.gd:275 func _find_beds() -> void
godot/scripts/goat_herd.gd:287 static func time_of(hour: float, early: float) -> String
godot/scripts/goat_herd.gd:296 func settle(hour: float) -> void
godot/scripts/goat_herd.gd:326 func _bed(g: Dictionary, i: int) -> void
godot/scripts/goat_herd.gd:336 func gate_in() -> Vector2
godot/scripts/goat_herd.gd:340 func _put(g: Dictionary, p: Vector2) -> void
godot/scripts/goat_herd.gd:349 func _slope(p: Vector2) -> Vector2
godot/scripts/goat_herd.gd:357 func _along(p: Vector2) -> float
godot/scripts/goat_herd.gd:366 func _spot(g: Dictionary, near: bool)
godot/scripts/goat_herd.gd:384 func _go(g: Dictionary, to: Vector2, then: String) -> bool
godot/scripts/goat_herd.gd:397 func _way(a: Vector2, b: Vector2) -> Array
godot/scripts/goat_herd.gd:423 func _round(a: Vector2, b: Vector2) -> Array
godot/scripts/goat_herd.gd:463 func _piece(a: Vector2, b: Vector2, how: String) -> Array
godot/scripts/goat_herd.gd:472 func _climb(g: Dictionary) -> bool
godot/scripts/goat_herd.gd:503 func _feet_up(g: Dictionary, R: Dictionary) -> bool
godot/scripts/goat_herd.gd:533 func _off(g: Dictionary, to: Vector2) -> Array
godot/scripts/goat_herd.gd:554 func _home(g: Dictionary, i: int) -> bool
godot/scripts/goat_herd.gd:568 func _front(i: int) -> Vector2
godot/scripts/goat_herd.gd:576 func step(dt: float, hour: float, fast := 1.0) -> void
godot/scripts/goat_herd.gd:612 func _choose(g: Dictionary, i: int, now: String) -> void
godot/scripts/goat_herd.gd:654 func _walk(g: Dictionary, far: float, dt: float) -> void
godot/scripts/goat_herd.gd:710 func faults() -> Array
```

## godot/scripts/goats.gd
5.2 KB, 128 lines. GOAT1 (30 Dec 2026, Adam: "CHEESE!!!"): goat pens. Rules only: how many goats a pen has, how much cheese they give, and which cheesemaker works it. How a pen is laid out on its plot of
```
godot/scripts/goats.gd:15 static func ready() -> void
godot/scripts/goats.gd:21 static func know(services: Array) -> bool
godot/scripts/goats.gd:31 static func at(p: Vector2)
godot/scripts/goats.gd:41 static func count(area: float) -> int
godot/scripts/goats.gd:48 static func crates(goats: int) -> int
godot/scripts/goats.gd:53 static func goats_of(s: Dictionary) -> int
godot/scripts/goats.gd:58 static func middle(s: Dictionary) -> Vector2
godot/scripts/goats.gd:66 static func reach(s: Dictionary) -> float
godot/scripts/goats.gd:71 static func grounds() -> Array
godot/scripts/goats.gd:82 static func for_town(tid: int) -> Dictionary
godot/scripts/goats.gd:91 static func share(houses: Array, herds: Array) -> Dictionary
godot/scripts/goats.gd:116 static func worker(s: Dictionary, houses: Array) -> String
godot/scripts/goats.gd:126 static func words(k: String) -> String
```

## godot/scripts/goats_view.gd
13.9 KB, 349 lines. GOAT1 (30 Dec 2026): draws the goats of every pen. One mesh (kit/people/goat.res), a pen's goats in one MultiMesh; their legs, necks and tails move on the card (shaders/goat.gdshader).
```
godot/scripts/goats_view.gd:28 func _init(of) -> void
godot/scripts/goats_view.gd:33 static func on() -> bool
godot/scripts/goats_view.gd:38 static func material() -> ShaderMaterial
godot/scripts/goats_view.gd:50 func clear() -> void
godot/scripts/goats_view.gd:59 func _away(k: Vector2) -> void
godot/scripts/goats_view.gd:64 func _process(delta: float) -> void
godot/scripts/goats_view.gd:73 func _all(delta: float) -> void
godot/scripts/goats_view.gd:104 func _who(cam: Camera3D) -> void
godot/scripts/goats_view.gd:140 static func _in_picture(cam: Camera3D, at: Vector3, r: float) -> bool
godot/scripts/goats_view.gd:144 func _make(s: Dictionary, mark: int) -> Dictionary
godot/scripts/goats_view.gd:171 static func facts(s: Dictionary) -> Dictionary
godot/scripts/goats_view.gd:179 static func laid_out(m: Dictionary, poly: PackedVector2Array, at: Vector2, yaw: float, gate: Array) -> Dictionary
godot/scripts/goats_view.gd:200 static func top_of(variant: String) -> Array
godot/scripts/goats_view.gd:219 static func footholds(variant: String) -> Array
godot/scripts/goats_view.gd:270 func _gate(s: Dictionary) -> Dictionary
godot/scripts/goats_view.gd:298 static func _on(p: Vector2) -> Vector3
godot/scripts/goats_view.gd:302 static func _piece(to: Node3D, piece: Array, at: Transform3D, far: float) -> void
godot/scripts/goats_view.gd:312 func _swing(G: Dictionary, want: float, dt: float) -> void
godot/scripts/goats_view.gd:324 func _passes(G: Dictionary) -> bool
godot/scripts/goats_view.gd:337 func _put(P: Dictionary) -> void
```

## godot/scripts/goods_live.gd
13.7 KB, 293 lines. O11 step 3 (28 Dec 2026): the goods that are sold but not eaten (firewood, wine, oil, pottery, clothing) are carried live, crate by crate, like the foods (LiveFish): made at the maker's house, carried
```
godot/scripts/goods_live.gd:14 static func cfg() -> Dictionary
godot/scripts/goods_live.gd:22 static func keys() -> Array
godot/scripts/goods_live.gd:32 static func has(key: String) -> bool
godot/scripts/goods_live.gd:36 static func key_of(sum_good: String) -> String
godot/scripts/goods_live.gd:40 static func sum_name(key: String) -> String
godot/scripts/goods_live.gd:45 static func class_of(key: String) -> int
godot/scripts/goods_live.gd:58 static func plan(tid: int, w: Dictionary, P: Dictionary, at_of: Dictionary, at_key: Dictionary, key_for: Callable, way: Callable, deliver: Callable, breathe := Callable()) -> void
godot/scripts/goods_live.gd:128 static func keepers(w: Dictionary, P: Dictionary, stalls: Array) -> void
godot/scripts/goods_live.gd:150 static func take_over(T: Dictionary, book: Dictionary, P: Dictionary) -> void
godot/scripts/goods_live.gd:171 static func bought(T: Dictionary, good: String, fam: String) -> bool
godot/scripts/goods_live.gd:175 static func _got(T: Dictionary, good: String, fam: String) -> void
godot/scripts/goods_live.gd:180 static func own(T: Dictionary, L: Dictionary) -> void
godot/scripts/goods_live.gd:187 static func _some(T: Dictionary, D: LiveDay, place: String, good: String) -> bool
godot/scripts/goods_live.gd:192 static func _buy(T: Dictionary, D: LiveDay, good: String, fam: String, places: Array) -> bool
godot/scripts/goods_live.gd:220 static func walk(T: Dictionary, D: LiveDay, fam: String) -> void
godot/scripts/goods_live.gd:232 static func rest_of(T: Dictionary, D: LiveDay, good: String) -> void
godot/scripts/goods_live.gd:245 static func from_noon(t: float) -> bool
godot/scripts/goods_live.gd:250 static func want_at(T: Dictionary, place: String, good: String) -> int
godot/scripts/goods_live.gd:260 static func new_day(T: Dictionary) -> void
godot/scripts/goods_live.gd:273 static func join(T: Dictionary, w: Dictionary) -> void
```

## godot/scripts/gozzo_new.gd
15.6 KB, 364 lines. H1: draws the new gozzo and its crew (kit/props/gozzo/gozzo.res, made by tools/bake_gozzo.gd). make() gives the boat for PropKit; one
```
godot/scripts/gozzo_new.gd:38 static func on() -> bool
godot/scripts/gozzo_new.gd:42 static func ready() -> void
godot/scripts/gozzo_new.gd:83 static func _figure(sheet: String) -> ShaderMaterial
godot/scripts/gozzo_new.gd:91 static func _mesh(to: Node, name: String, mesh: Mesh, sooner: float) -> MeshInstance3D
godot/scripts/gozzo_new.gd:101 static func make(variant: String, colours: Dictionary) -> Node3D
godot/scripts/gozzo_new.gd:119 static func ashore(root: Node3D, boat_: Node3D) -> void
godot/scripts/gozzo_new.gd:129 static func paint() -> ShaderMaterial
godot/scripts/gozzo_new.gd:134 static func board(to: Node3D, place: int) -> GozzoNew
godot/scripts/gozzo_new.gd:161 static func clothes(place: int) -> Vector3
godot/scripts/gozzo_new.gd:175 func _hold(seconds: float) -> void
godot/scripts/gozzo_new.gd:189 func sail(state: String, at: Vector2, yaw: float, home: Vector2, seconds: float, left := INF) -> float
godot/scripts/gozzo_new.gd:229 func up(him: bool, the_child: bool) -> void
godot/scripts/gozzo_new.gd:237 func take_over(was: GozzoNew) -> void
godot/scripts/gozzo_new.gd:255 func fade(much: float) -> void
godot/scripts/gozzo_new.gd:265 func _show() -> void
godot/scripts/gozzo_new.gd:299 func behind() -> bool
godot/scripts/gozzo_new.gd:304 func manned() -> bool
godot/scripts/gozzo_new.gd:309 func behind_or_busy() -> bool
godot/scripts/gozzo_new.gd:315 func time_left(day: float, until: float, seconds: float, clock: float, out := false, stays := 1.0) -> float
godot/scripts/gozzo_new.gd:326 static func _speed(old: float, was: float, now: float, seconds: float) -> float
godot/scripts/gozzo_new.gd:336 func dip(sea: Sea, eye: Vector3) -> void
```

## godot/scripts/graphics_page.gd
7.4 KB, 208 lines. GS1 (28 Dec 2026): Menu, Graphics: the page in the Menu's place, so that the town stays in view, and the small counter of pictures a second. Only buttons and clicks: what
```
godot/scripts/graphics_page.gd:16 func setup(game_ui) -> void
godot/scripts/graphics_page.gd:106 func _light_tab() -> void
godot/scripts/graphics_page.gd:145 func _env() -> Environment
godot/scripts/graphics_page.gd:150 func _say_look() -> void
godot/scripts/graphics_page.gd:158 func open_light() -> void
godot/scripts/graphics_page.gd:163 func _button(to: Control, text: String, tip: String, called: String, does: Callable) -> Button
godot/scripts/graphics_page.gd:170 func open() -> void
godot/scripts/graphics_page.gd:177 func graphics_changed(_what: Array) -> void
godot/scripts/graphics_page.gd:200 func _tight(b: Button) -> void
godot/scripts/graphics_page.gd:207 func _count() -> void
```

## godot/scripts/ground_cover.gd
55.7 KB, 1253 lines. What lies on the open ground round the town (drawing only; no rules):
```
godot/scripts/ground_cover.gd:44 func _ready() -> void
godot/scripts/ground_cover.gd:88 func add_button(box: Control) -> void
godot/scripts/ground_cover.gd:96 func rebuild() -> void
godot/scripts/ground_cover.gd:104 func replant() -> void
godot/scripts/ground_cover.gd:111 func know_ground() -> void
godot/scripts/ground_cover.gd:118 func plant() -> void
godot/scripts/ground_cover.gd:137 func give_way() -> bool
godot/scripts/ground_cover.gd:188 func _is_new(shape, was: Dictionary) -> bool
godot/scripts/ground_cover.gd:194 static func _box(shape) -> Rect2
godot/scripts/ground_cover.gd:203 func _stamp(ix: int, iz: int, v: float) -> void
godot/scripts/ground_cover.gd:212 func wear_at(p: Vector2) -> float
godot/scripts/ground_cover.gd:223 func _paint_wear() -> void
godot/scripts/ground_cover.gd:327 func _stamp_poly(poly: Array, reach: float, edge: float, inner: float) -> void
godot/scripts/ground_cover.gd:340 func _poly_stamps(poly: Array, reach: float, edge: float, inner: float) -> Array
godot/scripts/ground_cover.gd:374 func _noise_at(u: float, v: float) -> float
godot/scripts/ground_cover.gd:387 func _candidates(mid: Vector2, me: int) -> bool
godot/scripts/ground_cover.gd:409 static func _row_rng(W: Dictionary, number: int) -> RandomNumberGenerator
godot/scripts/ground_cover.gd:417 func _low_plants(mid: Vector2, W: Dictionary) -> bool
godot/scripts/ground_cover.gd:481 func _bushes(mid: Vector2, W: Dictionary) -> bool
godot/scripts/ground_cover.gd:547 func _stand(p: Vector2, what: String, far: float) -> void
godot/scripts/ground_cover.gd:553 func beside(p: Vector2, what: String, far: float) -> Variant
godot/scripts/ground_cover.gd:561 func _beside_cliff(p: Vector2, at: Array) -> float
godot/scripts/ground_cover.gd:577 static func _height(x: float, z: float) -> float
godot/scripts/ground_cover.gd:585 func _stones(mid: Vector2, W: Dictionary) -> bool
godot/scripts/ground_cover.gd:622 func _scatter() -> bool
godot/scripts/ground_cover.gd:709 func on_new_ground(r: Rect2, pace, turn: int) -> void
godot/scripts/ground_cover.gd:747 func _piece_of(key: Array) -> Rect2
godot/scripts/ground_cover.gd:755 func _on_terrace(p: Vector2, small: bool, wide: float, luck: float) -> float
godot/scripts/ground_cover.gd:775 func _not_wanted(now_kept: Dictionary, was: Dictionary) -> void
godot/scripts/ground_cover.gd:786 func _wear_round(mid: Vector2) -> int
godot/scripts/ground_cover.gd:797 func _strays(isle: int) -> Array
godot/scripts/ground_cover.gd:809 func _wear_in(r: Rect2) -> int
godot/scripts/ground_cover.gd:822 func _plant_isle(isle: int, me: int, only := Rect2(), own_pace = null) -> Array
godot/scripts/ground_cover.gd:943 func _real_one(cnd: Array, groups: Dictionary) -> void
godot/scripts/ground_cover.gd:993 func _with_others(cnd: Array, size: float, G: Dictionary, arr: Array) -> void
godot/scripts/ground_cover.gd:1022 func _room(p: Vector2, r: float, trodden: float) -> bool
godot/scripts/ground_cover.gd:1033 func _know_built() -> void
godot/scripts/ground_cover.gd:1054 func suits(p: Vector2) -> bool
godot/scripts/ground_cover.gd:1063 func _process(_dt: float) -> void
godot/scripts/ground_cover.gd:1086 func _blades(rng: RandomNumberGenerator, n: int, height: float, width: float, lean: float, base: Color, tip: Color) -> ArrayMesh
godot/scripts/ground_cover.gd:1119 func _shrub(rng: RandomNumberGenerator) -> ArrayMesh
godot/scripts/ground_cover.gd:1162 func _spiky(rng: RandomNumberGenerator, which: int) -> ArrayMesh
godot/scripts/ground_cover.gd:1206 func _dome(rng: RandomNumberGenerator, lobes: int) -> ArrayMesh
godot/scripts/ground_cover.gd:1244 func _mesh(v: PackedVector3Array, nr: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array) -> ArrayMesh
```

## godot/scripts/ground_use.gd
17.9 KB, 433 lines. LOOK2 (28 Dec 2026): the ground shows use. Drawing only, no rule knows of it. A second small map beside the trodden ground (GroundCover._wear, which stays what it was for everybody
```
godot/scripts/ground_use.gd:27 func _init(cover_) -> void
godot/scripts/ground_use.gd:32 static func on() -> bool
godot/scripts/ground_use.gd:37 static func two() -> bool
godot/scripts/ground_use.gd:42 func to_shader() -> void
godot/scripts/ground_use.gd:60 func work() -> void
godot/scripts/ground_use.gd:139 static func _lay(s: Array, q: Rect2i, r: Rect2i, out: PackedFloat32Array) -> void
godot/scripts/ground_use.gd:162 func _put(out: Dictionary, whole: Rect2i, kind: int, a: Vector2, b: Vector2, n: Dictionary) -> void
godot/scripts/ground_use.gd:176 func _sources(size: Vector2i) -> Dictionary
godot/scripts/ground_use.gd:207 func _tracks(out: Dictionary, size: Vector2i, pace, me: int) -> bool
godot/scripts/ground_use.gd:289 func _track(out: Dictionary, whole: Rect2i, a: Vector2, b: Vector2, T: Dictionary, near: Array, kept: Dictionary, pace, me: int) -> Variant
godot/scripts/ground_use.gd:310 func _find(a: Vector2, b: Vector2, T: Dictionary, near: Array, pace, me: int) -> Variant
godot/scripts/ground_use.gd:340 static func _among(f, line: PackedVector2Array, near: Array, most: float) -> bool
godot/scripts/ground_use.gd:364 static func _hard_going(f, line: PackedVector2Array, most: float) -> bool
godot/scripts/ground_use.gd:376 static func _barred(f, a: Vector2, b: Vector2) -> bool
godot/scripts/ground_use.gd:388 func _where_lanes_meet(f) -> Array
godot/scripts/ground_use.gd:418 func at(p: Vector2) -> float
godot/scripts/ground_use.gd:426 func bare_at(p: Vector2) -> float
```

## godot/scripts/growth.gd
0.4 KB, 12 lines. The speed at which families come (v1.34), and what makes one free place better than another. Who lives where
```
godot/scripts/growth.gd:10 static func ready() -> void
```

## godot/scripts/growth_bar.gd
2.8 KB, 70 lines. GROW1 (30 Dec 2026): how far his trees or vines have grown, as a picture: a bar with a piece for each year, filled up to today, the fruit at the end of each year as big as what is picked then, and beside it a
```
godot/scripts/growth_bar.gd:15 static func make(parent: Node, crop: String, g: Dictionary, wide := 280.0) -> GrowthBar
godot/scripts/growth_bar.gd:41 func _bar(c: Control) -> void
godot/scripts/growth_bar.gd:64 func _sun(c: Control) -> void
```

## godot/scripts/gull_mesh.gd
6.6 KB, 136 lines. GULL1 (30 Dec 2026): the one model of a gull, made here from a few numbers: some 400 triangles, bow at +z as with the boats, left wing at +x, life size (1.4 m from tip to tip), its middle at the origin.
```
godot/scripts/gull_mesh.gd:15 static func make() -> ArrayMesh
godot/scripts/gull_mesh.gd:33 static func _v(st: SurfaceTool, p: Vector3, uv: Vector2, part: float, side := 0.0) -> void
godot/scripts/gull_mesh.gd:40 static func _tube(st: SurfaceTool, group: int, rings: Array, part: float, n: int, shut: bool) -> void
godot/scripts/gull_mesh.gd:66 static func _tail(st: SurfaceTool) -> void
godot/scripts/gull_mesh.gd:83 static func _wing(st: SurfaceTool, side: float) -> void
godot/scripts/gull_mesh.gd:98 static func _folded(st: SurfaceTool, side: float) -> void
godot/scripts/gull_mesh.gd:114 static func _leg(st: SurfaceTool, side: float) -> void
godot/scripts/gull_mesh.gd:125 static func _eye(st: SurfaceTool, side: float) -> void
```

## godot/scripts/gulls.gd
30.9 KB, 787 lines. GULL1 (30 Dec 2026, Adam: "Sea gulls following fishing ship"): how gulls fly and where they sit. Rules only: no node, no drawing, and nothing in the game's rules asks them. Who tells them where the
```
godot/scripts/gulls.gd:81 static func ready() -> void
godot/scripts/gulls.gd:86 func _init() -> void
godot/scripts/gulls.gd:91 static func fishy(L: Dictionary) -> bool
godot/scripts/gulls.gd:96 static func about(hour: float, own := 0.0) -> bool
godot/scripts/gulls.gd:104 static func many(fish: int, key: String) -> int
godot/scripts/gulls.gd:112 static func by_day(hour: float) -> bool
godot/scripts/gulls.gd:116 func forget() -> void
godot/scripts/gulls.gd:126 func has(key: String) -> bool
godot/scripts/gulls.gd:130 func new_ground() -> void
godot/scripts/gulls.gd:136 func knows(p: Vector2, us: int) -> bool
godot/scripts/gulls.gd:152 func low(p: Vector2) -> float
godot/scripts/gulls.gd:161 func _corner(c: Vector2i) -> float
godot/scripts/gulls.gd:187 func _held(p: Vector3, by := 0.0, those := solids) -> Vector3
godot/scripts/gulls.gd:235 func step(dt: float, at_once := false) -> void
godot/scripts/gulls.gd:264 func _muster(at_once: bool) -> void
godot/scripts/gulls.gd:291 func _new(key: String, no: int) -> Bird
godot/scripts/gulls.gd:307 func _comes(key: String, F: Dictionary, no: int, at_once: bool) -> Bird
godot/scripts/gulls.gd:314 func _place(b: Bird, F: Dictionary, at_once: bool) -> void
godot/scripts/gulls.gd:333 func _away(b: Bird, nth: int) -> void
godot/scripts/gulls.gd:354 func _up_and_away(b: Bird) -> void
godot/scripts/gulls.gd:363 func scare(b: Bird) -> void
godot/scripts/gulls.gd:368 func _sitter(key: String, at_once: bool) -> Bird
godot/scripts/gulls.gd:394 func _sits(b: Bird, P: Dictionary) -> void
godot/scripts/gulls.gd:407 static func foot() -> float
godot/scripts/gulls.gd:414 func _turns(key: String, dt: float) -> void
godot/scripts/gulls.gd:461 func _beside(F: Dictionary, kind: String, side: float) -> Vector3
godot/scripts/gulls.gd:467 static func _real(at: Vector3, F: Dictionary) -> Vector3
godot/scripts/gulls.gd:472 func _point(b: Bird, F: Dictionary) -> void
godot/scripts/gulls.gd:497 func _fly(b: Bird, dt: float) -> void
godot/scripts/gulls.gd:590 func _wings(b: Bird, dt: float, strong: float) -> void
godot/scripts/gulls.gd:597 func _steer(b: Bird, at: Vector2, goal: Vector3) -> void
godot/scripts/gulls.gd:628 func _hold_off(b: Bird, dt: float, came: Vector3) -> void
godot/scripts/gulls.gd:646 func _hang(b: Bird, dt: float) -> void
godot/scripts/gulls.gd:683 func _sit(b: Bird, dt: float) -> void
godot/scripts/gulls.gd:701 func _rises(b: Bird) -> void
godot/scripts/gulls.gd:710 func _lands(b: Bird, P: Dictionary) -> void
godot/scripts/gulls.gd:721 func _curve(b: Bird, dt: float) -> void
godot/scripts/gulls.gd:765 func _round_perch(b: Bird, P: Dictionary) -> void
godot/scripts/gulls.gd:781 func stands(b: Bird) -> Transform3D
```

## godot/scripts/gulls_view.gd
24.3 KB, 616 lines. GULL1 (30 Dec 2026): draws the gulls (scripts/gulls.gd says how they fly and where they sit) and tells them what is there: which boats have fish aboard, where one can sit, what stands in the way.
```
godot/scripts/gulls_view.gd:39 func _init(of, on_sea: Sea) -> void
godot/scripts/gulls_view.gd:49 static func on() -> bool
godot/scripts/gulls_view.gd:54 static func material() -> ShaderMaterial
godot/scripts/gulls_view.gd:68 func _ready() -> void
godot/scripts/gulls_view.gd:92 func clear() -> void
godot/scripts/gulls_view.gd:107 func _process(delta: float) -> void
godot/scripts/gulls_view.gd:114 func _all(delta: float) -> void
godot/scripts/gulls_view.gd:158 func _boats(mid: Vector3) -> void
godot/scripts/gulls_view.gd:229 func _tell(dt: float, _delta: float) -> void
godot/scripts/gulls_view.gd:274 static func _free_side(boat: Node3D) -> float
godot/scripts/gulls_view.gd:284 func _heights() -> void
godot/scripts/gulls_view.gd:303 func _buildings() -> void
godot/scripts/gulls_view.gd:318 func _stands(box: Rect2, high: float) -> void
godot/scripts/gulls_view.gd:325 func _top(c: Vector2i) -> float
godot/scripts/gulls_view.gd:340 func _perches(mid: Vector3, delta: float) -> void
godot/scripts/gulls_view.gd:379 func _stands_yet(P: Dictionary) -> bool
godot/scripts/gulls_view.gd:383 func _shy(at: Vector3) -> bool
godot/scripts/gulls_view.gd:404 func _places(mid: Vector2) -> Array
godot/scripts/gulls_view.gd:432 static func _between(two: Array, at: Vector2) -> int
godot/scripts/gulls_view.gd:437 func _on_pier(s: Dictionary) -> Array
godot/scripts/gulls_view.gd:456 func _on_wall(s: Dictionary) -> Array
godot/scripts/gulls_view.gd:484 func _on_roof(h: Dictionary, n: Node3D) -> Array
godot/scripts/gulls_view.gd:517 func _on_tiles(P: Dictionary) -> void
godot/scripts/gulls_view.gd:536 static func tips(mesh: Mesh) -> Array
godot/scripts/gulls_view.gd:559 func _pick(spots: Array, n: int, to: Vector2, seed_at: Vector2) -> Array
godot/scripts/gulls_view.gd:580 func _air(p: Vector3, rng: RandomNumberGenerator) -> Vector3
godot/scripts/gulls_view.gd:602 func _show(_dt: float) -> void
```

## godot/scripts/hand_carts.gd
5.3 KB, 91 lines. HC2 (29 Dec 2026): what the dockhouse's workers push, as it is seen: a wooden sack truck (kit/props/street/sack_truck.glb), tipped back to the hands, its two small wheels turning, and on it a small stack that
```
godot/scripts/hand_carts.gd:9 func push(where: Transform3D, slope: float, ahead: float, grip: Vector3, metres: float, goods: Array, n: int) -> void
godot/scripts/hand_carts.gd:32 static func how_much(good: String, n: int) -> int
godot/scripts/hand_carts.gd:38 static func stack(good: String, lev: int) -> Array
godot/scripts/hand_carts.gd:78 func _put_all(key: String, where: Transform3D, what: Callable) -> void
```

## godot/scripts/hand_loads.gd
20.2 KB, 442 lines. E2: what people carry, in both arms, on a shoulder or hanging from a hand: the goods models of the carts and boats, small.
```
godot/scripts/hand_loads.gd:32 static func hands_ready() -> void
godot/scripts/hand_loads.gd:37 func _init() -> void
godot/scripts/hand_loads.gd:47 static func way(good: String) -> String
godot/scripts/hand_loads.gd:53 static func pieces(good: String, lev: int) -> Array
godot/scripts/hand_loads.gd:76 func dressed(m: Material, kind: String, f: int) -> Material
godot/scripts/hand_loads.gd:99 func spot(who: String, f: int, on_: float, hold: String) -> Transform3D
godot/scripts/hand_loads.gd:108 func _work_out_spots() -> void
godot/scripts/hand_loads.gd:120 func pushes() -> int
godot/scripts/hand_loads.gd:125 func hangs() -> int
godot/scripts/hand_loads.gd:129 func clear() -> void
godot/scripts/hand_loads.gd:143 func carry(where: Transform3D, who: String, f: int, on_: float, good: String, n: int, far: bool, from := Vector3.ZERO, k := 1.0, seen_ := 1.0) -> int
godot/scripts/hand_loads.gd:184 func _faint(mm: MultiMesh, like: GeometryInstance3D, at: Transform3D, much: float) -> void
godot/scripts/hand_loads.gd:201 func _read(good: String) -> bool
godot/scripts/hand_loads.gd:222 func _worked_out(good: String, lev: int) -> Dictionary
godot/scripts/hand_loads.gd:248 func done() -> void
godot/scripts/hand_loads.gd:286 func _made(p: Dictionary) -> Array
godot/scripts/hand_loads.gd:296 static func simple_shape() -> ArrayMesh
godot/scripts/hand_loads.gd:317 static func pole() -> ArrayMesh
godot/scripts/hand_loads.gd:345 static func bucket(full: bool) -> ArrayMesh
```

## godot/scripts/harbour_master.gd
18.8 KB, 413 lines. M1 (stone and quay run): one harbour master gives every boat of a town its place, so no two overlap. Rules only: nothing here
```
godot/scripts/harbour_master.gd:17 static func ready() -> void
godot/scripts/harbour_master.gd:23 static func allot(boats: Array, W: Dictionary, kept := {}) -> Dictionary
godot/scripts/harbour_master.gd:49 static func _give(out: Dictionary, taken: Array, b: Dictionary, sp: Dictionary) -> void
godot/scripts/harbour_master.gd:60 static func is_big(b: Dictionary) -> bool
godot/scripts/harbour_master.gd:66 static func _first(b: Dictionary, W: Dictionary, taken: Array, out: Dictionary) -> Dictionary
godot/scripts/harbour_master.gd:103 static func _ramp_free(id: String, out: Dictionary) -> bool
godot/scripts/harbour_master.gd:110 static func _on_ramp(r: Dictionary) -> Dictionary
godot/scripts/harbour_master.gd:115 static func _again(b: Dictionary, id: Dictionary, W: Dictionary, taken: Array, out: Dictionary) -> Dictionary
godot/scripts/harbour_master.gd:138 static func _on_deck(b: Dictionary, h: Dictionary, W: Dictionary, taken: Array) -> Dictionary
godot/scripts/harbour_master.gd:161 static func _land(L: Dictionary, foot: Vector2, p: Vector2, half: float) -> Vector2
godot/scripts/harbour_master.gd:165 static func _deck_place(b: Dictionary, h: Dictionary, side: float, t: float, W: Dictionary, taken: Array) -> Dictionary
godot/scripts/harbour_master.gd:220 static func _on_beach(b: Dictionary, s: Dictionary, W: Dictionary, taken: Array) -> Dictionary
godot/scripts/harbour_master.gd:235 static func backs_off(b: Dictionary, s: Dictionary, W: Dictionary) -> Dictionary
godot/scripts/harbour_master.gd:259 static func swing() -> Vector2
godot/scripts/harbour_master.gd:265 static func _on_buoy(b: Dictionary, at: Vector2, W: Dictionary, taken: Array) -> Dictionary
godot/scripts/harbour_master.gd:276 static func _ways_out(out: Dictionary, W: Dictionary) -> void
godot/scripts/harbour_master.gd:322 static func hull(at: Vector2, h: Vector2, ln: float, bm: float, fore := 0.0, sides := 0.0) -> Array
godot/scripts/harbour_master.gd:329 static func strip(a: Vector2, b: Vector2, wide: float, across: float) -> Array
godot/scripts/harbour_master.gd:336 static func solid(poly: Array) -> Dictionary
godot/scripts/harbour_master.gd:346 static func _hits(poly: Array, others: Array) -> bool
godot/scripts/harbour_master.gd:356 static func _on_places(poly: Array, taken: Array, lanes_too: bool) -> bool
godot/scripts/harbour_master.gd:367 static func _afloat(at: Vector2, h: Vector2, ln: float, bm: float, need: float, W: Dictionary) -> bool
godot/scripts/harbour_master.gd:377 static func _wet(a: Vector2, b: Vector2, need: float, W: Dictionary) -> bool
godot/scripts/harbour_master.gd:386 static func room(h: Dictionary, W: Dictionary, gozzo: Dictionary, big: Dictionary) -> Array
godot/scripts/harbour_master.gd:401 static func clashes(spots: Dictionary) -> Array
```

## godot/scripts/harbour_site.gd
23.3 KB, 584 lines. W1 (plots, checks and cliffs run, 24 Dec 2026): a quay, pier or breakwall begun before the town has all its stone and wood.
```
godot/scripts/harbour_site.gd:21 static func ready() -> void
godot/scripts/harbour_site.gd:26 static func on() -> bool
godot/scripts/harbour_site.gd:31 static func is_one(s: Dictionary) -> bool
godot/scripts/harbour_site.gd:35 static func begin(price: Dictionary, pace_ := 0.0) -> Dictionary
godot/scripts/harbour_site.gd:46 static func metres(s: Dictionary) -> float
godot/scripts/harbour_site.gd:55 static func pace(kind: String, long: float) -> float
godot/scripts/harbour_site.gd:62 static func sunrises(kind: String, long: float) -> int
godot/scripts/harbour_site.gd:67 static func paced(site: Dictionary) -> bool
godot/scripts/harbour_site.gd:72 static func left(s: Dictionary) -> int
godot/scripts/harbour_site.gd:77 static func sunrise_words(n: int) -> String
godot/scripts/harbour_site.gd:83 static func time_words(kind: String, m: float) -> String
godot/scripts/harbour_site.gd:90 static func left_words(s: Dictionary) -> String
godot/scripts/harbour_site.gd:104 static func idle(s: Dictionary) -> bool
godot/scripts/harbour_site.gd:110 static func need_for(site: Dictionary, share_: float) -> Dictionary
godot/scripts/harbour_site.gd:120 static func asks(s: Dictionary) -> Dictionary
godot/scripts/harbour_site.gd:134 static func fetches(s: Dictionary, lies: Dictionary) -> Dictionary
godot/scripts/harbour_site.gd:148 static func ready_share(s: Dictionary) -> float
godot/scripts/harbour_site.gd:164 static func ready_stretch(s: Dictionary) -> float
godot/scripts/harbour_site.gd:172 static func calms(s: Dictionary) -> Dictionary
godot/scripts/harbour_site.gd:192 static func begin_timed(price: Dictionary, secs: float) -> Dictionary
godot/scripts/harbour_site.gd:200 static func timed(s: Dictionary) -> bool
godot/scripts/harbour_site.gd:205 static func waits(s: Dictionary) -> bool
godot/scripts/harbour_site.gd:209 static func timed_over(s: Dictionary) -> bool
godot/scripts/harbour_site.gd:214 static func light(t: float) -> float
godot/scripts/harbour_site.gd:221 static func far(site: Dictionary) -> float
godot/scripts/harbour_site.gd:226 static func short(price: Dictionary, stock: Dictionary) -> Dictionary
godot/scripts/harbour_site.gd:235 static func wants(site: Dictionary) -> Dictionary
godot/scripts/harbour_site.gd:245 static func on_way(site: Dictionary, good := "") -> int
godot/scripts/harbour_site.gd:253 static func lacks(site: Dictionary) -> Dictionary
godot/scripts/harbour_site.gd:262 static func done(site: Dictionary) -> bool
godot/scripts/harbour_site.gd:267 static func share(site: Dictionary) -> float
godot/scripts/harbour_site.gd:276 static func step(site: Dictionary) -> int
godot/scripts/harbour_site.gd:282 static func stands(site: Dictionary) -> float
godot/scripts/harbour_site.gd:294 static func now() -> float
godot/scripts/harbour_site.gd:299 static func reset() -> void
godot/scripts/harbour_site.gd:304 static func lay_from(site: Dictionary, was: float) -> void
godot/scripts/harbour_site.gd:314 static func _light_day() -> float
godot/scripts/harbour_site.gd:320 static func last_part(area: float, was: float, far_end: bool) -> Dictionary
godot/scripts/harbour_site.gd:327 static func day_secs() -> float
godot/scripts/harbour_site.gd:333 static func laid(s: Dictionary) -> Array
godot/scripts/harbour_site.gd:357 static func still_laid(s: Dictionary) -> bool
godot/scripts/harbour_site.gd:362 static func heap(site: Dictionary) -> Dictionary
godot/scripts/harbour_site.gd:372 static func spare(stock: Dictionary, houses: Dictionary, keeps := {}) -> Dictionary
godot/scripts/harbour_site.gd:380 static func kept(houses: Dictionary, keeps: Dictionary) -> Dictionary
godot/scripts/harbour_site.gd:393 static func day(sites: Array, stock: Dictionary, left_: Dictionary, names := [], kept_ := {}, want_ := []) -> Array
godot/scripts/harbour_site.gd:436 static func back(site: Dictionary, part: float) -> Dictionary
godot/scripts/harbour_site.gd:448 static func words(goods: Dictionary) -> String
godot/scripts/harbour_site.gd:457 static func short_words(price: Dictionary, stock: Dictionary, town: String) -> String
godot/scripts/harbour_site.gd:469 static func colour() -> Color
godot/scripts/harbour_site.gd:476 static func card(site: Dictionary, name: String, town: String, rest := "") -> String
godot/scripts/harbour_site.gd:505 static func why_words(site: Dictionary, town: String) -> String
godot/scripts/harbour_site.gd:519 static func cut_line(pts: Array, share_: float) -> Array
godot/scripts/harbour_site.gd:535 static func cut_quay(s: Dictionary, share_: float, far_end := false) -> Dictionary
```

## godot/scripts/harbour_site_view.gd
22.3 KB, 484 lines. W1 (plots, checks and cliffs run): a quay, pier or breakwall that is still being built, drawn for plot_field.gd: the part that is paid
```
godot/scripts/harbour_site_view.gd:13 func _init(field: PlotField) -> void
godot/scripts/harbour_site_view.gd:18 static func by_stones(s: Dictionary) -> bool
godot/scripts/harbour_site_view.gd:24 static func bed(s: Dictionary) -> Dictionary
godot/scripts/harbour_site_view.gd:31 static func growing(s: Dictionary) -> bool
godot/scripts/harbour_site_view.gd:36 static func step(s: Dictionary) -> int
godot/scripts/harbour_site_view.gd:50 static func part(s: Dictionary) -> Dictionary
godot/scripts/harbour_site_view.gd:80 static func laying(s: Dictionary) -> Array
godot/scripts/harbour_site_view.gd:89 static func outline(s: Dictionary) -> PackedVector2Array
godot/scripts/harbour_site_view.gd:112 static func _built(s: Dictionary, p: Dictionary, q: Vector2) -> bool
godot/scripts/harbour_site_view.gd:126 static func start(s: Dictionary) -> Array
godot/scripts/harbour_site_view.gd:140 func spots(s: Dictionary, n: int) -> Array
godot/scripts/harbour_site_view.gd:163 static func fall(q: Vector2) -> Vector2
godot/scripts/harbour_site_view.gd:168 func key(s: Dictionary) -> String
godot/scripts/harbour_site_view.gd:179 static func _heap_size(n: int) -> int
godot/scripts/harbour_site_view.gd:184 func say(root: Node3D, s: Dictionary) -> void
godot/scripts/harbour_site_view.gd:191 static func middle(s: Dictionary) -> Vector2
godot/scripts/harbour_site_view.gd:200 func draw(root: Node3D, s: Dictionary) -> void
godot/scripts/harbour_site_view.gd:267 func _heap(root: Node3D, s: Dictionary, g: String, size: int, q: Vector2) -> Node3D
godot/scripts/harbour_site_view.gd:285 func _begin(s: Dictionary, root: Node3D, lay: QuayLaying, heaps := []) -> void
godot/scripts/harbour_site_view.gd:292 func draw_last(root: Node3D, s: Dictionary) -> void
godot/scripts/harbour_site_view.gd:297 func look() -> void
godot/scripts/harbour_site_view.gd:327 func _show(w: Array) -> void
godot/scripts/harbour_site_view.gd:352 static func corners(ring: PackedVector2Array, reach: float, turn: float, apart: float) -> PackedInt32Array
godot/scripts/harbour_site_view.gd:384 func _stakes(root: Node3D, s: Dictionary, p: Dictionary, lay: QuayLaying = null) -> void
godot/scripts/harbour_site_view.gd:447 func _gone_at(s: Dictionary, lay: QuayLaying, q: Vector2) -> float
godot/scripts/harbour_site_view.gd:458 func _marked(root: Node3D, ropes: MeshBuilder) -> MeshInstance3D
godot/scripts/harbour_site_view.gd:472 func _rope(mb: MeshBuilder, a: Vector3, b: Vector3, thick := 0.0) -> void
```

## godot/scripts/haul.gd
18.4 KB, 431 lines. C3 (depth run): land and sea joined up. Rules only; numbers and the plain-words account are
```
godot/scripts/haul.gd:18 static func ready() -> void
godot/scripts/haul.gd:35 static func dock_speed(level: int) -> float
godot/scripts/haul.gd:45 static func crane(level: int) -> int
godot/scripts/haul.gd:54 static func dock_men(most: int) -> int
godot/scripts/haul.gd:60 static func heavy(good: String) -> bool
godot/scripts/haul.gd:67 static func side(n: int, good: String, dock: bool) -> int
godot/scripts/haul.gd:77 static func through(n: int, good: String, dock_a: bool, dock_b: bool) -> int
godot/scripts/haul.gd:84 static func overland(n: int, effort: float, way := {}) -> int
godot/scripts/haul.gd:106 static func land_way(a: Vector2, b: Vector2, height: Callable, hh: Households) -> Dictionary
godot/scripts/haul.gd:242 static func with_change(straight: Dictionary, via: Array) -> Dictionary
godot/scripts/haul.gd:266 static func is_cliff_step(p: Vector2, q: Vector2, yp: float, yq: float, height: Callable) -> bool
godot/scripts/haul.gd:284 static func land_map(a: Vector2, height: Callable, stop_at := Vector2.INF) -> Dictionary
godot/scripts/haul.gd:327 static func land_effort(a: Vector2, b: Vector2, height: Callable) -> float
godot/scripts/haul.gd:340 static func by_land(units: int, good: String, effort: float, mules: bool, way := {}, carts := false) -> Dictionary
godot/scripts/haul.gd:375 static func by_sea(units: int, metres: float, hold: int, dock_a: bool, dock_b: bool, level_a := 0, level_b := 0, good := "") -> Dictionary
godot/scripts/haul.gd:384 static func _load_hours(dock: bool, level: int) -> float
godot/scripts/haul.gd:388 static func _time(hours: float) -> String
godot/scripts/haul.gd:398 static func cheaper(land: Dictionary, sea: Dictionary) -> String
godot/scripts/haul.gd:411 static func words(land: Dictionary, sea: Dictionary) -> String
godot/scripts/haul.gd:430 static func _n(v: float) -> String
```

## godot/scripts/helm.gd
18.8 KB, 572 lines. EXPLORE1, round 2 (3 Jan 2027, Adam: "Explore islands by moving ship yourself"; "Shift click to set up waypoints, clicking on mini map too"): a boat of his steered by points on the water.
```
godot/scripts/helm.gd:32 func _init(field_ = null) -> void
godot/scripts/helm.gd:38 static func ready_() -> void
godot/scripts/helm.gd:43 static func say(what: String) -> String
godot/scripts/helm.gd:48 func is_open() -> bool
godot/scripts/helm.gd:55 func take(tid_: int, kind: String) -> String
godot/scripts/helm.gd:65 func take_trip(t: Dictionary) -> String
godot/scripts/helm.gd:74 static func cannot_steer(t: Dictionary) -> String
godot/scripts/helm.gd:84 func _open(tid_: int, kind: String, t) -> void
godot/scripts/helm.gd:100 func put_away() -> void
godot/scripts/helm.gd:112 func forget() -> void
godot/scripts/helm.gd:121 func start() -> Vector2
godot/scripts/helm.gd:130 static func known_sea(f) -> Array
godot/scripts/helm.gd:147 static func leg(f, a: Vector2, b: Vector2) -> PackedVector2Array
godot/scripts/helm.gd:153 func add(p: Vector2) -> String
godot/scripts/helm.gd:182 func back() -> bool
godot/scripts/helm.gd:192 func line() -> PackedVector2Array
godot/scripts/helm.gd:200 func send() -> String
godot/scripts/helm.gd:213 func home() -> void
godot/scripts/helm.gd:222 func takes(e: InputEvent) -> bool
godot/scripts/helm.gd:260 func on_water(pos: Vector2) -> Vector2
godot/scripts/helm.gd:274 func _chart_on() -> bool
godot/scripts/helm.gd:280 func at_mouse(pos: Vector2)
godot/scripts/helm.gd:297 func _toast(t: String) -> void
godot/scripts/helm.gd:303 func _say_hint() -> void
godot/scripts/helm.gd:308 func hint() -> String
godot/scripts/helm.gd:314 func _make() -> void
godot/scripts/helm.gd:337 static func planned(t: Dictionary, since := 0.0) -> PackedVector2Array
godot/scripts/helm.gd:345 func busy() -> bool
godot/scripts/helm.gd:349 func _process(_dt: float) -> void
godot/scripts/helm.gd:371 func _see_small() -> void
godot/scripts/helm.gd:388 func hours() -> Array
godot/scripts/helm.gd:396 func _see_bar() -> void
godot/scripts/helm.gd:435 func _init() -> void
godot/scripts/helm.gd:440 func _draw() -> void
godot/scripts/helm.gd:459 static func _c(a: Array) -> Color
godot/scripts/helm.gd:463 func spot(p: Vector2, chart: bool) -> Vector2
godot/scripts/helm.gd:475 func _hides(p: Vector2, at: Vector3, from: Vector3) -> bool
godot/scripts/helm.gd:490 func way(w: PackedVector2Array, col: Color, chart: bool) -> void
godot/scripts/helm.gd:524 func ring(p: Vector2, col: Color, chart: bool) -> void
godot/scripts/helm.gd:538 func _gui_input(e: InputEvent) -> void
godot/scripts/helm.gd:549 func _at(p: Vector2) -> Vector2
godot/scripts/helm.gd:552 func _draw() -> void
godot/scripts/helm.gd:568 func _way(w: PackedVector2Array, col: Color) -> void
```

## godot/scripts/hidden_things.gd
4.1 KB, 107 lines. HI1 (28 Dec 2026): what stands behind a house or behind a hill is left out before the graphics card hears of it. Each house carries a plain
```
godot/scripts/hidden_things.gd:13 static func on() -> bool
godot/scripts/hidden_things.gd:21 static func _before() -> void
godot/scripts/hidden_things.gd:40 static func use(vp: Viewport, yes: bool) -> void
godot/scripts/hidden_things.gd:45 static func house(root: Node3D, pts: Array, high: float) -> void
godot/scripts/hidden_things.gd:77 static func hills(island: Node3D) -> void
godot/scripts/hidden_things.gd:100 static func _blocker(under: Node, v: PackedVector3Array, ix: PackedInt32Array) -> OccluderInstance3D
```

## godot/scripts/hill_grass.gd
16.4 KB, 400 lines. L1 (stone and quay run): dry grass in clumps near the camera, laid in small squares as he moves and thinned out with distance.
```
godot/scripts/hill_grass.gd:22 static func ready() -> void
godot/scripts/hill_grass.gd:27 func _ready() -> void
godot/scripts/hill_grass.gd:40 func take_colours() -> void
godot/scripts/hill_grass.gd:55 static func ground_look(m: ShaderMaterial, yes: bool) -> void
godot/scripts/hill_grass.gd:68 func _share() -> float
godot/scripts/hill_grass.gd:72 func _far() -> float
godot/scripts/hill_grass.gd:77 func _clump(rng: RandomNumberGenerator) -> ArrayMesh
godot/scripts/hill_grass.gd:100 func town_changed() -> void
godot/scripts/hill_grass.gd:107 func on_new_ground(r: Rect2) -> void
godot/scripts/hill_grass.gd:115 func clear() -> void
godot/scripts/hill_grass.gd:125 func _process(_dt: float) -> void
godot/scripts/hill_grass.gd:144 func _look_round(at: Vector3) -> void
godot/scripts/hill_grass.gd:198 func _lay(e: Array) -> void
godot/scripts/hill_grass.gd:324 static func _by_edge(near: PackedByteArray, m: int, ix: int, iz: int, u: float, v: float, r: float) -> bool
godot/scripts/hill_grass.gd:331 func _path_stones(k: Vector2i, mid: Vector3, hs: PackedFloat32Array, m: int, out: Dictionary, near: PackedByteArray, tw: PackedFloat32Array) -> void
```

## godot/scripts/hill_plants.gd
18.9 KB, 394 lines. X3 (plots, checks and cliffs run, 25 Dec 2026): real plants of the dry hills in place of the spiky clumps: mastic, myrtle, rock rose, rosemary,
```
godot/scripts/hill_plants.gd:15 static func on() -> bool
godot/scripts/hill_plants.gd:19 static func C() -> Dictionary
godot/scripts/hill_plants.gd:25 static func material() -> ShaderMaterial
godot/scripts/hill_plants.gd:41 static func shapes() -> Dictionary
godot/scripts/hill_plants.gd:60 static func kind(what: String) -> Dictionary
godot/scripts/hill_plants.gd:68 static func widest() -> float
godot/scripts/hill_plants.gd:78 static func places(old: Array, cover: GroundCover, me := -1)
godot/scripts/hill_plants.gd:125 static func _off_boulders(list: Array) -> Array
godot/scripts/hill_plants.gd:154 static func _company(cover: GroundCover, bush: Array, own: String, M: Dictionary, W: Dictionary, out: Array) -> void
godot/scripts/hill_plants.gd:173 static func _entry(cover: GroundCover, p: Vector2, y: float, what: String, size: float, turn: float, tall: float, luck: float, rng: RandomNumberGenerator) -> Array
godot/scripts/hill_plants.gd:210 func vert(p: Vector3, nn: Vector3, col: Color, t: Vector2, e: Vector2) -> int
godot/scripts/hill_plants.gd:220 func card(to: PackedInt32Array, foot: Vector3, way: Vector3, side: Vector3, hw: float, h: float, cell: Array, heart: Vector3, lo: float, hi: float, flip := false) -> void
godot/scripts/hill_plants.gd:236 func flat(to: PackedInt32Array, at: Vector3, out: Vector3, r: float, cell: Array, turn: float, heart: Vector3, light: float, top := false) -> void
godot/scripts/hill_plants.gd:242 func mesh(copies: Array) -> ArrayMesh
godot/scripts/hill_plants.gd:261 static func _make(K: Dictionary, rng: RandomNumberGenerator) -> ArrayMesh
godot/scripts/hill_plants.gd:272 static func _shrub(b: Leaves, K: Dictionary, rng: RandomNumberGenerator) -> void
godot/scripts/hill_plants.gd:323 static func _tuft(b: Leaves, K: Dictionary, rng: RandomNumberGenerator) -> void
godot/scripts/hill_plants.gd:339 static func _mat_of(b: Leaves, K: Dictionary, rng: RandomNumberGenerator) -> void
godot/scripts/hill_plants.gd:356 static func _agave(b: Leaves, K: Dictionary, rng: RandomNumberGenerator) -> void
```

## godot/scripts/hints.gd
23.1 KB, 486 lines. HELP1 (30 Dec 2026): small hints at the moment they are needed. The rules: which need there is now, and where its thing is. Words, order and times: data/hints.json. Drawing, placing and the click: cards/hint_view.gd.
```
godot/scripts/hints.gd:19 static func ready() -> void
godot/scripts/hints.gd:25 static func reset() -> void
godot/scripts/hints.gd:34 static func live() -> bool
godot/scripts/hints.gd:38 static func to_save() -> Dictionary
godot/scripts/hints.gd:43 static func from_save(d) -> void
godot/scripts/hints.gd:51 static func switch_to(v: bool) -> void
godot/scripts/hints.gd:58 static func wanted() -> bool
godot/scripts/hints.gd:65 static func again() -> void
godot/scripts/hints.gd:69 static func of(id: String) -> Dictionary
godot/scripts/hints.gd:76 static func words(id: String, N: Dictionary) -> String
godot/scripts/hints.gd:82 static func did(f, id: String) -> bool
godot/scripts/hints.gd:99 static func _homes(tid: int) -> int
godot/scripts/hints.gd:103 static func needs(f, rows: Array, homes: Dictionary) -> Dictionary
godot/scripts/hints.gd:181 static func _later(f, tid: int, rows: Array, picked: bool, free: bool, out: Dictionary) -> void
godot/scripts/hints.gd:224 static func _springs(f) -> Array
godot/scripts/hints.gd:229 static func _by_piazza(f, tid: int) -> Vector2
godot/scripts/hints.gd:246 static func _ground(f)
godot/scripts/hints.gd:288 static func _too_steep(f, edge: Vector2, n: Vector2) -> bool
godot/scripts/hints.gd:301 static func _gap(f, at: Vector2) -> Vector2
godot/scripts/hints.gd:306 static func _middle(poly) -> Vector2
godot/scripts/hints.gd:311 static func _half_up(h: Dictionary) -> float
godot/scripts/hints.gd:315 static func _homes_of(f, tid: int) -> Array
godot/scripts/hints.gd:320 static func _home_for(f, tid: int, rows: Array)
godot/scripts/hints.gd:331 static func _stall(f, tid: int) -> Dictionary
godot/scripts/hints.gd:348 static func _stalls() -> Array
godot/scripts/hints.gd:356 static func _lies(T: Dictionary, good: String) -> bool
godot/scripts/hints.gd:361 static func _near_piazza(f, tid: int, kind: String)
godot/scripts/hints.gd:383 static func _far(f, tid: int) -> Dictionary
godot/scripts/hints.gd:402 static func _steep(f, tid: int, ids: Dictionary, kind: String) -> bool
godot/scripts/hints.gd:421 static func _houses_at(f, ids: Dictionary) -> Array
godot/scripts/hints.gd:427 static func _steps(f, tid: int) -> Dictionary
godot/scripts/hints.gd:450 static func _first_step(f, way: PackedVector2Array)
godot/scripts/hints.gd:464 static func _step_at(f, q: Vector2)
godot/scripts/hints.gd:477 static func _grow(f, tid: int) -> Dictionary
```

## godot/scripts/hoist.gd
19.8 KB, 424 lines. T3-hoist (27 Dec 2026): what goes on when a leudo loads or unloads at a pier with its own mast. Rules of the show only, no drawing and nothing the
```
godot/scripts/hoist.gd:18 static func ready() -> void
godot/scripts/hoist.gd:24 static func on() -> bool
godot/scripts/hoist.gd:28 static func v3(a: Array) -> Vector3
godot/scripts/hoist.gd:37 static func groups(cargo: Dictionary, most := 4) -> Array
godot/scripts/hoist.gd:74 static func fits(stay: float) -> int
godot/scripts/hoist.gd:81 static func plan(stay: float, off: int, put_on: int, opens := 0.0) -> Dictionary
godot/scripts/hoist.gd:100 static func at(P: Dictionary, t: float) -> Dictionary
godot/scripts/hoist.gd:131 static func pulls(u: float, rounds: int, jerk := 0.55) -> float
godot/scripts/hoist.gd:137 static func _part(e: Array, u: float) -> float
godot/scripts/hoist.gd:145 static func ring(u: float, block: Vector3, from: Vector3, to: Vector3, next: Vector3, seed_ := 0.0) -> Dictionary
godot/scripts/hoist.gd:159 static func _hang(block: Vector3, p: Vector2, rope: float) -> Vector3
godot/scripts/hoist.gd:166 static func marks(block: Vector3, from: Vector3, to: Vector3) -> Dictionary
godot/scripts/hoist.gd:184 static func swing(u: float, M: Dictionary, own: float) -> Array
godot/scripts/hoist.gd:199 static func doing(track: Array, u: float) -> Dictionary
godot/scripts/hoist.gd:211 static func _into(e: Array, u: float) -> float
godot/scripts/hoist.gd:222 static func mate(M: Dictionary, walks: bool) -> Array
godot/scripts/hoist.gd:237 static func guide(M: Dictionary, walks: bool) -> Array
godot/scripts/hoist.gd:252 static func hand(first: bool, last: bool) -> Array
godot/scripts/hoist.gd:265 static func hand_before() -> Array
godot/scripts/hoist.gd:270 static func hand_after() -> Array
godot/scripts/hoist.gd:277 static func hook_down(phase: String, u: float) -> float
godot/scripts/hoist.gd:285 static func stepped(u: float) -> float
godot/scripts/hoist.gd:295 static func mate_place(k: int) -> Transform3D
godot/scripts/hoist.gd:303 static func mate_walks(k: int, u: float) -> Transform3D
godot/scripts/hoist.gd:320 static func wanted(P: Dictionary) -> Array
godot/scripts/hoist.gd:331 static func walks(P: Dictionary, stay: float, came: bool, metres: Array) -> Dictionary
godot/scripts/hoist.gd:346 static func deck_way(side: float) -> PackedVector3Array
godot/scripts/hoist.gd:359 static func up_way(kind: String, post: String, side := 1.0) -> PackedVector3Array
godot/scripts/hoist.gd:369 static func along(way: PackedVector3Array, d: float) -> Dictionary
godot/scripts/hoist.gd:379 static func _spot(way: PackedVector3Array, d: float) -> Vector3
godot/scripts/hoist.gd:389 static func metres(way: PackedVector3Array) -> float
godot/scripts/hoist.gd:400 static func row(j: int, n: int, side: float, shift: float) -> float
godot/scripts/hoist.gd:407 static func fit(n: int, edge: float, deck: Callable) -> float
```

## godot/scripts/hoist_man.gd
2.7 KB, 70 lines. T3-hoist (27 Dec 2026): plays the man who guides a load on the leudo's hoist (hoist_man.res, made by tools/kit/props/big_boats/crew/hoist.py), and the
```
godot/scripts/hoist_man.gd:14 static func hand() -> Dictionary
godot/scripts/hoist_man.gd:21 static func man(look: Vector3) -> MeshInstance3D
godot/scripts/hoist_man.gd:38 static func show(him: MeshInstance3D, clips: Dictionary, D: Dictionary) -> void
godot/scripts/hoist_man.gd:50 static func steered(down: float) -> float
godot/scripts/hoist_man.gd:61 static func hands(D: Dictionary) -> Array
```

## godot/scripts/hoist_show.gd
61.5 KB, 1494 lines. T3-hoist (27 Dec 2026): draws a leudo's load on its boards, the hoist at a pier, and the men aboard the boats that carry goods while these lie tied
```
godot/scripts/hoist_show.gd:74 func _init() -> void
godot/scripts/hoist_show.gd:78 func _process(_delta: float) -> void
godot/scripts/hoist_show.gd:86 static func of(node: Node3D, key: String) -> HoistShow
godot/scripts/hoist_show.gd:106 static func _read() -> bool
godot/scripts/hoist_show.gd:119 static func _made(what: String)
godot/scripts/hoist_show.gd:200 static func _look_of(what: String) -> Color
godot/scripts/hoist_show.gd:206 static func _board() -> ArrayMesh
godot/scripts/hoist_show.gd:220 static func _box(st: SurfaceTool, at: Vector3, size: Vector3, c: Color) -> void
godot/scripts/hoist_show.gd:234 static func _hook() -> ArrayMesh
godot/scripts/hoist_show.gd:247 static func _rope(to: Node3D, thick: String) -> MeshInstance3D
godot/scripts/hoist_show.gd:259 static func _lay(m: MeshInstance3D, a: Vector3, b: Vector3, sag := 0.0) -> void
godot/scripts/hoist_show.gd:278 func stow(which: String, cargo: Dictionary, most := 4, turns := true) -> bool
godot/scripts/hoist_show.gd:315 func _group(g: Dictionary, k: int) -> Dictionary
godot/scripts/hoist_show.gd:364 func _aboard(e: Dictionary) -> void
godot/scripts/hoist_show.gd:374 func _askew(k: int) -> float
godot/scripts/hoist_show.gd:378 func _on_pier(e: Dictionary, j: int, base: Transform3D) -> void
godot/scripts/hoist_show.gd:387 func _ring(e: Dictionary, y: float) -> void
godot/scripts/hoist_show.gd:393 func _leave(n: Node3D) -> void
godot/scripts/hoist_show.gd:404 static func tidy(tree: SceneTree, planes: Array, dark: bool) -> void
godot/scripts/hoist_show.gd:416 func _landing(j: int) -> Vector3
godot/scripts/hoist_show.gd:421 func _look_round(base: Transform3D, n: int, feet) -> void
godot/scripts/hoist_show.gd:454 func _plank_fits(deck: Callable) -> bool
godot/scripts/hoist_show.gd:475 func sees(at: Vector3, planes: Array, eye: Vector3) -> bool
godot/scripts/hoist_show.gd:491 func sea(base: Transform3D, crew: bool, planes: Array, eye: Vector3, more := {}) -> void
godot/scripts/hoist_show.gd:497 func _sea(base: Transform3D, crew: bool, planes: Array, eye: Vector3, more: Dictionary) -> void
godot/scripts/hoist_show.gd:539 func _settle() -> void
godot/scripts/hoist_show.gd:546 func _rigged(side: float, eye: Vector3) -> void
godot/scripts/hoist_show.gd:561 func _all_right() -> void
godot/scripts/hoist_show.gd:573 func _over_deck(more: Dictionary, eye: Vector3) -> void
godot/scripts/hoist_show.gd:614 func _at_tiller(u: float, faces: Vector2) -> void
godot/scripts/hoist_show.gd:630 func _sit_at_tiller(him: MeshInstance3D, u: float, faces: Vector2, tiller: float) -> void
godot/scripts/hoist_show.gd:657 func _walks(at: Vector3, dir: Vector3, metres: float, which := 0, deck = null) -> void
godot/scripts/hoist_show.gd:670 func _pier_way(j: int, ride: Transform3D) -> PackedVector3Array
godot/scripts/hoist_show.gd:682 func _to_and_fro(since: float, base: Transform3D, fast: float) -> void
godot/scripts/hoist_show.gd:711 func _first_and_last() -> Array
godot/scripts/hoist_show.gd:719 func _push_plank(part: float, base: Transform3D) -> void
godot/scripts/hoist_show.gd:731 func _lay_plank(base: Transform3D, back: float) -> void
godot/scripts/hoist_show.gd:741 func _plank(base: Transform3D, eye: Vector3, since: float) -> void
godot/scripts/hoist_show.gd:766 func _open_rope(at: Vector3) -> void
godot/scripts/hoist_show.gd:783 static func _hook_in(rails: Array) -> void
godot/scripts/hoist_show.gd:791 func _notification(what: int) -> void
godot/scripts/hoist_show.gd:797 func _third(sits: bool) -> void
godot/scripts/hoist_show.gd:816 func _sat(t: float) -> Dictionary
godot/scripts/hoist_show.gd:827 func _who_goes() -> void
godot/scripts/hoist_show.gd:855 func _up_and_down(u: float, back: bool) -> void
godot/scripts/hoist_show.gd:879 func _open(part: float) -> void
godot/scripts/hoist_show.gd:904 func _shut() -> void
godot/scripts/hoist_show.gd:910 static func _mouth(D: Dictionary) -> Node3D
godot/scripts/hoist_show.gd:943 func _man(m: MeshInstance3D) -> MeshInstance3D
godot/scripts/hoist_show.gd:951 func _helm() -> void
godot/scripts/hoist_show.gd:957 func _hand() -> void
godot/scripts/hoist_show.gd:963 func _mate() -> void
godot/scripts/hoist_show.gd:976 func berth(base: Transform3D, since: float, stay: float, fast: float, day: bool, planes: Array, eye: Vector3, feet, came := false, hours := {}) -> void
godot/scripts/hoist_show.gd:982 func _berth(base: Transform3D, since: float, stay: float, fast: float, day: bool, planes: Array, eye: Vector3, feet, came: bool, hours: Dictionary) -> void
godot/scripts/hoist_show.gd:1077 func _make_plan(base: Transform3D, stay: float, feet, opens: float) -> void
godot/scripts/hoist_show.gd:1108 func _stand(W: Dictionary, base: Transform3D, busy: int) -> void
godot/scripts/hoist_show.gd:1132 func _men_away() -> void
godot/scripts/hoist_show.gd:1138 func _hoist_away() -> void
godot/scripts/hoist_show.gd:1144 func _ready_men() -> void
godot/scripts/hoist_show.gd:1153 func _ready_rig() -> void
godot/scripts/hoist_show.gd:1171 func _lift(W: Dictionary, base: Transform3D) -> void
godot/scripts/hoist_show.gd:1275 func _over(k: int) -> Vector3
godot/scripts/hoist_show.gd:1280 func _put(n: Node3D, base: Transform3D, t: Transform3D) -> void
godot/scripts/hoist_show.gd:1286 func _station(j: int, base: Transform3D) -> Transform3D
godot/scripts/hoist_show.gd:1293 func _hangs(bw: Vector3, hw: Vector3, base: Transform3D) -> void
godot/scripts/hoist_show.gd:1307 func _lines(D: Dictionary, base: Transform3D, ring: Vector3) -> void
godot/scripts/hoist_show.gd:1345 func _pulled(rope: float) -> void
godot/scripts/hoist_show.gd:1352 func _rest(W: Dictionary, base: Transform3D, eye: Vector3) -> void
godot/scripts/hoist_show.gd:1392 func _begin() -> void
godot/scripts/hoist_show.gd:1402 func _fades(now: bool) -> void
godot/scripts/hoist_show.gd:1470 func _double(i: int) -> MeshInstance3D
godot/scripts/hoist_show.gd:1481 func _spot(m) -> Vector3
godot/scripts/hoist_show.gd:1493 func men() -> int
```

## godot/scripts/house.gd
25.7 KB, 603 lines. Builds one Ligurian house from a small spec (see scripts/main.gd for the specs).
```
godot/scripts/house.gd:20 static func height(spec: Dictionary) -> float
godot/scripts/house.gd:24 static func build(spec: Dictionary, mats: Dictionary, wall_mat: ShaderMaterial) -> MeshInstance3D
godot/scripts/house.gd:65 static func _side(mb: MeshBuilder, rng: RandomNumberGenerator, spec: Dictionary, name: String, o: Vector3, r: Vector3, n: Vector3, width: float, hgt: float) -> void
godot/scripts/house.gd:154 static func _layout(rng: RandomNumberGenerator, spec: Dictionary, sd: Dictionary, width: float) -> Array
godot/scripts/house.gd:206 static func _op(kind: String, cu: float, w: float, v0: float, h: float, arch: bool, floor_i: int, bay: int) -> Dictionary
godot/scripts/house.gd:218 static func _opening(mb: MeshBuilder, rng: RandomNumberGenerator, spec: Dictionary, op: Dictionary, p: Callable, basis: Basis, r: Vector3, n: Vector3) -> void
godot/scripts/house.gd:344 static func _door(mb: MeshBuilder, rng: RandomNumberGenerator, op: Dictionary, p: Callable, basis: Basis, n: Vector3, arc: Array, col: Color, mat := "wood") -> void
godot/scripts/house.gd:368 static func _shutters(mb: MeshBuilder, rng: RandomNumberGenerator, op: Dictionary, p: Callable, r: Vector3, n: Vector3, col: Color, closed_chance: float, mat := "paint") -> void
godot/scripts/house.gd:392 static func _leaf(mb: MeshBuilder, hinge: Vector3, dir: Vector3, lw: float, hh: float, col: Color, mat := "paint", droop := 0.0) -> void
godot/scripts/house.gd:424 static func _balcony(mb: MeshBuilder, rng: RandomNumberGenerator, op: Dictionary, p: Callable, basis: Basis, r: Vector3, n: Vector3, trim: Color) -> void
godot/scripts/house.gd:461 static func _flowerbox(mb: MeshBuilder, rng: RandomNumberGenerator, c: Vector3, basis: Basis, w: float) -> void
godot/scripts/house.gd:475 static func _roof(mb: MeshBuilder, spec: Dictionary, w: float, d: float, hgt: float) -> void
godot/scripts/house.gd:554 static func _hip_cap(mb: MeshBuilder, a: Vector3, b: Vector3, col: Color) -> void
godot/scripts/house.gd:565 static func _roof_face(mb: MeshBuilder, rmat: String, pts: Array) -> void
godot/scripts/house.gd:585 static func _chimney(mb: MeshBuilder, rng: RandomNumberGenerator, w: float, d: float, hgt: float, plain := false) -> void
```

## godot/scripts/house_card.gd
14.7 KB, 326 lines. The town card at the well and the market's limits (issue 17, v1.164), in the style of the first house card (overnight 9,
```
godot/scripts/house_card.gd:7 static func C() -> Dictionary
godot/scripts/house_card.gd:12 static func W(key: String) -> Variant
godot/scripts/house_card.gd:16 static func colour(key: String, alpha := 1.0) -> Color
godot/scripts/house_card.gd:21 static func _arr_col(c: Array) -> Color
godot/scripts/house_card.gd:26 static func frame_style() -> StyleBoxFlat
godot/scripts/house_card.gd:36 static func _label(parent: Control, text: String, kind := "text", col = null) -> Label
godot/scripts/house_card.gd:45 static func _wrap(l: Label) -> Label
godot/scripts/house_card.gd:55 static func bottom_reserve() -> float
godot/scripts/house_card.gd:59 static func fit(box: VBoxContainer, view_h: float) -> void
godot/scripts/house_card.gd:71 static func bar(have: int, want: int) -> Control
godot/scripts/house_card.gd:87 static func count_tile(parent: Control, nm: String, label: String, have: int, want: int) -> void
godot/scripts/house_card.gd:114 static func well(field, tid: int, box: VBoxContainer) -> void
godot/scripts/house_card.gd:273 static func market(field, tid: int, parent: Control, again: Callable, m := "") -> void
```

## godot/scripts/house_facts.gd
12.3 KB, 240 lines. House card run HC1 (v1.285): everything the new house card shows for one house, as a plain dictionary.
```
godot/scripts/house_facts.gd:9 static func N() -> Dictionary
godot/scripts/house_facts.gd:14 static func word(key: String) -> String
godot/scripts/house_facts.gd:18 static func cap(s: String) -> String
godot/scripts/house_facts.gd:24 static func walk_band(effort: float, limit := -1.0) -> String
godot/scripts/house_facts.gd:36 static func mark_of(met: bool, kept_at_home: bool, spare_gone: bool) -> String
godot/scripts/house_facts.gd:56 static func build(inp_in: Dictionary) -> Dictionary
godot/scripts/house_facts.gd:215 static func _list(parts: PackedStringArray, and_word: String) -> String
godot/scripts/house_facts.gd:223 static func _hover(row: Dictionary, nm: String, W: Dictionary) -> String
```

## godot/scripts/house_floor.gd
3.7 KB, 63 lines. N9 (27 Dec 2026): how high a house's ground floor lies. Rules only. A new road up the hill behind a row made a house jump up a storey, because the floor was worked
```
godot/scripts/house_floor.gd:13 static func cfg() -> Dictionary
godot/scripts/house_floor.gd:21 static func at_door(p: Vector2, out: Vector2, own: Array, near: Array, ground: float) -> float
godot/scripts/house_floor.gd:34 static func settle(kept: Dictionary, h: Dictionary, lived_in := false) -> Dictionary
godot/scripts/house_floor.gd:45 static func sunk(kept: Dictionary, today: float, flat: float, step: float) -> bool
godot/scripts/house_floor.gd:52 static func follow(kept: Dictionary, was: Dictionary, now: Dictionary) -> Dictionary
```

## godot/scripts/house_plants.gd
7.9 KB, 176 lines. Plants on a kit house (v1.45): flowered window boxes in place of the plain ones, pots on
```
godot/scripts/house_plants.gd:12 static func ready() -> void
godot/scripts/house_plants.gd:20 static func show_all(tree: SceneTree) -> void
godot/scripts/house_plants.gd:27 static func _put(parent: Node3D, kind: String, id: String, variant: String, at: Vector3, colours: Dictionary, yaw_deg := 0.0, scale := 1.0) -> Node3D
godot/scripts/house_plants.gd:45 static func colours(seed: int) -> Dictionary
godot/scripts/house_plants.gd:61 static func _retire(wall: Node3D, meshes: Array, near: Vector3, reach: Vector3) -> void
godot/scripts/house_plants.gd:71 static func band(wealth: String, bare: bool) -> String
godot/scripts/house_plants.gd:75 static func dress(info: Dictionary, spec: Dictionary) -> void
godot/scripts/house_plants.gd:148 static func doorstep(wall: Node3D, bay: Dictionary, wealth: String, seed: int, pot_slots := {}) -> void
godot/scripts/house_plants.gd:169 static func no_doorstep(wall: Node3D, bay: Dictionary) -> void
```

## godot/scripts/households.gd
73.2 KB, 1702 lines. Household rules, first slice (G1, v1.52). Rules only: this file draws nothing and knows
```
godot/scripts/households.gd:31 static func rung(house_level: int, floor: int) -> int
godot/scripts/households.gd:38 func house_level_peek(id: String) -> int
godot/scripts/households.gd:49 func house_level_of(id: String) -> int
godot/scripts/households.gd:85 func y_of(at: Vector2) -> float
godot/scripts/households.gd:94 static func ready() -> void
godot/scripts/households.gd:105 static func effort(a: Vector2, ya: float, b: Vector2, yb: float, per_metre := 1.0) -> float
godot/scripts/households.gd:110 static func band_of(wealth: float) -> String
godot/scripts/households.gd:133 func set_lanes(lanes: Array, piazzas := [], key := 0) -> void
godot/scripts/households.gd:165 func _keep_graph(gkey: int, sort: String) -> void
godot/scripts/households.gd:178 static func lanes_ahead(lanes: Array, piazzas: Array, key: int, breathe: Callable) -> void
godot/scripts/households.gd:198 static func map_key(lanes: Array, piazzas: Array) -> int
godot/scripts/households.gd:203 func _set_lanes_build(lanes: Array, piazzas: Array) -> void
godot/scripts/households.gd:267 func _nets() -> void
godot/scripts/households.gd:290 func _open_grounds(lanes: Array) -> void
godot/scripts/households.gd:395 func _step_slope(a: int, b: int) -> float
godot/scripts/households.gd:400 func _unlink(a: int, b: int) -> void
godot/scripts/households.gd:411 func _by_foot(led: Dictionary, p: Vector2, most: float) -> float
godot/scripts/households.gd:417 func _join_far(lanes: Array) -> void
godot/scripts/households.gd:488 static func _copied(nb: Array) -> Array
godot/scripts/households.gd:496 func _join_lanes(lanes: Array) -> void
godot/scripts/households.gd:590 func through_ramp(a: Vector2, b: Vector2) -> bool
godot/scripts/households.gd:598 func over_bank(at: Vector2, y: float, i: int) -> bool
godot/scripts/households.gd:602 func up_bank(at: Vector2, y: float, to: Vector2, to_y: float) -> bool
godot/scripts/households.gd:616 static func piazzas_of(services: Array) -> Array
godot/scripts/households.gd:640 static func piazzas_in(town: Dictionary) -> Array
godot/scripts/households.gd:645 static func _rim(z: Dictionary, ang: float) -> float
godot/scripts/households.gd:653 func on_piazza(at: Vector2, k: int) -> bool
godot/scripts/households.gd:662 func _lane_y(first: int, cum: PackedFloat32Array, s: float) -> float
godot/scripts/households.gd:672 func _link(a: int, b: int, slope: float, metre := 1.0) -> void
godot/scripts/households.gd:686 func _attach(at: Vector2, y: float) -> Array
godot/scripts/households.gd:702 func hooks(at: Vector2, y: float) -> Array
godot/scripts/households.gd:719 func _hooks_work(at: Vector2, y: float) -> Array
godot/scripts/households.gd:809 static func wet(hk: Array) -> bool
godot/scripts/households.gd:814 static func takes(hk: Array, max_grade: float) -> bool
godot/scripts/households.gd:821 func _dry_hook(at: Vector2, y: float, was: Array, net: int, most: float, off: float, mine: Dictionary, go_round: bool) -> Array
godot/scripts/households.gd:866 func _dry_open(at: Vector2, _y0: float, open: Array) -> Array
godot/scripts/households.gd:872 func between(at: Vector2, i: int, hks: Array) -> PackedVector2Array
godot/scripts/households.gd:887 func steps_on(at: Vector2, G: OpenGround) -> bool
godot/scripts/households.gd:892 func _steps_on(at: Vector2, y: float, k: int) -> bool
godot/scripts/households.gd:903 func door_at(at: Vector2) -> Array
godot/scripts/households.gd:909 func _note_doors() -> void
godot/scripts/households.gd:921 func _open_hooks(at: Vector2, y: float, k: int, out: Array, off := 1.0) -> void
godot/scripts/households.gd:949 func own_hooks(hks: Array, at: Vector2) -> Array
godot/scripts/households.gd:957 func _make_grid(cell: float) -> void
godot/scripts/households.gd:974 func _ask_ahead(was: Dictionary, breathe := Callable()) -> bool
godot/scripts/households.gd:999 func _side_by_side(jobs: Array, work: Callable, breathe := Callable()) -> bool
godot/scripts/households.gd:1027 func _points_near(at: Vector2, most: float) -> PackedInt32Array
godot/scripts/households.gd:1044 static func over(dist: PackedFloat64Array, hks: Array, max_grade := -1.0) -> float
godot/scripts/households.gd:1056 func effort_map(kinds: Array, services: Array, max_grade := -1.0) -> PackedFloat64Array
godot/scripts/households.gd:1077 func _plain_stretches() -> void
godot/scripts/households.gd:1115 func spread(from: Array, max_grade := -1.0) -> Array
godot/scripts/households.gd:1233 func tree_from(at: Vector2, y: float, max_grade := -1.0) -> Array
godot/scripts/households.gd:1246 static func _push(h: Array, v: Array) -> void
godot/scripts/households.gd:1259 static func _pop(h: Array) -> Array
godot/scripts/households.gd:1283 func house_efforts(town: Dictionary, only: Array = []) -> Dictionary
godot/scripts/households.gd:1337 func _cisterns(town: Dictionary, tn: int, mine: Array, per: Dictionary, at: Dictionary) -> void
godot/scripts/households.gd:1382 func evaluate(town: Dictionary) -> Array
godot/scripts/households.gd:1434 static func why_not(need: String, entry: Dictionary, ctx: Dictionary) -> String
godot/scripts/households.gd:1468 static func place_check(kind: String, at: Vector2, springs: Array, services: Array) -> Dictionary
godot/scripts/households.gd:1506 static func reach_counts(fams_town: Dictionary, eff: Dictionary, needs: Array) -> Dictionary
godot/scripts/households.gd:1522 func water_capped(id: String, level: int) -> bool
godot/scripts/households.gd:1528 static func trade_capped(function: String, level: int) -> bool
godot/scripts/households.gd:1537 func step(town: Dictionary) -> Array
godot/scripts/households.gd:1573 static func needs_new() -> bool
godot/scripts/households.gd:1578 static func set_needs_new(v: bool) -> void
godot/scripts/households.gd:1592 static func asks(level: int) -> Array
godot/scripts/households.gd:1599 static func drops(need: String) -> bool
godot/scripts/households.gd:1605 static func for_looks(kind: String) -> bool
godot/scripts/households.gd:1611 static func serves(kind: String) -> String
godot/scripts/households.gd:1616 static func upgrade_cost(level: int) -> Dictionary
godot/scripts/households.gd:1625 static func summary(fams: Array) -> Dictionary
godot/scripts/households.gd:1651 static func top_level() -> int
godot/scripts/households.gd:1661 static func delicacy(had: Dictionary) -> Dictionary
godot/scripts/households.gd:1672 static func delicacy_of(logs: Dictionary) -> Dictionary
godot/scripts/households.gd:1683 static func family_floors(level: int) -> int
godot/scripts/households.gd:1689 static func report(fams: Array) -> String
```

## godot/scripts/in_use_shape.gd
4.2 KB, 87 lines. X4 (25 Dec 2026): the simple shape of a whole building, for the white line round it (track_view.gd draws that line eight times over, so it must not carry
```
godot/scripts/in_use_shape.gd:17 static func key_of(mesh: Mesh) -> String
godot/scripts/in_use_shape.gd:26 static func ready() -> void
godot/scripts/in_use_shape.gd:32 static func of(root: Node3D, C: Dictionary) -> Dictionary
godot/scripts/in_use_shape.gd:80 static func _where(n: Node, in_root: Dictionary, root: Node3D) -> Transform3D
```

## godot/scripts/island.gd
17.7 KB, 452 lines. The pre-made islands (island-run-plan.md, I1; weekend-run-plan.md, J1). Each island's ground
```
godot/scripts/island.gd:28 static func old_terraces() -> bool
godot/scripts/island.gd:32 static func _ground() -> Dictionary
godot/scripts/island.gd:39 static func ready(name := "") -> bool
godot/scripts/island.gd:77 static func reset() -> void
godot/scripts/island.gd:89 static func _load(name: String, stand_in: Dictionary) -> Dictionary
godot/scripts/island.gd:113 static func _stand_in(name: String, S: Dictionary) -> Dictionary
godot/scripts/island.gd:138 static func _at(a: PackedFloat32Array, x: float, z: float, outside: float) -> float
godot/scripts/island.gd:152 static func _at_of(s: Dictionary, a: PackedFloat32Array, x: float, z: float) -> float
godot/scripts/island.gd:166 static func which(x: float, z: float) -> int
godot/scripts/island.gd:179 static func index_of(name: String) -> int
godot/scripts/island.gd:190 static func parts(x: float, z: float) -> Vector3
godot/scripts/island.gd:211 static func _bake_natural(hh: PackedFloat32Array, tt: PackedFloat32Array, m: int, cl: float, hw: float, phase: float) -> Array
godot/scripts/island.gd:248 static func coast(x: float, z: float) -> float
godot/scripts/island.gd:259 static func seaward(x: float, z: float) -> Vector2
godot/scripts/island.gd:266 static func resources(kind := "", isle := -1) -> Array
godot/scripts/island.gd:286 static func springs(isle := -1) -> Array
godot/scripts/island.gd:299 static func sites(isle := -1) -> Array
godot/scripts/island.gd:314 static func start_view(isle := 0) -> Array
godot/scripts/island.gd:332 static func _margin(which_map: int) -> float
godot/scripts/island.gd:337 static func pack(which_map: int) -> Dictionary
godot/scripts/island.gd:355 static func _shift(i: int, which_map: int) -> Vector2
godot/scripts/island.gd:370 static func to_map(p: Vector2, which_map := 0) -> Vector2
godot/scripts/island.gd:385 static func from_map(q: Vector2, which_map := 0) -> Vector2
godot/scripts/island.gd:401 static func which_at(p: Vector2) -> int
godot/scripts/island.gd:406 static func box_of(i: int) -> Rect2
godot/scripts/island.gd:425 static func shader_isles(which_map: int) -> Dictionary
godot/scripts/island.gd:442 static func sea_shelf() -> bool
```

## godot/scripts/island_trees.gd
31.1 KB, 785 lines. The trees of the islands (v1.230, drawing only; no rule reads them): olives on the olive
```
godot/scripts/island_trees.gd:28 static func cfg() -> Dictionary
godot/scripts/island_trees.gd:34 static func _lemon_leaves(m: BaseMaterial3D, cut: float) -> ShaderMaterial
godot/scripts/island_trees.gd:45 static func _cards(from: Mesh, far: bool, kind: String) -> ArrayMesh
godot/scripts/island_trees.gd:65 static func _thinned(A: Array, bigger: float) -> PackedInt32Array
godot/scripts/island_trees.gd:112 static func _pine() -> Dictionary
godot/scripts/island_trees.gd:145 static func _part(kind: String, part: String) -> Mesh
godot/scripts/island_trees.gd:154 func set_pine(to: bool) -> void
godot/scripts/island_trees.gd:163 static func meshes(kind: String) -> Dictionary
godot/scripts/island_trees.gd:199 func build() -> void
godot/scripts/island_trees.gd:228 func _late_palms() -> void
godot/scripts/island_trees.gd:247 func new_town() -> void
godot/scripts/island_trees.gd:269 func planted() -> void
godot/scripts/island_trees.gd:334 func _all() -> Array
godot/scripts/island_trees.gd:338 func _key(t: Array) -> Array
godot/scripts/island_trees.gd:344 func _add(list: Array) -> Array
godot/scripts/island_trees.gd:357 func _process(_dt: float) -> void
godot/scripts/island_trees.gd:373 func _batch(key: Array, trees: Array) -> Dictionary
godot/scripts/island_trees.gd:432 func _slope(p: Vector2) -> float
godot/scripts/island_trees.gd:436 func _one(rng: RandomNumberGenerator, kind: String, p: Vector2, sz: Array) -> Array
godot/scripts/island_trees.gd:441 func _fill(list: Array, rng: RandomNumberGenerator, r: Dictionary, F: Dictionary, mix: Dictionary) -> void
godot/scripts/island_trees.gd:463 func _wild(list: Array, rng: RandomNumberGenerator) -> void
godot/scripts/island_trees.gd:501 static func boat_ground(at: Vector2, dir: Vector2, launch: float, ln: float, bm: float) -> PackedVector2Array
godot/scripts/island_trees.gd:506 static func off_ground(p: Vector2, poly: PackedVector2Array) -> float
godot/scripts/island_trees.gd:518 func _read_boats() -> void
godot/scripts/island_trees.gd:529 func boats_moved() -> void
godot/scripts/island_trees.gd:539 func _boat_places() -> Array[PackedVector2Array]
godot/scripts/island_trees.gd:551 func taken(p: Vector2) -> bool
godot/scripts/island_trees.gd:586 func _hangs(p: Vector2, here: Vector4) -> bool
godot/scripts/island_trees.gd:591 func rehide(pace = null) -> void
godot/scripts/island_trees.gd:609 func _place(b: Dictionary, i: int) -> bool
godot/scripts/island_trees.gd:642 static func _crop(p: Vector2) -> bool
godot/scripts/island_trees.gd:651 func on_new_ground(r: Rect2) -> void
godot/scripts/island_trees.gd:662 func give_way(new: Array) -> bool
godot/scripts/island_trees.gd:689 func add_button(box: Control) -> void
godot/scripts/island_trees.gd:702 func _palms(list: Array, rng: RandomNumberGenerator) -> void
godot/scripts/island_trees.gd:755 func _oleanders(list: Array, rng: RandomNumberGenerator) -> void
```

## godot/scripts/keeping.gd
7.3 KB, 167 lines. Issue 19 (v1.144): goods keep for different times. Rules only; numbers in data/trades.json
```
godot/scripts/keeping.gd:16 static func keeps(good: String) -> int
godot/scripts/keeping.gd:32 static func carried(book: Dictionary) -> Dictionary
godot/scripts/keeping.gd:46 static func day(book: Dictionary, goods: Dictionary, shipped: Dictionary) -> Dictionary
godot/scripts/keeping.gd:98 static func live(book: Dictionary, there: Dictionary) -> void
godot/scripts/keeping.gd:111 static func rests(good: String) -> bool
godot/scripts/keeping.gd:119 static func used(book: Dictionary, good: String) -> int
godot/scripts/keeping.gd:135 static func enough(book: Dictionary, good: String) -> int
godot/scripts/keeping.gd:142 static func resting(book: Dictionary) -> Dictionary
godot/scripts/keeping.gd:165 static func words(good: String) -> String
```

## godot/scripts/kept_ways.gd
8.4 KB, 155 lines. LD1 (29 Dec 2026, Adam: "less route planning after loading": yes): the ways that took long to find are saved with the game, so that a town just loaded need not look for all of them again
```
godot/scripts/kept_ways.gd:24 static func reset() -> void
godot/scripts/kept_ways.gd:33 static func to_save(f: PlotField) -> Dictionary
godot/scripts/kept_ways.gd:45 static func pack(d: Dictionary) -> String
godot/scripts/kept_ways.gd:64 static func from_save(v: Variant) -> void
godot/scripts/kept_ways.gd:80 static func rules(files: Array) -> int
godot/scripts/kept_ways.gd:88 static func words_mark(text: String) -> String
godot/scripts/kept_ways.gd:92 static func land_key(f: PlotField, walk_key: int) -> int
godot/scripts/kept_ways.gd:97 static func land_parts(f: PlotField, walk_key: int) -> Dictionary
godot/scripts/kept_ways.gd:104 static func others(was: Dictionary, now: Dictionary) -> Array
godot/scripts/kept_ways.gd:109 static func tell(what: String, words: String) -> void
godot/scripts/kept_ways.gd:116 static func give_land(f: PlotField) -> void
godot/scripts/kept_ways.gd:139 static func number(v: Variant) -> int
godot/scripts/kept_ways.gd:143 static func _plain(v: Variant, named := "") -> Variant
```

## godot/scripts/kiln_smoke.gd
8.2 KB, 239 lines. Smoke from a kiln's chimney and a glow in its stoking mouth, shown only while the kiln burns
```
godot/scripts/kiln_smoke.gd:25 static func ready() -> void
godot/scripts/kiln_smoke.gd:30 static func _v(a: Array) -> Vector3
godot/scripts/kiln_smoke.gd:34 static func _c(a: Array) -> Color
godot/scripts/kiln_smoke.gd:38 static func _material(K: Dictionary) -> ShaderMaterial
godot/scripts/kiln_smoke.gd:118 static func make(kind := "kiln") -> KilnSmoke
godot/scripts/kiln_smoke.gd:208 func set_working(w: bool) -> void
godot/scripts/kiln_smoke.gd:221 func _ready() -> void
godot/scripts/kiln_smoke.gd:226 func _process(_delta: float) -> void
```

## godot/scripts/kit.gd
3.9 KB, 101 lines. The building kit: reads data/kit.json and hands out the pieces' meshes (made in Blender by
```
godot/scripts/kit.gd:16 static func ready() -> void
godot/scripts/kit.gd:26 static func dim(name: String) -> float
godot/scripts/kit.gd:31 static func has(id: String) -> bool
godot/scripts/kit.gd:37 static func mesh(id: String, node: String) -> Mesh
godot/scripts/kit.gd:53 static func add(parent: Node3D, id: String, node: String, xf: Transform3D, km: Dictionary) -> MeshInstance3D
godot/scripts/kit.gd:90 static func _packed(slot: String) -> bool
godot/scripts/kit.gd:96 static func place_all(parent: Node3D, placements: Array, km: Dictionary) -> void
```

## godot/scripts/kit_house.gd
21.6 KB, 491 lines. Builds a whole house out of kit pieces (v1.13). The code decides the shape (footprint,
```
godot/scripts/kit_house.gd:28 static func footprint(spec: Dictionary) -> Array
godot/scripts/kit_house.gd:36 static func height(spec: Dictionary) -> float
godot/scripts/kit_house.gd:41 static func corner_angle(pts: Array, i: int) -> float
godot/scripts/kit_house.gd:52 static func snap_angle(deg: float, sharp := false) -> int
godot/scripts/kit_house.gd:63 static func build(spec: Dictionary, mats: Dictionary, wall_mat: ShaderMaterial, km: Dictionary) -> Node3D
godot/scripts/kit_house.gd:287 static func roof_polygon(mb: MeshBuilder, pts: Array, hgt: float, ov: float, pitch: float, rmat: String, eaves: Array = [], open_sides: Array = [], timbers := false) -> void
godot/scripts/kit_house.gd:428 static func _v3(p: Vector2, y: float) -> Vector3
godot/scripts/kit_house.gd:436 static func roof_corners(pts: Array, nrm: Array, eave: Array) -> Array
godot/scripts/kit_house.gd:456 static func _thirds(poly: Array, bent := false) -> Array
godot/scripts/kit_house.gd:469 static func _line_cross(p0: Vector2, n0: Vector2, p1: Vector2, n1: Vector2) -> Vector2
godot/scripts/kit_house.gd:479 static func _clip(poly: Array, A: Vector2, B: float) -> Array
```

## godot/scripts/land_ahoy.gd
3.1 KB, 68 lines. AHOY1 (30 Dec 2026): when an exploring boat sights its island: a little before it is there, by the course it really sails. Rules only; numbers: data/news.json "land". The trip itself remembers that it was told
```
godot/scripts/land_ahoy.gd:9 static func look() -> void
godot/scripts/land_ahoy.gd:28 static func _new_land(t: Dictionary) -> void
godot/scripts/land_ahoy.gd:38 static func sighted(t: Dictionary) -> bool
godot/scripts/land_ahoy.gd:50 static func told(isle: String) -> bool
godot/scripts/land_ahoy.gd:57 static func key(isle: String) -> String
godot/scripts/land_ahoy.gd:62 static func _seen_from_afar(isle: String) -> String
godot/scripts/land_ahoy.gd:67 static func name_of(isle: String) -> String
```

## godot/scripts/lands.gd
4.6 KB, 113 lines. CT1 (30 Dec 2026, Adam: "Copy cinque terre town topography"): which ground the game stands on. Usually Capraia; data/lands.json lists the others,
```
godot/scripts/lands.gd:12 static func ready() -> void
godot/scripts/lands.gd:25 static func other() -> bool
godot/scripts/lands.gd:31 static func all() -> Array
godot/scripts/lands.gd:43 static func others() -> Array
godot/scripts/lands.gd:48 static func to_open() -> String
godot/scripts/lands.gd:53 static func mine(arg: String) -> bool
godot/scripts/lands.gd:57 static func _flag(name: String) -> String
godot/scripts/lands.gd:65 static func start_words(land: String, slot := "", begin := {}) -> PackedStringArray
godot/scripts/lands.gd:88 static func go(tree: SceneTree, land: String, slot := "", begin := {}) -> void
godot/scripts/lands.gd:100 static func by_editor() -> bool
godot/scripts/lands.gd:107 static func gone() -> void
```

## godot/scripts/lane_heights.gd
20.3 KB, 450 lines. KA3 (27 Dec 2026): how high each lane lies along its length. A lane is level from side to side, at the height of the highest ground under it (so it
```
godot/scripts/lane_heights.gd:13 static func find(f: PlotField, A: Meets, feet: Array) -> Dictionary
godot/scripts/lane_heights.gd:44 static func one(f: PlotField, A: Meets, feet: Array) -> Dictionary
godot/scripts/lane_heights.gd:70 static func _gate(f: PlotField, A: Meets, all: Array, flights: Dictionary, c: Dictionary) -> Dictionary
godot/scripts/lane_heights.gd:96 static func _no_room(f: PlotField, A: Meets, ys: PackedFloat32Array, g: Dictionary) -> bool
godot/scripts/lane_heights.gd:134 static func _own(f: PlotField, A: Meets, li: int, feet: Array) -> PackedFloat32Array
godot/scripts/lane_heights.gd:205 static func _no_low_step(f: PlotField, A: Meets, ys: PackedFloat32Array, li: int, gates: Array) -> PackedFloat32Array
godot/scripts/lane_heights.gd:258 static func _run_to(pts: PackedVector2Array, a: int, b: int) -> float
godot/scripts/lane_heights.gd:267 static func _come(f: PlotField, all: Array, A: Meets, g: Dictionary) -> void
godot/scripts/lane_heights.gd:317 static func _steep(ys: PackedFloat32Array, pts: PackedVector2Array, i: int, go: int, far: float) -> bool
godot/scripts/lane_heights.gd:328 static func come_to(ys: PackedFloat32Array, pts: PackedVector2Array, i: int, go: int, want: float, most: float, more: float, flat: float, even: bool) -> PackedFloat32Array
godot/scripts/lane_heights.gd:361 static func _side_lane(f: PlotField, all: Array, tilt: Dictionary, A: Meets, li: int, at_end: bool, lj: int, k: int) -> bool
godot/scripts/lane_heights.gd:437 static func _on_line(M: Dictionary, ys: PackedFloat32Array, p: Vector2, k: int) -> Array
```

## godot/scripts/lane_route.gd
11.8 KB, 353 lines. R2 (v1.174, Adam: a new lane "wraps round it and hugs its outline", as Manor Lords does). Rules only:
```
godot/scripts/lane_route.gd:16 static func obstacles(shapes: Array, grow: float, lanes := [], lane_free := 0.0) -> Array
godot/scripts/lane_route.gd:72 static func route(pts: Array, obs: Array, ok_at := Callable(), lanes := [], snap := 0.0) -> Dictionary
godot/scripts/lane_route.gd:215 static func relax(pts: Array, shapes: Array, lanes: Array, need: float, push: float) -> Array
godot/scripts/lane_route.gd:278 static func _on_lane(q: Vector2, lanes: Array, snap: float) -> Vector2
godot/scripts/lane_route.gd:291 static func _free(a: Vector2, b: Vector2, obs: Array) -> bool
godot/scripts/lane_route.gd:306 static func _edge_dist(q: Vector2, o: PackedVector2Array) -> float
godot/scripts/lane_route.gd:313 static func _open(a: Vector2, b: Vector2, ok_at: Callable) -> bool
godot/scripts/lane_route.gd:323 static func _lane_dist(q: Vector2, lanes: Array) -> float
godot/scripts/lane_route.gd:332 static func _push_out(q: Vector2, obs: Array) -> Vector2
godot/scripts/lane_route.gd:348 static func _area(poly: PackedVector2Array) -> float
```

## godot/scripts/lane_stone.gd
17.4 KB, 401 lines. S2 (stone and quay run, 23 Dec 2026): a lane's edges in separate stones: a wall with caps where the ground falls away, a row
```
godot/scripts/lane_stone.gd:20 static func ready() -> void
godot/scripts/lane_stone.gd:26 func reset() -> void
godot/scripts/lane_stone.gd:36 func keep_only(n: int) -> void
godot/scripts/lane_stone.gd:49 func lane(li: int, sides: Array, tint: Color, datum: float, stairs: Array, ground: Callable, half := 1.4, kept := []) -> void
godot/scripts/lane_stone.gd:94 func only_yards(isles: Dictionary) -> void
godot/scripts/lane_stone.gd:102 func yards(isle: String, works: Array, tint: Color, datum: float, cap_depth: float) -> void
godot/scripts/lane_stone.gd:121 func _run(sw: StoneWall, foot: Foot, S: Dictionary, i: int, j: int, kd: int, tint: Color) -> void
godot/scripts/lane_stone.gd:150 static func foot_material() -> ShaderMaterial
godot/scripts/lane_stone.gd:174 func _init(ground_: Callable) -> void
godot/scripts/lane_stone.gd:180 func along(line: PackedVector2Array, face: float, given := []) -> void
godot/scripts/lane_stone.gd:301 func _along_given(line: PackedVector2Array, given: Array, rng: RandomNumberGenerator) -> void
godot/scripts/lane_stone.gd:353 func keep_off(floors: Array) -> void
godot/scripts/lane_stone.gd:361 func commit(parent: Node3D, sw: StoneWall, tint: Color, off := Vector3.ZERO) -> void
```

## godot/scripts/lane_surface.gd
0.9 KB, 20 lines. Follow-on C (v1.153): dirt first, paving later. Rules only; numbers in data/play.json lane_surface.
```
godot/scripts/lane_surface.gd:9 static func look_at(p: Vector2, houses: Array, C: Dictionary) -> int
```

## godot/scripts/last_acts.gd
1.4 KB, 29 lines. FR1 (28 Dec 2026): what the player did in the last ten minutes or so, each with the day, the hour and the place. Kept in memory only, for a fault
```
godot/scripts/last_acts.gd:11 static func did(what: String, at = null) -> void
godot/scripts/last_acts.gd:19 static func lines() -> PackedStringArray
```

## godot/scripts/layer_test.gd
6.3 KB, 172 lines. v1.273: the picture built up one layer at a time (Adam, 19 Dec 2026), to see what each part costs.
```
godot/scripts/layer_test.gd:17 static func start(m: Node3D, f: PlotField) -> LayerTest
godot/scripts/layer_test.gd:27 func _exit_tree() -> void
godot/scripts/layer_test.gd:33 func more() -> String
godot/scripts/layer_test.gd:39 func label() -> String
godot/scripts/layer_test.gd:43 func _drawn(n: Node) -> bool
godot/scripts/layer_test.gd:53 func sort_out() -> void
godot/scripts/layer_test.gd:70 func _layer_of(o: Node, n: Node3D, v: String) -> String
godot/scripts/layer_test.gd:93 func show_only(hidden: Array) -> void
godot/scripts/layer_test.gd:104 func _apply() -> void
godot/scripts/layer_test.gd:113 func _time(frames := 40, settle := 14) -> Array
godot/scripts/layer_test.gd:133 func _say(view: String, kind: String, what: String, r: Array) -> void
godot/scripts/layer_test.gd:137 func run() -> void
```

## godot/scripts/less_painting.gd
2.9 KB, 63 lines. V2 (25 Dec 2026): less painting where it cannot be seen. Sums only; main.gd does what they say. Numbers: data/less_painting.json.
```
godot/scripts/less_painting.gd:9 static func ready() -> void
godot/scripts/less_painting.gd:18 static func nearest(height: float, down: float, fov: float) -> float
godot/scripts/less_painting.gd:28 static func corner_share(dist: float, near: float) -> float
godot/scripts/less_painting.gd:35 static func order(what: String) -> int
godot/scripts/less_painting.gd:41 static func sky_step(hour: float) -> float
godot/scripts/less_painting.gd:47 static func sky_in(down: float, fov: float) -> bool
godot/scripts/less_painting.gd:53 static func view_planes(cam: Camera3D) -> Array[Plane]
godot/scripts/less_painting.gd:59 static func outside(planes: Array[Plane], at: Vector3, r: float) -> bool
```

## godot/scripts/levelling.gd
5.9 KB, 150 lines. L1: piazza levelling. Rules only: nothing here draws.
```
godot/scripts/levelling.gd:12 static func ready() -> void
godot/scripts/levelling.gd:18 static func radius(at = null) -> float
godot/scripts/levelling.gd:25 static func spots(at: Vector2) -> Array
godot/scripts/levelling.gd:36 static func spread(heights: Array) -> Dictionary
godot/scripts/levelling.gd:48 static func default_y(heights: Array) -> float
godot/scripts/levelling.gd:53 static func clamp_y(heights: Array, y: float) -> float
godot/scripts/levelling.gd:60 static func cost(heights: Array, y: float) -> int
godot/scripts/levelling.gd:75 static func carry(things: Array, was: float, now: float, on_it: Callable) -> void
godot/scripts/levelling.gd:86 static func pads_new() -> void
godot/scripts/levelling.gd:100 static func near(p: Vector2) -> bool
godot/scripts/levelling.gd:104 static func apply(x: float, z: float, ground: float) -> float
godot/scripts/levelling.gd:127 static func stands_by(pts: PackedVector2Array) -> Array
godot/scripts/levelling.gd:137 static func on_pad(p: Vector2) -> bool
godot/scripts/levelling.gd:142 static func wants_steps(drop: float) -> bool
godot/scripts/levelling.gd:148 static func wants_wall(drop: float) -> bool
```

## godot/scripts/lie_off.gd
20.4 KB, 452 lines. LH1 (30 Dec 2026): a boat that would tie up after dark lies off the harbour, its lamp lit, until first light, unless the harbour's lighthouse is lit. Rules only: nothing here draws.
```
godot/scripts/lie_off.gd:22 static func ready() -> void
godot/scripts/lie_off.gd:28 static func again() -> void
godot/scripts/lie_off.gd:32 static func reset() -> void
godot/scripts/lie_off.gd:39 static func on(f) -> bool
godot/scripts/lie_off.gd:47 static func dark(when: float, _f, tid: int) -> float
godot/scripts/lie_off.gd:54 static func opens(f, tid: int, when: float, berth := Vector2.INF) -> float
godot/scripts/lie_off.gd:68 static func clear(when: float, why: Array) -> float
godot/scripts/lie_off.gd:82 static func spot(f, course: PackedVector2Array, boat: String, ways: Array, taken: Array) -> Dictionary
godot/scripts/lie_off.gd:101 static func _look(course: PackedVector2Array, boat: String, ways: Array, taken: Array, may: Callable, depth: Callable, keep: float) -> Dictionary
godot/scripts/lie_off.gd:151 static func _near(way: PackedVector2Array, p: Vector2, far: float) -> bool
godot/scripts/lie_off.gd:158 static func _open(a: Vector2, b: Vector2, may: Callable) -> bool
godot/scripts/lie_off.gd:167 static func ways_of(f, own: String) -> Array
godot/scripts/lie_off.gd:197 static func taken(own: String) -> Array
godot/scripts/lie_off.gd:214 static func plan_route(f, r: Dictionary, course: PackedVector2Array) -> void
godot/scripts/lie_off.gd:234 static func dawn(f) -> void
godot/scripts/lie_off.gd:263 static func ready_from(go: Dictionary) -> float
godot/scripts/lie_off.gd:268 static func doing(go: Dictionary, phase: float, late_in := 0.0) -> String
godot/scripts/lie_off.gd:277 static func place(go: Dictionary, phase: float, late_in := 0.0) -> Dictionary
godot/scripts/lie_off.gd:282 static func lies(go: Dictionary, phase: float) -> bool
godot/scripts/lie_off.gd:292 static func home_at(go: Dictionary, phase: float) -> float
godot/scripts/lie_off.gd:304 static func plan_trip(f, v: Dictionary, now: float) -> void
godot/scripts/lie_off.gd:339 static func _town_at(f, site: Vector2) -> int
godot/scripts/lie_off.gd:347 static func legs(v: Dictionary, p: PackedVector2Array) -> Vector2
godot/scripts/lie_off.gd:352 static func at(v: Dictionary, s: float, way_in: PackedVector2Array, ends := {}) -> Dictionary
godot/scripts/lie_off.gd:367 static func turned(head: Vector2, L: Dictionary, p: Vector2) -> Vector2
godot/scripts/lie_off.gd:373 static func berth(L: Dictionary) -> Dictionary
godot/scripts/lie_off.gd:382 static func _day() -> float
godot/scripts/lie_off.gd:390 static func look(f, now: float) -> void
godot/scripts/lie_off.gd:430 static func called_home(f, t: Dictionary, go: Dictionary, course: PackedVector2Array, along: float, now: float) -> void
godot/scripts/lie_off.gd:450 static func adds(f, tid: int, now: float, whole: float) -> float
```

## godot/scripts/light_look.gd
1.6 KB, 53 lines. DEMO-LIGHT2 (2 Jan 2027): the two switches on the Light tab of Menu, Graphics: the colour handling (Filmic or ACES) and far haze tinted by
```
godot/scripts/light_look.gd:13 static func ready() -> void
godot/scripts/light_look.gd:27 static func write() -> void
godot/scripts/light_look.gd:34 static func apply(env: Environment) -> void
godot/scripts/light_look.gd:40 static func set_tone(t: String, env: Environment) -> void
godot/scripts/light_look.gd:48 static func set_haze(on: bool, env: Environment) -> void
```

## godot/scripts/light_set.gd
9.7 KB, 235 lines. LOOK1 (Adam, 28 Dec 2026): the light by day, set by the player with sliders. LOOK4 (29 Dec): ten of them, and three sets: morning, noon, late
```
godot/scripts/light_set.gd:23 static func ready() -> void
godot/scripts/light_set.gd:41 static func say(one: String) -> void
godot/scripts/light_set.gd:51 static func own() -> Dictionary
godot/scripts/light_set.gd:56 static func sound(d: Variant) -> Dictionary
godot/scripts/light_set.gd:70 static func put(which: String, v: float, s := "noon") -> void
godot/scripts/light_set.gd:75 static func moved() -> bool
godot/scripts/light_set.gd:80 static func now() -> Dictionary
godot/scripts/light_set.gd:90 static func read() -> void
godot/scripts/light_set.gd:99 static func write() -> void
godot/scripts/light_set.gd:108 static func told(d := at) -> String
godot/scripts/light_set.gd:124 static func height(hour: float) -> float
godot/scripts/light_set.gd:130 static func weights(hour: float) -> Dictionary
godot/scripts/light_set.gd:140 static func set_of(hour: float) -> String
godot/scripts/light_set.gd:147 static func touch_weight(t: Dictionary, hour: float) -> float
godot/scripts/light_set.gd:153 static func mix(hour: float) -> Dictionary
godot/scripts/light_set.gd:175 static func sun_way(dir: Vector3, hour: float) -> Vector3
godot/scripts/light_set.gd:189 static func over(sh: Dictionary, hour: float) -> Dictionary
godot/scripts/light_set.gd:212 static func sea(hour: float) -> Vector3
godot/scripts/light_set.gd:217 static func sea_colour(c: Color, by: Vector3, deep := false) -> Color
godot/scripts/light_set.gd:227 static func _tint(two: Array, v: float) -> Color
godot/scripts/light_set.gd:233 static func haze(density: float, hour: float) -> float
```

## godot/scripts/light_sliders.gd
22.0 KB, 578 lines. LOOK1 (28 Dec 2026), LOOK4 (29 Dec): the panel with the ten light sliders. It opens from Test tools (Look) and lies at the side, so that he sees his
```
godot/scripts/light_sliders.gd:31 static func start(m: Node3D, f: PlotField) -> void
godot/scripts/light_sliders.gd:43 func _exit_tree() -> void
godot/scripts/light_sliders.gd:48 func _into_test_tools() -> void
godot/scripts/light_sliders.gd:62 func _test_button(u: GameUI, page: Node, W: Dictionary) -> void
godot/scripts/light_sliders.gd:76 func _into_graphics(g: GraphicsPage) -> void
godot/scripts/light_sliders.gd:97 func _rest_of_look(u: GameUI, page: Node, W: Dictionary) -> void
godot/scripts/light_sliders.gd:133 func _say_dusk() -> void
godot/scripts/light_sliders.gd:138 func _to_before(on: bool, first := false) -> void
godot/scripts/light_sliders.gd:151 func open() -> void
godot/scripts/light_sliders.gd:163 func seen() -> bool
godot/scripts/light_sliders.gd:167 func close() -> void
godot/scripts/light_sliders.gd:179 func _one_of_two() -> void
godot/scripts/light_sliders.gd:195 func _build() -> void
godot/scripts/light_sliders.gd:237 func _button(to: Control, name_: String, text: String, tip: String, does: Callable) -> Button
godot/scripts/light_sliders.gd:247 func _row(to: Control, k: String) -> void
godot/scripts/light_sliders.gd:295 func _track(colours: Array) -> StyleBoxTexture
godot/scripts/light_sliders.gd:316 func _hour_picture(b: Button, k: String) -> void
godot/scripts/light_sliders.gd:335 func _copy_picture() -> void
godot/scripts/light_sliders.gd:348 func _picture(on: Control, k: String) -> void
godot/scripts/light_sliders.gd:391 func _moved(v: float, k: String) -> void
godot/scripts/light_sliders.gd:403 func _hour(k: String) -> void
godot/scripts/light_sliders.gd:414 func copy() -> void
godot/scripts/light_sliders.gd:429 func _done(copied := false) -> void
godot/scripts/light_sliders.gd:439 func swap() -> void
godot/scripts/light_sliders.gd:450 func _input(e: InputEvent) -> void
godot/scripts/light_sliders.gd:458 func _hold_if_low() -> void
godot/scripts/light_sliders.gd:463 func _hold(k: String) -> void
godot/scripts/light_sliders.gd:471 func _let_go() -> void
godot/scripts/light_sliders.gd:480 func _process(_d: float) -> void
godot/scripts/light_sliders.gd:494 func _show() -> void
godot/scripts/light_sliders.gd:524 func keep() -> void
godot/scripts/light_sliders.gd:568 func _sheet(pairs: Array) -> Image
```

## godot/scripts/lighthouse.gd
4.0 KB, 105 lines. LH1 (30 Dec 2026): who keeps the light of a town's lighthouse, and is it lit? Rules only: nothing here draws.
```
godot/scripts/lighthouse.gd:14 static func reset() -> void
godot/scripts/lighthouse.gd:20 static func lit(tid: int) -> bool
godot/scripts/lighthouse.gd:25 static func burns(s: Dictionary) -> bool
godot/scripts/lighthouse.gd:30 static func look(f, now: float, afresh := false) -> void
godot/scripts/lighthouse.gd:71 static func free_homes(f, tid: int) -> Dictionary
godot/scripts/lighthouse.gd:94 static func keeps(f, plot: String) -> bool
godot/scripts/lighthouse.gd:99 static func keeper(f, s: Dictionary) -> Dictionary
```

## godot/scripts/lighthouse_view.gd
7.8 KB, 226 lines. LH1 (30 Dec 2026): what is seen of the light at night: a warm lamp in every lighthouse that is kept, with one slow, faint beam; one real light at most, at the one nearest the camera; and a lamp at the
```
godot/scripts/lighthouse_view.gd:17 static func ready() -> void
godot/scripts/lighthouse_view.gd:26 func _init(f = null) -> void
godot/scripts/lighthouse_view.gd:31 func _process(delta: float) -> void
godot/scripts/lighthouse_view.gd:55 func _look() -> void
godot/scripts/lighthouse_view.gd:75 func _lamp() -> Node3D
godot/scripts/lighthouse_view.gd:106 func _shine(n: Node3D, lit: float) -> void
godot/scripts/lighthouse_view.gd:118 func _nearest(lit: float) -> void
godot/scripts/lighthouse_view.gd:148 func _boats(lit: float) -> void
godot/scripts/lighthouse_view.gd:163 func _hang(boat: Node3D) -> void
godot/scripts/lighthouse_view.gd:182 static func core(radius: float, c: Color, energy: float) -> MeshInstance3D
godot/scripts/lighthouse_view.gd:202 static func halo(across: float, alpha: float) -> Sprite3D
```

## godot/scripts/lime.gd
2.7 KB, 75 lines. M4: lime (rules only, no drawing). A lime kiln burns stone with wood into lime, a stored
```
godot/scripts/lime.gd:16 static func ready() -> void
godot/scripts/lime.gd:22 static func upgrade_extra(level: int) -> Dictionary
godot/scripts/lime.gd:30 static func with_lime(cost: Dictionary, level: int) -> Dictionary
godot/scripts/lime.gd:41 static func bare(level: int) -> bool
godot/scripts/lime.gd:50 static func burn(stock: Dictionary, kilns: int, limits := {}, reserves := {}) -> Dictionary
```

## godot/scripts/limits.gd
5.8 KB, 163 lines. P4 (depth run): production limits and reserves, per good and per town. Rules only. Numbers
```
godot/scripts/limits.gd:17 static func ready() -> void
godot/scripts/limits.gd:23 static func can_limit(good: String) -> bool
godot/scripts/limits.gd:29 static func can_reserve(good: String) -> bool
godot/scripts/limits.gd:39 static func limit(book: Dictionary, good: String) -> int
godot/scripts/limits.gd:46 static func _town_or_default(book: Dictionary, good: String) -> int
godot/scripts/limits.gd:52 static func reserve(book: Dictionary, good: String) -> int
godot/scripts/limits.gd:59 static func of(book: Dictionary) -> Dictionary
godot/scripts/limits.gd:70 static func room(limits: Dictionary, good: String, stock: int, made := 0) -> int
godot/scripts/limits.gd:77 static func usable(reserves: Dictionary, good: String, stock: int) -> int
godot/scripts/limits.gd:83 static func by_rule(good: String) -> int
godot/scripts/limits.gd:97 static func change_limit(book: Dictionary, good: String, steps: int) -> int
godot/scripts/limits.gd:128 static func change_reserve(book: Dictionary, good: String, steps: int) -> int
godot/scripts/limits.gd:145 static func copy(from: Dictionary, to: Array) -> int
godot/scripts/limits.gd:157 static func limit_words(book: Dictionary, good: String) -> String
```

## godot/scripts/line_chart.gd
0.7 KB, 22 lines. P2: the scale of a small line chart and how its numbers read. (Drawn by scripts/cards/prod_chart.gd since UI2.)
```
godot/scripts/line_chart.gd:7 static func scale_for(v: float) -> Array
godot/scripts/line_chart.gd:21 static func _num(v: float) -> String
```

## godot/scripts/live_day.gd
36.6 KB, 924 lines. O11 step 1 (28 Dec 2026): what the live rules (LiveFish) have worked out about a town and keep from one moment to the next, so that at each moment they look only where something has changed. Nothing
```
godot/scripts/live_day.gd:152 static func of(town: Dictionary, afresh := false) -> LiveDay
godot/scripts/live_day.gd:168 static func kept(town: Dictionary) -> LiveDay
godot/scripts/live_day.gd:175 static func forget(town := {}) -> void
godot/scripts/live_day.gd:183 static func touched(town: Dictionary, place := "") -> void
godot/scripts/live_day.gd:195 static func came(town: Dictionary, place: String) -> void
godot/scripts/live_day.gd:201 func _touched(place: String) -> void
godot/scripts/live_day.gd:216 func build() -> void
godot/scripts/live_day.gd:386 func landings_at(places: Dictionary, t: float) -> Array[Land]
godot/scripts/live_day.gd:408 func links_at(places: Dictionary, t: float) -> Array[Way]
godot/scripts/live_day.gd:425 func _crew(had: Dictionary, way: String, by: Array, of: Dictionary, landing: bool) -> Array
godot/scripts/live_day.gd:434 func hop(a: String, b: String) -> Array
godot/scripts/live_day.gd:439 func with_neighbours(places: Dictionary) -> Dictionary
godot/scripts/live_day.gd:458 func _link(li: Dictionary, caps: Dictionary, had := {}) -> Way
godot/scripts/live_day.gd:500 func _fetches(e: Way) -> void
godot/scripts/live_day.gd:510 func add_link(li: Dictionary) -> void
godot/scripts/live_day.gd:520 func wants(place: String, good: String) -> void
godot/scripts/live_day.gd:530 func _still_waits(place: String, t: float) -> bool
godot/scripts/live_day.gd:537 func _fetch_at(place: String) -> void
godot/scripts/live_day.gd:543 func _help_at(place: String, good: String) -> void
godot/scripts/live_day.gd:547 func _from(place: String, groups: Array) -> void
godot/scripts/live_day.gd:562 func _look_of(id: String) -> void
godot/scripts/live_day.gd:567 func _at(hour: float, id: String) -> void
godot/scripts/live_day.gd:573 func look_everywhere() -> void
godot/scripts/live_day.gd:582 func clock(t: float) -> void
godot/scripts/live_day.gd:615 func next(t: float) -> float
godot/scripts/live_day.gd:630 func sent(arrives: float) -> void
godot/scripts/live_day.gd:635 func gone(from: String, to: String, arrives: float, id: String, until: float) -> void
godot/scripts/live_day.gd:665 func _shoppers() -> void
godot/scripts/live_day.gd:713 func _look_at(s: Shopper) -> void
godot/scripts/live_day.gd:728 func waiting() -> Array[Shopper]
godot/scripts/live_day.gd:739 func short() -> Dictionary
godot/scripts/live_day.gd:745 func family_changed(fam: String) -> void
godot/scripts/live_day.gd:751 func families_changed() -> void
godot/scripts/live_day.gd:756 func buys_of(house: String) -> Dictionary
godot/scripts/live_day.gd:772 func needs(stall: String, good: String) -> Array
godot/scripts/live_day.gd:787 func wanters(place: String, good: String) -> PackedStringArray
godot/scripts/live_day.gd:802 func have(place: String) -> Dictionary
godot/scripts/live_day.gd:818 func used(place: String) -> int
godot/scripts/live_day.gd:828 static func _spaces(items: Array) -> int
godot/scripts/live_day.gd:836 func waits_for(store: String, good: String, place: String) -> void
godot/scripts/live_day.gd:840 func _opens(store: String, good: String) -> void
godot/scripts/live_day.gd:848 func taken(place: String, items: Array) -> void
godot/scripts/live_day.gd:867 func new_moment() -> void
godot/scripts/live_day.gd:874 func waited(key: String, t: float) -> bool
godot/scripts/live_day.gd:879 func on_road(key: String) -> int
godot/scripts/live_day.gd:895 func road(to := "", items := [], sign := 1) -> void
godot/scripts/live_day.gd:909 func coming(place: String, good: String, t: float) -> bool
godot/scripts/live_day.gd:921 func leftovers(place: String) -> Array
```

## godot/scripts/live_fish.gd
81.5 KB, 1814 lines. Live goods plan L2 (v1.223): live fish. Rules only, no drawing. A fish is in one place at a time: landed
```
godot/scripts/live_fish.gd:27 static func legs(T: Dictionary, from: String, to: String, eff: float) -> Array
godot/scripts/live_fish.gd:31 static func ready() -> void
godot/scripts/live_fish.gd:36 static func on() -> bool
godot/scripts/live_fish.gd:41 static func reset() -> void
godot/scripts/live_fish.gd:51 static func load_of(carrier: String, good := "fish") -> int
godot/scripts/live_fish.gd:60 static func blank(day: int) -> Dictionary
godot/scripts/live_fish.gd:74 static func new_day(T: Dictionary, day: int, plan: Dictionary) -> void
godot/scripts/live_fish.gd:134 static func _own_fams(plan: Dictionary) -> Array
godot/scripts/live_fish.gd:144 static func set_plan(T: Dictionary, plan: Dictionary) -> void
godot/scripts/live_fish.gd:163 static func _boat_or_rod(T: Dictionary, was: Array) -> void
godot/scripts/live_fish.gd:192 static func place_gone(i: int, instead := -1, other := {}) -> Array
godot/scripts/live_fish.gd:298 static func fishing_hours() -> Dictionary
godot/scripts/live_fish.gd:316 static func landing_hour(hid: String) -> float
godot/scripts/live_fish.gd:325 static func ready_hour(hid: String, good: String) -> float
godot/scripts/live_fish.gd:331 static func lands(L: Dictionary) -> float
godot/scripts/live_fish.gd:335 static func own_share(hid: String) -> float
godot/scripts/live_fish.gd:345 static func aboard(L: Dictionary, t: float, H := {}, total := -1) -> int
godot/scripts/live_fish.gd:360 static func shown(L: Dictionary) -> int
godot/scripts/live_fish.gd:364 static func _put(T: Dictionary, key: String, items: Array) -> void
godot/scripts/live_fish.gd:383 static func _heaped(list: Array, items: Array) -> Array
godot/scripts/live_fish.gd:416 static func _moved(T: Dictionary, key: String, good: String) -> void
godot/scripts/live_fish.gd:421 static func since(T: Dictionary, key: String, good: String) -> float
godot/scripts/live_fish.gd:425 static func held(T: Dictionary, key: String) -> int
godot/scripts/live_fish.gd:433 static func _take(list: Array, n: int, good := "") -> Array
godot/scripts/live_fish.gd:451 static func _take_fresh(list: Array, n: int, good: String, from: int) -> Array
godot/scripts/live_fish.gd:467 static func held_fresh(T: Dictionary, key: String, good: String, from: int) -> int
godot/scripts/live_fish.gd:476 static func food_of(b: Array) -> String
godot/scripts/live_fish.gd:481 static func held_food(T: Dictionary, key: String, good: String) -> int
godot/scripts/live_fish.gd:489 static func _sum(items: Array) -> int
godot/scripts/live_fish.gd:496 static func _hours(eff: float, who: String, t := -1.0) -> float
godot/scripts/live_fish.gd:504 static func due(T: Dictionary, hour: float) -> bool
godot/scripts/live_fish.gd:509 static func advance(T: Dictionary, hour: float) -> void
godot/scripts/live_fish.gd:528 static func _over() -> bool
godot/scripts/live_fish.gd:532 static func _advance_events(T: Dictionary, hour: float) -> void
godot/scripts/live_fish.gd:564 static func _go_on(T: Dictionary, t: float, D: LiveDay = null) -> bool
godot/scripts/live_fish.gd:576 static func _moment(T: Dictionary, t: float, D: LiveDay) -> bool
godot/scripts/live_fish.gd:699 static func _in_turn(D: LiveDay, own: int, key: String, cls: int, t: float) -> bool
godot/scripts/live_fish.gd:706 static func _land(T: Dictionary, L: Dictionary, day: int) -> void
godot/scripts/live_fish.gd:724 static func _spoils(T: Dictionary, last: int) -> void
godot/scripts/live_fish.gd:739 static func _step(T: Dictionary, t: float) -> void
godot/scripts/live_fish.gd:785 static func _boat_leg(T: Dictionary, e: LiveDay.Land, D: LiveDay, t: float) -> void
godot/scripts/live_fish.gd:842 static func _must(T: Dictionary, D: LiveDay, from: String, store: String, good: String, n: int, stops: bool, t: float) -> int
godot/scripts/live_fish.gd:848 static func _elsewhere(T: Dictionary, e: LiveDay.Land, n: int, D: LiveDay, t: float, stops: bool) -> void
godot/scripts/live_fish.gd:887 static func _went_near(T: Dictionary, e: LiveDay.Land, s: Array, n: int, D: LiveDay, t: float) -> int
godot/scripts/live_fish.gd:895 static func _to_the_near(T: Dictionary, e: LiveDay.Land, near: Array, n: int, D: LiveDay, t: float) -> int
godot/scripts/live_fish.gd:915 static func near_want(T: Dictionary, e: LiveDay.Land, stall: String, D: LiveDay) -> int
godot/scripts/live_fish.gd:926 static func _keeps(good: String) -> bool
godot/scripts/live_fish.gd:932 static func _store_legs(T: Dictionary, t: float, D: LiveDay, from: Array[LiveDay.Way], cls: int) -> void
godot/scripts/live_fish.gd:987 static func _goes_round(T: Dictionary, D: LiveDay, e: LiveDay.Way, c: WhoCarries.Crew, wait: Dictionary, t: float) -> bool
godot/scripts/live_fish.gd:1019 static func _link_goes(T: Dictionary, e: LiveDay.Way, D: LiveDay, t: float) -> WhoCarries.Crew
godot/scripts/live_fish.gd:1035 static func wanted(T: Dictionary, e: LiveDay.Way, D: LiveDay) -> int
godot/scripts/live_fish.gd:1063 static func _cap_left(T: Dictionary, stall: String, good: String, what: String) -> int
godot/scripts/live_fish.gd:1068 static func _cap_free(T: Dictionary, c: Dictionary, what: String) -> int
godot/scripts/live_fish.gd:1074 static func _cap_note(T: Dictionary, stall: String, good: String, what: String, n: int) -> void
godot/scripts/live_fish.gd:1087 static func _shop_old(T: Dictionary, P: Dictionary, t: float) -> void
godot/scripts/live_fish.gd:1108 static func _shop_new(T: Dictionary, P: Dictionary, t: float) -> bool
godot/scripts/live_fish.gd:1230 static func _rank_of(o: Dictionary, want: Array) -> float
godot/scripts/live_fish.gd:1237 static func _kind_left(T: Dictionary, K: Array) -> int
godot/scripts/live_fish.gd:1242 static func larder_size() -> int
godot/scripts/live_fish.gd:1247 static func day_time(t: float) -> bool
godot/scripts/live_fish.gd:1257 static func sunrise_meal(T: Dictionary) -> void
godot/scripts/live_fish.gd:1285 static func soonest_food(T: Dictionary, f: String) -> String
godot/scripts/live_fish.gd:1307 static func _order_key(T: Dictionary, f: String) -> int
godot/scripts/live_fish.gd:1311 static func _kinds_eaten(T: Dictionary, f: String) -> int
godot/scripts/live_fish.gd:1320 static func _options(S: Dictionary) -> Array
godot/scripts/live_fish.gd:1327 static func wanted_foods(T: Dictionary, f: String) -> Array
godot/scripts/live_fish.gd:1343 static func ship_food(T: Dictionary, good: String, n: int) -> int
godot/scripts/live_fish.gd:1357 static func _id(T: Dictionary) -> int
godot/scripts/live_fish.gd:1362 static func _send(T: Dictionary, items: Array, from: String, to: String, eff: float, who: String, carrier: String, t: float, more := {}) -> void
godot/scripts/live_fish.gd:1373 static func back_eff(T: Dictionary, from: String, to: String, eff: float, who: String) -> float
godot/scripts/live_fish.gd:1381 static func set_off(T: Dictionary, items: Array, from: String, to: String, eff: float, who: String, carrier: String, t: float, arrive: float, until: float, more := {}, first := true) -> void
godot/scripts/live_fish.gd:1399 static func _arrive(T: Dictionary, ld: Dictionary) -> bool
godot/scripts/live_fish.gd:1450 static func _larder_add(T: Dictionary, f: String, items: Array) -> void
godot/scripts/live_fish.gd:1461 static func _larder_n(T: Dictionary, f: String) -> int
godot/scripts/live_fish.gd:1470 static func _store_runs(T: Dictionary, t: float) -> void
godot/scripts/live_fish.gd:1527 static func _waiters(T: Dictionary, stall: String) -> int
godot/scripts/live_fish.gd:1539 static func pick_parking(options: Array) -> Dictionary
godot/scripts/live_fish.gd:1554 static func _rank(kind: String) -> int
godot/scripts/live_fish.gd:1559 static func where(T: Dictionary) -> Dictionary
godot/scripts/live_fish.gd:1571 static func balance(T: Dictionary) -> Dictionary
godot/scripts/live_fish.gd:1581 static func _tell(T: Dictionary, reason: String, items: Array, sign := 1) -> void
godot/scripts/live_fish.gd:1586 static func _tell_n(T: Dictionary, reason: String, good: String, n: int) -> void
godot/scripts/live_fish.gd:1596 static func _tell_landed(T: Dictionary, L: Dictionary) -> void
godot/scripts/live_fish.gd:1605 static func there(T: Dictionary) -> Dictionary
godot/scripts/live_fish.gd:1622 static func close_day(T: Dictionary) -> Dictionary
godot/scripts/live_fish.gd:1649 static func ship(T: Dictionary, key: String, n: int) -> int
godot/scripts/live_fish.gd:1669 static func flows(tid: int) -> Array
godot/scripts/live_fish.gd:1694 static func _ahead_of(tid: int, T: Dictionary) -> Dictionary
godot/scripts/live_fish.gd:1706 static func _by_plan(T: Dictionary, before: Array) -> Array
godot/scripts/live_fish.gd:1723 static func look_ahead(ms: float) -> bool
godot/scripts/live_fish.gd:1740 static func _ahead_go(A: Dictionary, T: Dictionary) -> void
godot/scripts/live_fish.gd:1771 static func _sums(today: Array, tomorrow: Array) -> Array
godot/scripts/live_fish.gd:1791 static func fed(T: Dictionary) -> Dictionary
godot/scripts/live_fish.gd:1795 static func to_save() -> Dictionary
godot/scripts/live_fish.gd:1800 static func from_save(d) -> void
godot/scripts/live_fish.gd:1812 static func look_again() -> void
```

## godot/scripts/live_view.gd
56.1 KB, 1191 lines. Live goods plan L5 (v1.226): see the live fish happen. While fish is shown on the map (and live fish is on), every
```
godot/scripts/live_view.gd:23 func _ready() -> void
godot/scripts/live_view.gd:28 func forget() -> void
godot/scripts/live_view.gd:52 func spot_of(key: String, T: Dictionary)
godot/scripts/live_view.gd:89 func where_load(ld: Dictionary, T: Dictionary, hour: float, can_wait := false) -> Dictionary
godot/scripts/live_view.gd:96 func _ride(ld: Dictionary, T: Dictionary, can_wait: bool) -> Dictionary
godot/scripts/live_view.gd:146 func _to_find(key: String, a: Vector2, b: Vector2, cart: bool) -> bool
godot/scripts/live_view.gd:161 func _ways_most() -> float
godot/scripts/live_view.gd:166 func _find_some() -> void
godot/scripts/live_view.gd:176 func _find() -> void
godot/scripts/live_view.gd:198 func _in_group(T: Dictionary, carrier: String, from: String, left: float, child: bool) -> Array
godot/scripts/live_view.gd:215 func _rides_at(R: Dictionary, hour: float) -> Dictionary
godot/scripts/live_view.gd:252 static func paced(W: Dictionary, u: float, secs: float, who: String) -> float
godot/scripts/live_view.gd:293 static func _high(W: Dictionary, s: float) -> float
godot/scripts/live_view.gd:312 func _as_seen(T: Dictionary, hour: float) -> Array
godot/scripts/live_view.gd:339 func _ride_of(key: Variant, ld: Dictionary, T: Dictionary, can_wait: bool, _rides: Dictionary) -> Dictionary
godot/scripts/live_view.gd:377 func _now_at(R: Dictionary, hour: float) -> Dictionary
godot/scripts/live_view.gd:392 func _empty_handed(R: Dictionary, r: Dictionary, tid: Variant, hour: float, guests: Array, items: Array) -> void
godot/scripts/live_view.gd:408 func _looked_over(hour: float) -> bool
godot/scripts/live_view.gd:438 func _walk_on(hour: float, guests: Array, items: Array) -> void
godot/scripts/live_view.gd:476 func _figure_of(R: Dictionary, ld: Dictionary, tid: Variant) -> void
godot/scripts/live_view.gd:490 func _quick(R: Dictionary, hour: float, ends: float) -> bool
godot/scripts/live_view.gd:515 func _moves_on(w: Walker, hour: float) -> void
godot/scripts/live_view.gd:530 func _as_he_was(R: Dictionary, ld: Dictionary, hour: float, ends: float) -> bool
godot/scripts/live_view.gd:540 func _made_quick(R: Dictionary) -> void
godot/scripts/live_view.gd:571 func _larder_marks(delta: float) -> void
godot/scripts/live_view.gd:625 func _process(_delta: float) -> void
godot/scripts/live_view.gd:631 func _follow(_delta: float) -> void
godot/scripts/live_view.gd:856 func _make(who: String) -> Dictionary
godot/scripts/live_view.gd:909 func carrier_under(pos: Vector2, cam: Camera3D) -> Dictionary
godot/scripts/live_view.gd:935 func carrier_named(tid: int, who: String) -> Dictionary
godot/scripts/live_view.gd:944 func _way(key0: String, p: PackedVector2Array, foot := true) -> Dictionary
godot/scripts/live_view.gd:972 func to_the_boat(hid: String, H: BeachHaulShow, boy: bool) -> Dictionary
godot/scripts/live_view.gd:1011 func _figure(who: String, carrier: String, trip: Array, good: String, n: int, pushes := false) -> Dictionary
godot/scripts/live_view.gd:1025 func _whose(F: Dictionary, pictures := 1) -> bool
godot/scripts/live_view.gd:1039 func _guest(F: Dictionary, w: Dictionary) -> Dictionary
godot/scripts/live_view.gd:1053 func _at_a_deck(land: String) -> bool
godot/scripts/live_view.gd:1059 func _lies_at_a_deck(land: String) -> bool
godot/scripts/live_view.gd:1068 func _comes_ashore(g: Dictionary, it: Dictionary) -> void
godot/scripts/live_view.gd:1091 func _from_the_boat(g: Dictionary, starts: bool) -> void
godot/scripts/live_view.gd:1126 func _of_the_boat(kind: String, carrier: String, trip: Array) -> Dictionary
godot/scripts/live_view.gd:1150 func _draw_blocks(items: Array) -> void
godot/scripts/live_view.gd:1178 func _sprite(tex: Texture2D, px: float, off: Vector2, prio: int) -> Sprite3D
godot/scripts/live_view.gd:1190 func _col(a: Array) -> Color
```

## godot/scripts/loading_screen.gd
10.6 KB, 273 lines. LOAD1 (31 Dec 2026): an old painting while the game opens and while a saved town is loaded. Each time another one, picked at random from the
```
godot/scripts/loading_screen.gd:31 static func ready() -> void
godot/scripts/loading_screen.gd:36 static func wanted(opened: bool) -> bool
godot/scripts/loading_screen.gd:44 static func files(folder: String) -> PackedStringArray
godot/scripts/loading_screen.gd:53 static func pick(folder: String, names: PackedStringArray, last: String) -> Array
godot/scripts/loading_screen.gd:68 static func pick_tip(n: int, last: int) -> int
godot/scripts/loading_screen.gd:77 static func _keep_tip(i: int) -> void
godot/scripts/loading_screen.gd:83 static func open(tree: SceneTree) -> LoadingScreen
godot/scripts/loading_screen.gd:108 func drawn() -> void
godot/scripts/loading_screen.gd:115 func stands(field) -> void
godot/scripts/loading_screen.gd:122 func behind(screen: Node) -> void
godot/scripts/loading_screen.gd:130 func _process(delta: float) -> void
godot/scripts/loading_screen.gd:145 func _go() -> void
godot/scripts/loading_screen.gd:154 func next_tip() -> void
godot/scripts/loading_screen.gd:172 func make(name_: String, pic: Texture2D) -> void
godot/scripts/loading_screen.gd:257 func _add(c: Control) -> void
godot/scripts/loading_screen.gd:262 func _line(text: String, px: int, weight: String) -> Label
```

## godot/scripts/look.gd
12.4 KB, 260 lines. The rest of the Cala look in the real game (roofs and shadows run, 17 Dec 2026): A1 haze, G1 ground, B1 bushes,
```
godot/scripts/look.gd:11 static func ready() -> void
godot/scripts/look.gd:30 static func ground(m: ShaderMaterial, day := 1.0) -> void
godot/scripts/look.gd:45 static func shade_step() -> Dictionary
godot/scripts/look.gd:54 static func shade_at(hgt: float) -> Dictionary
godot/scripts/look.gd:68 static func _shade_full(st: Dictionary) -> Dictionary
godot/scripts/look.gd:85 static func level1_ready() -> void
godot/scripts/look.gd:91 static func level1_tint(origin: String, before: Color) -> Color
godot/scripts/look.gd:98 static func level1_wall(wm: ShaderMaterial, spec: Dictionary) -> void
godot/scripts/look.gd:117 static func level1_site(node: Node, origin: String, seed: int, base_y: float, top_y: float) -> void
godot/scripts/look.gd:133 static func level1_house(seed: int) -> Dictionary
godot/scripts/look.gd:150 static func level1_dressed(tint: Color, pale: float, vary: float, warm: float, grime: float, course := 0.0, r := 0.5) -> ShaderMaterial
godot/scripts/look.gd:174 static func level1_trims(km: Dictionary, spec: Dictionary, wall: ShaderMaterial) -> void
godot/scripts/look.gd:197 static func level1_foot(origin: String, seed: int, base_y: float) -> ShaderMaterial
godot/scripts/look.gd:209 static func level1_bare(origin: String, seed: int) -> ShaderMaterial
godot/scripts/look.gd:221 static func level1_spec(spec: Dictionary, base_shows := 0.0) -> void
godot/scripts/look.gd:234 static func level1_base(km: Dictionary, origin: String, which: int, stairs := false) -> Dictionary
```

## godot/scripts/lookout.gd
5.7 KB, 150 lines. EXPLORE1 (3 Jan 2027, Adam: "Explore islands by moving ship yourself only see small part of island (and blocked by high mountains) until whole mountain has been circumnavigated"): what is seen from a boat.
```
godot/scripts/lookout.gd:13 static func _C() -> Dictionary
godot/scripts/lookout.gd:19 static func high(x: int, y: int) -> float
godot/scripts/lookout.gd:32 static func reset() -> void
godot/scripts/lookout.gd:39 static func from(p: Vector2) -> Dictionary
godot/scripts/lookout.gd:77 static func coast(i: int) -> PackedInt32Array
godot/scripts/lookout.gd:97 static func share(i: int) -> float
godot/scripts/lookout.gd:106 static func round_of(i: int, path: Callable) -> PackedVector2Array
godot/scripts/lookout.gd:127 static func round_from(i: int, p: Vector2, path: Callable) -> PackedVector2Array
godot/scripts/lookout.gd:147 static func near(i: int, p: Vector2, more := 0.0) -> bool
```

## godot/scripts/main.gd
78.6 KB, 1569 lines. The scene of the game: the island (or the valley, the test ground), its sea, light and sky, and the test
```
godot/scripts/main.gd:82 func _ready() -> void
godot/scripts/main.gd:261 func play(file: String) -> Object
godot/scripts/main.gd:270 func _tex(name: String) -> Texture2D
godot/scripts/main.gd:276 func _extra_one(spec: Dictionary, wall_shader: Shader, tex_shader: Shader) -> MeshInstance3D
godot/scripts/main.gd:306 func _parallax(m: ShaderMaterial, set_name: String, prefix: String) -> void
godot/scripts/main.gd:318 func _set_parallax(mode: int) -> void
godot/scripts/main.gd:324 func _house_wall_mat(wall_shader: Shader, spec: Dictionary) -> ShaderMaterial
godot/scripts/main.gd:342 func _stone_mat(spec: Dictionary, solid: Callable) -> Material
godot/scripts/main.gd:358 func _kit_mats(spec: Dictionary, wall: ShaderMaterial) -> Dictionary
godot/scripts/main.gd:433 func _plot_field(wall_shader: Shader) -> void
godot/scripts/main.gd:700 func _kit_house(spec: Dictionary, wall_shader: Shader) -> Node3D
godot/scripts/main.gd:719 func _mat(col_from_vertex := true, rough := 0.8, metal := 0.0) -> StandardMaterial3D
godot/scripts/main.gd:728 func _materials() -> void
godot/scripts/main.gd:788 func _environment() -> void
godot/scripts/main.gd:859 func _rock_fill(day: float) -> void
godot/scripts/main.gd:874 func _shadow_reach() -> void
godot/scripts/main.gd:898 func _apply_time() -> void
godot/scripts/main.gd:1012 func _sky_paint() -> void
godot/scripts/main.gd:1025 func _sky_seen() -> bool
godot/scripts/main.gd:1034 func _corner_shade() -> void
godot/scripts/main.gd:1048 func _rebuild() -> void
godot/scripts/main.gd:1056 func _set_time(h: float) -> void
godot/scripts/main.gd:1061 func _process(delta: float) -> void
godot/scripts/main.gd:1107 func graphics_changed(what: Array) -> void
godot/scripts/main.gd:1126 func _apply_lighting() -> void
godot/scripts/main.gd:1153 func _say_switches() -> void
godot/scripts/main.gd:1160 func _ui() -> void
godot/scripts/main.gd:1450 func _hull_half(boat: Node3D) -> Vector2
godot/scripts/main.gd:1491 func _palette_env() -> void
godot/scripts/main.gd:1512 func _stone_tone(c: Color) -> Color
godot/scripts/main.gd:1520 func _palette_sky() -> void
godot/scripts/main.gd:1538 func _freeze_counts() -> Dictionary
godot/scripts/main.gd:1553 func _notification(what: int) -> void
godot/scripts/main.gd:1558 func _exit_tree() -> void
```

## godot/scripts/main_land.gd
88.3 KB, 1845 lines. The scene of the game, its lower part (S2, out of main.gd): the ground of the island and of the other islands (or the valley, the test ground), the water's look and its numbers,
```
godot/scripts/main_land.gd:62 func _valley_ground(mat: Material) -> void
godot/scripts/main_land.gd:149 func _island_ground(mat: Material) -> void
godot/scripts/main_land.gd:268 func _island_tile(hf: PackedFloat32Array, parts: PackedVector3Array, n: int, half: float, at: Vector2, tx: int, tz: int, x1: int, z1: int, depth: float, mat: Material, wall_mat: Material, rock := PackedByteArray(), own := {}) -> ArrayMesh
godot/scripts/main_land.gd:274 func island_tile_parts(hf: PackedFloat32Array, parts: PackedVector3Array, n: int, half: float, at: Vector2, tx: int, tz: int, x1: int, z1: int, depth: float, rock: PackedByteArray, walled: Dictionary, own: Dictionary) -> Array
godot/scripts/main_land.gd:326 func island_tile_mesh(made: Array, mat: Material, wall_mat: Material) -> ArrayMesh
godot/scripts/main_land.gd:365 func _island_coarse(hf: PackedFloat32Array, n: int, half: float, at: Vector2, tx: int, tz: int, x1: int, z1: int, cc: int, drop: float, mat: Material, rock := PackedByteArray()) -> ArrayMesh
godot/scripts/main_land.gd:403 func _other_island(i: int, mat: Material, wall_mat: Material) -> void
godot/scripts/main_land.gd:456 func _island_views() -> void
godot/scripts/main_land.gd:534 func _chart_look() -> void
godot/scripts/main_land.gd:589 func _far_islands() -> void
godot/scripts/main_land.gd:620 func _sea_rocks_draw() -> void
godot/scripts/main_land.gd:673 func _sea_rock_mat() -> StandardMaterial3D
godot/scripts/main_land.gd:687 func _island_boulders() -> void
godot/scripts/main_land.gd:736 func marks_on_new_ground(i: int, r: Rect2) -> void
godot/scripts/main_land.gd:742 func _mark_on_new_ground(M: Array, r: Rect2) -> void
godot/scripts/main_land.gd:759 func _island_marks() -> void
godot/scripts/main_land.gd:885 func _map_fade() -> void
godot/scripts/main_land.gd:908 static func map_disc(kind: String, col: Color) -> Texture2D
godot/scripts/main_land.gd:950 func _map_icon(root: Node3D, r: Dictionary, at: Vector3, col: Color, isle: String) -> void
godot/scripts/main_land.gd:977 func terrace_icons() -> void
godot/scripts/main_land.gd:1003 func map_icon_under(pos: Vector2) -> String
godot/scripts/main_land.gd:1022 func _water_numbers(m: ShaderMaterial) -> void
godot/scripts/main_land.gd:1105 func _shore_bake() -> void
godot/scripts/main_land.gd:1169 func _mirror_begin(r: Dictionary) -> void
godot/scripts/main_land.gd:1188 func _sea_light() -> void
godot/scripts/main_land.gd:1203 func _floor_light() -> void
godot/scripts/main_land.gd:1257 func _depth_bake(w: int, h: int) -> ImageTexture
godot/scripts/main_land.gd:1293 func _hill_switched() -> void
godot/scripts/main_land.gd:1304 func _stone_switched(what: String) -> void
godot/scripts/main_land.gd:1388 func _shore_switch() -> void
godot/scripts/main_land.gd:1420 func _terrace_tri(tri: Array, tst: float, out: Dictionary) -> void
godot/scripts/main_land.gd:1458 func _own_terrace(k: int, bands: Array, parts: PackedVector3Array, rock: PackedByteArray, n: int, half: float, at: Vector2, out: Dictionary) -> void
godot/scripts/main_land.gd:1555 static func _over_strips(bands: Array, lean: float) -> Array
godot/scripts/main_land.gd:1572 func _hill_normal(g: Array, x: float, z: float) -> Vector3
godot/scripts/main_land.gd:1587 func _clip_k(poly: Array, level: float, side: float) -> Array
godot/scripts/main_land.gd:1604 func _vine_look() -> void
godot/scripts/main_land.gd:1617 func _rock_look() -> void
godot/scripts/main_land.gd:1667 func _valley_crags(cfg: Dictionary, cover: GroundCover) -> void
godot/scripts/main_land.gd:1769 func _crag_slope(p: Vector2) -> Vector3
godot/scripts/main_land.gd:1780 func _crags_rehide(cfg: Dictionary, cover: GroundCover, pace = null) -> void
godot/scripts/main_land.gd:1796 func _no_rock(p: Vector2) -> bool
godot/scripts/main_land.gd:1804 func _valley_boulders() -> void
```

## godot/scripts/map_layers.gd
5.7 KB, 153 lines. Overnight 5 (v1.159): which map layers are shown (the Map layers button). State only; numbers and
```
godot/scripts/map_layers.gd:11 static func ready() -> void
godot/scripts/map_layers.gd:17 static func shown(layer: String) -> bool
godot/scripts/map_layers.gd:25 static func ticked(layer: String) -> bool
godot/scripts/map_layers.gd:36 static func clean_on() -> bool
godot/scripts/map_layers.gd:49 static func set_clean(v: bool) -> void
godot/scripts/map_layers.gd:58 static func icons_at(dist: float) -> float
godot/scripts/map_layers.gd:64 static func icon_size(dist: float) -> float
godot/scripts/map_layers.gd:70 static func signs_at(dist: float) -> float
godot/scripts/map_layers.gd:76 static func marked(kind: String) -> bool
godot/scripts/map_layers.gd:82 static func near(layer: String, kind: String) -> bool
godot/scripts/map_layers.gd:92 static func in_hand(tool: String, building: String, work: String) -> void
godot/scripts/map_layers.gd:100 static func needed_by(tool: String, what := "") -> Array
godot/scripts/map_layers.gd:117 static func point_to(who: String, show := [], tools := []) -> void
godot/scripts/map_layers.gd:126 static func goal_says(rows: Array) -> void
godot/scripts/map_layers.gd:133 static func _find_needs() -> void
godot/scripts/map_layers.gd:144 static func set_quiet(q: bool) -> void
godot/scripts/map_layers.gd:150 static func set_layer(layer: String, show: bool) -> void
```

## godot/scripts/market.gd
3.5 KB, 108 lines. A1 (carrying and markets run, v1.183): a market's daily selling cap per good. Rules only; numbers
```
godot/scripts/market.gd:12 static func ready() -> void
godot/scripts/market.gd:19 static func goods() -> Array
godot/scripts/market.gd:32 static func stall_of(good: String) -> String
godot/scripts/market.gd:41 static func cap(book: Dictionary, good: String) -> int
godot/scripts/market.gd:49 static func of(book: Dictionary) -> Dictionary
godot/scripts/market.gd:56 static func room(caps: Dictionary, good: String, sold := 0) -> int
godot/scripts/market.gd:64 static func change(book: Dictionary, good: String, steps: int) -> int
godot/scripts/market.gd:76 static func clear(book: Dictionary, good: String) -> void
godot/scripts/market.gd:83 static func words(book: Dictionary, good: String) -> String
godot/scripts/market.gd:91 static func holder(book: Dictionary, m: String) -> Dictionary
godot/scripts/market.gd:102 static func at_all(book: Dictionary) -> Dictionary
```

## godot/scripts/meet_stone.gd
22.1 KB, 486 lines. KA3 (27 Dec 2026): what belongs to neither side where two things people walk on meet: the block at each corner of an opening, a pier's landing in the
```
godot/scripts/meet_stone.gd:11 static func block(sw: StoneWall, spot: Vector2, along: Vector2, y0: float, y1: float, tint: Color, in_ := Vector2.ZERO) -> void
godot/scripts/meet_stone.gd:35 static func landing(root: Node3D, R: Meets, n: int, ground: Callable, tint: Color, floor_mat: Material) -> void
godot/scripts/meet_stone.gd:115 static func seam(mb: MeshBuilder, R: Meets, li: int, S: Array, sd: float, mat: Callable) -> void
godot/scripts/meet_stone.gd:172 static func _slope(mb: MeshBuilder, mat: String, a: Array) -> void
godot/scripts/meet_stone.gd:187 static func ring_seam(mb: MeshBuilder, R: Meets, li: int, mat: Callable) -> void
godot/scripts/meet_stone.gd:241 static func _lip(mb: MeshBuilder, R: Meets, li: int, i: int, e: Array, sd: float, mat: Callable) -> void
godot/scripts/meet_stone.gd:271 static func runs_out(mb: MeshBuilder, R: Meets, n: int, off: Vector3) -> void
godot/scripts/meet_stone.gd:314 static func _between(a: Vector2, b: Vector2) -> Vector2
godot/scripts/meet_stone.gd:319 static func _flat(p: Vector3) -> Vector2
godot/scripts/meet_stone.gd:323 static func _v(p: Vector2, y: float) -> Vector3
godot/scripts/meet_stone.gd:327 static func cut_all(list: Array, by: PackedVector2Array) -> Array
godot/scripts/meet_stone.gd:337 static func cut_floor(mb: MeshBuilder, mat: String, from: int, R: Meets, li: int, lift := 0.05) -> void
godot/scripts/meet_stone.gd:408 static func hem(mb: MeshBuilder, R: Meets, li: int, mat: Callable) -> void
godot/scripts/meet_stone.gd:432 static func _share(a: Vector2, b: Vector2, c: Vector2, p: Vector2) -> Vector3
godot/scripts/meet_stone.gd:441 static func _plane(v: PackedVector3Array, t: int, p: Vector2) -> float
godot/scripts/meet_stone.gd:448 static func cut_stairs(stairs: Array, R: Meets, li: int, half: float) -> Array
```

## godot/scripts/meets.gd
58.2 KB, 1394 lines. KA3 (27 Dec 2026, Adam's photos 09 to 22): one record of everything people walk on and of every place where two such things meet. Lane, piazza,
```
godot/scripts/meets.gd:41 static func ready() -> void
godot/scripts/meets.gd:46 func _init(field: PlotField, look := true) -> void
godot/scripts/meets.gd:56 func _ys() -> Array
godot/scripts/meets.gd:60 func _tilt(li: int) -> PackedFloat32Array
godot/scripts/meets.gd:67 static func key_of(field: PlotField) -> int
godot/scripts/meets.gd:78 func _note(box: Rect2, e: Array) -> void
godot/scripts/meets.gd:88 func _add(k: String, id, poly: PackedVector2Array, y: float, more := {}) -> int
godot/scripts/meets.gd:99 static func _strip(a: Vector2, way: Vector2, long: float, half: float) -> PackedVector2Array
godot/scripts/meets.gd:104 func _gather() -> void
godot/scripts/meets.gd:139 func _landing(at_: Vector2, out: Vector2, half: float, deck: float) -> float
godot/scripts/meets.gd:161 func _lane_raw(h: Array, p: Vector2) -> float
godot/scripts/meets.gd:166 func lane_y(n: int) -> float
godot/scripts/meets.gd:170 func number(id) -> int
godot/scripts/meets.gd:175 func y_of(n: int, p: Vector2, seg := -1) -> float
godot/scripts/meets.gd:199 static func _piece(pts: PackedVector2Array, p: Vector2) -> int
godot/scripts/meets.gd:211 func at(p: Vector2, but := -1) -> Array
godot/scripts/meets.gd:237 func _past_end(li: int, L: PackedVector2Array, p: Vector2) -> bool
godot/scripts/meets.gd:245 func paving_at(p: Vector2) -> int
godot/scripts/meets.gd:257 func comings() -> Array
godot/scripts/meets.gd:265 func comings_of(li: int) -> Array
godot/scripts/meets.gd:302 func inside(li: int) -> PackedInt32Array
godot/scripts/meets.gd:312 func lane_under(li: int, at_end: bool) -> Array
godot/scripts/meets.gd:330 static func _off(ring: PackedVector2Array, p: Vector2) -> float
godot/scripts/meets.gd:335 static func _near(ring: PackedVector2Array, p: Vector2) -> Vector2
godot/scripts/meets.gd:349 func _find() -> void
godot/scripts/meets.gd:359 func flights_of(isle := -1) -> Array
godot/scripts/meets.gd:364 func _flight(kind: String, of, top: Vector2, way: Vector2, half: float, long: float, y: float, y1: float, poly := PackedVector2Array()) -> void
godot/scripts/meets.gd:370 func _find_flights() -> void
godot/scripts/meets.gd:423 func _ramp(of, r: Dictionary) -> void
godot/scripts/meets.gd:433 func openings() -> Array
godot/scripts/meets.gd:438 func gates_of(n: int) -> Array
godot/scripts/meets.gd:443 func _find_openings() -> void
godot/scripts/meets.gd:483 func _ends(li: int) -> void
godot/scripts/meets.gd:492 func _open(a: int, b: int, at_: Vector2, way: Vector2, p: Vector2, q: Vector2, ya: float, yb: float, how: String, rank: int, slant := 90.0) -> Dictionary
godot/scripts/meets.gd:501 static func on_ring(ring: PackedVector2Array, p: Vector2, out: Vector2) -> Vector2
godot/scripts/meets.gd:511 static func _hit(side: PackedVector2Array, border: PackedVector2Array, closed: bool, else_: Vector2) -> Vector2
godot/scripts/meets.gd:531 func _tracks(li: int, i: int, go: int) -> Array
godot/scripts/meets.gd:551 func _lane_in(c: Dictionary) -> void
godot/scripts/meets.gd:588 func _side_lane(li: int, at_end: bool, lj: int, k: int) -> void
godot/scripts/meets.gd:629 static func _out_at(ring: PackedVector2Array, p: Vector2) -> Vector2
godot/scripts/meets.gd:644 static func _mouth(g: Dictionary, p: Vector2, off := 0.5) -> bool
godot/scripts/meets.gd:656 func blocks(n: int) -> Array
godot/scripts/meets.gd:689 func held(o: int, n: int, p: Vector2) -> bool
godot/scripts/meets.gd:707 static func _along(ring: PackedVector2Array, p: Vector2, far: float) -> Vector2
godot/scripts/meets.gd:731 func covers(li: int) -> Array
godot/scripts/meets.gd:770 func steps_under(li: int) -> Array
godot/scripts/meets.gd:803 func _passes(li: int, p: Vector2) -> bool
godot/scripts/meets.gd:812 func _stepped_at(li: int, p: Vector2) -> bool
godot/scripts/meets.gd:820 func over_steps(li: int) -> Array
godot/scripts/meets.gd:864 func _end_to_end(li: int, J: Array) -> bool
godot/scripts/meets.gd:871 func hides(c: Array, p: Vector2, y: float) -> bool
godot/scripts/meets.gd:877 func _over(c: Array, p: Vector2, y: float) -> bool
godot/scripts/meets.gd:888 func hidden(li: int, p: Vector2, y: float) -> bool
godot/scripts/meets.gd:894 func tail(li: int, at_end: bool) -> Dictionary
godot/scripts/meets.gd:917 func _bend(li: int, i: int, J: Array) -> Dictionary
godot/scripts/meets.gd:939 func crack(li: int, at_end: bool) -> PackedVector2Array
godot/scripts/meets.gd:961 func _joined_end(li: int, at_end: bool) -> bool
godot/scripts/meets.gd:969 func _beside_end(li: int, at_end: bool) -> void
godot/scripts/meets.gd:1013 func _way_off(o: Array, p: Vector2) -> Vector2
godot/scripts/meets.gd:1020 func code_at(n: int, p: Vector2, out: Vector2, y := NAN) -> Array
godot/scripts/meets.gd:1051 func cut(n: int, line: PackedVector2Array, closed := false, ys := PackedFloat32Array()) -> Array
godot/scripts/meets.gd:1105 static func _piece_on(pts: PackedVector2Array, codes: PackedInt32Array, others: PackedInt32Array, p: Vector2, c: Array) -> void
godot/scripts/meets.gd:1112 func _corners(n: int, R: Array, closed: bool, turn: float) -> void
godot/scripts/meets.gd:1166 func _scraps(R: Array, closed: bool) -> void
godot/scripts/meets.gd:1193 func _own(n: int, p: Vector2) -> bool
godot/scripts/meets.gd:1205 func edges(n: int) -> Array
godot/scripts/meets.gd:1237 func _beside(n: int) -> Array
godot/scripts/meets.gd:1253 func _box(n: int) -> Rect2
godot/scripts/meets.gd:1260 func _content(n: int) -> int
godot/scripts/meets.gd:1272 static func _numbered(E: Array, near: Array, away: bool) -> Array
godot/scripts/meets.gd:1281 func edge_key(n: int) -> int
godot/scripts/meets.gd:1301 static func trial(base, L: Dictionary, rims: Dictionary)
godot/scripts/meets.gd:1335 func opened(ys: PackedFloat32Array, tilt: PackedFloat32Array) -> Array
godot/scripts/meets.gd:1349 func catch(p: Vector2, from := Vector2.INF, sites := []) -> Dictionary
```

## godot/scripts/mesh_builder.gd
10.6 KB, 284 lines. Collects triangles per material name and turns them into one ArrayMesh.
```
godot/scripts/mesh_builder.gd:11 func _s(mat: String) -> Dictionary
godot/scripts/mesh_builder.gd:21 func merge(o: MeshBuilder) -> void
godot/scripts/mesh_builder.gd:32 func tri(mat: String, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col := Color.WHITE, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO) -> void
godot/scripts/mesh_builder.gd:54 func tri3(mat: String, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ca := Color.WHITE, cb := Color.WHITE, cc := Color.WHITE) -> void
godot/scripts/mesh_builder.gd:67 func quad(mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col := Color.WHITE, uvs: Array = []) -> void
godot/scripts/mesh_builder.gd:78 func box(mat: String, center: Vector3, size: Vector3, basis := Basis.IDENTITY, col := Color.WHITE) -> void
godot/scripts/mesh_builder.gd:95 func bbox(mat: String, center: Vector3, size: Vector3, basis := Basis.IDENTITY, col := Color.WHITE, bevel := 0.03) -> void
godot/scripts/mesh_builder.gd:131 func taper(mat: String, base_center: Vector3, bottom: Vector2, top: Vector2, height: float, basis := Basis.IDENTITY, col := Color.WHITE, top_shift := Vector3.ZERO) -> void
godot/scripts/mesh_builder.gd:155 func lathe(mat: String, center: Vector3, profile: Array, segs := 16, col := Color.WHITE, squash := Vector2.ONE) -> void
godot/scripts/mesh_builder.gd:160 func _lathe(mat: String, center: Vector3, profile: Array, segs: int, col: Color, squash: Vector2) -> void
godot/scripts/mesh_builder.gd:187 func blob(mat: String, center: Vector3, radius: Vector3, col := Color.WHITE, rng: RandomNumberGenerator = null, segs := 7, rings := 5) -> void
godot/scripts/mesh_builder.gd:192 func _blob(mat: String, center: Vector3, radius: Vector3, col: Color, rng: RandomNumberGenerator, segs: int, rings: int) -> void
godot/scripts/mesh_builder.gd:225 func rock(mat: String, center: Vector3, radius: Vector3, col: Color, rng: RandomNumberGenerator, wet_y := -99.0, basis := Basis.IDENTITY) -> void
godot/scripts/mesh_builder.gd:262 func commit(mats: Dictionary) -> ArrayMesh
```

## godot/scripts/mooring.gd
49.0 KB, 1138 lines. M1 (stone and quay run): the harbour master's eyes and hands. Gathers a town's boats, docks, beaches and water for
```
godot/scripts/mooring.gd:22 func _init(field: PlotField) -> void
godot/scripts/mooring.gd:27 func spot(key: String) -> Dictionary
godot/scripts/mooring.gd:31 static func size_of(kind: String) -> Vector2
godot/scripts/mooring.gd:37 static func _boat(key: String, kind: String, town: int, from: Vector2, drop: Vector2, reach := INF, ramp := false) -> Dictionary
godot/scripts/mooring.gd:42 static func _cargo(key: String, kind: String, town: int, from: Vector2, drop: Vector2) -> Dictionary
godot/scripts/mooring.gd:50 func boats() -> Array
godot/scripts/mooring.gd:101 func _drop(hid: String, h: Dictionary) -> Vector2
godot/scripts/mooring.gd:118 func ahead(breathe: Callable) -> bool
godot/scripts/mooring.gd:143 func _new_ground(g: String) -> void
godot/scripts/mooring.gd:153 func places_ahead(breathe: Callable) -> bool
godot/scripts/mooring.gd:209 func _places_sig(list: Array, g: String) -> String
godot/scripts/mooring.gd:216 func _kept() -> Dictionary
godot/scripts/mooring.gd:226 func known() -> bool
godot/scripts/mooring.gd:234 func changed() -> bool
godot/scripts/mooring.gd:239 func rename(was: String, now: String) -> void
godot/scripts/mooring.gd:247 func refresh() -> bool
godot/scripts/mooring.gd:290 func put_aside(list: Array) -> void
godot/scripts/mooring.gd:305 func world() -> Dictionary
godot/scripts/mooring.gd:312 func room_words(hs) -> String
godot/scripts/mooring.gd:332 static func _on_land(h: Dictionary) -> bool
godot/scripts/mooring.gd:338 func hosts() -> Array
godot/scripts/mooring.gd:350 func _harbour_sig(tid: int) -> String
godot/scripts/mooring.gd:359 func _ground() -> String
godot/scripts/mooring.gd:370 func _stands(h: Dictionary) -> bool
godot/scripts/mooring.gd:374 func _solid_things() -> Array
godot/scripts/mooring.gd:414 func _centres(tid: int) -> Array
godot/scripts/mooring.gd:439 func visited(tid: int) -> void
godot/scripts/mooring.gd:447 func beach(tid: int) -> Array
godot/scripts/mooring.gd:454 func _find_beach(tid: int, breathe: Callable) -> void
godot/scripts/mooring.gd:498 func _free_beach(at: Vector2, d: Vector2) -> bool
godot/scripts/mooring.gd:513 func buoys(tid: int, big: bool) -> Array
godot/scripts/mooring.gd:520 func _find_buoys(tid: int, big: bool, breathe: Callable) -> void
godot/scripts/mooring.gd:577 static func boxed(poly: PackedVector2Array) -> Array
godot/scripts/mooring.gd:584 static func within(list: Array, p: Vector2) -> bool
godot/scripts/mooring.gd:593 func day_of(key: String, pick: int) -> Dictionary
godot/scripts/mooring.gd:603 func day_slowly(key: String, pick: int, breathe: Callable) -> Dictionary
godot/scripts/mooring.gd:692 static func backs_off_first(way: PackedVector2Array, first: Vector2, turn: Vector2, deep: Callable) -> PackedVector2Array
godot/scripts/mooring.gd:724 static func rock_in_turn(p: Vector2, from: Vector2) -> bool
godot/scripts/mooring.gd:737 func _fished(key: String, from: Vector2, plan: Dictionary) -> bool
godot/scripts/mooring.gd:755 func _in_way(key: String, from: Vector2, plan: Dictionary, goods: Array) -> bool
godot/scripts/mooring.gd:766 static func _beside(way: PackedVector2Array, p: Vector2) -> bool
godot/scripts/mooring.gd:775 func course(id: int, a: Dictionary, b: Dictionary) -> PackedVector2Array
godot/scripts/mooring.gd:791 func course_to(key: String, a: Dictionary, b: Vector2) -> PackedVector2Array
godot/scripts/mooring.gd:799 func from_berth(sp: Dictionary, b: Vector2) -> PackedVector2Array
godot/scripts/mooring.gd:803 func _lead(sp: Dictionary) -> PackedVector2Array
godot/scripts/mooring.gd:812 func _off(sp: Dictionary) -> Vector2
godot/scripts/mooring.gd:817 func _leg(a: Dictionary, b: Vector2) -> PackedVector2Array
godot/scripts/mooring.gd:829 func _round_docks(c: PackedVector2Array, start: int) -> PackedVector2Array
godot/scripts/mooring.gd:859 func round_boats(c: PackedVector2Array, own: Array) -> PackedVector2Array
godot/scripts/mooring.gd:906 func heading(c: PackedVector2Array, at: Vector2, head: Vector2, st: String, a: Dictionary, b: Dictionary) -> Vector2
godot/scripts/mooring.gd:923 func _seaward(p: Vector2) -> Vector2
godot/scripts/mooring.gd:946 func _mats() -> void
godot/scripts/mooring.gd:961 func big_toss(boat: Node3D, sp: Dictionary) -> BigToss
godot/scripts/mooring.gd:982 func tie(boat: Node3D, sp: Dictionary) -> void
godot/scripts/mooring.gd:1046 func _rope(st: SurfaceTool, a: Vector3, inv: Transform3D, tied: Vector3, k: float, aboard := false) -> void
godot/scripts/mooring.gd:1066 func draw_buoys(parent: Node3D) -> void
godot/scripts/mooring.gd:1107 func ride(sea: Sea) -> void
```

## godot/scripts/movers.gd
18.7 KB, 368 lines. Follow-on D (v1.154): placeholder movers. Rules only (no drawing): which trips happen in a day,
```
godot/scripts/movers.gd:15 static func ready() -> void
godot/scripts/movers.gd:21 static func step_pace(by: int) -> void
godot/scripts/movers.gd:32 static func speed_of(kind: String) -> float
godot/scripts/movers.gd:38 static func secs(hour: float) -> float
godot/scripts/movers.gd:52 static func route(hh: Households, a: Vector2, b: Vector2, max_grade := -1.0) -> PackedVector2Array
godot/scripts/movers.gd:101 static func _fine(p: PackedVector2Array, step := 0.6) -> PackedVector2Array
godot/scripts/movers.gd:114 static func _round_the_well(hh: Households, home: Vector2, well: Vector2, p: PackedVector2Array) -> PackedVector2Array
godot/scripts/movers.gd:146 static func _trip(kind: String, path: PackedVector2Array, start: float, stay: float, short := 0.0) -> Dictionary
godot/scripts/movers.gd:157 static func _fit(t: Dictionary, go: float, home: float) -> void
godot/scripts/movers.gd:189 static func efforts(cum: PackedFloat32Array, ys: PackedFloat32Array) -> Dictionary
godot/scripts/movers.gd:211 static func climbs(t: Dictionary) -> void
godot/scripts/movers.gd:220 static func _read(a: PackedFloat32Array, b: PackedFloat32Array, x: float) -> float
godot/scripts/movers.gd:226 static func go_of(t: Dictionary) -> float
godot/scripts/movers.gd:230 static func home_of(t: Dictionary) -> float
godot/scripts/movers.gd:236 static func along(cum: PackedFloat32Array, effort: PackedFloat32Array, far: float, e: float, all: float, back: bool) -> float
godot/scripts/movers.gd:245 static func day_way(hh: Households, a: Vector2, b: Vector2, grade: float) -> PackedVector2Array
godot/scripts/movers.gd:261 static func day(hh: Households, houses: Array, sellers: Array, seed: int, gatherers := [], cache := {}, asked = null) -> Array
godot/scripts/movers.gd:313 static func where(t: Dictionary, now: float) -> Dictionary
godot/scripts/movers.gd:355 static func carries(t: Dictionary, w: Dictionary, now: float) -> Array
```

## godot/scripts/movers_view.gd
34.2 KB, 763 lines. Follow-on D (v1.154): draws the movers (Movers has the rules): people, mules and carts (made by tools/bake_people.gd), one
```
godot/scripts/movers_view.gd:24 func _ready() -> void
godot/scripts/movers_view.gd:90 func _put(kind: String, f: int, where: Transform3D, look: Color, far: bool, seen := 1.0) -> void
godot/scripts/movers_view.gd:98 func _put_in(i: int, where: Transform3D, look: Color, seen := 1.0) -> void
godot/scripts/movers_view.gd:111 func _room_for_all() -> void
godot/scripts/movers_view.gd:122 func _all_put() -> bool
godot/scripts/movers_view.gd:157 func dress(w: Walker, tall_too: bool) -> void
godot/scripts/movers_view.gd:176 func _walkers_of_trips() -> void
godot/scripts/movers_view.gd:209 func look_out() -> void
godot/scripts/movers_view.gd:224 func due(w: Walker) -> bool
godot/scripts/movers_view.gd:234 func _outside(w: Walker) -> bool
godot/scripts/movers_view.gd:243 func placed(w: Walker) -> void
godot/scripts/movers_view.gd:263 func _draw_walker(w: Walker, n: int, good: String, near_sq: float, cart_n: int) -> void
godot/scripts/movers_view.gd:289 func sway(at: Transform3D, f: int, on_: float) -> Transform3D
godot/scripts/movers_view.gd:300 func _moment(kind: String, still: bool, steps: float) -> Array
godot/scripts/movers_view.gd:308 func _drawn(what: String, mesh: Mesh, mat: Material) -> MultiMeshInstance3D
godot/scripts/movers_view.gd:330 func _build() -> void
godot/scripts/movers_view.gd:531 func _room(path: PackedVector2Array, half: float, walls: Dictionary) -> Array
godot/scripts/movers_view.gd:584 func _process(_delta: float) -> void
godot/scripts/movers_view.gd:590 func _walk_all(_delta: float) -> void
godot/scripts/movers_view.gd:716 func _people_shots(dir: String) -> void
godot/scripts/movers_view.gd:762 func counts() -> Dictionary
```

## godot/scripts/music.gd
5.7 KB, 188 lines. N12: a few old recordings, one at a time with minutes of quiet between, soft at both ends, silent while the game is paused.
```
godot/scripts/music.gd:25 func _init() -> void
godot/scripts/music.gd:44 func _exit_tree() -> void
godot/scripts/music.gd:49 func set_on(v: bool) -> void
godot/scripts/music.gd:56 func set_volume(v: float) -> void
godot/scripts/music.gd:62 func _keep() -> void
godot/scripts/music.gd:66 func count() -> int
godot/scripts/music.gd:70 func file_of(i: int) -> String
godot/scripts/music.gd:74 func is_in(i: int) -> bool
godot/scripts/music.gd:79 func skip() -> void
godot/scripts/music.gd:87 func remove(i: int) -> void
godot/scripts/music.gd:95 func put_back(i: int) -> void
godot/scripts/music.gd:102 func play(i: int) -> void
godot/scripts/music.gd:113 static func kept() -> Dictionary
godot/scripts/music.gd:118 static func keep(what: Dictionary) -> void
godot/scripts/music.gd:126 func _process(delta: float) -> void
godot/scripts/music.gd:131 func step(delta: float, paused: bool) -> void
godot/scripts/music.gd:150 func _start(any := false) -> void
godot/scripts/music.gd:172 func over() -> void
godot/scripts/music.gd:179 func gain(pos: float, length: float) -> float
godot/scripts/music.gd:184 func _loudness() -> void
```

## godot/scripts/music_screen.gd
8.2 KB, 231 lines. DEMO-MUSIC1: what the music shows. When a piece begins, its name and composer fade in at the bottom left, stay a few
```
godot/scripts/music_screen.gd:20 func setup(u: GameUI, m: Music, sw: CheckButton, menu_row: HBoxContainer) -> void
godot/scripts/music_screen.gd:48 func _now_playing() -> void
godot/scripts/music_screen.gd:87 func _small(parent: Control, id: String, tip: String, action: Callable) -> Button
godot/scripts/music_screen.gd:95 func _began(i: int) -> void
godot/scripts/music_screen.gd:106 func _process(delta: float) -> void
godot/scripts/music_screen.gd:129 func _library() -> void
godot/scripts/music_screen.gd:150 func _fill() -> void
godot/scripts/music_screen.gd:204 func _draw_skip(b: Button) -> void
godot/scripts/music_screen.gd:212 func _draw_cross(b: Button) -> void
godot/scripts/music_screen.gd:219 func _draw_play(b: Button) -> void
godot/scripts/music_screen.gd:225 func _draw_list(b: Button) -> void
```

## godot/scripts/neighbour_town.gd
10.9 KB, 304 lines. NEIGH1, the look (30 Dec 2026): the neighbour town across the water. A picture of a town, not a town: no rule of the game reads any of it, nobody lives there, it
```
godot/scripts/neighbour_town.gd:28 static func ready() -> void
godot/scripts/neighbour_town.gd:34 static func can_be() -> bool
godot/scripts/neighbour_town.gd:41 static func on() -> bool
godot/scripts/neighbour_town.gd:46 static func switched(main: Node3D) -> void
godot/scripts/neighbour_town.gd:55 static func at() -> Vector2
godot/scripts/neighbour_town.gd:61 static func floor_at(x: float, z: float) -> float
godot/scripts/neighbour_town.gd:67 static func start(main: Node3D) -> void
godot/scripts/neighbour_town.gd:79 func _piece(T: Dictionary, what: String, parent: Node3D, shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) -> MeshInstance3D
godot/scripts/neighbour_town.gd:94 func _paint(key: String, T: Dictionary) -> Material
godot/scripts/neighbour_town.gd:135 func _range(n: GeometryInstance3D, from: float, to: float) -> void
godot/scripts/neighbour_town.gd:140 func _build() -> void
godot/scripts/neighbour_town.gd:178 func _trees() -> void
godot/scripts/neighbour_town.gd:196 func _lamps(bulbs: PackedVector3Array) -> void
godot/scripts/neighbour_town.gd:229 func _light(p: Vector3, reach: float, how: float) -> void
godot/scripts/neighbour_town.gd:248 func _moor(live: bool) -> void
godot/scripts/neighbour_town.gd:267 func _exit_tree() -> void
godot/scripts/neighbour_town.gd:272 func _process(_d: float) -> void
```

## godot/scripts/net_show.gd
22.2 KB, 497 lines. H2: draws the man of a fishing gozzo while he throws his round net and hauls it in, the net itself, the drops, the rings on the water, the fish
```
godot/scripts/net_show.gd:51 static func ready() -> void
godot/scripts/net_show.gd:103 static func reset() -> void
godot/scripts/net_show.gd:108 static func _colour(a: Array) -> Color
godot/scripts/net_show.gd:113 static func rig(boat: Node3D, crew: GozzoNew, place: int) -> NetShow
godot/scripts/net_show.gd:148 func ashore() -> void
godot/scripts/net_show.gd:158 func take_over(was: NetShow) -> void
godot/scripts/net_show.gd:166 static func tick(seconds: float) -> void
godot/scripts/net_show.gd:173 static func ring_at(boat: Node3D, where: Vector2, wide: float, strong: float) -> void
godot/scripts/net_show.gd:180 func go(state: String, left: float, settled: bool, seconds: float) -> bool
godot/scripts/net_show.gd:192 func _splash(from: float, to: float) -> void
godot/scripts/net_show.gd:204 func _ring(where: Vector2, wide: float, strong: float, first := Vector2.ZERO, shape := Vector4.ZERO) -> void
godot/scripts/net_show.gd:214 static func feed(sea: Sea, eye: Vector3) -> void
godot/scripts/net_show.gd:262 static func moment(t: float) -> Array
godot/scripts/net_show.gd:310 static func _curve(a: PackedFloat32Array, t: float) -> float
godot/scripts/net_show.gd:316 func put(out: float, dip := Vector2.ZERO) -> void
godot/scripts/net_show.gd:325 func _handle() -> void
godot/scripts/net_show.gd:340 func _draw() -> void
godot/scripts/net_show.gd:387 static func _landed(t: float) -> float
godot/scripts/net_show.gd:393 func behind() -> bool
godot/scripts/net_show.gd:398 func _look_round() -> void
godot/scripts/net_show.gd:421 func place(t: Transform3D, state: String, seconds: float) -> Transform3D
godot/scripts/net_show.gd:469 func ride(sea: Sea) -> void
```

## godot/scripts/net_throw.gd
8.8 KB, 232 lines. H2: when the man in a fishing gozzo gets up, throws his round net, hauls it in and sits down again. Rules only: nothing here draws
```
godot/scripts/net_throw.gd:28 static func ready() -> void
godot/scripts/net_throw.gd:33 static func on() -> bool
godot/scripts/net_throw.gd:37 func _init(place: int, when: Dictionary) -> void
godot/scripts/net_throw.gd:49 func ashore() -> void
godot/scripts/net_throw.gd:59 func comes(left: float, stay: float) -> bool
godot/scripts/net_throw.gd:64 func busy() -> bool
godot/scripts/net_throw.gd:69 func wet() -> bool
godot/scripts/net_throw.gd:74 func need(throws: int, r: float) -> float
godot/scripts/net_throw.gd:79 func fits(left: float) -> int
godot/scripts/net_throw.gd:86 func _moves(throws: int) -> float
godot/scripts/net_throw.gd:90 func _throw() -> float
godot/scripts/net_throw.gd:94 func _oars() -> float
godot/scripts/net_throw.gd:99 static func fish() -> float
godot/scripts/net_throw.gd:106 func go(fishing: bool, left: float, settled: bool, seconds: float) -> void
godot/scripts/net_throw.gd:146 func _sit() -> void
godot/scripts/net_throw.gd:153 func _fastest() -> float
godot/scripts/net_throw.gd:157 func _start(left: float) -> void
godot/scripts/net_throw.gd:165 func _plan(left: float) -> void
godot/scripts/net_throw.gd:191 func _gap(mine: float) -> float
godot/scripts/net_throw.gd:203 func until_throw() -> float
godot/scripts/net_throw.gd:209 func _hurries(todo: float, left: float) -> float
godot/scripts/net_throw.gd:213 func _speed(left: float) -> float
```

## godot/scripts/new_game.gd
15.2 KB, 216 lines. A3 (v1.342): the ONE list of what a new game clears. "New game" in the Menu runs through it (start), and loading a save clears the same
```
godot/scripts/new_game.gd:16 static func forget() -> void
godot/scripts/new_game.gd:112 static func strip(f: PlotField) -> void
godot/scripts/new_game.gd:190 static func remember(f: PlotField) -> void
godot/scripts/new_game.gd:196 static func start(f: PlotField) -> void
godot/scripts/new_game.gd:215 static func _copy(v)
```

## godot/scripts/new_time.gd
6.5 KB, 172 lines. The new way time works (roofs and shadows run, T section; data/time.json). Rules only. Behind one switch:
```
godot/scripts/new_time.gd:13 static func ready() -> void
godot/scripts/new_time.gd:35 static func _day() -> Dictionary
godot/scripts/new_time.gd:48 static func real_at(hour: float, d := {}) -> float
godot/scripts/new_time.gd:59 static func hour_at(real: float, d := {}) -> float
godot/scripts/new_time.gd:69 static func trip_hours(eff: float, who: String, t: float) -> float
godot/scripts/new_time.gd:77 static func frac(left: float, arrive: float, hour: float) -> float
godot/scripts/new_time.gd:85 static func month(day: int) -> Dictionary
godot/scripts/new_time.gd:95 static func month_words(day: int) -> String
godot/scripts/new_time.gd:107 static func weekly(t: String) -> String
godot/scripts/new_time.gd:127 static func weekly_tree(root: Node) -> void
godot/scripts/new_time.gd:152 static func foods() -> Array
godot/scripts/new_time.gd:161 static func goods() -> Array
godot/scripts/new_time.gd:166 static func all_live() -> bool
```

## godot/scripts/news.gd
2.0 KB, 61 lines. AHOY1 (30 Dec 2026): good news that waits for a click. Rules only: what there is to tell, where it is and since which day; news_buttons.gd draws it. Numbers and kinds: data/news.json.
```
godot/scripts/news.gd:12 static func ready() -> void
godot/scripts/news.gd:18 static func tell(kind: String, key: String, at: Vector2, line := "") -> void
godot/scripts/news.gd:26 static func has(key: String) -> bool
godot/scripts/news.gd:31 static func say(key: String, line: String) -> void
godot/scripts/news.gd:37 static func drop(key: String) -> void
godot/scripts/news.gd:43 static func tidy() -> void
godot/scripts/news.gd:49 static func reset() -> void
godot/scripts/news.gd:54 static func to_save() -> Array
godot/scripts/news.gd:59 static func from_save(d) -> void
```

## godot/scripts/news_buttons.gd
9.1 KB, 273 lines. AHOY1 (30 Dec 2026; Adam: "If land sighted, get land ahoy or similar alert (like whiskerwood red flag alert, but maybe a green flag alert or telescope icon alert or ship sail)"): each piece of good news in
```
godot/scripts/news_buttons.gd:18 static func start(game_ui) -> void
godot/scripts/news_buttons.gd:24 func _init() -> void
godot/scripts/news_buttons.gd:30 func _ready() -> void
godot/scripts/news_buttons.gd:43 func _exit_tree() -> void
godot/scripts/news_buttons.gd:49 func _sound(n: String) -> AudioStream
godot/scripts/news_buttons.gd:55 func _picture(n: String) -> Texture2D
godot/scripts/news_buttons.gd:61 func _process(delta: float) -> void
godot/scripts/news_buttons.gd:99 func _bell(K: Dictionary) -> void
godot/scripts/news_buttons.gd:109 func _loudness() -> void
godot/scripts/news_buttons.gd:118 func _row(e: Dictionary) -> void
godot/scripts/news_buttons.gd:170 func go(key: String) -> void
godot/scripts/news_buttons.gd:177 func _fly(to: Vector2, dist: Array) -> void
godot/scripts/news_buttons.gd:196 func _size() -> Vector2
godot/scripts/news_buttons.gd:204 func _spot(where: String, s: Vector2) -> Rect2
godot/scripts/news_buttons.gd:212 func _place() -> void
godot/scripts/news_buttons.gd:245 func _free(r: Rect2, over: Array) -> bool
godot/scripts/news_buttons.gd:252 func covers() -> Array
godot/scripts/news_buttons.gd:265 func _gather(n: Node, out: Array) -> void
```

## godot/scripts/night_sky.gd
3.7 KB, 70 lines. N41 (28 Dec 2026): the night sky: its blue, the stars, the Milky Way and how they turn. Numbers in data/night_sky.json; drawn by shaders/sky.gdshader.
```
godot/scripts/night_sky.gd:12 static func ready(mat: ShaderMaterial, tilt: float) -> void
godot/scripts/night_sky.gd:33 static func _colour(a: Array) -> Color
godot/scripts/night_sky.gd:38 static func hour(due: Dictionary, time_h: float, night: float) -> void
godot/scripts/night_sky.gd:49 static func _from_midnight(time_h: float) -> float
godot/scripts/night_sky.gd:54 static func turned(time_h: float) -> float
godot/scripts/night_sky.gd:59 static func into_stars(turn: float) -> Quaternion
godot/scripts/night_sky.gd:64 static func tick(time_h: float, delta: float) -> void
```

## godot/scripts/number_spread.gd
5.9 KB, 138 lines. X4 (25 Dec 2026): the numbers over places, boats and carriers never cover each other: one that would is moved up. Rules only, on the screen's
```
godot/scripts/number_spread.gd:18 static func places(items: Array, apart: float, soft: float, low := {}) -> Dictionary
godot/scripts/number_spread.gd:22 static func _from_below(items: Array, low: Dictionary) -> Array
godot/scripts/number_spread.gd:31 static func _stack(items: Array, order: Array, apart: float, soft: float) -> Dictionary
godot/scripts/number_spread.gd:68 func step(items: Array, delta: float, C: Dictionary, big := 1.0) -> Dictionary
godot/scripts/number_spread.gd:120 static func _middle(a: PackedFloat32Array) -> float
godot/scripts/number_spread.gd:129 static func covered(items: Array, up: Dictionary) -> int
```

## godot/scripts/on_quay.gd
16.8 KB, 345 lines. KA9 (28 Dec 2026): a placed building on a quay. It stands flat on the paving, wholly on it, its door towards the paving, and leaves free what the quay is for: the water's
```
godot/scripts/on_quay.gd:11 static func ready() -> void
godot/scripts/on_quay.gd:23 static func reset() -> void
godot/scripts/on_quay.gd:28 static func knows(kind: String) -> bool
godot/scripts/on_quay.gd:34 static func under(f: PlotField, kind: String, p: Vector2) -> Dictionary
godot/scripts/on_quay.gd:44 static func room(kind: String) -> Array
godot/scripts/on_quay.gd:60 static func rect(at: Vector2, R: Array, yaw: float, more := 0.0) -> PackedVector2Array
godot/scripts/on_quay.gd:68 static func _door(kind: String, R: Array) -> Array
godot/scripts/on_quay.gd:75 static func has_door(s: Dictionary) -> bool
godot/scripts/on_quay.gd:80 static func door(s: Dictionary) -> Array
godot/scripts/on_quay.gd:91 static func _step(D: Array) -> PackedVector2Array
godot/scripts/on_quay.gd:99 static func fit(f: PlotField, kind: String, p: Vector2, turn: int, rest := 0.0) -> Dictionary
godot/scripts/on_quay.gd:154 static func _too_big(kind: String, R: Array) -> String
godot/scripts/on_quay.gd:159 static func _roomy(K: Dictionary, p: Vector2, L: Array, R: Array, face: float) -> bool
godot/scripts/on_quay.gd:169 static func _why(K: Dictionary, kind: String, at: Vector2, R: Array, yaw: float) -> String
godot/scripts/on_quay.gd:191 static func _shuts(f: PlotField, K: Dictionary, kind: String, at: Vector2, R: Array, yaw: float) -> String
godot/scripts/on_quay.gd:203 static func keeps(f: PlotField, q: Dictionary) -> Dictionary
godot/scripts/on_quay.gd:287 static func _edge(K: Dictionary, p: Vector2) -> Array
godot/scripts/on_quay.gd:301 static func _nearest(p: Vector2, poly: PackedVector2Array) -> Vector2
godot/scripts/on_quay.gd:313 static func at_head(f: PlotField, q: Dictionary, top: Vector2, way: Vector2, half: float) -> bool
godot/scripts/on_quay.gd:324 static func half_on(f: PlotField, kind: String, own: Array) -> String
godot/scripts/on_quay.gd:337 static func warning(f: PlotField, kind: String, q: Dictionary) -> String
```

## godot/scripts/one_day.gd
20.6 KB, 470 lines. DAY1 (29 Dec 2026): one person's day: who somebody on the lanes is, what they are doing at this moment, and their day so far. Rules only: no nodes, and nothing here is asked by any other rule. It only reads;
```
godot/scripts/one_day.gd:16 static func ready() -> void
godot/scripts/one_day.gd:22 static func forget() -> void
godot/scripts/one_day.gd:27 static func note(T: Dictionary, ld: Dictionary) -> void
godot/scripts/one_day.gd:36 static func _of(tid: int, id: String) -> Array
godot/scripts/one_day.gd:46 static func note_late(P: Dictionary, ld: Dictionary) -> void
godot/scripts/one_day.gd:61 static func owner(f, id: String) -> Dictionary
godot/scripts/one_day.gd:83 static func by_name(f, tid: int, id: String, a: float, b: float) -> Dictionary
godot/scripts/one_day.gd:88 static func boat_house(o: Dictionary) -> String
godot/scripts/one_day.gd:93 static func may_be_crew(id: String) -> bool
godot/scripts/one_day.gd:97 static func _crew(f, id: String, o: Dictionary, a: float, b: float) -> String
godot/scripts/one_day.gd:104 static func crew_at(f, P: Dictionary, hour: float) -> String
godot/scripts/one_day.gd:108 static func by_walk(f, t: Dictionary) -> Dictionary
godot/scripts/one_day.gd:114 static func why_of(t: Dictionary) -> String
godot/scripts/one_day.gd:118 static func _house_at(f, p: Vector2) -> Dictionary
godot/scripts/one_day.gd:131 static func same(a: Dictionary, b: Dictionary) -> bool
godot/scripts/one_day.gd:138 static func lives(f, P: Dictionary) -> bool
godot/scripts/one_day.gd:149 static func who(f, P: Dictionary) -> String
godot/scripts/one_day.gd:171 static func _number(n: int) -> String
godot/scripts/one_day.gd:184 static func now(f, P: Dictionary, hour: float) -> Dictionary
godot/scripts/one_day.gd:189 static func _walks(f, P: Dictionary) -> Dictionary
godot/scripts/one_day.gd:198 static func _trip_words(f, P: Dictionary) -> Dictionary
godot/scripts/one_day.gd:207 static func _stall_at(f, p: Vector2) -> String
godot/scripts/one_day.gd:218 static func _named(f, P: Dictionary, hour: float) -> Dictionary
godot/scripts/one_day.gd:278 static func _daylight(hour: float) -> bool
godot/scripts/one_day.gd:283 static func _is_mine(f, P: Dictionary, ld: Dictionary, back: bool) -> bool
godot/scripts/one_day.gd:292 static func _is_home(P: Dictionary, place: String, T: Dictionary, f) -> bool
godot/scripts/one_day.gd:307 static func _with_load(f, P: Dictionary, ld: Dictionary, out: Dictionary) -> Dictionary
godot/scripts/one_day.gd:325 static func _boat(f, P: Dictionary) -> Dictionary
godot/scripts/one_day.gd:355 static func place(f, key: String, tid: int, P := {}) -> String
godot/scripts/one_day.gd:363 static func good_name(g: String) -> String
godot/scripts/one_day.gd:368 static func goods(items: Array) -> String
godot/scripts/one_day.gd:377 static func _list(all: PackedStringArray) -> String
godot/scripts/one_day.gd:383 static func _say(text: String, W: Dictionary) -> String
godot/scripts/one_day.gd:394 static func line(f, P: Dictionary, S: Dictionary, first: bool) -> String
godot/scripts/one_day.gd:399 static func HomeFacts_cap(s: String) -> String
godot/scripts/one_day.gd:404 static func so_far(f, P: Dictionary, hour: float) -> Array
godot/scripts/one_day.gd:441 static func _loads_done(f, P: Dictionary, legs: Array, hour: float, all: Array) -> void
```

## godot/scripts/one_day_roofs.gd
10.0 KB, 256 lines. DAY1 (29 Dec 2026): how high everything is around somebody the camera goes with: houses to their ridge, buildings to their top, the ground and the sea. Only sums, no drawing: a map of small squares, each worked
```
godot/scripts/one_day_roofs.gd:14 func _init(field) -> void
godot/scripts/one_day_roofs.gd:23 func look() -> bool
godot/scripts/one_day_roofs.gd:62 func rise(dt: float) -> void
godot/scripts/one_day_roofs.gd:70 func _stands(poly: PackedVector2Array, top: Array, drawn: Node3D = null) -> void
godot/scripts/one_day_roofs.gd:82 func _at(x: float, z: float) -> Vector2
godot/scripts/one_day_roofs.gd:105 func _drawn_top(n, p: Vector2) -> float
godot/scripts/one_day_roofs.gd:131 func covered(p: Vector3) -> bool
godot/scripts/one_day_roofs.gd:136 func inside(p: Vector3, by := 0.0) -> bool
godot/scripts/one_day_roofs.gd:141 static func _dir(yaw: float, pitch: float) -> Vector3
godot/scripts/one_day_roofs.gd:146 func arm(aim: Vector3, yaw: float, pitch: float, dist: float) -> float
godot/scripts/one_day_roofs.gd:163 func best(aim: Vector3, yaw: float, pitch: float, dist: float, side := 0.0, sides := true) -> Array
godot/scripts/one_day_roofs.gd:186 func over(p: Vector3, up: float) -> float
godot/scripts/one_day_roofs.gd:196 func out(aim: Vector3, yaw: float, pitch: float, far: float) -> float
godot/scripts/one_day_roofs.gd:209 func open_by(aim: Vector3, yaw: float, pitch: float, far: float, by := 0.2, wide := 0.0) -> Array
godot/scripts/one_day_roofs.gd:222 func tight(p: Vector3, by: float, wide: float) -> bool
godot/scripts/one_day_roofs.gd:227 func sees(eye: Vector3, p: Vector3) -> bool
godot/scripts/one_day_roofs.gd:243 func before(p: Vector2, field) -> Vector3
```

## godot/scripts/one_day_view.gd
34.0 KB, 907 lines. DAY1 (29 Dec 2026): the camera that goes along with somebody, the line at the foot of the picture with their day so far over it, and the click that begins it. Who it is and what is true of them: one_day.gd.
```
godot/scripts/one_day_view.gd:55 func _init(field_ = null) -> void
godot/scripts/one_day_view.gd:63 static func C() -> Dictionary
godot/scripts/one_day_view.gd:68 func forget() -> void
godot/scripts/one_day_view.gd:75 func on() -> bool
godot/scripts/one_day_view.gd:82 func under(pos: Vector2) -> Dictionary
godot/scripts/one_day_view.gd:132 func _close(at: Vector3, pos: Vector2, cam: Camera3D) -> bool
godot/scripts/one_day_view.gd:140 func click(pos: Vector2) -> bool
godot/scripts/one_day_view.gd:149 func person(it: Dictionary) -> Dictionary
godot/scripts/one_day_view.gd:158 func points(pos: Vector2) -> void
godot/scripts/one_day_view.gd:166 func _exit_tree() -> void
godot/scripts/one_day_view.gd:170 func _cursor(hand: bool) -> void
godot/scripts/one_day_view.gd:178 func follow(P: Dictionary) -> void
godot/scripts/one_day_view.gd:213 func let_go() -> bool
godot/scripts/one_day_view.gd:238 func _untouched() -> bool
godot/scripts/one_day_view.gd:243 func _go_to_them() -> void
godot/scripts/one_day_view.gd:271 func steers(e: InputEvent) -> bool
godot/scripts/one_day_view.gd:290 func turn(by_yaw: float, by_pitch: float) -> void
godot/scripts/one_day_view.gd:299 func zoom(by: float) -> void
godot/scripts/one_day_view.gd:305 func _roofs() -> Roofs
godot/scripts/one_day_view.gd:312 func _look() -> void
godot/scripts/one_day_view.gd:349 func _still_there() -> bool
godot/scripts/one_day_view.gd:379 func _on_way(W: Dictionary) -> void
godot/scripts/one_day_view.gd:394 func _spot(s: float) -> Vector3
godot/scripts/one_day_view.gd:405 func _where() -> void
godot/scripts/one_day_view.gd:435 func _rests() -> void
godot/scripts/one_day_view.gd:455 func _process(dt: float) -> void
godot/scripts/one_day_view.gd:465 func _step(dt: float) -> void
godot/scripts/one_day_view.gd:486 func _in_full() -> void
godot/scripts/one_day_view.gd:519 func _heads(s: float) -> float
godot/scripts/one_day_view.gd:528 func _planned(m: int) -> Array
godot/scripts/one_day_view.gd:542 func _goal_at(s: float, most := 99) -> Array
godot/scripts/one_day_view.gd:571 func _goal(now := false) -> Array
godot/scripts/one_day_view.gd:596 func _moves(K: Array, aim: Vector3, to: Array, lift: float, fast: float, dt: float, lean := Vector2.ZERO) -> void
godot/scripts/one_day_view.gd:615 static func _eye(K: Array) -> Vector3
godot/scripts/one_day_view.gd:620 func _clear_with(lift: float, best: Array, fast: float, lean := Vector2.ZERO) -> int
godot/scripts/one_day_view.gd:649 func _leans(best: Array, fast: float, n: int) -> int
godot/scripts/one_day_view.gd:680 func _camera(dt: float) -> void
godot/scripts/one_day_view.gd:793 static func _damp(x: float, goal: float, v: float, secs: float, dt: float, most := INF) -> Array
godot/scripts/one_day_view.gd:801 static func _damp3(x: Vector3, goal: Vector3, v: Vector3, secs: float, dt: float) -> Array
godot/scripts/one_day_view.gd:811 func _tell(was: Dictionary) -> void
godot/scripts/one_day_view.gd:835 func _draw_words() -> void
godot/scripts/one_day_view.gd:856 func _label(text: String, size: int, col: Color) -> Label
godot/scripts/one_day_view.gd:871 func _make() -> void
```

## godot/scripts/open_ground.gd
11.8 KB, 321 lines. W1 (stone and quay run, 23 Dec 2026): one paved piece of open ground: its outline, its height and the shapes that stand
```
godot/scripts/open_ground.gd:31 static func ready() -> void
godot/scripts/open_ground.gd:37 static func of(shape: Dictionary) -> OpenGround
godot/scripts/open_ground.gd:62 static func simple(poly: PackedVector2Array, tol: float) -> PackedVector2Array
godot/scripts/open_ground.gd:76 func _block(raw: PackedVector2Array) -> void
godot/scripts/open_ground.gd:94 static func _grow(poly: PackedVector2Array, by: float) -> PackedVector2Array
godot/scripts/open_ground.gd:100 func _turns() -> void
godot/scripts/open_ground.gd:120 func _turn(p: Vector2, prev: Vector2, next: Vector2) -> bool
godot/scripts/open_ground.gd:133 func taut(i: int, dir: Vector2) -> bool
godot/scripts/open_ground.gd:139 func has(p: Vector2) -> bool
godot/scripts/open_ground.gd:146 func has_kept(p: Vector2) -> bool
godot/scripts/open_ground.gd:157 func away(p: Vector2) -> float
godot/scripts/open_ground.gd:162 func onto(p: Vector2, inset := -1.0) -> Vector2
godot/scripts/open_ground.gd:178 func from(p: Vector2) -> Vector2
godot/scripts/open_ground.gd:184 func inside(p: Vector2) -> PackedInt32Array
godot/scripts/open_ground.gd:193 func sees(a: Vector2, b: Vector2, ka := PackedInt32Array(), kb := PackedInt32Array()) -> bool
godot/scripts/open_ground.gd:217 func stop(from: Vector2, at: Vector2) -> Vector2
godot/scripts/open_ground.gd:231 static func shut_by(shape: Dictionary, extra: PackedVector2Array, places: Array) -> String
godot/scripts/open_ground.gd:243 func _reached(places: Array) -> PackedByteArray
godot/scripts/open_ground.gd:279 static func shut_in(at: Vector2) -> void
godot/scripts/open_ground.gd:288 static func smooth(path: PackedVector2Array, grounds: Array) -> PackedVector2Array
```

## godot/scripts/orbit_camera.gd
10.6 KB, 278 lines. City-builder camera (v1.21).
```
godot/scripts/orbit_camera.gd:49 func _ready() -> void
godot/scripts/orbit_camera.gd:53 func ground_h(x: float, z: float) -> float
godot/scripts/orbit_camera.gd:59 func top_h(x: float, z: float) -> float
godot/scripts/orbit_camera.gd:66 func clear_h(x: float, z: float) -> float
godot/scripts/orbit_camera.gd:72 func set_view(v: Dictionary) -> void
godot/scripts/orbit_camera.gd:84 func _snap() -> void
godot/scripts/orbit_camera.gd:92 func _place() -> void
godot/scripts/orbit_camera.gd:103 func _apply() -> void
godot/scripts/orbit_camera.gd:123 func _take_over() -> void
godot/scripts/orbit_camera.gd:142 func ground_under(pos: Vector2)
godot/scripts/orbit_camera.gd:155 func top_under(pos: Vector2)
godot/scripts/orbit_camera.gd:167 func _zoom(factor: float, at) -> void
godot/scripts/orbit_camera.gd:178 func _unhandled_input(e: InputEvent) -> void
godot/scripts/orbit_camera.gd:223 func to_preset(i: int) -> void
godot/scripts/orbit_camera.gd:230 static func next_isle(now: int, by: int, n: int, open: Callable) -> int
godot/scripts/orbit_camera.gd:238 func _process(dt: float) -> void
```

## godot/scripts/origins.gd
7.3 KB, 238 lines. M1 (depth run): stone remembers where it came from. Rules only; the kinds and the
```
godot/scripts/origins.gd:20 static func tint(origin: String, mix: float) -> Color
godot/scripts/origins.gd:29 static func roof_for(book: Dictionary) -> String
godot/scripts/origins.gd:37 static func ready() -> void
godot/scripts/origins.gd:43 static func heap(holder: Dictionary) -> Dictionary
godot/scripts/origins.gd:49 static func total(h: Dictionary) -> int
godot/scripts/origins.gd:57 static func of_island(island: String) -> String
godot/scripts/origins.gd:65 static func quarried(spot: String, island: String, count: int) -> String
godot/scripts/origins.gd:75 static func add(h: Dictionary, origin: String, n: int) -> void
godot/scripts/origins.gd:82 static func take(h: Dictionary, n: int) -> Dictionary
godot/scripts/origins.gd:111 static func luxury_on() -> bool
godot/scripts/origins.gd:117 static func luxury_for(kind: String) -> int
godot/scripts/origins.gd:124 static func luxury_held(book: Dictionary) -> int
godot/scripts/origins.gd:133 static func take_of(book: Dictionary, origin: String, n: int) -> int
godot/scripts/origins.gd:147 static func pour(parts: Dictionary, onto: Dictionary) -> void
godot/scripts/origins.gd:153 static func move(from: Dictionary, to: Dictionary, n: int) -> Dictionary
godot/scripts/origins.gd:162 static func settle(h: Dictionary, stock: int, origin: String) -> void
godot/scripts/origins.gd:171 static func main(h: Dictionary) -> String
godot/scripts/origins.gd:180 static func roofing(h: Dictionary) -> int
godot/scripts/origins.gd:189 static func name_of(origin: String) -> String
godot/scripts/origins.gd:194 static func colour(origin: String) -> Color
godot/scripts/origins.gd:201 static func words(h: Dictionary) -> String
godot/scripts/origins.gd:214 static func settle_book(book: Dictionary) -> void
godot/scripts/origins.gd:220 static func spend(book: Dictionary, n: int) -> Dictionary
godot/scripts/origins.gd:228 static func gain(book: Dictionary, origin: String, n: int) -> void
godot/scripts/origins.gd:235 static func gain_parts(book: Dictionary, parts: Dictionary) -> void
```

## godot/scripts/outposts.gd
6.9 KB, 145 lines. Outposts (J5). Rules only: nothing here draws. Numbers in data/outposts.json.
```
godot/scripts/outposts.gd:13 static func ready() -> void
godot/scripts/outposts.gd:19 static func blank(home: int, kind: String) -> Dictionary
godot/scripts/outposts.gd:25 static func camp_for(resource: String) -> String
godot/scripts/outposts.gd:32 static func cannot(o: Dictionary, metres: float, jobless: int, purse: int) -> String
godot/scripts/outposts.gd:49 static func crew(o: Dictionary, jobless: int) -> int
godot/scripts/outposts.gd:57 static func day(o: Dictionary, book: Dictionary, metres: float, jobless: int, landed := Callable(), more := 0) -> Dictionary
godot/scripts/outposts.gd:91 static func next_boat(o: Dictionary) -> void
godot/scripts/outposts.gd:98 static func change_workers(o: Dictionary, by: int) -> void
godot/scripts/outposts.gd:104 static func hours(boat: String, metres: float) -> Dictionary
godot/scripts/outposts.gd:112 static func at(course: PackedVector2Array, phase: float, H: Dictionary, boat := "gozzo", ends := {}, berth := false) -> Dictionary
godot/scripts/outposts.gd:137 static func words(o: Dictionary) -> String
```

## godot/scripts/own_food.gd
5.1 KB, 105 lines. FOOD1 (29 Dec 2026): a family that makes food (fishers, gatherers, lemon growers, bakers) used to put a crate of its own in its larder every day. The larder was always full of that, so it never went to a
```
godot/scripts/own_food.gd:12 static func plan(P: Dictionary, asks: Dictionary) -> void
godot/scripts/own_food.gd:44 static func _sells(L: Dictionary) -> bool
godot/scripts/own_food.gd:49 static func keeps(T: Dictionary, f: String, good: String, kinds: int) -> bool
godot/scripts/own_food.gd:63 static func share(T: Dictionary, L: Dictionary) -> void
godot/scripts/own_food.gd:82 static func wants(T: Dictionary, S: Dictionary, want: Array) -> Array
godot/scripts/own_food.gd:93 static func old_left(T: Dictionary, good: String) -> int
godot/scripts/own_food.gd:102 static func waits(T: Dictionary, S: Dictionary, n: int) -> bool
```

## godot/scripts/own_plot.gd
56.6 KB, 1347 lines. YARD1 (30 Dec 2026, Adam: "a version of some placed buildings to test doing in 4 corner plot version [...] exactly like manor lords, with size affecting what gets into the plot"):
```
godot/scripts/own_plot.gd:23 static func ready() -> void
godot/scripts/own_plot.gd:33 static func words(k: String) -> String
godot/scripts/own_plot.gd:38 static func has(kind: String) -> bool
godot/scripts/own_plot.gd:44 static func of(s: Dictionary) -> Dictionary
godot/scripts/own_plot.gd:53 static func size_name(area: float) -> String
godot/scripts/own_plot.gd:62 func _init(field: PlotField) -> void
godot/scripts/own_plot.gd:72 func forget() -> void
godot/scripts/own_plot.gd:80 static func shape_why(q: PackedVector2Array) -> String
godot/scripts/own_plot.gd:98 func _gather(mid: Vector2) -> void
godot/scripts/own_plot.gd:113 func _bad_ground(P: PackedVector2Array, K: Dictionary) -> String
godot/scripts/own_plot.gd:131 func plan(kind: String, corners: Array, turn := 0, level := 1) -> Dictionary
godot/scripts/own_plot.gd:137 func plan_ahead(kind: String, corners: Array, turn: int, level: int, breathe: Callable)
godot/scripts/own_plot.gd:214 func _pen(out: Dictionary, K: Dictionary, P: PackedVector2Array, drawn: PackedVector2Array, front: int, turn: int, up: Array, land: Callable, breathe: Callable)
godot/scripts/own_plot.gd:326 static func _edge_in(a: Vector2, b: Vector2, land: Callable) -> bool
godot/scripts/own_plot.gd:338 static func _broken(P: PackedVector2Array, land: Callable, most: float) -> float
godot/scripts/own_plot.gd:362 func _pen_things(out: Dictionary, K: Dictionary, S: Dictionary, F: PackedVector2Array, G: Dictionary, y: float, t: Vector2, n: Vector2, land: Callable) -> void
godot/scripts/own_plot.gd:397 func _digging(K: Dictionary, kind: String, drawn: PackedVector2Array, side: int, up: Array) -> float
godot/scripts/own_plot.gd:404 func _lay(out: Dictionary, K: Dictionary, P: PackedVector2Array, drawn: PackedVector2Array, side: int, gate: int, up: Array, land: Callable, tid: int, at_lane: bool, breathe: Callable)
godot/scripts/own_plot.gd:489 func _dry(at: Vector2, tid: int) -> bool
godot/scripts/own_plot.gd:495 static func _fall(P: PackedVector2Array, land: Callable) -> Array
godot/scripts/own_plot.gd:535 static func _rect(at: Vector2, t: Vector2, n: Vector2, hx: float, hz: float, more := 0.0) -> PackedVector2Array
godot/scripts/own_plot.gd:542 func _stand(K: Dictionary, kind: String, P: PackedVector2Array, a: Vector2, b: Vector2, t: Vector2, n: Vector2, up: Array, aside: float) -> Dictionary
godot/scripts/own_plot.gd:606 static func _fit(P: PackedVector2Array, o: Vector2, t: Vector2, n: Vector2, hx: float, hz: float, court: float, aside: float, lo: Vector2, hi: Vector2) -> Vector2
godot/scripts/own_plot.gd:629 static func _gate(P: PackedVector2Array, door: Vector2, out: Vector2, wide: float) -> Dictionary
godot/scripts/own_plot.gd:663 func _terraces(g: Dictionary, on_main: Array, gate: Dictionary, door: Vector2, up: Array, land: Callable) -> void
godot/scripts/own_plot.gd:785 static func _at(floors: Array, p: Vector2) -> int
godot/scripts/own_plot.gd:793 static func _floor_of(g: Dictionary, r: PackedVector2Array) -> int
godot/scripts/own_plot.gd:805 func _way_in(g: Dictionary, gate: Dictionary, K: Dictionary) -> Array
godot/scripts/own_plot.gd:835 func _let_in(g: Dictionary, F: Dictionary, slot: PackedVector2Array, y: float) -> bool
godot/scripts/own_plot.gd:847 func _flights(g: Dictionary, axis: Array) -> void
godot/scripts/own_plot.gd:913 func _leads_in(g: Dictionary, gate: Dictionary) -> bool
godot/scripts/own_plot.gd:946 func _parts(out: Dictionary, g: Dictionary, K: Dictionary, S: Dictionary, gate: Dictionary, t: Vector2, n: Vector2, a: Vector2, breathe: Callable) -> bool
godot/scripts/own_plot.gd:1080 static func round_of(e: Dictionary, more := 0.1) -> PackedVector2Array
godot/scripts/own_plot.gd:1092 func _lean(mine: Array, floors: Array, P: PackedVector2Array, gate: Dictionary, S: Dictionary) -> Array
godot/scripts/own_plot.gd:1125 static func _free(q: PackedVector2Array, mine: Array, taken: Array) -> int
godot/scripts/own_plot.gd:1135 static func _root(p: Vector2, mine: Array, taken: Array, clear := 0.4) -> int
godot/scripts/own_plot.gd:1141 static func _tree(W: Dictionary) -> bool
godot/scripts/own_plot.gd:1145 static func _pick(W: Dictionary, k: int) -> String
godot/scripts/own_plot.gd:1149 static func _scale(W: Dictionary, rng: RandomNumberGenerator) -> float
godot/scripts/own_plot.gd:1154 func _pair(W: Dictionary, mine: Array, taken: Array, gate: Dictionary, S: Dictionary, n: Vector2) -> Array
godot/scripts/own_plot.gd:1175 func _line(W: Dictionary, mine: Array, P: PackedVector2Array, gate: Dictionary, taken: Array, rng: RandomNumberGenerator) -> Array
godot/scripts/own_plot.gd:1201 func _grid(W: Dictionary, mine: Array, taken: Array, rng: RandomNumberGenerator, t: Vector2, n: Vector2) -> Array
godot/scripts/own_plot.gd:1228 func _orchard(W: Dictionary, mine: Array, taken: Array, rng: RandomNumberGenerator, room: float) -> Array
godot/scripts/own_plot.gd:1267 static func _long_way(Q: PackedVector2Array) -> Vector2
godot/scripts/own_plot.gd:1279 func _rows(C: Dictionary, mine: Array, taken: Array, door: Vector2, _rng: RandomNumberGenerator) -> Array
godot/scripts/own_plot.gd:1310 static func fence(m: Dictionary) -> Array
godot/scripts/own_plot.gd:1325 func _low_wall(floors: Array, P: PackedVector2Array, gate: Dictionary) -> Array
```

## godot/scripts/own_plot_tool.gd
25.0 KB, 639 lines. YARD1 (30 Dec 2026): the Build tool for a building on a plot of four corners. The rules (where it stands, the level ground, what gets in) are scripts/own_plot.gd; this file has the
```
godot/scripts/own_plot_tool.gd:28 func _init(field: PlotField) -> void
godot/scripts/own_plot_tool.gd:34 func offers(kind: String) -> bool
godot/scripts/own_plot_tool.gd:38 func on() -> bool
godot/scripts/own_plot_tool.gd:42 static func always(kind: String) -> bool
godot/scripts/own_plot_tool.gd:46 func pick(kind: String, plot: bool) -> void
godot/scripts/own_plot_tool.gd:61 func _fetch(kind: String) -> void
godot/scripts/own_plot_tool.gd:82 func drop() -> void
godot/scripts/own_plot_tool.gd:92 func again() -> bool
godot/scripts/own_plot_tool.gd:101 func undo() -> bool
godot/scripts/own_plot_tool.gd:109 func turn_by(n: int) -> void
godot/scripts/own_plot_tool.gd:114 func _look() -> void
godot/scripts/own_plot_tool.gd:124 func corner() -> Dictionary
godot/scripts/own_plot_tool.gd:143 func corners() -> Array
godot/scripts/own_plot_tool.gd:154 func hover() -> void
godot/scripts/own_plot_tool.gd:174 func _key(C: Array) -> int
godot/scripts/own_plot_tool.gd:179 func _work(job: int, C: Array) -> void
godot/scripts/own_plot_tool.gd:196 func _found(P: Dictionary, C: Array) -> void
godot/scripts/own_plot_tool.gd:208 func finish() -> void
godot/scripts/own_plot_tool.gd:216 func _ghost() -> void
godot/scripts/own_plot_tool.gd:236 func price(P: Dictionary) -> Dictionary
godot/scripts/own_plot_tool.gd:245 func short_of(P: Dictionary) -> String
godot/scripts/own_plot_tool.gd:256 func _why(P: Dictionary) -> String
godot/scripts/own_plot_tool.gd:268 func hint() -> String
godot/scripts/own_plot_tool.gd:272 func _say_now() -> void
godot/scripts/own_plot_tool.gd:282 func _say(t: String) -> void
godot/scripts/own_plot_tool.gd:290 func click() -> void
godot/scripts/own_plot_tool.gd:309 func build(kind: String, C: Array, turned := 0, known := {}) -> bool
godot/scripts/own_plot_tool.gd:372 func gone(s: Dictionary) -> void
godot/scripts/own_plot_tool.gd:393 func take_back() -> bool
godot/scripts/own_plot_tool.gd:431 func preview(mb: MeshBuilder) -> void
godot/scripts/own_plot_tool.gd:458 func _col(n: String, a := -1.0) -> Color
godot/scripts/own_plot_tool.gd:463 func _corner(mb: MeshBuilder, p: Vector2, big: float, c: Color) -> void
godot/scripts/own_plot_tool.gd:468 func _line(mb: MeshBuilder, p: PackedVector2Array, c: Color) -> void
godot/scripts/own_plot_tool.gd:478 static func _quad(mb: MeshBuilder, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void
godot/scripts/own_plot_tool.gd:484 func _flat(mb: MeshBuilder, q: PackedVector2Array, y, c: Color) -> void
godot/scripts/own_plot_tool.gd:493 func _house(mb: MeshBuilder, w: PackedVector2Array, y: float, eaves: float, ridge: float, along: bool, c: Color) -> void
godot/scripts/own_plot_tool.gd:512 func _ground(mb: MeshBuilder) -> void
godot/scripts/own_plot_tool.gd:573 func _tree(mb: MeshBuilder, kind: String, at: Vector3, s: float) -> void
godot/scripts/own_plot_tool.gd:592 func _floor_y(p: Vector2) -> float
godot/scripts/own_plot_tool.gd:605 func ui_key() -> String
godot/scripts/own_plot_tool.gd:612 func buttons(row: HBoxContainer) -> void
```

## godot/scripts/own_stairs.gd
4.7 KB, 124 lines. N5 (28 Dec 2026, Adam: "would love to add a staircase here"): the stairs the player placed himself, as a list, and what is saved of them. Rules only.
```
godot/scripts/own_stairs.gd:13 static func ready() -> void
godot/scripts/own_stairs.gd:18 static func words(k: String) -> String
godot/scripts/own_stairs.gd:23 static func reset() -> void
godot/scripts/own_stairs.gd:29 static func add(m: Dictionary) -> void
godot/scripts/own_stairs.gd:34 static func drop(m: Dictionary) -> void
godot/scripts/own_stairs.gd:42 static func to_save() -> Array
godot/scripts/own_stairs.gd:47 static func mark_out(m: Dictionary) -> Dictionary
godot/scripts/own_stairs.gd:60 static func from_save(list) -> void
godot/scripts/own_stairs.gd:66 static func mark_in(e: Dictionary) -> Dictionary
godot/scripts/own_stairs.gd:80 static func stone_for(steps: int, wide := 1.0) -> int
godot/scripts/own_stairs.gd:85 static func strip(top: Vector2, way: Vector2, long: float, half: float, more := 0.0) -> PackedVector2Array
godot/scripts/own_stairs.gd:90 static func meet(a: PackedVector2Array, b: PackedVector2Array) -> bool
godot/scripts/own_stairs.gd:96 static func on_edge(line: PackedVector2Array, ring: bool, p: Vector2, by: float, turn: float) -> Array
```

## godot/scripts/pace.gd
2.5 KB, 68 lines. V3 (25 Dec 2026): long work done a little at a time, so that no picture has to wait for all of it.
```
godot/scripts/pace.gd:17 static func _static_init() -> void
godot/scripts/pace.gd:22 func begin(job: String) -> int
godot/scripts/pace.gd:28 func drops() -> int
godot/scripts/pace.gd:32 func lost(job: String, me: int, since: int) -> bool
godot/scripts/pace.gd:36 func over() -> bool
godot/scripts/pace.gd:41 func gone(job: String, me: int) -> bool
godot/scripts/pace.gd:48 func share(until: int, start := Callable()) -> void
godot/scripts/pace.gd:59 func whole(until: int) -> int
godot/scripts/pace.gd:66 func drop() -> void
```

## godot/scripts/pad_fronts.gd
7.6 KB, 181 lines. KA7 (27 Dec 2026, Adam's photo 17): where houses stand right behind the edge of a piazza that was cut into the slope. There the house holds the
```
godot/scripts/pad_fronts.gd:15 static func find(at: Vector2, rim: Callable, houses: Array, goes_on := Callable()) -> Array
godot/scripts/pad_fronts.gd:69 static func to_the_corner(at: Vector2, f: Dictionary, rim: Callable, houses: Array, goes_on: Callable) -> void
godot/scripts/pad_fronts.gd:109 static func _edge(at: Vector2, yes: float, no: float, rim: Callable, houses: Array) -> Array
godot/scripts/pad_fronts.gd:124 static func front(at: Vector2, a: float, rim: Callable, houses: Array, facing := false) -> float
godot/scripts/pad_fronts.gd:147 static func which(fronts: Array, a: float) -> int
godot/scripts/pad_fronts.gd:155 static func far(f: Dictionary, a: float) -> float
godot/scripts/pad_fronts.gd:163 static func midway(at: Vector2, f: Dictionary, a: float, houses: Array) -> bool
godot/scripts/pad_fronts.gd:169 static func rise(f: Dictionary, a: float) -> float
godot/scripts/pad_fronts.gd:179 static func into(at: Vector2, f: Dictionary, a: float, turn: float) -> Vector2
```

## godot/scripts/palette.gd
2.5 KB, 74 lines. Town colour palettes (v1.37). The colours live in data/palettes.json; this only picks from them.
```
godot/scripts/palette.gd:10 static func ready() -> void
godot/scripts/palette.gd:23 static func cur() -> Dictionary
godot/scripts/palette.gd:28 static func next() -> void
godot/scripts/palette.gd:33 static func col(a: Array) -> Color
godot/scripts/palette.gd:39 static func _slots(p: Dictionary, n: int) -> Array
godot/scripts/palette.gd:60 static func look(slot: int, n: int, seed: int) -> Dictionary
```

## godot/scripts/photo.gd
3.9 KB, 91 lines. PHOTO1 (30 Dec 2026): what a picture the player takes is called, where it lies, and its line in the town's book. No drawing and no mouse here, and no rule of the game knows of it.
```
godot/scripts/photo.gd:17 static func ready() -> void
godot/scripts/photo.gd:22 static func W() -> Dictionary
godot/scripts/photo.gd:28 static func town_near(at: Vector2) -> int
godot/scripts/photo.gd:40 static func next_name(tid: int, day: int, dir: String) -> String
godot/scripts/photo.gd:53 static func size_for(window: Vector2) -> Vector2i
godot/scripts/photo.gd:60 static func to_book(tid: int, day: int, file: String, at: Vector2) -> bool
godot/scripts/photo.gd:73 static func on_page(v: VBoxContainer, e: Dictionary) -> void
```

## godot/scripts/photo_eye.gd
4.1 KB, 114 lines. PHOTO1 (30 Dec 2026): takes the large picture: a view of its own, larger than the screen, looks once from where the player's camera stands, and another processor writes it down. The town's window (window_eye.gd) has to be
```
godot/scripts/photo_eye.gd:18 func _init() -> void
godot/scripts/photo_eye.gd:23 func _exit_tree() -> void
godot/scripts/photo_eye.gd:30 func take(cam: Camera3D, path: String, before: Callable, after: Callable) -> void
godot/scripts/photo_eye.gd:59 func _process(_d: float) -> void
godot/scripts/photo_eye.gd:70 func _path_of(o: Array) -> String
godot/scripts/photo_eye.gd:77 func _large(cam: Camera3D, size: Vector2i) -> Image
godot/scripts/photo_eye.gd:107 static func _work(im: Image, good: float, path: String, out: Array) -> void
```

## godot/scripts/photo_view.gd
19.8 KB, 521 lines. PHOTO1 (30 Dec 2026, Adam: "a camera button"): one click or key, and only the town is left: every panel, badge, ring, line and outline and the word "Paused" are put away. The game stands still, a slider moves the sun
```
godot/scripts/photo_view.gd:37 static func start(main, field) -> void
godot/scripts/photo_view.gd:56 func _exit_tree() -> void
godot/scripts/photo_view.gd:64 func _put_button() -> void
godot/scripts/photo_view.gd:83 static func draw_camera(c: Control, mid: Vector2, col: Color) -> void
godot/scripts/photo_view.gd:93 func may() -> bool
godot/scripts/photo_view.gd:105 func open() -> void
godot/scripts/photo_view.gd:144 func close() -> void
godot/scripts/photo_view.gd:180 func _all(kind) -> Array
godot/scripts/photo_view.gd:191 func _put_away() -> void
godot/scripts/photo_view.gd:223 static func _is_sign(n: Node) -> bool
godot/scripts/photo_view.gd:227 func _unseen(n: GeometryInstance3D) -> void
godot/scripts/photo_view.gd:238 func _new_one(n: Node) -> void
godot/scripts/photo_view.gd:246 func _washes(back: bool) -> void
godot/scripts/photo_view.gd:255 func _bring_back() -> void
godot/scripts/photo_view.gd:272 func _process(d: float) -> void
godot/scripts/photo_view.gd:286 func _over_strip() -> bool
godot/scripts/photo_view.gd:292 func _input(e: InputEvent) -> void
godot/scripts/photo_view.gd:317 func _unhandled_input(e: InputEvent) -> void
godot/scripts/photo_view.gd:327 func save() -> void
godot/scripts/photo_view.gd:340 func _saved(path: String) -> void
godot/scripts/photo_view.gd:357 func to_book() -> void
godot/scripts/photo_view.gd:374 func folder() -> void
godot/scripts/photo_view.gd:385 func _say(words: String, link: bool) -> void
godot/scripts/photo_view.gd:393 func _show() -> void
godot/scripts/photo_view.gd:404 func _icon(to: Control, name_: String, tip: String, does: Callable, draws: Callable) -> Button
godot/scripts/photo_view.gd:416 func _build() -> void
godot/scripts/photo_view.gd:496 func _place() -> void
godot/scripts/photo_view.gd:504 static func _track(colours: Array) -> StyleBoxTexture
```

## godot/scripts/piazza_shape.gd
13.2 KB, 356 lines. Follow-on B (v1.151): a piazza that follows the ground instead of a perfect circle. Rules only;
```
godot/scripts/piazza_shape.gd:16 static func make(at: Vector2, area: float, height: Callable, C: Dictionary) -> PackedVector2Array
godot/scripts/piazza_shape.gd:76 static func at_spring(at: Vector2) -> PackedVector2Array
godot/scripts/piazza_shape.gd:96 static func ahead(springs: Array) -> bool
godot/scripts/piazza_shape.gd:118 static func settle() -> void
godot/scripts/piazza_shape.gd:126 static func _take() -> void
godot/scripts/piazza_shape.gd:135 static func circle(at: Vector2, r: float, n := 24) -> PackedVector2Array
godot/scripts/piazza_shape.gd:143 static func simplify(poly: PackedVector2Array, most: int) -> PackedVector2Array
godot/scripts/piazza_shape.gd:161 static func edge_dist(poly: PackedVector2Array, p: Vector2) -> float
godot/scripts/piazza_shape.gd:171 static func rim(poly: PackedVector2Array, at: Vector2, a: float) -> float
godot/scripts/piazza_shape.gd:183 static func grown(poly: PackedVector2Array, by: float) -> PackedVector2Array
godot/scripts/piazza_shape.gd:192 static func entries(poly: PackedVector2Array, lanes: Array, merge: float, reach := 0.0) -> Array
godot/scripts/piazza_shape.gd:238 static func meet(base: PackedVector2Array, at: Vector2, ents: Array, C: Dictionary) -> PackedVector2Array
godot/scripts/piazza_shape.gd:292 static func _convex(p: PackedVector2Array) -> bool
godot/scripts/piazza_shape.gd:306 static func _area(p: PackedVector2Array) -> float
godot/scripts/piazza_shape.gd:313 static func _ccw(p: PackedVector2Array) -> PackedVector2Array
godot/scripts/piazza_shape.gd:319 static func _nbs(c: Vector2i) -> Array
godot/scripts/piazza_shape.gd:323 static func _push(h: Array, v: Array) -> void
godot/scripts/piazza_shape.gd:336 static func _pop(h: Array) -> Array
```

## godot/scripts/picker_view.gd
2.9 KB, 77 lines. DEMO-TERRPICK (3 Jan 2027, Adam: "Terrace food should be picked at the terrace."): somebody who stands picking at a terrace or field, near the camera, reaches
```
godot/scripts/picker_view.gd:15 func _ready() -> void
godot/scripts/picker_view.gd:23 static func move_of(good: String) -> String
godot/scripts/picker_view.gd:28 static func near_sq() -> float
godot/scripts/picker_view.gd:33 func begin() -> void
godot/scripts/picker_view.gd:38 func put(where: Transform3D, good: String, beat: float) -> bool
godot/scripts/picker_view.gd:70 func done() -> void
```

## godot/scripts/pictures_ahead.gd
1.8 KB, 47 lines. Tool stops (29 Dec 2026): the pictures and letters of the cards are read from the disk in quiet moments, on another processor, one after the other, and kept. Before, the first card that wanted one read it in the click,
```
godot/scripts/pictures_ahead.gd:11 static func have(path: String) -> Resource
godot/scripts/pictures_ahead.gd:18 static func step() -> bool
godot/scripts/pictures_ahead.gd:35 static func _all() -> Array
```

## godot/scripts/piers.gd
9.7 KB, 243 lines. Plan H1: piers drawn like paths. The rules only: how long a drawn pier is, which kit pieces make it,
```
godot/scripts/piers.gd:21 static func ready() -> void
godot/scripts/piers.gd:26 static func unit() -> float
godot/scripts/piers.gd:31 static func head() -> float
godot/scripts/piers.gd:38 static func units(metres: float) -> int
godot/scripts/piers.gd:44 static func length(n: int) -> float
godot/scripts/piers.gd:50 static func chain(n: int) -> Array
godot/scripts/piers.gd:61 static func cost(n: int, from_shore: bool) -> Dictionary
godot/scripts/piers.gd:69 static func price(c: Dictionary) -> String
godot/scripts/piers.gd:81 static func back(paid: Dictionary, share: float) -> Dictionary
godot/scripts/piers.gd:87 static func line_of(s: Dictionary, dock_walk: float) -> Dictionary
godot/scripts/piers.gd:105 static func shapes(L: Dictionary, extra := 0.0, trim := 0.0) -> Array
godot/scripts/piers.gd:127 static func dist(L: Dictionary, q: Vector2) -> float
godot/scripts/piers.gd:149 static func join(L: Dictionary, click: Vector2, to: Vector2) -> Dictionary
godot/scripts/piers.gd:173 static func berth_spots(L: Dictionary, B: Dictionary) -> Array
godot/scripts/piers.gd:191 static func berth_depths(mine: Array, lines: Array, B: Dictionary, depth_at: Callable) -> Array
godot/scripts/piers.gd:208 static func joints(L: Dictionary) -> Array
godot/scripts/piers.gd:225 static func groups(lines: Array) -> Array
```

## godot/scripts/place_ground.gd
24.7 KB, 569 lines. FS1 (28 Dec 2026): the ground round a placed building. What lies between it and a lane, a house, a quay or a piazza near by is levelled and paved (or trodden earth), and things
```
godot/scripts/place_ground.gd:25 static func ready() -> void
godot/scripts/place_ground.gd:37 func _init(field: PlotField) -> void
godot/scripts/place_ground.gd:48 static func knows(s: Dictionary) -> bool
godot/scripts/place_ground.gd:55 func work() -> void
godot/scripts/place_ground.gd:93 func after() -> void
godot/scripts/place_ground.gd:123 func make_room() -> void
godot/scripts/place_ground.gd:128 func _known() -> void
godot/scripts/place_ground.gd:140 func _key(s: Dictionary) -> int
godot/scripts/place_ground.gd:169 func _make(s: Dictionary, me: int)
godot/scripts/place_ground.gd:269 static func _between(B: PackedVector2Array, near: Array, apron: float) -> Array
godot/scripts/place_ground.gd:300 static func _join(to: Array, q: PackedVector2Array) -> void
godot/scripts/place_ground.gd:318 func _calm(g: Dictionary, B: PackedVector2Array, near: Array, top: float, walled: bool) -> void
godot/scripts/place_ground.gd:358 static func _along(q: PackedVector2Array, those: Array) -> bool
godot/scripts/place_ground.gd:367 func _wet(p: Vector2, quay: Callable) -> bool
godot/scripts/place_ground.gd:371 func _all_dry(q: PackedVector2Array) -> bool
godot/scripts/place_ground.gd:377 func _dry(q: PackedVector2Array, me: int)
godot/scripts/place_ground.gd:408 func _leans(w: Array, F: Dictionary, B: PackedVector2Array, top: float) -> bool
godot/scripts/place_ground.gd:419 func _before(s: Dictionary, K: Dictionary) -> Array
godot/scripts/place_ground.gd:443 func _low_wall(m: Dictionary, free: Array) -> void
godot/scripts/place_ground.gd:482 func pads() -> Array
godot/scripts/place_ground.gd:491 func marks() -> Array
godot/scripts/place_ground.gd:496 func stands() -> Array
godot/scripts/place_ground.gd:501 func y_at(p: Vector2, y: float) -> float
godot/scripts/place_ground.gd:518 func slide(at: Vector2, way: Vector2, own: Callable) -> Vector2
godot/scripts/place_ground.gd:553 func _about(at: Vector2, box: Rect2) -> Array
godot/scripts/place_ground.gd:567 func free_at(at: Vector2, own: Callable) -> bool
```

## godot/scripts/place_help.gd
25.4 KB, 627 lines. PL1 (28 Dec 2026, Adam): three helps with the Build tool. Drawing, clicks and keys only; what may be chosen, what it costs and which are "the others" is PlaceRules. Numbers: data/place_help.json.
```
godot/scripts/place_help.gd:30 func _init(field_ = null) -> void
godot/scripts/place_help.gd:36 func forget() -> void
godot/scripts/place_help.gd:61 func choosing() -> bool
godot/scripts/place_help.gd:65 func pick(level: int) -> void
godot/scripts/place_help.gd:76 func _unhandled_key_input(e: InputEvent) -> void
godot/scripts/place_help.gd:87 func level_row(row: HBoxContainer) -> void
godot/scripts/place_help.gd:167 func on_card(b: Button, kind: String) -> void
godot/scripts/place_help.gd:178 func visit(kind: String, b: Button = null) -> void
godot/scripts/place_help.gd:203 func _badge(b: Button) -> void
godot/scripts/place_help.gd:228 func _shake(b: Button) -> void
godot/scripts/place_help.gd:239 func _process(delta: float) -> void
godot/scripts/place_help.gd:286 func _begun() -> bool
godot/scripts/place_help.gd:291 func _find(at: Vector2) -> void
godot/scripts/place_help.gd:307 func _polys(o: Dictionary) -> Array
godot/scripts/place_help.gd:321 func _up(q, least: float) -> PackedVector3Array
godot/scripts/place_help.gd:331 func frame() -> Array
godot/scripts/place_help.gd:356 func _make() -> void
godot/scripts/place_help.gd:378 static func _col(c: Array, a := 1.0) -> Color
godot/scripts/place_help.gd:382 func _px(q: PackedVector3Array) -> PackedVector2Array
godot/scripts/place_help.gd:390 func _draw() -> void
godot/scripts/place_help.gd:407 func _glow(polys: Array, c: Color, big := 1.0) -> void
godot/scripts/place_help.gd:416 func _arrows() -> void
godot/scripts/place_help.gd:495 func _edge(from: Vector2, to: Vector2, r: Rect2) -> Vector2
godot/scripts/place_help.gd:505 func _tag() -> void
godot/scripts/place_help.gd:549 func _init() -> void
godot/scripts/place_help.gd:552 func look(f, kind_: String) -> void
godot/scripts/place_help.gd:574 func _levels() -> int
godot/scripts/place_help.gd:578 func _price() -> Dictionary
godot/scripts/place_help.gd:589 func _side() -> float
godot/scripts/place_help.gd:592 func _wide(t: String) -> float
godot/scripts/place_help.gd:595 func _draw() -> void
```

## godot/scripts/place_player.gd
9.4 KB, 233 lines. SOUND1: plays what PlaceSound finds round the view. Soft at both ends, never cut; a sound that is silent has no player going. In a pause only sea and wind go on; faster than normal too: the rest belongs
```
godot/scripts/place_player.gd:28 func _init() -> void
godot/scripts/place_player.gd:41 func setup(f, m: Music) -> void
godot/scripts/place_player.gd:52 func _exit_tree() -> void
godot/scripts/place_player.gd:63 func set_on(v: bool) -> void
godot/scripts/place_player.gd:68 func set_volume(v: float) -> void
godot/scripts/place_player.gd:73 func _process(delta: float) -> void
godot/scripts/place_player.gd:86 func step(delta: float, times: float) -> void
godot/scripts/place_player.gd:101 func _loop(k: String, want: float, all: float, delta: float) -> void
godot/scripts/place_player.gd:129 func _points(all: float, delta: float) -> void
godot/scripts/place_player.gd:161 static func _of(kind: String) -> String
godot/scripts/place_player.gd:166 func _phrase(P: Dictionary) -> void
godot/scripts/place_player.gd:187 func _ring(all: float, delta: float) -> void
godot/scripts/place_player.gd:213 func _at_a_place() -> AudioStreamPlayer3D
godot/scripts/place_player.gd:222 func _away(p: Node) -> void
godot/scripts/place_player.gd:228 func _file(n: String, goes_round: bool) -> AudioStream
```

## godot/scripts/place_rules.gd
7.5 KB, 194 lines. PL1 (28 Dec 2026, Adam): what the Build tool knows about levels, and about the others of a kind. Rules only: no drawing, no mouse. Numbers: data/place_help.json.
```
godot/scripts/place_rules.gd:13 static func ready() -> void
godot/scripts/place_rules.gd:18 static func reset() -> void
godot/scripts/place_rules.gd:25 static func most(kind: String) -> int
godot/scripts/place_rules.gd:37 static func looks(kind: String) -> Array
godot/scripts/place_rules.gd:43 static func look_of(s: Dictionary) -> Dictionary
godot/scripts/place_rules.gd:48 static func picked(kind: String) -> int
godot/scripts/place_rules.gd:53 static func pick(kind: String, level: int) -> bool
godot/scripts/place_rules.gd:61 static func steps(kind: String, level: int) -> Dictionary
godot/scripts/place_rules.gd:77 static func price(kind: String, level: int, footing := 0) -> Dictionary
godot/scripts/place_rules.gd:87 static func price_words(kind: String, level: int, footing := 0) -> String
godot/scripts/place_rules.gd:97 static func held(book: Dictionary, good: String) -> int
godot/scripts/place_rules.gd:102 static func lacks(kind: String, level: int, book: Dictionary, footing := 0) -> Array
godot/scripts/place_rules.gd:108 static func short(kind: String, level: int, tid: int) -> String
godot/scripts/place_rules.gd:119 static func pay_steps(kind: String, level: int, tid: int) -> void
godot/scripts/place_rules.gd:133 static func others(services: Array, houses: Array, kind: String, tid: int) -> Array
godot/scripts/place_rules.gd:148 static func middle(s: Dictionary) -> Vector2
godot/scripts/place_rules.gd:160 static func nearest(list: Array, at: Vector2, n: int) -> Array
godot/scripts/place_rules.gd:167 static func tour(list: Array, from: Vector2) -> Array
godot/scripts/place_rules.gd:185 static func turned(turn: int, rest: float, by: int, step_deg: float) -> Array
```

## godot/scripts/place_sound.gd
16.6 KB, 413 lines. SOUND1 (29 Dec 2026, Claude's own project with Adam's yes; what it wants to be: claude/sound-of-the-place.md): what there is to be heard where one looks. Rules only: no player, no node; it reads the
```
godot/scripts/place_sound.gd:39 static func ready() -> void
godot/scripts/place_sound.gd:45 static func forget() -> void
godot/scripts/place_sound.gd:50 func _init(f = null) -> void
godot/scripts/place_sound.gd:56 static func near(d: float, C: Dictionary) -> float
godot/scripts/place_sound.gd:61 static func season() -> String
godot/scripts/place_sound.gd:68 static func hours(C: Dictionary, h: float) -> float
godot/scripts/place_sound.gd:74 func look(middle: Vector3, cam: Vector3) -> void
godot/scripts/place_sound.gd:84 func look_round(middle: Vector3, cam: Vector3) -> void
godot/scripts/place_sound.gd:89 func _put(part: String, list: Array) -> void
godot/scripts/place_sound.gd:95 func _all_spots() -> void
godot/scripts/place_sound.gd:99 func _night(C: Dictionary) -> float
godot/scripts/place_sound.gd:107 func _look_sea() -> void
godot/scripts/place_sound.gd:127 func _look_shore_gulls(known: bool) -> void
godot/scripts/place_sound.gd:140 func _look_shore() -> void
godot/scripts/place_sound.gd:164 func _look_air() -> void
godot/scripts/place_sound.gd:182 func _trees_near() -> float
godot/scripts/place_sound.gd:196 func _look_trees() -> void
godot/scripts/place_sound.gd:215 func _look_people() -> void
godot/scripts/place_sound.gd:236 func people_at(p: Vector2) -> int
godot/scripts/place_sound.gd:275 func _spot(out: Array, key: String, kind: String, p: Vector2, C: Dictionary, y := INF) -> void
godot/scripts/place_sound.gd:285 func _look_work() -> void
godot/scripts/place_sound.gd:316 func _know_houses() -> void
godot/scripts/place_sound.gd:327 func _look_mules() -> void
godot/scripts/place_sound.gd:350 func _along(a: Vector2, b: Vector2, u: float) -> Vector2
godot/scripts/place_sound.gd:361 static func gulls() -> Dictionary
godot/scripts/place_sound.gd:367 func _look_boats() -> void
godot/scripts/place_sound.gd:381 func _look_bell() -> void
godot/scripts/place_sound.gd:410 func take_bell() -> Dictionary
```

## godot/scripts/play.gd
18.9 KB, 480 lines. The first playable's own rules (v1.58 on): which plots the player has approved, who lives
```
godot/scripts/play.gd:39 static func ready() -> void
godot/scripts/play.gd:45 static func reset() -> void
godot/scripts/play.gd:63 static func plot_id(h: Dictionary) -> String
godot/scripts/play.gd:73 static func match_ids(old_at: Dictionary, new_at: Dictionary, most: float) -> Dictionary
godot/scripts/play.gd:98 static func rekey(d: Dictionary, moved: Dictionary, floors := false) -> Dictionary
godot/scripts/play.gd:114 static func follow_plots(moved: Dictionary) -> void
godot/scripts/play.gd:138 static func fix_plots(planned: Array, paving := []) -> int
godot/scripts/play.gd:199 static func _whole_plot(planned: Array, i: int, id: String, paving: Array, known: Dictionary) -> Dictionary
godot/scripts/play.gd:221 static func unpave(h: Dictionary) -> void
godot/scripts/play.gd:229 static func _held(a: Vector2, h: Dictionary) -> bool
godot/scripts/play.gd:237 static func _take_back(h: Dictionary) -> void
godot/scripts/play.gd:252 static func fixed_list() -> Array
godot/scripts/play.gd:258 static func is_approved(h: Dictionary) -> bool
godot/scripts/play.gd:277 static func plot_town(h: Dictionary) -> int
godot/scripts/play.gd:297 static func home_cost(n_families: int) -> Dictionary
godot/scripts/play.gd:306 static func home_short(cost: Dictionary, stock: Dictionary) -> String
godot/scripts/play.gd:319 static func can_pay_goods(cost: Dictionary, stock: Dictionary) -> bool
godot/scripts/play.gd:327 static func pay_goods(cost: Dictionary, stock: Dictionary, why := "new_home", put_by := false) -> bool
godot/scripts/play.gd:340 static func unapprove(h: Dictionary) -> void
godot/scripts/play.gd:345 static func families(tid := -1) -> int
godot/scripts/play.gd:357 static func brush(planned: Array, at: Vector2, radius: float, add: bool, town_for := Callable()) -> int
godot/scripts/play.gd:382 static func settle(planned: Array, origin: Vector2, cap := Callable(), arrivals = 0) -> Dictionary
godot/scripts/play.gd:464 static func arrival_rate(n_families: int, wealth: float) -> float
godot/scripts/play.gd:475 static func arrival_seconds(n_families: int, wealth: float, speed: String) -> float
```

## godot/scripts/plot_draw.gd
22.7 KB, 647 lines. Plot drawing plan (D1 to D5, 16 Dec 2026): house plots drawn by hand, as zones the game's planner fills.
```
godot/scripts/plot_draw.gd:32 static func ready() -> void
godot/scripts/plot_draw.gd:40 static func on() -> bool
godot/scripts/plot_draw.gd:45 static func reset() -> void
godot/scripts/plot_draw.gd:57 static func how() -> String
godot/scripts/plot_draw.gd:61 static func say(what: String) -> String
godot/scripts/plot_draw.gd:66 static func houses_n(n: int) -> String
godot/scripts/plot_draw.gd:70 static func colour(name: String) -> Color
godot/scripts/plot_draw.gd:80 static func fixed_extra(stored: Dictionary) -> Array
godot/scripts/plot_draw.gd:104 static func all_houses() -> Array
godot/scripts/plot_draw.gd:112 static func zone_of(pid: String) -> int
godot/scripts/plot_draw.gd:123 static func reach(px_per_m: float, house := false) -> float
godot/scripts/plot_draw.gd:133 static func snap(p: Vector2, rings: Array, r_lane: float, in_lane := Callable(), r_house := -1.0) -> Dictionary
godot/scripts/plot_draw.gd:189 static func _ring(rings: Array, id: String) -> Dictionary
godot/scripts/plot_draw.gd:196 static func _at_s(pts: PackedVector2Array, s: float) -> Vector2
godot/scripts/plot_draw.gd:205 static func _s_on(g: Dictionary, p: Vector2) -> float
godot/scripts/plot_draw.gd:225 static func link(a: Dictionary, b: Dictionary, rings: Array) -> PackedVector2Array
godot/scripts/plot_draw.gd:270 static func _walk(pts: PackedVector2Array, s0: float, s1: float, closed: bool, p0: Vector2, p1: Vector2) -> PackedVector2Array
godot/scripts/plot_draw.gd:284 static func _length(w: PackedVector2Array) -> float
godot/scripts/plot_draw.gd:292 static func outline(list: Array, rings: Array, closed := true) -> PackedVector2Array
godot/scripts/plot_draw.gd:311 static func _bb(poly: PackedVector2Array) -> Rect2
godot/scripts/plot_draw.gd:323 static func cut(shape: PackedVector2Array, obstacles: Array) -> Array
godot/scripts/plot_draw.gd:361 static func _take_out(pieces: Array, o: PackedVector2Array, holes_too: bool) -> Array
godot/scripts/plot_draw.gd:382 static func _area(poly: PackedVector2Array) -> float
godot/scripts/plot_draw.gd:392 static func _inner_spot(poly: PackedVector2Array, holes: Array) -> Vector2
godot/scripts/plot_draw.gd:416 static func inside(poly: PackedVector2Array, holes: Array, q: Vector2) -> bool
godot/scripts/plot_draw.gd:426 static func zone_at(q: Vector2) -> int
godot/scripts/plot_draw.gd:449 static func _state() -> Dictionary
godot/scripts/plot_draw.gd:455 static func _put(s: Dictionary, free: Callable) -> void
godot/scripts/plot_draw.gd:485 static func _known(s: Dictionary) -> Dictionary
godot/scripts/plot_draw.gd:497 static func _drop_pieces(h: Dictionary, free: Callable, knew: Dictionary) -> void
godot/scripts/plot_draw.gd:505 static func strip(w: Array) -> Dictionary
godot/scripts/plot_draw.gd:517 static func drop_house(z: Dictionary, pid: String) -> void
godot/scripts/plot_draw.gd:526 static func wedge_by(w: Array, h: Dictionary) -> bool
godot/scripts/plot_draw.gd:535 static func snapshot(approves := []) -> void
godot/scripts/plot_draw.gd:546 static func undo_step(free := Callable()) -> bool
godot/scripts/plot_draw.gd:560 static func redo_step(free := Callable()) -> bool
godot/scripts/plot_draw.gd:588 static func _take_back(pids: Array) -> Dictionary
godot/scripts/plot_draw.gd:604 static func told(redone := false) -> String
godot/scripts/plot_draw.gd:616 static func add_zone(pts: Array, piece: Dictionary, town: int) -> int
godot/scripts/plot_draw.gd:626 static func new_pid(zid: int) -> String
godot/scripts/plot_draw.gd:636 static func to_save() -> Dictionary
godot/scripts/plot_draw.gd:640 static func from_save(d) -> void
```

## godot/scripts/plot_edit.gd
18.3 KB, 555 lines. Plan G1 (v1.204): changing suggested plots by hand. Rules and state only: which plots are picked, the
```
godot/scripts/plot_edit.gd:22 static func ready() -> void
godot/scripts/plot_edit.gd:27 static func on() -> bool
godot/scripts/plot_edit.gd:32 static func reset() -> void
godot/scripts/plot_edit.gd:41 static func say(what: String, n = "", more := {}) -> String
godot/scripts/plot_edit.gd:49 static func plots_n(n: int) -> String
godot/scripts/plot_edit.gd:57 static func fixed_extra(stored: Dictionary) -> Array
godot/scripts/plot_edit.gd:72 static func _num(x: float) -> String
godot/scripts/plot_edit.gd:77 static func limits_why(poly: Array) -> String
godot/scripts/plot_edit.gd:143 static func clash_why(poly: Array, lane_dist: Callable, half_w: float, keep_out: Array, others: Array, piazza_front := false, slack := 0.12) -> String
godot/scripts/plot_edit.gd:176 static func shape(base: Dictionary, poly: Array) -> Dictionary
godot/scripts/plot_edit.gd:210 static func moved(h: Dictionary, i: int, to: Vector2) -> Array
godot/scripts/plot_edit.gd:218 static func side_by_side(p: Array, q: Array) -> bool
godot/scripts/plot_edit.gd:231 static func rows(plots: Array) -> Array
godot/scripts/plot_edit.gd:263 static func merge_plan(plots: Array) -> Dictionary
godot/scripts/plot_edit.gd:281 static func _along(line: Array, s: float) -> Array
godot/scripts/plot_edit.gd:293 static func _length(line: Array) -> float
godot/scripts/plot_edit.gd:301 static func _ray_hit(from: Vector2, way: Vector2, line: Array)
godot/scripts/plot_edit.gd:318 static func _front_in_lane(a: Vector2, b: Vector2, lane_dist: Callable, half_w: float) -> bool
godot/scripts/plot_edit.gd:333 static func recut_plan(plots: Array, n: int, lane_dist := Callable(), half_w := 0.0) -> Dictionary
godot/scripts/plot_edit.gd:404 static func snapshot() -> void
godot/scripts/plot_edit.gd:411 static func undo_step() -> bool
godot/scripts/plot_edit.gd:422 static func _new_id(kind: String) -> String
godot/scripts/plot_edit.gd:429 static func keep_shape(h: Dictionary, poly: Array) -> String
godot/scripts/plot_edit.gd:438 static func keep_merged(order: Array, poly: Array) -> String
godot/scripts/plot_edit.gd:455 static func keep_recut(order: Array, polys: Array) -> Array
godot/scripts/plot_edit.gd:477 static func keep_bare(plots: Array) -> int
godot/scripts/plot_edit.gd:492 static func bare_at(at: Vector2) -> String
godot/scripts/plot_edit.gd:500 static func give_back(id: String) -> bool
godot/scripts/plot_edit.gd:508 static func drop_cut(lane_dist: Callable, half_w: float) -> int
godot/scripts/plot_edit.gd:530 static func toggle_pick(id: String) -> void
godot/scripts/plot_edit.gd:538 static func clear_pick() -> bool
godot/scripts/plot_edit.gd:547 static func to_save() -> Dictionary
godot/scripts/plot_edit.gd:551 static func from_save(d: Dictionary) -> void
```

## godot/scripts/plot_field.gd
80.4 KB, 1857 lines. The town (at first, v1.18, a field for trying out paths): draws the lanes, yards and houses that scripts/plots.gd
```
godot/scripts/plot_field.gd:23 func _ready() -> void
godot/scripts/plot_field.gd:117 func refresh_soon(replan := false) -> void
godot/scripts/plot_field.gd:139 func soon() -> bool
godot/scripts/plot_field.gd:144 func _apart(part: Callable) -> void
godot/scripts/plot_field.gd:154 func old_town() -> bool
godot/scripts/plot_field.gd:159 func town_behind() -> bool
godot/scripts/plot_field.gd:164 func _town_ahead() -> void
godot/scripts/plot_field.gd:201 func refresh(replan := true, by_parts := false) -> void
godot/scripts/plot_field.gd:213 func _re_plan(replan: bool) -> void
godot/scripts/plot_field.gd:256 func _re_grow() -> void
godot/scripts/plot_field.gd:284 func _re_settle(by_parts: bool) -> void
godot/scripts/plot_field.gd:371 func _with_houses(houses_new: Array, part: Callable) -> void
godot/scripts/plot_field.gd:379 func finish_rules() -> void
godot/scripts/plot_field.gd:384 func rules_due() -> bool
godot/scripts/plot_field.gd:389 func _walks_ahead() -> void
godot/scripts/plot_field.gd:396 func _refresh_rest(t0: int, t1: int) -> void
godot/scripts/plot_field.gd:403 func _rest_ground() -> void
godot/scripts/plot_field.gd:433 func _rest_day() -> void
godot/scripts/plot_field.gd:442 func _rest_day_trades() -> void
godot/scripts/plot_field.gd:451 func _rest_day_after() -> void
godot/scripts/plot_field.gd:464 func _rest_drawing(t0: int, t1: int) -> void
godot/scripts/plot_field.gd:555 func _drop_steps() -> void
godot/scripts/plot_field.gd:566 func finish_steps() -> void
godot/scripts/plot_field.gd:574 func _one_step(until := 0) -> void
godot/scripts/plot_field.gd:590 func _run_step(st: Array) -> void
godot/scripts/plot_field.gd:604 func _some_steps() -> void
godot/scripts/plot_field.gd:631 func _edges_ahead() -> void
godot/scripts/plot_field.gd:643 func _ground_steps() -> void
godot/scripts/plot_field.gd:659 func owner_town(at: Vector2, with_sites := false) -> int
godot/scripts/plot_field.gd:665 func town_on_map(at: Vector2, with_sites := false, hks = null) -> int
godot/scripts/plot_field.gd:696 func _follow_camera() -> void
godot/scripts/plot_field.gd:710 func _site_for(id: String)
godot/scripts/plot_field.gd:725 func crowded(waited := 0) -> bool
godot/scripts/plot_field.gd:736 func hungry(who: String) -> void
godot/scripts/plot_field.gd:741 func purse(want: float) -> float
godot/scripts/plot_field.gd:752 func _process(delta: float) -> void
godot/scripts/plot_field.gd:817 func save_game(slot: String) -> void
godot/scripts/plot_field.gd:827 func _save_said(what: String) -> void
godot/scripts/plot_field.gd:836 func load_game(slot: String) -> void
godot/scripts/plot_field.gd:857 func new_game() -> void
godot/scripts/plot_field.gd:865 func set_view(v: String) -> void
godot/scripts/plot_field.gd:876 func show_again() -> void
godot/scripts/plot_field.gd:884 func _ground_under(pos: Vector2) -> bool
godot/scripts/plot_field.gd:905 func _unhandled_input(e: InputEvent) -> void
godot/scripts/plot_field.gd:1034 func _click() -> void
godot/scripts/plot_field.gd:1169 func _click_use() -> void
godot/scripts/plot_field.gd:1274 func _back_words(s: Dictionary) -> String
godot/scripts/plot_field.gd:1300 func service_under(pos: Vector2)
godot/scripts/plot_field.gd:1337 func _click_on_it(s: Dictionary, from: Vector3, dir: Vector3) -> bool
godot/scripts/plot_field.gd:1355 func house_between(to: Vector3) -> bool
godot/scripts/plot_field.gd:1373 func house_under(pos: Vector2)
godot/scripts/plot_field.gd:1397 func roads() -> RoadTool
godot/scripts/plot_field.gd:1403 func finish_path() -> void
godot/scripts/plot_field.gd:1433 func route_round(pts: Array, closed := false) -> Dictionary
godot/scripts/plot_field.gd:1454 func _no_sea(r: Dictionary, closed: bool) -> Dictionary
godot/scripts/plot_field.gd:1472 func _no_ramp(r: Dictionary, closed: bool) -> Dictionary
godot/scripts/plot_field.gd:1487 func is_cliff(q: Vector2) -> bool
godot/scripts/plot_field.gd:1494 func _no_cliff(r: Dictionary, closed: bool) -> Dictionary
godot/scripts/plot_field.gd:1519 func _cart_rule(r: Dictionary, closed: bool) -> Dictionary
godot/scripts/plot_field.gd:1534 func _path_len(pts: Array) -> float
godot/scripts/plot_field.gd:1542 func cart_refusal(so_far: Array, to: Vector2) -> String
godot/scripts/plot_field.gd:1552 func set_cart_mode(v: bool) -> void
godot/scripts/plot_field.gd:1559 func _route_why(r: Dictionary) -> String
godot/scripts/plot_field.gd:1577 func _route_round(pts: Array, closed := false) -> Dictionary
godot/scripts/plot_field.gd:1671 static func _round_wall(L: PackedVector2Array, by: float) -> Array
godot/scripts/plot_field.gd:1680 func _off_walls(pts: Array) -> Array
godot/scripts/plot_field.gd:1704 func _no_wall(r: Dictionary, closed: bool) -> Dictionary
godot/scripts/plot_field.gd:1715 func undo_point() -> void
godot/scripts/plot_field.gd:1722 func cancel_path() -> void
godot/scripts/plot_field.gd:1735 func drop_half_done() -> void
godot/scripts/plot_field.gd:1763 func hand_turns() -> bool
godot/scripts/plot_field.gd:1768 static func _wheel_way(b: int) -> int
godot/scripts/plot_field.gd:1774 func turn_in_hand(by: int) -> bool
godot/scripts/plot_field.gd:1797 func _placing_turns() -> bool
godot/scripts/plot_field.gd:1802 func set_tool(t: String) -> void
godot/scripts/plot_field.gd:1854 func load_example(name: String) -> void
```

## godot/scripts/plot_rows.gd
55.9 KB, 1374 lines. Part B of the plots run (v1.347 on): how houses fit together. The planner (plots.gd) lays houses along the lanes one after another. What is
```
godot/scripts/plot_rows.gd:20 static func note(t: String) -> void
godot/scripts/plot_rows.gd:25 static func on(P: Plots, part: String) -> bool
godot/scripts/plot_rows.gd:29 static func num(P: Plots, key: String) -> float
godot/scripts/plot_rows.gd:36 static func side_of(poly: Array, o: Vector2, n: Vector2) -> Array
godot/scripts/plot_rows.gd:51 static func hull(points: Array) -> Array
godot/scripts/plot_rows.gd:59 static func past(want: Array, other: Array, keep: Array, slack := 0.15) -> Array
godot/scripts/plot_rows.gd:90 static func carve(P: Plots, want: Array, keep: Array, skip: Dictionary) -> Array
godot/scripts/plot_rows.gd:120 static func clear(P: Plots, poly: Array) -> Array
godot/scripts/plot_rows.gd:133 static func plainer(poly: Array, keep: Array, most: int, wall: float, slack := 0.25) -> Array
godot/scripts/plot_rows.gd:178 static func shortest(poly: Array) -> float
godot/scripts/plot_rows.gd:187 static func built_well(P: Plots, poly: Array, least: float) -> Array
godot/scripts/plot_rows.gd:199 static func no_spikes(poly: Array, by: float) -> Array
godot/scripts/plot_rows.gd:211 static func from_front(poly: Array, a: Vector2, b: Vector2) -> Array
godot/scripts/plot_rows.gd:232 static func parts_of(poly: Array) -> Array
godot/scripts/plot_rows.gd:253 static func _largest(poly: Array, cuts: int) -> Array
godot/scripts/plot_rows.gd:290 static func stored(h: Dictionary) -> bool
godot/scripts/plot_rows.gd:295 static func may(h: Dictionary) -> bool
godot/scripts/plot_rows.gd:300 static func climb(P: Plots, a: Vector2, b: Vector2) -> float
godot/scripts/plot_rows.gd:306 static func good(P: Plots, poly: Array, was: float, most: int) -> bool
godot/scripts/plot_rows.gd:323 static func apply(P: Plots, j: int, poly: Array) -> void
godot/scripts/plot_rows.gd:342 static func beside(P: Plots, j: int, at_b: bool) -> int
godot/scripts/plot_rows.gd:353 static func rows_of(P: Plots) -> Array
godot/scripts/plot_rows.gd:368 static func turn(h1: Dictionary, h2: Dictionary) -> float
godot/scripts/plot_rows.gd:373 static func loop_of(P: Plots, pi: int) -> Array
godot/scripts/plot_rows.gd:397 static func fills(P: Plots) -> bool
godot/scripts/plot_rows.gd:403 static func settle(P: Plots, outline: PackedVector2Array, all := false) -> void
godot/scripts/plot_rows.gd:430 static func around(P: Plots, poly: Array) -> Dictionary
godot/scripts/plot_rows.gd:482 static func own_house(P: Plots, poly: Array) -> bool
godot/scripts/plot_rows.gd:494 static func with_ground(P: Plots, list: Array, poly: Array, level := false) -> Array
godot/scripts/plot_rows.gd:552 static func fitted(P: Plots, room: Array, keep: Array, was: float) -> Array
godot/scripts/plot_rows.gd:563 static func take_in(P: Plots, poly: Array) -> bool
godot/scripts/plot_rows.gd:615 static func better(P: Plots, best: Dictionary, set_: Dictionary, poly: Array, area: float, less := 0.0) -> Dictionary
godot/scripts/plot_rows.gd:637 static func shared(P: Plots, inner: int, outer: int, at_b: bool, poly: Array, level := false) -> Dictionary
godot/scripts/plot_rows.gd:649 static func halved(P: Plots, list: Array, room: Array) -> Dictionary
godot/scripts/plot_rows.gd:682 static func ring_with(P: Plots, j: int, poly: Array) -> Array
godot/scripts/plot_rows.gd:701 static func in_ring(P: Plots, c: Vector2) -> bool
godot/scripts/plot_rows.gd:712 static func stays_open(P: Plots, c: Vector2) -> bool
godot/scripts/plot_rows.gd:717 static func corner_with(P: Plots, j: int, poly: Array) -> Array
godot/scripts/plot_rows.gd:735 static func lay(P: Plots) -> void
godot/scripts/plot_rows.gd:749 static func close_gaps(P: Plots) -> void
godot/scripts/plot_rows.gd:771 static func grow_corners(P: Plots) -> void
godot/scripts/plot_rows.gd:827 static func edge_of(P: Plots, pi: int, side: float) -> Dictionary
godot/scripts/plot_rows.gd:840 static func inland(E: Dictionary, s: float) -> Vector2
godot/scripts/plot_rows.gd:845 static func deep(P: Plots, pi: int, f: Vector2, u: Vector2, far: float) -> float
godot/scripts/plot_rows.gd:857 static func _lane_behind(P: Plots, at: Vector2, own: int, t: float) -> bool
godot/scripts/plot_rows.gd:864 static func narrow_ends(P: Plots) -> void
godot/scripts/plot_rows.gd:906 static func _last_houses(P: Plots, row: Array, E: Dictionary, way: int, thin: float, point: float, R: Dictionary) -> void
godot/scripts/plot_rows.gd:937 static func _lay_last(P: Plots, row: Array, E: Dictionary, way: int, point: float, best: Dictionary) -> bool
godot/scripts/plot_rows.gd:1017 static func _smaller(poly: Array, by: float) -> Array
godot/scripts/plot_rows.gd:1026 static func halfway(P: Plots, f: Vector2, u: Vector2, far: float) -> Array
godot/scripts/plot_rows.gd:1044 static func depth_free(P: Plots, f: Vector2, u: Vector2, far: float, near: Array, free: Dictionary) -> float
godot/scripts/plot_rows.gd:1076 static func lines(P: Plots) -> void
godot/scripts/plot_rows.gd:1115 static func _with_room(P: Plots, runs: Array, free: Dictionary) -> Array
godot/scripts/plot_rows.gd:1136 static func _walls(P: Plots, r: Dictionary, free: Dictionary) -> void
godot/scripts/plot_rows.gd:1171 static func _depths(P: Plots, r: Dictionary, R: Dictionary) -> void
godot/scripts/plot_rows.gd:1217 static func _one_depth(want: Array, room: Array) -> float
godot/scripts/plot_rows.gd:1227 static func _corners(P: Plots, runs: Array, R: Dictionary) -> void
godot/scripts/plot_rows.gd:1285 static func _runs_on(P: Plots, r: Dictionary, k: int, to_f: Vector2, u: Vector2, to: Vector2) -> bool
godot/scripts/plot_rows.gd:1312 static func _set_backs(P: Plots, runs: Array, free: Dictionary, R: Dictionary) -> void
godot/scripts/plot_rows.gd:1347 static func _faced(P: Plots, w: Dictionary) -> bool
godot/scripts/plot_rows.gd:1355 static func _to_cell(P: Plots, i: int, cell: Array, more := false) -> bool
```

## godot/scripts/plots.gd
94.8 KB, 2571 lines. Path and plot rules for the path-drawing test (v1.18). Rules only: nothing here draws
```
godot/scripts/plots.gd:66 func rs(p: Vector2) -> Vector2
godot/scripts/plots.gd:78 func ws(q: Vector2) -> Vector2
godot/scripts/plots.gd:98 func _init() -> void
godot/scripts/plots.gd:110 func add_path(pts: Array, closed := false, cart := false) -> void
godot/scripts/plots.gd:119 func remove_path(index: int) -> void
godot/scripts/plots.gd:127 func clear() -> void
godot/scripts/plots.gd:137 func load_example(name: String) -> bool
godot/scripts/plots.gd:152 func _save() -> void
godot/scripts/plots.gd:160 func nearest(q: Vector2) -> Dictionary
godot/scripts/plots.gd:180 func snap(q: Vector2, drawing: Array) -> Dictionary
godot/scripts/plots.gd:208 static func smooth(pts: Array, closed: bool, step: float) -> PackedVector2Array
godot/scripts/plots.gd:217 static func _smooth_work(pts: Array, closed: bool, step: float) -> PackedVector2Array
godot/scripts/plots.gd:265 static func _cr(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2
godot/scripts/plots.gd:279 static func _resample(dense: PackedVector2Array, step: float) -> PackedVector2Array
godot/scripts/plots.gd:299 static func _line(pts: PackedVector2Array, closed: bool) -> Dictionary
godot/scripts/plots.gd:324 func _raster() -> void
godot/scripts/plots.gd:443 func lane_at(p: Vector2) -> int
godot/scripts/plots.gd:453 func enclosed_at(p: Vector2) -> bool
godot/scripts/plots.gd:463 func path_bit(index: int) -> int
godot/scripts/plots.gd:469 func generate() -> void
godot/scripts/plots.gd:550 func _put_fixed() -> void
godot/scripts/plots.gd:576 func put_strips(list: Array) -> void
godot/scripts/plots.gd:602 static func strip_by(w: Array, list: Array) -> Array
godot/scripts/plots.gd:625 static func _gap(a: Array, b: Array) -> float
godot/scripts/plots.gd:642 func _front_strips(only := -1) -> void
godot/scripts/plots.gd:706 static func _at(off: PackedVector2Array, cum: PackedFloat32Array, s: float) -> Vector2
godot/scripts/plots.gd:718 static func _front_end(off: PackedVector2Array, cum: PackedFloat32Array, s0: float, w: float) -> float
godot/scripts/plots.gd:734 func _shape(a: Vector2, b: Vector2, na: Vector2, nb: Vector2, d: float) -> Dictionary
godot/scripts/plots.gd:758 func _depth_limit(a: Vector2, b: Vector2, na: Vector2, nb: Vector2) -> float
godot/scripts/plots.gd:775 static func _back(a: Vector2, b: Vector2, away: Vector2) -> Vector2
godot/scripts/plots.gd:782 func _fits(h: Dictionary, ignore := -1) -> bool
godot/scripts/plots.gd:824 func _keep_rounds() -> void
godot/scripts/plots.gd:841 func in_zones(poly: Array) -> bool
godot/scripts/plots.gd:873 func _line_near_zones(pi: int) -> bool
godot/scripts/plots.gd:877 func _poly_near_zones(pts, grow: float) -> bool
godot/scripts/plots.gd:893 func _free_front(front) -> void
godot/scripts/plots.gd:918 static func _overlap(p: Array, q: Array) -> bool
godot/scripts/plots.gd:941 static func _inside(poly: Array, q: Vector2) -> bool
godot/scripts/plots.gd:958 func _depth_behind(a: Vector2, b: Vector2, back: Vector2) -> float
godot/scripts/plots.gd:977 func _depth_rule(avail: float, own: float) -> Array
godot/scripts/plots.gd:990 static func _pick(weights: Dictionary, r: float) -> String
godot/scripts/plots.gd:1006 func _strip(pi: int, side: float) -> void
godot/scripts/plots.gd:1196 func _pave_gaps() -> void
godot/scripts/plots.gd:1209 func _wedge_houses() -> void
godot/scripts/plots.gd:1251 func _arms(ln: Dictionary, at: Vector2, m: int, arm: int) -> Array
godot/scripts/plots.gd:1264 static func crossings(p: PackedVector2Array, q: PackedVector2Array) -> Array
godot/scripts/plots.gd:1283 func _corner_at(j: Vector2, tp: Vector2, tq: Vector2, seen: Dictionary) -> void
godot/scripts/plots.gd:1301 func _wedge_house(j: Vector2, t1: Vector2, t2: Vector2, theta: float, rng: RandomNumberGenerator) -> void
godot/scripts/plots.gd:1387 func _faces() -> void
godot/scripts/plots.gd:1498 func _yards() -> void
godot/scripts/plots.gd:1561 static func _boss(b: PackedInt32Array, i: int) -> int
godot/scripts/plots.gd:1568 static func _join(b: PackedInt32Array, i: int, j: int) -> void
godot/scripts/plots.gd:1578 func lane_length() -> float
godot/scripts/plots.gd:1590 func summary() -> Dictionary
godot/scripts/plots.gd:1618 func lane_dist(p: Vector2) -> float
godot/scripts/plots.gd:1637 func lane_on_it(poly: Array, inside: float) -> bool
godot/scripts/plots.gd:1662 func lane_bits(c: Vector2, r: float) -> Array
godot/scripts/plots.gd:1682 func nearest_sample(p: Vector2) -> Array
godot/scripts/plots.gd:1719 func enclosed_spots() -> Array
godot/scripts/plots.gd:1746 static func _area(poly: Array) -> float
godot/scripts/plots.gd:1754 static func _centre(poly: Array) -> Vector2
godot/scripts/plots.gd:1762 static func _min_corner(poly: Array) -> float
godot/scripts/plots.gd:1781 func _clear(poly: Array, ignore: int) -> bool
godot/scripts/plots.gd:1823 func _ray_reach(o: Vector2, u: Vector2, ignore: int, reach_lane: float, reach_house: float) -> float
godot/scripts/plots.gd:1857 func _set_shape(h: Dictionary, poly: Array) -> void
godot/scripts/plots.gd:1871 func _stretch_backs() -> void
godot/scripts/plots.gd:1924 func _apron(p: Vector2, q: Vector2, out: Vector2, own := -1) -> void
godot/scripts/plots.gd:1966 func _apron_piece(shape: PackedVector2Array, own: int) -> void
godot/scripts/plots.gd:2001 func _pave(poly: Array) -> void
godot/scripts/plots.gd:2006 static func _ccw(poly: PackedVector2Array) -> PackedVector2Array
godot/scripts/plots.gd:2013 static func _simplify(poly: Array, small: float, max_corners: int, big: float) -> Array
godot/scripts/plots.gd:2038 static func _blunt(poly: Array, sharp: float, width: float, tips: Array) -> Array
godot/scripts/plots.gd:2061 func _fill_pockets() -> void
godot/scripts/plots.gd:2075 func _pockets_in(near: Rect2) -> bool
godot/scripts/plots.gd:2232 static func _chamfer(d: PackedInt32Array, w: int, h: int) -> void
godot/scripts/plots.gd:2267 func _pocket_pieces(outline: PackedVector2Array, first_new: int) -> void
godot/scripts/plots.gd:2279 func _left_over(outline: PackedVector2Array) -> Array
godot/scripts/plots.gd:2328 func _parts(outline: PackedVector2Array) -> Array
godot/scripts/plots.gd:2335 func _convex(poly: Array) -> Array
godot/scripts/plots.gd:2351 static func _without(ground: PackedVector2Array, cut: PackedVector2Array) -> Array
godot/scripts/plots.gd:2381 func _pocket_part(poly: Array, first_new: int) -> void
```

## godot/scripts/press_yard.gd
13.2 KB, 335 lines. O2 (28 Dec 2026, Adam: "far too big a footprint ... just make it a new house type for now"): the olive press is a
```
godot/scripts/press_yard.gd:14 static func ready() -> void
godot/scripts/press_yard.gd:20 static func as_use(kind: String) -> String
godot/scripts/press_yard.gd:25 static func count(houses: Array, use: String, tid: int) -> int
godot/scripts/press_yard.gd:36 static func along_front(length: float, taken: Array, mid: float, fits: Callable) -> Array
godot/scripts/press_yard.gd:64 func _init(field: PlotField) -> void
godot/scripts/press_yard.gd:70 func why_not(h) -> String
godot/scripts/press_yard.gd:83 func make(h) -> String
godot/scripts/press_yard.gd:95 func now() -> Dictionary
godot/scripts/press_yard.gd:104 func back(was: Dictionary) -> void
godot/scripts/press_yard.gd:115 func load_of(tid: int) -> Array
godot/scripts/press_yard.gd:132 func houses() -> Array
godot/scripts/press_yard.gd:137 func places(h: Dictionary) -> Array
godot/scripts/press_yard.gd:150 func _bays(h: Dictionary, i: int) -> Array
godot/scripts/press_yard.gd:155 func _at_front(h: Dictionary) -> Array
godot/scripts/press_yard.gd:203 func _in_yard(h: Dictionary, at_wall: Array) -> Array
godot/scripts/press_yard.gd:245 func _ground(q: Vector2) -> float
godot/scripts/press_yard.gd:249 func _in_house(q: Vector2, own: Dictionary) -> bool
godot/scripts/press_yard.gd:256 static func _round(at: Vector2, r: float) -> Array
godot/scripts/press_yard.gd:260 func _free(at: Vector2, r: float, h: Dictionary, ways: Array, stands: Array) -> bool
godot/scripts/press_yard.gd:291 func beside(h: Dictionary, w: Dictionary) -> bool
godot/scripts/press_yard.gd:296 func rounds() -> Array
godot/scripts/press_yard.gd:306 func draw(root: Node3D) -> void
godot/scripts/press_yard.gd:323 func _slab(mb: MeshBuilder, P: Dictionary) -> void
```

## godot/scripts/production_ui.gd
36.4 KB, 928 lines. P2, made anew by UI2 (28 Dec 2026, after docs/mockups/new-cards/production.png): the production screen, one dark card. Left: every good with two bars, made
```
godot/scripts/production_ui.gd:36 func _init() -> void
godot/scripts/production_ui.gd:41 static func C() -> Dictionary
godot/scripts/production_ui.gd:46 static func say(path: String) -> String
godot/scripts/production_ui.gd:51 func build() -> void
godot/scripts/production_ui.gd:129 func towns() -> Array
godot/scripts/production_ui.gd:138 static func _isle(tid: int) -> int
godot/scripts/production_ui.gd:144 func open(with_good := "", same := false) -> void
godot/scripts/production_ui.gd:164 func close() -> void
godot/scripts/production_ui.gd:170 func _unhandled_key_input(ev: InputEvent) -> void
godot/scripts/production_ui.gd:180 func jump(at: Vector2, words: String) -> void
godot/scripts/production_ui.gd:192 func refresh(bit := false) -> void
godot/scripts/production_ui.gd:230 func _store_now(ids: Array) -> void
godot/scripts/production_ui.gd:241 func _now_sig(ids: Array) -> String
godot/scripts/production_ui.gd:248 func _fill_head(ids: Array) -> void
godot/scripts/production_ui.gd:301 static func _name(tid: int) -> String
godot/scripts/production_ui.gd:305 func _pick(what: String, tid: int) -> void
godot/scripts/production_ui.gd:316 func _fill_list(rows: Array) -> void
godot/scripts/production_ui.gd:352 func setup(screen: ProductionUI, key: String) -> void
godot/scripts/production_ui.gd:376 func _spot(from: float, to: float) -> Control
godot/scripts/production_ui.gd:385 func show_row(row: Dictionary, on: bool) -> void
godot/scripts/production_ui.gd:396 func mark() -> String
godot/scripts/production_ui.gd:399 func _said_sign(v: VBoxContainer) -> void
godot/scripts/production_ui.gd:409 func _said_store(v: VBoxContainer) -> void
godot/scripts/production_ui.gd:412 func _draw() -> void
godot/scripts/production_ui.gd:448 func said_want(v: VBoxContainer, r: Dictionary) -> void
godot/scripts/production_ui.gd:459 func said_store(v: VBoxContainer, r: Dictionary) -> void
godot/scripts/production_ui.gd:484 func _fill_right(ids: Array) -> void
godot/scripts/production_ui.gd:539 func _track() -> void
godot/scripts/production_ui.gd:548 func spoils() -> bool
godot/scripts/production_ui.gd:552 func _fill_chart(O: Dictionary) -> void
godot/scripts/production_ui.gd:578 func _fill_soon(ids: Array) -> void
godot/scripts/production_ui.gd:589 func _fill_state() -> void
godot/scripts/production_ui.gd:651 func verdict(ids: Array, days := 1) -> String
godot/scripts/production_ui.gd:657 func _said_need(v: VBoxContainer) -> void
godot/scripts/production_ui.gd:663 func _said_good(v: VBoxContainer, ids: Array, O: Dictionary) -> void
godot/scripts/production_ui.gd:677 func _go_fix() -> void
godot/scripts/production_ui.gd:689 func _fill_facts(ids: Array, O: Dictionary) -> void
godot/scripts/production_ui.gd:714 func _fact(parent: Node, nm: String, pic: String, n: String, words: String, lit: bool, action: Callable) -> Button
godot/scripts/production_ui.gd:731 func _turn_graph(to: String) -> void
godot/scripts/production_ui.gd:739 func _fill_limits() -> void
godot/scripts/production_ui.gd:780 func _word(words: String) -> Label
godot/scripts/production_ui.gd:787 func _said_limit(v: VBoxContainer, tid: int) -> void
godot/scripts/production_ui.gd:802 func _again() -> void
godot/scripts/production_ui.gd:811 func show_box(what: String) -> void
godot/scripts/production_ui.gd:837 func _copy(to: Array) -> void
godot/scripts/production_ui.gd:846 func _who_box(done: Callable) -> void
godot/scripts/production_ui.gd:880 func _place_line(parent: Node, nm: String, words: String, places: Array, hard: bool, n: int, wide: float) -> void
godot/scripts/production_ui.gd:908 static func _title(key: String) -> String
godot/scripts/production_ui.gd:914 static func level_of(key: String) -> int
```

## godot/scripts/prop_kit.gd
12.9 KB, 254 lines. The prop kit: reads data/kit_props.json (plus kit_market, kit_goods, kit_plants, kit_textured, kit_dockhouse, kit_dock and kit_boats) and puts the Blender-made props (tools/kit/props/)
```
godot/scripts/prop_kit.gd:28 static func ready() -> void
godot/scripts/prop_kit.gd:58 static func ids(group: String) -> Array
godot/scripts/prop_kit.gd:63 static func variants(id: String) -> Array
godot/scripts/prop_kit.gd:69 static func size(id: String, variant := "") -> Vector3
godot/scripts/prop_kit.gd:79 static func add(parent: Node3D, id: String, at: Vector3, yaw_deg := 0.0, variant := "", colours := {}, scale := 1.0) -> Node3D
godot/scripts/prop_kit.gd:117 static func rough() -> Dictionary
godot/scripts/prop_kit.gd:123 static func _rough_mat(m: StandardMaterial3D) -> ShaderMaterial
godot/scripts/prop_kit.gd:140 static func _paint(node: Node, colours: Dictionary) -> void
godot/scripts/prop_kit.gd:173 static func _surface(slot: String, src: StandardMaterial3D, colours: Dictionary) -> StandardMaterial3D
godot/scripts/prop_kit.gd:197 static func plant_colours(on: GeometryInstance3D, colours: Dictionary) -> void
godot/scripts/prop_kit.gd:204 static func _mat(slot: String, src: StandardMaterial3D, colours: Dictionary) -> StandardMaterial3D
godot/scripts/prop_kit.gd:241 static func profile() -> PackedFloat32Array
```

## godot/scripts/props.gd
5.2 KB, 108 lines. Small things built in code: pots with plants, washing lines, oil jars.
```
godot/scripts/props.gd:15 static func pot(mb: MeshBuilder, rng: RandomNumberGenerator, at: Vector3, s := 1.0, colourful := 0.35) -> void
godot/scripts/props.gd:67 static func pot_row(mb: MeshBuilder, rng: RandomNumberGenerator, a: Vector3, b: Vector3, count: int, out: Vector3) -> void
godot/scripts/props.gd:76 static func washing_line(mb: MeshBuilder, rng: RandomNumberGenerator, a: Vector3, b: Vector3, bunting := false) -> void
godot/scripts/props.gd:103 static func jar(mb: MeshBuilder, at: Vector3, s := 1.0) -> void
```

## godot/scripts/quality.gd
10.6 KB, 283 lines. GS1 (28 Dec 2026): the graphics settings: what is chosen, where it is kept, and the ONE place that sets it (before: v1.273, three levels). Numbers and
```
godot/scripts/quality.gd:21 static func ready() -> void
godot/scripts/quality.gd:44 static func read(path: String) -> Dictionary
godot/scripts/quality.gd:51 static func sound(d: Variant) -> Dictionary
godot/scripts/quality.gd:61 static func can() -> bool
godot/scripts/quality.gd:68 static func choice(setting: String) -> String
godot/scripts/quality.gd:74 static func numbers(setting: String) -> Dictionary
godot/scripts/quality.gd:79 static func on(setting: String) -> bool
godot/scripts/quality.gd:84 static func level() -> String
godot/scripts/quality.gd:96 static func level_word() -> String
godot/scripts/quality.gd:102 static func told() -> String
godot/scripts/quality.gd:113 static func _note(setting: String, to: String) -> bool
godot/scripts/quality.gd:124 static func set_one(setting: String, to: String, keep := true) -> bool
godot/scripts/quality.gd:134 static func set_level(l: String, keep := true) -> bool
godot/scripts/quality.gd:147 static func back(keep := true) -> void
godot/scripts/quality.gd:152 static func _all(to: Dictionary, keep: bool) -> void
godot/scripts/quality.gd:161 static func _changed(what: Array, keep: bool) -> void
godot/scripts/quality.gd:173 static func _sums() -> void
godot/scripts/quality.gd:180 static func apply(vp: Viewport, env: Environment, sun: DirectionalLight3D = null, moon: DirectionalLight3D = null, sea: ShaderMaterial = null, what := []) -> void
godot/scripts/quality.gd:237 static func corners() -> bool
godot/scripts/quality.gd:242 static func sea_look(m: ShaderMaterial) -> void
godot/scripts/quality.gd:255 static func sea_back(m: ShaderMaterial) -> void
godot/scripts/quality.gd:264 static func reach(n: GeometryInstance3D, kind: StringName, metres: float) -> void
godot/scripts/quality.gd:270 static func _reach(n: GeometryInstance3D) -> void
godot/scripts/quality.gd:276 static func too_far(far_sq: float) -> bool
godot/scripts/quality.gd:281 static func no_props(dist: float) -> bool
```

## godot/scripts/quay.gd
42.9 KB, 1024 lines. Q1 (stone and quay run, 23 Dec 2026): a stone quay. The player draws its sea edge; the ground between that edge and what
```
godot/scripts/quay.gd:12 static func ready() -> void
godot/scripts/quay.gd:17 static func on() -> bool
godot/scripts/quay.gd:22 static func length(pts: Array) -> float
godot/scripts/quay.gd:29 static func cost(area: float) -> Dictionary
godot/scripts/quay.gd:34 static func back(paid: Dictionary, share: float) -> Dictionary
godot/scripts/quay.gd:40 static func parts(poly: Array, extra := 0.0) -> Array
godot/scripts/quay.gd:55 static func line(clicks: Array, bent: Array) -> Dictionary
godot/scripts/quay.gd:95 static func _bend(a: Vector2, p: Vector2, q: Vector2, b: Vector2) -> Array
godot/scripts/quay.gd:116 static func stretches(n: int, turns) -> Array
godot/scripts/quay.gd:129 static func plan(raw: Array, deck: float, W: Dictionary, turns = null) -> Dictionary
godot/scripts/quay.gd:371 static func _to_side(n: Vector2, along: Vector2, end: int) -> float
godot/scripts/quay.gd:381 static func _reach(a: Vector2, d: Vector2, g0: float, deck: float, W: Dictionary, most: float, wall := INF, exact := false) -> Array
godot/scripts/quay.gd:425 static func _slots_filled(poly: PackedVector2Array, pts: Array, deck: float, W: Dictionary) -> PackedVector2Array
godot/scripts/quay.gd:452 static func gaps_filled(poly: PackedVector2Array, pts: Array, deck: float, W: Dictionary) -> PackedVector2Array
godot/scripts/quay.gd:505 static func _is_gap(q: PackedVector2Array, poly: PackedVector2Array, pts: Array, deck: float, W: Dictionary, near: Array) -> bool
godot/scripts/quay.gd:552 static func box_of(poly: PackedVector2Array) -> Rect2
godot/scripts/quay.gd:559 static func _facing(poly: PackedVector2Array) -> PackedVector2Array
godot/scripts/quay.gd:569 static func laid_on(rings: Array, outline_: PackedVector2Array) -> Dictionary
godot/scripts/quay.gd:600 static func _solid_both(a: Dictionary, b: Dictionary) -> bool
godot/scripts/quay.gd:612 static func _tongues_off(poly: PackedVector2Array, pts: Array) -> PackedVector2Array
godot/scripts/quay.gd:635 static func _only_paved(R: Dictionary, poly: PackedVector2Array) -> bool
godot/scripts/quay.gd:666 static func _bare_ends_off(R: Dictionary, poly: PackedVector2Array) -> PackedVector2Array
godot/scripts/quay.gd:694 static func to_shore(p: Vector2, ground: Callable) -> Vector2
godot/scripts/quay.gd:731 static func _to_land(p: Vector2, land: Callable, most := -1.0) -> Vector2
godot/scripts/quay.gd:751 static func _turned(pts: Array) -> float
godot/scripts/quay.gd:763 static func _uphill(p: Vector2, land: Callable) -> Vector2
godot/scripts/quay.gd:773 static func _wall(a: Vector2, d: Vector2, own: int, pts: Array, bars: Array) -> float
godot/scripts/quay.gd:789 static func _on_line(pts: Array, s: float) -> Array
godot/scripts/quay.gd:799 static func _free_ends(R: Dictionary, stop: Callable) -> void
godot/scripts/quay.gd:816 static func _ends_down(R: Dictionary, ground: Callable) -> void
godot/scripts/quay.gd:831 static func _between(pts: Array, turns: Array, s0: float, s1: float) -> Array
godot/scripts/quay.gd:848 static func size(poly: PackedVector2Array) -> float
godot/scripts/quay.gd:856 static func tidy(poly: PackedVector2Array, pts: Array, tol: float) -> PackedVector2Array
godot/scripts/quay.gd:889 static func runs(poly: Array, pts: Array, least: float, turns = null) -> Array
godot/scripts/quay.gd:920 static func spot(L: Dictionary, t: float) -> Array
godot/scripts/quay.gd:935 static func beside(L: Dictionary, t: float, long: float) -> Array
godot/scripts/quay.gd:954 static func nearest(L: Dictionary, p: Vector2) -> Array
godot/scripts/quay.gd:968 static func outline(poly: Array) -> PackedVector2Array
godot/scripts/quay.gd:974 static func plainer(p: PackedVector2Array, tol: float, ring: bool) -> PackedVector2Array
godot/scripts/quay.gd:1015 static func on_edge(p: Vector2, pts: Array, within := 0.08) -> bool
godot/scripts/quay.gd:1023 static func away(poly: Array, p: Vector2) -> float
```

## godot/scripts/quay_laying.gd
20.4 KB, 517 lines. K-quay (26 Dec 2026, Adam: "Quay stone by stone sounds great"): in what order the stones of a quay are laid, and how that is drawn. Drawing only.
```
godot/scripts/quay_laying.gd:49 static func ready() -> void
godot/scripts/quay_laying.gd:54 static func on() -> bool
godot/scripts/quay_laying.gd:59 func _init(s: Dictionary, ground: Callable) -> void
godot/scripts/quay_laying.gd:79 func start(node_: Node3D, ring: PackedVector2Array, ground: Callable, tint: Color, floor_mat: Material) -> void
godot/scripts/quay_laying.gd:121 static func _reversed(ring: PackedVector2Array) -> PackedVector2Array
godot/scripts/quay_laying.gd:128 func spot(p: Vector2) -> Vector2
godot/scripts/quay_laying.gd:134 func _metre(u: float) -> int
godot/scripts/quay_laying.gd:139 func key(at: Vector3, what: int, up := 1.0) -> float
godot/scripts/quay_laying.gd:146 func turn(at: Vector3, what: int, up := 1.0) -> float
godot/scripts/quay_laying.gd:151 func _turn(u: float, d: float, at: Vector3, what: int, up: float) -> float
godot/scripts/quay_laying.gd:169 func _settle(K: Array) -> void
godot/scripts/quay_laying.gd:199 func number(turn_: float) -> float
godot/scripts/quay_laying.gd:208 func material(m: Material) -> ShaderMaterial
godot/scripts/quay_laying.gd:225 func _say(m: ShaderMaterial) -> void
godot/scripts/quay_laying.gd:233 static func _shader(from: Shader) -> Shader
godot/scripts/quay_laying.gd:263 static func _squares(ring: PackedVector2Array) -> Dictionary
godot/scripts/quay_laying.gd:293 func _square(p: Vector2) -> int
godot/scripts/quay_laying.gd:299 func _within(q: PackedVector2Array) -> Array
godot/scripts/quay_laying.gd:307 func more(ms: float) -> bool
godot/scripts/quay_laying.gd:339 func _add(n: Node3D) -> void
godot/scripts/quay_laying.gd:346 func _pave_row(box: Rect2) -> void
godot/scripts/quay_laying.gd:378 func _put_paving() -> void
godot/scripts/quay_laying.gd:412 func _fill_at(p: Vector2) -> Array
godot/scripts/quay_laying.gd:426 func _fill_row(box: Rect2) -> void
godot/scripts/quay_laying.gd:454 func _put_fill() -> void
godot/scripts/quay_laying.gd:486 static func at_turn(node: Node3D, turn: float, until := false) -> void
godot/scripts/quay_laying.gd:494 static func turned(root: Node) -> Array
godot/scripts/quay_laying.gd:499 func go(share: float, was: float, upto: float, grow: float, things: Array) -> void
godot/scripts/quay_laying.gd:508 static func turn_things(share: float, was: float, upto: float, grow: float, things: Array) -> void
```

## godot/scripts/quay_stone.gd
17.5 KB, 334 lines. no description
```
godot/scripts/quay_stone.gd:12 static func draw(root: Node3D, s: Dictionary, ground: Callable, stop: Callable, gaps: Array, flights: Array, doors: Array, tint: Color, floor_mat: Material, lay: QuayLaying = null, R: Meets = null) -> void
godot/scripts/quay_stone.gd:241 static func _core_rows(mb: MeshBuilder, lay: QuayLaying, a: Vector2, b: Vector2, ya: float, yb: float, top: float, o: Vector2, col: Color) -> void
godot/scripts/quay_stone.gd:256 static func _steps(sw: StoneWall, w: Dictionary, tint: Color, key: int, capped := false) -> void
godot/scripts/quay_stone.gd:285 static func outward(poly: PackedVector2Array) -> PackedVector2Array
godot/scripts/quay_stone.gd:299 static func _opened(ring: PackedVector2Array, doors: Array, codes := PackedInt32Array(), others := PackedInt32Array()) -> Array
godot/scripts/quay_stone.gd:326 static func fine(poly: PackedVector2Array, step: float) -> PackedVector2Array
```

## godot/scripts/quay_tool.gd
68.5 KB, 1491 lines. Q1 (stone and quay run): the Quay tool, and the quays that stand, for plot_field.gd: what the player clicks, the preview, building
```
godot/scripts/quay_tool.gd:21 func _init(field: PlotField) -> void
godot/scripts/quay_tool.gd:28 static func deck() -> float
godot/scripts/quay_tool.gd:33 func standing() -> Array
godot/scripts/quay_tool.gd:42 func at(p: Vector2, near := 0.0) -> Dictionary
godot/scripts/quay_tool.gd:50 func run_at(p: Vector2) -> Array
godot/scripts/quay_tool.gd:67 func seaward(p: Vector2) -> Vector2
godot/scripts/quay_tool.gd:73 func gaps(s: Dictionary) -> Array
godot/scripts/quay_tool.gd:85 func world(mid: Vector2, far: float, but := {}, begun := true) -> Dictionary
godot/scripts/quay_tool.gd:174 func _walls(box: Rect2, list: Array) -> Dictionary
godot/scripts/quay_tool.gd:214 func mend() -> bool
godot/scripts/quay_tool.gd:256 func _to_hold(s: Dictionary) -> Array
godot/scripts/quay_tool.gd:268 func _held_steps(s: Dictionary, at_: Array, solid: Array, key := "") -> Dictionary
godot/scripts/quay_tool.gd:283 static func held_at(h: Dictionary, at_: Array) -> Array
godot/scripts/quay_tool.gd:294 static func _grown(poly: Array, by: float) -> Array
godot/scripts/quay_tool.gd:301 func look(p: Array, turns = null) -> Dictionary
godot/scripts/quay_tool.gd:317 func edge(to := Vector2.INF) -> Dictionary
godot/scripts/quay_tool.gd:322 func bend(yes: bool) -> void
godot/scripts/quay_tool.gd:331 func ui_key() -> String
godot/scripts/quay_tool.gd:335 func hint() -> String
godot/scripts/quay_tool.gd:343 func short(P: Dictionary) -> String
godot/scripts/quay_tool.gd:351 func check(P: Dictionary, final := false) -> String
godot/scripts/quay_tool.gd:366 func drawing() -> bool
godot/scripts/quay_tool.gd:373 func here() -> Vector2
godot/scripts/quay_tool.gd:383 func click() -> void
godot/scripts/quay_tool.gd:407 func not_here(p: Vector2) -> String
godot/scripts/quay_tool.gd:424 func words(P: Dictionary) -> String
godot/scripts/quay_tool.gd:439 func _look_again() -> void
godot/scripts/quay_tool.gd:444 func _say(t: String) -> void
godot/scripts/quay_tool.gd:451 func finish() -> bool
godot/scripts/quay_tool.gd:468 static func front(poly: Array, pts: Array, turns = null) -> Array
godot/scripts/quay_tool.gd:483 func build(P: Dictionary) -> String
godot/scripts/quay_tool.gd:530 func holds(s: Dictionary) -> String
godot/scripts/quay_tool.gd:543 func undo() -> bool
godot/scripts/quay_tool.gd:555 func drop() -> void
godot/scripts/quay_tool.gd:563 func again() -> bool
godot/scripts/quay_tool.gd:575 func preview(mb: MeshBuilder) -> void
godot/scripts/quay_tool.gd:643 func draw(root: Node3D, s: Dictionary, bare := false, by_stones := false) -> QuayLaying
godot/scripts/quay_tool.gd:695 func laid(s: Dictionary) -> void
godot/scripts/quay_tool.gd:701 func forget() -> void
godot/scripts/quay_tool.gd:714 func hosts(s: Dictionary) -> Array
godot/scripts/quay_tool.gd:727 func bollard_near(p: Vector2, far: float) -> Vector2
godot/scripts/quay_tool.gd:745 func land_y(p: Vector2) -> float
godot/scripts/quay_tool.gd:752 func ways(s: Dictionary) -> Array
godot/scripts/quay_tool.gd:780 func joined(s: Dictionary, seen := []) -> bool
godot/scripts/quay_tool.gd:797 func lane_way(s: Dictionary) -> Dictionary
godot/scripts/quay_tool.gd:880 static func _through(b: Array, a: Vector2, to: Vector2) -> bool
godot/scripts/quay_tool.gd:889 func _way_from(poly: PackedVector2Array, e: Array, by: float, in_: float, half: float, U: Array) -> Dictionary
godot/scripts/quay_tool.gd:912 func _on_paving(s: Dictionary) -> Array
godot/scripts/quay_tool.gd:921 func doors(s: Dictionary) -> Array
godot/scripts/quay_tool.gd:932 func _touch(s: Dictionary) -> Dictionary
godot/scripts/quay_tool.gd:989 func _on_from(s: Dictionary, T: Dictionary, solid: Array, gaps_too := false) -> Array
godot/scripts/quay_tool.gd:1017 func _find_ways(s: Dictionary, joined_too := true) -> Array
godot/scripts/quay_tool.gd:1094 func _one_place(s: Dictionary, out: Array, touch: Dictionary, solid: Array) -> Array
godot/scripts/quay_tool.gd:1159 static func _strip(top: Vector2, way: Vector2, long: float, half: float, more: float) -> PackedVector2Array
godot/scripts/quay_tool.gd:1164 static func _flight_strip(w: Dictionary, more: float) -> PackedVector2Array
godot/scripts/quay_tool.gd:1168 static func _meet(a: PackedVector2Array, b: PackedVector2Array) -> bool
godot/scripts/quay_tool.gd:1173 static func way_on(at_: Vector2, r: Dictionary, y: float) -> Dictionary
godot/scripts/quay_tool.gd:1182 func _flight(s: Dictionary, at_: Array, solid: Array) -> Dictionary
godot/scripts/quay_tool.gd:1204 func _flight_at(s: Dictionary, at_: Array, solid: Array, off: float, how: Array, only := []) -> Dictionary
godot/scripts/quay_tool.gd:1254 func _clear(p: Vector2, out: Vector2, long: float, half: float, solid: Array) -> bool
godot/scripts/quay_tool.gd:1265 func hold(on := true) -> bool
godot/scripts/quay_tool.gd:1276 func steps_y(p: Vector2, y := -INF) -> float
godot/scripts/quay_tool.gd:1308 func ground(s: Dictionary) -> Dictionary
godot/scripts/quay_tool.gd:1341 func things(s: Dictionary) -> Array
godot/scripts/quay_tool.gd:1402 func _rng(s: Dictionary) -> RandomNumberGenerator
godot/scripts/quay_tool.gd:1409 static func _free(ws: Array, p: Vector2, far: float) -> bool
godot/scripts/quay_tool.gd:1418 func bollards(s: Dictionary, ws: Array, rng: RandomNumberGenerator = null) -> Array
godot/scripts/quay_tool.gd:1446 func _heaps(s: Dictionary, ws: Array, spots: Array, sets: Array, base: Array, beside: Array) -> Array
godot/scripts/quay_tool.gd:1464 func _about(s: Dictionary, ws: Array) -> Array
godot/scripts/quay_tool.gd:1469 func _heap_at(s: Dictionary, way: Array, sp: Array, S: Dictionary, base: Array, beside: Array) -> Dictionary
```

## godot/scripts/rain.gd
7.5 KB, 188 lines. RAIN1 (31 Dec 2026): rain, for the looks only: no rule of the game knows of it. Numbers: data/rain.json. The node is there only while the switch is on
```
godot/scripts/rain.gd:16 static func ready() -> void
godot/scripts/rain.gd:23 static func on() -> bool
godot/scripts/rain.gd:28 static func season(day: int) -> String
godot/scripts/rain.gd:37 static func spell(game: int, day: int, of_season: String) -> Vector2
godot/scripts/rain.gd:49 static func at(game: int, day: int, hour: float, of_season: String, dawn := 6.0) -> float
godot/scripts/rain.gd:57 static func soaked(game: int, day: int, hour: float, dawn := 6.0) -> float
godot/scripts/rain.gd:68 static func _wet_ground(k: float) -> void
godot/scripts/rain.gd:78 static func see(m: Node, tell := true) -> void
godot/scripts/rain.gd:94 func _init() -> void
godot/scripts/rain.gd:122 static func _v(a: Array) -> Vector3
godot/scripts/rain.gd:126 func _exit_tree() -> void
godot/scripts/rain.gd:130 func _now() -> float
godot/scripts/rain.gd:142 func _process(_delta: float) -> void
godot/scripts/rain.gd:166 func dull(day: float) -> void
```

## godot/scripts/ramp_ground.gd
22.3 KB, 503 lines. R2 (plots, checks and cliffs run, 25 Dec 2026): where a ramp from a piazza fits that ends on open ground, on a lane or a path. Rules only, no
```
godot/scripts/ramp_ground.gd:25 static func find(T: Array, W: Dictionary, how := {}) -> Dictionary
godot/scripts/ramp_ground.gd:61 static func stand(T: Array, W: Dictionary, m: Dictionary) -> Dictionary
godot/scripts/ramp_ground.gd:87 static func keep(m: Dictionary, r: Dictionary) -> void
godot/scripts/ramp_ground.gd:94 static func _why(bad: Dictionary) -> String
godot/scripts/ramp_ground.gd:108 static func _ways(T: Array, W: Dictionary) -> Array
godot/scripts/ramp_ground.gd:140 static func _cost(r: Dictionary) -> float
godot/scripts/ramp_ground.gd:159 static func _try(T: Array, turn: int, slant: float, clear: float, W: Dictionary, need: PackedInt32Array, most := INF) -> Dictionary
godot/scripts/ramp_ground.gd:221 static func _frame(T: Array, turn: int, slant: float, clear: float, edge: PackedVector2Array) -> Dictionary
godot/scripts/ramp_ground.gd:242 static func _dense(poly: PackedVector2Array) -> PackedVector2Array
godot/scripts/ramp_ground.gd:253 static func _foot(r: Dictionary, long: float, W: Dictionary) -> Vector3
godot/scripts/ramp_ground.gd:264 static func _length(r: Dictionary, long: float, low: float, tilt: float) -> void
godot/scripts/ramp_ground.gd:270 static func _tip(r: Dictionary) -> void
godot/scripts/ramp_ground.gd:275 static func _backs(r: Dictionary, W: Dictionary) -> String
godot/scripts/ramp_ground.gd:307 static func _finish(r: Dictionary, long: float, W: Dictionary, need: PackedInt32Array) -> String
godot/scripts/ramp_ground.gd:374 static func _earth(r: Dictionary, W: Dictionary) -> bool
godot/scripts/ramp_ground.gd:392 static func _touch(a: PackedVector2Array, b: PackedVector2Array, far: float) -> bool
godot/scripts/ramp_ground.gd:405 static func crosses(shape: PackedVector2Array, p: Vector2, q: Vector2) -> bool
godot/scripts/ramp_ground.gd:414 static func _lane(r: Dictionary, L: Dictionary, edge: PackedVector2Array) -> String
godot/scripts/ramp_ground.gd:459 static func _reaching(W: Dictionary) -> PackedInt32Array
godot/scripts/ramp_ground.gd:471 static func _met(r: Dictionary, W: Dictionary) -> Dictionary
godot/scripts/ramp_ground.gd:501 static func cart_over(d: float, up: float) -> bool
```

## godot/scripts/ramp_join.gd
8.2 KB, 175 lines. W2 (stone and quay run, 23 Dec 2026): the stone way from the top of a boat ramp to the piazza or lane behind it. Rules
```
godot/scripts/ramp_join.gd:7 static func cfg() -> Dictionary
godot/scripts/ramp_join.gd:16 static func find(at: Vector2, dir: Vector2, deck: float, targets: Array, ground: Callable, blocked: Callable, half := -1.0, inside := 0.0, flat := 0.0, only_flat := false) -> Dictionary
godot/scripts/ramp_join.gd:39 static func way(at: Vector2, dir: Vector2, deck: float, t: Dictionary, ground: Callable, blocked: Callable, wide := -1.0, flat := 0.4) -> Dictionary
godot/scripts/ramp_join.gd:115 static func half_of(r: Dictionary) -> float
godot/scripts/ramp_join.gd:120 static func even(p: PackedVector2Array, step: float) -> PackedVector2Array
godot/scripts/ramp_join.gd:138 static func beside(r: Dictionary, p: Vector2) -> Array
godot/scripts/ramp_join.gd:154 static func tread_y(r: Dictionary, b: Array) -> float
godot/scripts/ramp_join.gd:164 static func shape(r: Dictionary, half: float, from := 0.0, to := INF) -> PackedVector2Array
```

## godot/scripts/ramp_laying.gd
8.3 KB, 169 lines. N11 (28 Dec 2026, Adam: "The boat ramp is built stone by stone, as the quay is"): in what order the stones of a boat ramp are laid. Drawing only.
```
godot/scripts/ramp_laying.gd:20 func _init(s: Dictionary, r: Dictionary, deck_: float, ground: Callable) -> void
godot/scripts/ramp_laying.gd:39 static func outline(s: Dictionary) -> PackedVector2Array
godot/scripts/ramp_laying.gd:50 func part(name: String, u: float, off := 0.0) -> float
godot/scripts/ramp_laying.gd:56 func sett(b: BoatRamp.Bits, k: int, n: int, x: float) -> void
godot/scripts/ramp_laying.gd:61 func number(turn_: float) -> float
godot/scripts/ramp_laying.gd:65 func turn(at: Vector3, what: int, up := 1.0) -> float
godot/scripts/ramp_laying.gd:89 func beside_way(p: Vector2) -> bool
godot/scripts/ramp_laying.gd:94 func stake(q: Vector2) -> float
godot/scripts/ramp_laying.gd:100 func fill(root: Node3D, ground: Callable) -> void
```

## godot/scripts/ramp_lip.gd
11.8 KB, 207 lines. K5 (26 Dec 2026, Adam: "make the boat ramp lip softer", "less straight"): the upper end of a boat ramp that joins nothing. Its paving ended there on a ruler's line on the
```
godot/scripts/ramp_lip.gd:8 static func cfg() -> Dictionary
godot/scripts/ramp_lip.gd:15 static func edge(u: float, hw: float, phase: Vector3, soft: Array) -> float
godot/scripts/ramp_lip.gd:24 static func lies(y: float, g: float, d: float) -> float
godot/scripts/ramp_lip.gd:30 static func stands(top: Vector2, dir: Vector2) -> Array
godot/scripts/ramp_lip.gd:44 static func level(p: Vector2, on: Array) -> float
godot/scripts/ramp_lip.gd:52 static func phases(at: Vector2) -> Vector3
godot/scripts/ramp_lip.gd:59 static func kerb_stops(at: Vector2, side: int, p: Vector2, t: Vector2, y: float, ground: Callable) -> float
godot/scripts/ramp_lip.gd:71 static func paving(mb: MeshBuilder, mat: String, at: Vector2, c: Vector2, t: Vector2, hw: float, back: float, high: Callable, stops: Array, ground: Callable, flat := 0.0, on := [], works: RampLaying = null) -> void
godot/scripts/ramp_lip.gd:139 static func stones(foot: LaneStone.Foot, at: Vector2, c: Vector2, t: Vector2, hw: float, y: float, stops: Array, ground: Callable, tint: Color, free: Callable) -> MeshInstance3D
```

## godot/scripts/ramp_stone.gd
11.9 KB, 213 lines. R1 (plots, checks and cliffs run): a ramp's stones: cobbles like the paving it stands on, a wall of the quay's own stones under each open side
```
godot/scripts/ramp_stone.gd:13 static func draw(root: Node3D, r: Dictionary, ground: Callable, tint: Color, floor_mat: Material, works: StepLaying = null) -> void
godot/scripts/ramp_stone.gd:180 static func mouth(r: Dictionary) -> PackedVector2Array
godot/scripts/ramp_stone.gd:190 static func _at(r: Dictionary, s: float, back: float) -> Vector2
godot/scripts/ramp_stone.gd:196 static func ribs(from: float, to: float, at: Callable) -> Array
godot/scripts/ramp_stone.gd:211 static func rib(sw: StoneWall, c: Array, half: float, tint: Color, key: int) -> void
```

## godot/scripts/ramp_tool.gd
59.7 KB, 1351 lines. R1 (plots, checks and cliffs run): Logistics, "Steps into a ramp": which flights of public steps there are, what the player sees and clicks,
```
godot/scripts/ramp_tool.gd:19 func _init(field: PlotField) -> void
godot/scripts/ramp_tool.gd:24 static func words() -> Dictionary
godot/scripts/ramp_tool.gd:33 func on_quay(s: Dictionary, out: Array, touch: Dictionary, solid: Array) -> void
godot/scripts/ramp_tool.gd:53 func of_quay(s: Dictionary, w: Dictionary, out: Array, touch: Dictionary, solid: Array) -> Dictionary
godot/scripts/ramp_tool.gd:105 func as_way(r: Dictionary, was: Dictionary, from: Array) -> Dictionary
godot/scripts/ramp_tool.gd:112 func world(s: Dictionary, but: Dictionary, out: Array, solid: Array) -> Dictionary
godot/scripts/ramp_tool.gd:165 func quay_way(s: Dictionary, qw: Dictionary) -> Dictionary
godot/scripts/ramp_tool.gd:172 func of_way(s: Dictionary, qw: Dictionary) -> Dictionary
godot/scripts/ramp_tool.gd:201 func _heads(s: Dictionary, qw: Dictionary) -> Array
godot/scripts/ramp_tool.gd:254 func boat_way(at: Vector2, r: Dictionary) -> Dictionary
godot/scripts/ramp_tool.gd:261 func _soft_boat(r: Dictionary) -> Dictionary
godot/scripts/ramp_tool.gd:271 func stairs_left(s: Dictionary, all: Array) -> Array
godot/scripts/ramp_tool.gd:279 func _slope_from(head: Vector2) -> Dictionary
godot/scripts/ramp_tool.gd:296 func on_ground(s := {}) -> Array
godot/scripts/ramp_tool.gd:301 func _of_piazzas(s: Dictionary) -> Array
godot/scripts/ramp_tool.gd:338 func _as_they_stood() -> Array
godot/scripts/ramp_tool.gd:359 func _ground_key() -> int
godot/scripts/ramp_tool.gd:368 func made_key() -> int
godot/scripts/ramp_tool.gd:373 func drawn_key() -> int
godot/scripts/ramp_tool.gd:379 func _pad_of(m: Dictionary) -> Dictionary
godot/scripts/ramp_tool.gd:393 func _edge(s: Dictionary) -> PackedVector2Array
godot/scripts/ramp_tool.gd:406 func _edge_at(s: Dictionary, at: Vector2, way: Vector2) -> Vector2
godot/scripts/ramp_tool.gd:417 func _pinned(s: Dictionary, m: Dictionary) -> Array
godot/scripts/ramp_tool.gd:430 func pins(s: Dictionary) -> Array
godot/scripts/ramp_tool.gd:449 func of_pad(s: Dictionary, st: Array, how: Dictionary, others: Array) -> Dictionary
godot/scripts/ramp_tool.gd:483 func land_at(p: Vector2) -> float
godot/scripts/ramp_tool.gd:488 func _past_lane(p: Vector2) -> bool
godot/scripts/ramp_tool.gd:500 func open_world(s: Dictionary, st: Array, others: Array) -> Dictionary
godot/scripts/ramp_tool.gd:599 func under_ramps(li: int) -> PackedByteArray
godot/scripts/ramp_tool.gd:616 func for_a_ramp(e: Dictionary, lanes: Array) -> bool
godot/scripts/ramp_tool.gd:633 func _led_here(m: Dictionary, q: Vector2) -> bool
godot/scripts/ramp_tool.gd:639 func led_by(li: int) -> Dictionary
godot/scripts/ramp_tool.gd:649 func _by_ramp(m: Dictionary, q: Vector2, more: float) -> bool
godot/scripts/ramp_tool.gd:656 func lane_feet() -> Array
godot/scripts/ramp_tool.gd:665 func ramp_lines() -> Array
godot/scripts/ramp_tool.gd:670 func in_way(shape: Array) -> String
godot/scripts/ramp_tool.gd:679 func lead(p: Vector2) -> Dictionary
godot/scripts/ramp_tool.gd:688 func _of_head(head: Vector2) -> Array
godot/scripts/ramp_tool.gd:697 func _offer_pad(head: Vector2) -> Dictionary
godot/scripts/ramp_tool.gd:706 func _keep(m: Dictionary, r: Dictionary) -> void
godot/scripts/ramp_tool.gd:721 func _came_in(s: Dictionary, head: Vector2) -> Array
godot/scripts/ramp_tool.gd:732 func with_came_in(s: Dictionary, ents: Array) -> Array
godot/scripts/ramp_tool.gd:744 func _ends_near(m: Dictionary) -> Array
godot/scripts/ramp_tool.gd:755 func _to_steps(m: Dictionary) -> bool
godot/scripts/ramp_tool.gd:776 func lane_ramp(li: int) -> PackedByteArray
godot/scripts/ramp_tool.gd:796 func is_ramp(li: int, i: int) -> bool
godot/scripts/ramp_tool.gd:802 func _lane_of(m: Dictionary) -> Array
godot/scripts/ramp_tool.gd:823 static func _nearest(pts: PackedVector2Array, p: Vector2) -> int
godot/scripts/ramp_tool.gd:831 func too_steep(li: int, from: int, to: int) -> String
godot/scripts/ramp_tool.gd:841 func tidy() -> void
godot/scripts/ramp_tool.gd:880 func _state(m: Dictionary) -> String
godot/scripts/ramp_tool.gd:940 func _follow(m: Dictionary) -> void
godot/scripts/ramp_tool.gd:961 func _offer_quay(q: Dictionary, w: Dictionary) -> Dictionary
godot/scripts/ramp_tool.gd:968 func flights() -> Array
godot/scripts/ramp_tool.gd:1004 static func _steps_shape(w: Dictionary) -> Array
godot/scripts/ramp_tool.gd:1014 func under() -> Dictionary
godot/scripts/ramp_tool.gd:1050 func offer(F: Dictionary) -> Dictionary
godot/scripts/ramp_tool.gd:1091 func pick(yes: bool) -> void
godot/scripts/ramp_tool.gd:1100 func ui_key() -> String
godot/scripts/ramp_tool.gd:1104 func hint() -> String
godot/scripts/ramp_tool.gd:1109 func say(F: Dictionary) -> String
godot/scripts/ramp_tool.gd:1122 static func _alone(r: Dictionary) -> bool
godot/scripts/ramp_tool.gd:1126 func click() -> void
godot/scripts/ramp_tool.gd:1184 func mark_for(F: Dictionary, r: Dictionary) -> Dictionary
godot/scripts/ramp_tool.gd:1206 func put(m: Dictionary) -> void
godot/scripts/ramp_tool.gd:1212 func _before(m: Dictionary) -> Array
godot/scripts/ramp_tool.gd:1218 func _marks_of(F: Dictionary) -> Array
godot/scripts/ramp_tool.gd:1230 func preview(mb: MeshBuilder) -> void
godot/scripts/ramp_tool.gd:1275 func _ramp_marks(mb: MeshBuilder, r: Dictionary, col: Color) -> void
godot/scripts/ramp_tool.gd:1306 func _way_marks(mb: MeshBuilder, r: Dictionary, col: Color) -> void
godot/scripts/ramp_tool.gd:1323 func _lane_marks(mb: MeshBuilder, F: Dictionary, col: Color, rim: Color) -> void
godot/scripts/ramp_tool.gd:1341 func _line_marks(mb: MeshBuilder, pts: Array, ys: Array, col: Color, more := 0.0) -> void
```

## godot/scripts/ramp_wash.gd
2.9 KB, 60 lines. R1 (stone and quay run): the sea washing up a boat ramp and draining back: a sheet laid over the ramp's stones, drawn by
```
godot/scripts/ramp_wash.gd:9 static func on() -> bool
godot/scripts/ramp_wash.gd:14 static func add(root: Node3D, deck: float, slope: float, length: float, calm: String) -> void
godot/scripts/ramp_wash.gd:41 static func _mat(calm: String) -> ShaderMaterial
```

## godot/scripts/ramp_winch.gd
6.8 KB, 171 lines. P2 (26 Dec 2026): the hand winch at the top of a boat ramp, in the place of the old capstan of the ramp's model: two posts, a drum that lies across, an iron crank. It is drawn
```
godot/scripts/ramp_winch.gd:14 static func lies() -> Transform3D
godot/scripts/ramp_winch.gd:21 static func stands() -> Vector3
godot/scripts/ramp_winch.gd:27 static func side() -> float
godot/scripts/ramp_winch.gd:33 static func add(ramp: Node3D, slip: Node3D, deck: float, top: Vector2) -> void
godot/scripts/ramp_winch.gd:55 static func drum(top: Vector2) -> Node3D
godot/scripts/ramp_winch.gd:60 static func clear() -> void
godot/scripts/ramp_winch.gd:65 static func _without_capstan(m: Mesh) -> Mesh
godot/scripts/ramp_winch.gd:90 static func _ready() -> void
godot/scripts/ramp_winch.gd:138 static func _beam(st: SurfaceTool, a: Vector3, b: Vector3, wide: float, deep: float) -> void
godot/scripts/ramp_winch.gd:146 static func _round(st: SurfaceTool, x0: float, x1: float, r: float, up := 0.0) -> void
godot/scripts/ramp_winch.gd:157 static func _coils(st: SurfaceTool, x0: float, x1: float, r: float, thick: float, n: int) -> void
```

## godot/scripts/ramps.gd
23.8 KB, 567 lines. R1 (plots, checks and cliffs run, 24 Dec 2026): a flight of public steps made into a ramp that carts can use. Rules only, no drawing and no
```
godot/scripts/ramps.gd:20 static func ready() -> void
godot/scripts/ramps.gd:25 static func reset() -> void
godot/scripts/ramps.gd:30 static func to_save() -> Array
godot/scripts/ramps.gd:35 static func mark_out(m: Dictionary) -> Dictionary
godot/scripts/ramps.gd:42 static func from_save(list) -> void
godot/scripts/ramps.gd:48 static func mark_in(e: Dictionary) -> Dictionary
godot/scripts/ramps.gd:58 static func add(m: Dictionary) -> void
godot/scripts/ramps.gd:63 static func drop(m: Dictionary) -> void
godot/scripts/ramps.gd:69 static func marked(of: String, at: Vector2, far := 1.0) -> Dictionary
godot/scripts/ramps.gd:79 static func moved(of: String, from: Vector2, to: Vector2) -> void
godot/scripts/ramps.gd:87 static func one_in(grade: float) -> String
godot/scripts/ramps.gd:101 static func find(tops: Array, low: float, W: Dictionary) -> Dictionary
godot/scripts/ramps.gd:144 static func again(T: Array, turn: int, clear: float, long: float, low: float, W: Dictionary) -> Dictionary
godot/scripts/ramps.gd:151 static func _why(tops: Array, low: float, W: Dictionary) -> String
godot/scripts/ramps.gd:180 static func _fit(T: Array, turn: int, clear: float, long: float, low: float, W: Dictionary) -> Dictionary
godot/scripts/ramps.gd:244 static func _back(top: Vector2, into: Vector2, run: Vector2, long: float, before: float, poly: PackedVector2Array) -> PackedVector2Array
godot/scripts/ramps.gd:260 static func _hit(p: Vector2, way: Vector2, far: float, poly: PackedVector2Array) -> float
godot/scripts/ramps.gd:271 static func _shut_out(r: Dictionary, W: Dictionary, one := 0.0) -> Dictionary
godot/scripts/ramps.gd:331 static func _line(r: Dictionary, s: float) -> Vector2
godot/scripts/ramps.gd:336 static func back_at(r: Dictionary, s: float) -> float
godot/scripts/ramps.gd:343 static func shape(r: Dictionary, less := 0.0, foot := 0.0, out := 0.0) -> PackedVector2Array
godot/scripts/ramps.gd:366 static func walled(r: Dictionary) -> PackedVector2Array
godot/scripts/ramps.gd:372 static func outer(r: Dictionary, foot := 0.0, out := 0.0) -> PackedVector2Array
godot/scripts/ramps.gd:379 static func height(r: Dictionary, s: float) -> float
godot/scripts/ramps.gd:384 static func surface(r: Dictionary, s: float, b: float) -> float
godot/scripts/ramps.gd:393 static func y_at(r: Dictionary, p: Vector2) -> float
godot/scripts/ramps.gd:412 static func box(r: Dictionary) -> Rect2
godot/scripts/ramps.gd:424 static func on(r: Dictionary, p: Vector2) -> bool
godot/scripts/ramps.gd:432 static func join(r: Dictionary, paved: Callable) -> void
godot/scripts/ramps.gd:467 static func sill_at(r: Dictionary, u: float) -> Vector2
godot/scripts/ramps.gd:476 static func way(r: Dictionary) -> Array
godot/scripts/ramps.gd:497 static func stretch(pts: PackedVector2Array, ys: PackedFloat32Array, i: int, least: float) -> Array
godot/scripts/ramps.gd:526 static func _slope(pts: PackedVector2Array, ys: PackedFloat32Array, k: int) -> float
godot/scripts/ramps.gd:531 static func steepest(pts: PackedVector2Array, ys: PackedFloat32Array, from: int, to: int) -> float
godot/scripts/ramps.gd:542 static func soften(r: Dictionary, ground: Callable) -> Dictionary
```

## godot/scripts/real_carry.gd
7.0 KB, 155 lines. Real carrying run (claude/real-carrying-plan.md). One switch for the run; numbers in data/real_carry.json.
```
godot/scripts/real_carry.gd:14 static func ready() -> void
godot/scripts/real_carry.gd:28 static func apply() -> void
godot/scripts/real_carry.gd:87 static func speed(who: String) -> float
godot/scripts/real_carry.gd:93 static func turn(to: bool) -> void
godot/scripts/real_carry.gd:103 static func season_words(day: int) -> String
godot/scripts/real_carry.gd:113 static func walk_table(metres: float, hour: float) -> Dictionary
godot/scripts/real_carry.gd:118 static func _holds(boats: Dictionary) -> Dictionary
godot/scripts/real_carry.gd:126 static func _set_holds(boats: Dictionary, h: Dictionary) -> void
godot/scripts/real_carry.gd:134 static func hold_for(hold: int, good: String) -> int
godot/scripts/real_carry.gd:143 static func space_of(good: String) -> int
godot/scripts/real_carry.gd:152 static func arrival_wait(n_families: int) -> float
```

## godot/scripts/records.gd
19.4 KB, 489 lines. P1 (depth run): the production records. Rules only: this file draws nothing. Numbers and
```
godot/scripts/records.gd:35 static func ready() -> void
godot/scripts/records.gd:40 static func reset() -> void
godot/scripts/records.gd:50 static func day_key(good: String) -> String
godot/scripts/records.gd:57 static func name_of(key: String) -> String
godot/scripts/records.gd:68 static func is_stored(key: String) -> bool
godot/scripts/records.gd:74 static func note(tid: int, key: String, reason: String, n: int) -> void
godot/scripts/records.gd:86 static func begin(tid: int, stock: Dictionary, purse: int) -> void
godot/scripts/records.gd:94 static func _blank() -> Dictionary
godot/scripts/records.gd:99 static func why_words(reason: String, good := "") -> String
godot/scripts/records.gd:104 static func _add(e: Dictionary, reason: String, n: int) -> void
godot/scripts/records.gd:116 static func close(tid: int, day: int, stock: Dictionary, purse: int, work := {}, idle := [], shipped := {}) -> Dictionary
godot/scripts/records.gd:211 static func live_day(entry: Dictionary, told: Dictionary, work := {}) -> void
godot/scripts/records.gd:250 static func _not_live(told: Dictionary, work: Dictionary) -> void
godot/scripts/records.gd:277 static func note_seen(entry: Dictionary) -> void
godot/scripts/records.gd:286 static func is_food(key: String) -> bool
godot/scripts/records.gd:292 static func seen_from_past(stocks: Array) -> void
godot/scripts/records.gd:303 static func drop(tid: int) -> void
godot/scripts/records.gd:310 static func keys(tids: Array) -> Array
godot/scripts/records.gd:328 static func series(tids: Array, key: String, field: String, span: int) -> Dictionary
godot/scripts/records.gd:359 static func _food_sum(e: Dictionary, field: String) -> float
godot/scripts/records.gd:375 static func _same(key: String, want: String) -> bool
godot/scripts/records.gd:380 static func latest_by(tids: Array, key: String) -> Dictionary
godot/scripts/records.gd:395 static func latest_idle(tids: Array) -> Array
godot/scripts/records.gd:410 static func latest_who(tids: Array, key: String, side: String) -> Array
godot/scripts/records.gd:445 static func latest_idle_for(tids: Array, key: String) -> Array
godot/scripts/records.gd:455 static func idle_since(w: Dictionary) -> int
godot/scripts/records.gd:471 static func fault(entry: Dictionary) -> String
godot/scripts/records.gd:485 static func idle_words(w: Dictionary) -> String
```

## godot/scripts/red_flags.gd
3.4 KB, 106 lines. ROUGH1: a red flag at every dock, pier head and boat ramp from noon before a rough day until that day is over. Drawing only; which days: rough_sea.gd. Sizes: data/rough_sea.json "flag".
```
godot/scripts/red_flags.gd:12 func _init(f = null) -> void
godot/scripts/red_flags.gd:17 func _process(delta: float) -> void
godot/scripts/red_flags.gd:25 func look() -> void
godot/scripts/red_flags.gd:45 func spots() -> Array
godot/scripts/red_flags.gd:65 func _make() -> void
godot/scripts/red_flags.gd:91 static func _moved(m: Mesh, by: Vector3) -> ArrayMesh
godot/scripts/red_flags.gd:97 func _many(mesh: Mesh, mat: Material) -> MultiMeshInstance3D
```

## godot/scripts/road_tool.gd
13.5 KB, 290 lines. KA3 piece 6 (27 Dec 2026, Adam's photo 22: "drawing road to piazza is currently unclear where it will connect"): where a road that is being drawn joins what stands,
```
godot/scripts/road_tool.gd:18 func _init(field: PlotField) -> void
godot/scripts/road_tool.gd:26 func _record() -> Meets
godot/scripts/road_tool.gd:35 func _sites() -> Array
godot/scripts/road_tool.gd:44 func on_quay(p: Vector2) -> bool
godot/scripts/road_tool.gd:53 func to(p: Vector2) -> Dictionary
godot/scripts/road_tool.gd:96 func _well_in(M: Meets, p: Vector2) -> bool
godot/scripts/road_tool.gd:102 func _turn(pts: Array, at: Vector2, other: Vector2, way: Vector2) -> void
godot/scripts/road_tool.gd:110 func trial(pts: Array, closed: bool) -> Dictionary
godot/scripts/road_tool.gd:163 func preview(mb: MeshBuilder, pts: Array, closed: bool, R: Dictionary) -> void
godot/scripts/road_tool.gd:238 static func _steps(dh: float, rise: float, more: String) -> String
godot/scripts/road_tool.gd:244 func start(mb: MeshBuilder, R: Dictionary) -> void
godot/scripts/road_tool.gd:251 func _across(mb: MeshBuilder, e: Dictionary) -> void
godot/scripts/road_tool.gd:257 func _bar(mb: MeshBuilder, a: Vector2, b: Vector2, y: float, posts: bool) -> void
godot/scripts/road_tool.gd:267 func _outline(mb: MeshBuilder, ring: PackedVector2Array, y: float, half: float, col: Color) -> void
godot/scripts/road_tool.gd:276 func _flight(mb: MeshBuilder, top: Vector2, way: Vector2, long: float, half: float, y: float, y1: float) -> void
godot/scripts/road_tool.gd:289 static func _v(p: Vector2, y: float) -> Vector3
```

## godot/scripts/rod_pose.gd
12.0 KB, 256 lines. N1 (28 Dec 2026): how the man with the rod stands and moves. He is the man of the rope toss (kit/props/gozzo/toss_bones.res, drawn from bones since Y9); his new poses are not kept in
```
godot/scripts/rod_pose.gd:15 static func ready() -> void
godot/scripts/rod_pose.gd:21 static func make(P: Dictionary) -> void
godot/scripts/rod_pose.gd:69 static func row_at(id: String, t: float) -> float
godot/scripts/rod_pose.gd:77 static func at_row(row: float) -> Dictionary
godot/scripts/rod_pose.gd:89 static func _between(K: Array, t: float) -> Dictionary
godot/scripts/rod_pose.gd:131 static func _shut(P: Dictionary, from: Image) -> void
godot/scripts/rod_pose.gd:155 static func _joint(joints: Dictionary, b: int) -> Vector3
godot/scripts/rod_pose.gd:161 static func _hang(M: Array, joints: Dictionary, b: int, B: Basis) -> void
godot/scripts/rod_pose.gd:167 static func _frame(d: Vector3, side: Vector3) -> Basis
godot/scripts/rod_pose.gd:174 static func _pose(p: Dictionary) -> Dictionary
godot/scripts/rod_pose.gd:219 static func _reach(M: Array, J: Dictionary, side: int, to: Vector3, along: Vector3) -> void
```

## godot/scripts/roof_tiles.gd
18.9 KB, 503 lines. R1/R2 (roofs and shadows run, 17 Dec 2026): the 3D tiled clay roof on houses, from the Cala mock-up
```
godot/scripts/roof_tiles.gd:41 func mesh(mat: Material) -> ArrayMesh
godot/scripts/roof_tiles.gd:59 func t(a: Vector3, b: Vector3, cc: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, col: Color, face: Vector3) -> void
godot/scripts/roof_tiles.gd:72 static func ready() -> void
godot/scripts/roof_tiles.gd:116 static func prof(f: float) -> float
godot/scripts/roof_tiles.gd:124 static func material(k: int) -> ShaderMaterial
godot/scripts/roof_tiles.gd:146 static func five() -> Array
godot/scripts/roof_tiles.gd:151 static func pale_of(c: Color) -> Color
godot/scripts/roof_tiles.gd:159 static func set_islands() -> void
godot/scripts/roof_tiles.gd:177 static func set_colours(three: Array) -> void
godot/scripts/roof_tiles.gd:203 static func takes(rmat: String) -> bool
godot/scripts/roof_tiles.gd:209 static func slope(v3: Array, uv: Array, fn: Vector3, U: Vector3, V: Vector3, o: Vector3, seed_c: float, thirds := []) -> void
godot/scripts/roof_tiles.gd:283 static func _clipx(poly: PackedVector2Array, lo: float, hi: float) -> PackedVector2Array
godot/scripts/roof_tiles.gd:305 static func _end(s: Sink, c: int, o: Vector3, U: Vector3, V: Vector3, fn: Vector3, col: Color) -> void
godot/scripts/roof_tiles.gd:327 static func cap(a: Vector3, b: Vector3, seed_c: float, verge: bool) -> void
godot/scripts/roof_tiles.gd:384 static func _skirt(s: Sink, a: Vector3, dir: Vector3, side: Vector3, up: Vector3, len: float, r: float, drop: float, seed_c: float) -> void
godot/scripts/roof_tiles.gd:399 static func dull(mb: MeshBuilder) -> void
godot/scripts/roof_tiles.gd:409 static func slate(mb: MeshBuilder) -> void
godot/scripts/roof_tiles.gd:419 static func attach(root: Node3D, s: Sink, k: int) -> MeshInstance3D
godot/scripts/roof_tiles.gd:439 static func later(root: Node3D, draw: Callable) -> void
godot/scripts/roof_tiles.gd:444 static func pump(ms := -2.0) -> void
godot/scripts/roof_tiles.gd:470 static func model_slots() -> Array
godot/scripts/roof_tiles.gd:479 static func model_tint(src: StandardMaterial3D, col: Color) -> Color
```

## godot/scripts/rope_man.gd
3.9 KB, 80 lines. O3 (28 Dec 2026): the man of the gozzo, bent by bones: the same man, with the same trousers, boots and shirt, whether he tosses the rope (toss_bones.res), rows (row_bones.res), throws the net
```
godot/scripts/rope_man.gd:9 static func read(file: String, key: String, shader: String) -> Dictionary
godot/scripts/rope_man.gd:26 static func row_at(times: PackedFloat32Array, t: float, from := 0, count := -1) -> float
godot/scripts/rope_man.gd:40 static func corners(P: Dictionary, s: int, row: float, only := PackedInt32Array()) -> PackedVector3Array
```

## godot/scripts/rope_toss.gd
5.7 KB, 135 lines. T5 (28 Dec 2026): the rules of the rope that is tossed on to a bollard. Nothing here draws (scripts/toss_show.gd does). A fishing gozzo that comes home to a quay
```
godot/scripts/rope_toss.gd:12 static func loop() -> Dictionary
godot/scripts/rope_toss.gd:23 static func ready() -> void
godot/scripts/rope_toss.gd:33 static func on() -> bool
godot/scripts/rope_toss.gd:38 static func begins() -> float
godot/scripts/rope_toss.gd:44 static func pace(metres: float, leg: float, gather: float) -> float
godot/scripts/rope_toss.gd:57 static func to_go(left: float, metres: float, leg: float, gather: float, v: float) -> float
godot/scripts/rope_toss.gd:77 static func slowed(ph: float, S: Dictionary, day_s: float, metres: float) -> float
godot/scripts/rope_toss.gd:90 static func ungone(x: float, share: float) -> float
godot/scripts/rope_toss.gd:105 static func in_reach(stone: Vector2) -> bool
godot/scripts/rope_toss.gd:111 static func flight(from: Vector3, to: Vector3, u: float) -> Vector3
godot/scripts/rope_toss.gd:117 static func way_left(c: float) -> float
godot/scripts/rope_toss.gd:123 static func rests_at(aside: float) -> float
godot/scripts/rope_toss.gd:129 static func curve(L: Array, c: float) -> float
```

## godot/scripts/rough_sea.gd
6.6 KB, 178 lines. ROUGH1 (31 Dec 2026): the days with a rough sea, and which boats wait for its end. Rules only: nothing here draws. Numbers: data/rough_sea.json. How calm a spot is: calm.gd.
```
godot/scripts/rough_sea.gd:14 static func ready() -> void
godot/scripts/rough_sea.gd:20 static func reset() -> void
godot/scripts/rough_sea.gd:32 static func to_save() -> Dictionary
godot/scripts/rough_sea.gd:36 static func from_save(d) -> void
godot/scripts/rough_sea.gd:48 static func day() -> int
godot/scripts/rough_sea.gd:53 static func rough(d: int) -> bool
godot/scripts/rough_sea.gd:60 static func by_season(d: int) -> bool
godot/scripts/rough_sea.gd:75 static func _pick(what: Array, of: int) -> int
godot/scripts/rough_sea.gd:80 static func seen(phase: float) -> String
godot/scripts/rough_sea.gd:88 static func storm(phase: float) -> float
godot/scripts/rough_sea.gd:98 static func tomorrow() -> void
godot/scripts/rough_sea.gd:106 static func closed(f, d: int, at: Vector2, tid := -1) -> bool
godot/scripts/rough_sea.gd:113 static func holds(f, at: Vector2, tid := -1) -> bool
godot/scripts/rough_sea.gd:118 static func opens(when: float, f, tid: int, at: Vector2) -> float
godot/scripts/rough_sea.gd:126 static func home_today() -> bool
godot/scripts/rough_sea.gd:131 static func calls_off(plan: Dictionary) -> void
godot/scripts/rough_sea.gd:144 static func boat_home(night: bool, phase: float) -> bool
godot/scripts/rough_sea.gd:149 static func routes(f) -> Dictionary
godot/scripts/rough_sea.gd:159 static func route_waits(f, r: Dictionary, course: PackedVector2Array) -> bool
godot/scripts/rough_sea.gd:164 static func look(f) -> void
godot/scripts/rough_sea.gd:177 static func fleet(v: Dictionary) -> Array
```

## godot/scripts/round_stone.gd
21.3 KB, 439 lines. ST3 (29 Dec 2026): stairs round a stone post, in stone (scripts/stair_round.gd says where every step lies). Drawing only. Every step is one worn block, broad outside and narrow
```
godot/scripts/round_stone.gd:10 static func _v(p: Vector2, y: float) -> Vector3
godot/scripts/round_stone.gd:14 static func draw(root: Node3D, F: Dictionary, land: Callable, tint: Color, tread_mat: Material, works: StepLaying = null) -> void
godot/scripts/round_stone.gd:63 static func _face(a: Vector2, b: Vector2, o: Vector2) -> float
godot/scripts/round_stone.gd:69 static func _treads(root: Node3D, R: Dictionary, tint: Color, works: StepLaying) -> void
godot/scripts/round_stone.gd:103 static func _wedge(R: Dictionary, hand: float, kind: int) -> ArrayMesh
godot/scripts/round_stone.gd:171 static func _sheet(mb: MeshBuilder, works: StepLaying, a: Vector2, b: Vector2, a0: float, b0: float, a1: float, b1: float, col: Color, what: int) -> void
godot/scripts/round_stone.gd:179 static func _radial(sw: StoneWall, mb: MeshBuilder, R: Dictionary, a: float, y: float, o: Vector2, land: Callable, tint: Color, back: Color, works: StepLaying) -> void
godot/scripts/round_stone.gd:189 static func _landing(sw: StoneWall, mb: MeshBuilder, F: Dictionary, land: Callable, tint: Color, back: Color, tread_mat: Material, works: StepLaying, PS: Dictionary) -> void
godot/scripts/round_stone.gd:228 static func _post(root: Node3D, R: Dictionary, land: Callable, tint: Color, works: StepLaying, over: float) -> void
godot/scripts/round_stone.gd:260 static func drum() -> ArrayMesh
godot/scripts/round_stone.gd:293 static func edges(F: Dictionary, by := 2) -> Array
godot/scripts/round_stone.gd:315 static func _sides(root: Node3D, sw: StoneWall, mb: MeshBuilder, F: Dictionary, land: Callable, tint: Color, back: Color, works: StepLaying) -> void
godot/scripts/round_stone.gd:358 static func ghost(mb: MeshBuilder, F: Dictionary, c: Color, dark: Color, rim: Color, up: float, f: PlotField) -> void
godot/scripts/round_stone.gd:402 func _init(F: Dictionary, line: PackedVector2Array, ground: Callable, B: Dictionary) -> void
godot/scripts/round_stone.gd:407 func _far(at: Vector3) -> Array
godot/scripts/round_stone.gd:431 func turn(at: Vector3, what: int, _up := 1.0) -> float
```

## godot/scripts/rounds.gd
20.8 KB, 439 lines. O6 (28 Dec 2026): mules and carts (and people, where it costs them next to nothing) carry several goods to several places on one round: 4 fish to one stall, 4 lemons to the next, 4 salted fish to a third,
```
godot/scripts/rounds.gd:16 static func cfg() -> Dictionary
godot/scripts/rounds.gd:21 static func on() -> bool
godot/scripts/rounds.gd:26 static func share(kind: String) -> float
godot/scripts/rounds.gd:30 static func space(good: String) -> int
godot/scripts/rounds.gd:37 static func pairs(from: Vector2, tos: Array, at: Dictionary) -> Array
godot/scripts/rounds.gd:62 static func plan(P: Dictionary, kept: Dictionary, spot: Callable, way: Callable, cart: Callable, breathe := Callable(), back := Callable()) -> void
godot/scripts/rounds.gd:109 static func base_of(li: Dictionary) -> String
godot/scripts/rounds.gd:114 static func gathers(L: Dictionary) -> bool
godot/scripts/rounds.gd:121 static func near_ways(D: LiveDay, e: LiveDay.Way) -> Array
godot/scripts/rounds.gd:133 static func near_lands(D: LiveDay, e: LiveDay.Land) -> Array
godot/scripts/rounds.gd:145 static func _both(D: LiveDay, a: String, b: String, ea: float, eb: float, ca: float, cb: float, mine: Array, theirs: Array, help: bool) -> Dictionary
godot/scripts/rounds.gd:164 static func roomy(groups: Array, n: int, busy: Dictionary, t: float) -> bool
godot/scripts/rounds.gd:172 static func beside(T: Dictionary, D: LiveDay, e: LiveDay.Way, n: int) -> Array
godot/scripts/rounds.gd:202 static func beside_land(T: Dictionary, D: LiveDay, e: LiveDay.Land) -> Array
godot/scripts/rounds.gd:222 static func share_out(D: LiveDay, e: Variant, more: Array, c: WhoCarries.Crew, most: int, lying: int, need: Callable) -> Array
godot/scripts/rounds.gd:267 static func _place(q: Array, land: bool) -> String
godot/scripts/rounds.gd:272 static func _joins(D: LiveDay, got: Array, q: Array, kind: String, land: bool) -> bool
godot/scripts/rounds.gd:285 static func _eff(e: Variant, kind: String, land: bool) -> float
godot/scripts/rounds.gd:291 static func _hop(D: LiveDay, a: String, b: String, kind: String) -> float
godot/scripts/rounds.gd:300 static func _length(D: LiveDay, got: Array, kind: String, land: bool) -> float
godot/scripts/rounds.gd:308 static func _in_order(D: LiveDay, got: Array, kind: String, land: bool) -> Array
godot/scripts/rounds.gd:331 static func send(T: Dictionary, D: LiveDay, got: Array, items: Array, kind: String, who: String, t: float, at: Variant = null) -> void
godot/scripts/rounds.gd:370 static func seen(all: Array, hour: float) -> Dictionary
godot/scripts/rounds.gd:388 static func turns_back(T: Dictionary, ld: Dictionary) -> bool
godot/scripts/rounds.gd:407 static func rides_home(T: Dictionary, ld: Dictionary, to: String) -> void
godot/scripts/rounds.gd:416 static func home_from(T: Dictionary, ld: Dictionary) -> Dictionary
godot/scripts/rounds.gd:426 static func renumber(T: Dictionary, no: Callable) -> void
```

## godot/scripts/routes.gd
26.3 KB, 600 lines. The player's own boat routes between their towns (J4). Rules only; numbers in
```
godot/scripts/routes.gd:18 static func ready() -> void
godot/scripts/routes.gd:23 static func reset() -> void
godot/scripts/routes.gd:31 static func stored(good: String) -> bool
godot/scripts/routes.gd:36 static func is_coin(good: String) -> bool
godot/scripts/routes.gd:42 static func is_land(r: Dictionary) -> bool
godot/scripts/routes.gd:47 static func from_town(tid: int) -> Array
godot/scripts/routes.gd:52 static func key_of(r: Dictionary) -> String
godot/scripts/routes.gd:57 static func once(r: Dictionary) -> bool
godot/scripts/routes.gd:62 static func lent(r: Dictionary) -> bool
godot/scripts/routes.gd:67 static func done_once() -> Array
godot/scripts/routes.gd:73 static func lendable(tid: int, boat: String, prefer := "") -> Dictionary
godot/scripts/routes.gd:85 static func sent(tid: int) -> int
godot/scripts/routes.gd:94 static func paused(r: Dictionary) -> bool
godot/scripts/routes.gd:98 static func pause(r: Dictionary, yes: bool) -> void
godot/scripts/routes.gd:107 static func beach_rule() -> bool
godot/scripts/routes.gd:119 static func berth_rule() -> bool
godot/scripts/routes.gd:125 static func depth_need(boat: String) -> float
godot/scripts/routes.gd:131 static func deepest(tid: int) -> float
godot/scripts/routes.gd:138 static func no_depth_end(from: int, to: int, boat: String, docks: Dictionary) -> int
godot/scripts/routes.gd:147 static func no_depth_words(tid: int, boat: String, names: Dictionary) -> String
godot/scripts/routes.gd:153 static func no_berth_words(tid: int, names: Dictionary) -> String
godot/scripts/routes.gd:159 static func _m(v: float) -> String
godot/scripts/routes.gd:164 static func berths_for(tid: int, boat: String) -> int
godot/scripts/routes.gd:172 static func _take_berth(free: Array, need: float) -> bool
godot/scripts/routes.gd:180 static func beachable(boat: String) -> bool
godot/scripts/routes.gd:187 static func no_dock_end(from: int, to: int, boat: String, docks: Dictionary) -> int
godot/scripts/routes.gd:198 static func no_dock_words(tid: int, names: Dictionary) -> String
godot/scripts/routes.gd:206 static func cannot(from: int, to: int, good: String, boat: String, docks: Dictionary, opts := {}) -> String
godot/scripts/routes.gd:252 static func add(from: int, to: int, good: String, boat: String, docks: Dictionary, opts := {}) -> Dictionary
godot/scripts/routes.gd:279 static func remove(id: int, books := {}) -> void
godot/scripts/routes.gd:293 static func land(r: Dictionary, books: Dictionary, site := {}) -> int
godot/scripts/routes.gd:304 static func _ashore(r: Dictionary, tid: int, b: Dictionary, word: String) -> int
godot/scripts/routes.gd:324 static func brought(r: Dictionary, n: int) -> void
godot/scripts/routes.gd:336 static func lately(r: Dictionary) -> Array
godot/scripts/routes.gd:346 static func drop_town(tid: int) -> void
godot/scripts/routes.gd:351 static func every(r: Dictionary) -> int
godot/scripts/routes.gd:359 static func change_every(r: Dictionary, by: int) -> void
godot/scripts/routes.gd:367 static func route_upkeep(r: Dictionary) -> int
godot/scripts/routes.gd:375 static func upkeep(tid: int) -> int
godot/scripts/routes.gd:397 static func day(books: Dictionary, left: Dictionary, store_left := {}, opts := {}) -> Array
godot/scripts/routes.gd:574 static func _overland(r: Dictionary, n: int, opts: Dictionary) -> int
godot/scripts/routes.gd:582 static func used(book: Dictionary) -> void
godot/scripts/routes.gd:589 static func words(r: Dictionary, names: Dictionary) -> String
```

## godot/scripts/rowing.gd
5.1 KB, 122 lines. H1: how the man in a fishing gozzo rows. Rules only: nothing here draws (scripts/gozzo_new.gd does). One of these for each boat;
```
godot/scripts/rowing.gd:23 static func ready() -> void
godot/scripts/rowing.gd:28 func _init(place: int, rest_at := 0.0) -> void
godot/scripts/rowing.gd:41 func ashore() -> void
godot/scripts/rowing.gd:52 func go(state: String, went: float, from_home: float, seconds: float) -> void
godot/scripts/rowing.gd:88 func _settled(seconds: float) -> bool
godot/scripts/rowing.gd:100 func settled() -> void
godot/scripts/rowing.gd:109 func surge() -> float
godot/scripts/rowing.gd:114 static func moment(at: PackedFloat32Array, ph: float) -> Vector2
```

## godot/scripts/sail_gozzo.gd
4.6 KB, 95 lines. T4 (26 Dec 2026): draws the new sailing gozzo (routes, founding trips, outposts, idle boats) for PropKit.add, in place of
```
godot/scripts/sail_gozzo.gd:18 static func on() -> bool
godot/scripts/sail_gozzo.gd:23 static func has(id: String) -> bool
godot/scripts/sail_gozzo.gd:27 static func numbers() -> Dictionary
godot/scripts/sail_gozzo.gd:33 static func ready() -> void
godot/scripts/sail_gozzo.gd:61 static func colours(owner: String, number: int) -> Dictionary
godot/scripts/sail_gozzo.gd:70 static func make(variant: String, colours_: Dictionary) -> Node3D
```

## godot/scripts/sail_pace.gd
7.8 KB, 182 lines. SAIL1 (31 Dec 2026; Adam: "Change sailing: ships are slow until sail unfurled"): how fast a boat with a sail goes along one leg of its way. Pushed off, or under oars, it
```
godot/scripts/sail_pace.gd:22 static func forget() -> void
godot/scripts/sail_pace.gd:27 static func cfg() -> Dictionary
godot/scripts/sail_pace.gd:32 static func on() -> bool
godot/scripts/sail_pace.gd:39 static func ends(course: PackedVector2Array, from, to) -> Vector2
godot/scripts/sail_pace.gd:50 static func turned(e: Vector2) -> Vector2
godot/scripts/sail_pace.gd:57 static func plan(secs: float, metres: float, gather: float, kind: String, e: Vector2) -> Dictionary
godot/scripts/sail_pace.gd:77 static func _find(secs: float, metres: float, g: float, e: Vector2, more: float, most: float) -> Dictionary
godot/scripts/sail_pace.gd:97 static func _at_speed(v: float, secs: float, g: float, e: Vector2, more: float) -> Dictionary
godot/scripts/sail_pace.gd:144 static func gone(t: float, gather: float, secs: float, metres: float, kind: String, e: Vector2) -> float
godot/scripts/sail_pace.gd:163 static func behind(w: Dictionary, t: float, gather: float, secs: float, metres: float, kind: String, e: Vector2) -> float
godot/scripts/sail_pace.gd:170 static func when(w: Dictionary, ph: float, from: float, to: float, day_s: float, gather: float, metres: float, kind: String, e: Vector2) -> float
godot/scripts/sail_pace.gd:178 static func marks(secs: float, metres: float, gather: float, kind: String, e: Vector2, plain := false) -> Vector2
```

## godot/scripts/sailing.gd
11.4 KB, 226 lines. T2: how a tartana or a leudo sails (SAIL1: and the sailing gozzo). Rules only: nothing here draws (scripts/sailing_boat.gd does), and nothing in the game asks it: courses,
```
godot/scripts/sailing.gd:35 static func cfg() -> Dictionary
godot/scripts/sailing.gd:40 static func _at_berth(which: String) -> float
godot/scripts/sailing.gd:44 static func _swing(which: String) -> Array
godot/scripts/sailing.gd:49 static func takes(room: float) -> float
godot/scripts/sailing.gd:53 func _init(which := "tartana", own := 0.0) -> void
godot/scripts/sailing.gd:63 static func leg(t: float, whole: float, metres: float, gather: float, lead: float, last: float, boat := "") -> Vector2
godot/scripts/sailing.gd:69 static func _behind(m: float, metres: float, gather: float, whole := 0.0, boat := "") -> float
godot/scripts/sailing.gd:85 static func stand(W: Dictionary, fast := 1.0) -> Dictionary
godot/scripts/sailing.gd:121 static func may_sit(W: Dictionary) -> bool
godot/scripts/sailing.gd:127 func go(at: Vector2, yaw: float, W: Dictionary, game: float, real: float, fast := 1.0, clock := 0.0) -> void
godot/scripts/sailing.gd:213 func away() -> void
godot/scripts/sailing.gd:219 func take_over(was: Sailing) -> void
godot/scripts/sailing.gd:225 func says() -> Dictionary
```

## godot/scripts/sailing_boat.gd
15.8 KB, 374 lines. T2: draws a tartana or leudo (SAIL1: and the sailing gozzo) under sail: hands the numbers of scripts/sailing.gd (the rules) to the graphics card (big_rig.gdshader the sail
```
godot/scripts/sailing_boat.gd:57 static func can(node: Node3D) -> bool
godot/scripts/sailing_boat.gd:62 static func of(node: Node3D, key: String) -> SailingBoat
godot/scripts/sailing_boat.gd:87 static func _read() -> bool
godot/scripts/sailing_boat.gd:99 func rests(at: Vector3, tied: bool, planes: Array) -> bool
godot/scripts/sailing_boat.gd:119 func waits(at: Vector3, game: float, real: float, eye: Vector3) -> bool
godot/scripts/sailing_boat.gd:127 func go(t: Transform3D, W: Dictionary, game: float, real: float, fast: float, eye: Vector3, planes: Array) -> float
godot/scripts/sailing_boat.gd:135 func work(t: Transform3D, W: Dictionary, fast: float, eye: Vector3) -> float
godot/scripts/sailing_boat.gd:153 func _crew(real: float, first: bool, far: float) -> void
godot/scripts/sailing_boat.gd:203 func _board(seen: float) -> void
godot/scripts/sailing_boat.gd:236 func fade(much: float) -> void
godot/scripts/sailing_boat.gd:242 func _tell_seen() -> void
godot/scripts/sailing_boat.gd:250 func away(much: float) -> void
godot/scripts/sailing_boat.gd:257 static func families(key: String) -> Array
godot/scripts/sailing_boat.gd:263 func fish(seen: bool) -> void
godot/scripts/sailing_boat.gd:311 func ride(sea: Sea) -> void
godot/scripts/sailing_boat.gd:316 static func _clothes(who: int) -> Vector3
godot/scripts/sailing_boat.gd:322 func _show(far: float) -> void
godot/scripts/sailing_boat.gd:350 func take_over(was: SailingBoat) -> void
godot/scripts/sailing_boat.gd:373 func men() -> int
```

## godot/scripts/salt_look.gd
14.5 KB, 316 lines. O14 (28 Dec 2026): what a salt work looks like (scripts/salt_pans.gd says where its pools lie; numbers: data/salt_pans.json look). Drawing only.
```
godot/scripts/salt_look.gd:12 static func L() -> Dictionary
godot/scripts/salt_look.gd:18 static func draw(root: Node3D, s: Dictionary) -> void
godot/scripts/salt_look.gd:38 static func season(day: int) -> void
godot/scripts/salt_look.gd:52 static func _mat(which: String) -> Material
godot/scripts/salt_look.gd:72 static func _build(s: Dictionary) -> Array
godot/scripts/salt_look.gd:179 static func _v(p: Vector2, y: float) -> Vector3
godot/scripts/salt_look.gd:183 static func _bit(i: int, at: Array) -> float
godot/scripts/salt_look.gd:188 static func _lump(p: Vector2) -> float
godot/scripts/salt_look.gd:192 static func _out(a: Vector2, b: Vector2, mid: Vector2) -> Vector2
godot/scripts/salt_look.gd:198 static func _inward(q: PackedVector2Array, i: int, by: float) -> Vector2
godot/scripts/salt_look.gd:210 static func _on(q: PackedVector2Array, k: float) -> Vector2
godot/scripts/salt_look.gd:215 static func _ridge(mb: MeshBuilder, a: Vector2, b: Vector2, y: float, tone: Color) -> void
godot/scripts/salt_look.gd:223 static func _heap(mb: MeshBuilder, p: Vector2, y: float, r: float, rng: RandomNumberGenerator) -> void
godot/scripts/salt_look.gd:253 static func _from(v: Vector3, r: float) -> Color
godot/scripts/salt_look.gd:257 static func _rake(mb: MeshBuilder, a: Vector3, b: Vector3) -> void
godot/scripts/salt_look.gd:268 static func _hut(walls: MeshBuilder, wood: MeshBuilder, s: Dictionary, mid: Vector2, y: float, rng: RandomNumberGenerator) -> void
```

## godot/scripts/salt_pans.gd
22.5 KB, 609 lines. O14 (28 Dec 2026): salt pans. Rules only: where one may lie and what shape it takes there, who works it and how much salt the season gives. The pointer, the
```
godot/scripts/salt_pans.gd:17 static func ready() -> void
godot/scripts/salt_pans.gd:25 static func know(services: Array) -> bool
godot/scripts/salt_pans.gd:35 static func season(day: int) -> int
godot/scripts/salt_pans.gd:42 static func yield_of(day: int) -> int
godot/scripts/salt_pans.gd:48 static func for_town(tid: int, day: int) -> Dictionary
godot/scripts/salt_pans.gd:57 static func share(houses: Array, pans: Array) -> Array
godot/scripts/salt_pans.gd:81 static func grounds() -> Array
godot/scripts/salt_pans.gd:86 static func covers(s: Dictionary, p: Vector2, by := 0.0) -> bool
godot/scripts/salt_pans.gd:101 static func crosses(s: Dictionary, a: Vector2, b: Vector2) -> bool
godot/scripts/salt_pans.gd:106 static func any_covers(p: Vector2, by := 0.0) -> bool
godot/scripts/salt_pans.gd:116 static func row_at(r: int) -> float
godot/scripts/salt_pans.gd:121 static func col_at(r: int, c: int) -> float
godot/scripts/salt_pans.gd:125 static func _line_at(key: String, by: Array, first: int, k: int) -> float
godot/scripts/salt_pans.gd:135 static func row_of(d: float) -> int
godot/scripts/salt_pans.gd:144 static func col_of(r: int, s: float) -> int
godot/scripts/salt_pans.gd:153 static func _in(a: float) -> Vector2
godot/scripts/salt_pans.gd:158 static func spot(F: Dictionary, s: float, d: float) -> Vector2
godot/scripts/salt_pans.gd:166 static func on_lines(F: Dictionary, p: Vector2) -> Vector2
godot/scripts/salt_pans.gd:176 static func _sway(F: Dictionary, s: float, d: float) -> Vector2
godot/scripts/salt_pans.gd:183 static func ring(F: Dictionary, r: int, c: int, cut := [0.0, 0.0, 0.0, 0.0]) -> PackedVector2Array
godot/scripts/salt_pans.gd:196 static func _inland(S: Dictionary, p: Vector2) -> Vector2
godot/scripts/salt_pans.gd:211 static func frame_at(i: int, p: Vector2) -> Dictionary
godot/scripts/salt_pans.gd:241 static func land_stop(i: int, p: Vector2) -> String
godot/scripts/salt_pans.gd:282 func _init(i: int, p: Vector2, F: Dictionary, town: Callable, seen: Dictionary) -> void
godot/scripts/salt_pans.gd:293 static func is_same_lines(a: Dictionary, b: Dictionary) -> bool
godot/scripts/salt_pans.gd:297 func go(until := 0) -> bool
godot/scripts/salt_pans.gd:340 func _begin(until: int) -> bool
godot/scripts/salt_pans.gd:364 func _take(id: Vector2i, C: Dictionary) -> void
godot/scripts/salt_pans.gd:380 func _trim() -> bool
godot/scripts/salt_pans.gd:429 func _again() -> bool
godot/scripts/salt_pans.gd:447 func _end(why: String) -> bool
godot/scripts/salt_pans.gd:462 func field(id: Vector2i, until := 0) -> Dictionary
godot/scripts/salt_pans.gd:504 static func beside(id: Vector2i) -> Array
godot/scripts/salt_pans.gd:521 static func build(R: Dictionary) -> Dictionary
godot/scripts/salt_pans.gd:589 static func _hull(p: PackedVector2Array) -> Array
godot/scripts/salt_pans.gd:596 static func shapes_of(s: Dictionary, extra := 0.0) -> Array
godot/scripts/salt_pans.gd:605 static func hull_of(s: Dictionary, extra := 0.0) -> Array
```

## godot/scripts/salt_tool.gd
12.0 KB, 319 lines. O14 (28 Dec 2026): salt pans in the player's hand, for plot_field.gd and the Terraces tool, behind whose button they stand: the outline under the pointer,
```
godot/scripts/salt_tool.gd:25 func _init(field: PlotField) -> void
godot/scripts/salt_tool.gd:30 static func say(what: String) -> String
godot/scripts/salt_tool.gd:35 func in_hand() -> bool
godot/scripts/salt_tool.gd:42 func _stands(p: Vector2) -> String
godot/scripts/salt_tool.gd:57 func _search_at(p: Vector2) -> SaltPans.Search
godot/scripts/salt_tool.gd:75 func _not_here(p: Vector2) -> String
godot/scripts/salt_tool.gd:85 func find(p: Vector2) -> Dictionary
godot/scripts/salt_tool.gd:94 func _told(R: Dictionary) -> Dictionary
godot/scripts/salt_tool.gd:100 static func _why(why: String) -> String
godot/scripts/salt_tool.gd:108 func click() -> void
godot/scripts/salt_tool.gd:116 func build(p: Vector2) -> String
godot/scripts/salt_tool.gd:136 func _changed() -> void
godot/scripts/salt_tool.gd:146 func take_back() -> bool
godot/scripts/salt_tool.gd:167 func drop() -> void
godot/scripts/salt_tool.gd:175 func _say(t: String) -> void
godot/scripts/salt_tool.gd:185 func preview(mb: MeshBuilder) -> void
godot/scripts/salt_tool.gd:218 func _go_on() -> void
godot/scripts/salt_tool.gd:229 func _draw(mb: MeshBuilder, R: Dictionary, until: int) -> bool
godot/scripts/salt_tool.gd:266 func _pool(mb: MeshBuilder, F: Dictionary, got: Dictionary, id: Vector2i, fill: Color, how: Callable) -> void
godot/scripts/salt_tool.gd:284 func _y(p: Vector2) -> float
godot/scripts/salt_tool.gd:289 func mark(mb: MeshBuilder, s: Dictionary, col: Color) -> void
godot/scripts/salt_tool.gd:299 func workers(s: Dictionary) -> int
godot/scripts/salt_tool.gd:311 func card(s: Dictionary) -> Array
```

## godot/scripts/salting.gd
19.9 KB, 445 lines. O7 (28 Dec 2026): the salting house takes the leftover fish. Families shop first. From from_hour the porters and the free mules carry the fish that would spoil that night (landed
```
godot/scripts/salting.gd:18 static func rule() -> Dictionary
godot/scripts/salting.gd:23 static func _good() -> String
godot/scripts/salting.gd:27 static func houses(T: Dictionary) -> Array
godot/scripts/salting.gd:33 static func from_hour() -> float
godot/scripts/salting.gd:38 static func _spoils() -> float
godot/scripts/salting.gd:43 static func _in_time(eff: float, kind: String, t: float) -> bool
godot/scripts/salting.gd:48 static func inside(T: Dictionary, key := "") -> int
godot/scripts/salting.gd:60 static func fresh(T: Dictionary) -> int
godot/scripts/salting.gd:72 static func _salt_at(T: Dictionary, H: Dictionary) -> int
godot/scripts/salting.gd:76 static func _house(T: Dictionary, key: String) -> Dictionary
godot/scripts/salting.gd:84 static func _salt_for(T: Dictionary) -> int
godot/scripts/salting.gd:88 static func _room_for(T: Dictionary) -> int
godot/scripts/salting.gd:93 static func leftover(T: Dictionary, place: String) -> Dictionary
godot/scripts/salting.gd:122 static func _for_families(T: Dictionary, place: String, good: String) -> int
godot/scripts/salting.gd:155 static func open(T: Dictionary, t: float) -> bool
godot/scripts/salting.gd:160 static func collect(T: Dictionary, t: float, D: LiveDay) -> void
godot/scripts/salting.gd:196 static func night(T: Dictionary) -> void
godot/scripts/salting.gd:244 static func _why(T: Dictionary, place: String, note: Dictionary) -> String
godot/scripts/salting.gd:263 static func bring(T: Dictionary, t: float, D: LiveDay) -> void
godot/scripts/salting.gd:280 static func arrived(T: Dictionary, ld: Dictionary) -> bool
godot/scripts/salting.gd:287 static func _in_stock(T: Dictionary, items: Array) -> void
godot/scripts/salting.gd:298 static func renumber(P: Dictionary, no: Callable) -> void
godot/scripts/salting.gd:326 static func plan(f, tid: int, w: Dictionary, out: Dictionary, at_key: Dictionary, idx: Array, eff: Callable, breathe := Callable()) -> void
godot/scripts/salting.gd:379 static func tell(T: Dictionary, book: Dictionary) -> void
godot/scripts/salting.gd:386 static func room_in(book: Dictionary) -> int
godot/scripts/salting.gd:392 static func take(T: Dictionary, tid: int, book: Dictionary) -> void
godot/scripts/salting.gd:416 static func card(book: Dictionary, at: String) -> Array
godot/scripts/salting.gd:441 static func less(T: Dictionary, there: Dictionary) -> Dictionary
```

## godot/scripts/sand_edge.gd
11.3 KB, 211 lines. Y3 (26 Dec 2026): where the paving of a lane, or the paving before a house, ends at open ground. It ended on a ruler's line. Now sand lies between
```
godot/scripts/sand_edge.gd:17 static func numbers() -> Dictionary
godot/scripts/sand_edge.gd:23 static func set_up(m: ShaderMaterial) -> void
godot/scripts/sand_edge.gd:36 static func at_hour(packed: Vector3, mats: Dictionary) -> void
godot/scripts/sand_edge.gd:46 static func near(d: float, reach: float) -> float
godot/scripts/sand_edge.gd:51 static func corner(a: Vector2, b: Vector2, wide: float) -> Vector2
godot/scripts/sand_edge.gd:59 static func step_col(h: float) -> Color
godot/scripts/sand_edge.gd:65 static func piece(mb: MeshBuilder, mat: String, w: Array, ys: Array, open: PackedByteArray, ground: Callable) -> void
godot/scripts/sand_edge.gd:113 static func _strip(mb: MeshBuilder, mat: String, a: Vector2, b: Vector2, ya: float, yb: float, p0: Vector2, p1: Vector2, na: float, nb: float, far: float, ground: Callable) -> float
godot/scripts/sand_edge.gd:127 static func _at(p: Vector2, y: float) -> Vector3
godot/scripts/sand_edge.gd:134 static func lane(mb: MeshBuilder, P: Array, open: Array, ends: Array, hw: float, ground: Callable) -> void
```

## godot/scripts/save_game.gd
22.2 KB, 479 lines. Saving and loading a game (v1.141, 13 Dec 2026; Adam: "Priority - game needs save function").
```
godot/scripts/save_game.gd:30 static func path(slot: String) -> String
godot/scripts/save_game.gd:37 static func _file(slot: String) -> String
godot/scripts/save_game.gd:44 static func _clean(v: Variant) -> Variant
godot/scripts/save_game.gd:66 static func collect(field: Node, copy := false) -> Dictionary
godot/scripts/save_game.gd:134 static func _text(d: Dictionary, clean := false) -> String
godot/scripts/save_game.gd:151 static func keep_for_reload(field: Node) -> void
godot/scripts/save_game.gd:159 static func save(field: Node, slot: String) -> bool
godot/scripts/save_game.gd:172 static func _said(slot: String, why: String) -> String
godot/scripts/save_game.gd:178 static func _store(to: String, text: String) -> String
godot/scripts/save_game.gd:196 static func _length(at: String) -> int
godot/scripts/save_game.gd:202 static func _adopt(to: String) -> bool
godot/scripts/save_game.gd:215 static func save_aside(field: Node, slot: String, aloud := false) -> void
godot/scripts/save_game.gd:232 static func _next() -> void
godot/scripts/save_game.gd:238 static func _write(to: String, d: Dictionary) -> String
godot/scripts/save_game.gd:243 static func done() -> String
godot/scripts/save_game.gd:255 static func _end() -> void
godot/scripts/save_game.gd:271 static func settle() -> void
godot/scripts/save_game.gd:279 static func head(slot: String) -> Dictionary
godot/scripts/save_game.gd:310 static func any() -> bool
godot/scripts/save_game.gd:315 static func inside(slot: String) -> String
godot/scripts/save_game.gd:328 static func describe(slot: String) -> String
godot/scripts/save_game.gd:335 static func spare(loading := "") -> String
godot/scripts/save_game.gd:345 static func home_of(slot: String) -> String
godot/scripts/save_game.gd:355 static func slot_name(slot: String) -> String
godot/scripts/save_game.gd:359 static func read(slot: String) -> Dictionary
godot/scripts/save_game.gd:367 static func load_into_statics(slot: String) -> bool
godot/scripts/save_game.gd:463 static func take_pending(field: Node) -> bool
```

## godot/scripts/sea.gd
42.5 KB, 959 lines. The rolling sea (data/water.json -> rolling, shaders/water.gdshader).
```
godot/scripts/sea.gd:58 static func numbers() -> Dictionary
godot/scripts/sea.gd:69 static func calmer() -> Dictionary
godot/scripts/sea.gd:80 static func lift() -> float
godot/scripts/sea.gd:86 static func bend(p: Vector2) -> Vector2
godot/scripts/sea.gd:96 static func now() -> float
godot/scripts/sea.gd:101 static func still() -> bool
godot/scripts/sea.gd:106 static func pace(was: float, stop: bool, delta: float, eases: float) -> float
godot/scripts/sea.gd:111 static func going() -> float
godot/scripts/sea.gd:115 static func step() -> float
godot/scripts/sea.gd:120 static func beat(delta: float) -> void
godot/scripts/sea.gd:127 static func tick(delta: float) -> void
godot/scripts/sea.gd:135 func setup(m: ShaderMaterial, y: float) -> void
godot/scripts/sea.gd:169 func set_waves() -> void
godot/scripts/sea.gd:259 func set_shore(img: Image, rect: Vector4) -> void
godot/scripts/sea.gd:267 func add_float(node: Node3D, half_len: float, half_wid: float) -> void
godot/scripts/sea.gd:281 static func hull_kind(node: Node3D) -> int
godot/scripts/sea.gd:308 static func hull_shape(boat: Node3D) -> Dictionary
godot/scripts/sea.gd:380 static func lies(b: Basis) -> Vector2
godot/scripts/sea.gd:388 func _feed_hulls() -> void
godot/scripts/sea.gd:436 func _float_of(node: Node3D) -> Dictionary
godot/scripts/sea.gd:448 func set_float_base(node: Node3D, base: Transform3D) -> void
godot/scripts/sea.gd:456 static func tied(node: Node3D) -> bool
godot/scripts/sea.gd:464 func set_float_sway(node: Node3D, sway: Vector2) -> void
godot/scripts/sea.gd:471 func set_float_dry(node: Node3D, dry: float) -> void
godot/scripts/sea.gd:478 func set_float_lean(node: Node3D, lean: float) -> void
godot/scripts/sea.gd:485 func calm_at(p: Vector2) -> float
godot/scripts/sea.gd:500 func highest_at(p: Vector2) -> float
godot/scripts/sea.gd:513 func height_at(p: Vector2, t := -1.0, drawn := true) -> float
godot/scripts/sea.gd:554 func _numbers_now() -> void
godot/scripts/sea.gd:569 func drawn_square(p: Vector2) -> float
godot/scripts/sea.gd:585 func _process(_delta: float) -> void
godot/scripts/sea.gd:591 func _all_afloat(_delta: float) -> void
godot/scripts/sea.gd:702 func _ride_begin() -> void
godot/scripts/sea.gd:720 func _ride_on(f: Dictionary, base: Transform3D, calm: float, lifts: float, tips: float, slow: float, had: PackedFloat64Array, every: int) -> PackedFloat64Array
godot/scripts/sea.gd:755 func _four(c: Vector2, fw: Vector2, sd: Vector2, sp: float, far: float, shift: Vector2, t: float, offs: PackedVector2Array, k0: int, steps: int) -> Vector4
godot/scripts/sea.gd:803 func _calm(p: Vector2) -> float
godot/scripts/sea.gd:811 func _follow_camera() -> void
godot/scripts/sea.gd:830 func _lie(from: Vector3, dir: Vector3, fov: float) -> Dictionary
godot/scripts/sea.gd:858 func other(eye: Vector3, dir: Vector3, fov: float) -> MeshInstance3D
godot/scripts/sea.gd:873 func again(o: MeshInstance3D) -> void
godot/scripts/sea.gd:882 static func _grid(m: Dictionary, coarse := 1.0) -> ArrayMesh
```

## godot/scripts/sea_beds.gd
6.9 KB, 139 lines. V12b (26 Dec 2026): the sea floor at Cala: dark beds of stone with a lane of pale sand, the stones' shadows, and a real net of sunlight that runs over it (KA10: the way the waves go)
```
godot/scripts/sea_beds.gd:12 static func on() -> bool
godot/scripts/sea_beds.gd:17 static func isles() -> bool
godot/scripts/sea_beds.gd:23 static func deep() -> bool
godot/scripts/sea_beds.gd:27 static func ready() -> void
godot/scripts/sea_beds.gd:33 static func numbers(m: ShaderMaterial, water: Dictionary) -> void
godot/scripts/sea_beds.gd:78 static func plans(w: int, h: int) -> ImageTexture
godot/scripts/sea_beds.gd:100 static func ways(w: int, h: int) -> ImageTexture
godot/scripts/sea_beds.gd:123 static func nets() -> Texture2DArray
```

## godot/scripts/sea_chart_rules.gd
12.0 KB, 273 lines. CHART1 (29 Dec 2026): the rules of the old sea chart that the picture becomes when he zooms far out: when it is there, which drawing a town
```
godot/scripts/sea_chart_rules.gd:10 static func ready() -> void
godot/scripts/sea_chart_rules.gd:18 static func wanted(dist: float, now: bool, free: bool) -> bool
godot/scripts/sea_chart_rules.gd:24 static func needs_ground(f) -> String
godot/scripts/sea_chart_rules.gd:43 static func stage(houses: int) -> int
godot/scripts/sea_chart_rules.gd:53 static func soft(share: float) -> float
godot/scripts/sea_chart_rules.gd:59 static func boats(lists: Dictionary) -> Array
godot/scripts/sea_chart_rules.gd:77 static func apart(list: Array, metres: float, kept := {}) -> Array
godot/scripts/sea_chart_rules.gd:97 static func in_harbour(list: Array, tid: int) -> Array
godot/scripts/sea_chart_rules.gd:106 static func card(b: Dictionary, names: Dictionary) -> Dictionary
godot/scripts/sea_chart_rules.gd:127 static func seen_from(yaw: float, right: float, down: float) -> Vector2
godot/scripts/sea_chart_rules.gd:132 static func to_right(step: Vector2, yaw: float, before: bool) -> bool
godot/scripts/sea_chart_rules.gd:138 static func winds(from: Vector2, rect: Rect2) -> Array
godot/scripts/sea_chart_rules.gd:162 static func beast_box(cell: int, mirrored: bool, tall: float) -> Rect2
godot/scripts/sea_chart_rules.gd:171 static func beast_room(cell: int) -> float
godot/scripts/sea_chart_rules.gd:181 static func beasts(number: int, isles: Array, courses: Array, towns: Array, unknown := Callable(), many := 0) -> Array
godot/scripts/sea_chart_rules.gd:224 static func _stand(out: Array, b: Dictionary, salt: int, here: Callable, courses: Array, towns: Array, own := false) -> void
godot/scripts/sea_chart_rules.gd:244 static func near_way(p: Vector2, way: PackedVector2Array) -> float
godot/scripts/sea_chart_rules.gd:252 static func crosses(a: Vector2, b: Vector2, box: Rect2) -> bool
godot/scripts/sea_chart_rules.gd:269 static func way_crosses(way: PackedVector2Array, r: Vector2, d: Vector2, box: Rect2) -> bool
```

## godot/scripts/sea_chart_view.gd
45.6 KB, 1170 lines. CHART1 (29 Dec 2026; Adam: "once we're zoomed out all the way, or almost all the way, potentially changing to a old C charting map style view"):
```
godot/scripts/sea_chart_view.gd:69 static func start(main_, field_) -> void
godot/scripts/sea_chart_view.gd:83 static func can(yes: bool) -> void
godot/scripts/sea_chart_view.gd:87 func _init() -> void
godot/scripts/sea_chart_view.gd:93 func _ready() -> void
godot/scripts/sea_chart_view.gd:99 func _exit_tree() -> void
godot/scripts/sea_chart_view.gd:105 func graphics_changed(_what: Array) -> void
godot/scripts/sea_chart_view.gd:110 func _bare(yes: bool) -> void
godot/scripts/sea_chart_view.gd:119 func _process(_delta: float) -> void
godot/scripts/sea_chart_view.gd:179 func _try() -> void
godot/scripts/sea_chart_view.gd:197 func _try_over() -> void
godot/scripts/sea_chart_view.gd:209 func _night() -> float
godot/scripts/sea_chart_view.gd:213 func _shut() -> void
godot/scripts/sea_chart_view.gd:221 func _cursor(hand: bool) -> void
godot/scripts/sea_chart_view.gd:229 static func _c(a: Array) -> Color
godot/scripts/sea_chart_view.gd:233 static func _v(a: Array) -> Vector3
godot/scripts/sea_chart_view.gd:237 func _rect() -> Rect2
godot/scripts/sea_chart_view.gd:242 func _font(which: String, spaced := 0) -> Font
godot/scripts/sea_chart_view.gd:252 func _mat(shader: String, over_: int, more := {}) -> ShaderMaterial
godot/scripts/sea_chart_view.gd:267 func _put(mesh: Mesh, mat: Material, at := Vector2.ZERO) -> MeshInstance3D
godot/scripts/sea_chart_view.gd:277 func _flat(w: float, h: float) -> PlaneMesh
godot/scripts/sea_chart_view.gd:283 func _build() -> void
godot/scripts/sea_chart_view.gd:344 func _dots() -> Dictionary
godot/scripts/sea_chart_view.gd:350 func _signs(picture: String, cells: Vector2, foot: Vector2, over_: int) -> MultiMesh
godot/scripts/sea_chart_view.gd:366 static func lines_mesh(list: Array) -> ArrayMesh
godot/scripts/sea_chart_view.gd:400 func _winds() -> void
godot/scripts/sea_chart_view.gd:417 func _isle(i: int) -> void
godot/scripts/sea_chart_view.gd:441 func _label(text: String, font: String, high: float, over_: int, spaced := 0) -> Label3D
godot/scripts/sea_chart_view.gd:461 func _waves() -> void
godot/scripts/sea_chart_view.gd:499 static func _at(p: Vector2, size: Vector2) -> Transform3D
godot/scripts/sea_chart_view.gd:504 func _ornaments() -> void
godot/scripts/sea_chart_view.gd:547 func _lay(l: Label3D, at: Vector2, yaw: float, tall: float) -> void
godot/scripts/sea_chart_view.gd:552 func _tall() -> float
godot/scripts/sea_chart_view.gd:560 func _turn() -> void
godot/scripts/sea_chart_view.gd:611 func _plan_beasts() -> void
godot/scripts/sea_chart_view.gd:648 func _near_ways() -> void
godot/scripts/sea_chart_view.gd:656 func _in_the_way(r: Vector2, d: Vector2, k: float) -> Array
godot/scripts/sea_chart_view.gd:678 func _name_box(l: Label3D, r: Vector2, d: Vector2, k: float) -> Rect2
godot/scripts/sea_chart_view.gd:687 func _see_beasts(dt: float) -> void
godot/scripts/sea_chart_view.gd:723 func _wide(l: Label3D) -> float
godot/scripts/sea_chart_view.gd:728 func _place_names() -> void
godot/scripts/sea_chart_view.gd:778 func _best(c: Vector2, tries: Array, size: Vector2, taken: Array, r: Vector2, d: Vector2) -> Vector2
godot/scripts/sea_chart_view.gd:808 func _see_towns() -> void
godot/scripts/sea_chart_view.gd:853 func _paint_towns() -> void
godot/scripts/sea_chart_view.gd:863 func _see_boats() -> void
godot/scripts/sea_chart_view.gd:897 func _ship(id: String, b: Dictionary, at: Vector2, sea: bool) -> void
godot/scripts/sea_chart_view.gd:911 func _off_quay(p: Vector2) -> Array
godot/scripts/sea_chart_view.gd:921 func _sail(dt: float) -> void
godot/scripts/sea_chart_view.gd:944 func _see_routes() -> void
godot/scripts/sea_chart_view.gd:979 static func soft_line(way: PackedVector2Array) -> PackedVector2Array
godot/scripts/sea_chart_view.gd:998 func _build_slip() -> void
godot/scripts/sea_chart_view.gd:1019 func _slip_line(to: Control, text: String, size: int, font := "Iit") -> void
godot/scripts/sea_chart_view.gd:1030 func _slip_place() -> void
godot/scripts/sea_chart_view.gd:1072 func _spot(pos: Vector2) -> Vector2
godot/scripts/sea_chart_view.gd:1082 func at_mouse(pos: Vector2) -> String
godot/scripts/sea_chart_view.gd:1113 func _unhandled_input(e: InputEvent) -> void
godot/scripts/sea_chart_view.gd:1135 func click(what: String) -> void
godot/scripts/sea_chart_view.gd:1148 func fly_to(at: Vector2) -> void
godot/scripts/sea_chart_view.gd:1154 func _fly(dt: float) -> void
```

## godot/scripts/sea_fog.gd
6.7 KB, 165 lines. FOG1 (30 Dec 2026): the cover over the sea that nobody has seen yet, as in other games of building and discovery (rules and the map of what has been seen:
```
godot/scripts/sea_fog.gd:24 func _init() -> void
godot/scripts/sea_fog.gd:41 static func start(main_, water: ShaderMaterial) -> SeaFog
godot/scripts/sea_fog.gd:53 func sighted() -> int
godot/scripts/sea_fog.gd:57 func _tell(k: String, v: Variant) -> void
godot/scripts/sea_fog.gd:64 func numbers() -> void
godot/scripts/sea_fog.gd:87 func hour(low: float, night: float, sky: Dictionary) -> void
godot/scripts/sea_fog.gd:97 func _process(delta: float) -> void
godot/scripts/sea_fog.gd:120 func _boats() -> void
godot/scripts/sea_fog.gd:152 func _clear_view() -> bool
```

## godot/scripts/sea_lanes.gd
16.5 KB, 509 lines. K2: sea lanes. Boats that cross the sea (founding boats, route boats, outpost boats, the
```
godot/scripts/sea_lanes.gd:21 static func ready() -> void
godot/scripts/sea_lanes.gd:28 static func setup(height: Callable, rect: Rect2) -> void
godot/scripts/sea_lanes.gd:38 static func reset() -> void
godot/scripts/sea_lanes.gd:52 static func set_blocks(polys: Array) -> void
godot/scripts/sea_lanes.gd:80 static func blind(boxes: Array, hidden: Callable) -> Array
godot/scripts/sea_lanes.gd:97 static func _on(sea: Array, what: Callable) -> Variant
godot/scripts/sea_lanes.gd:114 static func path_on(sea: Array, a: Vector2, b: Vector2) -> PackedVector2Array
godot/scripts/sea_lanes.gd:124 static func nearest_on(sea: Array, p: Vector2, most: float) -> Vector2
godot/scripts/sea_lanes.gd:136 static func first_stop(p: PackedVector2Array, from := 0.0) -> float
godot/scripts/sea_lanes.gd:152 static func kept() -> Array
godot/scripts/sea_lanes.gd:156 static func put_back(k: Array) -> void
godot/scripts/sea_lanes.gd:165 static func reaches(a: Vector2, b: Vector2) -> bool
godot/scripts/sea_lanes.gd:178 static func cut_off(p: Vector2, shapes: Array) -> bool
godot/scripts/sea_lanes.gd:192 static func _water(c: Vector2i) -> int
godot/scripts/sea_lanes.gd:231 static func _first(same: PackedInt32Array, i: int) -> int
godot/scripts/sea_lanes.gd:237 static func is_set() -> bool
godot/scripts/sea_lanes.gd:242 static func _build() -> void
godot/scripts/sea_lanes.gd:258 static func _mid(i: int, j: int) -> Vector2
godot/scripts/sea_lanes.gd:263 static func _cell(p: Vector2) -> Vector2i
godot/scripts/sea_lanes.gd:268 static func _free(i: int, j: int) -> bool
godot/scripts/sea_lanes.gd:273 static func _snap(p: Vector2) -> Vector2i
godot/scripts/sea_lanes.gd:291 static func _clear(a: Vector2, b: Vector2) -> bool
godot/scripts/sea_lanes.gd:303 static func path(a: Vector2, b: Vector2) -> PackedVector2Array
godot/scripts/sea_lanes.gd:312 static func ahead(a: Vector2, b: Vector2, breathe: Callable) -> bool
godot/scripts/sea_lanes.gd:318 static func _name(a: Vector2, b: Vector2) -> String
godot/scripts/sea_lanes.gd:322 static func _look_for(a: Vector2, b: Vector2, breathe: Callable) -> PackedVector2Array
godot/scripts/sea_lanes.gd:343 static func _astar(sa: Vector2i, sb: Vector2i) -> Array
godot/scripts/sea_lanes.gd:352 static func _search(sa: Vector2i, sb: Vector2i, breathe: Callable, cells: Array) -> bool
godot/scripts/sea_lanes.gd:453 static func _straighten(pts: PackedVector2Array) -> PackedVector2Array
godot/scripts/sea_lanes.gd:467 static func length(p: PackedVector2Array) -> float
godot/scripts/sea_lanes.gd:476 static func along(p: PackedVector2Array, t: float) -> Dictionary
godot/scripts/sea_lanes.gd:498 static func crosses_land(p: PackedVector2Array, skip_ends := 0.0)
```

## godot/scripts/sea_mend.gd
3.7 KB, 81 lines. V12 (25 Dec 2026): the repairs of the sea: round glints only where the sun falls, darker sand, broken rock in place of dark blobs on the sea floor, and a
```
godot/scripts/sea_mend.gd:11 static func on() -> bool
godot/scripts/sea_mend.gd:16 static func lace() -> bool
godot/scripts/sea_mend.gd:21 static func open_water() -> bool
godot/scripts/sea_mend.gd:27 static func words() -> Array
godot/scripts/sea_mend.gd:48 static func shader() -> Shader
godot/scripts/sea_mend.gd:61 static func numbers(m: ShaderMaterial, water: Dictionary) -> void
```

## godot/scripts/sea_mirror.gd
5.6 KB, 128 lines. MIRROR1 (30 Dec 2026): calm water near land mirrors houses, boats, piers and lit windows. A thin sheet over the sea, in squares, only where there is water near land
```
godot/scripts/sea_mirror.gd:19 static func numbers() -> Dictionary
godot/scripts/sea_mirror.gd:26 static func share(down: float) -> float
godot/scripts/sea_mirror.gd:32 static func squares(isles: Array, shore: Image, heights: Image, rect: Vector4, to_map: Callable, wide: float, land: float) -> PackedVector2Array
godot/scripts/sea_mirror.gd:58 func setup(water: ShaderMaterial, spots: PackedVector2Array) -> void
godot/scripts/sea_mirror.gd:94 func take() -> void
godot/scripts/sea_mirror.gd:99 func _process(_delta: float) -> void
```

## godot/scripts/sea_rocks.gd
14.3 KB, 339 lines. K1 (roofs and shadows run, 17 Dec 2026): rocks in the sea at Cala del Ceppo (and, F3, along that whole side), as in the test town (branch
```
godot/scripts/sea_rocks.gd:27 static func ready() -> void
godot/scripts/sea_rocks.gd:42 static func covers(p: Vector2, margin := 0.0) -> bool
godot/scripts/sea_rocks.gd:57 static func _coast_share(sp: Dictionary, p: Vector2, noise: FastNoiseLite) -> float
godot/scripts/sea_rocks.gd:75 static func place() -> void
godot/scripts/sea_rocks.gd:172 static func reset() -> void
godot/scripts/sea_rocks.gd:180 static func standing() -> Array
godot/scripts/sea_rocks.gd:185 static func seen() -> Array
godot/scripts/sea_rocks.gd:190 static func ramp_water(s: Dictionary) -> Array
godot/scripts/sea_rocks.gd:198 static func set_aside(turns: Array) -> void
godot/scripts/sea_rocks.gd:214 static func in_the_way(s: Dictionary, dock_walk: float) -> Array
godot/scripts/sea_rocks.gd:241 static func update(services: Array, dock_walk: float) -> bool
godot/scripts/sea_rocks.gd:271 static func _near_poly(p: Vector2, r: float, poly) -> bool
godot/scripts/sea_rocks.gd:285 static func blocks() -> Array
godot/scripts/sea_rocks.gd:302 static func sig() -> String
godot/scripts/sea_rocks.gd:310 static func open_ways(ways: Array, set_blocks: Callable) -> void
```

## godot/scripts/sea_speed.gd
4.5 KB, 88 lines. N34, N36 (27 Dec 2026): how long a boat needs for its way. Rules only: nothing here draws. Before, every trip was counted in whole days and the boat
```
godot/scripts/sea_speed.gd:15 static func ready() -> void
godot/scripts/sea_speed.gd:21 static func pace(boat: String) -> float
godot/scripts/sea_speed.gd:27 static func seconds(boat: String, metres: float) -> float
godot/scripts/sea_speed.gd:32 static func gather(secs: float) -> float
godot/scripts/sea_speed.gd:39 static func route_day(boat: String, metres: float, day_s: float, late := 0.0, first := 0.0) -> Dictionary
godot/scripts/sea_speed.gd:59 static func camp_day(boat: String, metres: float, day_s: float, S: Dictionary) -> Dictionary
godot/scripts/sea_speed.gd:67 static func clock_at(now: float, secs: float) -> Array
godot/scripts/sea_speed.gd:75 static func there(now: float, secs: float) -> String
```

## godot/scripts/sea_traffic.gd
30.8 KB, 711 lines. E3: boats that keep out of each other's way. Rules only: nothing here draws, and nothing here changes what a boat carries, catches or
```
godot/scripts/sea_traffic.gd:61 static func ready() -> void
godot/scripts/sea_traffic.gd:66 static func on() -> bool
godot/scripts/sea_traffic.gd:71 func _init(list: Array, may := Callable(), day_seconds := 210.0) -> void
godot/scripts/sea_traffic.gd:91 func take(was: Dictionary, apart := false) -> void
godot/scripts/sea_traffic.gd:107 func _first_side(i: int, leg: String) -> float
godot/scripts/sea_traffic.gd:133 func answer() -> Dictionary
godot/scripts/sea_traffic.gd:143 func work(ms: float) -> bool
godot/scripts/sea_traffic.gd:174 func _next_round() -> bool
godot/scripts/sea_traffic.gd:208 static func _may_choose(b: Dictionary, leg: String) -> bool
godot/scripts/sea_traffic.gd:212 static func _sides(b: Dictionary, leg: String) -> Array
godot/scripts/sea_traffic.gd:219 func place(may_be: Array) -> Dictionary
godot/scripts/sea_traffic.gd:249 func _side_for(i: int, b: Dictionary, next: Dictionary, leg: String, c: Dictionary) -> Array
godot/scripts/sea_traffic.gd:268 func _notification(what: int) -> void
godot/scripts/sea_traffic.gd:275 func _one(aside := false) -> bool
godot/scripts/sea_traffic.gd:311 func _begin_one(aside: bool) -> void
godot/scripts/sea_traffic.gd:344 func _send(i: int, leg: String, mine: Dictionary, most: float, side: float, late: float, aside: bool) -> void
godot/scripts/sea_traffic.gd:354 func way_of(b: Dictionary, side: float, leg := "out") -> PackedVector2Array
godot/scripts/sea_traffic.gd:364 static func base(b: Dictionary, leg: String) -> PackedVector2Array
godot/scripts/sea_traffic.gd:368 static func way_key(key: String, side: float, another: bool) -> String
godot/scripts/sea_traffic.gd:374 static func beside(way: PackedVector2Array, side: float, lead := 0.0, lead_far := 0.0, may := Callable()) -> PackedVector2Array
godot/scripts/sea_traffic.gd:440 static func _plain(p: PackedVector2Array, off: float) -> PackedVector2Array
godot/scripts/sea_traffic.gd:468 static func lengths(way: PackedVector2Array) -> PackedFloat32Array
godot/scripts/sea_traffic.gd:475 static func spot(way: PackedVector2Array, cum: PackedFloat32Array, s: float) -> Vector2
godot/scripts/sea_traffic.gd:482 func _leg(b: Dictionary, leg: String, way: PackedVector2Array, late: float) -> Array
godot/scripts/sea_traffic.gd:540 func _track(b: Dictionary, c: Dictionary) -> Dictionary
godot/scripts/sea_traffic.gd:624 func _half(b: Dictionary, leg: String) -> Vector2i
godot/scripts/sea_traffic.gd:636 func _meets(me: int, leg: String, mine: Dictionary, most := INF) -> float
godot/scripts/sea_traffic.gd:644 static func _meets_all(boats_: Array, tracks: Array, me: int, r: Vector2i, mine: Dictionary, most: float, n_: int, room: float, out: Array) -> void
godot/scripts/sea_traffic.gd:707 static func _hull(at: Vector2, d: Vector2, b: Dictionary, more := 0.0) -> PackedVector2Array
```

## godot/scripts/sea_wash.gd
9.6 KB, 208 lines. Sea round one (22 Dec 2026): what stands in the water, for the foam. A top-down picture of how far each spot is
```
godot/scripts/sea_wash.gd:20 static func fresh() -> void
godot/scripts/sea_wash.gd:28 static func signature(tree: SceneTree, services: Array, steps := true) -> String
godot/scripts/sea_wash.gd:40 static func build(tree: SceneTree, services: Array, rect: Vector4, to_map: Callable) -> ImageTexture
godot/scripts/sea_wash.gd:93 static func _faces(d: PackedByteArray, w: int, h: int, o: Vector2, s: Dictionary, to_map: Callable) -> void
godot/scripts/sea_wash.gd:103 static func _stretch(tree: SceneTree, whole: Dictionary, w: int, h: int, o: Vector2, to_map: Callable) -> void
godot/scripts/sea_wash.gd:133 static func _round(d: PackedByteArray, w: int, h: int, o: Vector2, at: Vector2, r: float, thin := 1.0) -> void
godot/scripts/sea_wash.gd:153 static func _run(d: PackedByteArray, w: int, h: int, o: Vector2, a: Vector2, b: Vector2, r: float) -> void
godot/scripts/sea_wash.gd:172 static func soft_depth(img: Image, spread: float) -> ImageTexture
godot/scripts/sea_wash.gd:192 static func _blur(a: PackedFloat32Array, w: int, h: int, r: int, along: bool) -> PackedFloat32Array
```

## godot/scripts/shade_map.gd
49.5 KB, 1207 lines. LIGHT2 (30 Dec 2026): a map of light, so that shade knows where it is. Until now ambient, fill and bounce are the same at every spot: a narrow lane gets as much light as the open quay. The map is a box of points round
```
godot/scripts/shade_map.gd:144 func _init() -> void
godot/scripts/shade_map.gd:149 func _render_callback(_type: int, data: RenderData) -> void
godot/scripts/shade_map.gd:159 static func ready() -> void
godot/scripts/shade_map.gd:164 static func on() -> bool
godot/scripts/shade_map.gd:169 static func can() -> bool
godot/scripts/shade_map.gd:174 static func corners_left() -> float
godot/scripts/shade_map.gd:178 static func start(m: Node3D) -> void
godot/scripts/shade_map.gd:190 func put_button(page: Node, at: int) -> void
godot/scripts/shade_map.gd:202 func _say() -> void
godot/scripts/shade_map.gd:209 func switch(yes: bool) -> void
godot/scripts/shade_map.gd:234 func aside(yes: bool) -> void
godot/scripts/shade_map.gd:249 func _exit_tree() -> void
godot/scripts/shade_map.gd:255 func _end() -> void
godot/scripts/shade_map.gd:292 func _make_globals() -> bool
godot/scripts/shade_map.gd:307 func _came(n: Node) -> void
godot/scripts/shade_map.gd:312 static func word(m: Material) -> String
godot/scripts/shade_map.gd:318 func _paint(ms: float) -> void
godot/scripts/shade_map.gd:355 func _node(n: GeometryInstance3D, new: bool) -> void
godot/scripts/shade_map.gd:412 func _lay(n: VisualInstance3D, to: int) -> void
godot/scripts/shade_map.gd:420 static func _set_layers(n: VisualInstance3D, to: int) -> void
godot/scripts/shade_map.gd:437 func _give(m: Material) -> void
godot/scripts/shade_map.gd:457 func _known(m: Material, mesh: Mesh) -> bool
godot/scripts/shade_map.gd:487 func _cook() -> void
godot/scripts/shade_map.gd:545 static func _out_of_sight(P: Dictionary) -> void
godot/scripts/shade_map.gd:552 static func _machine() -> String
godot/scripts/shade_map.gd:556 static func _keep_made() -> void
godot/scripts/shade_map.gd:563 static func _read_made() -> void
godot/scripts/shade_map.gd:571 func _swap(back: bool) -> void
godot/scripts/shade_map.gd:596 static func _can_twin(m: BaseMaterial3D) -> bool
godot/scripts/shade_map.gd:602 static func _parts(m: BaseMaterial3D) -> Dictionary
godot/scripts/shade_map.gd:607 static func _twin_shader(m: BaseMaterial3D) -> Shader
godot/scripts/shade_map.gd:643 static func _twin(m: BaseMaterial3D) -> ShaderMaterial
godot/scripts/shade_map.gd:661 static func _copy(words_: String) -> Shader
godot/scripts/shade_map.gd:695 static func _plain(code: String) -> String
godot/scripts/shade_map.gd:704 static func _put_in(code: String) -> String
godot/scripts/shade_map.gd:719 func _tell_lights(yes: bool) -> void
godot/scripts/shade_map.gd:733 static func _lin(c: Color, k: float) -> Vector3
godot/scripts/shade_map.gd:739 func _tell() -> void
godot/scripts/shade_map.gd:763 func _say_one(what: StringName, v: Vector4) -> void
godot/scripts/shade_map.gd:770 func _inside() -> float
godot/scripts/shade_map.gd:781 func _process(dt: float) -> void
godot/scripts/shade_map.gd:834 func _where() -> void
godot/scripts/shade_map.gd:874 func _box_for(id: int) -> AABB
godot/scripts/shade_map.gd:903 func _make_box() -> void
godot/scripts/shade_map.gd:927 func _lay_out() -> void
godot/scripts/shade_map.gd:944 func _drop_box() -> void
godot/scripts/shade_map.gd:968 func _land_rows() -> void
godot/scripts/shade_map.gd:988 func _make_eye() -> void
godot/scripts/shade_map.gd:1019 func _look() -> bool
godot/scripts/shade_map.gd:1051 func _changed(b: AABB) -> void
godot/scripts/shade_map.gd:1065 func _sun_way() -> Vector3
godot/scripts/shade_map.gd:1070 func _plan_all(deep: int) -> void
godot/scripts/shade_map.gd:1084 func _do_work() -> void
godot/scripts/shade_map.gd:1101 static func _sampler(rd: RenderingDevice, soft: bool) -> RID
godot/scripts/shade_map.gd:1109 func _make_programs() -> void
godot/scripts/shade_map.gd:1123 func _make_on_card() -> void
godot/scripts/shade_map.gd:1154 static func _uniform(type: int, at: int, ids: Array) -> RDUniform
godot/scripts/shade_map.gd:1163 static func _free_on_card(t: Dictionary) -> void
godot/scripts/shade_map.gd:1170 func _land_to_card(d: PackedByteArray) -> void
godot/scripts/shade_map.gd:1175 func _copy_view(colour: RID, depth: RID, to: Vector4i, how: Vector4) -> void
godot/scripts/shade_map.gd:1190 func _work_on_card(jobs: Array, sun: Vector3) -> void
```

## godot/scripts/shaped_stone.gd
13.6 KB, 266 lines. ST2 (29 Dec 2026): stairs in the shape the player picked, in stone: any row of strips (steps and landings) as scripts/stair_shape.gd gives them, with open sides, low stone walls or an
```
godot/scripts/shaped_stone.gd:13 static func _v(p: Vector2, y: float) -> Vector3
godot/scripts/shaped_stone.gd:18 static func draw(root: Node3D, F: Dictionary, land: Callable, tint: Color, tread_mat: Material, works: StepLaying = null) -> void
godot/scripts/shaped_stone.gd:79 static func _side(sw: StoneWall, mb: MeshBuilder, s: Dictionary, kind: String, W: Dictionary, PS: Dictionary, land: Callable, tint: Color, back: Color, works: StepLaying, no_head := false) -> void
godot/scripts/shaped_stone.gd:130 static func _post(sw: StoneWall, p: Vector2, along: Vector2, y0: float, y1: float, tint: Color) -> void
godot/scripts/shaped_stone.gd:136 static func _face(a: Vector2, b: Vector2, o: Vector2) -> float
godot/scripts/shaped_stone.gd:142 static func _rail(root: Node3D, s: Dictionary, works: StepLaying, over: float) -> void
godot/scripts/shaped_stone.gd:156 static func round_rail(root: Node3D, L: Array, works: StepLaying) -> void
godot/scripts/shaped_stone.gd:162 static func _bars(root: Node3D, line: Array, works: StepLaying, soft := false) -> void
godot/scripts/shaped_stone.gd:217 static func ghost(mb: MeshBuilder, F: Dictionary, c: Color, dark: Color, rim: Color, up: float, f: PlotField) -> void
```

## godot/scripts/shop_fronts.gd
12.8 KB, 297 lines. Plan OS2 (17 Dec 2026): a general "shop front" rule. Each shop type in data/shop_fronts.json has a door, and a list
```
godot/scripts/shop_fronts.gd:14 static func ready() -> void
godot/scripts/shop_fronts.gd:25 static func rng_for(key: String, level: int, tries: int) -> RandomNumberGenerator
godot/scripts/shop_fronts.gd:31 static func _pick_w(r: RandomNumberGenerator, items: Array, avoid: Array) -> Variant
godot/scripts/shop_fronts.gd:47 static func _key_of(x: Variant) -> String
godot/scripts/shop_fronts.gd:51 static func _lv_ok(P: Dictionary, level: int) -> bool
godot/scripts/shop_fronts.gd:67 static func pick(shop: String, key: String, walls: Array, free: Callable, level: int, used: Dictionary, tries := 0) -> Dictionary
godot/scripts/shop_fronts.gd:289 static func o_wall(P: Dictionary) -> bool
godot/scripts/shop_fronts.gd:294 static func look_key(f: Dictionary) -> String
```

## godot/scripts/shore_map.gd
4.8 KB, 127 lines. Where the water meets the land (v1.39). Looks at the shapes that stand in the water (ground,
```
godot/scripts/shore_map.gd:12 static func build(root: Node, water_y: float, origin: Vector2, size: Vector2i, cell: float, skip: Array = []) -> Dictionary
godot/scripts/shore_map.gd:108 static func _cross(a: Vector3, b: Vector3, y: float) -> Vector3
godot/scripts/shore_map.gd:113 static func _stamp(d: PackedFloat32Array, w: int, h: int, origin: Vector2, cell: float, p: Vector2, q: Vector2) -> void
```

## godot/scripts/shore_waves.gd
8.2 KB, 198 lines. V14 (26 Dec 2026), a living shore: hands the picture of the waves near land (tools/sea/shore_waves.py: when a crest passes, how much of the swell comes in)
```
godot/scripts/shore_waves.gd:16 static func on() -> bool
godot/scripts/shore_waves.gd:21 static func fronts() -> bool
godot/scripts/shore_waves.gd:26 static func fresh() -> void
godot/scripts/shore_waves.gd:40 static func start(rect: Vector4, live: Dictionary, heights: Texture2D = null, long: Dictionary = {}) -> void
godot/scripts/shore_waves.gd:70 static func numbers(live: Dictionary) -> void
godot/scripts/shore_waves.gd:81 static func tick(sea: Sea, live: Dictionary) -> void
godot/scripts/shore_waves.gd:101 static func walls(services: Array, to_map: Callable) -> void
godot/scripts/shore_waves.gd:115 static func _begin(segs: PackedVector2Array) -> void
godot/scripts/shore_waves.gd:122 static func walled() -> bool
godot/scripts/shore_waves.gd:127 static func left(p: Vector2, rect: Vector4) -> float
godot/scripts/shore_waves.gd:132 static func left_there(p: Vector2, rect: Vector4) -> float
godot/scripts/shore_waves.gd:144 static func calm(S: Dictionary, segs: PackedVector2Array, W: Dictionary) -> Image
```

## godot/scripts/sign_font.gd
1.3 KB, 30 lines. Tool stops (29 Dec 2026): the game's own letters have no ✓ and no arrows. For each button with such a sign the machine was asked anew which of its own fonts has one (some 3 ms a button here, 26 ms for the trade post's
```
godot/scripts/sign_font.gd:9 static func ready() -> void
```

## godot/scripts/single_plot.gd
23.8 KB, 646 lines. PLOT1 (31 Dec 2026): one plot, one house. Rules only: which house fits a drawn shape. The tool, its clicks and what is seen: scripts/single_plot_tool.gd. Numbers and words: data/single_plot.json.
```
godot/scripts/single_plot.gd:14 func _init(field: PlotField) -> void
godot/scripts/single_plot.gd:19 static func ready() -> void
godot/scripts/single_plot.gd:24 static func words(what: String) -> String
godot/scripts/single_plot.gd:33 func plan(shape: PackedVector2Array, first: Vector2, turn := 0, looks := {}, mine := "") -> Dictionary
godot/scripts/single_plot.gd:41 func begin(shape: PackedVector2Array, first: Vector2, turn := 0, looks := {}, mine := "") -> Dictionary
godot/scripts/single_plot.gd:74 static func _crossed(P: PackedVector2Array) -> bool
godot/scripts/single_plot.gd:84 func step(J: Dictionary) -> bool
godot/scripts/single_plot.gd:123 func _no(J: Dictionary, why: String, area: float) -> void
godot/scripts/single_plot.gd:128 func _worst(J: Dictionary) -> String
godot/scripts/single_plot.gd:138 func _end(J: Dictionary, why: String) -> Dictionary
godot/scripts/single_plot.gd:149 func obstacles(mine := "") -> Array
godot/scripts/single_plot.gd:163 func _clear_of() -> Array
godot/scripts/single_plot.gd:181 func _runs(piece: Dictionary, first: Vector2) -> Array
godot/scripts/single_plot.gd:233 static func _bend(P: PackedVector2Array, i: int) -> float
godot/scripts/single_plot.gd:239 func _along(a: Vector2, b: Vector2) -> String
godot/scripts/single_plot.gd:261 func _strips(run: Dictionary, first: Vector2, front: int) -> Array
godot/scripts/single_plot.gd:283 static func _on(line: PackedVector2Array, s: float) -> Vector2
godot/scripts/single_plot.gd:296 func _house_in(S: Dictionary, share: float) -> Dictionary
godot/scripts/single_plot.gd:349 static func _tidy(ring: PackedVector2Array) -> Dictionary
godot/scripts/single_plot.gd:454 static func _front(P: PackedVector2Array) -> int
godot/scripts/single_plot.gd:465 static func _cr(P: PackedVector2Array, i: int) -> float
godot/scripts/single_plot.gd:470 static func _deg(P: PackedVector2Array, i: int) -> float
godot/scripts/single_plot.gd:476 static func straight(P: PackedVector2Array, off: float) -> PackedVector2Array
godot/scripts/single_plot.gd:495 static func _away(poly: Array, p: Vector2) -> float
godot/scripts/single_plot.gd:505 func _ground(poly: Array) -> String
godot/scripts/single_plot.gd:536 func _taken(piece: Dictionary, poly: Array) -> bool
godot/scripts/single_plot.gd:544 func dry(h: Dictionary, mine := "") -> bool
godot/scripts/single_plot.gd:564 func looks(first: Vector2) -> Dictionary
godot/scripts/single_plot.gd:572 func _newcomer(at: Vector2) -> String
godot/scripts/single_plot.gd:585 func make(C: Dictionary, look: Dictionary) -> Dictionary
godot/scripts/single_plot.gd:607 func dress(plot: Dictionary, mine := "") -> Dictionary
```

## godot/scripts/single_plot_tool.gd
21.2 KB, 620 lines. PLOT1 (31 Dec 2026): the Plots tool's second way, one plot with one house: its corners, what is seen while it is drawn or pulled, its two buttons, and the plan it makes. Which house fits is
```
godot/scripts/single_plot_tool.gd:27 func _init(field: PlotField) -> void
godot/scripts/single_plot_tool.gd:33 static func offers() -> bool
godot/scripts/single_plot_tool.gd:39 func on() -> bool
godot/scripts/single_plot_tool.gd:43 func one(zid: int) -> bool
godot/scripts/single_plot_tool.gd:48 func pulling(zid := -1) -> bool
godot/scripts/single_plot_tool.gd:52 func pick(single: bool) -> void
godot/scripts/single_plot_tool.gd:65 func drop() -> void
godot/scripts/single_plot_tool.gd:75 func away() -> void
godot/scripts/single_plot_tool.gd:89 func corner(s: Dictionary) -> Dictionary
godot/scripts/single_plot_tool.gd:107 static func loose(p: Vector2) -> Dictionary
godot/scripts/single_plot_tool.gd:112 func corners() -> Array
godot/scripts/single_plot_tool.gd:129 func look() -> void
godot/scripts/single_plot_tool.gd:146 func _key(C: Array) -> int
godot/scripts/single_plot_tool.gd:150 func _turn() -> int
godot/scripts/single_plot_tool.gd:154 func _begin(C: Array) -> Dictionary
godot/scripts/single_plot_tool.gd:170 static func _pid(z: Dictionary) -> String
godot/scripts/single_plot_tool.gd:175 func _go_on() -> void
godot/scripts/single_plot_tool.gd:188 func _note_time(t0: int) -> void
godot/scripts/single_plot_tool.gd:197 func _found(J: Dictionary) -> void
godot/scripts/single_plot_tool.gd:210 func _say_now() -> void
godot/scripts/single_plot_tool.gd:217 func _answer(C: Array) -> Dictionary
godot/scripts/single_plot_tool.gd:232 func turns() -> bool
godot/scripts/single_plot_tool.gd:242 func turn_by(n: int) -> bool
godot/scripts/single_plot_tool.gd:263 func finish(last := {}) -> bool
godot/scripts/single_plot_tool.gd:296 func _put(zid: int, P: Dictionary) -> void
godot/scripts/single_plot_tool.gd:316 func fill(zid: int) -> String
godot/scripts/single_plot_tool.gd:325 func reshape(zid: int) -> void
godot/scripts/single_plot_tool.gd:348 func _back_to(zid: int) -> void
godot/scripts/single_plot_tool.gd:354 func _kept(why: String) -> String
godot/scripts/single_plot_tool.gd:359 func road_came(zid: int) -> bool
godot/scripts/single_plot_tool.gd:378 func tick() -> void
godot/scripts/single_plot_tool.gd:408 func _as_built(pid: String, h: Dictionary) -> Dictionary
godot/scripts/single_plot_tool.gd:415 static func _sig(h: Dictionary) -> int
godot/scripts/single_plot_tool.gd:420 func spec(h: Dictionary) -> Dictionary
godot/scripts/single_plot_tool.gd:432 func _model(h: Dictionary) -> Node3D
godot/scripts/single_plot_tool.gd:439 func _no_model(k: String) -> void
godot/scripts/single_plot_tool.gd:446 static func colour(n: String) -> Color
godot/scripts/single_plot_tool.gd:452 func draw(mb: MeshBuilder, mpp: float) -> void
godot/scripts/single_plot_tool.gd:473 func _rim(mb: MeshBuilder, ring: PackedVector2Array, lines: Array) -> void
godot/scripts/single_plot_tool.gd:495 func _flat(mb: MeshBuilder, q: PackedVector2Array, c: Color) -> void
godot/scripts/single_plot_tool.gd:502 func _front_bar(mb: MeshBuilder, h: Dictionary) -> void
godot/scripts/single_plot_tool.gd:511 func _mass(mb: MeshBuilder, h: Dictionary) -> void
godot/scripts/single_plot_tool.gd:553 func tag_text() -> String
godot/scripts/single_plot_tool.gd:563 func _place_tag() -> void
godot/scripts/single_plot_tool.gd:596 func hint() -> String
godot/scripts/single_plot_tool.gd:603 func ui_key() -> String
godot/scripts/single_plot_tool.gd:608 func buttons(row: HBoxContainer) -> void
```

## godot/scripts/sit.gd
3.2 KB, 75 lines. K5: where a model with a deep stone base of its own stands on a slope. Rules only (no
```
godot/scripts/sit.gd:13 static func place(at: Vector2, cfg: Dictionary, height: Callable) -> Dictionary
godot/scripts/sit.gd:42 static func best(at: Vector2, cfg: Dictionary, height: Callable, ok: Callable) -> Vector2
godot/scripts/sit.gd:65 static func legs(at: Vector2, feet: Array, height: Callable) -> Dictionary
```

## godot/scripts/site_ground.gd
5.7 KB, 106 lines. N38 (27 Dec 2026): no hole in the ground where a piazza is. The hill is cut away for a levelled piazza as soon as it is planned (field_drawing.gd _cut_pads), and
```
godot/scripts/site_ground.gd:12 static func material() -> ShaderMaterial
godot/scripts/site_ground.gd:23 static func edge(at: Vector2, y: float, rim: Callable, land: Callable, C: Dictionary) -> Array
godot/scripts/site_ground.gd:45 static func draw(root: Node3D, at: Vector2, y: float, rim: Callable, land: Callable) -> MeshInstance3D
godot/scripts/site_ground.gd:91 static func boxes_view(node: Node3D, boxes: bool) -> void
```

## godot/scripts/site_piles.gd
3.4 KB, 81 lines. O11 (28 Dec 2026): what has been carried to a building site lies there to be seen until it is built in: stone, timber, tiles and lime in small stacks before the front wall of a house going up or being
```
godot/scripts/site_piles.gd:12 func _process(delta: float) -> void
godot/scripts/site_piles.gd:21 func look() -> void
godot/scripts/site_piles.gd:48 func _draw(o: Dictionary, n: Dictionary, C: Dictionary) -> Node3D
godot/scripts/site_piles.gd:65 func _spots(o: Dictionary, C: Dictionary) -> Array
```

## godot/scripts/soft_foot.gd
51.9 KB, 1104 lines. V10 (25 and 26 Dec 2026): painted houses meet the ground softly, as Adam's picture docs/mockups/house-foot has it: a soft shade in the corner of wall
```
godot/scripts/soft_foot.gd:33 static func ready() -> void
godot/scripts/soft_foot.gd:38 static func on() -> bool
godot/scripts/soft_foot.gd:42 static func material() -> ShaderMaterial
godot/scripts/soft_foot.gd:78 static func corners(there: bool) -> void
godot/scripts/soft_foot.gd:84 static func _corners() -> void
godot/scripts/soft_foot.gd:98 static func yard_material() -> ShaderMaterial
godot/scripts/soft_foot.gd:120 static func yard_floor(mb: MeshBuilder, q: Array, y: float) -> void
godot/scripts/soft_foot.gd:140 static func amount(place: String, front: bool, wealth: String, look := 3) -> float
godot/scripts/soft_foot.gd:153 static func _much(place: String, front: bool, wealth: String, look: int) -> float
godot/scripts/soft_foot.gd:162 static func past_doors(u: float, gaps: Array, on_wall := false) -> float
godot/scripts/soft_foot.gd:176 static func places(length: float, step: float, gaps: Array) -> PackedFloat32Array
godot/scripts/soft_foot.gd:201 static func _note(grid: Dictionary, poly: PackedVector2Array, what) -> void
godot/scripts/soft_foot.gd:210 static func _sq(p: Vector2) -> Vector2i
godot/scripts/soft_foot.gd:215 func _look_round(piazzas: Array, here := {}) -> void
godot/scripts/soft_foot.gd:254 func on_quay(p: Vector2) -> bool
godot/scripts/soft_foot.gd:262 func _paving_y(p: Vector2) -> float
godot/scripts/soft_foot.gd:289 func _inside(p: Vector2) -> bool
godot/scripts/soft_foot.gd:297 func _look_at(p: Vector2) -> int
godot/scripts/soft_foot.gd:308 func spot(p: Vector2, measured := true) -> Array
godot/scripts/soft_foot.gd:342 static func _earth_y(p: Vector2) -> float
godot/scripts/soft_foot.gd:351 func _part(h: Dictionary, bare := false) -> Dictionary
godot/scripts/soft_foot.gd:718 static func _face(y: float, floor_y: float, lean: float, most: float, plinth: bool, ledge := 0.045) -> float
godot/scripts/soft_foot.gd:726 static func _shift(y: float, floor_y: float, lean: float, its_lean: float, most: float, plinth: bool, slant: float, same: float, ledge := 0.045) -> float
godot/scripts/soft_foot.gd:733 static func _beside(w: Dictionary, u: float) -> Vector2
godot/scripts/soft_foot.gd:738 static func _goes_on(a: Array, b: Array, far: float) -> bool
godot/scripts/soft_foot.gd:745 func _out_y(p: Vector2, s: Array) -> float
godot/scripts/soft_foot.gd:758 static func _point(out: Dictionary, p: Vector2, s: Array, across: float, wide: float, y: float) -> void
godot/scripts/soft_foot.gd:767 func forget() -> void
godot/scripts/soft_foot.gd:776 func lies() -> bool
godot/scripts/soft_foot.gd:781 func town() -> int
godot/scripts/soft_foot.gd:790 func _by_houses(list: Array) -> Dictionary
godot/scripts/soft_foot.gd:806 func _squares() -> Dictionary
godot/scripts/soft_foot.gd:835 static func _near(h: Dictionary, N: Dictionary) -> int
godot/scripts/soft_foot.gd:848 func draw(parent: Node3D, list: Array, piazzas: Array, sig: int, me: int) -> bool
godot/scripts/soft_foot.gd:899 func _away(k: Vector2i) -> void
godot/scripts/soft_foot.gd:906 func _put(k: Vector2i, parts: Array) -> Node3D
godot/scripts/soft_foot.gd:966 static func shapes() -> Dictionary
godot/scripts/soft_foot.gd:981 static func _leaves(rng: RandomNumberGenerator, n: int, high: float, wide: float, lean: float, spread := 0.0) -> ArrayMesh
godot/scripts/soft_foot.gd:1014 static func _stones(rng: RandomNumberGenerator, n: int) -> ArrayMesh
godot/scripts/soft_foot.gd:1034 static func _stone_shape(rng: RandomNumberGenerator) -> ArrayMesh
godot/scripts/soft_foot.gd:1063 static func _mesh_of(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array) -> ArrayMesh
godot/scripts/soft_foot.gd:1077 func _put_small(node: Node3D, kind: String, cell: Vector2i, list: Array) -> void
```

## godot/scripts/spread_boxes.gd
4.0 KB, 93 lines. O12: small boxes on the screen (marks over places, pills beside arrows) that make room for each other and for boxes that stay where they are. Rules only, nothing is drawn here.
```
godot/scripts/spread_boxes.gd:9 static func step(items: Array, fixed: Array, area: Rect2, gap: float, times := 12, look := -1) -> void
godot/scripts/spread_boxes.gd:47 static func _spot(i: int, c: PackedVector2Array, want: PackedVector2Array, half: PackedVector2Array, fc: PackedVector2Array, fh: PackedVector2Array, area: Rect2, gap: float) -> Vector2
godot/scripts/spread_boxes.gd:60 static func _free(p: Vector2, i: int, c: PackedVector2Array, half: PackedVector2Array, fc: PackedVector2Array, fh: PackedVector2Array, area: Rect2, gap: float) -> bool
godot/scripts/spread_boxes.gd:78 static func _off(d: Vector2, over: Vector2) -> Vector2
godot/scripts/spread_boxes.gd:85 static func covered(items: Array, fixed: Array) -> int
```

## godot/scripts/stair_arch.gd
10.0 KB, 223 lines. ST4 (29 Dec 2026): the arch over the player's stairs. Adam's picture for it: the archway in Alassio, a watercolour of about 1860 ("The archway nails something that I've been thinking
```
godot/scripts/stair_arch.gd:15 static func C() -> Dictionary
godot/scripts/stair_arch.gd:21 static func keeps() -> Array
godot/scripts/stair_arch.gd:28 static func strips(F: Dictionary) -> Array
godot/scripts/stair_arch.gd:49 static func _strip(p: Dictionary, i: int, out: Vector2) -> Dictionary
godot/scripts/stair_arch.gd:55 static func at(F: Dictionary, S: Dictionary, s: float, land: Callable, ext := [0.0, 0.0]) -> Dictionary
godot/scripts/stair_arch.gd:117 static func feet(A: Dictionary, more := 0.0) -> Array
godot/scripts/stair_arch.gd:130 static func beside(A: Dictionary, more := 0.0) -> Array
godot/scripts/stair_arch.gd:142 static func round_y(A: Dictionary, x: float, more := 0.0) -> float
godot/scripts/stair_arch.gd:148 static func lamp_at(A: Dictionary) -> Dictionary
godot/scripts/stair_arch.gd:159 static func word(A: Dictionary) -> String
godot/scripts/stair_arch.gd:165 static func settle(F: Dictionary, land: Callable, around := {}) -> String
```

## godot/scripts/stair_buttons.gd
7.2 KB, 177 lines. ST2 (29 Dec 2026): the small pictures beside the stairs he is placing or has clicked: seven ways to go, three widths, three kinds of sides, the hammer and the bin. Screen only; what
```
godot/scripts/stair_buttons.gd:18 static func put(plan_) -> void
godot/scripts/stair_buttons.gd:32 func _fill() -> void
godot/scripts/stair_buttons.gd:114 static func _round(nm: String, icon_: String, size_: float, col: Color, tip: String, action: Callable) -> Button
godot/scripts/stair_buttons.gd:136 func _process(_dt: float) -> void
godot/scripts/stair_buttons.gd:161 func _beside() -> void
```

## godot/scripts/stair_extras.gd
12.3 KB, 272 lines. ST4 (29 Dec 2026, Adam: "dressing (flower pots, a lamp, a small shrine on a landing), never in anybody's way; an arch over the stairs"): what stands on the player's own stairs beside their
```
godot/scripts/stair_extras.gd:15 static func ready() -> void
godot/scripts/stair_extras.gd:20 static func has(with_: String, k: String) -> bool
godot/scripts/stair_extras.gd:24 static func put(with_: String, k: String, yes: bool) -> String
godot/scripts/stair_extras.gd:29 static func stone(sh: Dictionary) -> int
godot/scripts/stair_extras.gd:39 static func settle(F: Dictionary, want: String, land: Callable, around := {}) -> Dictionary
godot/scripts/stair_extras.gd:62 static func _y(a: float) -> float
godot/scripts/stair_extras.gd:67 static func off_way(F: Dictionary, p: Vector2) -> float
godot/scripts/stair_extras.gd:75 static func places(F: Dictionary, kind: String, land: Callable) -> Array
godot/scripts/stair_extras.gd:86 static func yaw(o: Vector2) -> float
godot/scripts/stair_extras.gd:91 static func _held(F: Dictionary, p: Vector2) -> bool
godot/scripts/stair_extras.gd:96 static func _shrine(F: Dictionary, rng: RandomNumberGenerator) -> Array
godot/scripts/stair_extras.gd:132 static func _side_at(F: Dictionary, q: Vector2, o: Vector2) -> Dictionary
godot/scripts/stair_extras.gd:140 static func _in_arch(F: Dictionary, p: Vector2, r: float) -> bool
godot/scripts/stair_extras.gd:145 static func block(F: Dictionary, s: Dictionary, i: int) -> Array
godot/scripts/stair_extras.gd:162 static func _lamp(F: Dictionary, land: Callable) -> Array
godot/scripts/stair_extras.gd:198 static func _hits(F: Dictionary, p: Vector2, r: float, kinds: Array, land: Callable) -> bool
godot/scripts/stair_extras.gd:205 static func _pots(F: Dictionary, rng: RandomNumberGenerator, land: Callable) -> Array
godot/scripts/stair_extras.gd:271 static func _off_steps(F: Dictionary, own: Dictionary, q: Vector2, r: float) -> bool
```

## godot/scripts/stair_extras_view.gd
4.5 KB, 92 lines. ST4 (29 Dec 2026): the pots, the lamp, the shrine and the arch on the player's stairs, as they are seen. Drawing only; what stands where: scripts/stair_extras.gd. The pots are the town's own
```
godot/scripts/stair_extras_view.gd:12 static func draw(root: Node3D, F: Dictionary, land: Callable, tint: Color, works: StepLaying = null) -> void
godot/scripts/stair_extras_view.gd:68 static func ghost(mb: MeshBuilder, F: Dictionary, c: Color, dark: Color, land: Callable) -> void
```

## godot/scripts/stair_joins.gd
8.4 KB, 216 lines. TERR1 (31 Dec 2026, Adam: "Path doesn't join steps properly"): where a road or a path that ends near the foot or the head of stairs catches on to them. Rules only, nothing is drawn.
```
godot/scripts/stair_joins.gd:14 func _init(tool) -> void
godot/scripts/stair_joins.gd:18 static func cfg() -> Dictionary
godot/scripts/stair_joins.gd:24 static func ends_of(F: Dictionary) -> Array
godot/scripts/stair_joins.gd:36 func ends() -> Array
godot/scripts/stair_joins.gd:53 func near(p: Vector2, from := Vector2.INF, all := []) -> Array
godot/scripts/stair_joins.gd:68 func lead(e: Array) -> Array
godot/scripts/stair_joins.gd:92 func led(pts: Array) -> Dictionary
godot/scripts/stair_joins.gd:123 func across(pts: Array, L: Dictionary) -> Array
godot/scripts/stair_joins.gd:148 func feet() -> Array
godot/scripts/stair_joins.gd:168 func join_all(m: Dictionary) -> bool
godot/scripts/stair_joins.gd:207 func _on_road(p: Vector2, but: int, by := 0.6) -> bool
```

## godot/scripts/stair_plan.gd
21.4 KB, 579 lines. ST2 (29 Dec 2026): choosing the shape of stairs. Rules only; the small pictures beside the stairs are scripts/stair_buttons.gd, the shapes scripts/stair_shape.gd. StairsTool.plan is the
```
godot/scripts/stair_plan.gd:27 func still(F: Dictionary) -> String
godot/scripts/stair_plan.gd:31 func _init(tool) -> void
godot/scripts/stair_plan.gd:35 func open() -> bool
godot/scripts/stair_plan.gd:40 func auto() -> bool
godot/scripts/stair_plan.gd:45 func wants(on_ := "") -> Array
godot/scripts/stair_plan.gd:60 static func shape_at(F: Dictionary) -> Dictionary
godot/scripts/stair_plan.gd:70 func click(F: Dictionary) -> void
godot/scripts/stair_plan.gd:99 func on_plan() -> bool
godot/scripts/stair_plan.gd:107 func _other(F: Dictionary) -> Dictionary
godot/scripts/stair_plan.gd:133 func offer(F: Dictionary, all := false) -> Dictionary
godot/scripts/stair_plan.gd:163 func seek(all := false) -> bool
godot/scripts/stair_plan.gd:195 func looking() -> bool
godot/scripts/stair_plan.gd:201 func _tries() -> Array
godot/scripts/stair_plan.gd:221 func _shapes_too() -> Array
godot/scripts/stair_plan.gd:230 func _told(F: Dictionary, e: Dictionary) -> Dictionary
godot/scripts/stair_plan.gd:247 func _no_way(along: Dictionary) -> String
godot/scripts/stair_plan.gd:256 func turn(by: int) -> void
godot/scripts/stair_plan.gd:271 func begin(F: Dictionary) -> void
godot/scripts/stair_plan.gd:279 func begin_own(F: Dictionary) -> void
godot/scripts/stair_plan.gd:300 func picked(what: String, k: String) -> bool
godot/scripts/stair_plan.gd:305 func choose(what: String, k: String) -> void
godot/scripts/stair_plan.gd:329 func _standing() -> Dictionary
godot/scripts/stair_plan.gd:337 func same(sh: Dictionary) -> bool
godot/scripts/stair_plan.gd:342 func changed() -> bool
godot/scripts/stair_plan.gd:346 func build() -> void
godot/scripts/stair_plan.gd:368 func bin() -> void
godot/scripts/stair_plan.gd:383 func price() -> int
godot/scripts/stair_plan.gd:390 func stock() -> int
godot/scripts/stair_plan.gd:395 func closes() -> bool
godot/scripts/stair_plan.gd:403 func close() -> void
godot/scripts/stair_plan.gd:414 func clear() -> void
godot/scripts/stair_plan.gd:425 func _after() -> void
godot/scripts/stair_plan.gd:431 func _show() -> void
godot/scripts/stair_plan.gd:440 func _look() -> void
godot/scripts/stair_plan.gd:445 func _done() -> void
godot/scripts/stair_plan.gd:450 func _fit(sh: Dictionary) -> Dictionary
godot/scripts/stair_plan.gd:465 func step() -> bool
godot/scripts/stair_plan.gd:507 func _ground_moved() -> bool
godot/scripts/stair_plan.gd:539 func ground_words() -> String
godot/scripts/stair_plan.gd:549 func shown() -> Dictionary
godot/scripts/stair_plan.gd:553 func colour() -> String
godot/scripts/stair_plan.gd:560 func unused() -> bool
```

## godot/scripts/stair_round.gd
12.3 KB, 267 lines. ST3 (29 Dec 2026, Adam: "for them to potentially be spiral stairs, spiral stone staircases ... more so for looks"): stairs that wind round a stone post. Rules only (the stones:
```
godot/scripts/stair_round.gd:22 static func forget() -> void
godot/scripts/stair_round.gd:27 static func metre(a: Vector2, b: Vector2) -> float
godot/scripts/stair_round.gd:37 static func is_one(go: String) -> bool
godot/scripts/stair_round.gd:41 static func C() -> Dictionary
godot/scripts/stair_round.gd:48 static func at(R: Dictionary, a: float, r: float) -> Vector2
godot/scripts/stair_round.gd:52 static func dir(R: Dictionary, a: float) -> Vector2
godot/scripts/stair_round.gd:57 static func on(R: Dictionary, a: float) -> Vector2
godot/scripts/stair_round.gd:62 static func levels(R: Dictionary, p: Vector2) -> PackedFloat32Array
godot/scripts/stair_round.gd:76 static func under(R: Dictionary, p: Vector2) -> float
godot/scripts/stair_round.gd:82 static func thick(rise: float) -> float
godot/scripts/stair_round.gd:86 static func on_landing(R: Dictionary, p: Vector2) -> bool
godot/scripts/stair_round.gd:93 static func height(R: Dictionary, p: Vector2, last: float, ground: Callable) -> float
godot/scripts/stair_round.gd:112 static func make(top: Vector2, out: Vector2, y: float, go: String, S: Dictionary, land: Callable, hint := 0) -> Dictionary
godot/scripts/stair_round.gd:147 static func _near(R: Dictionary, a: float, i: int, land: Callable, seen: Dictionary) -> float
godot/scripts/stair_round.gd:160 static func _one(R: Dictionary, S: Dictionary, land: Callable, seen = null) -> Dictionary
godot/scripts/stair_round.gd:218 static func _head(R: Dictionary, p: Vector2, h: float, less := 0.0) -> bool
godot/scripts/stair_round.gd:226 static func _whole(R: Dictionary, S: Dictionary, land: Callable, low: float, foot: Vector2, way: Vector2, long: float) -> Dictionary
godot/scripts/stair_round.gd:254 static func aside(R: Dictionary, p: Vector2) -> float
godot/scripts/stair_round.gd:261 static func area(R: Dictionary) -> float
godot/scripts/stair_round.gd:266 static func turns(R: Dictionary) -> float
```

## godot/scripts/stair_shape.gd
11.2 KB, 251 lines. ST2 (29 Dec 2026, Adam: "have them either go straight out or turn to the left or turn to the right ... these would remain stairs", "more so for looks, so once again people can really
```
godot/scripts/stair_shape.gd:22 static func cfg() -> Dictionary
godot/scripts/stair_shape.gd:28 static func usual() -> Dictionary
godot/scripts/stair_shape.gd:33 static func full(sh: Dictionary) -> Dictionary
godot/scripts/stair_shape.gd:41 static func alike(a: Dictionary, b: Dictionary) -> bool
godot/scripts/stair_shape.gd:47 static func area(F: Dictionary) -> float
godot/scripts/stair_shape.gd:57 static func hand(go: String) -> float
godot/scripts/stair_shape.gd:62 static func turns(go: String) -> bool
godot/scripts/stair_shape.gd:66 static func strip(p: Dictionary, more := 0.0, long := 0.0) -> PackedVector2Array
godot/scripts/stair_shape.gd:74 static func parts(F: Dictionary) -> Array
godot/scripts/stair_shape.gd:85 static func foot(F: Dictionary) -> Array
godot/scripts/stair_shape.gd:90 static func _land(top: Vector2, way: Vector2, long: float, half: float, y: float) -> Dictionary
godot/scripts/stair_shape.gd:94 static func _steps(top: Vector2, way: Vector2, n: int, half: float, y: float, S: Dictionary) -> Dictionary
godot/scripts/stair_shape.gd:100 static func make(top: Vector2, out: Vector2, y: float, go: String, S: Dictionary, down: Callable, land: Callable, hint := 0) -> Dictionary
godot/scripts/stair_shape.gd:128 static func _with_landing(top: Vector2, out: Vector2, al: Vector2, y: float, go: String, S: Dictionary, down: Callable, land: Callable, hint: int) -> Array
godot/scripts/stair_shape.gd:171 static func _clear(P: Array, land: Callable, over := 0.0) -> String
godot/scripts/stair_shape.gd:189 static func _whole(P: Array, top: Vector2, out: Vector2, al: Vector2, go: String, S: Dictionary, land: Callable) -> Dictionary
godot/scripts/stair_shape.gd:231 static func _sides(P: Array, top: Vector2, out: Vector2, al: Vector2, go: String, h: float, y: float, low: float, foot_: Vector2) -> Array
```

## godot/scripts/stairs_tool.gd
75.4 KB, 1674 lines. N5 (28 Dec 2026): stairs the player places himself, a button in Logistics. He points at the edge of raised ground (a piazza, a quay, a road, a terrace)
```
godot/scripts/stairs_tool.gd:39 func _init(field: PlotField) -> void
godot/scripts/stairs_tool.gd:52 func tops(s: Dictionary) -> Array
godot/scripts/stairs_tool.gd:62 func _pad_near(m: Dictionary) -> Dictionary
godot/scripts/stairs_tool.gd:67 func _pad_top(s: Dictionary, m: Dictionary) -> Array
godot/scripts/stairs_tool.gd:76 static func shaped(m: Dictionary) -> bool
godot/scripts/stairs_tool.gd:81 func shaped_tops(s: Dictionary) -> Array
godot/scripts/stairs_tool.gd:90 func without(list: Array, his: Array) -> Array
godot/scripts/stairs_tool.gd:95 func of_quay(s: Dictionary) -> Array
godot/scripts/stairs_tool.gd:108 func _at_quay(s: Dictionary, m: Dictionary) -> Dictionary
godot/scripts/stairs_tool.gd:115 func _on_land(m: Dictionary) -> Dictionary
godot/scripts/stairs_tool.gd:120 func _land_from(E: Dictionary, m: Dictionary) -> Dictionary
godot/scripts/stairs_tool.gd:139 func grew() -> void
godot/scripts/stairs_tool.gd:169 func refit(m: Dictionary) -> bool
godot/scripts/stairs_tool.gd:190 func _other_way(E: Dictionary, m: Dictionary, heads: Array, being: Dictionary) -> Dictionary
godot/scripts/stairs_tool.gd:219 func if_as(plan_: Dictionary, old: Dictionary) -> Array
godot/scripts/stairs_tool.gd:245 func edge_of(m: Dictionary) -> Dictionary
godot/scripts/stairs_tool.gd:265 func _shape_at(E: Dictionary, out: Vector2, sh: Dictionary) -> Dictionary
godot/scripts/stairs_tool.gd:279 func _held(F: Dictionary, land: Callable) -> float
godot/scripts/stairs_tool.gd:294 func _around(F: Dictionary, E: Dictionary) -> Dictionary
godot/scripts/stairs_tool.gd:324 func _house_beside(from: Vector2, out: Vector2, thick: float, _top: float) -> float
godot/scripts/stairs_tool.gd:348 func extras_for(E: Dictionary, sh: Dictionary) -> Dictionary
godot/scripts/stairs_tool.gd:367 func sizes(on_: String, sh: Dictionary) -> Dictionary
godot/scripts/stairs_tool.gd:379 static func plain(on_: String, sh: Dictionary) -> bool
godot/scripts/stairs_tool.gd:384 func shape_of(m: Dictionary) -> Dictionary
godot/scripts/stairs_tool.gd:396 func again(m: Dictionary) -> Dictionary
godot/scripts/stairs_tool.gd:415 func for_quay(s: Dictionary) -> int
godot/scripts/stairs_tool.gd:421 func living(m: Dictionary) -> Dictionary
godot/scripts/stairs_tool.gd:432 func quay_ways(s: Dictionary, ways: Array) -> Array
godot/scripts/stairs_tool.gd:450 static func here(m: Dictionary) -> bool
godot/scripts/stairs_tool.gd:455 func on_ground() -> Array
godot/scripts/stairs_tool.gd:484 func ramps() -> Array
godot/scripts/stairs_tool.gd:509 func _ramp_of(m: Dictionary, how: Dictionary, others: Array) -> Dictionary
godot/scripts/stairs_tool.gd:543 func _quay_edge(m: Dictionary) -> Dictionary
godot/scripts/stairs_tool.gd:553 func _host(m: Dictionary, E: Dictionary, top: Vector2, way: Vector2) -> Dictionary
godot/scripts/stairs_tool.gd:598 func for_ramps() -> Array
godot/scripts/stairs_tool.gd:609 func ramp_offer(m: Dictionary) -> Dictionary
godot/scripts/stairs_tool.gd:614 func turn(m: Dictionary, r: Dictionary) -> void
godot/scripts/stairs_tool.gd:623 func _ramp_heads(kind: String) -> Array
godot/scripts/stairs_tool.gd:628 func _resolve(m: Dictionary) -> Dictionary
godot/scripts/stairs_tool.gd:637 func _down(top: Vector2, way: Vector2, y: float, land: Callable, rise := 0.0, tread := 0.0, half := 0.0, most := 0) -> Dictionary
godot/scripts/stairs_tool.gd:677 func _turned(top: Vector2, out: Vector2, way: Vector2, y: float, land: Callable, on_ := "") -> Dictionary
godot/scripts/stairs_tool.gd:698 static func shapes(F: Dictionary, more := 0.0, long := 0.0) -> Array
godot/scripts/stairs_tool.gd:710 func ground(foot := 0.0, more := 0.0) -> Array
godot/scripts/stairs_tool.gd:718 func gaps() -> Array
godot/scripts/stairs_tool.gd:737 func _off_edge(top: Vector2, way: Vector2, long: float, half: float, out: Vector2) -> PackedVector2Array
godot/scripts/stairs_tool.gd:743 func heads() -> Array
godot/scripts/stairs_tool.gd:753 func lanes() -> Array
godot/scripts/stairs_tool.gd:769 func walked() -> Array
godot/scripts/stairs_tool.gd:786 func rounds() -> Array
godot/scripts/stairs_tool.gd:791 func over(a: Vector2, b: Vector2) -> bool
godot/scripts/stairs_tool.gd:812 func tidy() -> void
godot/scripts/stairs_tool.gd:827 func _stands(m: Dictionary) -> bool
godot/scripts/stairs_tool.gd:848 func _rec() -> RefCounted
godot/scripts/stairs_tool.gd:853 func _edges() -> Array
godot/scripts/stairs_tool.gd:880 func _on_y(y: float) -> Vector2
godot/scripts/stairs_tool.gd:888 func _lane_edges(p: Vector2, near: float) -> Array
godot/scripts/stairs_tool.gd:894 func _lane_side(li: int, k: int, p: Vector2, near: float) -> Array
godot/scripts/stairs_tool.gd:923 func _terrace_edges(p: Vector2, near: float) -> Array
godot/scripts/stairs_tool.gd:958 func look() -> Dictionary
godot/scripts/stairs_tool.gd:972 func _look() -> Dictionary
godot/scripts/stairs_tool.gd:989 func seen(all := false) -> Dictionary
godot/scripts/stairs_tool.gd:994 func seek() -> void
godot/scripts/stairs_tool.gd:1001 func _best(E: Dictionary, sh := {}) -> Dictionary
godot/scripts/stairs_tool.gd:1044 func _flight(E: Dictionary, by: float, turn := 0, sh := {}) -> Dictionary
godot/scripts/stairs_tool.gd:1102 func _why(F: Dictionary, E: Dictionary) -> String
godot/scripts/stairs_tool.gd:1190 func _world(p: Vector2) -> Dictionary
godot/scripts/stairs_tool.gd:1241 func under() -> Dictionary
godot/scripts/stairs_tool.gd:1271 func standing() -> Array
godot/scripts/stairs_tool.gd:1288 func pick(yes: bool) -> void
godot/scripts/stairs_tool.gd:1299 func ui_key() -> String
godot/scripts/stairs_tool.gd:1303 func hint() -> String
godot/scripts/stairs_tool.gd:1308 func delete_click() -> bool
godot/scripts/stairs_tool.gd:1322 func say(F: Dictionary) -> String
godot/scripts/stairs_tool.gd:1340 func click() -> void
godot/scripts/stairs_tool.gd:1354 static func _back_of(m: Dictionary) -> int
godot/scripts/stairs_tool.gd:1358 func build(F: Dictionary) -> void
godot/scripts/stairs_tool.gd:1375 func mark_of(F: Dictionary, stone: int, parts: Dictionary) -> Dictionary
godot/scripts/stairs_tool.gd:1388 func change(m: Dictionary, F: Dictionary) -> void
godot/scripts/stairs_tool.gd:1416 func _unpay(c: Dictionary) -> int
godot/scripts/stairs_tool.gd:1428 func remove(m: Dictionary, all := false) -> void
godot/scripts/stairs_tool.gd:1455 func take_back() -> bool
godot/scripts/stairs_tool.gd:1470 func _back_to_old(c: Dictionary) -> void
godot/scripts/stairs_tool.gd:1485 func stop_change(w: Dictionary) -> void
godot/scripts/stairs_tool.gd:1494 func _give_back(m: Dictionary, share: float) -> int
godot/scripts/stairs_tool.gd:1503 func _changed(t: String, new := {}, roads := false) -> void
godot/scripts/stairs_tool.gd:1511 func _say(t: String) -> void
godot/scripts/stairs_tool.gd:1520 func preview(mb: MeshBuilder) -> void
godot/scripts/stairs_tool.gd:1542 func _col(k: String) -> Color
godot/scripts/stairs_tool.gd:1547 func ghost(mb: MeshBuilder, F: Dictionary, k: String) -> void
godot/scripts/stairs_tool.gd:1584 func draw() -> void
godot/scripts/stairs_tool.gd:1615 func trees() -> void
godot/scripts/stairs_tool.gd:1626 func _draw_one(to: Node3D, F: Dictionary, ramp: bool) -> void
godot/scripts/stairs_tool.gd:1638 func draw_now(F := {}) -> void
godot/scripts/stairs_tool.gd:1649 func ramp_now(r: Dictionary) -> void
godot/scripts/stairs_tool.gd:1657 func seen_new() -> void
godot/scripts/stairs_tool.gd:1665 func clear() -> void
```

## godot/scripts/stand_view.gd
12.1 KB, 283 lines. N26 (28 Dec 2026): draws what a placed building on a slope stands on (scripts/stands.gd): the paving round it, the terrace's walls down to the ground, the low walls that hold
```
godot/scripts/stand_view.gd:8 static func rim(s: Dictionary, land: Callable) -> Array
godot/scripts/stand_view.gd:47 static func _runs(kinds: PackedInt32Array, want: Array) -> Array
godot/scripts/stand_view.gd:75 static func _keep(hold: Node3D) -> Array
godot/scripts/stand_view.gd:83 static func _again(hold: Node3D, pieces: Array) -> void
godot/scripts/stand_view.gd:97 static func draw(f, root: Node3D, s: Dictionary) -> void
godot/scripts/stand_view.gd:199 static func _way(s: Dictionary, sw: StoneWall, tint: Color, land: Callable, flat: Callable) -> void
godot/scripts/stand_view.gd:233 static func ghost(mb: MeshBuilder, s: Dictionary, ok: bool, no: Color) -> void
godot/scripts/stand_view.gd:282 static func _v(p: Vector2, y: float) -> Vector3
```

## godot/scripts/stands.gd
19.7 KB, 455 lines. N26 (28 Dec 2026): how a placed building sits on a slope. Its floor is halfway between the lowest and the highest ground under it; the hill behind is cut away, and in
```
godot/scripts/stands.gd:13 static func ready() -> void
godot/scripts/stands.gd:18 static func has(s: Dictionary) -> bool
godot/scripts/stands.gd:26 static func knows(s: Dictionary) -> bool
godot/scripts/stands.gd:32 static func frame(s: Dictionary) -> Array
godot/scripts/stands.gd:41 static func shape(s: Dictionary, extra := 0.0) -> Array
godot/scripts/stands.gd:46 static func _ring(at: Vector2, F: Array, m: Array) -> PackedVector2Array
godot/scripts/stands.gd:53 static func pad(s: Dictionary) -> Dictionary
godot/scripts/stands.gd:61 static func plan(s: Dictionary, land: Callable, stop: Callable) -> Dictionary
godot/scripts/stands.gd:97 static func _at_level(s: Dictionary, F: Array, y: float, land: Callable, look: Callable, narrow: bool) -> Dictionary
godot/scripts/stands.gd:120 static func _front(s: Dictionary, F: Array, at: Vector2, y: float, land: Callable) -> float
godot/scripts/stands.gd:129 static func _grow(at: Vector2, F: Array, m: Array, want: Array, free: Callable) -> void
godot/scripts/stands.gd:162 static func _down(e: Vector2, out: Vector2, y: float, land: Callable, free: Callable) -> int
godot/scripts/stands.gd:178 static func _steps(at: Vector2, F: Array, m: Array, y: float, land: Callable, free: Callable) -> Dictionary
godot/scripts/stands.gd:218 static func _level(at: Vector2, F: Array, m: Array, y: float, land: Callable, free: Callable) -> Dictionary
godot/scripts/stands.gd:260 static func town(f: PlotField, s: Dictionary, taken := []) -> Callable
godot/scripts/stands.gd:290 static func _box(q: PackedVector2Array) -> Rect2
godot/scripts/stands.gd:298 static func give(f: PlotField, s: Dictionary, taken := []) -> void
godot/scripts/stands.gd:306 static func give_all(f: PlotField) -> bool
godot/scripts/stands.gd:321 static func flight(s: Dictionary) -> Array
godot/scripts/stands.gd:332 static func walked(path: PackedVector2Array, stands: Dictionary) -> Dictionary
godot/scripts/stands.gd:354 static func _in(path: PackedVector2Array, s: Dictionary) -> PackedVector2Array
godot/scripts/stands.gd:382 static func _round(p: Vector2, q: Vector2, poly: PackedVector2Array) -> PackedVector2Array
godot/scripts/stands.gd:411 static func _crosses(p: Vector2, q: Vector2, poly: PackedVector2Array) -> bool
godot/scripts/stands.gd:419 static func set_back(f: PlotField, s: Dictionary, out: Vector2, gap: float) -> Vector2
```

## godot/scripts/start_screen.gd
12.6 KB, 340 lines. START1 (30 Dec 2026, Adam: "Game settings at start, similar to how manor lords does it"): the screen a new game begins with. Pictures first: which land, then Calm, Normal or Hard,
```
godot/scripts/start_screen.gd:20 static func wanted() -> bool
godot/scripts/start_screen.gd:28 static func open(ui_, opening := false) -> StartScreen
godot/scripts/start_screen.gd:48 func _ready() -> void
godot/scripts/start_screen.gd:66 func back() -> void
godot/scripts/start_screen.gd:72 func _wake() -> void
godot/scripts/start_screen.gd:77 func _exit_tree() -> void
godot/scripts/start_screen.gd:82 func _input(e: InputEvent) -> void
godot/scripts/start_screen.gd:91 func make() -> void
godot/scripts/start_screen.gd:143 func _margin(parent: Node, x: int, y: int) -> MarginContainer
godot/scripts/start_screen.gd:154 func _size(name: String) -> Vector2
godot/scripts/start_screen.gd:159 static func _texture(name: String) -> Texture2D
godot/scripts/start_screen.gd:165 func _pictured(parent: Node, name: String, picture: String, size: Vector2, lit: bool, act: Callable) -> Button
godot/scripts/start_screen.gd:197 func _strip(b: Button, high: float) -> HBoxContainer
godot/scripts/start_screen.gd:208 func _land(parent: Node, L: Array) -> void
godot/scripts/start_screen.gd:220 func _card(parent: Node, c: Dictionary) -> void
godot/scripts/start_screen.gd:232 static func _goods(h: Node, store: Dictionary, px: int) -> void
godot/scripts/start_screen.gd:239 func _row(parent: Node, r: Dictionary) -> void
godot/scripts/start_screen.gd:261 static func mark_of(h: Node, row: String, c: Dictionary, px: int) -> void
godot/scripts/start_screen.gd:309 static func summary(parent: Node) -> void
godot/scripts/start_screen.gd:326 func start() -> void
```

## godot/scripts/step_ashore.gd
2.5 KB, 45 lines. Y8 (26 Dec 2026): at a quay or a pier the crew of a fishing boat fades out aboard and in ashore, in about a second (half a second at first; Adam, 26 Dec: slower), instead of being here one moment and there the next. Adam: "a very short fade
```
godot/scripts/step_ashore.gd:9 static func on() -> bool
godot/scripts/step_ashore.gd:15 static func long(which: String, fast := 1.0) -> float
godot/scripts/step_ashore.gd:21 static func aboard(since: float, left: float, fast := 1.0) -> float
godot/scripts/step_ashore.gd:28 static func waits(home: float) -> float
godot/scripts/step_ashore.gd:36 static func sets_off(metres: float, joins: float) -> float
godot/scripts/step_ashore.gd:44 static func ashore(was: float, seconds: float, left := INF, fast := 1.0) -> float
```

## godot/scripts/step_laying.gd
4.7 KB, 97 lines. ST1 (28 Dec 2026): in what order the stones of stairs or a ramp are laid. Drawing only. As at a quay (scripts/quay_laying.gd) and a boat ramp the finished stones are made once, each with
```
godot/scripts/step_laying.gd:16 func _init(line: PackedVector2Array, low_: float, high: float, half_: float, one_: float, ground: Callable, B: Dictionary) -> void
godot/scripts/step_laying.gd:27 func core() -> Color
godot/scripts/step_laying.gd:31 func number(turn_: float) -> float
godot/scripts/step_laying.gd:35 func turn(at: Vector3, what: int, _up := 1.0) -> float
godot/scripts/step_laying.gd:52 func peg(q: Vector2) -> float
godot/scripts/step_laying.gd:57 func run(root: Node3D, line: PackedVector2Array, ys: PackedFloat32Array, tint: Color, floor_mat: Material) -> void
```

## godot/scripts/step_works.gd
4.7 KB, 126 lines. ST1 (28 Dec 2026, Adam: "build steps one brick at a time like we do other things", "Let's go with 1 minute at normal speed"): the stairs and the ramps that are being built. Rules only,
```
godot/scripts/step_works.gd:23 static func cfg() -> Dictionary
godot/scripts/step_works.gd:28 static func words(k: String) -> String
godot/scripts/step_works.gd:33 static func secs() -> float
godot/scripts/step_works.gd:38 static func at_once() -> void
godot/scripts/step_works.gd:42 static func reset() -> void
godot/scripts/step_works.gd:47 static func begin(w: Dictionary) -> Dictionary
godot/scripts/step_works.gd:56 static func drop(w: Dictionary) -> void
godot/scripts/step_works.gd:65 static func share(w: Dictionary) -> float
godot/scripts/step_works.gd:70 static func of_mark(m: Dictionary) -> Dictionary
godot/scripts/step_works.gd:78 static func of_steps(F: Dictionary) -> Dictionary
godot/scripts/step_works.gd:88 static func to_save() -> Array
godot/scripts/step_works.gd:108 static func from_save(old) -> void
```

## godot/scripts/step_works_view.gd
20.2 KB, 510 lines. ST1 (28 Dec 2026): the stairs and ramps being built (scripts/step_works.gd), in the town: they are begun, seen, given up and finished here. StairsTool.works is the one there is.
```
godot/scripts/step_works_view.gd:25 func _init(field: PlotField) -> void
godot/scripts/step_works_view.gd:32 func begin_stairs(F: Dictionary, m: Dictionary, own := {}, paid := {}) -> void
godot/scripts/step_works_view.gd:41 func begin_ramp(F: Dictionary, r: Dictionary, m: Dictionary, said: String) -> void
godot/scripts/step_works_view.gd:53 static func _how(r: Dictionary) -> Dictionary
godot/scripts/step_works_view.gd:59 func _shape(w: Dictionary, F: Dictionary, r: Dictionary) -> void
godot/scripts/step_works_view.gd:74 static func _plain(F: Dictionary) -> Dictionary
godot/scripts/step_works_view.gd:82 func _begun(w: Dictionary) -> void
godot/scripts/step_works_view.gd:88 func _changed() -> void
godot/scripts/step_works_view.gd:101 func _let_go(no: int) -> void
godot/scripts/step_works_view.gd:108 func stop(w: Dictionary) -> void
godot/scripts/step_works_view.gd:119 func ground(foot := 0.0, more := 0.0) -> Array
godot/scripts/step_works_view.gd:127 func _ground_of(w: Dictionary, foot: float, more: float) -> Array
godot/scripts/step_works_view.gd:136 func begun() -> Array
godot/scripts/step_works_view.gd:141 func solids() -> Array
godot/scripts/step_works_view.gd:152 func look() -> void
godot/scripts/step_works_view.gd:198 func _finish(ws: Array) -> void
godot/scripts/step_works_view.gd:236 func seen(by: String) -> void
godot/scripts/step_works_view.gd:245 func clear() -> void
godot/scripts/step_works_view.gd:258 func tidy() -> void
godot/scripts/step_works_view.gd:262 func _fits() -> void
godot/scripts/step_works_view.gd:314 static func _same(a: Dictionary, b: Dictionary, keys: Array) -> bool
godot/scripts/step_works_view.gd:323 func _anew(w: Dictionary) -> void
godot/scripts/step_works_view.gd:335 func _put(w: Dictionary) -> void
godot/scripts/step_works_view.gd:346 func _tint(p: Vector2) -> Color
godot/scripts/step_works_view.gd:350 func _floor(p: Vector2, tread: bool) -> Material
godot/scripts/step_works_view.gd:355 func _stones(w: Dictionary, N: Dictionary) -> void
godot/scripts/step_works_view.gd:379 func _order(w: Dictionary) -> StepLaying
godot/scripts/step_works_view.gd:407 func _marks(w: Dictionary) -> Array
godot/scripts/step_works_view.gd:457 func _pegs(w: Dictionary, root: Node3D) -> void
godot/scripts/step_works_view.gd:489 func _heap(w: Dictionary, N: Dictionary) -> void
```

## godot/scripts/steps_bank.gd
46.0 KB, 1021 lines. KA3 (27 Dec 2026, Adam's photo 20): the earth beside steps, and beside a lane that lies lower than the hill. What lay over the ends of the steps was the
```
godot/scripts/steps_bank.gd:29 static func ready() -> void
godot/scripts/steps_bank.gd:34 func _init(field: PlotField) -> void
godot/scripts/steps_bank.gd:41 static func ragged() -> Array
godot/scripts/steps_bank.gd:47 static func noise(x: float, s: int) -> float
godot/scripts/steps_bank.gd:56 func at(p: Vector2) -> float
godot/scripts/steps_bank.gd:82 func _solid(isle: int, M: Dictionary) -> Dictionary
godot/scripts/steps_bank.gd:111 func cut(map: PackedByteArray, faces, me: int) -> bool
godot/scripts/steps_bank.gd:157 func put() -> void
godot/scripts/steps_bank.gd:174 func _key(li: int, solid: Dictionary) -> int
godot/scripts/steps_bank.gd:208 func _h(p: Vector2) -> float
godot/scripts/steps_bank.gd:214 func _shut(p: Vector2, solid: Dictionary, M) -> bool
godot/scripts/steps_bank.gd:221 func _quay(p: Vector2, M) -> int
godot/scripts/steps_bank.gd:227 func _level(li: int, quay: int, M) -> bool
godot/scripts/steps_bank.gd:233 func _round_corner(li: int, from: Vector2, to: Vector2, n: Vector2, y: float, s: float, quay: int, solid: Dictionary, M, side: float, out: Dictionary) -> Array
godot/scripts/steps_bank.gd:261 func _to_quay(li: int, e: Vector2, way: Vector2, n: Vector2, y: float, s: float, solid: Dictionary, M, side: float, out: Dictionary) -> Array
godot/scripts/steps_bank.gd:284 func _lane(li: int, solid: Dictionary, M, me: int) -> Dictionary
godot/scripts/steps_bank.gd:363 func _row(li: int, e: Vector2, n: Vector2, y: float, s: float, st: bool, rise: float, solid: Dictionary, M, side: float, out: Dictionary, wall: float, wall_out: float, past := 0)
godot/scripts/steps_bank.gd:409 func _paved_over(e: Vector2, n: Vector2, y: float, other: int, M, out: Dictionary) -> void
godot/scripts/steps_bank.gd:434 func _even(rows: Array) -> void
godot/scripts/steps_bank.gd:452 func height(r: Dictionary, d: float) -> float
godot/scripts/steps_bank.gd:467 func _cells(run: Array, li: int, out: Dictionary) -> void
godot/scripts/steps_bank.gd:500 func _flight_key(F: Dictionary) -> int
godot/scripts/steps_bank.gd:505 func _over_flights(map: PackedByteArray, M, faces = null) -> void
godot/scripts/steps_bank.gd:554 func make(mat: Material, pace, me: int) -> bool
godot/scripts/steps_bank.gd:569 func _earth(r: Dictionary, mat: Material) -> void
godot/scripts/steps_bank.gd:645 static func _tri(v: PackedVector3Array, nr: PackedVector3Array, ix: PackedInt32Array, a: int, b: int, c: int) -> void
godot/scripts/steps_bank.gd:659 func _strew(r: Dictionary, solid: Dictionary) -> void
godot/scripts/steps_bank.gd:738 static func _far_on(rng: RandomNumberGenerator, between: Array) -> float
godot/scripts/steps_bank.gd:743 static func _rows_at(run: Array, q: int, u: float) -> Vector2
godot/scripts/steps_bank.gd:749 static func _spot(a: Dictionary, b: Dictionary, u: float, d: float) -> Vector2
godot/scripts/steps_bank.gd:754 func _free(a: Dictionary, b: Dictionary, p: Vector2, d: float, solid: Dictionary, M) -> bool
godot/scripts/steps_bank.gd:762 func _y(a: Dictionary, b: Dictionary, u: float, d: float) -> float
godot/scripts/steps_bank.gd:767 func _drawn(r: Dictionary, d: float) -> float
godot/scripts/steps_bank.gd:780 func at_or_hill(p: Vector2) -> float
godot/scripts/steps_bank.gd:789 func _stone(small: Array, large: Array, run: Array, at_row: int, u: float, d: float, size: float, tint: Color, earth: Color, rng: RandomNumberGenerator, solid: Dictionary, M) -> void
godot/scripts/steps_bank.gd:804 func _slab(flat: Array, run: Array, at_row: int, u: float, d: float, size: float, tint: Color, earth: Color, rng: RandomNumberGenerator, solid: Dictionary, M) -> bool
godot/scripts/steps_bank.gd:828 func _tuft(tufts: Array, run: Array, at_row: int, u: float, d: float, k: float, rng: RandomNumberGenerator, solid: Dictionary, M) -> void
godot/scripts/steps_bank.gd:844 func _hang(node: Node3D, name: String, list: Array, shapes: Array, mat: Material, shadow: bool, until: float) -> void
godot/scripts/steps_bank.gd:878 static func _shapes() -> Array
godot/scripts/steps_bank.gd:958 static func _mesh(v: PackedVector3Array, n: PackedVector3Array, ix: PackedInt32Array, uv := PackedVector2Array(), c := PackedColorArray()) -> ArrayMesh
godot/scripts/steps_bank.gd:977 func paint(worn: PackedByteArray, w: int, lo: Vector2, cell: float) -> Array
godot/scripts/steps_bank.gd:1019 func to_shader(m: ShaderMaterial) -> void
```

## godot/scripts/stock_live.gd
24.0 KB, 478 lines. O11 step 4 (28 Dec 2026): a town's stock has places. Every piece of stone, timber, clay, fibre, tiles, lime, flour, salt, salted fish, luxuries and grain lies as a crate in a store house ("store:<number>")
```
godot/scripts/stock_live.gd:19 static func cfg() -> Dictionary
godot/scripts/stock_live.gd:25 static func goods() -> Array
godot/scripts/stock_live.gd:31 static func has(good: String) -> bool
godot/scripts/stock_live.gd:37 static func own_spot(key: String, T: Dictionary)
godot/scripts/stock_live.gd:46 static func is_store(key: String) -> bool
godot/scripts/stock_live.gd:51 static func serves(good: String) -> int
godot/scripts/stock_live.gd:58 static func first(T: Dictionary) -> String
godot/scripts/stock_live.gd:63 static func first_for(T: Dictionary, good: String) -> String
godot/scripts/stock_live.gd:69 static func in_stores(T: Dictionary) -> Dictionary
godot/scripts/stock_live.gd:78 static func _stock_lists(T: Dictionary) -> Array
godot/scripts/stock_live.gd:90 static func outside(T: Dictionary) -> Dictionary
godot/scripts/stock_live.gd:107 static func queue(T: Dictionary) -> Dictionary
godot/scripts/stock_live.gd:117 static func on_stalls(T: Dictionary) -> Dictionary
godot/scripts/stock_live.gd:131 static func _ready_for(T: Dictionary) -> bool
godot/scripts/stock_live.gd:136 static func settle(T: Dictionary, book: Dictionary) -> void
godot/scripts/stock_live.gd:166 static func _out(T: Dictionary, good: String, n: int) -> int
godot/scripts/stock_live.gd:185 static func _sweep(T: Dictionary) -> bool
godot/scripts/stock_live.gd:207 static func follow(T: Dictionary, book: Dictionary, origin := Callable()) -> Dictionary
godot/scripts/stock_live.gd:244 static func _parts(T: Dictionary, book: Dictionary, n: int, origin: Callable) -> Dictionary
godot/scripts/stock_live.gd:266 static func moved(T: Dictionary) -> void
godot/scripts/stock_live.gd:273 static func sent(T: Dictionary, e: LiveDay.Way, items: Array) -> void
godot/scripts/stock_live.gd:283 static func arrived(T: Dictionary, ld: Dictionary) -> void
godot/scripts/stock_live.gd:313 static func made(T: Dictionary, L: Dictionary) -> int
godot/scripts/stock_live.gd:318 static func room_at(T: Dictionary, place: String, good: String) -> int
godot/scripts/stock_live.gd:326 static func _coming(T: Dictionary, to: String, good: String) -> int
godot/scripts/stock_live.gd:337 static func wanted(T: Dictionary, stall: String, good: String, fill: int) -> int
godot/scripts/stock_live.gd:342 static func spare(T: Dictionary, good: String, keep_back: int) -> int
godot/scripts/stock_live.gd:353 static func sold(D: LiveDay, stall: String, good: String) -> void
godot/scripts/stock_live.gd:364 static func plan(T: Dictionary, w: Dictionary, P: Dictionary, stock: Dictionary, at_of: Dictionary, at_key: Dictionary, stores: Array, stall_keys: Array, quay: Vector2, heap: Vector2, way: Callable, deliver: Callable, door: Callable, breathe := Callable()) -> void
godot/scripts/stock_live.gd:444 static func supply(T: Dictionary, P: Dictionary, stores: Array, key: String, spot: Vector2, good: String, n: int, why: String, way: Callable, cls := 0, own := [], keep_back := 0) -> void
godot/scripts/stock_live.gd:468 static func by_way(places: Array, at: Vector2, way: Callable, house := "", tries := 2) -> Array
```

## godot/scripts/stock_place.gd
2.9 KB, 65 lines. O11 step 2, "one door to the stock": every change of a town's stock goes through here, and nowhere else
```
godot/scripts/stock_place.gd:11 static func _held(of: Variant) -> Dictionary
godot/scripts/stock_place.gd:18 static func lying(of: Variant, good: String) -> int
godot/scripts/stock_place.gd:24 static func put(of: Variant, good: String, n: int, why: String, from: Variant = null) -> void
godot/scripts/stock_place.gd:37 static func take(of: Variant, good: String, n: int, why: String, by_origin := false) -> Dictionary
godot/scripts/stock_place.gd:48 static func set_aside(of: Variant, good: String, n: int, what_for: String) -> void
godot/scripts/stock_place.gd:53 static func give_back(of: Variant, good: String, n: int, what_for: String) -> void
godot/scripts/stock_place.gd:58 static func clear(of: Variant) -> void
godot/scripts/stock_place.gd:63 static func set_all(of: Variant, held: Dictionary) -> void
```

## godot/scripts/stone_run.gd
1.5 KB, 44 lines. The stone and quay run's switches in one place (data/stone_run.json): StoneRun.on("walls"). Rules and drawing both ask
```
godot/scripts/stone_run.gd:10 static func ready() -> void
godot/scripts/stone_run.gd:18 static func on(what: String) -> bool
godot/scripts/stone_run.gd:24 static func set_on(what: String, yes: bool) -> void
godot/scripts/stone_run.gd:30 static func buttons(row: Node, changed: Callable) -> void
```

## godot/scripts/stone_wall.gd
43.8 KB, 926 lines. PL1 (piazza look run, 20 Dec 2026): a wall built of separate stones. Drawing only: no rule reads it.
```
godot/scripts/stone_wall.gd:46 static func floor_material(lvl: int, kind := "", tread := false, town_stone := Color(0, 0, 0, 0), worn := true) -> ShaderMaterial
godot/scripts/stone_wall.gd:95 static func _live(m: ShaderMaterial, yes: bool) -> void
godot/scripts/stone_wall.gd:105 static func live_too(m: ShaderMaterial) -> void
godot/scripts/stone_wall.gd:111 static func trodden(stalls: Array, from: Array) -> PackedVector4Array
godot/scripts/stone_wall.gd:132 static func _slabs(F: Dictionary) -> Dictionary
godot/scripts/stone_wall.gd:137 static func set_calm(on: bool, mats: Dictionary) -> void
godot/scripts/stone_wall.gd:151 static func ready() -> void
godot/scripts/stone_wall.gd:166 static func w() -> Dictionary
godot/scripts/stone_wall.gd:177 static func _over(a: Dictionary, b: Dictionary) -> Dictionary
godot/scripts/stone_wall.gd:185 static func reset() -> void
godot/scripts/stone_wall.gd:193 static func roughness() -> float
godot/scripts/stone_wall.gd:201 static func mortar_material() -> ShaderMaterial
godot/scripts/stone_wall.gd:226 static func cap_material() -> ShaderMaterial
godot/scripts/stone_wall.gd:234 static func next_style() -> String
godot/scripts/stone_wall.gd:241 static func style_name() -> String
godot/scripts/stone_wall.gd:246 static func _hash3(a: int, b: int, c: int) -> float
godot/scripts/stone_wall.gd:253 static func meshes() -> Array
godot/scripts/stone_wall.gd:324 static func material() -> ShaderMaterial
godot/scripts/stone_wall.gd:340 static func tint(town_stone: Color) -> Color
godot/scripts/stone_wall.gd:346 static func backing() -> Color
godot/scripts/stone_wall.gd:355 func _init(seed_: int) -> void
godot/scripts/stone_wall.gd:364 func _put(rng: RandomNumberGenerator, at: Vector3, along: Vector3, up: Vector3, out: Vector3, size: Vector3, col: Color, neat: float) -> void
godot/scripts/stone_wall.gd:385 func loose(at: Vector3, size: float, tint_: Color, key: int) -> void
godot/scripts/stone_wall.gd:394 func _colour(rng: RandomNumberGenerator, tint_: Color, light := 1.0) -> Color
godot/scripts/stone_wall.gd:404 static func _at(line: PackedVector2Array, acc: PackedFloat32Array, s: float, from := 0) -> Array
godot/scripts/stone_wall.gd:417 func _row_at(k: int) -> Vector2
godot/scripts/stone_wall.gd:431 func _faces(line: PackedVector2Array, bot: PackedFloat32Array, top: PackedFloat32Array) -> Array
godot/scripts/stone_wall.gd:456 func wall(line: PackedVector2Array, bot: PackedFloat32Array, top: PackedFloat32Array, face: float, tint_: Color, with_cap := true, cap_depth := 0.0, skip_cap := Callable(), lean := 1.0) -> void
godot/scripts/stone_wall.gd:601 func caps(line: PackedVector2Array, top: PackedFloat32Array, face: float, tint_: Color, depth := 0.0, skip := Callable()) -> void
godot/scripts/stone_wall.gd:668 func _bed_stone(a: Vector2, b: Vector2, lo: float, hi: float, tt: float, nrm: Vector2, lean: float, s: float, l: float, tint_: Color) -> void
godot/scripts/stone_wall.gd:695 static func slope_drop(slope: float, l: float) -> float
godot/scripts/stone_wall.gd:702 func _bed_wall(F: Dictionary, acc: PackedFloat32Array, top_max: float, under: float, face: float, tint_: Color, lean: float) -> void
godot/scripts/stone_wall.gd:737 func _bed_cap(a: Vector2, b: Vector2, ya: float, yb: float, nrm: Vector2, dep: float, tint_: Color, s: float) -> void
godot/scripts/stone_wall.gd:763 func row(a: Vector2, b: Vector2, y_top: float, out: Vector2, tint_: Color, depth: float, height: float, lens: Array, uneven: Array, key: int, proud := 0.045) -> void
godot/scripts/stone_wall.gd:795 func step(a: Vector2, na: Vector2, b: Vector2, nb: Vector2, half: float, y: float, rise: float, tint_: Color, S: Dictionary, key: int, ragged := []) -> void
godot/scripts/stone_wall.gd:857 func commit(parent: Node3D, off := Vector3.ZERO, split := 0.0) -> void
```

## godot/scripts/store_facts.gd
15.2 KB, 333 lines. UI4 (28 Dec 2026): what a store house's card says (scripts/cards/store_card.gd draws it), and what can be picked for it on the map (DeliverView). Only asked for while the card is open.
```
godot/scripts/store_facts.gd:8 static func key_of(f, s: Dictionary) -> String
godot/scripts/store_facts.gd:12 static func name_of(s: Dictionary) -> String
godot/scripts/store_facts.gd:17 static func of(f, s: Dictionary) -> Dictionary
godot/scripts/store_facts.gd:76 static func _warn(f, D: Dictionary) -> Array
godot/scripts/store_facts.gd:92 static func good_name(g: String) -> String
godot/scripts/store_facts.gd:98 static func crew(f, s: Dictionary, T: Dictionary, b: Dictionary) -> Dictionary
godot/scripts/store_facts.gd:110 static func give(f, s: Dictionary, kind: String, by: int) -> bool
godot/scripts/store_facts.gd:125 static func makers(f, tid: int) -> Array
godot/scripts/store_facts.gd:148 static func takers(f, tid: int) -> Array
godot/scripts/store_facts.gd:171 static func flows(f, s: Dictionary, MK: Array, TK: Array) -> Dictionary
godot/scripts/store_facts.gd:218 static func _now(T: Dictionary, key: String, side: String, f) -> Array
godot/scripts/store_facts.gd:236 static func picks(b: Dictionary, side: String, nm: String) -> Dictionary
godot/scripts/store_facts.gd:246 static func pick(f, s: Dictionary, side: String, p: Dictionary, on: bool) -> void
godot/scripts/store_facts.gd:259 static func clear(f, s: Dictionary, side: String) -> void
godot/scripts/store_facts.gd:265 static func stop(f, s: Dictionary, p: Dictionary, on: bool) -> void
godot/scripts/store_facts.gd:272 static func options(f, s: Dictionary, side: String) -> Array
godot/scripts/store_facts.gd:302 static func spot(nm: String) -> Vector2
godot/scripts/store_facts.gd:308 static func place_at(f, tid: int, at: Vector2) -> Dictionary
godot/scripts/store_facts.gd:322 static func job(use: String) -> String
godot/scripts/store_facts.gd:327 static func kind_name(kind: String) -> String
godot/scripts/store_facts.gd:332 static func pic_of(name: String, or_: String) -> String
```

## godot/scripts/store_rules.gd
21.4 KB, 467 lines. SH1 (28 Dec 2026, Adam): what a store house takes in. Rules only, no drawing. Numbers: data/store_house.json.
```
godot/scripts/store_rules.gd:21 static func ready() -> void
godot/scripts/store_rules.gd:26 static func on() -> bool
godot/scripts/store_rules.gd:34 static func is_kind(kind: String) -> bool
godot/scripts/store_rules.gd:39 static func levels(kind: String) -> int
godot/scripts/store_rules.gd:43 static func space(kind: String, level: int) -> int
godot/scripts/store_rules.gd:52 static func outside(good: String) -> bool
godot/scripts/store_rules.gd:58 static func no_roof(kind: String) -> bool
godot/scripts/store_rules.gd:64 static func kind_takes(kind: String, good: String) -> bool
godot/scripts/store_rules.gd:69 static func yard_space(kind: String, area: float) -> int
godot/scripts/store_rules.gd:80 static func area_of(s: Dictionary) -> float
godot/scripts/store_rules.gd:85 static func inside_of(s: Dictionary) -> int
godot/scripts/store_rules.gd:89 static func yard_of(s: Dictionary) -> int
godot/scripts/store_rules.gd:93 static func space_of(s: Dictionary) -> int
godot/scripts/store_rules.gd:98 static func size_of(kind: String, area: float) -> String
godot/scripts/store_rules.gd:106 static func barred(S: Dictionary, good: String) -> bool
godot/scripts/store_rules.gd:111 static func inside_used(h: Dictionary) -> int
godot/scripts/store_rules.gd:120 static func _inside_now(D: LiveDay, store: String) -> int
godot/scripts/store_rules.gd:130 static func takes(good: String) -> int
godot/scripts/store_rules.gd:136 static func usual(good: String, most: int, back := 0) -> Array
godot/scripts/store_rules.gd:144 static func of(book: Dictionary, place: String) -> Dictionary
godot/scripts/store_rules.gd:148 static func range_of(book: Dictionary, place: String, good: String, most: int) -> Array
godot/scripts/store_rules.gd:152 static func allowed(book: Dictionary, place: String, good: String) -> bool
godot/scripts/store_rules.gd:157 static func set_range(book: Dictionary, place: String, good: String, end: int, n: int, most: int) -> Array
godot/scripts/store_rules.gd:171 static func clear_range(book: Dictionary, place: String, good: String) -> void
godot/scripts/store_rules.gd:176 static func allow(book: Dictionary, place: String, good: String, yes: bool) -> void
godot/scripts/store_rules.gd:186 static func gone(book: Dictionary, place: String) -> void
godot/scripts/store_rules.gd:190 static func _mine(book: Dictionary, place: String) -> Dictionary
godot/scripts/store_rules.gd:194 static func _clean(book: Dictionary, place: String) -> void
godot/scripts/store_rules.gd:204 static func places_for(kind: String, level: int) -> int
godot/scripts/store_rules.gd:211 static func next_cost(kind: String, level: int) -> Dictionary
godot/scripts/store_rules.gd:221 static func in_plan(book: Dictionary, place: String, kind: String, level: int, sv := {}) -> Dictionary
godot/scripts/store_rules.gd:232 static func tally(T: Dictionary, stores: Dictionary) -> Dictionary
godot/scripts/store_rules.gd:246 static func _count(h: Dictionary, b: Array) -> void
godot/scripts/store_rules.gd:253 static func choose(T: Dictionary, P: Dictionary, there: Dictionary, stores: Array, good: String, urgent := false) -> Array
godot/scripts/store_rules.gd:273 static func fits(S: Dictionary, rest: Dictionary, key: String, good: String, there: int, used: int, kept := Vector2i.ZERO, urgent := false, in_used := 0) -> int
godot/scripts/store_rules.gd:299 static func first_of(S: Dictionary, good: String) -> int
godot/scripts/store_rules.gd:304 static func _range(S: Dictionary, good: String) -> Array
godot/scripts/store_rules.gd:311 static func most_for(S: Dictionary, good: String) -> int
godot/scripts/store_rules.gd:316 static func comes(P: Dictionary, store: String, good: String) -> void
godot/scripts/store_rules.gd:322 static func _kept(S: Dictionary, h: Dictionary, good: String) -> Vector2i
godot/scripts/store_rules.gd:334 static func _kept_now(S: Dictionary, D: LiveDay, store: String, good: String) -> Vector2i
godot/scripts/store_rules.gd:349 static func _lows(S: Dictionary, before: String) -> Array
godot/scripts/store_rules.gd:362 static func has_rules(T: Dictionary, place: String) -> bool
godot/scripts/store_rules.gd:367 static func room(T: Dictionary, D: LiveDay, store: String, good: String, urgent := false) -> int
godot/scripts/store_rules.gd:385 static func room_left(T: Dictionary, D: LiveDay, store: String) -> int
godot/scripts/store_rules.gd:390 static func waits(T: Dictionary, D: LiveDay, store: String, good: String, place: String) -> void
godot/scripts/store_rules.gd:398 static func why_waits(T: Dictionary, D: LiveDay, e: LiveDay.Land, n: int, t: float) -> String
godot/scripts/store_rules.gd:413 static func room_at(T: Dictionary, store: String, good: String, urgent := true) -> int
godot/scripts/store_rules.gd:420 static func room_of(T: Dictionary, store: String, good: String, there: Dictionary, urgent := true) -> int
godot/scripts/store_rules.gd:425 static func sent(T: Dictionary, D: LiveDay, store: String, good: String) -> void
godot/scripts/store_rules.gd:432 static func part(T: Dictionary, D: LiveDay, place: String, store: String, good: String, stops: bool, t: float) -> bool
godot/scripts/store_rules.gd:448 static func door_full(T: Dictionary, D: LiveDay, e: LiveDay.Land) -> bool
godot/scripts/store_rules.gd:454 static func renumber(T: Dictionary, no: Callable) -> void
```

## godot/scripts/suggest.gd
7.0 KB, 204 lines. Live goods plan P1 (v1.220): plots suggested only when asked. Rules only, no drawing. Drawing a road
```
godot/scripts/suggest.gd:16 static func ready() -> void
godot/scripts/suggest.gd:23 static func asked() -> bool
godot/scripts/suggest.gd:28 static func reset() -> void
godot/scripts/suggest.gd:35 static func side_of(pts: PackedVector2Array, at: Vector2) -> float
godot/scripts/suggest.gd:43 static func _near(pts: PackedVector2Array, q: Vector2) -> Dictionary
godot/scripts/suggest.gd:56 static func piece(pts: PackedVector2Array, t0: float, t1: float) -> PackedVector2Array
godot/scripts/suggest.gd:77 static func dragged(pts: PackedVector2Array, from: Vector2, to: Vector2) -> Dictionary
godot/scripts/suggest.gd:89 static func clicked(pts: PackedVector2Array, at: Vector2, joins: Array) -> Dictionary
godot/scripts/suggest.gd:106 static func add(st: Dictionary, town: int) -> void
godot/scripts/suggest.gd:116 static func clear(town: int) -> int
godot/scripts/suggest.gd:128 static func covers(at: Vector2, town: int, own := PackedVector2Array()) -> bool
godot/scripts/suggest.gd:156 static func near_line(pts: PackedVector2Array) -> bool
godot/scripts/suggest.gd:169 static func to_save() -> Dictionary
godot/scripts/suggest.gd:180 static func from_save(d, towns: Array) -> void
godot/scripts/suggest.gd:198 static func why_none(watered_out: int, steep: int) -> String
```

## godot/scripts/suits.gd
8.8 KB, 192 lines. N14, N15 (28 Dec 2026): what suits a piece of ground in the town, and where things may stand on it. Rules only: nothing here draws, and nothing here knows the tool that
```
godot/scripts/suits.gd:12 static func ready() -> void
godot/scripts/suits.gd:20 static func round_about(f: PlotField, at: Vector2) -> Dictionary
godot/scripts/suits.gd:60 static func fits(speaks: Dictionary, T: Dictionary) -> float
godot/scripts/suits.gd:68 static func sorted(ids: Array, speaks_of: Callable, T: Dictionary) -> Array
godot/scripts/suits.gd:83 static func stand(floors: Array, walls: Array, keep: Array, wanted: Array, T: Dictionary, seed_: int) -> Array
godot/scripts/suits.gd:113 static func _place(floors: Array, walls: Array, taken: Array, W: Dictionary, big: Vector2, area: float, share: PackedFloat32Array, rng: RandomNumberGenerator) -> Dictionary
godot/scripts/suits.gd:167 static func box(at: Vector2, face: Vector2, big: Vector2, more := 0.0) -> PackedVector2Array
godot/scripts/suits.gd:173 static func meet(a: PackedVector2Array, b: PackedVector2Array) -> bool
godot/scripts/suits.gd:177 static func _within(a: PackedVector2Array, poly: PackedVector2Array) -> bool
godot/scripts/suits.gd:188 static func size_of(poly: PackedVector2Array) -> float
```

## godot/scripts/sun_reach.gd
12.1 KB, 237 lines. V4 (25 Dec 2026): how far the shadows of the sun and the moon reach, by how far the camera is up and how it looks down. Sums only, nothing is
```
godot/scripts/sun_reach.gd:9 static func ready() -> void
godot/scripts/sun_reach.gd:14 static func on() -> bool
godot/scripts/sun_reach.gd:21 static func seen(dist: float, down: float, fov: float, ground := 0.0) -> Vector2
godot/scripts/sun_reach.gd:39 static func stepped(want: float, now: float) -> float
godot/scripts/sun_reach.gd:48 static func close_plan() -> Dictionary
godot/scripts/sun_reach.gd:57 static func plan(dist: float, down: float, fov: float, ground := 0.0, was := {}) -> Dictionary
godot/scripts/sun_reach.gd:90 static func sort_part(part: MeshInstance3D) -> void
godot/scripts/sun_reach.gd:106 static func sheet(wall: Node3D, length: float, high: float) -> void
godot/scripts/sun_reach.gd:134 static func _stand_in(of: MeshInstance3D, shape: Mesh) -> void
godot/scripts/sun_reach.gd:150 static func twin(of: MeshInstance3D, keep := true) -> void
godot/scripts/sun_reach.gd:165 static func _plain(m: Material) -> bool
godot/scripts/sun_reach.gd:171 static func _one_piece(mesh: Mesh) -> ArrayMesh
godot/scripts/sun_reach.gd:194 static func box(of: MeshInstance3D, pointed: bool) -> void
godot/scripts/sun_reach.gd:208 static func prop(inst: Node) -> void
godot/scripts/sun_reach.gd:221 static func give(light: DirectionalLight3D, p: Dictionary, blur: float, lift: float) -> void
godot/scripts/sun_reach.gd:236 static func casters(p: Dictionary) -> int
```

## godot/scripts/tar_catch.gd
16.5 KB, 371 lines. T3-net (26 Dec 2026): what comes up with a tartana's net: the fish (in the bag, falling on the deck, jumping there, gone into the crates one by one), the water that
```
godot/scripts/tar_catch.gd:26 static func ready(file: Dictionary) -> void
godot/scripts/tar_catch.gd:58 static func forget() -> void
godot/scripts/tar_catch.gd:68 static func deck(x: float, z: float) -> float
godot/scripts/tar_catch.gd:74 static func _make_bag() -> ArrayMesh
godot/scripts/tar_catch.gd:101 static func shape(t: float, share: float, tuna: bool) -> Vector4
godot/scripts/tar_catch.gd:117 static func _make_fish(F: Dictionary) -> ArrayMesh
godot/scripts/tar_catch.gd:178 static func _mesh(v: PackedVector3Array, uv: PackedVector2Array, c0: PackedFloat32Array, c1: PackedFloat32Array, idx: PackedInt32Array, n: PackedVector3Array, uv2: PackedVector2Array, box: AABB) -> ArrayMesh
godot/scripts/tar_catch.gd:197 static func _make_drops(im: Image, file: Dictionary, last: int) -> ArrayMesh
godot/scripts/tar_catch.gd:244 static func _drop(at: Vector3, way: Vector3, t: float, size: float, low: float, v: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array, c0: PackedFloat32Array, c1: PackedFloat32Array, idx: PackedInt32Array) -> void
godot/scripts/tar_catch.gd:257 static func _make_rings(im: Image, file: Dictionary, last: int) -> void
godot/scripts/tar_catch.gd:285 func _init(boat: Node3D, add: Callable) -> void
godot/scripts/tar_catch.gd:311 func show(t: float, units: int, tuna: int, crates: float, work: bool) -> void
godot/scripts/tar_catch.gd:352 static func bag(t: float) -> Vector3
godot/scripts/tar_catch.gd:357 static func _bag(t: float, what: int) -> Vector3
godot/scripts/tar_catch.gd:365 func ride(w: Vector3) -> void
```

## godot/scripts/tar_net.gd
16.0 KB, 355 lines. T3-net (25 Dec 2026): the hours of a tartana's net. Rules only, nothing here draws. Everything that happens is a function of ONE clock, `at` (seconds of the
```
godot/scripts/tar_net.gd:43 static func ready() -> void
godot/scripts/tar_net.gd:49 static func on() -> bool
godot/scripts/tar_net.gd:54 func busy() -> bool
godot/scripts/tar_net.gd:59 func away() -> bool
godot/scripts/tar_net.gd:64 static func long(p: float, quiet: float) -> float
godot/scripts/tar_net.gd:69 static func plan(left: float) -> Array
godot/scripts/tar_net.gd:82 func remains() -> float
godot/scripts/tar_net.gd:91 func go(left: float, real: float, may := true) -> void
godot/scripts/tar_net.gd:134 func in_crates() -> float
godot/scripts/tar_net.gd:143 func now() -> float
godot/scripts/tar_net.gd:148 static func side_on(wind: Vector2) -> float
godot/scripts/tar_net.gd:155 func place(t: Transform3D, fishing: bool, left: float, gone: float, real: float, fast := 1.0, spot := Vector2.INF) -> Transform3D
godot/scripts/tar_net.gd:200 func _drawn(t: Transform3D) -> Transform3D
godot/scripts/tar_net.gd:209 func _come_round(p: Vector2, yaw: float, left: float, gone: float, fast: float, spot: Vector2) -> bool
godot/scripts/tar_net.gd:246 func _to_turn() -> float
godot/scripts/tar_net.gd:251 func _come(p: Vector2, yaw: float, left: float, fresh: bool) -> void
godot/scripts/tar_net.gd:273 func _work(left: float, real: float) -> void
godot/scripts/tar_net.gd:283 func behind() -> bool
godot/scripts/tar_net.gd:288 func stop() -> void
godot/scripts/tar_net.gd:300 func take_over(was: TarNet) -> void
godot/scripts/tar_net.gd:307 static func man(k: int, t: float) -> Array
godot/scripts/tar_net.gd:340 static func slid(k: int, t: float) -> float
godot/scripts/tar_net.gd:346 static func pole(k: int, t: float, R: Dictionary) -> Array
```

## godot/scripts/tar_show.gd
8.8 KB, 200 lines. T3-net (25 Dec 2026): draws what scripts/tar_net.gd says: the net and its corks (tar_net.gdshader), the two poles with their lines, and the two men at the port
```
godot/scripts/tar_show.gd:30 static func ready() -> void
godot/scripts/tar_show.gd:61 func _init(node: Node3D, who: Array) -> void
godot/scripts/tar_show.gd:90 func _add(m: MeshInstance3D) -> void
godot/scripts/tar_show.gd:96 static func _between(s: MeshInstance3D, a: Vector3, b: Vector3, r: float) -> void
godot/scripts/tar_show.gd:104 func rest(on: bool, after: bool) -> void
godot/scripts/tar_show.gd:113 func leave(helmsman: MeshInstance3D, hand: MeshInstance3D) -> void
godot/scripts/tar_show.gd:121 func _man(k: int, t: float, cut := 99.0) -> void
godot/scripts/tar_show.gd:149 func _gear(k: int, t: float) -> Array
godot/scripts/tar_show.gd:158 func show(t: float, cut := 99.0, was := 0.0) -> void
godot/scripts/tar_show.gd:190 func ride(sea: Sea) -> void
```

## godot/scripts/terrace_laying.gd
10.9 KB, 232 lines. N17 (27 Dec 2026): a terrace wall while the masons build it. Drawing only; how far they are is scripts/terrace_work.gd.
```
godot/scripts/terrace_laying.gd:23 func _init(field: PlotField, wall: Dictionary, walls: TerraceWalls) -> void
godot/scripts/terrace_laying.gd:45 func along(p: Vector2) -> float
godot/scripts/terrace_laying.gd:51 func _stones(walls: TerraceWalls, many: Dictionary, goes := false) -> void
godot/scripts/terrace_laying.gd:105 static func _mesh(i: int) -> ArrayMesh
godot/scripts/terrace_laying.gd:127 static func _shader() -> Shader
godot/scripts/terrace_laying.gd:145 func _stakes() -> void
godot/scripts/terrace_laying.gd:174 func _heap_and_mark() -> void
godot/scripts/terrace_laying.gd:204 func look() -> void
```

## godot/scripts/terrace_look.gd
23.1 KB, 454 lines. C1 (stone and quay run): what the farm terraces are drawn with: walls (D2: of single stones, pale and heavy), the shade at a wall's
```
godot/scripts/terrace_look.gd:19 static func ready() -> void
godot/scripts/terrace_look.gd:24 static func on() -> bool
godot/scripts/terrace_look.gd:30 static func wall_colour(isle: String) -> Color
godot/scripts/terrace_look.gd:36 static func wall_stone(isle: String) -> Color
godot/scripts/terrace_look.gd:49 static func _mesh(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, u: PackedVector2Array, u2: PackedVector2Array) -> ArrayMesh
godot/scripts/terrace_look.gd:63 static func set_for(high: float) -> int
godot/scripts/terrace_look.gd:72 static func walls() -> Array[ArrayMesh]
godot/scripts/terrace_look.gd:161 static func _empty() -> Dictionary
godot/scripts/terrace_look.gd:165 static func _wall_mesh(m: Dictionary, name: String) -> ArrayMesh
godot/scripts/terrace_look.gd:181 static func _row(rng: RandomNumberGenerator, x0: float, x1: float, length: Array) -> Array
godot/scripts/terrace_look.gd:195 static func _face(m: Dictionary, p: Array, way: Vector3, normals: Array, shade: Array, kind: float, number: float, far := false) -> void
godot/scripts/terrace_look.gd:221 static func _stone(m: Dictionary, rng: RandomNumberGenerator, p: Array, proud: float, kind: float) -> void
godot/scripts/terrace_look.gd:255 static func _slab(m: Dictionary, rng: RandomNumberGenerator, x0: float, x1: float) -> void
godot/scripts/terrace_look.gd:288 static func wall_material() -> ShaderMaterial
godot/scripts/terrace_look.gd:316 static func steps_material() -> ShaderMaterial
godot/scripts/terrace_look.gd:330 static func flat_face(m: ShaderMaterial) -> void
godot/scripts/terrace_look.gd:345 static func shade() -> ArrayMesh
godot/scripts/terrace_look.gd:367 static func shade_material() -> ShaderMaterial
godot/scripts/terrace_look.gd:382 static func vines() -> Array[ArrayMesh]
godot/scripts/terrace_look.gd:432 static func leaf_material() -> ShaderMaterial
godot/scripts/terrace_look.gd:444 static func ground_look(m: ShaderMaterial) -> void
```

## godot/scripts/terrace_plan.gd
14.6 KB, 402 lines. TH1 (29 Dec 2026, Adam: "you draw the length and then click on a couple of different height options to see what they would look like, and then when you're happy, click to
```
godot/scripts/terrace_plan.gd:22 func _init(tool: TerraceTool) -> void
godot/scripts/terrace_plan.gd:27 static func C() -> Dictionary
godot/scripts/terrace_plan.gd:31 func ui_key() -> String
godot/scripts/terrace_plan.gd:38 func open_new(draft: Terraces.Draft, plan: Dictionary, end: Vector2, S: Dictionary) -> void
godot/scripts/terrace_plan.gd:47 func pick(p: Vector2) -> void
godot/scripts/terrace_plan.gd:64 func _open() -> void
godot/scripts/terrace_plan.gd:75 func drop() -> void
godot/scripts/terrace_plan.gd:88 func back() -> void
godot/scripts/terrace_plan.gd:100 func choose(h: float) -> void
godot/scripts/terrace_plan.gd:110 func build() -> bool
godot/scripts/terrace_plan.gd:137 func _key() -> String
godot/scripts/terrace_plan.gd:142 func fresh() -> bool
godot/scripts/terrace_plan.gd:164 func look(h: float) -> Dictionary
godot/scripts/terrace_plan.gd:177 func _of_new(P: Dictionary, h: float, S := {}) -> Dictionary
godot/scripts/terrace_plan.gd:192 func _of_old(h: float) -> Dictionary
godot/scripts/terrace_plan.gd:217 func _no(what: String) -> String
godot/scripts/terrace_plan.gd:223 func words() -> String
godot/scripts/terrace_plan.gd:248 func short() -> bool
godot/scripts/terrace_plan.gd:254 func preview(mb: MeshBuilder) -> void
godot/scripts/terrace_plan.gd:279 func _mesh(L: Dictionary) -> MeshBuilder
godot/scripts/terrace_plan.gd:327 func _goes() -> Color
godot/scripts/terrace_plan.gd:333 func _sheet(mb: MeshBuilder, P: Dictionary, w: Dictionary, over: float, pale: Color, lift: float) -> void
godot/scripts/terrace_plan.gd:342 func _no_stones() -> void
godot/scripts/terrace_plan.gd:350 func _stones_key() -> String
godot/scripts/terrace_plan.gd:355 func next() -> void
godot/scripts/terrace_plan.gd:366 func _show_stones(L: Dictionary) -> void
godot/scripts/terrace_plan.gd:394 func spot() -> Vector2
```

## godot/scripts/terrace_plan_ui.gd
7.1 KB, 190 lines. TH1: the small buttons over a terrace wall that is a plan (scripts/terrace_plan.gd): drop it, its height (low, normal, high), build it, and under them what it costs and how much
```
godot/scripts/terrace_plan_ui.gd:20 func _init(of) -> void
godot/scripts/terrace_plan_ui.gd:25 func _ready() -> void
godot/scripts/terrace_plan_ui.gd:70 func _told() -> void
godot/scripts/terrace_plan_ui.gd:75 func _round(nm: String, icon: String, size_: float, col: Color, tip: String, action: Callable) -> Button
godot/scripts/terrace_plan_ui.gd:95 func _dress(b: Button, size_: float, col: Color, chosen: bool) -> void
godot/scripts/terrace_plan_ui.gd:111 func _process(_dt: float) -> void
godot/scripts/terrace_plan_ui.gd:120 func _place() -> void
godot/scripts/terrace_plan_ui.gd:140 func _fill(L: Dictionary) -> void
godot/scripts/terrace_plan_ui.gd:174 func _fact(icon: String, text: String, colour: String, tip: String) -> void
godot/scripts/terrace_plan_ui.gd:185 func _word(text: String, colour: Color) -> Label
```

## godot/scripts/terrace_tool.gd
46.3 KB, 1128 lines. K7 (26 Dec 2026): the Terraces tool, for plot_field.gd: what the player clicks, the preview and its words, paying, building, taking back and pulling
```
godot/scripts/terrace_tool.gd:31 func _init(field: PlotField) -> void
godot/scripts/terrace_tool.gd:37 static func T() -> Dictionary
godot/scripts/terrace_tool.gd:41 static func say(what: String) -> String
godot/scripts/terrace_tool.gd:45 static func on() -> bool
godot/scripts/terrace_tool.gd:49 static func metres(x: float) -> String
godot/scripts/terrace_tool.gd:53 func in_hand() -> bool
godot/scripts/terrace_tool.gd:57 func drawing() -> bool
godot/scripts/terrace_tool.gd:62 func ui_key() -> String
godot/scripts/terrace_tool.gd:69 func soil_at(kind: String, p: Vector2) -> int
godot/scripts/terrace_tool.gd:75 func soil_of(P: Dictionary, S := {}) -> Dictionary
godot/scripts/terrace_tool.gd:81 func soil_no(what: String, kind: String) -> String
godot/scripts/terrace_tool.gd:86 func choose(kind: String) -> void
godot/scripts/terrace_tool.gd:101 func reshape_now(yes: bool) -> void
godot/scripts/terrace_tool.gd:114 func lines() -> void
godot/scripts/terrace_tool.gd:120 func want() -> float
godot/scripts/terrace_tool.gd:124 func hint() -> String
godot/scripts/terrace_tool.gd:141 func _stands(p: Vector2) -> Callable
godot/scripts/terrace_tool.gd:152 func line_at(p: Vector2) -> Terraces.Draft
godot/scripts/terrace_tool.gd:171 func fits(p: Vector2) -> Array
godot/scripts/terrace_tool.gd:190 func _no_room(d: Terraces.Draft, on_it: Vector3) -> String
godot/scripts/terrace_tool.gd:198 func not_here(p: Vector2) -> String
godot/scripts/terrace_tool.gd:214 func flat_here(p: Vector2) -> bool
godot/scripts/terrace_tool.gd:220 func sow(p: Vector2) -> String
godot/scripts/terrace_tool.gd:235 func delete_field(p: Vector2) -> bool
godot/scripts/terrace_tool.gd:248 func click() -> void
godot/scripts/terrace_tool.gd:282 func finish() -> bool
godot/scripts/terrace_tool.gd:304 func undo() -> bool
godot/scripts/terrace_tool.gd:317 func again() -> bool
godot/scripts/terrace_tool.gd:335 func take_back() -> bool
godot/scripts/terrace_tool.gd:383 func _new_part_holds(b: Dictionary) -> String
godot/scripts/terrace_tool.gd:393 func drop() -> void
godot/scripts/terrace_tool.gd:406 func stands() -> void
godot/scripts/terrace_tool.gd:413 func held(yes: bool) -> void
godot/scripts/terrace_tool.gd:426 func _payer() -> String
godot/scripts/terrace_tool.gd:432 func check(P: Dictionary) -> String
godot/scripts/terrace_tool.gd:449 static func price(P: Dictionary) -> Dictionary
godot/scripts/terrace_tool.gd:454 func begun(P: Dictionary) -> bool
godot/scripts/terrace_tool.gd:459 func short(P: Dictionary) -> bool
godot/scripts/terrace_tool.gd:463 static func good_for(deep: float) -> String
godot/scripts/terrace_tool.gd:471 static func _span(D: Array) -> String
godot/scripts/terrace_tool.gd:477 func words(P: Dictionary) -> String
godot/scripts/terrace_tool.gd:504 func build(P: Dictionary) -> String
godot/scripts/terrace_tool.gd:521 func _stone_to(w: Dictionary, P: Dictionary) -> bool
godot/scripts/terrace_tool.gd:539 func _begun(w: Dictionary, told: String, lacks: bool) -> void
godot/scripts/terrace_tool.gd:552 func rebuild(old: Dictionary, P: Dictionary) -> String
godot/scripts/terrace_tool.gd:572 static func back_of(stone: int) -> int
godot/scripts/terrace_tool.gd:577 static func all_in(w: Dictionary) -> void
godot/scripts/terrace_tool.gd:586 func ground_new(parts: bool) -> void
godot/scripts/terrace_tool.gd:594 func go_on(quiet := false, ground := true) -> String
godot/scripts/terrace_tool.gd:635 func done_now() -> void
godot/scripts/terrace_tool.gd:643 static func back(w: Dictionary) -> int
godot/scripts/terrace_tool.gd:650 func holds(w: Dictionary, what := "holds") -> String
godot/scripts/terrace_tool.gd:662 func pull_down(w: Dictionary) -> bool
godot/scripts/terrace_tool.gd:683 func plant(w: Dictionary, kind: String) -> void
godot/scripts/terrace_tool.gd:701 func _changed(said_: String) -> void
godot/scripts/terrace_tool.gd:736 func measure() -> void
godot/scripts/terrace_tool.gd:777 func over_words(w: Dictionary) -> String
godot/scripts/terrace_tool.gd:789 func workers(w: Dictionary) -> int
godot/scripts/terrace_tool.gd:813 func waiting(w: Dictionary) -> int
godot/scripts/terrace_tool.gd:834 static func grow_words(_crop: String, g: Dictionary) -> String
godot/scripts/terrace_tool.gd:843 static func tip(kind: String) -> String
godot/scripts/terrace_tool.gd:850 func crop_words(w: Dictionary) -> String
godot/scripts/terrace_tool.gd:878 func card(w: Dictionary) -> Array
godot/scripts/terrace_tool.gd:892 func _works_card(w: Dictionary) -> Array
godot/scripts/terrace_tool.gd:906 func _say(t: String) -> void
godot/scripts/terrace_tool.gd:913 func _redraw() -> void
godot/scripts/terrace_tool.gd:920 static func _col(k: String) -> Color
godot/scripts/terrace_tool.gd:927 func preview(mb: MeshBuilder) -> void
godot/scripts/terrace_tool.gd:952 func _hint_again() -> void
godot/scripts/terrace_tool.gd:957 func _look(mb: MeshBuilder) -> void
godot/scripts/terrace_tool.gd:985 func _wall(mb: MeshBuilder) -> void
godot/scripts/terrace_tool.gd:1053 static func flat_of(P: Dictionary, w := {}, over := -1e9) -> Array
godot/scripts/terrace_tool.gd:1094 func mark(mb: MeshBuilder, w: Dictionary, col: Color) -> void
godot/scripts/terrace_tool.gd:1114 func _thick(p: Vector2, px: float) -> float
godot/scripts/terrace_tool.gd:1118 func _strip(mb: MeshBuilder, a: Vector2, b: Vector2, ya: float, yb: float, half: float, col: Color) -> void
godot/scripts/terrace_tool.gd:1124 func _post(mb: MeshBuilder, p: Vector2, E: float, col: Color, high_: float) -> void
```

## godot/scripts/terrace_view.gd
18.4 KB, 431 lines. no description
```
godot/scripts/terrace_view.gd:30 func know(i: int, G: Dictionary) -> PackedFloat32Array
godot/scripts/terrace_view.gd:40 static func lift_corners(now: PackedFloat32Array, h: PackedFloat32Array, n: int, grid: Dictionary, squares) -> void
godot/scripts/terrace_view.gd:52 func setup(cover_: GroundCover, field_: PlotField, gcfg: Dictionary) -> void
godot/scripts/terrace_view.gd:89 func rehide() -> void
godot/scripts/terrace_view.gd:95 func busy() -> bool
godot/scripts/terrace_view.gd:100 func _process(_dt: float) -> void
godot/scripts/terrace_view.gd:106 func _some_walls(_dt: float) -> void
godot/scripts/terrace_view.gd:146 func _grown() -> void
godot/scripts/terrace_view.gd:169 func _works() -> void
godot/scripts/terrace_view.gd:184 func _works_gone() -> void
godot/scripts/terrace_view.gd:192 func _exit_tree() -> void
godot/scripts/terrace_view.gd:202 func _wait() -> void
godot/scripts/terrace_view.gd:207 func _lay(W: TerraceWalls, w: Dictionary, keys: Dictionary) -> void
godot/scripts/terrace_view.gd:216 func all_now() -> void
godot/scripts/terrace_view.gd:229 func _one_step(until: int) -> void
godot/scripts/terrace_view.gd:244 func _begin() -> void
godot/scripts/terrace_view.gd:293 func _made() -> void
godot/scripts/terrace_view.gd:370 func show_lines(yes: bool) -> void
godot/scripts/terrace_view.gd:380 func _lines_make() -> void
godot/scripts/terrace_view.gd:390 func _lines_step() -> void
godot/scripts/terrace_view.gd:420 func lines_ready() -> bool
godot/scripts/terrace_view.gd:425 func _in_rock(p: Vector2, wide: float) -> bool
```

## godot/scripts/terrace_walls.gd
53.1 KB, 1151 lines. Dry-stone terrace walls built from kit pieces (v1.48, tools/kit/terrace.py). Drawing only: the
```
godot/scripts/terrace_walls.gd:40 func _steps_every() -> float
godot/scripts/terrace_walls.gd:47 func build(parts: PackedVector3Array, n: int, half: float) -> void
godot/scripts/terrace_walls.gd:98 func _vine_batch(key: String, m: Dictionary) -> Array
godot/scripts/terrace_walls.gd:130 func _batch(key: String, m: Dictionary, mine := false) -> Array
godot/scripts/terrace_walls.gd:186 func own_lay(w: Dictionary, keys: Dictionary) -> void
godot/scripts/terrace_walls.gd:223 func heads_of(w: Dictionary) -> Array
godot/scripts/terrace_walls.gd:234 func cut_moved(w: Dictionary) -> bool
godot/scripts/terrace_walls.gd:239 func _cuts(line: PackedVector2Array, acc: PackedFloat32Array) -> Array
godot/scripts/terrace_walls.gd:255 static func _ends_of(np: int, seg: float, cuts: Array) -> PackedFloat32Array
godot/scripts/terrace_walls.gd:270 func works_lay(w: Dictionary) -> Dictionary
godot/scripts/terrace_walls.gd:282 static func own_mark(w: Dictionary) -> int
godot/scripts/terrace_walls.gd:286 func own_drop(id: int, keys: Dictionary) -> void
godot/scripts/terrace_walls.gd:292 func own_no_stones(id: int, keys := {}) -> void
godot/scripts/terrace_walls.gd:301 func own_vines_up(id: int, keys: Dictionary) -> void
godot/scripts/terrace_walls.gd:315 func own_vines_grow(w: Dictionary, keys: Dictionary) -> void
godot/scripts/terrace_walls.gd:328 func _keys_of(id: int, keys: Dictionary) -> void
godot/scripts/terrace_walls.gd:334 func own_show(keys: Dictionary) -> void
godot/scripts/terrace_walls.gd:371 func _parts(p: Vector2) -> Vector3
godot/scripts/terrace_walls.gd:378 func _edge(p: Vector2) -> float
godot/scripts/terrace_walls.gd:385 func _lines_of(parts: PackedVector3Array, n: int, half: float) -> Array
godot/scripts/terrace_walls.gd:458 static func walled(parts: PackedVector3Array, n: int, half: float, at: Vector2) -> Dictionary
godot/scripts/terrace_walls.gd:479 func _corner(ix: int, iz: int, which: int, half: float) -> Vector2
godot/scripts/terrace_walls.gd:484 func _grad(p: Vector2) -> Vector2
godot/scripts/terrace_walls.gd:490 func _uphill(p: Vector2) -> Vector2
godot/scripts/terrace_walls.gd:495 func again() -> void
godot/scripts/terrace_walls.gd:510 func _add(many: Dictionary, node: String, cell: float, at: Vector2, xf: Transform3D, col := Color.WHITE, cus := Color(0, 0, 0, 0), feet := []) -> void
godot/scripts/terrace_walls.gd:522 func _lay(line: PackedVector2Array, plen: float, tst: float, wf: float, cell: float, rng: RandomNumberGenerator, many: Dictionary, runs: Array, caps: Array, step_len: float) -> void
godot/scripts/terrace_walls.gd:609 func _plants_along(line: PackedVector2Array, acc: PackedFloat32Array, np: int, seg: float, tst: float, wf: float, cell: float) -> void
godot/scripts/terrace_walls.gd:631 func _joint(p: Vector2, way: Vector2, tst: float, wf: float) -> Array
godot/scripts/terrace_walls.gd:646 func _wall_row(laid: Array, tst: float, wf: float, cell: float, many: Dictionary) -> void
godot/scripts/terrace_walls.gd:709 func _lower(j: Dictionary) -> Dictionary
godot/scripts/terrace_walls.gd:718 func _stretch(node: String, j0: Dictionary, j1: Dictionary, bow: float, col: Color, at: Vector2, free: float, cell: float, many: Dictionary) -> void
godot/scripts/terrace_walls.gd:740 func _curl(j: Dictionary, side: int, col: Color, cell: float, many: Dictionary, at: Vector2) -> void
godot/scripts/terrace_walls.gd:778 func _rocks(i: Dictionary, j: Dictionary, cell: float, many: Dictionary) -> void
godot/scripts/terrace_walls.gd:813 func _mark(e0: Array, e1: Array, stops0: bool, stops1: bool) -> void
godot/scripts/terrace_walls.gd:829 func _trim(laid: Array, ends: Array) -> void
godot/scripts/terrace_walls.gd:876 func _plants(a: Vector2, b: Vector2, tm: Vector2, dn: Vector2, slope: float, tst: float, wf: float, cell: float) -> void
godot/scripts/terrace_walls.gd:917 func _vines(a: Vector2, b: Vector2, tm: Vector2, dn: Vector2, slope: float, tst: float, wf: float, cell: float, rng: RandomNumberGenerator) -> void
godot/scripts/terrace_walls.gd:950 func rehide() -> void
godot/scripts/terrace_walls.gd:1014 func _left_of(xf: Transform3D, foot0: Vector2, foot1: Vector2, limit: float) -> Array
godot/scripts/terrace_walls.gd:1059 func _lane_top(p: Vector2) -> float
godot/scripts/terrace_walls.gd:1067 func _houses_by(p: Vector2) -> Array
godot/scripts/terrace_walls.gd:1082 func _covered(p: Vector2, limit: float, near: Array) -> bool
godot/scripts/terrace_walls.gd:1094 func _stands() -> Array
godot/scripts/terrace_walls.gd:1112 func _on_one(stands: Array, p: Vector2, which := 1) -> bool
godot/scripts/terrace_walls.gd:1121 func _stairs() -> void
```

## godot/scripts/terrace_work.gd
2.9 KB, 55 lines. N17 (27 Dec 2026, Adam: "Terraces are built stone by stone, and may be begun before the stone is there, as quays are"): how far a terrace wall that is
```
godot/scripts/terrace_work.gd:12 static func cfg() -> Dictionary
godot/scripts/terrace_work.gd:17 static func last_part(w: Dictionary, was: float) -> Dictionary
godot/scripts/terrace_work.gd:26 static func metres(w: Dictionary) -> float
godot/scripts/terrace_work.gd:31 static func front(w: Dictionary, share: float) -> float
godot/scripts/terrace_work.gd:36 static func now(w: Dictionary) -> Array
godot/scripts/terrace_work.gd:43 static func raised(w: Dictionary) -> float
godot/scripts/terrace_work.gd:54 static func done(w: Dictionary) -> bool
```

## godot/scripts/terraces.gd
92.4 KB, 2216 lines. K7 (26 Dec 2026): the terraces the player builds. Rules only: nothing here draws (scripts/terrace_view.gd does). Numbers: data/terraces.json.
```
godot/scripts/terraces.gd:44 static func ready() -> void
godot/scripts/terraces.gd:53 static func reset() -> void
godot/scripts/terraces.gd:76 static func ground(x: float, z: float) -> float
godot/scripts/terraces.gd:107 static func built_near(at: Vector2, r: float) -> bool
godot/scripts/terraces.gd:124 static func lift(h: float, E: float, w: float, top := NAN) -> float
godot/scripts/terraces.gd:133 static func lift_corner(y: float, bands: Array, c: int) -> float
godot/scripts/terraces.gd:143 static func foot_of(w: Dictionary) -> float
godot/scripts/terraces.gd:147 static func high_of(w: Dictionary) -> float
godot/scripts/terraces.gd:151 static func top_of(w: Dictionary) -> float
godot/scripts/terraces.gd:155 static func heights() -> Array
godot/scripts/terraces.gd:161 static func line_no(E: float) -> Variant
godot/scripts/terraces.gd:168 static func own_lines(i: int, p: Vector2) -> Array
godot/scripts/terraces.gd:184 static func _tri(h: PackedFloat32Array, k: int, n: int, u: float, v: float) -> float
godot/scripts/terraces.gd:195 static func full(q: Vector4, u: float, v: float) -> float
godot/scripts/terraces.gd:200 static func hill(i: int, p: Vector2) -> float
godot/scripts/terraces.gd:209 static func grad(i: int, p: Vector2) -> Vector2
godot/scripts/terraces.gd:215 static func spot(p: Vector2) -> Vector3
godot/scripts/terraces.gd:228 static func spot_in(h: PackedFloat32Array, k: int, n: int, u: float, v: float, bands) -> Vector3
godot/scripts/terraces.gd:244 static func steeper(y: float, b: Array, w: float) -> float
godot/scripts/terraces.gd:252 static func _side_at(h: PackedFloat32Array, n: int, e: int, E: float) -> Vector2
godot/scripts/terraces.gd:260 static func _crossed(h: PackedFloat32Array, n: int, tri: int, E: float) -> Array
godot/scripts/terraces.gd:271 static func _over(n: int, tri: int, e: int) -> int
godot/scripts/terraces.gd:284 static func snap(p: Vector2, K: Variant = -1) -> Dictionary
godot/scripts/terraces.gd:324 static func run(from: Dictionary, left: bool, most: float, seen = null) -> PackedVector2Array
godot/scripts/terraces.gd:367 static func lengths(line: PackedVector2Array) -> PackedFloat32Array
godot/scripts/terraces.gd:375 static func at_length(line: PackedVector2Array, acc: PackedFloat32Array, s: float) -> Vector2
godot/scripts/terraces.gd:381 static func piece(line: PackedVector2Array, acc: PackedFloat32Array, s0: float, s1: float) -> PackedVector2Array
godot/scripts/terraces.gd:391 static func near_on(line: PackedVector2Array, acc: PackedFloat32Array, p: Vector2) -> Vector2
godot/scripts/terraces.gd:419 func _init(at: Vector2, stop_ := Callable(), K: Variant = -1, whole := {}, seen = null, high_ := 0.0, but_ := 0, had_ := 0.0) -> void
godot/scripts/terraces.gd:449 func other(high_: float) -> Draft
godot/scripts/terraces.gd:453 func has_room(side: int, m: int) -> bool
godot/scripts/terraces.gd:458 func _free(side: int, m: int, most: int) -> int
godot/scripts/terraces.gd:465 func at() -> Vector2
godot/scripts/terraces.gd:469 func blocked(side: int, m: int) -> String
godot/scripts/terraces.gd:475 func _look(side: int, m: float) -> String
godot/scripts/terraces.gd:527 func _taken(p: Vector2, i: int, E: float, own := true) -> String
godot/scripts/terraces.gd:538 func _same(w: Dictionary) -> bool
godot/scripts/terraces.gd:549 func place(p: Vector2) -> Vector3
godot/scripts/terraces.gd:555 func along_it(s: float) -> Vector2
godot/scripts/terraces.gd:559 func _point(side: int, s: float) -> Vector2
godot/scripts/terraces.gd:567 func to(p: Vector2) -> Dictionary
godot/scripts/terraces.gd:575 func along(side: int, s: float) -> Dictionary
godot/scripts/terraces.gd:626 static func wall_from(p: Vector2, way: Vector2, far: float) -> float
godot/scripts/terraces.gd:647 static func wall_between(a: Vector2, b: Vector2) -> bool
godot/scripts/terraces.gd:652 static func step_at(line: PackedVector2Array, i: int, x: Vector2) -> float
godot/scripts/terraces.gd:659 static func _box_of(w: Dictionary) -> Rect2
godot/scripts/terraces.gd:672 static func standing_lines() -> Array
godot/scripts/terraces.gd:694 static func at_height(w: Dictionary, high: float, stop := Callable()) -> Dictionary
godot/scripts/terraces.gd:727 static func land_stop(i: int, p: Vector2) -> String
godot/scripts/terraces.gd:763 static func map_ready() -> void
godot/scripts/terraces.gd:771 static func may_map(lines := []) -> Dictionary
godot/scripts/terraces.gd:822 static func may_lines(i: int, every_height := true) -> Array
godot/scripts/terraces.gd:889 static func _sure(D: Draft, free: PackedByteArray, back: int, need: int, ring: bool) -> void
godot/scripts/terraces.gd:901 static func _long_only(free: PackedByteArray, need: int, ring: bool) -> void
godot/scripts/terraces.gd:916 static func rock_of(i: int) -> PackedByteArray
godot/scripts/terraces.gd:924 static func on_rock(p: Vector2) -> bool
godot/scripts/terraces.gd:939 static func _areas(i: int) -> Array
godot/scripts/terraces.gd:957 static func town_stop(f: PlotField, mid: Vector2, far: float) -> Callable
godot/scripts/terraces.gd:981 static func word(what: String) -> String
godot/scripts/terraces.gd:988 static func wall(id: int) -> Dictionary
godot/scripts/terraces.gd:996 static func walls_at(p: Vector2) -> Array
godot/scripts/terraces.gd:1006 static func planted_at(p: Vector2) -> bool
godot/scripts/terraces.gd:1020 static func wall_at(p: Vector2) -> Dictionary
godot/scripts/terraces.gd:1030 static func stone_for(metres: float, high := 0.0) -> int
godot/scripts/terraces.gd:1035 static func new_metres(plan: Dictionary) -> float
godot/scripts/terraces.gd:1045 static func add(plan: Dictionary, more := {}) -> Dictionary
godot/scripts/terraces.gd:1076 static func under_way(w: Dictionary) -> bool
godot/scripts/terraces.gd:1081 static func begin(plan: Dictionary, more: Dictionary) -> Dictionary
godot/scripts/terraces.gd:1116 static func begin_again(old: Dictionary, plan: Dictionary, more: Dictionary) -> Dictionary
godot/scripts/terraces.gd:1129 static func new_of(w: Dictionary) -> Dictionary
godot/scripts/terraces.gd:1134 static func old_of(w: Dictionary) -> Dictionary
godot/scripts/terraces.gd:1139 static func finish(w: Dictionary) -> Dictionary
godot/scripts/terraces.gd:1158 static func grow(w: Dictionary, share: float) -> void
godot/scripts/terraces.gd:1185 static func _squares_of(w: Dictionary) -> Array
godot/scripts/terraces.gd:1198 static func as_finished(w: Dictionary, what: Callable, begun := false) -> void
godot/scripts/terraces.gd:1217 static func as_if(plan: Dictionary, old: Dictionary, what: Callable) -> void
godot/scripts/terraces.gd:1254 static func works_ground(w: Dictionary) -> Array
godot/scripts/terraces.gd:1282 static func on_works(p: Vector2, full_ := 0.05) -> bool
godot/scripts/terraces.gd:1295 static func joined_crop(with: Array, chosen: String) -> String
godot/scripts/terraces.gd:1302 static func remove(id: int) -> void
godot/scripts/terraces.gd:1309 static func put_back(w: Dictionary, were: Array) -> void
godot/scripts/terraces.gd:1316 static func joins(plan: Dictionary) -> Array
godot/scripts/terraces.gd:1321 static func shape(plan: Dictionary) -> Dictionary
godot/scripts/terraces.gd:1328 static func set_crop(id: int, crop: String) -> void
godot/scripts/terraces.gd:1332 static func set_built(id: int, share: float) -> void
godot/scripts/terraces.gd:1336 static func _again(id: int, what: String, to: Variant) -> void
godot/scripts/terraces.gd:1358 static func _joined(plan: Dictionary) -> Dictionary
godot/scripts/terraces.gd:1378 static func _union(plan: Dictionary, a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array
godot/scripts/terraces.gd:1403 static func _snap_on(plan: Dictionary, p: Vector2) -> Dictionary
godot/scripts/terraces.gd:1408 static func _chain(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array
godot/scripts/terraces.gd:1419 static func of_isle(i: int) -> Dictionary
godot/scripts/terraces.gd:1423 static func _put(w: Dictionary, at := -1) -> void
godot/scripts/terraces.gd:1436 static func _take(w: Dictionary) -> void
godot/scripts/terraces.gd:1444 static func _note(w: Dictionary, there: bool) -> void
godot/scripts/terraces.gd:1475 static func _fill(k: int, isle: int, ids: Array) -> void
godot/scripts/terraces.gd:1499 static func _weigh(w: Dictionary) -> void
godot/scripts/terraces.gd:1592 static func _grown(w: Dictionary) -> void
godot/scripts/terraces.gd:1616 static func _old_near(s: Dictionary, n: int, q: int) -> bool
godot/scripts/terraces.gd:1628 static func _even(ws: Dictionary, n: int) -> void
godot/scripts/terraces.gd:1647 static func deep_of(w: Dictionary) -> Array
godot/scripts/terraces.gd:1666 static func area(w: Dictionary) -> float
godot/scripts/terraces.gd:1678 static func holds(w: Dictionary, stop: Callable) -> String
godot/scripts/terraces.gd:1693 static func crop_of(kind: String) -> Dictionary
godot/scripts/terraces.gd:1699 static func is_crop(kind: String) -> bool
godot/scripts/terraces.gd:1706 static func grounds(kind := "") -> Array
godot/scripts/terraces.gd:1722 static func workable(w: Dictionary) -> bool
godot/scripts/terraces.gd:1727 static func lack(w: Dictionary) -> String
godot/scripts/terraces.gd:1737 static func lacks(at: Vector2, idle := idle_walls()) -> Dictionary
godot/scripts/terraces.gd:1749 static func best_crop(w: Dictionary) -> String
godot/scripts/terraces.gd:1763 static func best_words(w: Dictionary, away := false) -> String
godot/scripts/terraces.gd:1769 static func idle_walls() -> Array
godot/scripts/terraces.gd:1781 static func trees_left(w: Dictionary) -> bool
godot/scripts/terraces.gd:1790 static func free_area(w: Dictionary) -> float
godot/scripts/terraces.gd:1805 static func sown_area(w: Dictionary) -> float
godot/scripts/terraces.gd:1810 static func stands(t: Dictionary) -> bool
godot/scripts/terraces.gd:1817 static func measure(w: Dictionary, stop: Callable) -> bool
godot/scripts/terraces.gd:1850 static func fields(w: Dictionary) -> Array
godot/scripts/terraces.gd:1855 static func _fields(w: Dictionary) -> Array
godot/scripts/terraces.gd:1885 static func grows_at(w: Dictionary, p: Vector2) -> bool
godot/scripts/terraces.gd:1890 static func _gone_at(w: Dictionary, p: Vector2) -> bool
godot/scripts/terraces.gd:1901 static func _across(w: Dictionary, p: Vector2) -> PackedVector2Array
godot/scripts/terraces.gd:1915 static func _full_here(w: Dictionary, p: Vector2, finished := false) -> float
godot/scripts/terraces.gd:1928 static func rows(w: Dictionary) -> Array
godot/scripts/terraces.gd:2014 static func keep_of(w: Dictionary) -> Array
godot/scripts/terraces.gd:2018 static func _kept_tree(w: Dictionary, C: Dictionary, out: Array, line: PackedVector2Array, acc: PackedFloat32Array, t: Dictionary) -> void
godot/scripts/terraces.gd:2032 static func _beside(w: Dictionary, at: Vector2, up: Vector2, full_: float) -> Variant
godot/scripts/terraces.gd:2041 static func _tree(w: Dictionary, C: Dictionary, out: Array, line: PackedVector2Array, acc: PackedFloat32Array, s: float, d: float, who: Array, missing: float, least: float, full_ := 0.85) -> void
godot/scripts/terraces.gd:2067 static func year() -> int
godot/scripts/terraces.gd:2072 static func bears_of(crop: String) -> Array
godot/scripts/terraces.gd:2077 static func grows_for(crop: String) -> int
godot/scripts/terraces.gd:2082 static func since_at(w: Dictionary, p := Vector2(NAN, NAN)) -> int
godot/scripts/terraces.gd:2092 static func near_on_wall(w: Dictionary, p: Vector2) -> Vector2
godot/scripts/terraces.gd:2099 static func growth(crop: String, since: int) -> Dictionary
godot/scripts/terraces.gd:2117 static func age_at(crop: String, g: Dictionary) -> int
godot/scripts/terraces.gd:2126 static func size_at(w: Dictionary, p: Vector2) -> float
godot/scripts/terraces.gd:2131 static func young(w: Dictionary) -> bool
godot/scripts/terraces.gd:2139 static func look_of(w: Dictionary) -> int
godot/scripts/terraces.gd:2144 static func growing(w: Dictionary) -> Dictionary
godot/scripts/terraces.gd:2158 static func growing_near(at: Vector2, all := growing_all()) -> Dictionary
godot/scripts/terraces.gd:2172 static func growing_all() -> Array
godot/scripts/terraces.gd:2184 static func mark() -> int
godot/scripts/terraces.gd:2188 static func to_save() -> Dictionary
godot/scripts/terraces.gd:2203 static func from_save(d) -> void
```

## godot/scripts/toss_show.gd
24.6 KB, 556 lines. T5 (29 Dec 2026): draws the man of a fishing gozzo who tosses his rope on to a bollard as he comes home to a quay, the coil, the rope, the loop that flies and the loop round the
```
godot/scripts/toss_show.gd:30 static func ready() -> void
godot/scripts/toss_show.gd:40 static func bones() -> bool
godot/scripts/toss_show.gd:46 static func row_at(times: PackedFloat32Array, c_: float) -> float
godot/scripts/toss_show.gd:52 static func way(bent_: bool) -> Dictionary
godot/scripts/toss_show.gd:72 static func make(boat_: Node3D, sp: Dictionary, at: Vector2, deck: float, look: Material) -> TossShow
godot/scripts/toss_show.gd:99 static func _strip(to: Node3D, name: String, look: Material) -> MeshInstance3D
godot/scripts/toss_show.gd:110 func at_rest(home: Transform3D) -> ArrayMesh
godot/scripts/toss_show.gd:120 func when(S: Dictionary, ph: float, day_s: float, course: PackedVector2Array, fast: float, held := 0.0) -> float
godot/scripts/toss_show.gd:139 func busy() -> bool
godot/scripts/toss_show.gd:144 func tell(moored: bool) -> void
godot/scripts/toss_show.gd:165 func show(t: Transform3D, eye: Vector3) -> void
godot/scripts/toss_show.gd:172 func _work(t: Transform3D, eye: Vector3) -> void
godot/scripts/toss_show.gd:201 static func _middle(m: Array) -> Vector2
godot/scripts/toss_show.gd:209 static func _aim(c_: float, mid: Vector2, to: Vector3) -> float
godot/scripts/toss_show.gd:216 static func hands(c_: float, to: Vector3) -> Array
godot/scripts/toss_show.gd:237 static func _let_go(c_: float, h: int, holds: float) -> float
godot/scripts/toss_show.gd:247 func _holder() -> Node3D
godot/scripts/toss_show.gd:251 func _has_rope() -> bool
godot/scripts/toss_show.gd:255 func _coil_at() -> Vector3
godot/scripts/toss_show.gd:259 func _post_at() -> Vector3
godot/scripts/toss_show.gd:263 func _lead_at() -> Vector3
godot/scripts/toss_show.gd:268 func _past(bow: Vector3, lead: Vector3) -> Vector3
godot/scripts/toss_show.gd:272 func _has_stem() -> bool
godot/scripts/toss_show.gd:277 func _slant() -> float
godot/scripts/toss_show.gd:282 func _held(c_: float) -> float
godot/scripts/toss_show.gd:287 func _taken(c_: float) -> float
godot/scripts/toss_show.gd:292 func _holds(_c: float) -> float
godot/scripts/toss_show.gd:297 func _lies_down(_a: Vector3, rear: Vector3, front: Vector3, _tie: float) -> Array
godot/scripts/toss_show.gd:304 static func ring(mid: Vector3, to: Vector3, up: Vector3, along: float, across: float, turns: float, w: float, rise := 0.0) -> Array
godot/scripts/toss_show.gd:318 func _lying(turns: float, whole: bool) -> Array
godot/scripts/toss_show.gd:329 func _inner(of: PackedVector3Array) -> Array
godot/scripts/toss_show.gd:343 func strands(c_: float, to_boat: Transform3D, fine: bool) -> Array
godot/scripts/toss_show.gd:408 static func _hangs(axis: Vector3) -> Basis
godot/scripts/toss_show.gd:415 static func _swung(c_: float, low: Vector3) -> Array
godot/scripts/toss_show.gd:426 func _line(c_: float, a: Vector3, knot: Vector3, H: Array, low: Vector3, far_: float, u: float) -> Array
godot/scripts/toss_show.gd:502 static func _natural(a: Vector3, b: Vector3, h: Vector3) -> Vector3
godot/scripts/toss_show.gd:507 static func _draw(mesh: ArrayMesh, S: Array, tied: Vector3, world: Vector3) -> void
```

## godot/scripts/town_bar.gd
10.1 KB, 255 lines. Plan T1 (v1.201): the numbers on the top bar, worked out from plain facts. Rules only: no drawing, no
```
godot/scripts/town_bar.gd:9 static func ready() -> void
godot/scripts/town_bar.gd:16 static func free_families(jobless: int, boatwrights: int, crews: int) -> int
godot/scripts/town_bar.gd:21 static func free_of(total: int, busy: int) -> Array
godot/scripts/town_bar.gd:26 static func boats(order: Array, owned: Dictionary, used: Dictionary) -> Array
godot/scripts/town_bar.gd:37 static func materials(goods: Array, stock: Dictionary, promised: Dictionary) -> Dictionary
godot/scripts/town_bar.gd:47 static func promised(lists: Array) -> Dictionary
godot/scripts/town_bar.gd:57 static func stuck(entries: Array) -> Array
godot/scripts/town_bar.gd:77 static func signed(n: int) -> String
godot/scripts/town_bar.gd:82 static func short(n: int) -> String
godot/scripts/town_bar.gd:95 static func food_lines(fams: Array, groups: Array, foods: Array, seen: Dictionary, home := [0, 0, 0]) -> Array
godot/scripts/town_bar.gd:130 static func needed_line(wanted: int, feeds: int) -> Dictionary
godot/scripts/town_bar.gd:137 static func sums(by: Dictionary, town := -1) -> Array
godot/scripts/town_bar.gd:161 static func lines(id: String, F: Dictionary, of: String, town_name := "") -> Array
```

## godot/scripts/town_book.gd
34.5 KB, 826 lines. BOOK1 (29 Dec 2026, Adam: "build the third into the game"): the town's book, which writes itself. Rules only: no drawing, and nothing here changes the game.
```
godot/scripts/town_book.gd:28 static func ready() -> void
godot/scripts/town_book.gd:33 static func on() -> bool
godot/scripts/town_book.gd:38 static func reset() -> void
godot/scripts/town_book.gd:46 static func to_save() -> Dictionary
godot/scripts/town_book.gd:51 static func from_save(d, ids: Array) -> void
godot/scripts/town_book.gd:63 static func drop(tid: int) -> void
godot/scripts/town_book.gd:72 static func emptied(tid: int, id: String, how: String) -> void
godot/scripts/town_book.gd:90 static func renamed(moved: Dictionary) -> void
godot/scripts/town_book.gd:103 static func note_first(tid: int, n: int, homes: Dictionary) -> void
godot/scripts/town_book.gd:120 static func _blank() -> Dictionary
godot/scripts/town_book.gd:128 static func _seasons() -> Array
godot/scripts/town_book.gd:133 static func per_season() -> int
godot/scripts/town_book.gd:138 static func per_year() -> int
godot/scripts/town_book.gd:143 static func date(d: int) -> Dictionary
godot/scripts/town_book.gd:148 static func nth(n: int) -> String
godot/scripts/town_book.gd:156 static func date_words(d: int, with_year := true) -> String
godot/scripts/town_book.gd:164 static func num(n: int) -> String
godot/scripts/town_book.gd:169 static func weeks(n: int) -> String
godot/scripts/town_book.gd:174 static func long(n: int) -> String
godot/scripts/town_book.gd:182 static func big(t: String) -> String
godot/scripts/town_book.gd:189 static func look(tid: int, F: Dictionary) -> Array
godot/scripts/town_book.gd:229 static func begin_late(tid: int, F: Dictionary) -> Array
godot/scripts/town_book.gd:269 static func _firsts_of(kind: String) -> Array
godot/scripts/town_book.gd:279 static func _n(kind: String, V := {}, at = null, and_ := [], what := "", line := "") -> Dictionary
godot/scripts/town_book.gd:285 static func _beginning(B: Dictionary, F: Dictionary, new: bool, news: Array) -> void
godot/scripts/town_book.gd:299 static func _people(B: Dictionary, F: Dictionary, t: int, news: Array) -> void
godot/scripts/town_book.gd:357 static func _first(B: Dictionary, F: Dictionary, t: int, news: Array) -> void
godot/scripts/town_book.gd:398 static func _houses(B: Dictionary, F: Dictionary, news: Array) -> void
godot/scripts/town_book.gd:446 static func _near_new(B: Dictionary, F: Dictionary, h) -> bool
godot/scripts/town_book.gd:456 static func _key(s: Dictionary) -> String
godot/scripts/town_book.gd:460 static func _built(B: Dictionary, F: Dictionary, t: int, news: Array) -> void
godot/scripts/town_book.gd:504 static func _building(kind: String) -> String
godot/scripts/town_book.gd:508 static func _goods(B: Dictionary, F: Dictionary, t: int, news: Array) -> void
godot/scripts/town_book.gd:552 static func _chest(B: Dictionary, F: Dictionary, t: int, news: Array) -> void
godot/scripts/town_book.gd:569 static func _away(B: Dictionary, F: Dictionary, news: Array) -> void
godot/scripts/town_book.gd:580 static func _feast(B: Dictionary, F: Dictionary, t: int, news: Array) -> void
godot/scripts/town_book.gd:588 static func _tuna(B: Dictionary, F: Dictionary, t: int, news: Array) -> void
godot/scripts/town_book.gd:596 static func _finds(B: Dictionary, F: Dictionary, news: Array) -> void
godot/scripts/town_book.gd:604 static func _seasons_end(B: Dictionary, F: Dictionary, t: int, news: Array) -> void
godot/scripts/town_book.gd:641 static func _know(B: Dictionary, F: Dictionary, t: int) -> void
godot/scripts/town_book.gd:659 static func _rank(kind: String) -> int
godot/scripts/town_book.gd:665 static func _wording(B: Dictionary, N: Dictionary, t: int) -> String
godot/scripts/town_book.gd:682 static func _list(L: Array) -> String
godot/scripts/town_book.gd:689 static func _put_by(B: Dictionary, N: Dictionary, t: int) -> void
godot/scripts/town_book.gd:698 static func _missed(B: Dictionary, F: Dictionary) -> String
godot/scripts/town_book.gd:725 static func _write(B: Dictionary, t: int, news: Array, F := {}) -> Array
godot/scripts/town_book.gd:781 static func _place(R: Array, kind: String) -> int
godot/scripts/town_book.gd:788 static func entries(tid: int) -> Array
godot/scripts/town_book.gd:793 static func fresh(tid: int) -> bool
godot/scripts/town_book.gd:797 static func read(tid: int) -> void
godot/scripts/town_book.gd:803 static func year_of(e: Dictionary) -> int
godot/scripts/town_book.gd:808 static func years(tid: int) -> Array
godot/scripts/town_book.gd:818 static func text(tid: int) -> String
```

## godot/scripts/town_book_facts.gd
11.1 KB, 258 lines. BOOK1 (29 Dec 2026): what the town's book is told: once a week (rent day), after the records of the week are written, how each town stands (TownBook.look has
```
godot/scripts/town_book_facts.gd:10 static func day(f) -> void
godot/scripts/town_book_facts.gd:27 static func arriving(coming: Dictionary) -> void
godot/scripts/town_book_facts.gd:42 static func begin_late(f) -> void
godot/scripts/town_book_facts.gd:57 static func evening(tid: int, T: Dictionary) -> void
godot/scripts/town_book_facts.gd:76 static func _gone() -> void
godot/scripts/town_book_facts.gd:83 static func _all(f) -> Dictionary
godot/scripts/town_book_facts.gd:118 static func of(f, tid: int, all: Dictionary, ev: Dictionary) -> Dictionary
godot/scripts/town_book_facts.gd:169 static func _want(f, tid: int, g: String, G: Dictionary) -> Dictionary
godot/scripts/town_book_facts.gd:188 static func _most(d: Dictionary) -> String
godot/scripts/town_book_facts.gd:197 static func _year(f, tid: int) -> Dictionary
godot/scripts/town_book_facts.gd:213 static func best_good(list: Array, t: int) -> String
godot/scripts/town_book_facts.gd:241 static func still(f, e: Dictionary) -> bool
```

## godot/scripts/town_book_view.gd
20.8 KB, 579 lines. BOOK1 (29 Dec 2026): the page of the town's book, and its small button beside the date. Only drawing and clicks: what is written is decided in town_book.gd.
```
godot/scripts/town_book_view.gd:37 static func P() -> Dictionary
godot/scripts/town_book_view.gd:42 static func ink(strong := 1.0) -> Color
godot/scripts/town_book_view.gd:48 func _font(which: String) -> Font
godot/scripts/town_book_view.gd:59 func setup(game_ui) -> void
godot/scripts/town_book_view.gd:78 func make_button(parent: Control) -> void
godot/scripts/town_book_view.gd:92 func _draw_book() -> void
godot/scripts/town_book_view.gd:112 func _new() -> bool
godot/scripts/town_book_view.gd:117 func _ids() -> Array
godot/scripts/town_book_view.gd:121 func _look() -> void
godot/scripts/town_book_view.gd:143 func open() -> void
godot/scripts/town_book_view.gd:152 func page() -> Control
godot/scripts/town_book_view.gd:156 func close() -> void
godot/scripts/town_book_view.gd:162 func forget() -> void
godot/scripts/town_book_view.gd:169 func _input(e: InputEvent) -> void
godot/scripts/town_book_view.gd:177 func _label(parent: Node, font: String, size: int, strong := 1.0) -> Label
godot/scripts/town_book_view.gd:187 func _flat(parent: Node, text: String, font: String, size: int, action: Callable) -> Button
godot/scripts/town_book_view.gd:203 func _wash(much: float) -> StyleBoxFlat
godot/scripts/town_book_view.gd:214 func _build() -> void
godot/scripts/town_book_view.gd:332 func _place() -> void
godot/scripts/town_book_view.gd:340 func _draw_rule(c: Control) -> void
godot/scripts/town_book_view.gd:349 func _leaf(by: int) -> void
godot/scripts/town_book_view.gd:356 func show_year(tid: int, y: int) -> void
godot/scripts/town_book_view.gd:398 static func _year_words(y: int) -> String
godot/scripts/town_book_view.gd:402 func _foot(b: Button, y: int, words: String) -> void
godot/scripts/town_book_view.gd:408 func _town_button(t: int) -> void
godot/scripts/town_book_view.gd:423 func _entry(e: Dictionary, dated: bool) -> void
godot/scripts/town_book_view.gd:476 func _picture(v: VBoxContainer, id: String) -> void
godot/scripts/town_book_view.gd:498 func _redraw_art() -> void
godot/scripts/town_book_view.gd:504 func _drawn(e: Dictionary) -> void
godot/scripts/town_book_view.gd:513 static func to_print(tid: int) -> Dictionary
godot/scripts/town_book_view.gd:529 func _write_book() -> void
godot/scripts/town_book_view.gd:543 func _written() -> void
godot/scripts/town_book_view.gd:557 func _say(t: String, tip: String) -> void
godot/scripts/town_book_view.gd:563 func _show_folder() -> void
godot/scripts/town_book_view.gd:568 func _break_off() -> void
godot/scripts/town_book_view.gd:578 func _exit_tree() -> void
```

## godot/scripts/town_marks.gd
4.3 KB, 125 lines. V3 (25 Dec 2026): a mark for each town that says what it is drawn from, so that only the town where something changed is drawn again.
```
godot/scripts/town_marks.gd:17 func _init(field: PlotField) -> void
godot/scripts/town_marks.gd:21 func _isle(k: int) -> Dictionary
godot/scripts/town_marks.gd:28 func gather(geo: PackedStringArray, life: PackedStringArray, places: Array) -> void
godot/scripts/town_marks.gd:80 func same(step: String, isle: int, key: int) -> bool
godot/scripts/town_marks.gd:88 func done(step: String, isle: int, key: int) -> void
godot/scripts/town_marks.gd:94 func forget(step := "") -> void
godot/scripts/town_marks.gd:105 static func hang(parent: Node3D, isle: int, piece: Node3D) -> void
godot/scripts/town_marks.gd:117 func sweep(step: String, parent: Node3D) -> void
```

## godot/scripts/town_window.gd
4.9 KB, 138 lines. WINDOW1 (30 Dec 2026): one window for each town: a view the player has chosen, and the pictures taken from it, one each season. Only what is known and when a picture is due; nothing is drawn here, and no rule of
```
godot/scripts/town_window.gd:16 static func ready() -> void
godot/scripts/town_window.gd:21 static func on() -> bool
godot/scripts/town_window.gd:26 static func reset() -> void
godot/scripts/town_window.gd:33 static func to_save(ids: Array) -> Dictionary
godot/scripts/town_window.gd:41 static func from_save(d) -> void
godot/scripts/town_window.gd:49 static func rows(tid: int) -> Array
godot/scripts/town_window.gd:54 static func now(tid: int) -> Dictionary
godot/scripts/town_window.gd:60 static func choose(tid: int, view: Dictionary, hour: float, day: int) -> void
godot/scripts/town_window.gd:70 static func season_no(day: int) -> int
godot/scripts/town_window.gd:75 static func wants(row: Dictionary, day: int) -> bool
godot/scripts/town_window.gd:80 static func hour_on(r: Dictionary, day: int) -> float
godot/scripts/town_window.gd:85 static func due(ids: Array, day: int, hour: float, soon := 0.0) -> int
godot/scripts/town_window.gd:97 static func add(row: Dictionary, day: int, file: String) -> void
godot/scripts/town_window.gd:103 static func names() -> Array
godot/scripts/town_window.gd:115 static func date(day: int) -> String
godot/scripts/town_window.gd:124 static func row_words(row: Dictionary) -> String
godot/scripts/town_window.gd:132 static func file_words(tid: int, day: int) -> String
```

## godot/scripts/towns.gd
24.9 KB, 643 lines. Towns (W1): the well is the heart of a town. Rules only, nothing drawn here.
```
godot/scripts/towns.gd:21 static func reset_books() -> void
godot/scripts/towns.gd:28 static func _blank(id: int) -> Dictionary
godot/scripts/towns.gd:35 static func book(id := -1) -> Dictionary
godot/scripts/towns.gd:46 static func open_book(at: Vector2, name: String, founded: bool, from := -1) -> int
godot/scripts/towns.gd:64 static func close_book(id: int) -> void
godot/scripts/towns.gd:75 static func ids(founded_only := true) -> Array
godot/scripts/towns.gd:87 static func next_active() -> int
godot/scripts/towns.gd:96 static func name_for(at: Vector2, places: Array, n: int) -> String
godot/scripts/towns.gd:110 static func nearest_id(at: Vector2, services: Array, with_sites := false) -> int
godot/scripts/towns.gd:125 static func well_of(id: int, services: Array) -> int
godot/scripts/towns.gd:135 static func looks_by(services: Array, counts: Dictionary) -> Dictionary
godot/scripts/towns.gd:142 static func ready() -> void
godot/scripts/towns.gd:150 static func is_well(kind: String) -> bool
godot/scripts/towns.gd:157 static func is_piazzetta(kind: String) -> bool
godot/scripts/towns.gd:163 static func has_piazza(kind: String) -> bool
godot/scripts/towns.gd:169 static func is_second(kind: String) -> bool
godot/scripts/towns.gd:177 static func second_for(at: Vector2, services: Array, same := Callable()) -> Dictionary
godot/scripts/towns.gd:193 static func is_stall(kind: String) -> bool
godot/scripts/towns.gd:199 static func wells(services: Array) -> Array
godot/scripts/towns.gd:209 static func town_at(at: Vector2, services: Array) -> int
godot/scripts/towns.gd:217 static func piazzetta_at(at: Vector2, services: Array) -> int
godot/scripts/towns.gd:230 static func market_of(at: Vector2, services: Array) -> String
godot/scripts/towns.gd:236 static func town_of(at: Vector2, services: Array, known := []) -> int
godot/scripts/towns.gd:249 static func stall_check(kind: String, at: Vector2, services: Array, pad: float) -> String
godot/scripts/towns.gd:271 static func fronts(kind: String) -> bool
godot/scripts/towns.gd:277 static func front_town(at: Vector2, services: Array) -> int
godot/scripts/towns.gd:291 static func front_check(kind: String, at: Vector2, services: Array) -> String
godot/scripts/towns.gd:302 static func remove_check(index: int, services: Array) -> String
godot/scripts/towns.gd:315 static func families(services: Array, fams: Array) -> Dictionary
godot/scripts/towns.gd:330 static func look_for(n: int) -> int
godot/scripts/towns.gd:342 static func looks(services: Array, fams: Array) -> Dictionary
godot/scripts/towns.gd:356 static func _rkey(at: Vector2) -> String
godot/scripts/towns.gd:361 static func radius_at(at: Vector2) -> float
godot/scripts/towns.gd:367 static func set_radii(services: Array) -> void
godot/scripts/towns.gd:378 static func shape_of(at: Vector2) -> PackedVector2Array
godot/scripts/towns.gd:382 static func set_shape(at: Vector2, poly: PackedVector2Array) -> void
godot/scripts/towns.gd:387 static func rim(at: Vector2, a: float) -> float
godot/scripts/towns.gd:393 static func on_piazza(at: Vector2, p: Vector2, extra := 0.0) -> bool
godot/scripts/towns.gd:400 static func area_of(r: float) -> int
godot/scripts/towns.gd:405 static func next_size(r: float) -> Dictionary
godot/scripts/towns.gd:417 static func fronted(at: Vector2, r: float, points: Array) -> float
godot/scripts/towns.gd:434 static func piazza_total(main: int, others: Array) -> Dictionary
godot/scripts/towns.gd:446 static func piazza_words(counts: Dictionary) -> String
godot/scripts/towns.gd:453 static func piazza_counts(area: int, share: float, want: int) -> bool
godot/scripts/towns.gd:459 static func piazza(at: Vector2, extra := 0.0) -> Array
godot/scripts/towns.gd:476 static func level_for(counts: Dictionary, kinds: Dictionary) -> int
godot/scripts/towns.gd:488 static func level_missing(level: int, counts: Dictionary, kinds: Dictionary) -> Array
godot/scripts/towns.gd:494 static func level_wants(level: int, counts: Dictionary, kinds: Dictionary) -> Array
godot/scripts/towns.gd:534 static func note_top(b: Dictionary, goals: int, today: int) -> void
godot/scripts/towns.gd:542 static func raise(b: Dictionary, counts: Dictionary, kinds: Dictionary) -> int
godot/scripts/towns.gd:553 static func level_portoro(from_level: int, to_level: int) -> int
godot/scripts/towns.gd:564 static func level_name(level: int) -> String
godot/scripts/towns.gd:569 static func perk(id: String) -> Dictionary
godot/scripts/towns.gd:578 static func take_perk(b: Dictionary, id: String) -> String
godot/scripts/towns.gd:592 static func effect(key: String, tid := -1) -> float
godot/scripts/towns.gd:606 static func yields(tid := -1) -> Dictionary
godot/scripts/towns.gd:618 static func trim(cost: Dictionary, tid := -1) -> Dictionary
godot/scripts/towns.gd:626 static func level_lines(b: Dictionary, counts: Dictionary, kinds: Dictionary) -> String
```

## godot/scripts/track.gd
34.0 KB, 888 lines. Plan T3 (v1.203): track a good on the map. Rules only: which good is tracked, and from a town's plain
```
godot/scripts/track.gd:14 static func ready() -> void
godot/scripts/track.gd:19 static func on() -> bool
godot/scripts/track.gd:24 static func can(key: String) -> bool
godot/scripts/track.gd:29 static func toggle(key: String) -> String
godot/scripts/track.gd:38 static func shows(key: String) -> bool
godot/scripts/track.gd:43 static func shown() -> Array
godot/scripts/track.gd:51 static func together(results: Array) -> Dictionary
godot/scripts/track.gd:76 static func stop() -> bool
godot/scripts/track.gd:85 static func icon_of(key: String) -> String
godot/scripts/track.gd:90 static func _say(what: String, n: int, more := {}) -> String
godot/scripts/track.gd:104 static func marks(F: Dictionary) -> Dictionary
godot/scripts/track.gd:216 static func _kind_of(roles: Array) -> String
godot/scripts/track.gd:225 static func words_at(res: Dictionary, at: Vector2, near := 1.5) -> Array
godot/scripts/track.gd:237 static func tally(res: Dictionary) -> Dictionary
godot/scripts/track.gd:254 static func flows(lines: Array) -> Array
godot/scripts/track.gd:283 static func width_of(n: int) -> float
godot/scripts/track.gd:293 static func ribbons(fl: Array) -> Array
godot/scripts/track.gd:323 static func _side(left: Vector2, d: Vector2, fl: Array, near: Array, before: bool) -> Vector2
godot/scripts/track.gd:344 static func chevrons(rib: Array) -> Array
godot/scripts/track.gd:367 static func heads(lines: Array, rib: Array) -> Array
godot/scripts/track.gd:394 static func _seg_key(a: Vector2, b: Vector2, sea: bool) -> String
godot/scripts/track.gd:401 static func effort_of(path: PackedVector2Array, ys: PackedFloat32Array) -> float
godot/scripts/track.gd:416 static func pace_of(effort: float, sea := false) -> String
godot/scripts/track.gd:429 static func trip_words(good_name: String, place: String, effort: float, climb_share: float, into := true) -> String
godot/scripts/track.gd:446 static func round_corners(path: PackedVector2Array, r: float, steps := 4, share := 0.45) -> PackedVector2Array
godot/scripts/track.gd:471 static func drop_door_links(path: PackedVector2Array, most: float) -> PackedVector2Array
godot/scripts/track.gd:481 static func from_boat(path: PackedVector2Array, land: Vector2) -> bool
godot/scripts/track.gd:487 static func no_hooks(path: PackedVector2Array, long: float, share: float) -> PackedVector2Array
godot/scripts/track.gd:515 static func cut(path: PackedVector2Array, at: float) -> PackedVector2Array
godot/scripts/track.gd:528 static func length_of(path: PackedVector2Array) -> float
godot/scripts/track.gd:537 static func chevrons_along(lines: Array, rib: Array, every: float) -> Array
godot/scripts/track.gd:573 static func input_hauls(spot: Vector2, users: Array, way: Callable) -> Array
godot/scripts/track.gd:584 static func even_points(path: PackedVector2Array, step: float) -> PackedVector2Array
godot/scripts/track.gd:606 static func net(trips: Array, C: Dictionary) -> Dictionary
godot/scripts/track.gd:614 static func net_begin(trips: Array, C: Dictionary) -> Dictionary
godot/scripts/track.gd:621 static func net_lay(S: Dictionary, t: int) -> void
godot/scripts/track.gd:729 static func net_end(S: Dictionary) -> Dictionary
godot/scripts/track.gd:737 static func _carry(links: Dictionary, row: PackedInt32Array, trip: Dictionary) -> void
godot/scripts/track.gd:753 static func _no_short_runs(hit: PackedInt32Array, least: int, gap: int) -> void
godot/scripts/track.gd:781 static func _between(a: int, b: int, at: PackedVector2Array, nb: Array, most: float) -> PackedInt32Array
godot/scripts/track.gd:805 static func _eased(at: PackedVector2Array, ways: Array, trips: Array, C: Dictionary) -> PackedVector2Array
godot/scripts/track.gd:846 static func aside(links: Dictionary, times: int) -> Dictionary
godot/scripts/track.gd:886 static func line_width(n: int) -> float
```

## godot/scripts/track_view.gd
63.8 KB, 1514 lines. Plan T3 (v1.203): draws a tracked good on the map (Track has the rules): the good's picture over each
```
godot/scripts/track_view.gd:18 func _init() -> void
godot/scripts/track_view.gd:22 func sync(delta: float) -> void
godot/scripts/track_view.gd:59 func look_now() -> void
godot/scripts/track_view.gd:81 func _what() -> String
godot/scripts/track_view.gd:86 func _go_on(start := Callable()) -> void
godot/scripts/track_view.gd:91 func _stop() -> void
godot/scripts/track_view.gd:101 func build() -> void
godot/scripts/track_view.gd:106 func _make() -> void
godot/scripts/track_view.gd:232 func _ways_came() -> void
godot/scripts/track_view.gd:242 func _sprite(tex: Texture2D, pos: Vector3, px: float, off: Vector2, prio: int, holder: Node3D = null) -> Sprite3D
godot/scripts/track_view.gd:257 static func _rounded(w: int, h: int, r: int, fill: Color, rim: Color) -> Texture2D
godot/scripts/track_view.gd:275 static func _bold() -> FontVariation
godot/scripts/track_view.gd:283 static func _col(a: Array) -> Color
godot/scripts/track_view.gd:292 func _zoom_step() -> int
godot/scripts/track_view.gd:299 func _cam_dist() -> float
godot/scripts/track_view.gd:310 func _lines(C0: Dictionary) -> void
godot/scripts/track_view.gd:323 func _lines_at(C: Dictionary) -> void
godot/scripts/track_view.gd:439 func _stop_back(p: PackedVector2Array, C: Dictionary) -> float
godot/scripts/track_view.gd:464 func _at_dist(p: PackedVector2Array, dist: float) -> Dictionary
godot/scripts/track_view.gd:489 func _clear_outline() -> void
godot/scripts/track_view.gd:496 func _outline_node(root: Node) -> int
godot/scripts/track_view.gd:516 func _in_use(C: Dictionary, mb: MeshBuilder) -> void
godot/scripts/track_view.gd:570 func _grown(poly: Array, by: float) -> Array
godot/scripts/track_view.gd:581 func _flat_mat(prio: int) -> StandardMaterial3D
godot/scripts/track_view.gd:604 static func clearer() -> bool
godot/scripts/track_view.gd:609 func _only_one(new: Dictionary) -> void
godot/scripts/track_view.gd:621 func _routes(N: Dictionary, trips: Array, mids: PackedVector3Array, looks: Dictionary) -> void
godot/scripts/track_view.gd:660 func _clear_lines(C: Dictionary, new: Dictionary, breathe: Callable) -> bool
godot/scripts/track_view.gd:765 func _effort(ln: Dictionary) -> void
godot/scripts/track_view.gd:778 func _seen_part(ln: Dictionary, C: Dictionary) -> PackedVector2Array
godot/scripts/track_view.gd:797 static func _long_enough(p: PackedVector2Array, from: Vector2, to: Vector2, least: float) -> PackedVector2Array
godot/scripts/track_view.gd:808 func _outside(p: PackedVector2Array, C: Dictionary) -> PackedVector2Array
godot/scripts/track_view.gd:832 func _shape_at(at: Vector2, by: float) -> PackedVector2Array
godot/scripts/track_view.gd:854 func put(m: Vector3, o: Vector3, c: Color) -> int
godot/scripts/track_view.gd:862 func tri(m: Vector3, a: Vector3, b: Vector3, c: Vector3, k: Color) -> void
godot/scripts/track_view.gd:867 func add(o: _Paint) -> void
godot/scripts/track_view.gd:880 func add_to(mesh: ArrayMesh, mat: Material) -> void
godot/scripts/track_view.gd:899 static func _arrow_mat(what: String) -> ShaderMaterial
godot/scripts/track_view.gd:936 func _draw_net(N: Dictionary, trips: Array, sea: bool, X: Dictionary, colours: Dictionary, G: Dictionary, breathe := func() -> bool: return false) -> bool
godot/scripts/track_view.gd:1063 func _heights(y: PackedFloat32Array, at: PackedVector2Array, ways: Array, breathe: Callable) -> bool
godot/scripts/track_view.gd:1101 func _by_an_edge(p: Vector2, near: float) -> bool
godot/scripts/track_view.gd:1116 static func _soft_rise(up: PackedFloat32Array, at: PackedVector2Array, links: Dictionary, steep: float, times: int) -> void
godot/scripts/track_view.gd:1157 func _stretch(a: int, b: int, i: int, j: int, row: PackedInt32Array, mids: PackedVector3Array, looks: Dictionary, X: Dictionary, sea: bool, P: Array, rim: Color, marked: Array, row_of: Dictionary, gone: Dictionary) -> void
godot/scripts/track_view.gd:1238 func _dot(P: _Paint, at: Vector3, aside: Vector3, r: float, col: Color) -> void
godot/scripts/track_view.gd:1247 func _along(a: int, b: int, i: int, j: int, row: PackedInt32Array, mids: PackedVector3Array, X: Dictionary, sea: bool, gone: Dictionary) -> void
godot/scripts/track_view.gd:1267 func _rows_of(N: Dictionary, trips: Array, sea: bool) -> Dictionary
godot/scripts/track_view.gd:1294 func _look_who_moves(at_once := false) -> void
godot/scripts/track_view.gd:1308 func _send_busy() -> void
godot/scripts/track_view.gd:1322 func _glide(delta: float) -> void
godot/scripts/track_view.gd:1349 func _head(P: _Paint, at: Vector3, d: Vector2, rise: float, o: float, H: Dictionary, col: Color, rim: Color) -> void
godot/scripts/track_view.gd:1360 func _in_use_roots(lines: Array = last.lines) -> Array
godot/scripts/track_view.gd:1390 func _white_line(root: Node3D) -> Array
godot/scripts/track_view.gd:1435 func _roofs_came() -> void
godot/scripts/track_view.gd:1453 static func _near_roofs(root: Node) -> int
godot/scripts/track_view.gd:1461 func _process(delta: float) -> void
godot/scripts/track_view.gd:1467 func _place_numbers(delta: float) -> void
godot/scripts/track_view.gd:1513 func number_up(id: String) -> float
```

## godot/scripts/trade_post.gd
11.7 KB, 275 lines. The off-map trade post (J6). Rules only; numbers in data/trade_post.json.
```
godot/scripts/trade_post.gd:18 static func ready() -> void
godot/scripts/trade_post.gd:23 static func blank() -> Dictionary
godot/scripts/trade_post.gd:28 static func of(book: Dictionary) -> Dictionary
godot/scripts/trade_post.gd:34 static func can_export(good: String) -> bool
godot/scripts/trade_post.gd:39 static func can_import(good: String) -> bool
godot/scripts/trade_post.gd:45 static func ship_for(families: int, deepest: float, had := -1) -> int
godot/scripts/trade_post.gd:57 static func ship_of(post: Dictionary) -> Dictionary
godot/scripts/trade_post.gd:64 static func ship_with(good: String) -> int
godot/scripts/trade_post.gd:73 static func brings(post: Dictionary, good: String) -> bool
godot/scripts/trade_post.gd:77 static func stored(good: String) -> bool
godot/scripts/trade_post.gd:83 static func asked_only(book: Dictionary) -> Dictionary
godot/scripts/trade_post.gd:92 static func toggle_export(post: Dictionary, good: String) -> bool
godot/scripts/trade_post.gd:106 static func change_import(post: Dictionary, good: String, steps: int) -> int
godot/scripts/trade_post.gd:123 static func day(post: Dictionary, left: Dictionary) -> bool
godot/scripts/trade_post.gd:137 static func basket(post: Dictionary, purse: int, less := {}) -> Dictionary
godot/scripts/trade_post.gd:155 static func keeps(good: String) -> int
godot/scripts/trade_post.gd:165 static func visit(book: Dictionary, took = null, landed := Callable(), less := {}) -> Dictionary
godot/scripts/trade_post.gd:223 static func price_words(v: float) -> String
godot/scripts/trade_post.gd:229 static func ship_at(phase: float) -> Dictionary
godot/scripts/trade_post.gd:242 static func words(result: Dictionary) -> String
godot/scripts/trade_post.gd:263 static func lines(book: Dictionary) -> String
```

## godot/scripts/trades.gd
70.7 KB, 1171 lines. Trades, first slice (v1.59): fishing families and the fish stall. Rules only: this file
```
godot/scripts/trades.gd:23 static func ready() -> void
godot/scripts/trades.gd:29 static func planted(trade: String) -> bool
godot/scripts/trades.gd:35 static func no_ground(trade: String, near: Dictionary) -> bool
godot/scripts/trades.gd:41 static func growing(trade: String, near: Dictionary) -> Dictionary
godot/scripts/trades.gd:48 static func growing_words(trade: String, near: Dictionary) -> String
godot/scripts/trades.gd:54 static func lack(trade: String, near: Dictionary) -> Dictionary
godot/scripts/trades.gd:62 static func lack_words(trade: String, near: Dictionary) -> String
godot/scripts/trades.gd:69 static func can(trade: String, shore: float, near := {}) -> String
godot/scripts/trades.gd:103 static func fleet_of(trade: String, level: int, families := -1, run := {}) -> Dictionary
godot/scripts/trades.gd:124 static func fleet_words(trade: String, level: int) -> String
godot/scripts/trades.gd:139 static func lampara_lit(phase: float) -> bool
godot/scripts/trades.gd:147 static func night_phase(phase: float, S: Dictionary) -> float
godot/scripts/trades.gd:156 static func fleet_upgrade(trade: String, level: int) -> Dictionary
godot/scripts/trades.gd:168 static func has_rod(trade: String) -> bool
godot/scripts/trades.gd:174 static func level_most(trade: String) -> int
godot/scripts/trades.gd:184 static func supplies(trade: String, near := {}) -> int
godot/scripts/trades.gd:209 static func reset() -> void
godot/scripts/trades.gd:217 static func day(w: Dictionary, tid := -1) -> void
godot/scripts/trades.gd:240 static func merge(parts: Array) -> Dictionary
godot/scripts/trades.gd:289 static func sells(kind: String) -> bool
godot/scripts/trades.gd:295 static func _press_jobs(houses: Array, jobs: Dictionary) -> void
godot/scripts/trades.gd:304 static func _resting(town: Dictionary, houses: Array) -> Dictionary
godot/scripts/trades.gd:332 static func _rests(how: String, good: String, n: int, of: int, held: Array, h: Dictionary) -> Dictionary
godot/scripts/trades.gd:343 static func _put_out(stalls: Array, good: String, n: int, G: Dictionary) -> void
godot/scripts/trades.gd:362 static func work(town: Dictionary, hh: Households) -> Dictionary
godot/scripts/trades.gd:1131 static func colour(function: String, seed: int, avoid := -1) -> Dictionary
godot/scripts/trades.gd:1158 static func soften(c: Color) -> Color
godot/scripts/trades.gd:1166 static func key_colour(function: String) -> Color
```

## godot/scripts/trodden.gd
3.5 KB, 69 lines. GROUND5 (29 Dec 2026): where people walk on a piazza (the ways from stall to stall, the dirt round the stalls, the worn tracks to the well) as one small picture from above, painted by the graphics card
```
godot/scripts/trodden.gd:15 static func give(root: Node, m: ShaderMaterial, at: Vector2, tracks: PackedVector4Array, ways: PackedVector4Array) -> void
godot/scripts/trodden.gd:63 static func reset() -> void
```

## godot/scripts/tuna_run.gd
3.0 KB, 66 lines. TUNA1 (30 Dec 2026): the tuna run. In a few weeks of spring and early summer a tartana brings more tuna than its everyday 5; in every other week it is as it always was: a gift, never a loss.
```
godot/scripts/tuna_run.gd:10 static func ready() -> void
godot/scripts/tuna_run.gd:17 static func C() -> Dictionary
godot/scripts/tuna_run.gd:22 static func usual() -> int
godot/scripts/tuna_run.gd:27 static func each(day: int) -> int
godot/scripts/tuna_run.gd:46 static func for_day(day: int) -> Dictionary
godot/scripts/tuna_run.gd:52 static func more(w: Dictionary, house: String, day: int) -> int
godot/scripts/tuna_run.gd:60 static func words(key: String, day: int) -> String
godot/scripts/tuna_run.gd:64 static func next_mode() -> void
```

## godot/scripts/ui/ui_bar.gd
38.2 KB, 902 lines. The screen: the top bar (ARCH2, out of game_ui.gd). Its pictures and numbers, the clock and the speed buttons, the good that is tracked, and what it says under the mouse.
```
godot/scripts/ui/ui_bar.gd:38 func _bar_style(b: Button) -> void
godot/scripts/ui/ui_bar.gd:50 func _bar_item(row: Control, id: String) -> Button
godot/scripts/ui/ui_bar.gd:108 func track_key(id: String) -> String
godot/scripts/ui/ui_bar.gd:118 func track_tip(id: String) -> String
godot/scripts/ui/ui_bar.gd:127 func _track_show() -> void
godot/scripts/ui/ui_bar.gd:164 func _track_key_show() -> void
godot/scripts/ui/ui_bar.gd:213 func _under_track() -> float
godot/scripts/ui/ui_bar.gd:225 func _track_fill() -> void
godot/scripts/ui/ui_bar.gd:250 func _bar_row(row: HBoxContainer) -> void
godot/scripts/ui/ui_bar.gd:323 func _clock_plate() -> void
godot/scripts/ui/ui_bar.gd:366 func _speed_row(row: Control) -> void
godot/scripts/ui/ui_bar.gd:401 static func _span(seconds: float) -> String
godot/scripts/ui/ui_bar.gd:411 func speed_show(afresh := false) -> void
godot/scripts/ui/ui_bar.gd:437 func _bar_set(id: String, a: String, b := "", a_col := "text", b_col := "good", shown := true) -> void
godot/scripts/ui/ui_bar.gd:457 func _bar_update() -> void
godot/scripts/ui/ui_bar.gd:464 func _bar_ask() -> void
godot/scripts/ui/ui_bar.gd:468 func _bar_people() -> void
godot/scripts/ui/ui_bar.gd:497 func _bar_needs() -> void
godot/scripts/ui/ui_bar.gd:530 func _bar_goods() -> void
godot/scripts/ui/ui_bar.gd:568 func _bar_fit() -> void
godot/scripts/ui/ui_bar.gd:585 func _bar_click(id: String) -> void
godot/scripts/ui/ui_bar.gd:629 func town_door() -> void
godot/scripts/ui/ui_bar.gd:642 func dock_door() -> bool
godot/scripts/ui/ui_bar.gd:659 func _door_open(s: Dictionary) -> void
godot/scripts/ui/ui_bar.gd:668 func _hover_off() -> void
godot/scripts/ui/ui_bar.gd:675 func _why_go(to: Dictionary, words: String) -> void
godot/scripts/ui/ui_bar.gd:685 func why_lines(need: String) -> Array
godot/scripts/ui/ui_bar.gd:695 func _bar_go(at: Vector2, words: String) -> void
godot/scripts/ui/ui_bar.gd:705 func bar_lines(id: String) -> Array
godot/scripts/ui/ui_bar.gd:740 func _food_marks() -> void
godot/scripts/ui/ui_bar.gd:747 func _bar_fill_hover(id: String) -> void
godot/scripts/ui/ui_bar.gd:877 func _bar_hover(delta: float) -> void
```

## godot/scripts/ui/ui_base.gd
7.1 KB, 181 lines. The game's screen, lowest part (ARCH2, out of game_ui.gd): the variables its files share, its pictures, colours and styles, and the list of what a lower file asks of a higher one.
```
godot/scripts/ui/ui_base.gd:17 static func icon(name: String) -> Texture2D
godot/scripts/ui/ui_base.gd:30 static func set_icon(b: Button, name: String, width: int, top := false) -> void
godot/scripts/ui/ui_base.gd:42 static func ready() -> void
godot/scripts/ui/ui_base.gd:47 static func col(name: String, alpha := 1.0) -> Color
godot/scripts/ui/ui_base.gd:54 static func contrast(a: Color, b: Color) -> float
godot/scripts/ui/ui_base.gd:64 static func panel_style(border := false) -> StyleBoxFlat
godot/scripts/ui/ui_base.gd:76 static func style_label(l: Label, kind := "text") -> Label
godot/scripts/ui/ui_base.gd:85 static func style_button(b: Button, chosen := false) -> Button
godot/scripts/ui/ui_base.gd:110 func _button(parent: Control, text: String, tip: String, action: Callable) -> Button
godot/scripts/ui/ui_base.gd:120 static func wrap_tip(t: String) -> String
godot/scripts/ui/ui_base.gd:135 static func square_style(b: Button, chosen: bool, tint: bool) -> void
godot/scripts/ui/ui_base.gd:152 static func use_tip(use: String) -> String
godot/scripts/ui/ui_base.gd:158 static func berth_tip(k: String) -> String
godot/scripts/ui/ui_base.gd:165 static func bar_good(id: String) -> String
godot/scripts/ui/ui_base.gd:170 static func under_clock() -> float
```

## godot/scripts/ui/ui_menu.gd
20.5 KB, 507 lines. The screen: the Menu (ARCH2, out of game_ui.gd). New game, saves, sound and music, credits, the map layers, and the Test tools window.
```
godot/scripts/ui/ui_menu.gd:29 func _top_bar() -> void
godot/scripts/ui/ui_menu.gd:190 func _two(mb: Control) -> HBoxContainer
godot/scripts/ui/ui_menu.gd:201 func _sound_row(mb: Control, id: String, words: String, picture: Callable, what: Node) -> HBoxContainer
godot/scripts/ui/ui_menu.gd:234 func _music_row(mb: Control) -> void
godot/scripts/ui/ui_menu.gd:273 func _credits_panel() -> PanelContainer
godot/scripts/ui/ui_menu.gd:309 func open_menu() -> void
godot/scripts/ui/ui_menu.gd:318 func _fill_saves() -> void
godot/scripts/ui/ui_menu.gd:367 func leave_for_new(go: Callable) -> void
godot/scripts/ui/ui_menu.gd:371 func ask_load(slot: String) -> void
godot/scripts/ui/ui_menu.gd:375 func _ask_leave(title: String, then: String, slot: String, go: Callable) -> void
godot/scripts/ui/ui_menu.gd:399 func set_test(on: bool) -> void
godot/scripts/ui/ui_menu.gd:419 func build_test_window(sources: Array, exclude: Array) -> void
godot/scripts/ui/ui_menu.gd:488 func _test_tab(c: Node, T: Dictionary) -> String
godot/scripts/ui/ui_menu.gd:504 func graphics_page_open() -> bool
```

## godot/scripts/unknown_sea.gd
16.1 KB, 423 lines. FOG1 (30 Dec 2026): the sea that nobody has seen yet, as in other games of building and discovery. Rules only, nothing here draws: a small map of what
```
godot/scripts/unknown_sea.gd:19 static func ready() -> void
godot/scripts/unknown_sea.gd:29 static func on() -> bool
godot/scripts/unknown_sea.gd:34 static func shows(isle: String) -> bool
godot/scripts/unknown_sea.gd:39 static func all_known() -> bool
godot/scripts/unknown_sea.gd:46 static func reset() -> void
godot/scripts/unknown_sea.gd:62 static func to_save() -> Dictionary
godot/scripts/unknown_sea.gd:68 static func from_save(d) -> void
godot/scripts/unknown_sea.gd:84 static func _square(p: Vector2) -> Vector2i
godot/scripts/unknown_sea.gd:89 static func left_at(p: Vector2) -> int
godot/scripts/unknown_sea.gd:99 static func seen_at(p: Vector2) -> bool
godot/scripts/unknown_sea.gd:106 static func dark_round(p: Vector2, r: float) -> bool
godot/scripts/unknown_sea.gd:116 static func looked(p: Vector2) -> bool
godot/scripts/unknown_sea.gd:131 static func look_from(p: Vector2) -> bool
godot/scripts/unknown_sea.gd:158 static func _middle(i: int) -> Vector2
godot/scripts/unknown_sea.gd:164 static func _round(p: Vector2) -> bool
godot/scripts/unknown_sea.gd:199 static func along(way: PackedVector2Array, plain := false) -> void
godot/scripts/unknown_sea.gd:211 static func follow(t: Dictionary) -> void
godot/scripts/unknown_sea.gd:228 static func open_charted() -> Array
godot/scripts/unknown_sea.gd:266 static func ring(i: int) -> Array
godot/scripts/unknown_sea.gd:295 static func reach(i: int, way: Vector2) -> float
godot/scripts/unknown_sea.gd:322 static func sailed(p: Vector2) -> bool
godot/scripts/unknown_sea.gd:330 static func open_at(isle: String, p: Vector2) -> bool
godot/scripts/unknown_sea.gd:335 static func picture() -> Image
godot/scripts/unknown_sea.gd:341 static func hides(p: Vector2) -> bool
godot/scripts/unknown_sea.gd:349 static func ground(x: float, z: float) -> float
godot/scripts/unknown_sea.gd:364 static func quarter(isle: String) -> int
godot/scripts/unknown_sea.gd:370 static func no() -> String
godot/scripts/unknown_sea.gd:376 static func called(isle: String) -> String
godot/scripts/unknown_sea.gd:385 static func told_way(t: Dictionary, way: PackedVector2Array) -> PackedVector2Array
godot/scripts/unknown_sea.gd:402 static func part(way: PackedVector2Array, from: float, to: float) -> PackedVector2Array
godot/scripts/unknown_sea.gd:415 static func sign_at(isle: String, shows_: Rect2, in_: float) -> Vector2
```

## godot/scripts/upgrades.gd
5.2 KB, 135 lines. M6: houses move up a level only when the player says so (rules only, no drawing).
```
godot/scripts/upgrades.gd:31 static func ready_cfg() -> void
godot/scripts/upgrades.gd:36 static func reset() -> void
godot/scripts/upgrades.gd:44 static func by_itself(level: int) -> bool
godot/scripts/upgrades.gd:48 static func set_level(level: int, on: bool) -> void
godot/scripts/upgrades.gd:57 static func begin() -> void
godot/scripts/upgrades.gd:64 static func end(looked := true) -> void
godot/scripts/upgrades.gd:72 static func wait_for(house: String, level: int, cost: Dictionary, coin := 0, kept := false) -> void
godot/scripts/upgrades.gd:79 static func holds(ids: Array, stock: Dictionary, purse: int) -> Dictionary
godot/scripts/upgrades.gd:98 static func payable(ids: Array, stock: Dictionary, purse: int) -> Array
godot/scripts/upgrades.gd:110 static func may(house: String, level: int) -> bool
godot/scripts/upgrades.gd:121 static func said(house: String) -> String
godot/scripts/upgrades.gd:125 static func approve(house: String) -> void
godot/scripts/upgrades.gd:130 static func count(houses: Array) -> int
```

## godot/scripts/uses.gd
4.4 KB, 119 lines. What each plot is used for (v1.29): homes, shops, workshops. Rules only: this file draws
```
godot/scripts/uses.gd:14 static func ready() -> void
godot/scripts/uses.gd:23 static func assign(houses: Array) -> Dictionary
godot/scripts/uses.gd:54 static func house_near(houses: Array, at: Vector2)
godot/scripts/uses.gd:69 static func can(h: Dictionary, use: String) -> String
godot/scripts/uses.gd:89 static func brush(houses: Array, at: Vector2, radius: float, use: String) -> Dictionary
godot/scripts/uses.gd:110 static func choose(houses: Array, h: Dictionary, use: String) -> String
```

## godot/scripts/voyages.gd
12.6 KB, 270 lines. Founding by boat, with chosen cargo (J3). Rules only; numbers in data/boats.json.
```
godot/scripts/voyages.gd:21 static func ready() -> void
godot/scripts/voyages.gd:26 static func reset() -> void
godot/scripts/voyages.gd:32 static func units(cargo: Dictionary) -> int
godot/scripts/voyages.gd:42 static func coin_needed(cargo: Dictionary) -> int
godot/scripts/voyages.gd:49 static func cannot(boat: String, cargo: Dictionary, settlers: int, book: Dictionary, jobless: int) -> String
godot/scripts/voyages.gd:75 static func sail(from: int, book: Dictionary, boat: String, cargo: Dictionary, settlers: int, jobless: int, a: Vector2, b: Vector2, site: Vector2, course := PackedVector2Array()) -> Dictionary
godot/scripts/voyages.gd:98 static func go(seconds: float) -> bool
godot/scripts/voyages.gd:109 static func waits(v: Dictionary) -> bool
godot/scripts/voyages.gd:114 static func in_order(boats: Dictionary) -> Array
godot/scripts/voyages.gd:126 static func share_out(boats: Dictionary, take: Dictionary, settlers: int) -> Dictionary
godot/scripts/voyages.gd:154 static func fits(boats: Dictionary, take: Dictionary, settlers: int) -> bool
godot/scripts/voyages.gd:158 static func space(boats: Dictionary, what: String) -> int
godot/scripts/voyages.gd:166 static func more_of(kind: String, have: Dictionary, take: Dictionary, settlers: int, most := 20) -> int
godot/scripts/voyages.gd:176 static func mixes(take: Dictionary, settlers: int, most: Dictionary) -> Array
godot/scripts/voyages.gd:205 static func landed() -> Array
godot/scripts/voyages.gd:215 static func unload(v: Dictionary, site: Dictionary, wants: Dictionary, book: Dictionary) -> Dictionary
godot/scripts/voyages.gd:240 static func legs(v: Dictionary, course: PackedVector2Array) -> Vector2
godot/scripts/voyages.gd:246 static func at(v: Dictionary, more := 0.0, course := PackedVector2Array(), waits := 0.0, way_in := PackedVector2Array()) -> Dictionary
godot/scripts/voyages.gd:262 static func words(boat: String, cargo: Dictionary, settlers: int) -> String
```

## godot/scripts/wakes.gd
11.9 KB, 277 lines. T2: the wakes of the tartane and leudi (V14, 26 Dec 2026: and of the gozzi, rowed or under sail, smaller): one flat strip of foam behind each while it moves (shaders/wake.gdshader lays it on the waves). Drawing only.
```
godot/scripts/wakes.gd:26 func _init(of: Sea) -> void
godot/scripts/wakes.gd:33 static func on() -> bool
godot/scripts/wakes.gd:38 static func strength(ahead: float, C: Dictionary) -> float
godot/scripts/wakes.gd:44 static func lay(trail: PackedVector4Array, stern: Vector2, gap: float, when: float, strong: float) -> PackedVector4Array
godot/scripts/wakes.gd:58 static func bare(stern: Vector2) -> PackedVector4Array
godot/scripts/wakes.gd:65 func _process(delta: float) -> void
godot/scripts/wakes.gd:71 func _all_wakes(delta: float) -> void
godot/scripts/wakes.gd:117 func clear() -> void
godot/scripts/wakes.gd:123 func _drop(id: int) -> void
godot/scripts/wakes.gd:129 func _find() -> void
godot/scripts/wakes.gd:150 func _follow(w: Dictionary, dt: float) -> void
godot/scripts/wakes.gd:178 func _gap(w: Dictionary) -> float
godot/scripts/wakes.gd:182 func _draw(w: Dictionary, seen: bool, fresh: bool) -> void
godot/scripts/wakes.gd:233 func _look_numbers(w: Dictionary) -> void
godot/scripts/wakes.gd:250 static func _strip() -> ArrayMesh
```

## godot/scripts/walker.gd
8.4 KB, 208 lines. FPS2 (29 Dec 2026): one person, mule or cart on its way, with everything that stays the same on that way written down once, in typed fields, so that a picture costs little: where
```
godot/scripts/walker.gd:72 func takes(W: Dictionary) -> void
godot/scripts/walker.gd:90 func goes_to(s: float, back_: bool, still_: bool) -> void
godot/scripts/walker.gd:149 static func past_at(past: PackedFloat32Array, s: float) -> float
godot/scripts/walker.gd:155 func at_time(now: float) -> void
godot/scripts/walker.gd:168 func holds(now: float) -> int
godot/scripts/walker.gd:182 func out_yet(now: float) -> bool
godot/scripts/walker.gd:187 func bend() -> float
godot/scripts/walker.gd:207 static func rests(far: float, moves: float, dots: float) -> int
```

## godot/scripts/wall_laying.gd
3.8 KB, 83 lines. HARB1 (30 Dec 2026): in what order the stones of a breakwall are laid. Drawing only.
```
godot/scripts/wall_laying.gd:15 static func lead_of(long_: float) -> float
godot/scripts/wall_laying.gd:20 func _init(line: PackedVector2Array, top_: float, ground: Callable) -> void
godot/scripts/wall_laying.gd:26 func number(turn_: float) -> float
godot/scripts/wall_laying.gd:31 func _at_slice(p: Vector2, v: float) -> float
godot/scripts/wall_laying.gd:35 func turn(at: Vector3, what: int, up := 1.0) -> float
godot/scripts/wall_laying.gd:49 func rock(B: Dictionary) -> float
godot/scripts/wall_laying.gd:55 func rocks(mm: MultiMesh, turns: PackedFloat32Array) -> void
godot/scripts/wall_laying.gd:60 func fill(root: Node3D, a: PackedVector2Array, b: PackedVector2Array, high: PackedFloat32Array, ground: Callable) -> void
godot/scripts/wall_laying.gd:80 func go(share: float, was: float, upto: float, grow: float, things: Array) -> void
```

## godot/scripts/water_build.gd
1.9 KB, 54 lines. X4: building out over the water, limited by depth. Rules only; numbers and the account in
```
godot/scripts/water_build.gd:10 static func ready() -> void
godot/scripts/water_build.gd:25 static func allows(kind: String) -> bool
godot/scripts/water_build.gd:34 static func check(kind: String, lo: float, hi: float, min_y: float) -> Dictionary
godot/scripts/water_build.gd:52 static func stone(lo: float, floor_y: float) -> int
```

## godot/scripts/water_line.gd
2.3 KB, 77 lines. Plan W1 (v1.207): no house plots beyond the water line. Rules and words only: no drawing, no mouse.
```
godot/scripts/water_line.gd:9 static func ready() -> void
godot/scripts/water_line.gd:14 static func on() -> bool
godot/scripts/water_line.gd:20 static func reach() -> float
godot/scripts/water_line.gd:25 static func kinds() -> Array
godot/scripts/water_line.gd:31 static func in_reach(effort: float) -> bool
godot/scripts/water_line.gd:36 static func band(effort: float) -> int
godot/scripts/water_line.gd:43 static func band_name(b: int) -> String
godot/scripts/water_line.gd:47 static func colour(b: int) -> Color
godot/scripts/water_line.gd:54 static func say(effort: float) -> String
godot/scripts/water_line.gd:62 static func towns_with_water(services: Array) -> Dictionary
godot/scripts/water_line.gd:72 static func beyond(spots: Array, watered: Dictionary) -> Array
```

## godot/scripts/weathering.gd
2.3 KB, 43 lines. L2 (stone and quay run): weathered plaster on placed buildings, the chapel first. Drawing only; numbers in data/hill_look.json
```
godot/scripts/weathering.gd:11 static func material(id: String, slot: String, m: StandardMaterial3D) -> Material
```

## godot/scripts/well_ground.gd
16.4 KB, 419 lines. COT2 (30 Dec 2026, Adam): how far the wells reach, asked of the ground itself and not only of the lanes, and where a cistern does some good. Sums only, nothing here draws
```
godot/scripts/well_ground.gd:36 func _init(field: PlotField) -> void
godot/scripts/well_ground.gd:40 static func C() -> Dictionary
godot/scripts/well_ground.gd:45 static func food_reach() -> float
godot/scripts/well_ground.gd:51 func spot(at: Vector2) -> Dictionary
godot/scripts/well_ground.gd:58 func _town_maps(tid: int) -> Array
godot/scripts/well_ground.gd:64 func _measure(hks: Array, tid: int, M: Array) -> Dictionary
godot/scripts/well_ground.gd:69 static func dry(S: Dictionary) -> bool
godot/scripts/well_ground.gd:75 func worth(at: Vector2) -> String
godot/scripts/well_ground.gd:85 func look(until: int) -> void
godot/scripts/well_ground.gd:109 func busy() -> bool
godot/scripts/well_ground.gd:114 func whole() -> void
godot/scripts/well_ground.gd:119 func _from() -> int
godot/scripts/well_ground.gd:125 func _begin(now: int) -> void
godot/scripts/well_ground.gd:142 func _find_cells() -> bool
godot/scripts/well_ground.gd:169 func _find_hooks() -> bool
godot/scripts/well_ground.gd:201 func _find_efforts() -> bool
godot/scripts/well_ground.gd:220 func _find_things() -> bool
godot/scripts/well_ground.gd:256 static func _thing(poly: Array, clear: float) -> Array
godot/scripts/well_ground.gd:264 func _find_homes() -> bool
godot/scripts/well_ground.gd:288 func _home(at: Vector2, food: float, tid: int, door: Vector2) -> void
godot/scripts/well_ground.gd:293 func _find_walks() -> bool
godot/scripts/well_ground.gd:307 func _homes_of(c: Vector2i, tid: int) -> Array
godot/scripts/well_ground.gd:323 func fits(q: Vector2) -> bool
godot/scripts/well_ground.gd:351 func _find_places() -> bool
godot/scripts/well_ground.gd:374 func _paint() -> bool
godot/scripts/well_ground.gd:415 static func _byte(V: Dictionary) -> int
```

## godot/scripts/well_ground_view.gd
6.6 KB, 174 lines. COT2 (30 Dec 2026): shows on the ground itself how far the wells reach while the plots are in hand (grey with thin lines = no well in reach), and while a cistern is in hand where it goes
```
godot/scripts/well_ground_view.gd:21 func setup(f: PlotField) -> void
godot/scripts/well_ground_view.gd:33 func _asked() -> String
godot/scripts/well_ground_view.gd:37 func _process(dt: float) -> void
godot/scripts/well_ground_view.gd:76 func _apart(from: float) -> float
godot/scripts/well_ground_view.gd:81 func _give() -> void
godot/scripts/well_ground_view.gd:97 func _exit_tree() -> void
godot/scripts/well_ground_view.gd:103 func _say(at: Vector2) -> String
godot/scripts/well_ground_view.gd:113 func _make_legend() -> void
godot/scripts/well_ground_view.gd:143 static func _patch(p: Control, k: String) -> void
godot/scripts/well_ground_view.gd:161 func _show_legend(what: String) -> void
```

## godot/scripts/who_carries.gd
20.0 KB, 393 lines. O11 step 1 (28 Dec 2026): the ONE place that decides who carries: for every way of every good. Rules only, no drawing. Nobody else writes T.busy (tests/who_carries_test.gd reads the scripts and
```
godot/scripts/who_carries.gd:33 func sooner(n: int) -> bool
godot/scripts/who_carries.gd:39 func _takes(n: int, r: int, e: float) -> float
godot/scripts/who_carries.gd:54 func first(busy: Dictionary, t: float) -> int
godot/scripts/who_carries.gd:71 static func _add(out: Array, T: Dictionary, ids: Array, kind: String, good: String, way: String, help := false, pools := {}) -> void
godot/scripts/who_carries.gd:94 static func _many(name: String, n: int) -> Array
godot/scripts/who_carries.gd:102 static func _town(out: Array, T: Dictionary, good: String, way: String, help := false, pools := {}) -> void
godot/scripts/who_carries.gd:109 static func icon(kind: String) -> String
godot/scripts/who_carries.gd:114 static func _obey(out: Array, may: Dictionary) -> Array
godot/scripts/who_carries.gd:125 static func _given(out: Array, store: String, n: Dictionary, good: String, carts: bool, help: bool, pools: Dictionary) -> void
godot/scripts/who_carries.gd:132 static func is_given(g: Crew) -> bool
godot/scripts/who_carries.gd:138 static func of_landing(T: Dictionary, L: Dictionary, pools := {}) -> Array
godot/scripts/who_carries.gd:144 static func _of_landing(T: Dictionary, L: Dictionary, may: Dictionary, pools: Dictionary) -> Array
godot/scripts/who_carries.gd:183 static func of_link(T: Dictionary, li: Dictionary, pools := {}) -> Array
godot/scripts/who_carries.gd:192 static func _of_link(T: Dictionary, li: Dictionary, may: Dictionary, pools: Dictionary) -> Array
godot/scripts/who_carries.gd:228 static func of_leftovers(T: Dictionary, place: String, pools := {}) -> Array
godot/scripts/who_carries.gd:251 static func is_free(T: Dictionary, id: String, t: float) -> bool
godot/scripts/who_carries.gd:255 static func first_free(T: Dictionary, group: Crew, t: float) -> String
godot/scripts/who_carries.gd:260 static func any_free(T: Dictionary, groups: Array, t: float) -> bool
godot/scripts/who_carries.gd:264 static func any_of(groups: Array, busy: Dictionary, t: float) -> bool
godot/scripts/who_carries.gd:274 static func last_call(t: float) -> bool
godot/scripts/who_carries.gd:279 static func pick(T: Dictionary, groups: Array, n: int, coming: bool, t: float, helped := true) -> Dictionary
godot/scripts/who_carries.gd:285 static func _with(n: int, g: Crew, more: Array) -> int
godot/scripts/who_carries.gd:295 static func choose(T: Dictionary, groups: Array, n: int, coming: bool, t: float, helped := true, D: LiveDay = null, place := "", good := "", more := [], must := 0) -> Crew
godot/scripts/who_carries.gd:351 static func rolls(kind: String) -> bool
godot/scripts/who_carries.gd:356 static func counts(kind: String, n: int, good: String) -> int
godot/scripts/who_carries.gd:361 static func goes(T: Dictionary, id: String, until: float, n := 0) -> void
godot/scripts/who_carries.gd:369 static func dock_done(T: Dictionary) -> bool
godot/scripts/who_carries.gd:374 static func new_day(T: Dictionary) -> void
godot/scripts/who_carries.gd:382 static func renumber(T: Dictionary, no: Callable) -> void
```

## godot/scripts/who_pills.gd
14.7 KB, 413 lines. O12 (28 Dec 2026, Adam): beside each arrow of the good on the map a small pill with three pictures: porter, mule, cart. Each is allowed (plain), goes first (gold ring and star) or is forbidden (faded, a red
```
godot/scripts/who_pills.gd:26 func _init(field_ = null) -> void
godot/scripts/who_pills.gd:32 func _ready() -> void
godot/scripts/who_pills.gd:47 func put_away() -> void
godot/scripts/who_pills.gd:57 func _make() -> void
godot/scripts/who_pills.gd:117 func _look_again() -> void
godot/scripts/who_pills.gd:121 func _process(delta: float) -> void
godot/scripts/who_pills.gd:162 func _point(cam: Camera3D) -> void
godot/scripts/who_pills.gd:189 func _place(cam: Camera3D, far: float) -> void
godot/scripts/who_pills.gd:241 func click(P: Pill, kind: String, all: bool) -> void
godot/scripts/who_pills.gd:262 func back(P: Pill, all: bool) -> void
godot/scripts/who_pills.gd:278 func _draw() -> void
godot/scripts/who_pills.gd:309 func _ready() -> void
godot/scripts/who_pills.gd:318 func look() -> void
godot/scripts/who_pills.gd:323 func kind_at(x: float) -> int
godot/scripts/who_pills.gd:326 func middle(i: int) -> Vector2
godot/scripts/who_pills.gd:331 func _gui_input(e: InputEvent) -> void
godot/scripts/who_pills.gd:347 func _get_tooltip(at_: Vector2) -> String
godot/scripts/who_pills.gd:350 func shake(kind: String) -> void
godot/scripts/who_pills.gd:354 func jump(kind: String) -> void
godot/scripts/who_pills.gd:357 func run(delta: float) -> void
godot/scripts/who_pills.gd:366 func _draw() -> void
godot/scripts/who_pills.gd:407 func _star(o: Vector2, r: float) -> void
```

## godot/scripts/why_facts.gd
1.4 KB, 23 lines. WHY1 (29 Dec 2026): gathers what the game already keeps about one town, for the finder of the first cause (first_cause.gd). Nothing is worked out here and nothing is copied: only when somebody asks.
```
godot/scripts/why_facts.gd:9 static func of(f: PlotField, tid: int) -> Dictionary
```

## godot/scripts/wind.gd
1.6 KB, 41 lines. T2: the one wind of the whole game. Rules only, nothing here draws. It blows the way the big waves run (data/water.json), so that sea and
```
godot/scripts/wind.gd:11 static func numbers() -> Dictionary
godot/scripts/wind.gd:18 static func way() -> Vector2
godot/scripts/wind.gd:38 static func gust(at: Vector2, clock: float) -> float
```

## godot/scripts/window_eye.gd
14.2 KB, 368 lines. WINDOW1 (30 Dec 2026): takes the picture from a town's window (town_window.gd says when), so that nobody feels it. Taken the way BOOK3 takes its looks (book_eye.gd, book_art.gd): a small view of its own that is
```
godot/scripts/window_eye.gd:47 static func C() -> Dictionary
godot/scripts/window_eye.gd:52 func setup(main, field) -> void
godot/scripts/window_eye.gd:63 func _exit_tree() -> void
godot/scripts/window_eye.gd:68 func forget() -> void
godot/scripts/window_eye.gd:82 func _process(_d: float) -> void
godot/scripts/window_eye.gd:106 func _look() -> void
godot/scripts/window_eye.gd:120 func at_rest() -> bool
godot/scripts/window_eye.gd:126 func _begin(tid: int) -> void
godot/scripts/window_eye.gd:184 func _next_band() -> void
godot/scripts/window_eye.gd:212 static func _wide(W: Array) -> int
godot/scripts/window_eye.gd:217 func _before() -> void
godot/scripts/window_eye.gd:231 static func _lights(was: Array, sun, moon) -> void
godot/scripts/window_eye.gd:241 func _after() -> void
godot/scripts/window_eye.gd:258 func _got(d: PackedByteArray, at: int, no: int) -> void
godot/scripts/window_eye.gd:263 func _come_in() -> void
godot/scripts/window_eye.gd:281 static func _work(B: Array, size: Vector2i, over: int, good: float, first: String, dir: String, stop: Array, out: Array) -> void
godot/scripts/window_eye.gd:302 func _done(file) -> void
godot/scripts/window_eye.gd:315 func _none(why: String) -> void
godot/scripts/window_eye.gd:321 func _shut() -> void
godot/scripts/window_eye.gd:339 func _marks() -> bool
godot/scripts/window_eye.gd:356 func _far_isles(V: Dictionary) -> void
godot/scripts/window_eye.gd:360 func _isles_back() -> void
```

## godot/scripts/window_glance.gd
0.6 KB, 17 lines. WINDOW1 (30 Dec 2026): hears when the window's own view is painted (window_eye.gd). It is painted before the player's, so the lights can be given back here what the player's picture needs.
```
godot/scripts/window_glance.gd:9 func _init() -> void
godot/scripts/window_glance.gd:13 func _render_callback(_type: int, _data: RenderData) -> void
```

## godot/scripts/window_lights.gd
6.0 KB, 119 lines. V11 (26 Dec 2026): which room lies behind a window, and when its lamp is lit and put out. Rules only, no drawing (that is scripts/window_rooms.gd).
```
godot/scripts/window_lights.gd:9 static func ready() -> void
godot/scripts/window_lights.gd:15 static func pick(words: Array) -> float
godot/scripts/window_lights.gd:20 static func bedtime(house: Dictionary, floor: int) -> float
godot/scripts/window_lights.gd:35 static func room(house: Dictionary, floor: int, at: Array) -> String
godot/scripts/window_lights.gd:47 static func look(house: Dictionary, what: String, floor: int) -> int
godot/scripts/window_lights.gd:56 static func plan(house: Dictionary, window: Dictionary) -> Dictionary
godot/scripts/window_lights.gd:97 static func _curtain(what: String, r: float) -> int
godot/scripts/window_lights.gd:108 static func lit(p: Dictionary, hour: float) -> float
godot/scripts/window_lights.gd:114 static func lit_at(e: Vector4, hour: float) -> float
```

## godot/scripts/window_rooms.gd
9.2 KB, 191 lines. V11 (26 Dec 2026): draws the rooms behind the windows of the kit's houses, lit and dark at the hours that scripts/window_lights.gd gives.
```
godot/scripts/window_rooms.gd:21 static func material() -> ShaderMaterial
godot/scripts/window_rooms.gd:48 static func hour(time_h: float, lamps: float, day: float) -> void
godot/scripts/window_rooms.gd:57 static func switched() -> void
godot/scripts/window_rooms.gd:64 static func forget() -> void
godot/scripts/window_rooms.gd:70 static func _glow() -> void
godot/scripts/window_rooms.gd:88 static func _shine(l: OmniLight3D) -> void
godot/scripts/window_rooms.gd:95 static func _hang(mi: MeshInstance3D, kind: String, floor: int, p: Dictionary, near_lamp: float) -> void
godot/scripts/window_rooms.gd:129 static func dress(house: Node3D, facts: Dictionary) -> void
godot/scripts/window_rooms.gd:164 static func _main(panes: Array) -> int
godot/scripts/window_rooms.gd:176 static func _shut(wall: Dictionary, u: float, floor: int) -> bool
godot/scripts/window_rooms.gd:185 static func _kind(m: Mesh) -> String
```

## godot/scripts/window_view.gd
17.3 KB, 484 lines. WINDOW1 (30 Dec 2026): where the player chooses the town's window, and where one leafs through its pictures. The way in is the small window on the page of the town's book. Paper, ink and letters are the book's.
```
godot/scripts/window_view.gd:36 static func W() -> Dictionary
godot/scripts/window_view.gd:41 static func start(main, field) -> void
godot/scripts/window_view.gd:58 func _process(_d: float) -> void
godot/scripts/window_view.gd:68 func _exit_tree() -> void
godot/scripts/window_view.gd:74 func _book_open() -> void
godot/scripts/window_view.gd:86 static func draw_window(c: Control, mid: Vector2, col: Color) -> void
godot/scripts/window_view.gd:102 func open(town: int) -> void
godot/scripts/window_view.gd:116 func choose() -> void
godot/scripts/window_view.gd:138 func _done_choosing() -> void
godot/scripts/window_view.gd:154 func opening() -> Rect2
godot/scripts/window_view.gd:165 func _build_frame() -> void
godot/scripts/window_view.gd:209 func _paper(parent: Control) -> PanelContainer
godot/scripts/window_view.gd:232 func this_one() -> void
godot/scripts/window_view.gd:239 func view_now() -> Dictionary
godot/scripts/window_view.gd:248 func show_row(i: int, pic := -1) -> void
godot/scripts/window_view.gd:261 func close() -> void
godot/scripts/window_view.gd:267 func leaf(by: int) -> void
godot/scripts/window_view.gd:276 func _put() -> void
godot/scripts/window_view.gd:287 func _come() -> void
godot/scripts/window_view.gd:311 func _fetch(file: String) -> void
godot/scripts/window_view.gd:320 static func _read(file: String, dir: String, me: int) -> void
godot/scripts/window_view.gd:333 func _taken(_t: int) -> void
godot/scripts/window_view.gd:339 func _led(yes: bool) -> void
godot/scripts/window_view.gd:344 func _led_back() -> void
godot/scripts/window_view.gd:349 func _input(e: InputEvent) -> void
godot/scripts/window_view.gd:376 func _build_album() -> void
godot/scripts/window_view.gd:469 func _put_rows() -> void
```

## godot/scripts/works.gd
2.4 KB, 67 lines. S1: works (rules only, no drawing). A works is a placed building that turns stored goods
```
godot/scripts/works.gd:17 static func ready() -> void
godot/scripts/works.gd:23 static func is_works(kind: String) -> bool
godot/scripts/works.gd:34 static func day(stock: Dictionary, kept: Array, limits := {}, reserves := {}) -> Dictionary
```

## godot/scripts/works_live.gd
18.9 KB, 400 lines. O11 step 5 (28 Dec 2026): makers and works are supplied by carriers: potters (clay), clothing workshops (fibre), bakers (flour), lime kilns (stone, timber), mills (grain), salting houses (salt), boatyards (timber).
```
godot/scripts/works_live.gd:17 static func cfg() -> Dictionary
godot/scripts/works_live.gd:23 static func on() -> bool
godot/scripts/works_live.gd:27 static func key_of(spot: Vector2) -> String
godot/scripts/works_live.gd:32 static func at_door(T: Dictionary, key: String, good: String, road := false) -> int
godot/scripts/works_live.gd:37 static func rules() -> Dictionary
godot/scripts/works_live.gd:54 static func plan(f, tid: int, w: Dictionary, P: Dictionary, stores: Array, way: Callable, breathe := Callable()) -> void
godot/scripts/works_live.gd:71 static func lay(T: Dictionary, w: Dictionary, P: Dictionary, stores: Array, way: Callable, places: Array, homes: Array, wrights: Dictionary, book: Dictionary, reserves: Dictionary, breathe := Callable()) -> void
godot/scripts/works_live.gd:157 static func _bring(T: Dictionary, P: Dictionary, stores: Array, U: Dictionary, day: Dictionary, why: String, way: Callable, own: Array, reserves: Dictionary, days := 0.0) -> void
godot/scripts/works_live.gd:169 static func _carriers(first: String, fams: int) -> Array
godot/scripts/works_live.gd:173 static func _nearest(homes: Array, at: Vector2, way: Callable) -> String
godot/scripts/works_live.gd:183 static func _share_out(book: Dictionary, yards: Array) -> void
godot/scripts/works_live.gd:204 static func today(T: Dictionary) -> Dictionary
godot/scripts/works_live.gd:212 static func moment(T: Dictionary, t: float, D: LiveDay) -> void
godot/scripts/works_live.gd:281 static func _sure(T: Dictionary, U: Dictionary) -> void
godot/scripts/works_live.gd:288 static func _note(W: Dictionary, U: Dictionary, can: int, why: String) -> void
godot/scripts/works_live.gd:302 static func use_up(T: Dictionary, D: LiveDay, key: String, good: String, n: int) -> int
godot/scripts/works_live.gd:313 static func fetch_hour(T: Dictionary, key: String, good: String) -> float
godot/scripts/works_live.gd:320 static func doors(T: Dictionary, night: bool) -> Dictionary
godot/scripts/works_live.gd:336 static func yard_owed(book: Dictionary) -> int
godot/scripts/works_live.gd:348 static func yard_has(T: Dictionary, o: Dictionary) -> bool
godot/scripts/works_live.gd:365 static func words(why: String, takes: Dictionary) -> String
godot/scripts/works_live.gd:373 static func after(f, tid: int, T: Dictionary, book: Dictionary) -> void
godot/scripts/works_live.gd:391 static func before(_f, _tid: int, T: Dictionary, book: Dictionary) -> void
```

## godot/scripts/works_yard.gd
11.6 KB, 258 lines. HARB1 (30 Dec 2026, Adam: "temporary placed building which is just roped pegs"): the yard beside a quay, pier or breakwall that is being built. It appears by itself on dry, level ground near
```
godot/scripts/works_yard.gd:9 static func cfg() -> Dictionary
godot/scripts/works_yard.gd:15 static func find(f: PlotField, s: Dictionary) -> Array
godot/scripts/works_yard.gd:40 static func _look(C: Dictionary, from: Vector2, on: Vector2, free: Callable) -> Array
godot/scripts/works_yard.gd:58 static func ring(y: Array) -> PackedVector2Array
godot/scripts/works_yard.gd:66 static func points(y: Array) -> Array
godot/scripts/works_yard.gd:75 static func _level(y: Array, steep: float) -> bool
godot/scripts/works_yard.gd:84 static func middle(y: Array) -> Vector2
godot/scripts/works_yard.gd:89 static func stacks(y: Array) -> Array
godot/scripts/works_yard.gd:103 static func draw(view: HarbourSiteView, root: Node3D, s: Dictionary, store: Vector2) -> void
godot/scripts/works_yard.gd:148 static func reset() -> void
godot/scripts/works_yard.gd:154 static func walk(f: PlotField, s: Dictionary) -> void
godot/scripts/works_yard.gd:186 static func _way(f: PlotField, s: Dictionary) -> Dictionary
godot/scripts/works_yard.gd:222 static func on_it(f: PlotField, s: Dictionary) -> Dictionary
```

## godot/scripts/yard_life.gd
5.0 KB, 133 lines. Things in the yards (v1.32): pots, washing lines, woodpiles, barrels, benches and wells
```
godot/scripts/yard_life.gd:14 static func ready() -> void
godot/scripts/yard_life.gd:23 static func plan(plots: Plots, stretches: Array, level_ok: Callable, breathe := Callable()) -> Array
```
