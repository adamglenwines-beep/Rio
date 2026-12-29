class_name CartHills
extends RefCounted
## BAKE1 (29 Dec 2026): the smoothed ground, the steepness and the class of every island's bare hill come with the game: data/islands/<name>_hill.bin. The hills never change, so no
## player's PC has to work them out. What is built is worked in over them as ever (cart_roads.gd). The files are made by tools/bake_hills.gd with the very sums that stand in cart_roads.gd:
##   godot --headless --path godot -s res://tools/bake_hills.gd
## Make them again when an island's ground, or `smooth`, `land`, `grade` or `cross` in data/cart_roads.json, has changed (tests/cart_hills_test.gd says so).
## A file begins with two marks of 16 bytes: what it was made from, and what is in it. If either does not fit, or there is no file, the hill is worked out as before and the log says
## so. The first is made of the numbers themselves, never of a text file, so it is the same however a line ends there.
## Then for each cell, row by row: smoothed height and slope (32 bits each: with fewer most of them would come back a little different), and the class (8 bits).

static var dir := "res://data/islands/"    # (a test reads others)


static func path(i: int) -> String:
	return "%s%s_hill.bin" % [dir, Island.isles[i].name]


static func _md5(b: PackedByteArray) -> PackedByteArray:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_MD5)
	c.update(b)
	return c.finish()


## What an island's bare hill is worked out from, in 16 bytes: its ground as the game has read it, and the numbers that count in CartRoads._work_out.
static func mark(i: int) -> PackedByteArray:
	var s: Dictionary = Island.isles[i]
	var C := CartRoads.cfg
	return _md5((s.h as PackedFloat32Array).to_byte_array() + PackedFloat64Array([s.n, s.cell, C.smooth, C.land, C.grade, C.cross]).to_byte_array())


## The bare hill M (CartRoads._work_out has filled it) as the bytes of a file.
static func pack(i: int, M: Dictionary) -> PackedByteArray:
	var body: PackedByteArray = M.hs.to_byte_array() + M.slope.to_byte_array() + M.cls
	return mark(i) + _md5(body) + body


## Puts an island's ready-made hill into M (CartRoads._bare). False: there is none that fits, M is as it was. It writes nothing but M, so another processor may do it.
static func read(i: int, M: Dictionary) -> bool:
	if OS.get_cmdline_user_args().has("--nohills"):            # (to time or to test the sums themselves)
		return false
	var m := int(M.n) * int(M.n)
	var why := ""
	var b := FileAccess.get_file_as_bytes(path(i)) if FileAccess.file_exists(path(i)) else PackedByteArray()
	if b.is_empty():
		why = "there is no file for it"
	elif b.size() != 32 + m * 9:
		why = "its file has %d bytes, not %d" % [b.size(), 32 + m * 9]
	elif b.slice(0, 16) != mark(i):
		why = "its file was made from another ground or other numbers"
	elif b.slice(16, 32) != _md5(b.slice(32)):
		why = "its file is damaged"
	if why != "":
		print("The bare hill of %s is worked out here: %s (tools/bake_hills.gd makes the files)" % [Island.isles[i].name, why])
		return false
	M.hs = b.slice(32, 32 + m * 4).to_float32_array()
	M.slope = b.slice(32 + m * 4, 32 + m * 8).to_float32_array()
	M.cls = b.slice(32 + m * 8)
	M.count = [M.cls.count(0), M.cls.count(1), M.cls.count(2), M.cls.count(3)]
	return true
