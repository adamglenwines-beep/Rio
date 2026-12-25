class_name WindowRooms
extends RefCounted
## V11 (26 Dec 2026): draws the rooms behind the windows of the kit's houses, lit and dark at the hours that scripts/window_lights.gd gives.
## All panes share one material. What differs from window to window (its room, its hours, its curtain) hangs on the piece of wall itself as three "instance"
## numbers for the shader, so nothing is drawn more often than before, and nothing is worked out again as the hours pass.

static var mat: ShaderMaterial = null
static var _glass := {}                    # mesh -> which of its surfaces is the glass (-1 = none)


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


static func switched() -> void:
	material().set_shader_parameter("rooms_on", StoneRun.on("rooms"))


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
	var main := false
	for wi in walls.size():
		for c in (walls[wi].node as Node3D).get_children():
			if not c is MeshInstance3D or _surface((c as MeshInstance3D).mesh) < 0:
				continue
			var mi := c as MeshInstance3D
			var floor := 0 if mi.position.y < gh * 0.5 else 1 + int(round((mi.position.y - gh) / uh))
			var kind := _kind(mi.mesh)
			var w := {"wall": wi, "floor": floor, "u": mi.position.x, "kind": kind}
			if not main and floor == 0 and kind != "door":         # the room they live in: always one lit window
				main = true
				w["main"] = true
			var p := WindowLights.plan(facts, w)
			mi.set_instance_shader_parameter("evening", Vector4(p.on, p.off, p.up, p.out))
			mi.set_instance_shader_parameter("inside", Vector4(order.find(p.room), p.curtain, p.seed, p.lamp))


## What a piece is: window, balcony, shop or door (over a door there is only a small pane).
static func _kind(m: Mesh) -> String:
	var b := m.resource_path.get_file()
	for k in ["window", "balcony", "shop"]:
		if b.begins_with(k):
			return k
	return "door"
