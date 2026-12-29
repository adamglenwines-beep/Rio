class_name LastActs
extends RefCounted
## FR1 (28 Dec 2026): what the player did in the last ten minutes or so, each with the day, the hour and the place. Kept in memory only, for a fault
## report (fault_report.gd); never saved with the town. A list to read, not a replay. One line where he does something: LastActs.did("built a pier", at).

static var list := []                     # [real time in ms, day, seconds since dawn, what, where on the map or null], the oldest first
static var minutes := 10.0                # (data/fault_report.json)
static var most := 600


static func did(what: String, at = null) -> void:
	var now := Time.get_ticks_msec()
	list.append([now, Records.today, Coin.clock, what, at])
	while list.size() > most or now - int(list[0][0]) > minutes * 60000.0:
		list.pop_front()


## The list as lines to read: how long ago (minutes:seconds), the day and hour in the game, where, what.
static func lines() -> PackedStringArray:
	var out := PackedStringArray()
	var now := Time.get_ticks_msec()
	for a in list:
		var ago := (now - int(a[0])) / 1000
		if ago > minutes * 60.0:
			continue
		var h := Coin.hour(clampf(float(a[2]) / GameClock.day(), 0.0, 1.0))
		out.append("%2d:%02d ago | day %d, %02d:%02d | %s | %s" % [ago / 60, ago % 60, int(a[1]), int(h) % 24, int(fmod(h, 1.0) * 60.0),
			"%.1f, %.1f" % [a[4].x, a[4].y] if a[4] is Vector2 else "-", str(a[3])])
	return out
