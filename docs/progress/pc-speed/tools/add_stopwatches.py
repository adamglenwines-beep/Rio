"""Measuring only, in the speed-test copy: stop-watches for question 3 and a timing script (--speedprobe).
Nothing here changes how the game plays. Run from rio-test/godot/scripts."""
import re

def patch(path, pairs):
    s = open(path, encoding="utf-8").read()
    for old, new in pairs:
        n = s.count(old)
        assert n == 1, (path, old[:60], n)
        s = s.replace(old, new)
    open(path, "w", encoding="utf-8", newline="\n").write(s)

# --- freeze_log.gd: call counts beside the parts
patch("freeze_log.gd", [
("static var recent := PackedStringArray()",
 "static var recent := PackedStringArray()\nstatic var counts := {}           # PC speed test: how many times each stop-watch ran\n\n\nstatic func count(name: String) -> void:\n\tcounts[name] = int(counts.get(name, 0)) + 1"),
])

# --- households.gd: evaluate and house_efforts
patch("households.gd", [
("func evaluate(town: Dictionary) -> Array:\n\tvar eff := house_efforts(town)\n",
 "func evaluate(town: Dictionary) -> Array:\n\tvar _q0 := Time.get_ticks_usec()\n\tFreezeLog.count(\"Q3 Households.evaluate\")\n\tvar eff := house_efforts(town)\n\t_q0 = FreezeLog.part(\"Q3 house_efforts (in evaluate)\", _q0)\n"),
("\t\t\tout.append({\"house\": h.id, \"floor\": f, \"level\": level, \"needs\": needs, \"met\": met, \"of\": L.needs.size(),\n\t\t\t\t\"wealth\": wealth, \"band\": band_of(wealth)})\n\treturn out\n",
 "\t\t\tout.append({\"house\": h.id, \"floor\": f, \"level\": level, \"needs\": needs, \"met\": met, \"of\": L.needs.size(),\n\t\t\t\t\"wealth\": wealth, \"band\": band_of(wealth)})\n\tFreezeLog.part(\"Q3 evaluate, the rest\", _q0)\n\treturn out\n"),
])

# --- plot_field.gd
pf = "plot_field.gd"
s = open(pf, encoding="utf-8").read()
s = s.replace(
"""			var w := Trades.work({"lanes": town.lanes,""",
"""			var _qw := Time.get_ticks_usec()
			var w := Trades.work({"lanes": town.lanes,""", 1)
# close the Trades.work timer on the line after the call (the call is one long line)
lines = s.split("\n")
for i, ln in enumerate(lines):
    if ln.startswith("\t\t\tvar w := Trades.work({\"lanes\": town.lanes,"):
        lines.insert(i + 1, "\t\t\tFreezeLog.part(\"Q3 Trades.work town %d\" % tid, _qw)")
        break
else:
    raise SystemExit("Trades.work line not found")
s = "\n".join(lines)
pairs = [
("\n\t\t\t\t_live_join(tid, w)\n",
 "\n\t\t\t\tvar _ql := Time.get_ticks_usec()\n\t\t\t\t_live_join(tid, w)\n\t\t\t\tFreezeLog.part(\"Q3 live fish join\", _ql)\n"),
("\tUpgrades.begin()                                         # M6: who is ready is worked out afresh\n\tvar fams := households.step(town)\n\tUpgrades.end()",
 "\tvar _qs := Time.get_ticks_usec()\n\tUpgrades.begin()                                         # M6: who is ready is worked out afresh\n\tvar fams := households.step(town)\n\tUpgrades.end()\n\t_qs = FreezeLog.part(\"Q3 households.step (both evaluates)\", _qs)\n\t_works_after()\n\t_qs = FreezeLog.part(\"Q3 _works_after\", _qs)"),
("\t_draw_ready_marks()                                      # M6\n",
 "\tFreezeLog.part(\"Q3 after step: sums, approval, levels, goals\", _qs)\n\tvar _qm := Time.get_ticks_usec()\n\t_draw_ready_marks()                                      # M6\n\tFreezeLog.part(\"Q3 _draw_ready_marks\", _qm)\n"),
("\t\tvar settled := Play.settle(usable,",
 "\t\tvar _qp := Time.get_ticks_usec()\n\t\tvar settled := Play.settle(usable,"),
("\t_draw_boats()\n\t_draw_works()                                            # U1\n\tservices_changed()\n",
 "\tvar _qb := Time.get_ticks_usec()\n\t_draw_boats()\n\t_qb = FreezeLog.part(\"Q3 buildings: _draw_boats\", _qb)\n\t_draw_works()                                            # U1\n\t_qb = FreezeLog.part(\"Q3 buildings: _draw_works\", _qb)\n\tservices_changed()\n\tFreezeLog.part(\"Q3 buildings: services_changed\", _qb)\n"),
("\tif after_refresh.is_valid():\n\t\tafter_refresh.call()\n",
 "\tvar _qa := Time.get_ticks_usec()\n\tif after_refresh.is_valid():\n\t\tafter_refresh.call()\n\tFreezeLog.part(\"Q3 after_refresh (ground plants, terraces, crags, trees)\", _qa)\n"),
]
for old, new in pairs:
    n = s.count(old)
    assert n == 1, (old[:70], n)
    s = s.replace(old, new)
# Play.settle: close after its line (one long line)
lines = s.split("\n")
for i, ln in enumerate(lines):
    if ln.startswith("\t\tvar settled := Play.settle(usable,"):
        lines.insert(i + 1, "\t\tFreezeLog.part(\"Q3 Play.settle\", _qp)")
        break
s = "\n".join(lines)
# the panels: time each call of _households_panel and _status
for fn in ["_households_panel", "_status"]:
    m = re.search(r"\nfunc %s\(\) -> void:\n" % fn, s)
    assert m, fn
    s = s[:m.end()] + "\tvar _qq := Time.get_ticks_usec()\n\tFreezeLog.count(\"Q3 panel %s\")\n\t_%s_timed()\n\tFreezeLog.part(\"Q3 panel %s\", _qq)\n\n\nfunc _%s_timed() -> void:\n" % (fn, fn, fn, fn) + s[m.end():]
open(pf, "w", encoding="utf-8", newline="\n").write(s)

# --- main.gd: the timing script
mg = "main.gd"
s = open(mg, encoding="utf-8").read()
old = """		if arg == "--freezetest" and field:"""
new = """		if arg.begins_with("--speedprobe=") and field:       # PC speed test (measuring only)
			_speed_probe(arg.trim_prefix("--speedprobe="))
""" + old
assert s.count(old) == 1
s = s.replace(old, new)
old = """ and not " ".join(OS.get_cmdline_user_args()).contains("--pdsave"):"""
assert s.count(old) == 1
s = s.replace(old, """ and not " ".join(OS.get_cmdline_user_args()).contains("--pdsave") and not " ".join(OS.get_cmdline_user_args()).contains("--speedprobe="):""")
s += '''

## PC speed test (measuring only): --speedprobe=<slot or "fresh"> [--probedays=N] [--probeout=<file>]
## Loads the slot (never saves to it: autosave is switched off first), then times ordinary ends of day:
## the clock set just short of rent day and one normal small step, N times, with every stop-watch part.
func _speed_probe(slot: String) -> void:
	if Engine.has_meta("sp_busy"):
		return
	if slot != "fresh" and not Engine.has_meta("sp_loaded"):
		Engine.set_meta("sp_loaded", true)
		Play.cfg["autosave"] = false
		print("SPEED loading slot ", slot)
		field.load_game(slot)
		return
	Engine.set_meta("sp_busy", true)
	Play.cfg["autosave"] = false
	var days := 3
	var out_path := "user://speedprobe.txt"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--probedays="):
			days = int(a.trim_prefix("--probedays="))
		if a.begins_with("--probeout="):
			out_path = a.trim_prefix("--probeout=")
	for i in 90:
		await get_tree().process_frame
	var lines := PackedStringArray()
	var say := func(t: String) -> void:
		print("SPEED ", t)
		lines.append(t)
	var houses := field.plots.houses.filter(func(h): return h.kind != "annex").size()
	var lanes := field.plots.paths.size()
	var boats := 0
	for tid in Towns.ids():
		boats += int(field.boats_used(tid).size()) if field.has_method("boats_used") else 0
	say.call("how: %s | version %s | towns %d | families %d | houses %d | lanes %d | buildings %d | day %d | window %s" % [
		"headless" if DisplayServer.get_name() == "headless" else ("from the editor (F5)" if OS.has_feature("editor") or EngineDebugger.is_active() else "Godot program, own window"),
		VERSION, Towns.ids().size(), Play.families(), houses, lanes, field.services.size(), Records.today, DisplayServer.get_name()])
	for d in days:
		Coin.clock = float(Coin.cfg.rent.every_seconds) - 0.01
		FreezeLog._parts = {}
		FreezeLog.counts = {}
		FreezeLog._redraws = 0
		var t0 := Time.get_ticks_usec()
		field._play_tick(0.05)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var parts := PackedStringArray()
		var keys := FreezeLog._parts.keys()
		keys.sort_custom(func(a, b): return int(FreezeLog._parts[a]) > int(FreezeLog._parts[b]))
		for k in keys:
			parts.append("%s %.0f" % [k, float(FreezeLog._parts[k]) / 1000.0])
		say.call("end of day %d: %.0f ms, rebuilds %d | %s | counts %s" % [d + 1, ms, FreezeLog._redraws, ", ".join(parts), str(FreezeLog.counts)])
		for i in 120:
			await get_tree().process_frame
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f:
		f.store_string("\\n".join(lines) + "\\n")
		f.close()
	print("SPEED done, written to ", ProjectSettings.globalize_path(out_path))
	if not OS.get_cmdline_user_args().has("--probestay"):
		get_tree().quit()
'''
open(mg, "w", encoding="utf-8", newline="\n").write(s)
print("stop-watches added")
