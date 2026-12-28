class_name Berthing
extends RefCounted
## Y2 (26 Dec 2026): how long a fishing boat takes to berth, and that no fish comes ashore before it has. Rules only: nothing here draws. Numbers: data/berthing.json.
## A house's boat ARRIVES at the hour that was the hour of its landing until now; its catch lands seconds(kind) later. The town's rule (LiveFish, the landings made in
## field_daily.gd) and the drawing (FishingDay, BeachHaul) both ask here, so they cannot disagree, whatever the game's speed and whoever looks.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/berthing.json"))
		cfg.fade["on"] = not OS.get_cmdline_user_args().has(str(cfg.fade.off))   # Y8


## What kind of place that is ("pier" (also a dock), "quay", "ramp", "beach", "buoy"), for a place of the harbour master's; "" = none.
static func kind(sp: Dictionary) -> String:
	match str(sp.get("how", "")):
		"deck":
			return "quay" if str((sp.get("id", {}) as Dictionary).get("host", "")).begins_with("quay") else "pier"
		"ramp", "beach", "buoy":
			return str(sp.how)
	return ""


## The same for the places of the old map (field_harbour.gd _live_park), which has no harbour master.
static func old_kind(park: String) -> String:
	return {"berth": "pier", "ramp": "ramp", "anchor": "buoy"}.get(park, "")


## Seconds from the boat's arrival until its fish is ashore.
static func seconds(kind_: String) -> float:
	ready()
	return float((cfg.seconds as Dictionary).get(kind_, 0.0)) if kind_ != "" else 0.0


## Seconds from the arrival of a house's first boat until its fish is ashore: the catch of all its boats lands in one, so the last of them must have berthed.
## kinds: the place of each boat, the first one first; each comes in `apart` seconds before the one before it.
static func wait(kinds: Array, apart: float) -> float:
	var s := 0.0
	for i in kinds.size():
		s = maxf(s, seconds(str(kinds[i])) - apart * i)
	return s


## The hour of the island's clock at which that catch lands. hour: when the boat arrives.
static func ashore(hour: float, wait_: float) -> float:
	return hour if wait_ <= 0.0 else NewTime.hour_at(NewTime.real_at(hour) + wait_)


## The line for the Build menu's tip of a thing to build, or "".
static func words(service: String) -> String:
	ready()
	var k: String = {"dock": "pier", "pier": "pier", "quay": "quay", "slipway": "ramp", "beach": "beach"}.get(service, "")
	if k == "":
		return ""
	var t := str(cfg.words[k])
	match t.count("%s"):
		1:
			return t % _num(seconds(k))
		2:
			return t % [_num(seconds(k)), _num(seconds("beach"))]
	return t


static func _num(s: float) -> String:
	return str(int(s)) if is_equal_approx(s, roundf(s)) else "%.1f" % s
