extends SceneTree
## SMOOTH1: the freeze log's sums (scripts/freeze_log.gd): the usual picture, the slowest 5%, the stops; loads and pictures behind another window are not counted; what counting costs.

var bad := 0
var n := 0


func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("  FAILED: " + what)


func _initialize() -> void:
	FreezeLog.ready()
	FreezeLog.on = true
	FreezeLog._causes = {}
	for i in 940:                                              # 94 in 100 at 40 ms, 5 at 60, 1 at 150
		FreezeLog._count(40.2, "slow")
	for i in 50:
		FreezeLog._count(60.2, "slow")
	for i in 10:
		FreezeLog._count(150.0, "slow")
	FreezeLog._count(20.0, "fastest")
	var o: Dictionary = FreezeLog._of.slow
	ok(o.n == 1000 and o.stops == 10 and is_equal_approx(o.worst, 150.0), "all counted, ten stops, the longest")
	ok(absf(FreezeLog.under(o.boxes, o.n, 0.5) - 40.2) <= 0.5 and absf(FreezeLog.under(o.boxes, o.n, 0.95) - 60.2) <= 0.5, "the usual picture and the slowest 5%")
	ok(FreezeLog._of.fastest.n == 1 and FreezeLog._frames == 1001 and FreezeLog._minute_stops == 10, "each speed for itself, the minute over all")
	ok(FreezeLog.slowest_now() == 17, "the counter's second number: the last 600 pictures (%d)" % FreezeLog.slowest_now())
	FreezeLog._causes = {"a load": 3}
	FreezeLog._count(45000.0, "slow")
	FreezeLog._causes = {}
	FreezeLog.away = true
	FreezeLog._count(500.0, "slow")
	FreezeLog.away = false
	ok(o.n == 1000 and FreezeLog._loading_ms == 45000.0, "a load is told apart, another window in front is left out")
	FreezeLog._count(9000.0, "paused")
	ok(FreezeLog._of.paused.boxes[FreezeLog.BOXES - 1] == 1, "a very long one lies in the last box")
	FreezeLog._lines = PackedStringArray()
	FreezeLog._made_of = {"fishing boats": [3, 400.0], "yards (a family arriving)": [2, 900.0]}
	FreezeLog.sum("test")
	var L := FreezeLog._lines
	for l in L:
		print("  " + l)
	ok(L.size() == 4 and L[0].contains("1x") and L[0].contains("stops over 100 ms: 10") and L[1].contains("10x") and L[3].find("yards") < L[3].find("fishing"), "a line for each speed, and what the stops were made of, longest first")
	ok(FreezeLog._of.is_empty() and FreezeLog.slowest_now() == 0, "then it begins again")
	FreezeLog.sum("test")
	ok(FreezeLog._lines.size() == 4, "nothing played, no sum")
	FreezeLog._version = "test"
	FreezeLog._count(40.0, "slow")
	FreezeLog.loaded()
	ok(FreezeLog._lines.size() == 5 and FreezeLog._of.is_empty() and FreezeLog._frames == 0 and FreezeLog._minute_stops == 0, "another town loaded, or a new game: the town that is left gets its sum, and the next begins at nothing")
	FreezeLog._causes = {"a new game": 3}
	FreezeLog._count(9000.0, "slow")
	FreezeLog._causes = {}
	ok(FreezeLog._of.is_empty(), "making a new game is a load, not a stop")
	var t := Time.get_ticks_usec()
	for i in 20000:
		FreezeLog._count(40.0, "slow")
	var each := (Time.get_ticks_usec() - t) / 20000.0
	t = Time.get_ticks_usec()
	FreezeLog.how_smooth(FreezeLog._boxes, FreezeLog._frames, 0)
	print("Smooth: counting a picture takes %.2f thousandths of a ms, the minute's line %.2f ms" % [each, (Time.get_ticks_usec() - t) / 1000.0])
	ok(each < 50.0, "counting costs nothing to speak of")
	FreezeLog._lines = PackedStringArray()
	print("Smooth: %d checks, %d failed" % [n, bad])
	quit(0 if bad == 0 else 1)
