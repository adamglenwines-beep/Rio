extends RefCounted
## SOUND1: what is heard where: goes round a saved town and writes down what PlaceSound finds and what comes out of the loudspeaker (the main bus), one file a place, for tools/sound/measure_tour.py.
##   xvfb-run -a godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 320x180 --fixed-fps 30 --write-movie <throwaway>.avi -- --play --plotdraw --askplots
##     --qasave=late --qa=res://tests/qa/place_sound.gd --into=<folder> [--only=harbour,night]     (the film itself is thrown away; its writer keeps sound and pictures in step, however slow the machine)
## --cost: no sound, only what it costs a picture, at each place.
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField
var P: PlacePlayer
var into := ""
var rec: AudioEffectRecord


func run(main) -> void:
	m = main
	f = m.field
	into = QA.arg("into")
	m.get_viewport().disable_3d = true
	for i in 40:
		await m.get_tree().process_frame
	P = f.game_ui.place_sounds
	P.music._rng.seed = 1
	P.music.quiet = 1.0e9                                      # (no music, unless a place asks for it)
	P.volume = float(P.cfg.volume)
	P.on = true
	rec = AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, rec)
	Growth.speed = "slow"
	# the time of the year this town is in is called summer, for the insects
	var Z: Dictionary = RealCarry.cfg.seasons
	while PlaceSound.season() != "Summer":
		(Z.names as Array).push_back((Z.names as Array).pop_front())
	var S := spots()
	print("Sound: places ", S)
	if S.has("no_church"):
		f.services.append({"kind": "chapel", "at": S.chapel, "y": m.cam.ground_h(S.chapel.x, S.chapel.y), "town": 0, "yaw": 0.0})
	# name, hour, seconds, where, distance, tilt
	var tour := [
		["harbour", 7.05, 16.0, S.harbour, 24.0, -22.0],         # harbour at dawn (the bell rings at 7:24)
		["open", 8.6, 12.0, S.open, 26.0, -25.0],
		["landing", 9.6, 16.0, S.landing, 30.0, -25.0],
		["market", 10.6, 16.0, S.market, 24.0, -32.0],
		["works", 11.2, 16.0, S.works, 22.0, -32.0],
		["noon", 11.9, 14.0, S.chapel, 60.0, -38.0],
		["trees", 13.5, 12.0, S.trees, 26.0, -32.0],
		["high", 14.5, 14.0, S.market, 420.0, -52.0],
		["zoom", 15.4, 16.0, S.harbour, 420.0, -52.0],
		["night", 21.6, 14.0, S.night, 24.0, -25.0],
		["music", 9.0, 26.0, S.harbour, 24.0, -22.0]]
	var only := QA.arg("only")
	if QA.has("cost"):
		for t in tour:
			await cost(t)
		m.get_tree().quit()
		return
	if QA.has("heights"):                                      # how loud each thing is from how far away
		for w in ["harbour", "open", "market"]:
			for d in [15, 24, 40, 60, 90, 130, 200, 300, 420, 700]:
				Coin.clock = NewTime.real_at(11.0)
				QA.look(m, Vector3(S[w].x, m.cam.ground_h(S[w].x, S[w].y), S[w].y), _yaw(S[w]), -38.0, d)
				for i in 3:
					await m.get_tree().process_frame
				P.rules.look_round(m.cam.cur_target, m.cam.global_position)
				var line := ""
				for k in ["cove", "open", "far", "wind", "people", "cicadas"]:
					if float(P.rules.level.get(k, 0.0)) > 0.004:
						line += "  %s %.2f = %.0f" % [k, P.rules.level[k], linear_to_db(P.rules.level[k] * P.volume * P.volume) + float(P.cfg.db) + float(P.cfg.mix[k].db) - 23.0]
				for s in P.rules.spots:
					line += "  (%s %.2f)" % [s.kind, s.near]
				print("Sound: %-8s from %3d m, ear %3d up:%s" % [w, d, int(P.rules.ear.y), line])
		m.get_tree().quit()
		return
	for t in tour:
		if only == "" or str(t[0]) in only.split(","):
			await one(t)
	if QA.has("closing"):
		print("Sound: closing with %d loops, %d spots" % [P.loops.size(), P.spots.size()])
	m.get_tree().quit()


func one(t: Array) -> void:
	var at: Vector2 = t[3]
	Coin.clock = NewTime.real_at(float(t[1]))
	QA.look(m, Vector3(at.x, m.cam.ground_h(at.x, at.y), at.y), _yaw(at), float(t[5]), float(t[4]))
	if t[0] == "works":
		_works(at)
	if t[0] == "music":
		P.music.quiet = 7.0
	for i in 150:                                              # five seconds to settle: what was heard before fades away
		await m.get_tree().process_frame
	rec.set_recording_active(true)
	var n := int(float(t[2]) * 30.0)
	var best := {}
	var most := 0
	for i in n:
		if t[0] == "zoom":                                     # four seconds high up, eight down to the harbour, four there
			var u := smoothstep(4.0, 12.0, i / 30.0)
			QA.look(m, Vector3(at.x, m.cam.ground_h(at.x, at.y), at.y), _yaw(at), lerpf(float(t[5]), -22.0, u), exp(lerpf(log(float(t[4])), log(24.0), u)))
		await m.get_tree().process_frame
		for k in P.rules.level:
			if not str(k).begins_with("_people"):
				best[k] = maxf(float(best.get(k, 0.0)), float(P.rules.level[k]))
		for s in P.rules.spots:
			best[s.kind] = maxf(float(best.get(s.kind, 0.0)), float(s.near))
		if not P.ringing.is_empty():
			best["bell"] = P.ringing.near
		most = maxi(most, P.find_children("*", "", true, false).size())
	rec.set_recording_active(false)
	if into != "":
		rec.get_recording().save_to_wav("%s/%s.wav" % [into, t[0]])
	var line := []
	for k in best:
		if float(best[k]) > 0.004:
			line.append("%s %.2f" % [k, best[k]])
	line.sort()
	print("Sound: %-8s %5.2f h  ear %3d m up  %s | players at most %d | %.0f us a picture" % [t[0], f.day_hour(), int(P.rules.ear.y), ", ".join(line), most, P.us])


## What it costs at this place: each part of the look round, and the playing.
func cost(t: Array) -> void:
	var at: Vector2 = t[3]
	Coin.clock = NewTime.real_at(float(t[1]))
	var y: float = m.cam.ground_h(at.x, at.y)
	QA.look(m, Vector3(at.x, y, at.y), _yaw(at), float(t[5]), float(t[4]))
	for i in 60:
		await m.get_tree().process_frame
	var R := P.rules
	var by := {}
	var sum := 0.0
	for i in PlaceSound.PARTS.size() * 20:
		var part: String = PlaceSound.PARTS[R._part]
		R.look(m.cam.cur_target, m.cam.global_position)
		by[part] = float(by.get(part, 0.0)) + R.us / 20.0
		sum += R.us
	var plays := 0.0
	var top := 0
	for i in 100:
		var t0 := Time.get_ticks_usec()
		P.step(0.0001, 1.0)
		var d := Time.get_ticks_usec() - t0
		plays += d / 100.0
		top = maxi(top, d)
	for k in by:
		by[k] = int(by[k])
	print("Sound: cost %-8s %.0f us a picture (looking %.0f, playing %.0f, the longest %d): %s" % [t[0], sum / (PlaceSound.PARTS.size() * 20.0) / int(P.cfg.every) + plays, sum / (PlaceSound.PARTS.size() * 20.0) / int(P.cfg.every), plays, top, by])


func _yaw(at: Vector2) -> float:                                # looking out to sea
	var d := Island.seaward(at.x, at.y)
	return rad_to_deg(atan2(-d.x, -d.y))


## A house near the middle is made bigger; it has all it needs.
func _works(at: Vector2) -> void:
	for h in f.plots.houses:
		if (h.m as Vector2).distance_to(at) < 0.5:
			BuildingWorks.start(PlotField.house_id(h), 2, 0, {}, 0, at)


func spots() -> Dictionary:
	var S := {}
	var well := Vector2.ZERO
	var most := -1
	for s in f.services:                                        # the piazza with the most stalls
		if Towns.has_piazza(str(s.kind)) and not s.has("site"):
			var n := f.services.filter(func(q): return Towns.is_stall(str(q.kind)) and (q.at as Vector2).distance_to(s.at) < Towns.radius_at(s.at) + 8.0).size()
			if n > most:
				most = n
				well = s.at
	S["market"] = well
	var near := func(ok: Callable) -> Vector2:
		var d := INF
		var out := well
		for s in f.services:
			if ok.call(s) and (s.at as Vector2).distance_to(well) < d:
				d = (s.at as Vector2).distance_to(well)
				out = s.at
		return out
	var dock: Vector2 = near.call(func(s): return str(s.kind) == "dock")
	S["harbour"] = dock
	S["landing"] = dock
	for tid in LiveFish.towns:
		for L in LiveFish.towns[tid].get("plan", {}).get("landings", []):
			if int(L.get("n", 0)) > 0 and (L.at as Vector2).distance_to(dock) < 150.0:
				S["landing"] = L.at
	var church: Vector2 = near.call(func(s): return PlaceSound.cfg.bell.kinds.has(str(s.kind)) and not s.has("site"))
	S["chapel"] = church if church != well else well + Vector2(18, 0)
	if church == well:
		S["no_church"] = true
	var R := PlaceSound.new(f)
	var open := -1.0
	for a in 90:                                                 # the most open shore
		var d := Vector2.from_angle(TAU * a / 90.0)
		for i in range(20, 190, 2):
			var p := d * i
			if Island.coast(p.x, p.y) > 0.0 and Island.coast((d * (i + 2)).x, (d * (i + 2)).y) <= 0.0:
				R.look_round(Vector3(p.x, 0, p.y), Vector3(p.x, 8, p.y))
				var o: float = R.level.get("_o", 0.0) + m.cam.ground_h(p.x - d.x * 8.0, p.y - d.y * 8.0) * 0.02
				if o > open:
					open = o
					S["open"] = p
				break
	var best := -1.0
	for h in f.plots.houses:                                     # a house away from the sea
		var c := Island.coast(h.m.x, h.m.y) - (h.m as Vector2).distance_to(well) * 0.3
		if c > best:
			best = c
			S["works"] = h.m
	S["night"] = S.works
	best = -1.0
	for x in range(-150, 150, 8):
		for z in range(-150, 150, 8):
			if Island.coast(x, z) > 25.0:
				R.at = Vector3(x, 0, z)
				for i in 1 if best >= 0.0 else 400:
					R._look_trees()
				var n := R._trees_near()
				if n > best:
					best = n
					S["trees"] = Vector2(x, z)
	return S
