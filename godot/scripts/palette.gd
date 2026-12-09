class_name Palette
## Town colour palettes (v1.37). The colours live in data/palettes.json; this only picks from them.
## One palette is active at a time; the "Colours" button on the paths test steps through them.
## A palette with no "tints" leaves the houses to the colours in data/plots.json (the look before v1.37).

static var cfg := {}
static var idx := 0


static func ready() -> void:
	if not cfg.is_empty():
		return
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/palettes.json"))
	var want := str(cfg.default)
	for a in OS.get_cmdline_user_args():                     # --palette=id, for screenshots
		if a.begins_with("--palette="):
			want = a.trim_prefix("--palette=")
	for i in cfg.palettes.size():
		if str(cfg.palettes[i].id) == want:
			idx = i


static func cur() -> Dictionary:
	ready()
	return cfg.palettes[idx]


static func next() -> void:
	ready()
	idx = (idx + 1) % int(cfg.palettes.size())


static func col(a: Array) -> Color:
	return Color(a[0], a[1], a[2])


## The wall colours spread over `n` slots by their weights, so that the slot the layout rules
## chose for a house (neighbours get different slots) maps onto this palette.
static func _slots(p: Dictionary, n: int) -> Array:
	var tot := 0.0
	for t in p.tints:
		tot += float(t[3])
	var out := []
	var acc := 0.0
	for t in p.tints:
		acc += float(t[3]) / tot * n
		while out.size() < int(round(acc)) and out.size() < n:
			out.append(t)
	while out.size() < n:
		out.append(p.tints[0])
	# deal them out so the same colour does not sit in slots next to each other
	var dealt := []
	var step := 3 if n % 3 != 0 else 7
	for i in n:
		dealt.append(out[(i * step) % n])
	return dealt


## Wall, trim and shutter colour for one house: {} if the active palette leaves them alone.
static func look(slot: int, n: int, seed: int) -> Dictionary:
	var p := cur()
	if not p.has("tints"):
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 6151 + 5
	var base := col(_slots(p, n)[slot % n])
	if p.has("accent") and rng.randf() < float(p.accent.chance):
		base = col(p.accent.colour)                          # the rare odd one out (one blue house)
	var v: Dictionary = cfg.vary
	var c := Color.from_hsv(fposmod(base.h + rng.randf_range(-float(v.hue), float(v.hue)), 1.0),
		clampf(base.s * rng.randf_range(float(v.sat[0]), float(v.sat[1])), 0.0, 1.0),
		clampf(base.v * rng.randf_range(float(v.val[0]), float(v.val[1])), 0.0, 1.0))
	return {"tint": c, "trim": col(p.trims[rng.randi() % int(p.trims.size())]),
		"shutter": col(p.shutters[rng.randi() % int(p.shutters.size())])}
