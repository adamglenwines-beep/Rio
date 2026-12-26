extends RefCounted
## v1.171: a stand-in for the game's field in chain_test.gd: only what chain.gd reads from it.
var trade_by := {}


func carry_tally(tid: int) -> Dictionary:
	return (trade_by.get(tid, {}) as Dictionary).get("carry", {})
