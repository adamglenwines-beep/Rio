class_name TerraceWork
extends RefCounted
## N17 (27 Dec 2026, Adam: "Terraces are built stone by stone, and may be begun before the stone is there, as quays are"): how far a terrace wall that is
## being built is. Rules only, nothing is drawn here. What has come of its stone, and what of that is laid by now, is worked out as for a quay
## (scripts/harbour_site.gd: a site's share, laid()); here that share becomes metres along the wall. The stones are drawn by scripts/terrace_laying.gd,
## the ground is raised by Terraces.grow. Numbers: data/terraces.json build.
##
## The work goes along the wall from the end it was begun at. Each course is some metres ahead of the one above it, as masons leave it, and the
## ground is filled up behind it at the same pace.


static func cfg() -> Dictionary:
	return Terraces.cfg.build


## All of its stone is there: how the masons lay it, `was` (0 to 1) of it stood before.
static func last_part(w: Dictionary, was: float) -> Dictionary:
	var B := cfg()
	var long := float(w.len) - float(w.skip[0]) - float(w.skip[1])
	var old := Terraces.old_of(w)                              # TH1: a higher wall takes longer, and one that is made higher or lower only as long as the part that is new
	var much := absf(Terraces.high_of(w) - (0.0 if old.is_empty() else Terraces.high_of(old))) / Terraces.H
	return {"was": was, "t0": HarbourSite.now(), "secs": clampf(long * float(B.per_m) * much, float(B.whole_secs[0]), float(B.whole_secs[1])) * (1.0 - was)}


## Metres of the work from end to end: until the last stone of the top row and the last of the fill are in their place.
static func metres(w: Dictionary) -> float:
	return float(w.len) - float(w.skip[0]) - float(w.skip[1]) + float(cfg().behind) + Terraces.TAPER


## How far along the wall the masons are with a share of it.
static func front(w: Dictionary, share: float) -> float:
	return float(w.skip[0]) + share * metres(w)


## [how far they are now, how far when what came last came, how far with all that has come, metres in which one stone comes down].
static func now(w: Dictionary) -> Array:
	var L := HarbourSite.laid(w)
	var fall := maxf(float(L[2]) * metres(w) * float(cfg().settle), 0.05)
	return [front(w, lerpf(float(L[3]), float(L[1]), float(L[4]))) + fall * float(L[4]), front(w, float(L[3])), front(w, float(L[1])), fall]


## How much of its ground is to be raised by now (0 to 1), in steps of some decimetres: each step makes some pieces of the ground new.
static func raised(w: Dictionary) -> float:
	var N := now(w)
	var far := minf(float(N[0]), float(N[2])) - float(cfg().behind)
	var whole := float(w.len) + Terraces.TAPER
	if far >= metres(w) + float(w.skip[0]) - float(cfg().behind) - 0.01:
		return minf(0.999, far / whole)
	var step_ := float(cfg().ground_step)
	return clampf(floorf(far / step_) * step_ / whole, 0.0, 0.999)


## Is the last stone in its place?
static func done(w: Dictionary) -> bool:
	return w.has("laying") and not HarbourSite.still_laid(w)
