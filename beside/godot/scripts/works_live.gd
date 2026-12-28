class_name WorksLive
extends RefCounted
## O11 step 5: makers and works are supplied: potters, clothing workshops, bakers, kilns, mills, salting houses, the boatyard. NOT BUILT YET: step 4 laid the places where it is called, so that steps 5, 6 and 7 can be built side by side.
## How a place of its own gets crates: StockLive.supply. What lies there: T.places["in:..."], ["site:..."] or ["quay:..."].


## The plan of a town's day is made (field_daily.live_plan): what is wanted where. stores: [[key, spot], ...]; way(a, b) = effort.
static func plan(_f, _tid: int, _w: Dictionary, _P: Dictionary, _stores: Array, _way: Callable) -> void:
	pass


## The live hours of a town are about to move on, and have moved on (field_daily._live_hours): what is told to T, and what the town's book is told.
static func before(_f, _tid: int, _T: Dictionary, _book: Dictionary) -> void:
	pass


static func after(_f, _tid: int, _T: Dictionary, _book: Dictionary) -> void:
	pass


## One moment of the live rules (LiveFish._moment). Rules only: the look-ahead of the arrows plays on copies of T, so nothing but T may be read or changed here. An hour of its own must be put into LiveDay.build (_at).
static func moment(_T: Dictionary, _t: float, _D: LiveDay) -> void:
	pass
