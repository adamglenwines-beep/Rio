class_name SunReach
extends RefCounted
## V4 (25 Dec 2026): how far the shadows of the sun and the moon reach, by how far the camera is up and how it looks down. Sums only, nothing is
## drawn here: main.gd hands the answer to its two lights. Numbers: data/sun_shadows.json. Switch: StoneRun "shadows", start word --oldshadows.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/sun_shadows.json"))


static func on() -> bool:
	return StoneRun.on("shadows")


## The nearest (x) and the farthest (y) ground in the picture, in metres straight ahead of the camera (as the graphics card counts depth).
## dist: from the camera to the spot it looks at; down: how far it looks down; fov: how much it sees from top to bottom (both in radians);
## ground: how high the spot lies above the sea.
static func seen(dist: float, down: float, fov: float, ground := 0.0) -> Vector2:
	ready()
	var up := dist * sin(maxf(down, 0.0))
	var half := fov * 0.5
	var low := minf(down + half, PI - 0.05)                    # the lower edge of the picture looks down this far
	var near := 0.0
	if low > 0.02:
		near = maxf(up - float(cfg.near.roofs), 0.0) / sin(low) * cos(half)
	var most := minf(dist * float(cfg.far.most), float(cfg.far.end))
	var far := most
	if down - half > 0.02:                                     # else there is sky in the picture: no end to it
		far = (up + maxf(ground, 0.0) * float(cfg.far.sea)) / sin(minf(down - half, PI * 0.5)) * cos(half) * float(cfg.far.spare)
	far = maxf(minf(far, most), dist * 1.05)
	return Vector2(minf(near, dist), far)


## The step of the reach at or above what is wanted; `now` (the reach in use, 0 = none) is kept while it still does.
static func stepped(want: float, now: float) -> float:
	ready()
	var s := float(cfg.step.size)
	if now >= want and want > now / s / (1.0 + (s - 1.0) * float(cfg.step.back)):
		return now
	return pow(s, ceilf(log(want) / log(s) - 0.0001))


## As it was before V4, at any height: four rings out to 110 m. Close by it still is.
static func close_plan() -> Dictionary:
	ready()
	var base := float(cfg.close.reach)
	var R: Array = cfg.close.rings
	return {"reach": base, "rings": [float(R[0]) / base, float(R[1]) / base, float(R[2]) / base], "one": false, "soft": 1.0, "lift_sun": 1.0, "lift_moon": 1.0, "fade": 0.8, "no_thin": false}


## What the lights should do: {"reach": metres, "rings": [three shares of the reach] (empty = one map for all), "one": bool, "soft": share of the soft
## edge, "lift_sun", "lift_moon": share of the lift, "fade": where the reach begins to grow faint}. was: the last answer ({} = none yet).
static func plan(dist: float, down: float, fov: float, ground := 0.0, was := {}) -> Dictionary:
	ready()
	var C: Dictionary = cfg.close
	var R: Array = C.rings
	var base := float(C.reach)
	var part := smoothstep(float(C.from), float(C.to), dist)       # 0 = as it was close by, 1 = the rule for further off
	if part <= 0.0:
		return close_plan()
	var s := seen(dist, down, fov, ground)
	var before := float(was.get("reach", 0.0))
	var once := bool(was.get("one", false))
	var near := maxf(s.x * part, 0.1)
	var one: bool = dist > float(cfg.one_map.from) and s.y < near * float(cfg.one_map.over if once else cfg.one_map.under)
	# one map ends where the picture does, which may be nearer than the old 110 m; four rings never end sooner
	var reach := stepped(s.y, before if once else 0.0) if one else maxf(stepped(lerpf(base, maxf(s.y, base), part), 0.0 if once else before), base)
	var less := minf(base / reach, 1.0)                        # the engine lifts by the length of the whole map: longer map, smaller number
	var out := {"reach": reach, "rings": [], "one": one, "soft": lerpf(1.0, float(cfg.edge.soft), part), "fade": lerpf(0.8, float(cfg.far.fade), part),
		"lift_sun": lerpf(1.0, float(cfg.edge.lift_sun), part) * less, "lift_moon": lerpf(1.0, float(cfg.edge.lift_moon), part) * less, "no_thin": dist > float(cfg.thin.from)}
	if one:
		return out
	var first := clampf(near * float(cfg.near.spare), float(R[0]), reach * 0.6)
	# the third ring ends just behind the spot he looks at, so that the middle of the picture is never coarser than it was; the second lies between
	var share := log(float(R[2]) / float(R[0])) / log(base / float(R[0]))
	var third := minf(first * pow(reach / first, share), maxf(float(R[2]), dist * float(cfg.near.middle)))
	third = maxf(third, first * 1.1)
	var second := first * pow(third / first, log(float(R[1]) / float(R[0])) / log(float(R[2]) / float(R[0])))
	out.rings = [first / reach, second / reach, third / reach]
	return out


const THIN := 2                                            # the layer (a bit) of thin parts: seen by every camera and lit by every light, but not every shadow asks for it

## A part of a house as it is built: is it thin (data/sun_shadows.json thin)? Then its layer is its own, so that the lights can leave it out with one word.
static func sort_part(part: MeshInstance3D) -> void:
	ready()
	var b := part.mesh.get_aabb().size * part.transform.basis.get_scale().abs()
	var sides := [b.x, b.y, b.z]
	sides.sort()
	if sides[1] < float(cfg.thin.under):
		part.layers = THIN


## Hand a plan to one light. blur and lift: what the hour and the light ask for close by.
static func give(light: DirectionalLight3D, p: Dictionary, blur: float, lift: float) -> void:
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if p.one else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	light.directional_shadow_max_distance = p.reach
	light.directional_shadow_fade_start = p.fade
	if not p.one:
		light.directional_shadow_split_1 = p.rings[0]
		light.directional_shadow_split_2 = p.rings[1]
		light.directional_shadow_split_3 = p.rings[2]
	light.shadow_caster_mask = 0xFFFFFFFF & ~THIN if p.no_thin else 0xFFFFFFFF
	light.shadow_blur = blur * float(p.soft)
	light.shadow_bias = lift
