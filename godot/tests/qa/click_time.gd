## HOW TO USE (kept as .txt so that the game does not load it; made in a chat, 28 Dec 2026, on v1.490)
## 1. Copy this file to godot/tests/qa/click_time.gd in a working copy.
## 2. Make the test town, about 4 minutes (52 houses, saved in slot 9; it overwrites that slot, so point XDG_DATA_HOME at an empty folder first):
##      godot --headless --path godot -- --play --freshstart --freshold --pdsave=9
## 3. Run it, about 2 minutes:
##      godot --headless --path godot -- --play --plotdraw --askplots --qasave=9 --qa=res://tests/qa/click_time.gd
##    Lines that begin with CT are the results, CTV is each click.
## It places a flight at a piazza, a road and a terrace, 6 rounds, and takes it away again. "whole" = f.refresh(false), as v1.490 does. "parts" = f.refresh(false, true).
## Results: claude/next-run-sheet.md, "What Claude measured".
## Limits: stairs only, no ramps. Times only: it does not check that both ways end in the same town. It calls Own.add and refresh itself, not a real click.
## It sets f.spread = true, because scripted runs have it off and then all is drawn at once.

extends "res://tests/qa/own_stairs.gd"
## scratch, not for the repo: how long the game stands still for a stairs click, as now (whole) and with the rules' part spread (parts)
func run(m_) -> void:
	m = m_
	f = m.field
	P = m.play("play_test")
	await frames(12)
	m.get_viewport().disable_3d = true
	f.finish_steps()
	await frames(30)
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 600
	print("CT families houses ", f.plots.houses.size(), " spread ", f.spread)
	f.spread = true
	f.stairs().patience_ms = 1000.0
	f.stairs().on = true
	var spots := []
	for kind in ["pad", "lane", "terrace"]:
		for e in places(kind, 2): spots.append([kind, e])
	FreezeLog.fine_on = true
	var res := {"whole": [], "parts": []}
	var worst_after := {"whole": [], "parts": []}
	var fine := {"whole": {}, "parts": {}}
	var spread_n := []
	for round_ in 1:
		for s in spots:
			for mode in (["whole", "parts"] if (round_ + spots.find(s)) % 2 == 0 else ["parts", "whole"]):
				f.finish_steps()
				for i in 20: await m.get_tree().process_frame
				var e: Array = s[1]
				var F := look_at_spot(e[0] + (e[1] as Vector2) * (0.1 if s[0] != "terrace" else 0.0))
				if F.is_empty() or F.has("why") or F.has("own"):
					continue
				FreezeLog.fine_parts = {}
				var S = f.stairs()
				var book: Dictionary = Towns.book(F.town)
				var t0 := Time.get_ticks_usec()
				var mm := {"on": F.on, "at": F.land.at if F.has("land") else F.top, "in": F.way, "stone": 0, "parts": {}, "town": int(F.town)}
				if F.has("land"): mm["out"] = F.land.out
				S.Own.add(mm)
				f.refresh(false, mode == "parts")
				res[mode].append((Time.get_ticks_usec() - t0) / 1000.0)
				print('CTV ', mode, ' ', s[0], ' ', roundi(res[mode][-1]), " ", res["whole"].size() + res["parts"].size(), " ", str(FreezeLog.fine_parts) if res["whole"].size() + res["parts"].size() < 4 else "")
				var w := 0.0
				var n := 0
				while n < 400:
					var t1 := Time.get_ticks_usec()
					await m.get_tree().process_frame
					w = maxf(w, (Time.get_ticks_usec() - t1) / 1000.0)
					n += 1
					if f._steps.is_empty() and n > 3: break
				worst_after[mode].append(w)
				if mode == "parts": spread_n.append(n)
				for k in FreezeLog.fine_parts:
					fine[mode][k] = fine[mode].get(k, 0.0) + FreezeLog.fine_parts[k] / 1000.0
				S.Own.drop(mm)
				f.refresh(false)
				f.finish_steps()
	for mode in res:
		var a: Array = res[mode]; a.sort()
		var b: Array = worst_after[mode]; b.sort()
		print("CT %s: clicks %d | the click: half under %.0f, longest %.0f | longest picture after: half under %.0f, longest %.0f" % [mode, a.size(), a[a.size() / 2], a[-1], b[b.size() / 2], b[-1]])
		var ks: Array = fine[mode].keys()
		ks.sort_custom(func(x, y): return fine[mode][x] > fine[mode][y])
		for k in ks.slice(0, 16): print("CT    %s: %.1f ms a click" % [k, fine[mode][k] / a.size()])
	print("CT pictures it is spread over: ", spread_n)
	m.get_tree().quit()
