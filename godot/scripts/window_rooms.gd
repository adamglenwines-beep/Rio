class_name WindowRooms
extends RefCounted
## V11 (26 Dec 2026): draws the rooms behind the windows of the kit's houses, lit and dark at the hours that scripts/window_lights.gd gives.
## All panes share one material. What differs from window to window (its room, its hours, its curtain) hangs on the piece of wall itself as three "instance"
## numbers for the shader, so nothing is drawn more often than before, and nothing is worked out again as the hours pass.

## Point 4 of V11: a lit window also lights its sill, the window's sides, the shutters beside it, its flowers and, on the ground floor, the paving in front of
## it, with one small light without shadow just outside the glass, as the door lamps do (door_lamps.gd). It is lit and put out with its own window, shows
## only near the camera, and is off all day. Numbers: "glow" in data/window_lights.json.

const GLOW := "window_glow"                # the group of these lights
static var mat: ShaderMaterial = null
static var _glass := {}                    # mesh -> which of its surfaces is the glass (-1 = none)
static var _due := {}                      # quarter of an hour (0 to 95) -> the lights that are lit or put out in it, so that the others need not be asked
static var _quarter := -1                  # the quarter the lights were last looked at in
static var _now := 12.0                    # the hour


## The one material for window glass.
static func material() -> ShaderMaterial:
	if mat != null:
		return mat
	WindowLights.ready()
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/window_rooms.gdshader")
	mat.set_shader_parameter("rooms", load("res://textures/windows/rooms.webp"))
	mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	var abt := []
	var far := []
	for r in WindowLights.cfg.rooms.order:
		var R: Dictionary = WindowLights.cfg.rooms[r]
		abt.append(Vector3(R.A, R.B, R.T))
		far.append(Vector3(R.far[0], R.far[1], R.far[2]))
	mat.set_shader_parameter("abt", abt)
	mat.set_shader_parameter("far_col", far)
	var L: Dictionary = WindowLights.cfg.look
	for k in ["strength", "further", "far_strength", "spread", "warm", "day_hint", "day_m", "room_m", "flat_m"]:
		mat.set_shader_parameter(k, float(L[k]))
	mat.set_shader_parameter("glass", Color(L.glass[0], L.glass[1], L.glass[2]))
	mat.set_shader_parameter("candle", Vector3(L.candle[0], L.candle[1], L.candle[2]))
	mat.set_shader_parameter("soft", float(WindowLights.cfg.soft_hours.value))
	mat.set_shader_parameter("rooms_on", StoneRun.on("rooms"))
	return mat


## The hour has moved on. lamps: 0 by day, 1 at night (what the old even glow followed); day: 1 in full daylight.
static func hour(time_h: float, lamps: float, day: float) -> void:
	if mat != null:
		mat.set_shader_parameter("hour", time_h)
		mat.set_shader_parameter("lamps", lamps)
		mat.set_shader_parameter("day", day)
	_now = time_h
	_glow()


static func switched() -> void:
	material().set_shader_parameter("rooms_on", StoneRun.on("rooms"))
	_quarter = -1
	_glow()


## A new game or a loaded one: the old town's lights are gone.
static func forget() -> void:
	_due = {}
	_quarter = -1


## The hour has moved on: light and put out the glows whose window changes about now. All of them are asked only after a jump in time.
static func _glow() -> void:
	var q := int(_now * 4.0) % 96
	var steps := posmod(q - _quarter, 96)
	if _quarter < 0 or steps > 12:
		var tree := Engine.get_main_loop() as SceneTree
		for l in tree.get_nodes_in_group(GLOW) if tree != null else []:
			_shine(l)
	else:
		for i in steps + 1:                                   # (the quarter before once more: what was changing in it is finished now)
			var L: Array = _due.get((_quarter + i) % 96, [])
			for k in range(L.size() - 1, -1, -1):
				if is_instance_valid(L[k]):
					_shine(L[k])
				else:
					L.remove_at(k)                            # (its house was drawn again)
	_quarter = q


static func _shine(l: OmniLight3D) -> void:
	var how := WindowLights.lit_at(l.get_meta("hours"), _now) if StoneRun.on("rooms") else 0.0
	l.visible = how > 0.01
	l.light_energy = float(l.get_meta("power")) * how


## The light in front of one window. p: its plan; near_lamp: metres to the nearest lamp beside a door on this wall.
static func _hang(mi: MeshInstance3D, kind: String, floor: int, p: Dictionary, near_lamp: float) -> void:
	var G: Dictionary = WindowLights.cfg.glow
	var b := mi.mesh.get_aabb()
	var l := OmniLight3D.new()
	l.name = "WindowGlow"
	# (the pane's middle: a window's is about 1.75 m over the floor, a glass door's on a balcony a little lower)
	l.position = mi.position + Vector3(0.0, float(G.height.get(kind, G.height.window)), b.end.z + float(G.out))
	l.light_color = Color(G.colour[0], G.colour[1], G.colour[2])
	l.omni_range = float(G.range)
	if floor == 0:                                            # the paving: less of it the nearer a door's lamp is, which lights the same ground (U3)
		l.omni_range = lerpf(float(G.range), float(G.ground_range), smoothstep(float(G.lamp_near), float(G.lamp_far), near_lamp))
	l.omni_attenuation = float(G.attenuation)
	l.light_specular = float(G.specular)
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = float(G.fade.from)
	l.distance_fade_length = float(G.fade.over)
	l.set_meta("hours", Vector4(p.on, p.off, p.up, p.out))
	l.set_meta("power", float(G.energy) * float(p.lamp) * float(G.curtain[int(p.curtain)]) * (float(G.front) if kind == "shop" else 1.0))
	l.add_to_group(GLOW)
	mi.get_parent().add_child(l)
	mi.set_meta("glow", l)
	var soft := float(WindowLights.cfg.soft_hours.value)
	for t: float in [p.on, p.off, p.up, p.out]:
		if t < 90.0:
			for q in range(int(t * 4.0), int((t + soft) * 4.0) + 1):
				if not _due.has(q % 96):
					_due[q % 96] = []
				_due[q % 96].append(l)
	_shine(l)


static func _surface(m: Mesh) -> int:
	if not _glass.has(m):
		_glass[m] = -1
		for i in m.get_surface_count():
			var sm := m.surface_get_material(i)
			if sm != null and sm.resource_name == "Glass":
				_glass[m] = i
	return _glass[m]


## Give every window of a house its room and its hours. facts: {seed, use, wealth, families, lived} (window_lights.gd). Nothing happens when they are the
## same as last time. A house whose family has changed is only told so again, not built again.
static func dress(house: Node3D, facts: Dictionary) -> void:
	var sig := hash(facts)
	if int(house.get_meta("window_facts", 0)) == sig or not house.has_meta("info"):
		return
	house.set_meta("window_facts", sig)
	var gh := Kit.dim("ground_h")
	var uh := Kit.dim("upper_h")
	var order: Array = WindowLights.cfg.rooms.order
	var walls: Array = house.get_meta("info").walls
	var panes := []                                           # [piece, wall, floor, kind, behind closed shutters]
	for wi in walls.size():
		for c in (walls[wi].node as Node3D).get_children():
			if not c is MeshInstance3D or _surface((c as MeshInstance3D).mesh) < 0:
				continue
			var mi := c as MeshInstance3D
			var floor := 0 if mi.position.y < gh * 0.5 else 1 + int(round((mi.position.y - gh) / uh))
			panes.append([mi, wi, floor, _kind(mi.mesh), _shut(walls[wi], mi.position.x, floor)])
	var main := _main(panes)
	for i in panes.size():
		var mi: MeshInstance3D = panes[i][0]
		var p := WindowLights.plan(facts, {"wall": panes[i][1], "floor": panes[i][2], "u": mi.position.x, "kind": panes[i][3], "main": i == main})
		mi.set_instance_shader_parameter("evening", Vector4(p.on, p.off, p.up, p.out))
		mi.set_instance_shader_parameter("inside", Vector4(order.find(p.room), p.curtain, p.seed, p.lamp))
		if mi.has_meta("glow"):                               # (another family: its lamps have other hours)
			(mi.get_meta("glow") as Node).free()
			mi.remove_meta("glow")
		if p.on < 90.0 and not panes[i][4] and panes[i][3] != "door":      # (over a door the lamp beside it does this)
			var near := 99.0
			for c in mi.get_parent().get_children():
				if c.is_in_group(DoorLamps.GROUP):
					near = minf(near, absf((c as Node3D).position.x - mi.position.x))
			_hang(mi, panes[i][3], panes[i][2], p, near)


## The window of the room they live in, which is lit in every home: the first on the ground floor that is not behind closed shutters, else the first
## one higher up, else simply the first one.
static func _main(panes: Array) -> int:
	for low in [true, false]:
		for i in panes.size():
			if panes[i][3] != "door" and not panes[i][4] and (panes[i][2] == 0) == low:
				return i
	for i in panes.size():
		if panes[i][3] != "door":
			return i
	return -1


## Are both shutters of the window at u metres along this wall closed? (facade.gd notes it for each bay)
static func _shut(wall: Dictionary, u: float, floor: int) -> bool:
	for bay in wall.get("bays", []):
		if absf(float(bay.u) - u) < 0.05:
			var kind: String = bay.ground if floor == 0 else (bay.upper[floor - 1] if floor <= bay.upper.size() else "")
			return kind in ["window", "windowsmall", "balcony"] and str(bay.get("shut%d" % floor, "")) == "CC"
	return false


## What a piece is: window, balcony, shop or door (over a door there is only a small pane).
static func _kind(m: Mesh) -> String:
	var b := m.resource_path.get_file()
	for k in ["window", "balcony", "shop"]:
		if b.begins_with(k):
			return k
	return "door"
