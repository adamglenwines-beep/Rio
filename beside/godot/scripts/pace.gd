extends RefCounted
## V3 (25 Dec 2026): long work done a little at a time, so that no picture has to wait for all of it.
## A piece of work asks now and then `if pace.over() and await pace.gone(job, me): return`. When its time in this frame is up it stops there and goes on
## at the same spot in the next frame. It must build everything on the side and put it in place at its very end: nobody may see it half done.
## Asked outside a frame's share (a test, a click that cannot wait), over() is never true and the work is done in one go, exactly as written.
## (Used by preload, without a class_name, so that no checkout has to be imported anew for it.)

signal go

static var old := false                  # --wholetown: nothing is cut up and nothing is kept by town, as before V3 (for comparing the two)

var _until := 0                          # till when in this frame (0: no end, all in one go)
var _turn := {}                          # job -> how often it has been begun
var _dropped := 0


static func _static_init() -> void:
	old = OS.get_cmdline_user_args().has("--wholetown")


## A job begins. The number it gets says which beginning this is: once it is begun again, the earlier one gives up.
func begin(job: String) -> int:
	_turn[job] = int(_turn.get(job, 0)) + 1
	return _turn[job]


## For a piece of work that has waited for another one (`since`: drops() before it waited): is it still wanted itself?
func drops() -> int:
	return _dropped


func lost(job: String, me: int, since: int) -> bool:
	return since != _dropped or int(_turn[job]) != me


func over() -> bool:
	return _until > 0 and Time.get_ticks_usec() >= _until


## Wait for this job's next share of time. True: it is not wanted any more (dropped, or begun again), so leave everything as it is.
func gone(job: String, me: int) -> bool:
	var was := _dropped
	await go
	return was != _dropped or int(_turn[job]) != me


## The work that is waiting, or `start`, goes on until `until` (0: to its end).
func share(until: int, start := Callable()) -> void:
	var before := _until                                    # (work inside work: the outer one's share counts again afterwards)
	_until = 0 if old else until
	if start.is_valid():
		start.call()
	else:
		go.emit()
	_until = before


## For the picture check: from here on all in one go (0), or as it was before. Gives back what it was.
func whole(until: int) -> int:
	var was := _until
	_until = until
	return was


## Whatever is waiting gives up.
func drop() -> void:
	_dropped += 1
	go.emit()
