class_name WhyFacts
extends RefCounted
## WHY1 (29 Dec 2026): gathers what the game already keeps about one town, for the finder of the first cause (first_cause.gd). Nothing is worked out here and nothing is copied: only when somebody asks.
##   var C := WhyFacts.of(field, tid)        # one town, now; good for as many questions as one likes in the same moment
##   FirstCause.of(C, fam, need)              # why this family goes without
##   FirstCause.town(C)                       # what holds back the most families


static func of(f: PlotField, tid: int) -> Dictionary:
	var days: Array = Records.days.get(tid, [])
	var C := {"tid": tid, "book": Towns.book(tid), "work": f.trade_by.get(tid, {}), "T": LiveFish.towns.get(tid, {}), "fams": f.fams_by.get(tid, []), "houses": {}, "services": [],
		"waits": CarryNow.waits_of(tid), "day": days[-1] if not days.is_empty() else {}, "days": days.size(), "routes": []}
	for h in f.plots.houses:
		if str(h.get("kind", "")) != "annex" and int(h.get("town", 0)) == tid:
			C.houses[f.house_id(h)] = {"at": h.m, "use": str(h.get("use", "home"))}
	for i in f.services.size():                              # (in the order in which the day's sum numbers them)
		var s: Dictionary = f.services[i]
		if int(s.get("town", 0)) == tid:
			C.services.append({"no": i, "kind": str(s.kind), "at": s.at, "site": s.has("site")})
	for r in Routes.list:
		if int(r.to) == tid:
			C.routes.append(r)
	return C
