extends RefCounted
## Tool stops (29 Dec 2026): the game's own letters have no ✓ and no arrows. For each button with such a sign the machine was asked anew which of its own fonts has one (some 3 ms a button here, 26 ms for the trade post's
## card). Now it is asked once, as the game starts, and that font stands behind the game's own from then on. The signs look as before: it is the font the machine names itself.

const SIGNS := ["→", "↺", "▲", "✓"]
static var _done := false


static func ready() -> void:
	if _done:
		return
	_done = true
	var own := ThemeDB.fallback_font as FontFile
	if own == null:
		return
	var behind: Array[Font] = own.fallbacks.duplicate()
	for sign: String in SIGNS:
		var c := sign.unicode_at(0)
		if own.has_char(c) or behind.any(func(f: Font) -> bool: return f.has_char(c)):
			continue
		var paths := OS.get_system_font_path_for_text(own.get_font_name(), sign, TranslationServer.get_locale(), "", own.get_font_weight(), own.get_font_stretch(), false)
		for p in paths:
			var f := FontFile.new()
			if f.load_dynamic_font(p) != OK or not f.has_char(c):
				continue
			for k in ["antialiasing", "hinting", "subpixel_positioning", "force_autohinter", "generate_mipmaps", "multichannel_signed_distance_field", "msdf_pixel_range", "msdf_size", "oversampling"]:
				f.set(k, own.get(k))
			behind.append(f)
			break
	own.fallbacks = behind
