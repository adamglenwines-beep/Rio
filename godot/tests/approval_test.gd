extends SceneTree
## Tests for approval (scripts/approval.gd, G6). Run from the repo root:
##   godot --headless --path godot -s tests/approval_test.gd

const A := preload("res://scripts/approval.gd")
const P := preload("res://scripts/play.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	A.ready()
	P.ready()
	var C: Dictionary = A.cfg
	var first := int(P.cfg.arrivals.first_families)
	# the score
	ok(int(A.score({"families": 0}).score) == int(C.base), "an empty town starts at the base")
	var none: Dictionary = A.score({"families": 10, "wealth": 0.0})
	var half: Dictionary = A.score({"families": 10, "wealth": 0.5, "faith_step": 1})
	var full: Dictionary = A.score({"families": 10, "wealth": 1.0, "faith_step": 1})
	ok(int(none.score) < int(half.score) and int(half.score) < int(full.score), "approval rises with needs met (%d, %d, %d)" % [int(none.score), int(half.score), int(full.score)])
	ok(int(half.score) == int(C.base), "half the needs met with a shrine is the base")
	var sum := 0
	for p in full.parts:
		sum += int(p.points)
	ok(sum == int(full.score), "the parts shown add up to the score")
	ok(int(A.score({"families": 10, "wealth": 1.0, "faith_step": 1, "foods": 3}).score) == int(full.score) + 2 * int(C.variety_each), "each extra kind of food adds")
	ok(int(A.score({"families": 10, "wealth": 1.0, "faith_step": 1, "foods": 9}).score) == int(full.score) + int(C.variety_most) * int(C.variety_each), "up to a limit")
	ok(int(A.score({"families": 10, "wealth": 0.5, "faith_step": 3}).score) > int(A.score({"families": 10, "wealth": 0.5, "faith_step": 2}).score) and int(A.score({"families": 10, "wealth": 0.5, "faith_step": 2}).score) > int(half.score) and int(A.score({"families": 10, "wealth": 0.5, "faith_step": 0}).score) < int(half.score), "a chapel pleases more than a shrine, a church more again; none at all displeases")
	ok(int(A.score({"families": 10, "wealth": 0.5, "faith_step": 1, "osteria": true}).score) == int(half.score) + int(C.osteria), "wine at the osteria adds")
	ok(int(A.score({"families": 10, "wealth": 0.5, "faith_step": 1, "waiting": 2}).score) == int(half.score) - 2 * int(C.waiting_each), "families with nowhere to live take away")
	ok(int(A.score({"families": 10, "wealth": 0.5, "faith_step": 1, "waiting": 99}).score) == int(half.score) - int(C.waiting_most), "up to a limit")
	ok(int(A.score({"families": 10, "wealth": 0.5, "faith_step": 1, "broke": true}).score) == int(half.score) - int(C.broke), "an empty purse takes away")
	ok(int(A.score({"families": 10, "wealth": 0.0, "waiting": 99, "broke": true}).score) >= 0 and int(A.score({"families": 10, "wealth": 1.0, "foods": 9, "faith_step": 3, "osteria": true}).score) <= 100, "the score stays between 0 and 100")
	# arrivals follow approval
	ok(is_equal_approx(A.rate(0, 0.0), 1.0) and is_equal_approx(A.rate(first - 1, 0.0), 1.0), "the first families come at the plain pace whatever the approval")
	ok(A.rate(first, float(C.stop_below) - 1.0) == 0.0 and A.arrival_seconds(first, float(C.stop_below) - 1.0, "slow") == 0.0, "under the stopping mark nobody comes")
	ok(is_equal_approx(A.rate(first, float(C.stop_below)), float(C.rate_low)) and is_equal_approx(A.rate(first, 100.0), float(C.rate_high)), "from there the pace climbs to the fast rate at 100")
	ok(A.arrival_seconds(first, 90.0, "slow") < A.arrival_seconds(first, 60.0, "slow") and A.arrival_seconds(first, 60.0, "slow") < A.arrival_seconds(first, 40.0, "slow"), "higher approval, shorter wait")
	ok(A.arrival_seconds(first, 90.0, "fast") < A.arrival_seconds(first, 90.0, "slow") and A.arrival_seconds(first, 90.0, "paused") == 0.0, "the speed buttons still work")
	# leaving
	var book := {}
	var low := float(C.leave_below) - 1.0
	var gone := 0
	for d in int(C.leave_after_days) - 1:
		gone += A.day(book, low, first + 5)
	ok(gone == 0, "a short spell of very low approval loses nobody")
	ok(A.day(book, low, first + 5) == int(C.leave_each), "held low for %d days, a family leaves" % int(C.leave_after_days))
	ok(A.day(book, low, first + 5) == int(C.leave_each), "and another the next day")
	ok(A.day(book, float(C.leave_below), first + 5) == 0 and int(book.low_days) == 0, "back above the mark, the count starts again")
	for d in 5:
		gone = A.day(book, low, first)
	ok(gone == 0, "the first families never leave")
	ok(A.lines(full, 10).contains("Approval") and A.lines(full, 10).contains("needs met"), "the hover panel lists the parts")
	print("Approval tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
