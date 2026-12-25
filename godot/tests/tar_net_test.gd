extends SceneTree
## T3-net: the rules of the tartana's net (scripts/tar_net.gd): it begins only if it can be ended in time, stands still on pause, and what the men's hands do fits.
##   godot --headless --path godot -s tests/tar_net_test.gd

var n := 0
var bad := 0

func ok(what: String, yes: bool) -> void:
	n += 1
	if not yes:
		bad += 1
		print("FAILED: ", what)


func _init() -> void:
	TarNet.ready()
	var C := TarNet.C
	for left: float in [10.0, 40.0, 52.0, 55.0, 58.0, 62.0, 66.0, 75.0, 90.0]:
		var N := TarNet.new()
		var t := 0.0
		var most := 0.0
		var began := false
		var done := -1.0
		while t < left:
			var was := N.at
			N.go(left - t, 0.05)
			if N.busy():
				began = true
				if was > TarNet.NONE:
					most = maxf(most, (N.at - was) / 0.05)
			elif began and done < 0.0:
				done = t
				break
			t += 0.05
		ok("%d s: it is over before the boat turns" % left, not began or (done > 0.0 and done <= left - float(TarNet.cfg.when.spare) + 0.2))
		ok("%d s: with 62 s and more there is a net, with 40 and less there is none" % left, began if left >= 62.0 else (not began if left <= 40.0 else true))
		ok("%d s: nothing is hurried" % left, most <= maxf(float(TarNet.cfg.when.fastest), (float(C.back) - float(C.drift)) / float(TarNet.cfg.when.least_drift)) + 0.01)
	var P := TarNet.new()
	P.go(80.0, 0.05)
	P.go(80.0, 0.05)
	var a := P.at
	P.go(80.0, 0.0)
	ok("on pause it stands still", P.at == a)
	var Q := TarNet.new()
	Q.go(80.0, 0.05, false)
	ok("no room, no net", not Q.busy())
	for k in 2:                                                 # from one clip to the next only where the two join
		var was: Array = TarNet.man(k, -3.0)
		var t := -3.0
		while t < float(C.last):
			t += 0.01
			var w := TarNet.man(k, t)
			if w[0] != was[0]:
				var joins := {"net_rest": [0.0, 5.0], "to_net": [0.0, 1.5], "net": [0.0, 2.25], "from_net": [0.0, 1.5]}
				if w[0] == "net" or was[0] == "net":
					var x: float = w[1] if w[0] == "net" else was[1]
					ok("man %d at %.2f s: %s to %s where a round begins (%.2f)" % [k, t, was[0], w[0], x], minf(x, 2.25 - x) < 0.04)
			was = w
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
