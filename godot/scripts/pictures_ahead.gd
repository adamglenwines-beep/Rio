extends RefCounted
## Tool stops (29 Dec 2026): the pictures and letters of the cards are read from the disk in quiet moments, on another processor, one after the other, and kept. Before, the first card that wanted one read it in the click,
## and the sea chart and many small pictures were read anew each time, because nobody held them. All of them together: about 25 MB.

static var kept := {}                    # path -> what it is
static var _left = null                  # those still to be read
static var _now := ""


## It, at once.
static func have(path: String) -> Resource:
	if not kept.has(path):
		kept[path] = load(path)
	return kept[path]


## In a quiet moment, once a picture. true = all are there.
static func step() -> bool:
	if _left == null:
		_left = _all()
	if _now != "":
		if ResourceLoader.load_threaded_get_status(_now) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		kept[_now] = ResourceLoader.load_threaded_get(_now)
		_now = ""
	while not _left.is_empty():
		var path: String = _left.pop_front()
		if not kept.has(path) and ResourceLoader.exists(path):
			if ResourceLoader.load_threaded_request(path) == OK:
				_now = path
				return false
	return true


static func _all() -> Array:
	var out := ["res://ui/cards/chart.png", "res://ui/cards/land.png"]
	CardKit.ready()
	for w in CardKit.cfg.font:
		if CardKit.cfg.font[w] is String and str(w) != "about":
			out.append("res://ui/cards/font/%s.woff2" % str(CardKit.cfg.font[w]))
	for file in ResourceLoader.list_directory("res://ui/cards/pics"):
		if file.ends_with(".png"):
			out.append("res://ui/cards/pics/" + file)
	out.append("res://kit/outlines.res")                       # (the simple shapes of the buildings: InUseShape)
	GameUI.icon("")
	out.append_array(GameUI.icon_list.values())
	return out
