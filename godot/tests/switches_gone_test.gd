extends SceneTree
## The old switches Adam had taken out (docs/reports/old-switches.md, 26 December 2026): their buttons, start words, numbers and
## shader parts are gone and nothing names them any more, and what the game used all along is still there.
## godot --headless --path godot --script tests/switches_gone_test.gd
const GONE := {
	"Lighting: new": ["lighting_full", "LIGHTING_NEW_BY_DEFAULT", "--fulllight", "_lighting_base"],
	# DEMO-LIGHT2 (Adam, 2 Jan 2027): ACES is back, as a choice on the Light tab of Menu, Graphics (light_look.gd), so it is no longer named here.
	"Tone": ["tone_idx", "TONES", "TONE_MAPPER_AGX", "tonemap_agx_contrast", "--tone="],
	"PC water": ["pc_water", "--nopcwater", "rough_far", "uniform float mirror", "uniform float glow;"],
	"Stains": ["wall_stains", "walls_stained", "--nostains", "stain_a", "stain_b"],
	"See-through buildings": ["ViewFader", "view_fader", "--nofade", "See-through buildings"],
	"First test town": ["TEX_HOUSES", "KIT_HOUSES", "WEALTH_ROW", "_slope_test", "_harbour_kit", "town_sea", "plot_mode", "Back to the town", "\"--plots\""],
	"Crooked": ["wonk", "last_crook", "class_name Crook", "--crooked=", "warp_normals"],
	"Game rules": ["Play.on", "set_play", "Game rules: "],
	"Growth": ["Growth.on", "Growth.families", "Growth.apply", "--grow="],
	"Households": ["Households.on", "--householdson", " Households: on"],
	"Fountains anywhere": ["fountains_anywhere", "\"anywhere\"", "Fountains: anywhere"],
}
## [file, words]: what stands in the place of each switch.
const KEPT := [
	["res://scripts/light_look.gd", "else Environment.TONE_MAPPER_FILMIC"],        # DEMO-LIGHT2: Filmic unless he picks ACES
	["res://scripts/main.gd", "LightLook.apply(env)"],
	["res://scripts/main.gd", "sun.light_energy = 1.7"],
	["res://shaders/plaster.gdshader", "ALBEDO"],
	["res://shaders/water.gdshader", "polish_on"],
	["res://scripts/main.gd", "\"name\": \"Harbour1\""],            # the first town's building that the game places too (O2: the press is a house now)
	["res://scripts/main.gd", "has(\"--valley\")"],                 # the valley stays as a test ground
]
var n := 0
var bad := 0
var texts := {}


func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("FAILED: ", what)


func _init() -> void:
	for dir in ["res://scripts", "res://scripts/field", "res://scripts/ui", "res://shaders", "res://data"]:
		for f in DirAccess.get_files_at(dir):
			if f.get_extension() in ["gd", "gdshader", "gdshaderinc", "json"]:
				texts[dir + "/" + f] = FileAccess.get_file_as_string(dir + "/" + f)
	texts["res://project.godot"] = FileAccess.get_file_as_string("res://project.godot")
	ok(texts.size() > 200, "the game's own files are read (%d)" % texts.size())
	for what in GONE:
		for word in GONE[what]:
			var at := texts.keys().filter(func(f): return (texts[f] as String).contains(word))
			ok(at.is_empty(), "%s: \"%s\" is still in %s" % [what, word, ", ".join(at)])
	for k in KEPT:
		ok(str(texts.get(k[0], "")).contains(k[1]), "%s has \"%s\"" % k)
	print("switches_gone: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
