class_name LessPainting
extends RefCounted
## V2 (25 Dec 2026): less painting where it cannot be seen. Sums only; main.gd does what they say. Numbers: data/less_painting.json.

static var cfg := {}
static var on := true


static func ready() -> void:
	if not cfg.is_empty():
		return
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/less_painting.json"))
	on = not "--allpainting" in OS.get_cmdline_user_args()


## How far from the camera the nearest things in the picture are, in metres (straight ahead, as the graphics card counts it): the ground at the
## lower edge of the picture, with roofs on it. height: the camera above that ground; down: how far it looks down; fov: the picture's height; both in radians.
static func nearest(height: float, down: float, fov: float) -> float:
	ready()
	var h := maxf(height - float(cfg.corner.roofs), 0.0)
	var edge := down + fov * 0.5                               # the lower edge of the picture looks down this far
	if edge <= 0.01:
		return 1.0e6                                          # it looks up: no ground in the picture
	return h / sin(minf(edge, PI - 0.01)) * cos(fov * 0.5)


## How much of the soft dark in corners is left: 1 = all of it, 0 = it cannot be seen any more. dist: from the camera to the spot it looks at; near: nearest().
static func corner_share(dist: float, near: float) -> float:
	ready()
	var C: Dictionary = cfg.corner
	return maxf(1.0 - smoothstep(float(C.dist.from), float(C.dist.to), dist), 1.0 - smoothstep(float(C.near.from), float(C.near.to), near)) if on and C.on else 1.0


## When a thing is painted: 0 first (main.gd gives it to the materials as render_priority).
static func order(what: String) -> int:
	ready()
	return int(cfg.order[what]) if on and cfg.order.on else 0


## How far the hour moves before the sky's light is worked out anew while no sky is in the picture. 0 = every time, as before: when the sun is low, too.
static func sky_step(hour: float) -> float:
	ready()
	return float(cfg.sky.every_hours) if on and cfg.sky.on and absf(sin((hour - 6.0) / 12.0 * PI)) > float(cfg.sky.high_sun) else 0.0


## Is there sky in a picture that looks down this far (both in radians)?
static func sky_in(down: float, fov: float) -> bool:
	ready()
	return down < fov * 0.5 + deg_to_rad(float(cfg.sky.spare))


## HI1 (28 Dec 2026): the sides of what the camera sees; empty = not to be used. The sea asks each boat it is told of at every dot (its hull keeps the water out, its shadow lies on the floor): so it is only told of those in view.
static func view_planes(cam: Camera3D) -> Array[Plane]:
	ready()
	return cam.get_frustum() if cam != null and on and bool(cfg.boats.on) else ([] as Array[Plane])


## Is a ball of `r` metres round `at` wholly out of the picture?
static func outside(planes: Array[Plane], at: Vector3, r: float) -> bool:
	for p in planes:
		if p.distance_to(at) > r:
			return true
	return false
