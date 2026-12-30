extends SceneTree
## Tool stops (29 Dec 2026): the signs the game's own font has not got (sign_font.gd): words with them are as wide and as high as before, of the same glyphs, and no longer slow.
##   godot --headless --path godot -s tests/sign_font_test.gd
const SignFont := preload("res://scripts/sign_font.gd")
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


## [size of the words, each glyph's number and place, ms]
func _lay(words: String, px: int) -> Array:
	var least := 1e9
	var out := []
	for i in 6:
		var t := Time.get_ticks_usec()
		var L := TextLine.new()
		L.add_string(words + " ".repeat(i), ThemeDB.fallback_font, px)
		var size := L.get_size()
		least = minf(least, (Time.get_ticks_usec() - t) / 1000.0)
		if i == 0:
			out = [size, TextServerManager.get_primary_interface().shaped_text_get_glyphs(L.get_rid()).map(func(g: Dictionary) -> Array: return [g.index, g.offset, g.advance])]
	return [out, least]


func _init() -> void:
	var words := [" ✓ Export oil: 3 coin each ", "✓ Take", "a → b", "▲ 4", "↺", "nothing of the sort"]
	var was := []
	for w in words:
		for px in [13, 16, 20]:
			was.append(_lay(w, px))
	SignFont.ready()
	var i := 0
	for w in words:
		for px in [13, 16, 20]:
			var now := _lay(w, px)
			ok(now[0] == was[i][0], "%s at %d: the same signs in the same places (%s, now %s)" % [w, px, was[i][0][0], now[0][0]])
			if px == 16:
				print("%s: %.2f ms, now %.2f" % [w, was[i][1], now[1]])
			i += 1
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
