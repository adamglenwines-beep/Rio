extends SceneTree
## N41: the night sky (scripts/night_sky.gd, data/night_sky.json): when the stars come out, where the Milky Way stands, and that it all turns slowly, the way the sun goes.
##   godot --headless --path godot -s tests/night_sky_test.gd
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


## Where the bright heart stands at this hour, as a direction of the game.
func heart(h: float) -> Vector3:
	return NightSky.into_stars(NightSky.turned(h)).inverse() * Vector3.RIGHT


func due(h: float, night: float) -> Dictionary:
	var d := {"cloud_lit": Color.WHITE, "cloud_shade": Color.GRAY}
	NightSky.hour(d, h, night)
	return d


func _init() -> void:
	var tilt := 0.6747
	NightSky.ready(ShaderMaterial.new(), tilt)
	var M: Dictionary = NightSky.cfg.milky_way
	var a := heart(0.0)
	ok(absf(rad_to_deg(asin(a.y)) - float(M.heart_high)) < 0.01, "at midnight the heart is as high as the data say (%.2f)" % rad_to_deg(asin(a.y)))
	ok(absf(rad_to_deg(atan2(a.x, a.z)) - float(M.heart_way)) < 0.01, "and stands where the data say")
	# the band goes up to the left of someone who looks at the heart
	var up := NightSky.into_stars(0.0).inverse() * Vector3(cos(0.2), sin(0.2), 0.0)
	ok(up.y > a.y + 0.05 and up.dot(Vector3.UP.cross(a)) > 0.05, "the band climbs to the upper left")
	# from evening to morning: from east to west like the sun, in small even steps, midnight included
	ok(heart(4.0).x < heart(20.0).x and heart(4.0).y > heart(20.0).y, "in the south-east it moves to the south and up")
	for i in 120:
		var h := fposmod(18.0 + i * 0.1, 24.0)
		ok(rad_to_deg(heart(h).angle_to(heart(fposmod(h + 0.1, 24.0)))) < 0.2, "no jump at %.1f" % h)
	ok(heart(20.0).y > 0.0 and heart(5.0).y > 0.0, "the heart is above the sea all night")
	# by day nothing is changed; deep at night all of it is out
	var d := due(12.0, 0.0)
	ok(d.stars == 0.0 and d.night_blue == 0.0 and is_equal_approx(d.cloud_cover, 0.5) and is_equal_approx(d.cloud_thick, 0.88) and d.cloud_lit == Color.WHITE and d.cloud_shade == Color.GRAY, "by day the sky is as it was")
	ok(due(1.0, 1.0).stars == 1.0 and due(18.2, 0.4).stars == 0.0 and due(5.8, 0.4).stars == 0.0, "stars deep at night, none early in the evening or late in the morning")
	# the stars run after the clock softly, and come to rest
	NightSky.tick(1.0, 0.016)
	NightSky.tick(1.5, 0.016)
	ok(NightSky._turned < NightSky.turned(1.5) and NightSky._turned >= NightSky.turned(1.0), "they follow softly")
	for i in 900:
		NightSky.tick(1.5, 0.016)
	ok(absf(NightSky._turned - NightSky.turned(1.5)) < 1.0e-4, "and get there")
	print("Night sky: %d checks, %d failed" % [n, bad])
	quit(0 if bad == 0 else 1)
