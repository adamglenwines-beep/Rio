extends Camera3D
## City-builder camera (v1.21).
##
##   WASD / arrow keys   move over the ground          Q / E        turn left / right
##   middle-drag         turn and tilt                 R / F        tilt up / down
##   right-drag          move (drag the ground)        wheel        zoom towards the mouse pointer
##   Alt + left-drag     turn and tilt (for a mouse with no middle button)
##   keys 1-4            jump to a preset view
##   Tab / Shift+Tab     the next / the last charted island (J1, N33)      M   the whole sea
## The left button is left alone, for drawing and selecting.
##
## The camera always turns round `target`, the spot on the ground in the middle of the screen.
## It cannot go under the ground or look up from below: the tilt is kept between looking
## almost straight down and TILT_FLATTEST, and the camera stays MIN_ABOVE above the ground.
## Movement is eased: `target`, `yaw`, `pitch` and `dist` are where the camera is heading;
## the cur_* values are where it is this frame.

const TILT_STEEPEST := -88.0      # degrees: almost straight down
const TILT_FLATTEST := -8.0       # degrees: the lowest the view can be laid
const MIN_ABOVE := 1.6            # metres the camera stays above the ground
const DIST_MIN := 4.0
var dist_max := 160.0                 # the island raises this (main.gd)
const EASE := 14.0                # how quickly the camera catches up (bigger = snappier)

var target := Vector3(0, 0, -4)
var yaw := 0.0
var pitch := -0.5
var dist := 42.0
var presets := []
var isle_open := Callable()       # N33: island number -> may Tab go there (main.gd: only charted ones)
var isle_views := []              # J1: one view per island (main.gd); Tab goes round them
var sea_view := {}                # and the view of the whole sea
var sea_key := KEY_M              # data/sea.json -> jump.overview_key
var isle_now := 0
var ground := Callable()          # optional: func(x: float, z: float) -> float, the ground height there

var water := Callable()           # Y5 (26 Dec 2026), optional: func(x: float, z: float) -> Vector2, the height of the still water there and of its highest crest

var cur_target := Vector3(0, 0, -4)
var cur_yaw := 0.0
var cur_pitch := -0.5
var cur_dist := 42.0
var _preset_view := true          # a preset is shown exactly as written until the player moves
var over_panel := Callable()     # FIT1, optional: func(e: InputEvent) -> bool: the wheel or a pinch belongs to a panel under the pointer (GameUI.takes_wheel)
var hand_turns := Callable()     # optional: func() -> bool: something is in hand that Shift + wheel turns (PlotField.hand_turns): the wheel does not zoom then (DEMO-ROTATE; R is always the camera's)
var led = null                    # DAY1: OneDayView while it goes with somebody: it places the camera; turning and zooming are passed on to it, moving the map lets them go


func _ready() -> void:
	_snap()


func ground_h(x: float, z: float) -> float:
	return float(ground.call(x, z)) if ground.is_valid() else 0.0


## Y5 (26 Dec 2026): what the view turns round: the ground, and over the sea the still water. Until now it was the floor of the sea there, 24 m down, and zoomed
## right in the camera went under the water with it.
func top_h(x: float, z: float) -> float:
	var g := ground_h(x, z)
	return maxf(g, (water.call(x, z) as Vector2).x) if g < 0.0 and water.is_valid() else g


## And what the camera stays MIN_ABOVE over: the ground, and over the sea the highest crest that can come by there. That height does not change with the single
## waves, so the view does not bob.
func clear_h(x: float, z: float) -> float:
	var g := ground_h(x, z)
	return maxf(g, (water.call(x, z) as Vector2).y) if g < 0.0 and water.is_valid() else g


## Jump straight to a view (no easing): the numbered buttons and the screenshot mode.
func set_view(v: Dictionary) -> void:
	if led != null:
		led.let_go()
	target = v.target
	yaw = deg_to_rad(v.yaw)
	pitch = deg_to_rad(v.pitch)
	dist = v.dist
	fov = v.get("fov", 45.0)
	_preset_view = true
	_snap()


func _snap() -> void:
	cur_target = target
	cur_yaw = yaw
	cur_pitch = pitch
	cur_dist = dist
	_place()


func _place() -> void:
	var rot := Basis(Vector3.UP, cur_yaw) * Basis(Vector3.RIGHT, cur_pitch)
	var p := cur_target + rot * Vector3(0, 0, cur_dist)
	if not _preset_view and p.y < 8.0 and water.is_valid():      # Y5: on its way from one place to the next it stays over the water too
		var g := ground_h(p.x, p.z)
		if g < 0.0:
			p.y = maxf(p.y, clear_h(p.x, p.z) + MIN_ABOVE - 0.1)
	global_transform = Transform3D(rot, p)


## Keep the view within its limits. (Also called by the + and - buttons.)
func _apply() -> void:
	dist = clampf(dist, DIST_MIN, dist_max)
	if _preset_view:
		pitch = clampf(pitch, deg_to_rad(-89.0), deg_to_rad(8.0))
		return
	target.y = top_h(target.x, target.z)
	# never flatter than TILT_FLATTEST, and steep enough that the camera clears the ground it is over
	var flattest := deg_to_rad(TILT_FLATTEST)
	for i in 3:
		pitch = clampf(pitch, deg_to_rad(TILT_STEEPEST), flattest)
		var rot := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
		var p := target + rot * Vector3(0, 0, dist)
		var need := clear_h(p.x, p.z) + MIN_ABOVE - target.y
		if p.y - target.y >= need - 0.01:
			break
		flattest = -asin(clampf(need / dist, 0.0, 0.999)) - 0.01


## The first time the player moves after a preset view: put the turning point on the ground in
## the middle of the screen, without moving the camera.
func _take_over() -> void:
	if not _preset_view:
		return
	_preset_view = false
	var p := global_position
	var f := -global_transform.basis.z
	if f.y < -0.14:
		var t := (p.y - top_h(target.x, target.z)) / -f.y
		for i in 2:
			var hit := p + f * t
			t = (p.y - top_h(hit.x, hit.z)) / -f.y
		target = p + f * t
		dist = t
		cur_target = target
		cur_dist = dist
	_apply()


## The spot on the ground under a screen position (null if that is sky).
func ground_under(pos: Vector2):
	var o := project_ray_origin(pos)
	var d := project_ray_normal(pos)
	if d.y > -0.02:
		return null
	var t := (o.y - cur_target.y) / -d.y
	for i in 2:
		var hit := o + d * t
		t = (o.y - ground_h(hit.x, hit.z)) / -d.y
	return o + d * t


## The same, but on the sea the spot on the water and not on its floor (Y5): what the wheel zooms towards.
func top_under(pos: Vector2):
	var g = ground_under(pos)
	if g == null or not water.is_valid():
		return g
	var w: Vector2 = water.call(g.x, g.z)
	if g.y >= w.x:
		return g
	var o := project_ray_origin(pos)
	var d := project_ray_normal(pos)
	return o + d * ((o.y - w.x) / -d.y)


func _zoom(factor: float, at) -> void:
	_take_over()
	var d2 := clampf(dist * factor, DIST_MIN, dist_max)
	var f := d2 / dist
	if at != null and absf(f - 1.0) > 1e-4:
		var g: Vector3 = at
		target = g + (target - g) * f                 # the spot under the pointer stays under the pointer
	dist = d2
	_apply()


func _unhandled_input(e: InputEvent) -> void:
	if over_panel.is_valid() and (e is InputEventGesture or e is InputEventMouseButton and e.pressed and e.button_index >= MOUSE_BUTTON_WHEEL_UP and e.button_index <= MOUSE_BUTTON_WHEEL_RIGHT) and over_panel.call(e):
		return
	if led != null and led.steers(e):
		return
	if e is InputEventMouseMotion:
		var turning: bool = (e.button_mask & MOUSE_BUTTON_MASK_MIDDLE) != 0 or ((e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and e.alt_pressed)
		if turning:
			_take_over()
			yaw -= e.relative.x * 0.005
			pitch -= e.relative.y * 0.005
			_apply()
		elif e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_take_over()
			var rot := Basis(Vector3.UP, yaw)
			target += rot * Vector3(-e.relative.x, 0, -e.relative.y) * dist * 0.0012
			_apply()
	elif e is InputEventMouseButton and e.pressed:
		if e.shift_pressed and e.button_index >= MOUSE_BUTTON_WHEEL_UP and e.button_index <= MOUSE_BUTTON_WHEEL_RIGHT and hand_turns.is_valid() and hand_turns.call():
			return                                                 # DEMO-ROTATE: Shift + wheel turns what is in hand (PlotField), it does not zoom
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(0.88, top_under(e.position))
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(1.0 / 0.88, top_under(e.position))
	elif e is InputEventMagnifyGesture:
		_zoom(1.0 / e.factor, top_under(e.position))
	elif e is InputEventPanGesture:
		_take_over()
		yaw -= e.delta.x * 0.02
		pitch -= e.delta.y * 0.02
		_apply()
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_TAB and isle_views.size() > 1:
			isle_now = next_isle(isle_now, -1 if e.shift_pressed else 1, isle_views.size(), isle_open)
			set_view(isle_views[isle_now])
			return
		if e.keycode == sea_key and not sea_view.is_empty():
			set_view(sea_view)
			return
		var idx: int = e.keycode - KEY_1
		if idx >= 0 and idx < presets.size() and idx < 9:
			to_preset(idx)


## A preset view; not one of an island nobody has been to (FOG1).
func to_preset(i: int) -> void:
	var isle := int(presets[i].get("isle", -1))
	if isle < 0 or not isle_open.is_valid() or isle_open.call(isle):
		set_view(presets[i])


## N33: the next island on the round (`by` 1 or -1) that is open to look at; the same one if there is no other.
static func next_isle(now: int, by: int, n: int, open: Callable) -> int:
	for k in range(1, n + 1):
		var i := posmod(now + by * k, n)
		if not open.is_valid() or open.call(i):
			return i
	return now


func _process(dt: float) -> void:
	var mv := Vector3.ZERO
	var turn := 0.0
	var tilt := 0.0
	if not (Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META)):
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			mv.z -= 1
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			mv.z += 1
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			mv.x -= 1
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			mv.x += 1
		if Input.is_key_pressed(KEY_Q):
			turn += 1
		if Input.is_key_pressed(KEY_E):
			turn -= 1
		if Input.is_key_pressed(KEY_R):
			tilt -= 1
		if Input.is_key_pressed(KEY_F):
			tilt += 1
	if led != null:                                            # DAY1
		if mv == Vector3.ZERO:
			if turn != 0.0 or tilt != 0.0:
				led.turn(turn * dt * 1.5, tilt * dt * 0.9)
			return
		led.let_go()
	if mv != Vector3.ZERO or turn != 0.0 or tilt != 0.0:
		_take_over()
		target += Basis(Vector3.UP, yaw) * mv.normalized() * dt * dist * 0.75
		yaw += turn * dt * 1.5
		pitch += tilt * dt * 0.9
		_apply()
	# ease towards where the camera is heading
	var k := 1.0 - exp(-EASE * dt)
	if cur_target.distance_to(target) > 0.001 or absf(cur_yaw - yaw) > 0.0002 or absf(cur_pitch - pitch) > 0.0002 or absf(cur_dist - dist) > 0.001:
		cur_target = cur_target.lerp(target, k)
		cur_yaw = lerpf(cur_yaw, yaw, k)
		cur_pitch = lerpf(cur_pitch, pitch, k)
		cur_dist = lerpf(cur_dist, dist, k)
		_place()
