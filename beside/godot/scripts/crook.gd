class_name Crook
extends RefCounted
## Bends a finished house so it stops looking ruler-drawn (v1.11): a slight lean, walls that
## undulate and spread at the foot, rounded corners, a ridge that sags and eaves that wave.
## Every point of the house goes through apply(), so windows, shutters and trim move with
## the wall they sit on. `k` is the strength: 0 = perfectly straight, 1 = normal.

var k := 1.0
var hw := 4.0            # half width and half depth of the house
var hd := 4.0
var hgt := 9.0           # wall height
var roof_h := 2.0        # height of the roof above the walls
var ridge_x := true      # which way the ridge runs
var lean := Vector2.ZERO # metres sideways per metre up (x and z)
var sag := 0.2           # how far the middle of the ridge drops (m)
var radius := 0.16       # corner rounding (m)
var wob := 0.045         # wall undulation (m)
var ph := PackedFloat32Array()


static func for_house(spec: Dictionary, hgt_: float, strength: float) -> Crook:
	var c := Crook.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1)) * 7919 + 13
	c.k = strength * float(spec.get("crook", 1.0))
	c.hw = spec.w * 0.5
	c.hd = spec.d * 0.5
	c.hgt = hgt_
	var pitch := deg_to_rad(spec.get("pitch", 23.0))
	var gable: bool = spec.get("roof", "hip") == "gable"
	c.ridge_x = (spec.w >= spec.d) and not gable
	var run: float = (c.hw + 0.45) if gable else (min(c.hw, c.hd) + float(spec.get("overhang", 0.55)))
	c.roof_h = max(0.5, run * tan(pitch))
	# taller, narrower houses lean a little more; never much across the width (neighbours touch)
	c.lean = Vector2(rng.randf_range(-0.008, 0.008), rng.randf_range(-0.03, 0.03)) * c.k
	c.sag = rng.randf_range(0.28, 0.5) * c.k * clampf((c.hw if c.ridge_x else c.hd) / 5.0, 0.4, 1.0)
	c.radius = 0.3 * c.k
	c.wob = rng.randf_range(0.085, 0.125) * c.k
	for i in 8:
		c.ph.append(rng.randf_range(0.0, TAU))
	return c


func apply(p: Vector3) -> Vector3:
	var x := p.x
	var y := p.y
	var z := p.z
	# rounded corners: the square corner region is squeezed onto a quarter circle
	var ax := absf(x) - (hw - radius)
	var az := absf(z) - (hd - radius)
	if ax > 0.0 and az > 0.0:
		var f := maxf(ax, az) / sqrt(ax * ax + az * az)
		# only the wall corner itself: fade out for things standing well clear of it
		f = lerpf(f, 1.0, clampf((maxf(ax, az) - radius) / (radius * 2.0 + 0.001), 0.0, 1.0))
		x = signf(x) * (hw - radius + ax * f)
		z = signf(z) * (hd - radius + az * f)
	var yy := maxf(y, 0.0)
	var t := clampf(yy / hgt, 0.0, 1.0)
	# walls lean in slightly as they rise and spread at the foot
	var off := (0.20 * (1.0 - t) * (1.0 - t) + 0.14 * exp(-yy * 1.2)) * k + wob
	x += x / hw * off
	z += z / hd * off
	# undulating walls
	var g := wob * (0.4 + 0.6 * smoothstep(0.0, 2.5, yy))
	x += g * (sin(y * 0.83 + ph[0]) * 0.55 + sin(p.z * 0.61 + y * 0.37 + ph[1]) * 0.6)
	z += g * (sin(y * 0.77 + ph[2]) * 0.55 + sin(p.x * 0.67 + y * 0.41 + ph[3]) * 0.6)
	# the whole house leans
	x += lean.x * yy
	z += lean.y * yy
	# roof: ridge sags in the middle, slopes dip, eaves and ridge wave
	if y > hgt - 0.6:
		var rt := smoothstep(hgt - 0.6, hgt + 0.3, y)
		var s := clampf(p.x / (hw + 0.5) if ridge_x else p.z / (hd + 0.5), -1.0, 1.0)
		var up := clampf((y - hgt) / roof_h, 0.0, 1.0)
		y -= sag * up * (1.0 - s * s)
		y -= 0.10 * k * sin(PI * up) * rt
		y += rt * 0.07 * k * (sin(p.x * 0.9 + ph[4]) + sin(p.z * 1.1 + ph[5]))
	return Vector3(x, y, z)
