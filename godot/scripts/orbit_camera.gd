extends Camera3D
## Mouse orbit camera. Left-drag rotates, right-drag (or WASD/arrows) pans, wheel zooms.
## Keys 1–4 jump to preset views.

var target := Vector3(0, 3, -4)
var yaw := 0.0
var pitch := -0.5
var dist := 42.0
var presets := []


func _ready() -> void:
	_apply()


func set_view(v: Dictionary) -> void:
	target = v.target
	yaw = deg_to_rad(v.yaw)
	pitch = deg_to_rad(v.pitch)
	dist = v.dist
	fov = v.get("fov", 45.0)
	_apply()


func _apply() -> void:
	pitch = clampf(pitch, deg_to_rad(-88), deg_to_rad(8))
	dist = clampf(dist, 2.0, 120.0)
	var rot := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	global_transform = Transform3D(rot, target + rot * Vector3(0, 0, dist))


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			yaw -= e.relative.x * 0.005
			pitch -= e.relative.y * 0.005
			_apply()
		elif e.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			var rot := Basis(Vector3.UP, yaw)
			target += rot * Vector3(-e.relative.x, 0, -e.relative.y) * dist * 0.0012
			_apply()
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			dist *= 0.9
			_apply()
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			dist *= 1.1
			_apply()
	elif e is InputEventMagnifyGesture:
		dist /= e.factor
		_apply()
	elif e is InputEventPanGesture:
		yaw -= e.delta.x * 0.02
		pitch -= e.delta.y * 0.02
		_apply()
	elif e is InputEventKey and e.pressed:
		var idx: int = e.keycode - KEY_1
		if idx >= 0 and idx < presets.size():
			set_view(presets[idx])


func _process(dt: float) -> void:
	var mv := Vector3.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		mv.z -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		mv.z += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		mv.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		mv.x += 1
	if Input.is_key_pressed(KEY_Q):
		target.y -= dt * dist * 0.4
		_apply()
	if Input.is_key_pressed(KEY_E):
		target.y += dt * dist * 0.4
		_apply()
	if mv != Vector3.ZERO:
		target += Basis(Vector3.UP, yaw) * mv * dt * dist * 0.6
		_apply()
