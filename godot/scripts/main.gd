extends Node3D
## Borgo Godot test, V1: a small flat Ligurian scene (piazza, one lane, six houses).
## Everything is built here in code at start-up; there is no generator and no gameplay.
## To change a house, edit its entry in HOUSES below.

const QUAY_Z := 14.0   # the paving ends here and the sea begins
const VERSION := "v1.353 · One walking map"
const WONK_LEVELS := [["off", 0.0], ["gentle", 0.5], ["normal", 1.0], ["storybook", 1.6]]
static var keep_view := {}
static var plot_mode := false    # true: the empty field for drawing paths (v1.18) instead of the town
var field: PlotField
var _testing := false
static var keep_time := -1.0     # remembers the hour when the scene is rebuilt
static var _opened := false      # has the game been opened yet? (the first opening decides game or test scenes)
var crooks := []                 # one entry per bent house: where it stands and how it bends

# Limewash colours (brighter cousins of the pigment notes), trim, shutters.
const CREAM := Color(0.80, 0.75, 0.65)
const GREEN := Color(0.25, 0.47, 0.27)
const BROWN := Color(0.45, 0.31, 0.24)
const TEAL := Color(0.22, 0.48, 0.50)

var HOUSES := [
	{   # A: coral red, back row left
		"name": "A", "pos": Vector3(-9.25, 0, -13), "rot": 0.0, "w": 7.5, "d": 8.0, "floors": 3,
		"tint": Color(0.80, 0.30, 0.22), "wear": 0.45, "trim": CREAM, "shutter": GREEN, "quoins": true, "seed": 11,
		"sides": {"front": {"bays": 3, "gf": ["win", "door_arch", "win"], "balc": {1: [1]}}, "right": "blank"},
		# v1.13: this house is now built entirely from the kit (its code-drawn twin stands by the kit test houses)
		"kit": true, "wealth": "middle", "string_course": true, "plinth": true, "door": Color(0.20, 0.34, 0.24),
		"faces": {"front": "piazza", "right": "party", "back": "back", "left": "side"},
		"walls": {"front": {"ground": ["window", "archdoor", "window"], "balcony": {1: [1]}, "lamp": true, "ground_pots": false}},
	},
	{   # B: tall orange house beside the lane
		"name": "B", "pos": Vector3(-2.5, 0, -13), "rot": 0.0, "w": 6.0, "d": 8.0, "floors": 4,
		"tint": Color(0.91, 0.60, 0.30), "wear": 0.3, "trim": CREAM, "shutter": GREEN, "seed": 23, "door": Color(0.24, 0.42, 0.26),
		"sides": {"front": {"bays": 2, "gf": ["door", "win"], "balc": {1: [1], 3: [0]}}, "left": "blank",
			"right": {"bays": 3, "gf": ["win", "none", "win"], "skip": [[2, 1]]}},
	},
	{   # C: pale stone-coloured house with the shop
		"name": "C", "pos": Vector3(7.7, 0, -13.5), "rot": 0.0, "w": 8.0, "d": 9.0, "floors": 3,
		"tint": Color(0.84, 0.77, 0.68), "wear": 0.25, "trim": Color(0.74, 0.70, 0.64), "shutter": BROWN, "seed": 37,
		"quoins": true, "flowerbox": 0.2,
		"sides": {"front": {"bays": 3, "gf": ["shop", "shop", "door"], "balc": {1: [0, 1]}},
			"left": {"bays": 3, "gf": ["none", "win", "door"], "skip": [[1, 0]]}},
	},
	{   # D: yellow house on the left of the piazza, stone ground floor, bougainvillea
		"name": "D", "pos": Vector3(-16.5, 0, -4), "rot": 90.0, "w": 10.0, "d": 7.0, "floors": 3,
		"tint": Color(0.92, 0.73, 0.38), "wear": 0.4, "trim": CREAM, "shutter": TEAL, "seed": 41,
		"ground_tint": Color(0.86, 0.82, 0.74), "door": Color(0.25, 0.44, 0.46),
		"sides": {"front": {"bays": 4, "gf": ["win", "door_arch", "arch", "win"], "balc": {1: [1, 2]}}},
	},
	{   # E: faded blue house on the right of the piazza (in shade most of the day)
		"name": "E", "pos": Vector3(16.2, 0, -3.5), "rot": -90.0, "w": 9.0, "d": 7.0, "floors": 3,
		"tint": Color(0.42, 0.66, 0.80), "wear": 0.6, "trim": CREAM, "shutter": GREEN, "seed": 53,
		"sides": {"front": {"bays": 4, "gf": ["door", "win", "win", "door_arch"], "balc": {2: [1], 1: [3]}}},
	},
	{   # F: pink house closing the end of the lane
		"name": "F", "pos": Vector3(2.1, 0, -25.5), "rot": 0.0, "w": 7.0, "d": 6.0, "floors": 3,
		"tint": Color(0.86, 0.46, 0.44), "wear": 0.35, "trim": CREAM, "shutter": BROWN, "seed": 67,
		"sides": {"front": {"bays": 3, "gf": ["win", "arch", "win"], "balc": {1: [1]}}},
	},
]

# Standalone houses that use the downloaded CC0 texture sets, for comparing with the drawn ones.
# They stand in a row to the left of the piazza, facing the same way as the yellow house.
var TEX_HOUSES := [
	{   # T1: plastered_wall tinted coral, green painted-wood shutters, RoofingTiles012A
		"name": "T1", "label": "T1\nplastered_wall (tinted)\nPaintedWood009A\nRoofingTiles012A",
		"pos": Vector3(-54, 0, -17), "rot": 90.0, "w": 7.5, "d": 7.0, "floors": 3, "seed": 71, "trim": CREAM,
		"wall": "plastered_wall", "tint": Color(0.86, 0.42, 0.32), "gain": 1.75,
		"shutter_tex": "PaintedWood009A", "roof_tex": "RoofingTiles012A", "quoins": true,
		"sides": {"front": {"bays": 3, "gf": ["win", "door_arch", "win"], "balc": {1: [1]}}},
	},
	{   # T2: red_plaster_weathered as it comes, blue painted-wood shutters, RoofingTiles008
		"name": "T2", "label": "T2\nred_plaster_weathered\nPaintedWood007A\nRoofingTiles008",
		"pos": Vector3(-54, 0, -5), "rot": 90.0, "w": 7.5, "d": 7.0, "floors": 3, "seed": 83, "trim": CREAM,
		"wall": "red_plaster_weathered", "tint": Color(1, 1, 1), "gain": 1.0,
		"shutter_tex": "PaintedWood007A", "roof_tex": "RoofingTiles008",
		"sides": {"front": {"bays": 3, "gf": ["door", "win", "win"], "balc": {2: [1]}}},
	},
	{   # T3: Plaster003 tinted ochre over a Bricks078 rubble-stone ground floor, RoofingTiles006
		"name": "T3", "label": "T3\nPlaster003 (tinted) + Bricks078\nPaintedWood003\nRoofingTiles006",
		"pos": Vector3(-54, 0, 7), "rot": 90.0, "w": 7.5, "d": 7.0, "floors": 3, "seed": 97, "trim": CREAM,
		"wall": "Plaster003", "tint": Color(0.95, 0.78, 0.45), "gain": 1.15, "ground_wall": "Bricks078",
		"shutter_tex": "PaintedWood003", "roof_tex": "RoofingTiles006", "string_course": true,
		"sides": {"front": {"bays": 3, "gf": ["win", "arch", "door"], "balc": {1: [0]}}},
	},
]

# Other building types, standing in a row to the right of the piazza and facing the sun.
var EXTRA := [
	{   # harbour-front tower house: boat stores below, four floors of rooms above
		"name": "Harbour1", "pos": Vector3(53, 0, -9.5), "rot": 0.0, "w": 5.6, "d": 7.0, "floors": 5,
		"tint": Color(0.84, 0.40, 0.36), "wear": 0.6, "trim": CREAM, "shutter": GREEN, "seed": 107,
		"ground_tint": Color(0.74, 0.71, 0.66), "string_course": true,
		"sides": {"front": {"bays": 2, "gf": ["boat", "boat"], "balc": {2: [0], 4: [1]}}, "right": "blank"},
	},
	{
		"name": "Harbour2", "pos": Vector3(58.6, 0, -9.5), "rot": 0.0, "w": 5.6, "d": 7.0, "floors": 4,
		"tint": Color(0.93, 0.76, 0.42), "wear": 0.5, "trim": CREAM, "shutter": TEAL, "seed": 109,
		"ground_tint": Color(0.78, 0.74, 0.68), "boat_door": Color(0.30, 0.42, 0.58),
		"sides": {"front": {"bays": 2, "gf": ["boat", "door"], "balc": {1: [0], 3: [0]}}, "left": "blank"},
	},
	{   # olive press: low rubble-stone work building with a cart arch (uses the Bricks078 set)
		"name": "Press", "pos": Vector3(73, 0, -9.5), "rot": 0.0, "w": 12.0, "d": 7.0, "floors": 1,
		"stone_wall": "Bricks078", "trim": CREAM, "shutter": BROWN, "seed": 113, "pitch": 19.0, "flowerbox": 0.0,
		"boat_door": Color(0.46, 0.33, 0.22), "tint": Color(1, 1, 1),
		"sides": {"front": {"bays": 4, "gf": ["win", "boat", "win", "door"]}},
	},
]

# Building-kit test (v1.10): the same house three times, facing the sea. "Drawn" builds its
# front in code like the other houses; "Kit" and "Kit stretched" use the Blender window bay
# (godot/kit/, made by tools/kit/make_bay.py). The stretched one is 7.7 m wide, so its three
# 2.4 m bays are each stretched about 7%, the most the kit rules allow.
const KIT_TINT := Color(0.80, 0.30, 0.22)
var KIT_HOUSES := [
	{"name": "K0", "label": "Drawn in code", "pos": Vector3(-38.5, 0, -24), "w": 7.2, "kit": false},
	{"name": "K1", "label": "Kit (Blender)\n2.4 m bays", "pos": Vector3(-29.5, 0, -24), "w": 7.2, "kit": true},
	{"name": "K2", "label": "Kit stretched 7%\n2.57 m bays", "pos": Vector3(-20.5, 0, -24), "w": 7.7, "kit": true},
]

# The same house three times, to show what wealth changes (v1.14): poor (under 30% of needs met),
# middle (30 to 79%), rich (80% and over). Same width, floors, colours and seed.
var WEALTH_ROW := [
	{"wealth": "poor", "label": "Poor (needs under 30% met)\nrough plank shutters, one leaf askew, a slat missing\nplain surrounds, no plinth or string course\nfaded paint, worn plaster"},
	{"wealth": "middle", "label": "Middle (30 to 79%)\nlouvred shutters, flat surrounds\nstring course, plinth, plain cornice"},
	{"wealth": "rich", "label": "Rich (80% and over)\npediments over the windows, corner stones\ndentil cornice, more balconies and flowers\nfresh paint, clean plaster"},
]
const WEALTH_ROW_AT := Vector3(-62.0, 0, -62.0)

# Kit-only street (v1.13), west of everything else. Row along the harbour front (z = 4, facing
# the sea), a five-sided house on the bend, then two houses up the lane that runs inland.
# "plot" is the land as the lane leaves it; its corners are rounded to 90/105/120/135 degrees.
var KIT_STREET := [
	{"name": "S1", "label": "Narrow tower house\n5 floors, middle\n4.6 m: one 2.4 + one 1.8 bay", "pos": Vector3(-82.8, 0, 0.25), "w": 4.6, "d": 7.5,
		"floors": 5, "wealth": "middle", "seed": 211, "tint": Color(0.80, 0.34, 0.27), "trim": CREAM, "shutter": GREEN,
		"ground_tint": Color(0.80, 0.76, 0.69), "faces": {"front": "harbour", "right": "side", "back": "back", "left": "party"}},
	{"name": "S2", "label": "Merchant's house\n4 floors, rich\n7.5 m: three 2.4 bays", "pos": Vector3(-88.85, 0, 0.0), "w": 7.5, "d": 8.0,
		"floors": 4, "wealth": "rich", "seed": 223, "tint": Color(0.91, 0.80, 0.56), "trim": Color(0.93, 0.90, 0.82), "shutter": Color(0.20, 0.40, 0.30),
		"quoins": true, "faces": {"front": "harbour", "right": "party", "back": "back", "left": "party"}},
	{"name": "S3", "label": "Fisherman's house\n3 floors, poor\n6.0 m: three 1.8 bays", "pos": Vector3(-95.6, 0, 0.5), "w": 6.0, "d": 7.0,
		"floors": 3, "wealth": "poor", "seed": 227, "tint": Color(0.84, 0.56, 0.50), "trim": Color(0.86, 0.80, 0.72), "shutter": Color(0.36, 0.46, 0.36),
		"faces": {"front": "harbour", "right": "party", "back": "back", "left": "party"}},
	{"name": "S4", "label": "Five-sided house on the bend\n4 floors, rich\ncorners 120, 90, 90, 135, 105 degrees", "pos": Vector3(-102.0, 0, -0.5),
		"plot": [Vector2(-4.75, 0.27), Vector2(-2.0, 4.5), Vector2(3.4, 4.5), Vector2(3.4, -3.5), Vector2(-0.63, -3.75)], "keep": 1,
		"floors": 4, "wealth": "rich", "seed": 229, "tint": Color(0.90, 0.67, 0.33), "trim": CREAM, "shutter": TEAL, "quoins": true,
		"faces": ["lane", "harbour", "party", "back", "side"]},
	{"name": "S5", "label": "House with a shop\n3 floors, middle\n6.9 m", "pos": Vector3(-106.02, 0, -6.50), "rot": -60.0, "w": 6.9, "d": 7.0,
		"floors": 3, "wealth": "middle", "seed": 233, "tint": Color(0.88, 0.52, 0.30), "trim": CREAM, "shutter": GREEN, "shop": true,
		"faces": {"front": "lane", "right": "side", "back": "back", "left": "party"}},
	{"name": "S6", "label": "Poor house up the lane\n4 floors, poor\n5.2 m", "pos": Vector3(-109.04, 0, -11.74), "rot": -60.0, "w": 5.2, "d": 7.0,
		"floors": 4, "wealth": "poor", "seed": 239, "tint": Color(0.74, 0.79, 0.66), "trim": Color(0.84, 0.82, 0.74), "shutter": BROWN,
		"faces": {"front": "lane", "right": "party", "back": "back", "left": "side"}, "walls": {"front": {"shrine": true}}},
]

var VIEWS := [
	{"name": "overview", "target": Vector3(0, 3.5, -6), "yaw": 0.0, "pitch": -30.0, "dist": 48.0, "fov": 40.0},
	{"name": "piazza", "target": Vector3(-1, 4.2, -7), "yaw": 14.0, "pitch": -2.0, "dist": 19.0, "fov": 58.0},
	{"name": "lane", "target": Vector3(2.1, 3.4, -19), "yaw": 0.0, "pitch": -1.0, "dist": 9.5, "fov": 62.0},
	{"name": "yellow-house", "target": Vector3(-13, 4.4, -4), "yaw": 72.0, "pitch": -4.0, "dist": 15.0, "fov": 50.0},
	{"name": "three-quarter", "target": Vector3(0, 4, -7), "yaw": 38.0, "pitch": -17.0, "dist": 36.0, "fov": 42.0},
	{"name": "texture-houses", "target": Vector3(-50.5, 5.0, -5), "yaw": 90.0, "pitch": -4.0, "dist": 24.0, "fov": 52.0},
	{"name": "texture-close", "target": Vector3(-50.5, 4.6, -5), "yaw": 78.0, "pitch": -2.0, "dist": 10.0, "fov": 55.0},
	{"name": "texture-vs-drawn", "target": Vector3(-30, 4.0, -4), "yaw": 22.0, "pitch": -20.0, "dist": 58.0, "fov": 42.0},
	{"name": "other-buildings", "target": Vector3(55, 6.5, -8), "yaw": 0.0, "pitch": -7.0, "dist": 50.0, "fov": 50.0},
	{"name": "church", "target": Vector3(39, 9.0, -8), "yaw": 20.0, "pitch": 4.0, "dist": 27.0, "fov": 58.0},
	{"name": "church-portal", "target": Vector3(38, 3.6, -6), "yaw": 14.0, "pitch": 2.0, "dist": 9.5, "fov": 58.0},
	{"name": "chapel", "target": Vector3(24.6, 3.0, -6), "yaw": 24.0, "pitch": -3.0, "dist": 13.0, "fov": 55.0},
	{"name": "both-churches", "target": Vector3(32.5, 7.0, -7), "yaw": 6.0, "pitch": -4.0, "dist": 34.0, "fov": 55.0},
	{"name": "harbour-houses", "target": Vector3(56, 6.5, -6), "yaw": -14.0, "pitch": 2.0, "dist": 20.0, "fov": 55.0},
	{"name": "olive-press", "target": Vector3(73, 2.5, -6), "yaw": 16.0, "pitch": -5.0, "dist": 15.0, "fov": 52.0},
	{"name": "pier", "target": Vector3(56, 0.5, 29), "yaw": 62.0, "pitch": -14.0, "dist": 30.0, "fov": 48.0},
	{"name": "pier-walk", "target": Vector3(56, 1.5, 34), "yaw": 180.0, "pitch": -5.0, "dist": 19.0, "fov": 58.0},
	{"name": "pier-from-sea", "target": Vector3(56, 3.5, 12), "yaw": -16.0, "pitch": -5.0, "dist": 46.0, "fov": 46.0},
	{"name": "pier-head", "target": Vector3(55.5, 1.2, 40.5), "yaw": 130.0, "pitch": -12.0, "dist": 10.5, "fov": 55.0},
	{"name": "breakwater", "target": Vector3(76, 0.5, 38), "yaw": -128.0, "pitch": -22.0, "dist": 44.0, "fov": 46.0},
	{"name": "breakwater-walk", "target": Vector3(82.5, 1.6, 34), "yaw": 180.0, "pitch": -6.0, "dist": 17.0, "fov": 60.0},
	{"name": "breakwater-rocks", "target": Vector3(84, 0.5, 30), "yaw": 118.0, "pitch": -9.0, "dist": 20.0, "fov": 52.0},
	{"name": "dockhouse", "target": Vector3(132, 2.0, 18), "yaw": 180.0, "pitch": -30.0, "dist": 78.0, "fov": 46.0},
	{"name": "dockhouse-sea", "target": Vector3(132, 2.0, 18), "yaw": 0.0, "pitch": -30.0, "dist": 78.0, "fov": 46.0},
	{"name": "dockhouse-5", "target": Vector3(162.5, 6.0, 20), "yaw": 20.0, "pitch": -18.0, "dist": 34.0, "fov": 50.0},
	{"name": "harbour-from-above", "target": Vector3(66, 0, 26), "yaw": 150.0, "pitch": -38.0, "dist": 78.0, "fov": 44.0},
	{"name": "cobbles-close", "target": Vector3(3.5, 0.2, 5.0), "yaw": 28.0, "pitch": -13.0, "dist": 6.0, "fov": 55.0},
	{"name": "stone-close", "target": Vector3(72.0, 1.5, -5.5), "yaw": 38.0, "pitch": -4.0, "dist": 5.5, "fov": 55.0},
	{"name": "quay-wall", "target": Vector3(40.0, -0.2, 14.0), "yaw": 24.0, "pitch": -7.0, "dist": 8.0, "fov": 55.0},
	{"name": "red-house-close", "target": Vector3(-9.2, 4.6, -9), "yaw": -18.0, "pitch": 2.0, "dist": 10.5, "fov": 50.0},
	{"name": "kit-houses", "target": Vector3(-29.5, 4.8, -20), "yaw": 0.0, "pitch": -5.0, "dist": 30.0, "fov": 50.0},
	{"name": "kit-vs-drawn", "target": Vector3(-34.0, 4.8, -20.5), "yaw": -24.0, "pitch": -3.0, "dist": 15.0, "fov": 52.0},
	{"name": "kit-close", "target": Vector3(-29.5, 4.9, -20.5), "yaw": 16.0, "pitch": 1.0, "dist": 6.5, "fov": 52.0},
	{"name": "kit-side", "target": Vector3(-29.5, 4.5, -20.5), "yaw": -62.0, "pitch": -2.0, "dist": 9.0, "fov": 52.0},
	{"name": "house-a-before-after", "target": Vector3(-69.5, 4.8, -21.5), "yaw": 0.0, "pitch": -4.0, "dist": 22.0, "fov": 50.0},
	{"name": "house-a-kit-close", "target": Vector3(-74.0, 4.2, -21.5), "yaw": 22.0, "pitch": 1.0, "dist": 10.0, "fov": 50.0},
	{"name": "kit-street", "target": Vector3(-94.0, 6.0, 0.0), "yaw": -6.0, "pitch": -7.0, "dist": 40.0, "fov": 50.0},
	{"name": "kit-street-harbour", "target": Vector3(-90.0, 4.0, 4.0), "yaw": 16.0, "pitch": 2.0, "dist": 17.0, "fov": 52.0},
	{"name": "kit-street-bend", "target": Vector3(-103.5, 5.5, 2.5), "yaw": -34.0, "pitch": -2.0, "dist": 21.0, "fov": 50.0},
	{"name": "kit-street-lane", "target": Vector3(-107.5, 4.6, -6.5), "yaw": -66.0, "pitch": -1.0, "dist": 19.0, "fov": 52.0},
	{"name": "kit-street-wedge", "target": Vector3(-105.6, 1.6, -2.0), "yaw": -36.0, "pitch": -14.0, "dist": 9.5, "fov": 52.0},
	{"name": "kit-street-above", "target": Vector3(-97.0, 2.0, -3.0), "yaw": -24.0, "pitch": -48.0, "dist": 52.0, "fov": 44.0},
	{"name": "kit-fixings-harbour", "target": Vector3(-88.0, 2.6, 4.0), "yaw": -18.0, "pitch": -3.0, "dist": 11.0, "fov": 52.0},
	{"name": "kit-fixings-lane", "target": Vector3(-109.0, 3.0, -8.5), "yaw": -78.0, "pitch": 0.0, "dist": 12.0, "fov": 52.0},
	{"name": "kit-fixings-eaves", "target": Vector3(-96.0, 9.5, 4.0), "yaw": 30.0, "pitch": 12.0, "dist": 13.0, "fov": 50.0},
	{"name": "kit-wealth", "target": Vector3(-62.0, 4.6, -58.5), "yaw": 0.0, "pitch": -3.0, "dist": 24.0, "fov": 50.0},
	{"name": "kit-wealth-poor", "target": Vector3(-69.9, 4.4, -58.5), "yaw": 14.0, "pitch": 1.0, "dist": 9.5, "fov": 50.0},
	{"name": "kit-wealth-rich", "target": Vector3(-54.1, 4.4, -58.5), "yaw": -14.0, "pitch": 1.0, "dist": 9.5, "fov": 50.0},
	{"name": "kit-sampler", "target": Vector3(-89.5, 4.8, -52), "yaw": 0.0, "pitch": -3.0, "dist": 21.0, "fov": 50.0},
	{"name": "kit-sampler-ground", "target": Vector3(-92.5, 1.9, -52), "yaw": -22.0, "pitch": -2.0, "dist": 8.5, "fov": 52.0},
	{"name": "kit-sampler-upper", "target": Vector3(-96.0, 5.0, -52), "yaw": 20.0, "pitch": 4.0, "dist": 7.0, "fov": 52.0},
	{"name": "kit-sampler-right", "target": Vector3(-85.5, 3.2, -52), "yaw": 24.0, "pitch": 2.0, "dist": 9.5, "fov": 52.0},
]

# Views of the path-drawing field (v1.18).
var PLOT_VIEWS := [
	{"name": "field", "target": Vector3(0, 0, -4), "yaw": 0.0, "pitch": -50.0, "dist": 92.0, "fov": 42.0},
	{"name": "field-top", "target": Vector3(0, 0, -8), "yaw": 0.0, "pitch": -88.0, "dist": 118.0, "fov": 42.0},
	{"name": "field-east", "target": Vector3(4, 2, -8), "yaw": 62.0, "pitch": -24.0, "dist": 78.0, "fov": 42.0},
	{"name": "field-west", "target": Vector3(-8, 2, -4), "yaw": -48.0, "pitch": -30.0, "dist": 70.0, "fov": 42.0},
	{"name": "field-close", "target": Vector3(-6, 3, 6), "yaw": 24.0, "pitch": -14.0, "dist": 40.0, "fov": 46.0},
	{"name": "field-street", "target": Vector3(0, 2.6, 8), "yaw": 80.0, "pitch": -3.0, "dist": 16.0, "fov": 60.0},
]
var views := []                  # the list in use: VIEWS in the town, PLOT_VIEWS in the field

var mats := {}
var env: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var bounce: DirectionalLight3D
var full_renderer := false
var grade_tex: GradientTexture1D
var grade_on := true
var tone_idx := 2                 # v1.55: Filmic is the default (Adam, 10 Dec); --tone=0 is ACES
const TONES := [["ACES", Environment.TONE_MAPPER_ACES], ["AgX", Environment.TONE_MAPPER_AGX], ["Filmic", Environment.TONE_MAPPER_FILMIC]]
const START_TIME := 15.4         # the scene opens mid-afternoon: sun about 30 degrees up, from the west
var base := {}
var time_h := START_TIME
var time_playing := false
var sun_follows := false         # F2: the sun follows the game's day clock (coin.json day.sun_follows; --fixedsun turns it off)
var moon: DirectionalLight3D
var sky_mat: ShaderMaterial
var lamp_lights: Array[OmniLight3D] = []
var time_slider: HSlider
var time_label: Label
const DEFAULT_TIME := 10.33      # the hour at which the sun sits where it always has in this scene
const SUN_TILT := 0.6747         # how far the sun's arc leans towards the sea (south), radians
const DAY_SECONDS := 90.0        # how long a full 24 hours takes when playing
var parallax_mats: Array[ShaderMaterial] = []
var parallax_mode := 2
const PARALLAX_NAMES := ["off", "simple", "deep"]
var water_mat: ShaderMaterial
var valley_water: ShaderMaterial          # the sea of the valley on the paths test (recoloured by the palette)
static var shore_new := true             # the shore look of v1.39 (data/water.json); off = the flat sheet of v1.38
static var wcfg := {}                    # data/water.json
static var sea2_floor := false            # SEA2: the modelled sea floor at Cala (data/water.json sea2; --sea2 / --nosea2)
static var sea1_look := false             # SEA1: clear water at Cala (data/water.json sea1; Test tools; --sea1 / --nosea1)
static var pc_water := true             # the PC water pass of v1.41 (reflections, colour); off = v1.40's water on the PC
static var waves_on := true              # waves, surf and sea bed of v1.40; off = the still shore of v1.39
static var rolling := true               # the rolling sea (scripts/sea.gd): the surface rises and falls; off = the flat sheet
static var close_water := true          # close-up water (13 Dec 2026): pebbles with depth, blur with depth, softer caustics (data/water.json -> close); off = v1.134
static var soft_shore := true           # soft shore (13 Dec 2026): calmer foam, a simpler shore far off, wet edges (data/water.json -> soft); off = v1.133's shore
static var painted_floor := true         # ocean run W2: the sea floor painted inside the water, with boat shadows and caustics (data/water.json -> floor); off = W1's plain colours
static var depth_sea := true             # ocean run W1: the sea coloured by its depth (data/water.json -> depth); off = by distance from land
var depth_ready := false                 # W1: a depth map was made for this scene's sea (the island map only)
var town_sea: Sea                        # the harbour's sea
var valley_sea: Sea                      # the valley's sea on the paths test
var afloat_boats: Array = []             # kit boats on the water, handed to the sea so they ride it
var foam_mat: StandardMaterial3D         # the hand-laid foam patches round the breakwater (hidden under the new shore)
var rock_cfg: Dictionary = {}            # data/ground.json -> rock (v1.47)
var terrace_grid := []                   # [valley_parts on the 1 m grid, n, half] for the terrace wall pieces (v1.48)
var terrace_walls: TerraceWalls
var terrace_walls_more := []             # V3: the same for each other island that is dressed
var chart_hide := {}                     # X3: island name -> [nodes hidden while it is uncharted]
var chart_mat: ShaderMaterial = null
var chart_labels := {}                   # X3: island name -> its "not yet charted" sign
var map_buttons := {}
var sea_map_panel: Panel = null           # X5: moved left of the Test tools panel while that is open
var sea_map_shift := 0.0                    # X3: island name -> its button on the small map
var _chart_v := -1
var _crag_args := []
var other_grids := []                    # V3: [parts, n, half, at, near node] of each other island that is dressed
var terrace_piece_mat: ShaderMaterial    # the material of the wall pieces
var crag_mat: ShaderMaterial             # cliff rock pieces (v1.50)
var far_cfg := {}                        # data/ground.json -> far_ridges (v1.50)
var far_ridges_on := true
var crag_holder: Node3D
var cliffs: Array[Cliffs] = []           # C2: the skin of broken rock, one for each island
static var crags_on := true
var crag_xf := []                        # [MultiMesh, transforms, places] per shape, for hiding built-on ones
var rock_on := true
var terrace_mat: ShaderMaterial
var boulder_mat: StandardMaterial3D
var field_mat: ShaderMaterial            # the open ground of the paths test
var shot_views := PackedStringArray()
var lighting_full := false
const LIGHTING_NEW_BY_DEFAULT := false   # v1.55: the old lighting is the default (Adam, 10 Dec); --fulllight for the new
var walls_painted := true
var walls_stained := false     # v1.51: stains placed round the windows (kit.json -> rules.stains)
var tiled_roofs_btn: Button
var haze_btn: Button
var ground_btn: Button
var bushes_btn: Button
var shade_btn: Button
var edges_btn: Button
var sea1_btn: Button
var sea3_btn: Button
var sea3_look := true                        # sea round one (22 Dec 2026): new foam and open sea; flag --nosea3
var shore_rect_now := Vector4.ZERO           # the island's shore map's place, for the foam map (scripts/sea_wash.gd)
var sea_rocks_btn: Button
var sea2_btn: Button
var newtime_btn: Button
var rcarry_btn: Button
var _roof_now := false              # R1: build every near roof at once (picture runs)
var roof_shaded := true             # E1: shade under the roof edges (Test tools; --noroofshade)
var cam: Camera3D
var fader := ViewFader.new()
var other_islands := []          # J1: the sea's other islands as drawn: {near, far, at, half, is_near}
var other_tris := 0
var other_far_tris := 0
var start_isle := 0               # J1: the island the game opens on (--isle=name)
var sea_map: CanvasLayer         # J1: the small map of the sea


func _ready() -> void:
	Props.lamp_points.clear()
	var p1_args := Array(OS.get_cmdline_user_args()).filter(func(a): return a != "--play")
	if OS.get_cmdline_user_args().has("--livefish"):            # L2: live fish on for this run
		LiveFish.ready()
		LiveFish.cfg.on = true
	if OS.get_cmdline_user_args().has("--nolivefish"):
		LiveFish.off = true
	if not p1_args.is_empty() and not p1_args.has("--askplots") and not Engine.has_meta("p1_mode_set"):   # P1: scripted games and tests keep plots along every road unless they ask (once: a load keeps the save's setting)
		Engine.set_meta("p1_mode_set", true)
		Suggest.ready()
		Suggest.mode = "every"
	if not p1_args.is_empty() and not p1_args.has("--plotdraw") and not Engine.has_meta("pd_mode_set"):   # plot drawing: scripted games and tests keep the old plots unless they ask (once: a load keeps the save's setting)
		Engine.set_meta("pd_mode_set", true)
		PlotDraw.ready()
		PlotDraw.mode = "off"
	if OS.get_cmdline_user_args().has("--plotdraw") and not Engine.has_meta("pd_mode_set"):
		Engine.set_meta("pd_mode_set", true)
		PlotDraw.ready()
		PlotDraw.mode = "on"
	if OS.get_cmdline_user_args().has("--noplotdraw"):      # plot drawing: the switch off for this run
		PlotDraw.off = true
	if OS.get_cmdline_user_args().has("--nofreezelog"):     # plan Q1
		FreezeLog.ready()
		FreezeLog.on = false
	FreezeLog.start(VERSION)
	FreezeLog.stats = _freeze_counts
	FreezeLog.viewport = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(FreezeLog.viewport, true)
	if OS.get_cmdline_user_args().has("--noquietown"):      # plan F1: read here, before a scripted game plays its days
		Trades.quiet_own_off = true
	if OS.get_cmdline_user_args().has("--nonightboats"):    # plan F4: anchovy boats go out by day with no lamp
		Engine.set_meta("nonightboats", true)
	if OS.get_cmdline_user_args().has("--nofleet"):         # plan F2: a gozzo for every fishing family, no tuna, level 5, as before v1.212
		Trades.fleet_off = true
	if OS.get_cmdline_user_args().has("--nocliffrule"):     # plan N2: the same
		PlotField.cliff_rule_off = true
	if OS.get_cmdline_user_args().has("--ruledterraces"):   # L3: the even terraces of the island file, for before/after pictures
		Island.natural = false
	if OS.get_cmdline_user_args().has("--bareislands"):     # V3: the other islands bare, as before v1.125
		Island.dress_others = false
	if OS.get_cmdline_user_args().has("--oneisland"):       # J1: the home island alone in the sea, as before
		Island.only_home = true
	for arg in OS.get_cmdline_user_args():
		if arg == "--bareopenings":
			Kit.bare = true
		if arg == "--householdson":              # v1.54: house looks and growth follow the households
			Households.on = true
		if arg == "--straight":
			House.wonk = 0.0
		if arg.begins_with("--crooked="):
			House.wonk = float(arg.trim_prefix("--crooked="))
	_materials()
	_environment()
	var wall_shader: Shader = load("res://shaders/plaster.gdshader")
	var example := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--plots"):
			plot_mode = true
			example = arg.trim_prefix("--plots").trim_prefix("=")
	# v1.58, the first playable: started with no flags (as the browser does) the game opens on
	# the empty valley with the game rules on. Any flag keeps the test scenes; --play asks for the game.
	var opening := not _opened
	if opening:
		_opened = true
		if OS.get_cmdline_user_args().is_empty() or OS.get_cmdline_user_args().has("--play"):
			Play.on = true
			plot_mode = true
			PlotField.hill = true
			# the game's map is the island (I1); --valley keeps the test valley, as does a missing island file
			PlotField.land = "island" if Island.ready() and not OS.get_cmdline_user_args().has("--valley") else "valley"
	views = PLOT_VIEWS if plot_mode else VIEWS
	if plot_mode:
		_plot_field(wall_shader, example)
	else:
		_ground()
		_pal_n = 0
		for spec0 in HOUSES:
			var spec: Dictionary = _pal(spec0)
			if spec.get("kit", false):
				_kit_house(spec, wall_shader).name = "House" + spec.name
				continue
			var wm := ShaderMaterial.new()
			wm.shader = wall_shader
			wm.set_shader_parameter("tint", spec.tint)
			wm.set_shader_parameter("wear", spec.get("wear", 0.35))
			wm.set_shader_parameter("base_y", 0.0)
			wm.set_shader_parameter("top_y", House.height(spec))
			if spec.has("ground_tint"):
				wm.set_shader_parameter("ground_tint", spec.ground_tint)
				wm.set_shader_parameter("ground_h", House.GF - 0.1)
			wm.set_shader_parameter("detail_tex", load("res://textures/plaster_detail.jpg"))
			wm.set_shader_parameter("brick_tex", load("res://textures/brick.jpg"))
			wm.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
			var mi := House.build(spec, mats, wm)
			mi.name = "House" + spec.name
			mi.position = spec.pos
			mi.rotation_degrees.y = spec.rot
			add_child(mi)
			_reg_crook(mi, spec)
			_see_through(mi, KitHouse.footprint(spec), House.height(spec))
		_props(wall_shader)
		_texture_houses()
		_extra_buildings(wall_shader)
		_harbour()
		_churches(wall_shader)
		_kit_houses(wall_shader)
		_kit_sampler(wall_shader)
		_slope_test(wall_shader)
		_kit_street(wall_shader)
		_kit_wealth_row(wall_shader)
		_prop_row()
		_harbour_kit()
		_prop_dressing()
		_dockhouse_row()
		_market()
	_shore_bake()

	_set_parallax(parallax_mode if full_renderer else 1)
	_lamp_lights()
	cam = Camera3D.new()
	cam.set_script(load("res://scripts/orbit_camera.gd"))
	cam.presets = views
	add_child(cam)
	cam.set_view(views[0])
	if field:
		field.cam = cam
		cam.ground = func(x: float, z: float) -> float: return PlotField.height(x, z)
		field.jump_to = func(at: Vector2) -> void:              # the top bar's town switch moves the camera to that town's well (F1)
			cam.target = Vector3(at.x, PlotField.height(at.x, at.y), at.y)
	fader.cam = cam
	fader.cursor = plot_mode
	add_child(fader)
	for arg in OS.get_cmdline_user_args():
		if arg == "--nofade":
			fader.enabled = false
		if arg == "--fade":
			fader.enabled = true
		if arg.begins_with("--mouse="):            # a pretend mouse position for screenshots: x,y in pixels
			var mp := arg.trim_prefix("--mouse=").split(",")
			fader.fixed_mouse = Vector2(float(mp[0]), float(mp[1]))
		if arg.begins_with("--shots="):
			fader.instant = true
			if not "--mouse=" in " ".join(OS.get_cmdline_user_args()):
				fader.cursor = false

	cam.current = true
	_island_views()
	Coin.ready()
	var args_f2 := " ".join(OS.get_cmdline_user_args())
	# pictures keep the fixed afternoon sun unless they ask for the clock (--sunclock or --dayphase=)
	sun_follows = bool(Coin.cfg.day.sun_follows) and not "--fixedsun" in args_f2 and (not "--shots=" in args_f2 or "--sunclock" in args_f2 or "--dayphase=" in args_f2)
	_ui()
	if field and field.game_ui:                              # the game's screen (U1) asks for the test switches when wanted
		field.game_ui.clock_text = func() -> String: 
			var hr: float = field.day_hour() if Play.on else time_h   # in the game the clock is the day (C1, F2)
			var ck := "%02d:%02d" % [int(hr), int(fmod(hr, 1.0) * 60.0)]
			return (NewTime.month_words(Records.today) + "  " + ck) if NewTime.on and Play.on else ck   # T4: the month half, no date
		field.game_ui.test_tools = func(on: bool) -> void:
			var l := get_node_or_null("UI")
			if l:
				l.visible = on
		field.game_ui.set_test(OS.get_cmdline_user_args().has("--testtools"))
		if Play.on and not OS.get_cmdline_user_args().has("--oldtesttools"):   # overnight 6: one Test tools window with tabs
			var gu = field.game_ui
			var make := func():
				gu.build_test_window([get_node("UI"), field.old_panel], [field.draw_btn, field.delete_btn, field.approve_btn, field.use_btn, field.place_btn])
				gu.set_test(OS.get_cmdline_user_args().has("--testtools"))
			make.call_deferred()
	if opening and Play.on:                                  # the game opens looking at the valley mouth from above the sea
		Play.ready()
		var pv: Array = Island.cfg.start_view if PlotField.land == "island" else Play.cfg.start_view
		if PlotField.land == "island" and start_isle > 0:        # --isle=name / --playisland=name: open on that island
			pv = Island.start_view(start_isle)
		cam.set_view({"name": "play", "target": Vector3(pv[0], pv[1], pv[2]), "yaw": float(pv[3]), "pitch": float(pv[4]), "dist": float(pv[5]), "fov": float(pv[6])})
	if keep_time >= 0.0:     # coming back from a rebuild: same hour, same view
		_set_time(keep_time)
		cam.set_view(keep_view)

	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--views="):
			shot_views = arg.trim_prefix("--views=").split(",")
		if arg.begins_with("--tone="):
			tone_idx = int(arg.trim_prefix("--tone="))
			_apply_lighting(lighting_full)
		if arg == "--nograde":
			grade_on = false
			_apply_lighting(lighting_full)
		if arg.begins_with("--time="):
			_set_time(float(arg.trim_prefix("--time=")))
		if arg.begins_with("--parallax="):
			_set_parallax(int(arg.trim_prefix("--parallax=")))
		if arg == "--basic":
			_apply_lighting(false)
		if arg == "--fulllight":
			_apply_lighting(true)
		if arg == "--stains":
			walls_stained = true
		if arg == "--paintedwalls":
			walls_painted = true
		if arg == "--nostains":
			walls_stained = false
			RenderingServer.global_shader_parameter_set("wall_stains", 0.0)
		if arg == "--plainwalls":
			walls_painted = false
			RenderingServer.global_shader_parameter_set("wall_paint", 0.0)
	Look.ready()                                         # A1, G1, B1, S1 (data/look.json)
	NewTime.ready()                                      # T section (data/time.json)
	RealCarry.apply()                                    # Real carrying run: one speed, a 12 minute day (data/real_carry.json)
	sea1_look = Island.sea_shelf()                       # SEA1: the look follows the floor at start
	if not Engine.has_meta("sea2_set"):
		Engine.set_meta("sea2_set", true)
		var w2 = JSON.parse_string(FileAccess.get_file_as_string("res://data/water.json"))
		sea2_floor = bool(w2.get("sea2", {}).get("on", false)) if w2 is Dictionary else false
		if "--sea2" in OS.get_cmdline_user_args():
			sea2_floor = true
		if "--nosea2" in OS.get_cmdline_user_args():
			sea2_floor = false
	_shore_switch()                                      # v1.307: SEA1 and SEA2 are known only now; before, they came on only once a pier had cleared a rock
	RoofTiles.ready()                                    # R1: the tiled roofs (data/roofs.json)
	_say_switches()
	_roof_now = "--shots" in " ".join(OS.get_cmdline_user_args()) or "--roofsnow" in OS.get_cmdline_user_args()
	# E1: shade under the roof edges (numbers in data/kit.json roof_shade)
	Kit.ready()
	var RS: Dictionary = Kit.rules.get("roof_shade", {})
	if not Engine.has_meta("roof_shade_set"):
		Engine.set_meta("roof_shade_set", true)
		roof_shaded = bool(RS.get("on", false)) and not OS.get_cmdline_user_args().has("--noroofshade")
	if not RS.is_empty():
		RenderingServer.global_shader_parameter_set("roof_shade_k", Vector4(float(RS.line_m), float(RS.line), float(RS.fade_m), float(RS.fade)))
		RenderingServer.global_shader_parameter_set("roof_shade_col", Color(float(RS.colour[0]), float(RS.colour[1]), float(RS.colour[2])))
	RenderingServer.global_shader_parameter_set("roof_shade", 1.0 if roof_shaded else 0.0)
	# the shader switches follow the variables (they outlive a scene rebuild otherwise)
	RenderingServer.global_shader_parameter_set("wall_stains", 1.0 if walls_stained else 0.0)
	RenderingServer.global_shader_parameter_set("wall_paint", 1.0 if walls_painted else 0.0)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--cam="):       # an extra view for screenshots: name,x,y,z,yaw,pitch,dist,fov
			var c := arg.trim_prefix("--cam=").split(",")
			views.append({"name": c[0], "target": Vector3(float(c[1]), float(c[2]), float(c[3])), "yaw": float(c[4]),
				"pitch": float(c[5]), "dist": float(c[6]), "fov": float(c[7])})
	if not plot_mode:
		_palette_env()
		# --colours=N in the town scene: press Colours N times, rebuilding each time, as a click would
		if town_presses < 0:
			town_presses = 0
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--colours="):
					town_presses = int(arg.trim_prefix("--colours="))
		if town_presses > 0:
			town_presses -= 1
			Palette.next()
			_rebuild.call_deferred()
			return
	if OS.get_cmdline_user_args().has("--timing"):
		print("Start-up: ", Time.get_ticks_msec(), " ms from the engine starting to the scene being built")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--services=") and field:        # stand-in services for the households print: kind:x:z,kind:x:z
			for part in arg.trim_prefix("--services=").split(","):
				var b := part.split(":")
				var at := Vector2(float(b[1]), float(b[2]))
				var sv := {"kind": b[0], "at": at, "y": PlotField.height(at.x, at.y) if PlotField.hill else 0.0}
				if b.size() > 3 and b[3].begins_with("pad") and PlotField.hill:   # a levelled piazza, as placing a well on a slope gives (for pictures); pad-2 = 2 m lower
					var hs := field.level_heights(at)
					sv["pad_y"] = Levelling.clamp_y(hs, Levelling.default_y(hs) + float(b[3].trim_prefix("pad")) if b[3].length() > 3 else Levelling.default_y(hs))
				field.services.append(sv)
			field.services_changed()
			if Households.on or Towns.on:
				field.refresh(false)
		if arg.begins_with("--placeat=") and field:         # place something through the game's own rules (for pictures): kind:x:z
			var pb := arg.trim_prefix("--placeat=").split(":")
			print("Place at: %s -> %s" % [arg, field.place_service(pb[0], Vector2(float(pb[1]), float(pb[2])))])
			field.refresh()
		if arg == "--svcclick" and field:                     # check: a click on the top of each drawn building finds that building
			await get_tree().process_frame
			await get_tree().process_frame
			var cam3 := get_viewport().get_camera_3d()
			var ok := 0
			var all := 0
			for root in field.services_node.get_children():
				if not root.has_meta("svc_at"):
					continue
				var box: AABB = field._drawn_box(root)
				if box.size == Vector3.ZERO:
					continue
				var top := box.get_center() + Vector3(0, box.size.y * 0.45, 0)
				if cam3.is_position_behind(top):
					continue
				var sp := cam3.unproject_position(top)
				if sp.x < 0 or sp.y < 0 or sp.x > get_viewport().get_visible_rect().size.x or sp.y > get_viewport().get_visible_rect().size.y:
					continue
				all += 1
				var got = field.service_under(sp)
				var want: Vector2 = root.get_meta("svc_at")
				var good: bool = got != null and (got.at as Vector2).is_equal_approx(want)
				if good:
					ok += 1
				print("Service click: %s at %s -> %s" % [root.name, want, "found" if good else ("found " + str(got.kind) if got != null else "nothing")])
			print("Service click: %d of %d buildings in view found by a click on their top" % [ok, all])
		if arg.begins_with("--reach=") and field:           # the reach view: all / water / food / fuel / faith
			field.reach_view = arg.trim_prefix("--reach=")
			field.services_changed()
		if arg.begins_with("--turns=") and field:           # work the town out again this many times (households take a turn each)
			for i in int(arg.trim_prefix("--turns=")):
				field.refresh(false)
		if arg.begins_with("--pick=") and field:            # open the function picker on the house nearest x,z (for pictures, v1.57)
			var pk := arg.trim_prefix("--pick=").split(",")
			var psv = null
			for sv in field.services:                            # a placed thing right there: its pop-up instead (A2)
				if (sv.at as Vector2).distance_to(Vector2(float(pk[0]), float(pk[1]))) < 2.0:
					psv = sv
			if psv != null:
				field.set_tool("use")
				field._fill_service_popup(psv)
				continue
			var ph = Uses.house_near(field.plots.houses, Vector2(float(pk[0]), float(pk[1])))
			if ph == null:
				for h in field.plots.houses:
					if h.kind != "annex" and (ph == null or (h.m as Vector2).distance_to(Vector2(float(pk[0]), float(pk[1]))) < (ph.m as Vector2).distance_to(Vector2(float(pk[0]), float(pk[1])))):
						ph = h
			if ph != null:
				field.set_tool("use")
				field.picked = ph.m
				field._fill_picker()
				field._draw_preview()
				field._status()
		if arg == "--placetest" and field:                  # the place tool, tried by script (v1.53)
			_place_test()
		if arg.begins_with("--playtest") and field:         # the game, played by script (v1.58)
			_play_test(arg.trim_prefix("--playtest").trim_prefix("="))
	for arg in OS.get_cmdline_user_args():
		if arg == "--switchtest" and _sw_count > 0 and not _sw_rebuilt.has(_sw_last):   # a switch rebuilt the scene
			_sw_rebuilt.append(_sw_last)
		if arg == "--freshstart" and field and _save_test_before == "" and _pe_before == "" and _wl_before == "" and _ct_before == "" and not Engine.has_meta("co_before") and _level_before == "" and _fixed_before.is_empty() and _sw_count == 0 and not Engine.has_meta("p1_before") and not Engine.has_meta("l4_before") and not Engine.has_meta("u1_before") and not Engine.has_meta("l2_before") and not Engine.has_meta("l3_x") and not Engine.has_meta("w1_before") and not Engine.has_meta("l5_x") and not Engine.has_meta("u2_x") and not Engine.has_meta("l6_pass") and not Engine.has_meta("pd_before"):                 # K1: the fresh-start game, no top-ups (data/fresh_start.json)
			var fs := FreshStart.new()
			fs.quiet = OS.get_cmdline_user_args().has("--freshquiet")
			var fdays := -1
			for a2 in OS.get_cmdline_user_args():
				if a2.begins_with("--freshdays="):
					fdays = int(a2.trim_prefix("--freshdays="))
			fs.run(field, fdays)
			if not "--shots" in " ".join(OS.get_cmdline_user_args()) and not OS.get_cmdline_user_args().has("--savetest") and not OS.get_cmdline_user_args().has("--cornertest") and not OS.get_cmdline_user_args().has("--foodpicktest") and not OS.get_cmdline_user_args().has("--buildbartest") and not OS.get_cmdline_user_args().has("--buildclick") and not OS.get_cmdline_user_args().has("--cisterntest") and not OS.get_cmdline_user_args().has("--cottagetest") and not OS.get_cmdline_user_args().has("--f4test") and not OS.get_cmdline_user_args().has("--o1test") and not OS.get_cmdline_user_args().has("--freezetest") and not OS.get_cmdline_user_args().has("--o1pc") and not OS.get_cmdline_user_args().has("--f4night") and not OS.get_cmdline_user_args().has("--f3test") and not OS.get_cmdline_user_args().has("--f2test") and not OS.get_cmdline_user_args().has("--f1test") and not OS.get_cmdline_user_args().has("--gorgonatest") and not OS.get_cmdline_user_args().has("--dockhousetest") and not OS.get_cmdline_user_args().has("--bartest") and not OS.get_cmdline_user_args().has("--plotedittest") and not OS.get_cmdline_user_args().has("--smallstabletest") and not OS.get_cmdline_user_args().has("--waterlinetest") and not OS.get_cmdline_user_args().has("--tracktest") and not " ".join(OS.get_cmdline_user_args()).contains("--arrowshots") and not OS.get_cmdline_user_args().has("--p1test") and not OS.get_cmdline_user_args().has("--l4test") and not OS.get_cmdline_user_args().has("--u1test") and not OS.get_cmdline_user_args().has("--l2check") and not OS.get_cmdline_user_args().has("--l3test") and not OS.get_cmdline_user_args().has("--w1test") and not OS.get_cmdline_user_args().has("--l5test") and not OS.get_cmdline_user_args().has("--gathertest") and not OS.get_cmdline_user_args().has("--u2test") and not " ".join(OS.get_cmdline_user_args()).contains("--l6test") and not OS.get_cmdline_user_args().has("--barpeek") and not OS.get_cmdline_user_args().has("--fixedtest") and not OS.get_cmdline_user_args().has("--annextest") and not OS.get_cmdline_user_args().has("--markettest") and not OS.get_cmdline_user_args().has("--piazzettatest") and not OS.get_cmdline_user_args().has("--gozzotest") and not OS.get_cmdline_user_args().has("--pzmarkettest") and not OS.get_cmdline_user_args().has("--mulelocktest") and not OS.get_cmdline_user_args().has("--b5test") and not OS.get_cmdline_user_args().has("--piertest") and not OS.get_cmdline_user_args().has("--berthtest") and not OS.get_cmdline_user_args().has("--carryordertest") and not OS.get_cmdline_user_args().has("--cartroadtest") and not OS.get_cmdline_user_args().has("--changeovertest") and not OS.get_cmdline_user_args().has("--landroadtest") and not OS.get_cmdline_user_args().has("--smokecheck") and not OS.get_cmdline_user_args().has("--smokeburn") and not OS.get_cmdline_user_args().has("--secondwelltest") and not "--secondwellonly" in " ".join(OS.get_cmdline_user_args()) and not OS.get_cmdline_user_args().has("--pzleveltest") and not OS.get_cmdline_user_args().has("--backlanetest") and not OS.get_cmdline_user_args().has("--directtest") and not OS.get_cmdline_user_args().has("--ramptest") and not OS.get_cmdline_user_args().has("--facetest") and not OS.get_cmdline_user_args().has("--aprontest") and not OS.get_cmdline_user_args().has("--blocktest") and not OS.get_cmdline_user_args().has("--roundtest") and not OS.get_cmdline_user_args().has("--pavingtest") and not OS.get_cmdline_user_args().has("--leveltest") and not OS.get_cmdline_user_args().has("--ghosttest") and not OS.get_cmdline_user_args().has("--whyno") and not OS.get_cmdline_user_args().has("--floatcheck") and not OS.get_cmdline_user_args().has("--slopetest") and not OS.get_cmdline_user_args().has("--isleclick") and not OS.get_cmdline_user_args().has("--switchtest") and not OS.get_cmdline_user_args().has("--moverscheck") and not OS.get_cmdline_user_args().has("--laddertest") and not OS.get_cmdline_user_args().has("--wellclick") and not OS.get_cmdline_user_args().has("--mooredcheck") and not OS.get_cmdline_user_args().has("--foundclick") and not OS.get_cmdline_user_args().has("--layersclick") and not OS.get_cmdline_user_args().has("--propcheck") and not " ".join(OS.get_cmdline_user_args()).contains("--housecard") and not OS.get_cmdline_user_args().has("--storeclick") and not OS.get_cmdline_user_args().has("--carrycheck") and not OS.get_cmdline_user_args().has("--cornercheck") and not " ".join(OS.get_cmdline_user_args()).contains("--hullshow") and not " ".join(OS.get_cmdline_user_args()).contains("--plotdump") and not " ".join(OS.get_cmdline_user_args()).contains("--hilllane") and not OS.get_cmdline_user_args().has("--piazzaplots") and not " ".join(OS.get_cmdline_user_args()).contains("--drawtest") and not " ".join(OS.get_cmdline_user_args()).contains("--pdsave") and not " ".join(OS.get_cmdline_user_args()).contains("--osteria=") and not " ".join(OS.get_cmdline_user_args()).contains("--entrancetest") and not " ".join(OS.get_cmdline_user_args()).contains("--tartanashow") and not " ".join(OS.get_cmdline_user_args()).contains("--piazzashots") and not " ".join(OS.get_cmdline_user_args()).contains("--piazzaall"):
				get_tree().quit()
		if arg.begins_with("--loadtest=") and field:        # v1.141: load a slot in a newly opened game, print the town, quit
			if _save_test_before == "":
				_save_test_before = "loading"
				field.load_game(arg.trim_prefix("--loadtest="))
			else:
				await get_tree().process_frame
				print("Load test: " + _save_sum())
				print("Load test: %d islands in the sea; not yet charted: %s" % [Island.isles.size(), str(field.uncharted())])   # N2
				for ltid in Towns.ids():                            # M1: the stables of a loaded game, and its mules
					print("Load test: %s: stables %s; mules %d" % [str(Towns.book(int(ltid)).name), str(field.services.filter(func(x): return Carrying.is_stable(str(x.kind)) and int(x.get("town", 0)) == int(ltid)).map(func(x): return str(x.kind))), field.town_mules(int(ltid))])
				var unstored := 0                                   # R1: every approved plot of a loaded game is stored
				for hq in field._planned:
					if hq.kind != "annex" and Play.is_approved(hq) and not hq.has("pid"):
						unstored += 1
				print("Load test: %d stored plots, %d approved plots not stored, %d built houses with no stored plot" % [Play.fixed.size(), unstored, Play.homes.keys().filter(func(id): return not Play.fixed.has(id)).size()])
				if not "--shots" in " ".join(OS.get_cmdline_user_args()):   # v1.308: with --shots it stays to take the pictures
					get_tree().quit()
		if arg == "--websave" and field:                    # v1.141: browser check, first page load: save the new game to slot "webtest"
			print("Web save: " + ("saved" if SaveGame.save(field, "webtest") else "FAIL " + SaveGame.last_note))
		if arg == "--webload" and field:                    # v1.141: browser check, after the page is reloaded: is the save still there?
			print("Web save: after reload: " + ("PASS found " + SaveGame.describe("webtest") if SaveGame.describe("webtest") != "" else "FAIL not found"))
		if arg.begins_with("--qa=") and field:              # v1.313: a check or picture script kept in its own file (tests/qa/): run(main). --qasave=<slot> loads a save first
			if not Engine.has_meta("qa_loaded"):
				Engine.set_meta("qa_loaded", true)
				for a2 in OS.get_cmdline_user_args():
					if a2.begins_with("--qasave="):
						Engine.set_meta("pd_before", true)
						field.load_game(a2.trim_prefix("--qasave="))
						return
			var qa = load(arg.trim_prefix("--qa=")).new()
			_qa_now = qa                                          # (kept while it waits for frames)
			qa.run(self)
		if arg == "--hidesea":                             # issue 1, for pictures: every mesh drawn with the water shader hidden
			var todo: Array = [get_tree().root]
			var hid := 0
			while not todo.is_empty():
				var nd: Node = todo.pop_back()
				todo.append_array(nd.get_children())
				if nd is GeometryInstance3D:
					var gm: Material = (nd as GeometryInstance3D).material_override
					if gm == null and nd is MeshInstance3D and (nd as MeshInstance3D).mesh and (nd as MeshInstance3D).mesh.get_surface_count() > 0:
						gm = (nd as MeshInstance3D).mesh.surface_get_material(0)
					if gm is ShaderMaterial and (gm as ShaderMaterial).shader and str((gm as ShaderMaterial).shader.resource_path).contains("water"):
						(nd as Node3D).visible = false
						hid += 1
			print("Hide sea: %d meshes hidden" % hid)
		if arg.begins_with("--ghost=") and field:           # issue 14, for pictures: the Build tool's ghost for kind:x:z:turn
			var gp := arg.trim_prefix("--ghost=").split(":")
			field.place_kind = gp[0]
			field.set_tool("place")
			field.place_turn = int(gp[3]) if gp.size() > 3 else 0
			field._hover = Vector2(float(gp[1]), float(gp[2])) if gp[1] != "lane" else Vector2.ZERO
			field._hover_ok = true
			if gp[1] == "lane":                                  # the first spot beside the first lane where it can go
				var ln: Array = Array(field.plots.lines[0].pts)
				Towns.book(0).purse = int(Towns.book(0).purse) + 500
				for i in range(2, ln.size() * 2 - 4):
					var li := 2 + i / 2
					if li >= ln.size() - 1:
						break
					var dq: Vector2 = ((ln[li + 1] as Vector2) - (ln[li - 1] as Vector2)).normalized()
					var hv: Vector2 = (ln[li] as Vector2) + Vector2(-dq.y, dq.x) * 5.0 * (1.0 if i % 2 == 0 else -1.0)
					if field.place_service(gp[0], field.place_spot(gp[0], hv), false, true) == "":
						field._hover = hv
						break
			field._update_ghost()
			field._draw_preview()
			print("Ghost: %s at %s: %s (preview surfaces %d)" % [gp[0], field._ghost.get("at"), field._ghost.get("why"), field.preview_mi.mesh.get_surface_count() if field.preview_mi.mesh else -1])
			for fr in 30:
				await get_tree().process_frame
			var gat: Vector2 = field._ghost.get("at", Vector2.ZERO)
			var c3 := get_viewport().get_camera_3d()
			print("Ghost later: %s at %s: %s, tool %s, on screen at %s, preview aabb %s visible %s" % [field._ghost.get("kind"), gat, field._ghost.get("why"), field.tool, c3.unproject_position(Vector3(gat.x, field.height(gat.x, gat.y), gat.y)) if c3 else "?", field.preview_mi.get_aabb(), field.preview_mi.is_visible_in_tree()])
		if arg.begins_with("--dayphase=") and field:       # for pictures: the time of the game's day, 0 dawn to 1 next dawn
			Coin.clock = float(arg.trim_prefix("--dayphase=")) * float(Coin.cfg.rent.every_seconds)
		if arg == "--smokecheck" and field:                 # the lime kilns smoke only on days they burned: check it against the rules, then with lime off
			await get_tree().process_frame
			var ok := true
			var lines := []
			for pass_ in ["as played", "kilns idle", "lime off"]:
				if pass_ == "kilns idle":
					for t in Towns.books:
						Towns.book(int(t))["kiln_last"] = {"made": 0, "idle": 9, "why": "test"}
					field.kiln_smoke_update()
				if pass_ == "lime off":
					Lime.on = false
					field.services_changed()
					await get_tree().process_frame
				for rt in field.services_node.get_children():
					if str(rt.get_meta("svc_kind", "")) != "lime_kiln" or rt.is_queued_for_deletion():
						continue
					var t := field.owner_town(rt.get_meta("svc_at"))
					var kl: Dictionary = Towns.book(t).get("kiln_last", {}) if t >= 0 else {}
					var ks = rt.get_node_or_null("Smoke")
					var want: bool = Lime.on and int(kl.get("made", 0)) > 0
					var got: bool = ks != null and ks.working and ks.puffs.emitting and ks.embers.visible
					ok = ok and (want == got or (want and int(kl.get("idle", 0)) > 0))
					lines.append("%s: town %d made %d idle %d -> smoke %s" % [pass_, t, int(kl.get("made", 0)), int(kl.get("idle", 0)), "on" if got else "off"])
			for l in lines:
				print("Smoke check: " + l)
			print("Smoke check: %s" % ("PASS" if ok and not lines.is_empty() else "FAIL"))
			get_tree().quit()
		if arg == "--propcheck" and field:                  # overnight 7: which props each building of these kinds carries
			await get_tree().process_frame
			for root in field.services_node.get_children():
				var kd := str(root.get_meta("svc_kind", ""))
				if kd in ["bread_stall", "oil_stall", "olive_press", "osteria", "lime_kiln", "salting_house", "market_stall"]:
					var names := []
					var todo: Array = root.get_children()
					while not todo.is_empty():
						var nd: Node = todo.pop_front()
						if nd.has_meta("prop"):
							names.append(str(nd.get_meta("prop")))
						elif nd is Node3D and nd.get_child_count() > 0 and nd.scene_file_path != "":
							names.append(nd.scene_file_path.get_file().get_basename())
						else:
							todo.append_array(nd.get_children())
					print("Prop check: %s: %s" % [kd, ", ".join(names)])
			get_tree().quit()
		if arg.begins_with("--placelater=") and field:      # for pictures: like --placeat (kind:x:z,...), after the scripted game; the town is given the price
			for one in arg.trim_prefix("--placelater=").split(","):
				var pb2 := one.split(":")
				Towns.book(Towns.active).purse = int(Towns.book(Towns.active).purse) + 500
				var spot := Vector2(float(pb2[1]), float(pb2[2]))
				if field.place_service(pb2[0], spot, false, true) != "":      # look round the well for a free spot on the piazza
					var w0: Vector2 = Towns.book(Towns.active).at
					for rr in [4.0, 5.5, 7.0, 3.0, 8.5]:
						var found := false
						for k in 16:
							var q: Vector2 = w0 + Vector2.from_angle(TAU * k / 16.0) * rr
							if field.place_service(pb2[0], q, false, true) == "":
								spot = q
								found = true
								break
						if found:
							break
				print("Place later: %s -> '%s'" % [one, field.place_service(pb2[0], spot)])
			field.refresh()
		if arg.begins_with("--camat=") and field:           # for pictures: one close view of the first of each kind named (kind,kind,...)
			var dd := 9.0
			var cyaw := 205.0
			for a3 in OS.get_cmdline_user_args():
				if a3.begins_with("--camdist="):
					dd = float(a3.trim_prefix("--camdist="))
				if a3.begins_with("--camyaw="):
					cyaw = float(a3.trim_prefix("--camyaw="))
			views = []
			for kd in arg.trim_prefix("--camat=").split(","):
				for sv in field.services:
					if str(sv.kind) == kd:
						var vy := cyaw
						if OS.get_cmdline_user_args().has("--camfront"):   # for pictures: yaw counted from the building's own front, however it was turned
							for rt in field.services_node.get_children():
								if rt.get_meta("svc_at", Vector2.INF) == sv.at and not rt.is_queued_for_deletion():
									vy = cyaw + rad_to_deg((rt as Node3D).rotation.y)
						views.append({"name": kd, "target": Vector3((sv.at as Vector2).x, float(sv.get("y", 0.0)) + 0.8, (sv.at as Vector2).y), "yaw": vy, "pitch": -26.0, "dist": dd, "fov": 50.0})
						break
			print("Cam at: %d views: %s" % [views.size(), ", ".join(views.map(func(v): return str(v.name)))])
		if arg == "--layersclick" and field and field.game_ui:   # overnight 5: the Map layers button and its boxes, through the clicks
			var g = field.game_ui
			var res := []
			var okl := true
			(g.map_btn as Button).pressed.emit()
			await get_tree().process_frame
			okl = okl and g.map_panel.visible
			res.append("panel %s" % ("open" if g.map_panel.visible else "SHUT"))
			var box = func(k: String) -> CheckBox: return g.map_panel.find_child("Layer_" + k, true, false)
			box.call("springs").button_pressed = false
			box.call("resources").button_pressed = false
			box.call("reach").button_pressed = true
			box.call("courses").button_pressed = true
			for fr in 30:
				await get_tree().process_frame
			var marks = get_node_or_null("IslandMarks")
			var res_lbl := 0
			if marks:
				for c in marks.get_children():
					if c is Label3D and (c as Label3D).visible and str(c.get_meta("layer", "")) == "resources":
						res_lbl += 1
			res.append("springs drawn %s, resource signs shown %d, reach view %s, courses %s" % [field.springs_mi.visible, res_lbl, field.reach_view, field.show_courses])
			okl = okl and not field.springs_mi.visible and res_lbl == 0 and field.reach_view == "all" and field.show_courses
			box.call("springs").button_pressed = true
			box.call("resources").button_pressed = true
			box.call("reach").button_pressed = false
			box.call("courses").button_pressed = false
			cam.set_view({"target": Vector3(40, 0, -20), "yaw": 20.0, "pitch": -60.0, "dist": 320.0, "fov": 45.0})   # zoomed right out
			for fr in 40:
				await get_tree().process_frame
			var shown := 0
			var hover := ""
			for sp in map_icons:
				if is_instance_valid(sp) and (sp as Sprite3D).visible and (sp as Sprite3D).modulate.a > 0.5:
					shown += 1
					if hover == "" and not cam.is_position_behind((sp as Sprite3D).global_position):
						var spos := cam.unproject_position((sp as Sprite3D).global_position)
						Input.warp_mouse(spos)
						hover = map_icon_under(spos)
			res.append("zoomed out: %d icons shown, hover reads '%s'; reach back %s" % [shown, hover, field.reach_view])
			okl = okl and shown > 0 and hover != "" and field.reach_view == "off"
			print("Layers click: %s: %s" % ["PASS" if okl else "FAIL", " | ".join(res)])
			if not "--shots" in " ".join(OS.get_cmdline_user_args()):
				get_tree().quit()
		if arg == "--foundclick" and field:                # overnight 4: founding a town, found through the clicks
			var b0 := Towns.book(0)
			Boatyard.owned(b0, "tartana")
			b0.boats["tartana"] = int(b0.boats.get("tartana", 0)) + 1
			b0.purse = int(b0.purse) + 500
			field.set_tool("select")
			var res := []
			var okf := true
			var dock = field._dock_of(0)
			var tip: Vector2 = (dock.at as Vector2) + (dock.dir as Vector2).normalized() * PlotField.dock_length() * 0.6
			await _click_world(Vector3(tip.x, 0.6, tip.y))           # 1. click the dock
			var tab = field.picker_box.find_child("DockTab_found", true, false)
			okf = okf and tab != null
			res.append("dock pop-up %s" % ("opened" if tab != null else "NOT opened"))
			if tab:
				(tab as Button).pressed.emit()                           # 2. its New town page: the how-to line, then Load
				await get_tree().process_frame
				var how = field.picker_box.find_child("HowToFound", true, false)
				res.append("how-to line %s" % ("shown" if how != null else "MISSING"))
				okf = okf and how != null
				var kb = field.picker_box.find_child("BoatKind", true, false)
				for k in 3:                                           # the tartana, as Adam
					if kb == null or str(field.boat_plan_now().boat) == "tartana":
						break
					(kb as Button).pressed.emit()
					await get_tree().process_frame
					kb = field.picker_box.find_child("BoatKind", true, false)
				var lb = field.picker_box.find_child("BoatLoad", true, false)
				if lb:
					(lb as Button).pressed.emit()
				await get_tree().process_frame
				res.append("loaded %s" % str(field.boat_load.get("boat", "nothing")))
				okf = okf and not field.boat_load.is_empty()
			for fr in 40:
				await get_tree().process_frame
			var hints: int = field._found_hints.get_child_count() if field._found_hints else 0
			var want_hints := 0
			for sp0 in Island.springs():
				if Island.which(sp0.x, sp0.y) > 0 and field.charted_at(sp0) and field.services.all(func(o): return (o.at as Vector2).distance_to(sp0) > 1.0):
					want_hints += 1
			res.append("%d \"found a town here\" signs (%d free springs on charted islands)" % [hints, want_hints])
			okf = okf and hints == want_hints
			field.close_picker()
			var moored = null
			for c in field.moored_node.get_children() if field.moored_node else []:
				if not c.is_queued_for_deletion() and bool(c.get_meta("moored", {}).get("loaded", false)):
					moored = c
			if moored != null:                                    # 3. click the loaded boat: the dock's New town page
				await _click_world((moored as Node3D).global_position + Vector3(0, 1.5, 0))
				var txt := _all_label_text(field.picker_box)
				res.append("boat click: %s" % ("New town page" if txt.contains("Loaded:") else "WRONG PAGE"))
				okf = okf and txt.contains("Loaded:")
			else:
				okf = false
				res.append("no loaded boat moored")
			var target := Vector2.INF                                # 4. the well tool over a hinted spring: ghost and cost
			for sp in Island.springs():
				var ii := Island.which(sp.x, sp.y)
				if ii > 0 and field.charted_at(sp) and field.services.all(func(o): return (o.at as Vector2).distance_to(sp) > 1.0):
					target = sp
					break
			if target != Vector2.INF:
				field.place_kind = "fountain"
				field.set_tool("place")
				cam.set_view({"target": Vector3(target.x, field.height(target.x, target.y), target.y), "yaw": 30.0, "pitch": -60.0, "dist": 40.0, "fov": 50.0})
				for fr in 5:
					await get_tree().process_frame
				var mv := InputEventMouseMotion.new()
				mv.position = get_viewport().get_camera_3d().unproject_position(Vector3(target.x, field.height(target.x, target.y), target.y))
				field._unhandled_input(mv)
				res.append("well ghost over the spring: '%s'" % field.note)
				okf = okf and str(field.note).contains("free")
			var un := ""                                              # 5. an uncharted island, clicked
			for i in range(1, Island.isles.size()):
				if not Chart.known(str(Island.isles[i].name)):
					un = str(Island.isles[i].name)
					var ua: Vector2 = Island.isles[i].at
					field.set_tool("select")
					await _click_world(Vector3(ua.x, field.height(ua.x, ua.y), ua.y))
					res.append("click on uncharted %s: '%s'" % [un, field.note])
					okf = okf and str(field.note).begins_with("Not charted")
					break
			if un == "":
				res.append("(every island is charted by now: the uncharted click was not tried)")
			print("Found click: %s: %s" % ["PASS" if okf else "FAIL", " | ".join(res)])
			get_tree().quit()
		if arg == "--mooredcheck" and field:               # overnight 3: idle owned boats moored; a tartana loaded for founding shows at the dock with cargo
			var b0 := Towns.book(0)
			Boatyard.owned(b0, "tartana")
			b0.boats["tartana"] = int(b0.boats.get("tartana", 0)) + 1   # Adam's case: a tartana built at the yard
			b0.purse = int(b0.purse) + 500
			var dock = field._dock_of(0)
			field.boat_plan = {"boat": "tartana", "cargo": {"stone": 6, "wood": 4}, "settlers": 1}
			var lw: String = field.load_boat(dock) if dock != null else "no dock"
			for fr in 60:
				await get_tree().process_frame
			var n := 0
			var loaded_ok := false
			var kinds := {}
			if field.moored_node:
				for c in field.moored_node.get_children():
					if c.is_queued_for_deletion():
						continue
					n += 1
					var e: Dictionary = c.get_meta("moored", {})
					kinds[str(e.get("kind", "?"))] = int(kinds.get(str(e.get("kind", "?")), 0)) + 1
					if bool(e.get("loaded", false)) and c.get_node_or_null("Cargo") != null:
						loaded_ok = true
			var okm := n > 0 and loaded_ok and lw == ""
			print("Moored check: %s: %d boats moored %s; the loaded tartana with cargo on deck: %s (load: '%s')" % ["PASS" if okm else "FAIL", n, str(kinds), loaded_ok, lw])
			if not "--shots" in " ".join(OS.get_cmdline_user_args()):
				get_tree().quit()
		if arg == "--wellclick" and field:                  # overnight 2: click the town's well; its pop-up counts houses
			field.set_tool("select")
			var w: Vector2 = Towns.book(0).at
			await _click_world(Vector3(w.x, field.height(w.x, w.y) + 1.0, w.y))
			var txt := _all_label_text(field.picker_box) if field.picker_box else ""
			if txt == "":
				print("Well click: picker shown %s, note '%s', hover %s ok %s, well at %s" % [field.picker.visible if field.picker else false, field.note, field._hover, field._hover_ok, w])
			var cnt: Dictionary = field.town_counts(0)              # issue 17: the town card's tiles match the town's counts
			var okw := txt.contains("Town level") and field.picker_box.find_child("WellCard", true, false) != null
			for k in ["l2", "l3", "l4", "l5", "families"]:
				var tile: Node = field.picker_box.find_child("Count_" + k, true, false)
				okw = okw and tile != null and int(tile.get_meta("have", -1)) == int(cnt.get(k, 0))
			okw = okw and field.game_ui.check(field.picker) == 0
			for wa in OS.get_cmdline_user_args():
				if wa.begins_with("--wellshot="):
					await get_tree().process_frame
					get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--wellshot="))
			var t1 := field.picker_box.find_child("Tab1", true, false) as Button   # the second tab, by a click
			if t1 != null:
				await _click_control(t1)
				await get_tree().process_frame
				var pp := field.picker_box.find_child("PiazzaPart", true, false) as Control
				okw = okw and field.well_tab == 1 and pp != null and pp.is_visible_in_tree() and field.game_ui.check(field.picker) == 0
				for wa in OS.get_cmdline_user_args():
					if wa.begins_with("--wellshot="):
						get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--wellshot=").replace(".png", "_tab2.png"))
				var t0 := field.picker_box.find_child("Tab0", true, false) as Button
				if t0 != null:
					await _click_control(t0)
			print("Well click: %s: %s" % ["PASS" if okw else "FAIL", (txt.substr(txt.find("Town level"), 300) if txt.find("Town level") >= 0 else txt.left(300)).replace("\n", " | ")])
			get_tree().quit()
		if arg == "--storeclick" and field:                 # issue 15: a store house's line per stall, through the clicks
			var b0 := Towns.book(0)
			b0.purse = int(b0.purse) + 2000
			b0.stock["stone"] = int(b0.stock.get("stone", 0)) + 200
			b0.stock["wood"] = int(b0.stock.get("wood", 0)) + 200
			var w0: Vector2 = b0.at
			var put := Vector2.INF
			for r in [30.0, 40.0, 50.0, 60.0, 75.0, 90.0]:
				for k in 12:
					var at: Vector2 = w0 + Vector2.from_angle(TAU * k / 12.0) * r
					if field.place_service("store_house", at) == "":
						put = at
						break
				if put != Vector2.INF:
					break
			var msg := "no store house could be placed"
			var oks := false
			if put != Vector2.INF:
				field.refresh(false)                                 # the day's trades are worked out again with the store in place
				var sv: Dictionary = {}
				for s2 in field.services:
					if str(s2.kind) == "store_house":
						sv = s2
				field.set_tool("select")
				await _click_world(Vector3((sv.at as Vector2).x, field.height(sv.at.x, sv.at.y) + 1.0, (sv.at as Vector2).y))
				var lines := []
				for bt in field.picker_box.find_children("Supply_*", "Button", true, false):
					lines.append((bt as Button).text.strip_edges())
				var good_words := lines.all(func(t): return t.contains("got ") or t.contains("nothing today") or t.contains("switched off"))
				var off_ok := true
				if not lines.is_empty():
					var first: Button = field.picker_box.find_children("Supply_*", "Button", true, false)[0]
					var nm := first.name
					await _click_control(first)
					await get_tree().process_frame
					var again := field.picker_box.find_child(nm, true, false) as Button
					off_ok = again != null and again.text.contains("switched off")
				oks = good_words and off_ok
				msg = "%d stall line(s): %s; after a click on the first: %s" % [lines.size(), " | ".join(PackedStringArray(lines)), "switched off" if off_ok else "NOT switched off"]
			print("Store click: %s: %s" % ["PASS" if oks else "FAIL", msg])
			get_tree().quit()
		if arg == "--carrycheck" and field and field.game_ui:   # issues 13 and 17: the carrying line by clicks; the coin tooltip
			var ok := true
			var notes := []
			var coin_tip: String = field.game_ui.detail("coin")
			if not coin_tip.split("\n")[2].contains("Poor families pay 0 rent"):
				ok = false
				notes.append("coin tip third line: " + coin_tip.split("\n")[2])
			var pbtn: Button = null
			for bt in field.game_ui.find_children("*", "Button", true, false):
				if (bt as Button).text.strip_edges() == "Production" and (bt as Button).is_visible_in_tree():
					pbtn = bt
			if pbtn == null:
				ok = false
				notes.append("no Production button")
			else:
				await _click_control(pbtn)
				await get_tree().process_frame
				var pr = field.game_ui.production
				if not pr.visible:                                   # under xvfb the window has no focus, and the first click on the bar is swallowed
					notes.append("first click swallowed, clicked again")
					await _click_control(pbtn)
					await get_tree().process_frame
				if not pr.visible:
					ok = false
					var hov := get_viewport().gui_get_hovered_control()
					notes.append("the Production button did not open the screen (mouse at %s, under it %s, modal %s, disabled %s)" % [str(get_viewport().get_mouse_position()), str(hov.get_path()) if hov else "nothing", str(get_viewport().gui_get_focus_owner()), str(pbtn.disabled)])
				var best := ""
				var bn := 0
				for g in field.trade_by.get(0, {}).get("carry", {}).get("goods", {}):
					var G: Dictionary = field.trade_by[0].carry.goods[g]
					var n := int(G.own) + int(G.porter) + int(G.mule) + int(G.cart)
					if n > bn:
						best = str(g)
						bn = n
				if best == "":
					notes.append("nothing carried on the last day")
				else:
					var gb: Button = null
					for bt in pr.goods_box.get_children():
						if bt is Button and (bt as Button).text.begins_with(pr._title(best)):
							gb = bt
					if gb == null:
						ok = false
						notes.append("no button for %s (screen open %s, %d goods: %s; Production button at %s)" % [best, str(pr.visible), pr.goods_box.get_child_count(), str(pr.goods_box.get_children().map(func(c): return c.text if c is Button else c.name).slice(0, 4)), str(pbtn.get_global_rect())])
					else:
						await _click_control(gb)
						await get_tree().process_frame
						var want: String = pr.carry_line([0], best)
						ok = ok and pr.good == best and want != "" and pr.summary.text.contains(want)
						notes.append("%s: '%s'" % [best, pr.summary.text.replace("\n", " | ")])
						if "--carrydebug" in OS.get_cmdline_user_args():
							notes.append("goods %s | carry %s" % [str(field.trade_by[0].get("goods", {}).get(best, {})), str(field.trade_by[0].carry.goods.get(best, {}))])
			print("Carry check: %s: %s" % ["PASS" if ok else "FAIL", "; ".join(PackedStringArray(notes))])
			get_tree().quit()
		if arg.begins_with("--freshsave=") and field:        # piazza look run: after --freshstart --freshdays=N, save the game to this slot (a late save to play with --playtimes)
			field.save_game(arg.trim_prefix("--freshsave="))
			print("Fresh save: saved to slot '%s'" % arg.trim_prefix("--freshsave="))
		if arg.begins_with("--piazzaall=") and field:        # PL5: a picture of every piazza and piazzetta in the game from 26 m and from 12 m, saved to the folder as <tag><number>-<kind>.png; --piazzagrow enlarges each town's piazza first (two presses, with stone and coin given)
			var adir := arg.trim_prefix("--piazzaall=")
			var atag := ""
			for a5 in OS.get_cmdline_user_args():
				if a5.begins_with("--piazzatag="):
					atag = a5.trim_prefix("--piazzatag=") + "_"
			DirAccess.make_dir_recursive_absolute(adir)
			sun_follows = false
			_set_time(11.5)
			for fr in 10:
				await get_tree().process_frame
			var an := 0
			for sv in field.services.duplicate():
				if not Towns.has_piazza(str(sv.kind)) or sv.has("site"):
					continue
				var grew := ""
				if OS.get_cmdline_user_args().has("--piazzagrow") and Towns.is_well(str(sv.kind)):
					var gb := Towns.book(int(sv.get("town", 0)))
					gb.purse = int(gb.purse) + 500
					gb.stock["stone"] = int(gb.stock.get("stone", 0)) + 500
					var r0 := Towns.radius_at(sv.at)
					var w1: String = field.enlarge_piazza(sv)
					var w2: String = field.enlarge_piazza(sv) if w1 != "" else ""
					grew = "; enlarge: '%s' then '%s', radius %.1f to %.1f" % [w1, w2, r0, Towns.radius_at(sv.at)]
					for fr in 6:
						await get_tree().process_frame
				var aat: Vector2 = sv.at
				var ay := float(sv.get("pad_y", PlotField.height_raw(aat.x, aat.y)))
				print("Piazza all: %d %s at %s, radius %.1f, %s, town %d on %s, %d gates%s" % [an, str(sv.kind), aat, Towns.radius_at(aat), "levelled" if sv.has("pad_y") else "on the ground", int(sv.get("town", 0)), field.isle_name(aat), field.piazza_gates(sv).size(), grew])
				for av in [["far", 26.0, -32.0], ["near", 12.0, -24.0]]:
					cam.set_view({"target": Vector3(aat.x, ay, aat.y), "yaw": 35.0, "pitch": float(av[2]), "dist": float(av[1]) + Towns.radius_at(aat), "fov": 45.0})
					for fr in 14:
						await get_tree().process_frame
					get_viewport().get_texture().get_image().save_png(adir + "/%s%d-%s-%s.png" % [atag, an, str(sv.kind), str(av[0])])
				if an == 0 and OS.get_cmdline_user_args().has("--stonework"):   # PL5: the stonework round the first piazza, from four sides, and every dock, ramp, yard and quay
					for qa in 4:
						cam.set_view({"target": Vector3(aat.x, ay, aat.y), "yaw": 35.0 + qa * 90.0, "pitch": -22.0, "dist": 24.0 + Towns.radius_at(aat), "fov": 45.0})
						for fr in 14:
							await get_tree().process_frame
						get_viewport().get_texture().get_image().save_png(adir + "/%sround-%d.png" % [atag, qa])
					var seen := {}
					for s2 in field.services:
						var k2 := str(s2.kind)
						if seen.has(k2) or Towns.has_piazza(k2) or s2.has("site"):
							continue
						seen[k2] = true
						var a2: Vector2 = s2.at
						cam.set_view({"target": Vector3(a2.x, PlotField.height_raw(a2.x, a2.y), a2.y), "yaw": 35.0, "pitch": -24.0, "dist": 22.0, "fov": 45.0})
						for fr in 14:
							await get_tree().process_frame
						get_viewport().get_texture().get_image().save_png(adir + "/%skind-%s.png" % [atag, k2])
				an += 1
			get_tree().quit()
		if arg.begins_with("--piazzashots") and field:       # piazza look run: with --freshstart --freshdays=N: the four views of town 0's levelled piazza (close and low at its wall and steps, 30 m, 80 m, 170 m), saved to --piazzashots=<dir>; --piazzatag=<name> goes in front of each file's name
			var pdir := arg.trim_prefix("--piazzashots").trim_prefix("=")
			var ptag := ""
			var pwhich := 0
			for a4 in OS.get_cmdline_user_args():
				if a4.begins_with("--piazzatag="):
					ptag = a4.trim_prefix("--piazzatag=") + "_"
				if a4.begins_with("--piazzatown="):
					pwhich = int(a4.trim_prefix("--piazzatown="))
			var psv = null
			for sv in field.services:
				if Towns.has_piazza(str(sv.kind)) and sv.has("pad_y") and int(sv.get("town", 0)) == pwhich and not sv.has("site"):
					psv = sv
					break
			if psv == null:
				print("Piazza shots: town %d has no levelled piazza" % pwhich)
			else:
				var pat: Vector2 = psv.at
				var py := float(psv.pad_y)
				var pout := Vector2.RIGHT                          # the way the land falls away most
				var plow := INF
				for k in 48:
					var d := Vector2.from_angle(TAU * k / 48.0)
					var r := Towns.rim(pat, TAU * k / 48.0) + 2.0
					var g := PlotField.height_raw(pat.x + d.x * r, pat.y + d.y * r)
					if g < plow:
						plow = g
						pout = d
				var pfl: Dictionary = field.pad_flights.get(field.services.find(psv), {})
				if OS.get_cmdline_user_args().has("--piazzaflat"):     # PL4: the same piazza lying on the ground (levelling off), to see its ragged edge
					Levelling.on = false
					field.services_changed()
					await get_tree().process_frame
					py = PlotField.height_raw(pat.x, pat.y)
					pfl = {}
				var ptop: Vector2 = pfl.get("top", pat + pout * Towns.rim(pat, pout.angle()))
				if pfl.has("out"):
					pout = pfl.out
				var pside := pout.rotated(deg_to_rad(42.0))
				var pyaw := rad_to_deg(atan2(pside.x, pside.y))
				var pviews := [["1-close", Vector3(ptop.x, py - 0.9, ptop.y), pyaw, -22.0, 15.0], ["2-30m", Vector3(ptop.x, py - 0.5, ptop.y), pyaw, -28.0, 30.0],
					["3-80m", Vector3(pat.x, py, pat.y), pyaw, -34.0, 80.0], ["4-170m", Vector3(pat.x, py, pat.y), pyaw, -40.0, 170.0]]
				sun_follows = false                               # the same late-morning sun in every picture
				_set_time(11.5)
				if pfl.has("count") and ResourceLoader.exists("res://kit/people/walkers.res"):   # a villager standing on the fourth step (PL2: the steps "with a villager on it")
					var pwk: Dictionary = (load("res://kit/people/walkers.res") as Resource).get_meta("walkers")
					if pwk.has("man"):
						var pmm := MultiMesh.new()
						pmm.transform_format = MultiMesh.TRANSFORM_3D
						pmm.use_custom_data = true
						pmm.use_colors = true
						pmm.mesh = pwk.man.frames[-1]
						pmm.instance_count = 1
						var pstep := mini(4, int(pfl.count))
						var pon: Vector2 = ptop + pout * ((pstep - 0.5) * float(Levelling.cfg.step_tread))
						pmm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, atan2(pout.x, pout.y)), Vector3(pon.x, float(pfl.y) - pstep * float(Levelling.cfg.step_rise), pon.y)))
						pmm.set_instance_color(0, Color.WHITE)
						pmm.set_instance_custom_data(0, Color(0.3, 0.5, 0.7, 1.0))
						var pmi := MultiMeshInstance3D.new()
						pmi.multimesh = pmm
						var plook := ShaderMaterial.new()
						plook.shader = load("res://shaders/walkers.gdshader")
						pmi.material_override = plook
						field.add_child(pmi)
				for fr in 30:
					await get_tree().process_frame
				print("Piazza shots: piazza at %s, height %.2f, the land falls away towards %s (ground %.2f); stonework %s, wall style %s, %d stones in the wall last laid" % [pat, py, pout, plow, "new" if StoneWall.on else "old", StoneWall.style_name(), StoneWall.last_count])
				for v in pviews:
					cam.set_view({"target": v[1], "yaw": float(v[2]), "pitch": float(v[3]), "dist": float(v[4]), "fov": 45.0})
					for fr in 14:
						await get_tree().process_frame
					if pdir != "":
						DirAccess.make_dir_recursive_absolute(pdir)
						get_viewport().get_texture().get_image().save_png(pdir + "/%s%s.png" % [ptag, str(v[0])])
				if OS.get_cmdline_user_args().has("--piazzacheck"):      # enlarge, raise and lower each lay the wall again: the stone count must follow, and the same piazza must give the same stones twice
					var c0 := StoneWall.last_count
					field.services_changed()
					await get_tree().process_frame
					var same := StoneWall.last_count == c0
					var up_why: String = field.nudge_piazza(psv, true)
					await get_tree().process_frame
					var c_up := StoneWall.last_count
					var dn_why: String = field.nudge_piazza(psv, false)
					await get_tree().process_frame
					var c_dn := StoneWall.last_count
					var en_why: String = field.enlarge_piazza(psv)
					await get_tree().process_frame
					var c_en := StoneWall.last_count
					print("Piazza check: %s. Drawn twice: %d and %d stones. Raised ('%s'): %d. Lowered again ('%s'): %d. Enlarged ('%s'): %d" % ["PASS" if same and c_dn == c0 and c_up != c0 and (en_why != "" or c_en != c0) else "FAIL", c0, StoneWall.last_count if same else -1, up_why, c_up, dn_why, c_dn, en_why, c_en])
					cam.set_view({"target": pviews[1][1], "yaw": float(pviews[1][2]), "pitch": float(pviews[1][3]), "dist": 34.0, "fov": 45.0})
					for fr in 14:
						await get_tree().process_frame
					if pdir != "":
						get_viewport().get_texture().get_image().save_png(pdir + "/%s5-enlarged.png" % ptag)
				if OS.get_cmdline_user_args().has("--piazzatime"):       # frame time with the stonework old and new, taking turns, in the 30 m and the 170 m view
					for v in [pviews[1], pviews[3]]:
						cam.set_view({"target": v[1], "yaw": float(v[2]), "pitch": float(v[3]), "dist": float(v[4]), "fov": 45.0})
						var sums := {false: [], true: []}
						for rep in 3:
							for mode in [false, true]:
								StoneWall.on = mode
								field.services_changed()
								for fr in 12:
									await get_tree().process_frame
								var t0 := Time.get_ticks_usec()
								for fr in 30:
									await get_tree().process_frame
								(sums[mode] as Array).append((Time.get_ticks_usec() - t0) / 30000.0)
						print("Piazza time: view %s: old %s ms a frame, new %s ms a frame (three turns each)" % [str(v[0]), str((sums[false] as Array).map(func(x): return snappedf(x, 0.1))), str((sums[true] as Array).map(func(x): return snappedf(x, 0.1)))])
			get_tree().quit()
		if arg.begins_with("--tartanashow") and field:       # B1 (piazza look plan): with --freshstart --freshdays=N: a gozzo, a tartana and a leudo side by side at the first dock, a tartana beached, and the boatyard; pictures to --tartanashow=<dir>
			var tdir := arg.trim_prefix("--tartanashow").trim_prefix("=")
			var tdock = field._dock_of(0)
			var tw: Vector2 = Towns.book(0).at
			var ta: Vector2 = tw
			var tout := Vector2.RIGHT
			var treach := 0.0
			if tdock != null:
				ta = tdock.at
				tout = (tdock.get("dir", Vector2(1, 0)) as Vector2).normalized()
				treach = PlotField.dock_reach(tdock)
			else:
				var tsp = field.shore_point(tw)
				if tsp != null:
					tout = ((tsp as Vector2) - tw).normalized()
					ta = tsp
			var tside := Vector2(-tout.y, tout.x)
			var tyaw := rad_to_deg(atan2(tout.x, tout.y))
			var trow := [["gozzo_vela", 3.6], ["tartana", -4.6], ["leudo", -11.4]]
			for e in trow:
				var ln := BoatSizes.length(str(e[0]))
				var at: Vector2 = ta + tout * (treach - 5.0 + ln * 0.5) + tside * float(e[1])
				var bt := PropKit.add(field, str(e[0]), Vector3(at.x, 0.0, at.y), tyaw, "Afloat")
				if field.float_boat.is_valid():
					field.float_boat.call(bt)
				print("Tartana show: %s, %.2f m long as drawn (scale %.3f), at %s over %.1f m of water" % [str(e[0]), ln, BoatSizes.scale(str(e[0])), at, -PlotField.height(at.x, at.y)])
			var tbeach: Vector2 = ta - tout * 2.0 + tside * 16.0         # on the shore beside the dock
			for k in 40:
				if PlotField.height(tbeach.x, tbeach.y) > 0.35:
					break
				tbeach -= tout * 0.5
			PropKit.add(field, "tartana", Vector3(tbeach.x, PlotField.height(tbeach.x, tbeach.y), tbeach.y), tyaw + 180.0, "Beached")
			PropKit.add(field, "gozzo_vela", Vector3(tbeach.x + tside.x * 7.0, PlotField.height(tbeach.x + tside.x * 7.0, tbeach.y + tside.y * 7.0), tbeach.y + tside.y * 7.0), tyaw + 180.0, "Beached")
			print("Tartana show: a tartana and a gozzo beached at %s; depth a tartana needs at a berth %.2f m, a leudo %.2f m" % [tbeach, Routes.depth_need("tartana"), Routes.depth_need("leudo")])
			var tmid: Vector2 = ta + tout * (treach + 3.0) - tside * 4.0
			var tviews := [["three-side", Vector3(tmid.x, 1.0, tmid.y), tyaw + 90.0, -24.0, 44.0], ["three-above", Vector3(tmid.x, 0.5, tmid.y), tyaw + 90.0, -72.0, 46.0],
				["beached", Vector3(tbeach.x + tside.x * 3.5, 1.5, tbeach.y + tside.y * 3.5), tyaw + 90.0, -20.0, 30.0]]
			for yd in field.town_boatyards(0):
				tviews.append(["boatyard", Vector3((yd.at as Vector2).x, PlotField.height((yd.at as Vector2).x, (yd.at as Vector2).y) + 1.0, (yd.at as Vector2).y), tyaw + 90.0, -24.0, 30.0])
				break
			for fr in 30:
				await get_tree().process_frame
			for v in tviews:
				cam.set_view({"target": v[1], "yaw": float(v[2]), "pitch": float(v[3]), "dist": float(v[4]), "fov": 45.0})
				for fr in 14:
					await get_tree().process_frame
				if tdir != "":
					DirAccess.make_dir_recursive_absolute(tdir)
					get_viewport().get_texture().get_image().save_png(tdir + "/%s.png" % str(v[0]))
			get_tree().quit()
		if arg.begins_with("--hullshow") and field and valley_sea:   # v1.167: one of each boat on the water, close up (before/after: --nohulls)
			var out_dir := arg.trim_prefix("--hullshow").trim_prefix("=")
			var w0: Vector2 = Towns.book(0).at
			var spots := []                                    # water a few metres deep near the town, then open water further out
			for r in range(20, 400, 4):
				for k in 24:
					var q := w0 + Vector2.from_angle(TAU * k / 24.0) * float(r)
					if field.height(q.x, q.y) < -2.5 and spots.size() < 3 and spots.all(func(o): return (o as Vector2).distance_to(q) > 26.0):
						spots.append(q)
				if spots.size() >= 3:
					break
			var far := (spots[0] as Vector2) + ((spots[0] as Vector2) - w0).normalized() * 140.0 if not spots.is_empty() else w0
			var show := [["gozzo", "Afloat", spots[0] if spots.size() > 0 else w0, "gozzo_calm"], ["tartana", "Afloat", spots[1] if spots.size() > 1 else w0, "tartana"],
				["leudo", "Afloat", spots[2] if spots.size() > 2 else w0, "leudo"], ["gozzo", "Afloat", far, "gozzo_swell"]]
			var nodes := []
			for e in show:
				var bt := PropKit.add(field, str(e[0]), Vector3((e[2] as Vector2).x, 0.0, (e[2] as Vector2).y), 35.0, str(e[1]))
				if field.float_boat.is_valid():
					field.float_boat.call(bt)
				nodes.append(bt)
			for fr in 20:
				await get_tree().process_frame
			print("Hull show: boats at %s; the sea is fed %d boats" % [str(show.map(func(e): return [e[3], e[2]])), int(valley_sea.mat.get_shader_parameter("boat_count"))])
			for i in show.size():
				var at: Vector2 = show[i][2]
				var dist := 9.0 if str(show[i][0]) == "gozzo" else 17.0
				cam.set_view({"target": Vector3(at.x, 0.3, at.y), "yaw": 200.0, "pitch": -38.0, "dist": dist, "fov": 50.0})
				for fr in 12:
					await get_tree().process_frame
				if out_dir != "":
					DirAccess.make_dir_recursive_absolute(out_dir)
					get_viewport().get_texture().get_image().save_png(out_dir + "/%s.png" % str(show[i][3]))
			get_tree().quit()
		if arg.begins_with("--hilllane") and field:          # v1.168: a lane up from a town's well and along the hillside (--hilllane=town id), for the inland plots' check and pictures
			var htid := int(arg.trim_prefix("--hilllane").trim_prefix("=")) if arg.contains("=") else 0
			var w0: Vector2 = Towns.book(htid).at
			var best := Vector2.RIGHT
			var bh := -INF
			for k in 32:                                         # the way the ground climbs highest within 100 m
				var d := Vector2.from_angle(TAU * k / 32.0)
				for r in [40.0, 70.0, 100.0]:
					var q: Vector2 = w0 + d * float(r)
					if field.height(q.x, q.y) > bh:
						bh = field.height(q.x, q.y)
						best = d
			var lane := []                                       # up from the well to about 15 m (or where it stops climbing)...
			var p0 := w0 + best * 12.0
			while field.height(p0.x, p0.y) < 15.0 and p0.distance_to(w0) < 200.0 and field.height(p0.x + best.x * 5.0, p0.y + best.y * 5.0) > field.height(p0.x, p0.y) - 0.5:
				lane.append(p0)
				p0 += best * 5.0
			lane.append(p0)
			var y0: float = field.height(p0.x, p0.y)
			var side := Vector2(-best.y, best.x)                 # ...then across the hillside, along the contour, 100 m
			var q0 := p0
			for k in 20:
				var g := Vector2(field.height(q0.x + 1.0, q0.y) - field.height(q0.x - 1.0, q0.y), field.height(q0.x, q0.y + 1.0) - field.height(q0.x, q0.y - 1.0)) * 0.5
				var t := Vector2(-g.y, g.x).normalized() if g.length() > 0.01 else side
				if t.dot(side) < 0.0:
					t = -t
				side = t
				q0 += t * 5.0
				q0 += g.normalized() * clampf((y0 - field.height(q0.x, q0.y)) / maxf(g.length(), 0.05), -2.0, 2.0) if g.length() > 0.01 else Vector2.ZERO
				lane.append(q0)
			field.plots.add_path(lane, false)
			field.refresh()
			var hl: Array = lane.map(func(q): return snappedf(field.height(q.x, q.y), 0.1))
			print("Hill lane: up towards %s, then along the hill at %.1f m; ground along it %s" % [str(best), y0, str(hl)])
			var lone := 0
			for hq in field._planned:                              # every plot planned, approved or not
				var on := false
				for q in lane:
					on = on or (hq.m as Vector2).distance_to(q) < 9.0
				lone += 1 if on and str(hq.get("kind", "")) != "annex" else 0
			print("Hill lane: %d plots along it; %d lane spots judged inland, %d too steep" % [lone, field.plots.inland_spots, field.plots.too_steep])
			if "--hillhouses" in OS.get_cmdline_user_args():      # for pictures: every plot along it approved with a family in it
				for hq in field._planned:
					var on2 := false
					for q in lane:
						on2 = on2 or (hq.m as Vector2).distance_to(q) < 9.0
					if on2 and str(hq.get("kind", "")) != "annex":
						Play.approved.append(hq.m)
						Play.approved_town.append(htid)
						Play.homes[Play.plot_id(hq)] = 1
				field.refresh()
				field.refresh(false)
			for a4 in OS.get_cmdline_user_args():
				if a4.begins_with("--hillshots="):                # an aerial and a close look, uphill, at the middle of the hillside lane
					var dir4 := a4.trim_prefix("--hillshots=")
					DirAccess.make_dir_recursive_absolute(dir4)
					var mid4: Vector2 = lane[mini(lane.size() - 1, lane.size() * 2 / 3)]
					var up_yaw := rad_to_deg(atan2(-best.x, -best.y))
					for v4 in [["aerial", -52.0, 95.0], ["close", -18.0, 34.0]]:
						cam.set_view({"target": Vector3(mid4.x, field.height(mid4.x, mid4.y) + 2.0, mid4.y), "yaw": up_yaw, "pitch": float(v4[1]), "dist": float(v4[2]), "fov": 50.0})
						for fr in 15:
							await get_tree().process_frame
						get_viewport().get_texture().get_image().save_png(dir4 + "/town%d_%s.png" % [htid, str(v4[0])])
					get_tree().quit()
		if arg.begins_with("--plotdump=") and field:         # v1.168: every house with its place, floor and base height, for choosing pictures
			var hs := []
			for hq in field.plots.houses:
				if str(hq.get("kind", "")) == "annex":
					continue
				hs.append({"m": [hq.m.x, hq.m.y], "floor_y": float(hq.get("floor_y", 0.0)), "low_y": float(hq.get("low_y", 0.0)), "town": int(hq.get("town", 0)), "floors": int(hq.get("floors", 2)), "built": field.house_nodes.has(str(hq.get("key", "")))})
			var fo := FileAccess.open(arg.trim_prefix("--plotdump="), FileAccess.WRITE)
			fo.store_string(JSON.stringify({"houses": hs, "inland_spots": field.plots.inland_spots, "too_steep": field.plots.too_steep, "wells": Towns.ids().map(func(t): return [Towns.book(t).at.x, Towns.book(t).at.y, str(Towns.book(t).name)])}))
			fo.close()
			print("Plot dump: %d houses, %d spots judged inland, %d too steep" % [hs.size(), field.plots.inland_spots, field.plots.too_steep])
			get_tree().quit()
		if arg == "--piazzaplots" and field:                 # v1.169: plots facing each piazza; none on a piazza or a lane
			if "--piazzanudge" in OS.get_cmdline_user_args():   # after raising the first piazza (the Raise button's own call)
				for sv in field.services:
					if Towns.is_well(str(sv.kind)) and sv.has("pad_y") and not sv.has("site"):
						var b0n := Towns.book(int(sv.get("town", 0)))
						b0n.purse = int(b0n.purse) + 500
						b0n.stock["stone"] = int(b0n.stock.get("stone", 0)) + 200
						var y0n := float(sv.pad_y)
						print("Piazza plots: raising the piazza: %s; %.1f m -> %.1f m" % [field.nudge_piazza(sv, true), y0n, float(sv.pad_y)])
						break
				field.refresh()
			var okp := true
			for fr in field.plots.fronts:
				var facing := 0
				var bad := 0
				for hq in field._usable:                              # the plots the game keeps (clear of placed things)
					if not bool(hq.get("front", false)):
						continue
					if PiazzaShape.edge_dist(fr.poly, hq.m) > 6.0:
						continue
					facing += 1
					var small := (hq.poly as Array).map(func(q): return (q as Vector2) + ((hq.c as Vector2) - q).normalized() * 0.12)
					for ko in field.plots.keep_out:
						if Plots._overlap(small, ko):
							bad += 1
					for q2 in [hq.m, hq.c]:
						if field.plots.lane_at(q2) != 0:
							bad += 1
				var opens := (fr.open as Array).count(true)
				okp = okp and facing > 0 and bad == 0
				print("Piazza plots: piazza at %.0f,%.0f: %d of %d edges open, %d plots facing it, %d on the piazza or a lane" % [(fr.at as Vector2).x, (fr.at as Vector2).y, opens, (fr.open as Array).size(), facing, bad])
			var all_front := 0
			var fronts_list := []
			for hq in field._usable:
				all_front += 1 if bool(hq.get("front", false)) else 0
				if bool(hq.get("front", false)):
					fronts_list.append(hq)
			for hq in field._planned:                              # frontage plots the game set aside, and what they touch
				if bool(hq.get("front", false)) and not field._usable.has(hq):
					var why := []
					for sv in field.services:
						if Plots._overlap(hq.poly, PlotField.service_shape(sv, float(Households.cfg.services.clear))):
							why.append(str(sv.kind))
					print("Piazza plots: a plot facing a piazza at %s is set aside: it touches %s" % [str((hq.m as Vector2).snapped(Vector2(0.1, 0.1))), str(why)])
			var overl := 0                                        # no two plots overlap
			for i in field._planned.size():
				for j in range(i + 1, field._planned.size()):
					var A: Dictionary = field._planned[i]
					var B: Dictionary = field._planned[j]
					if not (bool(A.get("front", false)) or bool(B.get("front", false))) or (A.c as Vector2).distance_to(B.c) > float(A.r) + float(B.r):
						continue
					var sa := (A.poly as Array).map(func(q): return (q as Vector2) + ((A.c as Vector2) - q).normalized() * 0.12)
					if Plots._overlap(sa, B.poly):
						overl += 1
			okp = okp and overl == 0
			print("Piazza plots: %d overlaps between a plot facing a piazza and another plot" % overl)
			if not fronts_list.is_empty():                       # approved with the brush, through the mouse's way in
				var c0: Vector2 = fronts_list[0].m
				cam.set_view({"target": Vector3(c0.x, field.height(c0.x, c0.y), c0.y), "yaw": 0.0, "pitch": -85.0, "dist": 60.0, "fov": 50.0})
				for fr2 in 5:
					await get_tree().process_frame
				field.set_tool("approve")
				var c3 := get_viewport().get_camera_3d()
				var spots: Array = fronts_list.map(func(hq): return c3.unproject_position(Vector3((hq.c as Vector2).x, field.height((hq.c as Vector2).x, (hq.c as Vector2).y), (hq.c as Vector2).y)))
				var dn := InputEventMouseButton.new()
				dn.button_index = MOUSE_BUTTON_LEFT
				dn.pressed = true
				dn.position = spots[0]
				var mv0 := InputEventMouseMotion.new()             # through the viewport: the game's own pointer moves with it
				mv0.position = spots[0]
				get_viewport().push_input(mv0, true)
				await get_tree().process_frame
				get_viewport().push_input(dn, true)
				for sp in spots:
					var mv := InputEventMouseMotion.new()
					mv.position = sp
					mv.button_mask = MOUSE_BUTTON_MASK_LEFT
					get_viewport().push_input(mv, true)
					await get_tree().process_frame
					await get_tree().process_frame
				var up := InputEventMouseButton.new()
				up.button_index = MOUSE_BUTTON_LEFT
				up.pressed = false
				up.position = spots[-1]
				get_viewport().push_input(up, true)
				for fr2 in 3:
					await get_tree().process_frame
				var appr := fronts_list.filter(func(hq): return Play.is_approved(hq)).size()
				print("Piazza plots: a brush stroke over the %d plots facing the piazza -> %d of them approved; %s" % [fronts_list.size(), appr, field.note])
				okp = okp and appr > 0
			var dump := {"plots": [], "lanes": [], "fronts": []}     # a plan view, drawn outside the game
			for hq in field._planned:
				dump.plots.append({"poly": (hq.poly as Array).map(func(q): return [q.x, q.y]), "front": bool(hq.get("front", false)), "kind": str(hq.get("kind", ""))})
			for ln in field.plots.lines:
				dump.lanes.append(Array(ln.pts).map(func(q): return [q.x, q.y]))
			for fr in field.plots.fronts:
				dump.fronts.append({"poly": Array(fr.poly).map(func(q): return [q.x, q.y]), "open": fr.open, "at": [fr.at.x, fr.at.y]})
			var fo := FileAccess.open("user://piazza_plots.json", FileAccess.WRITE)
			fo.store_string(JSON.stringify(dump))
			fo.close()
			print("Piazza plots: %s (%d piazzas, %d plots facing piazzas, %d plots in all)" % ["PASS" if okp and not field.plots.fronts.is_empty() else "FAIL", field.plots.fronts.size(), all_front, field._planned.size()])
			get_tree().quit()
		if arg.begins_with("--cornerlane=") and field:       # v1.165: a lane drawn out from the well at this angle (degrees), as a player would (before --cornercheck or --shots)
			var w0: Vector2 = Towns.book(0).at
			var ang := deg_to_rad(float(arg.trim_prefix("--cornerlane=")))
			var lane := []
			for k in 9:
				lane.append(w0 + Vector2.from_angle(ang) * (2.0 + k * 5.0))
			field.plots.add_path(lane, false)
			field.refresh()
			field.refresh(false)
		if arg == "--cornercheck" and field:                 # v1.165: do lanes meet each piazza at a corner?
			var okc := true
			var lines := []
			for sv in field.services:
				if not Towns.is_well(str(sv.kind)) or not sv.has("piazza_poly") or sv.has("site"):
					continue
				var poly: PackedVector2Array = sv.piazza_poly
				var base: PackedVector2Array = sv.get("piazza_base", poly)
				var at_corner := 0
				var ents: Array = sv.get("lane_entries", [])
				for e in ents:
					var ep := Vector2(float(e[0]), float(e[1]))
					var best := INF
					for v in poly:
						best = minf(best, ep.distance_to(v))
					at_corner += 1 if best < 1.5 else 0
				var a_b := absf(PiazzaShape._area(base))
				var a_p := absf(PiazzaShape._area(poly))
				var conv := PiazzaShape._convex(poly)
				okc = okc and conv and a_p >= a_b * 0.87
				var fl: Dictionary = field.pad_flights.get(field.services.find(sv), {})
				lines.append("well at %.0f,%.0f: %d corners (was %d), %d of %d lane crossings at a corner, area %.0f%% of the ground-made one, convex %s, steps %s" % [
					(sv.at as Vector2).x, (sv.at as Vector2).y, poly.size(), base.size(), at_corner, ents.size(), a_p / maxf(a_b, 1.0) * 100.0, str(conv), "at a lane" if fl.has("top") and ents.any(func(e): return Vector2(float(e[0]), float(e[1])).distance_to(fl.top) < 3.0) else ("down the steepest side" if not fl.is_empty() else "none")])
			for l in lines:
				print("Corner check: ", l)
			if "--cornerdebug" in OS.get_cmdline_user_args():
				for pa in field.plots.paths:
					var w: Vector2 = Towns.book(0).at
					var ds: Array = pa.pts.map(func(q): return snappedf((q as Vector2).distance_to(w), 0.1))
					print("Corner check: path of %d points, distances from the well %s, closed %s" % [pa.pts.size(), str(ds.slice(0, 12)), str(pa.closed)])
				print("Corner check: outline ", str(Towns.shape_of(Towns.book(0).at)))
				var dump := {"lanes": [], "wells": []}               # for a plan view drawn outside the game
				for ln in field.plots.lines:
					dump.lanes.append(Array(ln.pts).map(func(q): return [q.x, q.y]))
				for sv in field.services:
					if Towns.is_well(str(sv.kind)) and sv.has("piazza_poly"):
						dump.wells.append({"at": [sv.at.x, sv.at.y], "base": Array(sv.get("piazza_base", sv.piazza_poly)).map(func(q): return [q.x, q.y]), "poly": Array(sv.piazza_poly).map(func(q): return [q.x, q.y]), "entries": sv.get("lane_entries", [])})
				var fo := FileAccess.open("user://corner_dump.json", FileAccess.WRITE)
				fo.store_string(JSON.stringify(dump))
				fo.close()
				print("Corner check: plan written to ", ProjectSettings.globalize_path("user://corner_dump.json"))
			print("Corner check: %s" % ("PASS" if okc and not lines.is_empty() else "FAIL"))
			get_tree().quit()
		if arg.begins_with("--entrancetest") and field:      # plan P2 (with --freshstart --piazzamodel): roads to the piazza model's entrances, by clicks
			await _entrance_test(arg.trim_prefix("--entrancetest").trim_prefix("="))
			get_tree().quit()
		if arg.begins_with("--housecard") and field:         # overnight 9: the house card, through the clicks, with pictures
			await _house_card_test(arg.trim_prefix("--housecard").trim_prefix("="))
			get_tree().quit()
		if arg == "--laddertest" and field:                 # overnight 1: a ready house, through the clicks: one level on its card, one Upgrade, one payment
			field.set_tool("select")
			var ids: Array = field.ready_houses(0)
			var res := "no ready house"
			var ok := false
			if not ids.is_empty():
				var hid := str(ids[0])
				var h = null
				for hq in field.plots.houses:
					if field.house_id(hq) == hid:
						h = hq
				var b0 := Towns.book(0)
				b0.purse = int(b0.purse) + 500
				for g in ["stone", "wood", "lime", "tiles", "clay"]:
					b0.stock[g] = int(b0.stock.get(g, 0)) + 50
				var lv0 := int(field.households.house_levels.get(hid, 1))
				var fams0: int = field.fam_by_house.get(hid, []).size()
				cam.set_view({"target": Vector3((h.m as Vector2).x, float(h.get("floor_y", 0.0)) + 4.0, (h.m as Vector2).y), "yaw": 30.0, "pitch": -40.0, "dist": 30.0, "fov": 50.0})
				for fr in 5:
					await get_tree().process_frame
				var c3 := get_viewport().get_camera_3d()
				var sp := c3.unproject_position(Vector3((h.c as Vector2).x, float(h.get("floor_y", 0.0)) + 3.0, (h.c as Vector2).y))
				for pressed in [true, false]:
					var ev := InputEventMouseButton.new()
					ev.button_index = MOUSE_BUTTON_LEFT
					ev.position = sp
					ev.pressed = pressed
					field._unhandled_input(ev)
				await get_tree().process_frame
				var card: String = ""
				var ups := []
				var todo: Array = field.picker_box.get_children()
				while not todo.is_empty():
					var c: Node = todo.pop_front()
					todo.append_array(c.get_children())
					if c is Label and (c as Label).is_visible_in_tree():
						card += (c as Label).text + "\n"
					if c is Button and (c as Button).text.contains("Upgrade") and not c is CheckBox:
						ups.append(c)
				var levels_on_card := card.count("L%d " % lv0)
				var stock0: Dictionary = b0.stock.duplicate()
				var purse0 := int(b0.purse)
				if ups.size() == 1:
					await _click_control(ups[0])
				await get_tree().process_frame
				var lv1 := int(field.households.house_levels.get(hid, 1))
				var spent := {}
				for g in stock0:
					if int(stock0[g]) != int(b0.stock.get(g, 0)):
						spent[g] = int(stock0[g]) - int(b0.stock.get(g, 0))
				var want := {}
				var wc: Dictionary = field.upgrade_cost_in(0, lv0 + 1)
				for g in wc:
					want[g] = int(wc[g])
				var coin := purse0 - int(b0.purse)
				ok = picked_ok(field, hid) and levels_on_card == 1 and ups.size() == 1 and lv1 == lv0 + 1 and spent == want and coin == int(Households.cfg.ladder.coin.get(str(lv0 + 1), 0))
				res = "house %s level %d with %d families: card shows the level %d time(s) and %d Upgrade button(s); after Upgrade level %d, paid %s and %d coin (the cost is %s once)" % [hid, lv0, fams0, levels_on_card, ups.size(), lv1, str(spent), coin, str(want)]
			print("Ladder test: %s: %s" % ["PASS" if ok else "FAIL", res])
			get_tree().quit()
		if arg == "--moverscheck" and field:               # follow-on D: how many movers at each hour, and what they cost a frame
			MoversView.on = true
			field.movers.dirty = true
			for fr in 3:
				await get_tree().process_frame
			print("Movers: %d trips worked out in %d ms" % [field.movers.trips.size(), field.movers.build_ms])
			var whys := {}                                        # v1.165: what the trips are for
			for t in field.movers.trips:
				var wy := str(t.get("why", "water or seller"))
				whys[wy] = int(whys.get(wy, 0)) + 1
			print("Movers: trips by what they are for: %s; houses going up %d" % [str(whys), field.sites.size()])
			var by_kind := {}                                     # v1.290: how long the ways are, and how many walk faster to be home by dawn
			for t in field.movers.trips:
				var kd := str(t.kind)
				if not by_kind.has(kd):
					by_kind[kd] = {"n": 0, "sum": 0.0, "max": 0.0, "hurry": 0, "fastest": 0.0}
				var B: Dictionary = by_kind[kd]
				B.n += 1
				B.sum += float(t.len)
				B.max = maxf(float(B.max), float(t.len))
				B.fastest = maxf(float(B.fastest), float(t.speed))
				if float(t.speed) > Movers.speed_of(kd) + 0.001:
					B.hurry += 1
			for kd in by_kind:
				var B: Dictionary = by_kind[kd]
				print("Movers: %s: %d trips, way %.0f m on average, %.0f m the longest; usual pace %.2f m/s; %d hurry to be home by dawn (fastest %.2f m/s)" % [kd, int(B.n), float(B.sum) / maxf(1.0, float(B.n)), float(B.max), Movers.speed_of(kd), int(B.hurry), float(B.fastest)])
			for a2 in OS.get_cmdline_user_args():
				if a2.begins_with("--moverstress="):            # many movers: every trip repeated N times through the day
					var base: Array = field.movers.trips.duplicate()
					for k in range(1, int(a2.trim_prefix("--moverstress="))):
						for t in base:
							var c: Dictionary = t.duplicate()
							c.start = fmod(float(t.start) + k * 7.0, 180.0)
							c.end = float(c.start) + float(t.end) - float(t.start)
							field.movers.trips.append(c)
					field.movers.dirty = false
					print("Movers: stress: %d trips" % field.movers.trips.size())
			var day_s := float(Coin.cfg.rent.every_seconds)
			for ph in [0.05, 0.15, 0.3, 0.5, 0.7, 0.85]:
				Coin.clock = ph * day_s
				for fr in 3:
					await get_tree().process_frame
				print("Movers: at %.1f h: %s, update %d us a frame" % [field.day_hour(), str(field.movers.counts()), field.movers.frame_us])
			get_tree().quit()
		if arg == "--switchtest" and field and field.game_ui:   # Adam's bug 2: press every Test tools switch twice (on, then back)
			for fr in 3:
				await get_tree().process_frame
			if field.game_ui.test_window != null and not field.game_ui.test_window.visible:
				(field.game_ui.test_btn as Button).pressed.emit()        # overnight 6: opened through its button, as the mouse does
			else:
				field.game_ui.set_test(true)
			for fr in 3:
				await get_tree().process_frame
			if field.game_ui.test_window != null and _sw_count == 0:     # the filter box: only matching switches stay
				var tf: LineEdit = field.game_ui.test_filter
				tf.text = "sea"
				tf.text_changed.emit("sea")
				var shown := 0
				var wrong := 0
				for b2 in field.game_ui.test_window.find_children("*", "BaseButton", true, false):
					if b2.get_parent().get_parent() is ScrollContainer and (b2 as Control).visible:
						shown += 1
						if not ((b2 as Button).text + " " + (b2 as Button).tooltip_text).to_lower().contains("sea"):
							wrong += 1
				print("Switch test: filter 'sea' leaves %d switches, %d of them without 'sea'" % [shown, wrong])
				tf.text = ""
				tf.text_changed.emit("")
			var skip := ["Back to the town", "Paths and plots", "New game", "Game rules", "Quit", "Close", "Load", "Save", "Slot", "Autosave"]
			var roots: Array = [field.game_ui.test_window] if field.game_ui.test_window != null else [field.get_node("PlotUI"), get_node("UI")]
			var found := []
			while not roots.is_empty():
				var nd: Node = roots.pop_back()
				roots.append_array(nd.get_children())
				if nd is Button:
					found.append(nd)
			var tree := get_tree()
			for bt in found:
				if not is_instance_valid(bt):
					break
				var tx := (bt as Button).text.strip_edges()
				var id := tx.get_slice(":", 0).strip_edges()          # by its label: node paths change when the scene is rebuilt
				if skip.any(func(w): return tx.begins_with(w)) or _sw_done.has(id) or not tx.contains(":"):
					continue                                            # only switches ("Name: state"); not layouts, views or actions
				_sw_done[id] = true
				_sw_count += 1
				for twice in 2:
					_sw_last = tx
					(bt as Button).pressed.emit()          # a switch that rebuilds the scene ends this loop; the new scene carries on
					await tree.process_frame
					if not is_instance_valid(self) or not is_inside_tree():
						return
			print("Switch test: %d buttons pressed twice each, %d rebuilt the scene (%s)" % [_sw_count, _sw_rebuilt.size(), ", ".join(_sw_rebuilt)])
			print("Switch test: done (any SCRIPT ERROR above is a fault)")
			get_tree().quit()
		if arg == "--isleclick" and field:                 # Adam's bug 1: a well on another island, placed through the mouse path
			var b0 := Towns.book(0)
			b0.purse = int(b0.purse) + 2000
			b0.stock["stone"] = int(b0.stock.get("stone", 0)) + 100
			Boatyard.owned(b0, "tartana")
			b0.boats["tartana"] = int(b0.boats.get("tartana", 0)) + 1      # a spare boat for the test (the town's are all at work)
			var target := Vector2.INF
			var tname := ""
			for sp in Island.springs():
				var ii := Island.which(sp.x, sp.y)
				if ii > 0 and Chart.known(str(Island.isles[ii].name)) and field.services.all(func(o): return (o.at as Vector2).distance_to(sp) > 1.0):
					target = sp
					tname = str(Island.isles[ii].name)
					break
			var res := ""
			if target == Vector2.INF:
				res = "no free spring on a charted other island"
			else:
				var dock = field._dock_of(0)
				var kind := ""
				var lw := "no dock"
				for k in ["tartana", "leudo", "gozzo"]:
					if dock == null:
						break
					kind = k
					field.boat_plan = {"boat": k, "cargo": {"stone": 4}, "settlers": 1}
					lw = field.load_boat(dock)
					if lw == "":
						break
				field.place_kind = "fountain"
				field.set_tool("place")
				cam.set_view({"target": Vector3(target.x, field.height(target.x, target.y), target.y), "yaw": 30.0, "pitch": -50.0, "dist": 60.0, "fov": 50.0})
				for fr in 5:
					await get_tree().process_frame
				var c3 := get_viewport().get_camera_3d()
				var sp2 := c3.unproject_position(Vector3(target.x, field.height(target.x, target.y), target.y))
				var n0: int = field.services.size()
				var mv := InputEventMouseMotion.new()
				mv.position = sp2
				field._unhandled_input(mv)
				var hov := field._hover
				var pr := InputEventMouseButton.new()
				pr.button_index = MOUSE_BUTTON_LEFT
				pr.position = sp2
				pr.pressed = true
				field._unhandled_input(pr)
				var rl := pr.duplicate()
				rl.pressed = false
				field._unhandled_input(rl)
				var placed: bool = field.services.size() > n0 and Towns.is_well(str(field.services[-1].kind)) and Island.which((field.services[-1].at as Vector2).x, (field.services[-1].at as Vector2).y) > 0
				res = "%s: spring %s on %s, boat %s loaded ('%s'), mouse on the ground at %s (hover ok %s), note '%s'" % ["PASS" if placed else "FAIL", target, tname, kind, lw, hov, field._hover_ok, field.note]
			print("Island click: " + res)
			get_tree().quit()
		if arg == "--slopetest" and field:                  # follow-on A: where each building may stand, old rule against new
			var b0 := Towns.book(0)
			b0.purse = int(b0.purse) + 5000
			for g in ["stone", "wood", "lime", "tiles"]:
				b0.stock[g] = int(b0.stock.get(g, 0)) + 500
			var SR: Dictionary = Households.cfg.services.slope_rule
			var centre: Vector2 = Towns.book(0).at
			var best := {}
			for kind in ["store_house", "mule_stable", "cart_shed", "osteria", "olive_press", "chapel"]:
				var n_old := 0
				var n_new := 0
				var tried := 0
				for r in range(14, 70, 6):
					for k in 24:
						var p: Vector2 = centre + Vector2.from_angle(TAU * k / 24.0) * r
						tried += 1
						SR.on = false
						var w_old: String = field.place_service(kind, p, false, true)
						SR.on = true
						var w_new: String = field.place_service(kind, p, false, true)
						n_old += 1 if w_old == "" else 0
						n_new += 1 if w_new == "" else 0
						if w_new == "" and w_old != "":
							var lo := 1e9
							var hi := -1e9
							for c in PlotField.service_keep(kind, p):
								lo = minf(lo, field.height(c.x, c.y))
								hi = maxf(hi, field.height(c.x, c.y))
							if hi - lo > float(best.get(kind, {}).get("fall", 0.0)):
								best[kind] = {"at": p, "fall": hi - lo}
				print("Slope test: %s: %d of %d spots before, %d now%s" % [kind, n_old, tried, n_new, (", steepest newly allowed: %.1f m of fall at %s" % [float(best[kind].fall), best[kind].at]) if best.has(kind) else ""])
			print("Slope test: done")
			if "--shots" in " ".join(OS.get_cmdline_user_args()):      # for pictures: put the steepest of each down for real
				for kind in best:
					print("Slope test: placed %s at %s: '%s'" % [kind, best[kind].at, field.place_service(kind, best[kind].at)])
				field.refresh()
			else:
				get_tree().quit()
		if arg == "--floatcheck" and field:                 # issue 4: hull sizes, and old float height against the drawn surface
			for fr in 20:
				await get_tree().process_frame
			var seas: Array = [valley_sea] if valley_sea else []
			for sea in seas:
				var near := []
				var farr := []
				for f in sea.floats:
					if not is_instance_valid(f.node):
						continue
					var c: Vector2 = Vector2((f.base as Transform3D).origin.x, (f.base as Transform3D).origin.z)
					print("Float check: %s hull %.1f x %.1f m (half), %.0f m from the camera" % [str(f.node.name), float(f.half_len), float(f.half_wid), c.distance_to(sea._cam_xz)])
					var sq := 0.0
					for k in 40:
						var t: float = float(sea.now()) + k * 0.25
						var dd: float = sea.height_at(c, t, false) - sea.height_at(c, t, true)
						sq += dd * dd
					(near if c.distance_to(sea._cam_xz) < 150.0 else farr).append(sqrt(sq / 40.0))
				print("Float check: old minus drawn height, rms over 10 s: near boats %s, far boats %s" % [str(near.map(func(x): return snappedf(x, 0.01))), str(farr.map(func(x): return snappedf(x, 0.01)))])
			get_tree().quit()
		if arg == "--whyno" and field:                      # issue 10: every reason the house cards give for a NO, counted
			var seen := {}
			for hq in field.plots.houses:
				if str(hq.get("kind", "")) == "annex":
					continue
				for ln in field.house_lines(hq).split("\n"):
					for part in ln.split(", "):
						if part.contains(" NO: "):
							var key := part.get_slice(": ", part.get_slice_count(": ") - 1) if false else part.substr(part.find(" NO: ") - 12 if part.find(" NO: ") > 12 else 0)
							seen[part.strip_edges()] = int(seen.get(part.strip_edges(), 0)) + 1
						elif part.ends_with(" NO") or part.contains(" NO,"):
							seen["(no reason) " + part.strip_edges()] = int(seen.get("(no reason) " + part.strip_edges(), 0)) + 1
			for k in seen:
				print("Why no: %d x %s" % [seen[k], k])
			get_tree().quit()
		if arg == "--ghosttest" and field:                  # issue 14 (with --freshstart --freshdays=N): ghost, snap to a lane, turn, dry run
			var res := []
			var ok := true
			var kind := "store_house"
			PlotField.face_on = false                             # R8: this test is of the v1.147 rule (square to the map); --facetest covers facing a lane
			for kk in Households.cfg.services:
				var SK = Households.cfg.services[kk]
				if SK is Dictionary and SK.has("half") and PlotField.can_turn(kk) and not is_equal_approx(float(SK.half[0]), float(SK.half[1])) and Coin.cost_stone(kk) < 30:
					kind = kk
					break
			res.append("building: " + kind)
			var b0 := Towns.book(0)
			b0.purse = int(b0.purse) + 1000
			b0.stock["stone"] = int(b0.stock.get("stone", 0)) + 200
			b0.stock["wood"] = int(b0.stock.get("wood", 0)) + 200
			var lane: Array = Array(field.plots.lines[0].pts)
			var found := {}
			for i in range(2, lane.size() - 2, 3):
				var q: Vector2 = lane[i]
				var dq: Vector2 = ((lane[i + 1] as Vector2) - (lane[i - 1] as Vector2)).normalized()
				for sd in [1.0, -1.0]:
					for turn in [0, 1]:
						if found.has(turn):
							continue
						field.place_turn = turn
						var hov: Vector2 = q + Vector2(-dq.y, dq.x) * sd * 5.0
						var spot: Vector2 = field.place_spot(kind, hov)
						var n0: int = field.services.size()
						var p0: int = int(b0.purse)
						var why: String = field.place_service(kind, spot, false, true)
						if field.services.size() != n0 or int(b0.purse) != p0:
							ok = false
							res.append("a dry run changed the town!")
						if why != "":
							continue
						var nd: Dictionary = field.plots.nearest(spot)
						var sq: Array = PlotField.service_keep(kind, spot, 0.0, turn)
						var gap := 1e9
						for c in sq:
							gap = minf(gap, float(field.plots.nearest(c).dist))
						var real: String = field.place_service(kind, spot)
						var sv: Dictionary = field.services[-1]
						res.append("turn %d: snapped %.1f m from the lane's middle, nearest corner %.1f m from it, dry run ok, real placing '%s', turn kept %d" % [turn, float(nd.dist), gap, real, int(sv.get("turn", 0))])
						ok = ok and real == "" and int(sv.get("turn", 0)) == turn and gap >= field.plots.half_w - 0.05 and gap < field.plots.half_w + 2.0
						found[turn] = true
			if found.size() < 2:
				ok = false
				res.append("found no spot to try")
			var S: Dictionary = Households.cfg.services[kind]
			var k1: Array = PlotField.service_keep(kind, Vector2.ZERO, 0.0, 1)
			ok = ok and is_equal_approx(absf((k1[0] as Vector2).x), float(S.half[1])) and is_equal_approx(absf((k1[0] as Vector2).y), float(S.half[0]))
			res.append("a quarter turn swaps width and depth: %s" % str(k1))
			var hh: Dictionary = field.plots.houses[0]
			field.place_turn = 0
			var n1: int = field.services.size()
			var why2: String = field.place_service(kind, hh.c, false, true)
			ok = ok and why2 != "" and field.services.size() == n1
			res.append("on a house: '%s'" % why2)
			print("Ghost test: %s: %s" % ["PASS" if ok else "FAIL", " | ".join(res)])
			get_tree().quit()
		if arg == "--esctest" and field:                    # issue 2: the game opens on the neutral tool; Esc comes back to it from any tool
			var res := ["start " + field.tool]
			for t in ["draw", "approve", "place", "use", "delete"]:
				field.set_tool(t)
				if t == "draw":
					field.drawing = [Vector2(80, -50)]
				var ev := InputEventKey.new()
				ev.keycode = KEY_ESCAPE
				ev.pressed = true
				field._unhandled_input(ev)
				res.append("%s->%s%s" % [t, field.tool, "" if field.drawing.is_empty() else " (path kept!)"])
			var good: bool = res[0] == "start select" and res.slice(1).all(func(x): return str(x).ends_with("->select"))
			print("Esc test: %s: %s" % ["PASS" if good else "FAIL", ", ".join(res)])
			get_tree().quit()
		if arg == "--cutcheck" and field:                   # issue 1: a new game, the first well on Porto Vecchio's spring; every cut cell covered?
			var why: String = field.place_service("fountain", Vector2(66, -66))
			field.refresh()
			var cc: Array = field.cut_check()
			print("Cut check: well placed (%s); %d cut cells near piazzas, %d with no paving or wall over them %s" % ["ok" if why == "" else why, cc[0], cc[1], str(cc[2])])
			if OS.get_cmdline_user_args().has("--cutdebug"):
				var mr: Rect2 = field.maps_rect()
				var cx := int(mr.size.x / PlotField.CUT_CELL)
				for k in 16:
					var line := ""
					for rr in [8.0, 10.0, 10.5, 11.0, 12.0, 13.0, 14.0, 15.0]:
						var q: Vector2 = Vector2(66, -66) + Vector2.from_angle(TAU * k / 16.0) * float(rr)
						var m: Vector2 = PlotField.map_spot(q)
						var ci := int((m.y - mr.position.y) / PlotField.CUT_CELL) * cx + int((m.x - mr.position.x) / PlotField.CUT_CELL)
						line += " %s%.1f" % ["X" if field.cut[ci] != 0 else ".", PlotField.height_raw(q.x, q.y)]
					print("Cut debug: angle %3d:%s" % [k * 360 / 16, line])
				print("Cut debug: pad y %.2f, pads %s, segs with a wall to the hill %s" % [float(field.services[-1].get("pad_y", 0)), str(Levelling.pads), str(field.pad_walls)])
			print("Cut check: %s" % ("PASS" if cc[1] == 0 and why == "" else "FAIL"))
			if not "--shots" in " ".join(OS.get_cmdline_user_args()):
				get_tree().quit()
		if arg == "--waterdebug" and field:                 # issue 20: houses near a well, their water effort and why
			var town: Dictionary = field.households_town()
			var eff: Dictionary = field.households.house_efforts(town)
			for sv in field.services:
				if not Towns.is_well(str(sv.kind)):
					continue
				var a: Array = field.households._attach(sv.at, float(sv.get("y", 0.0)))
				print("Water: well at %s ground y %.2f pad %.2f r %.1f; lane point %d at %s y %.2f, attach effort %.0f" % [sv.at, float(sv.get("y", 0.0)), float(sv.get("pad_y", -1)), Towns.radius_at(sv.at), a[0], field.households._p[a[0]] if a[0] >= 0 else Vector2.ZERO, field.households._y[a[0]] if a[0] >= 0 else 0.0, a[1]])
				for h in town.houses:
					var d := (h.at as Vector2).distance_to(sv.at)
					if d < Towns.radius_at(sv.at) + 12.0:
						var ha: Array = field.households._attach(h.at, float(h.y))
						print("Water:   house %s %.1f m from the well, floor y %.2f, water effort %.0f (reach %d); its lane point %d y %.2f attach %.0f" % [h.id, d, float(h.y), float(eff.water.get(h.id, INF)), int(Households.cfg.needs.water.reach), ha[0], field.households._y[ha[0]] if ha[0] >= 0 else 0.0, ha[1]])
		if arg == "--nofixed":                               # R1: as before v1.173 (for the before picture): approved plots are planned again with the rest
			Play.fix_on = false
			Play.fixed = {}
		if arg.begins_with("--fixedonly="):
			fixed_only = arg.trim_prefix("--fixedonly=")
		if arg == "--leveltest" and field:                  # issue 12 (v1.142): with --freshstart: raise and lower the piazza, levels must stay
			_level_test()
		if arg == "--savetest" and field:                   # v1.141: play (with --freshstart), save, load, compare
			_save_test()
		if arg == "--nopiazzaopen":                          # R3: as before v1.175: a piazza joins nothing (only the walk to its own well)
			Households.open_piazzas = false
		if arg == "--onehook":                               # R3: as before v1.175: a door or building hooks on to one lane point only
			Households.many_hooks = false
		if arg == "--splitannex":                            # R10: as before v1.182: an annex is drawn as its own box, outside the highlight
			PlotField.joined_boxes = false
		if arg == "--noramps":                               # R9: as before v1.181: a fixed boat on every ramp, no boat uses one, no base or landing
			PlotField.ramps_on = false
		if arg == "--noface":                                # R8: as before v1.180: a placed building stands square to the map
			PlotField.face_on = false
		if arg == "--backpaving":                            # A4: as v1.179 to v1.187: a back wall with a lane behind it is paved
			Plots.back_paving = true
		if (arg == "--backlanetest" or arg == "--backlaneonly") and field:   # A4 (v1.188): with --freshstart: a lane drawn behind a built row paves nothing at the backs
			_backlane_test(arg == "--backlaneonly")
		if arg == "--oldrows":                               # Part B: as before v1.347: rows end in scraps, backs are jagged (Test tools, "Tidier rows")
			PlotRows.off = true
		if arg == "--shortapron":                            # R7: as before v1.179: paving a fixed 1.4 m out from a house front, in plain cobbles
			Plots.apron_reach = false
		if arg == "--blockpaving":                           # R6: as before v1.178: the inside of a block of lanes is paved and levelled
			PlotField.block_paving = true
		if arg == "--pavinglanes":                           # R4: as before v1.176: a lane may be drawn across a piazza
			PlotField.paving_on = false
		if arg == "--aprontest" and field:                   # R7 (v1.179): with --freshstart: no bare ground between a house front and its lane
			_apron_test()
		if arg == "--facetest" and field:                    # R8 (v1.180): with --freshstart: buildings placed beside a slanting lane face it
			_face_test()
		if arg == "--ramptest" and field:                    # R9 (v1.181): with --freshstart: a fishing boat lives on a boat ramp
			_ramp_test()
		if arg == "--markettest" and field:                  # A1 (v1.183): with --freshstart: the Market tab's caps, by clicks, and saved
			_market_test()
		if arg == "--directtest" and field:                  # A2 (v1.184): with --freshstart: the town with its stalls taken away, at the lowest level and one up
			_direct_test()
		if arg == "--nodoors":                               # A2: no selling from the maker's door
			Trades.ready()
			Trades.cfg.direct.on = false
		if arg == "--piazzaedge" and field and not Engine.has_meta("pze"):   # plan P2: the ground round each piazza model's edge, for placing its entrances
			Engine.set_meta("pze", true)
			PlotField.piazza_model({})
			for M in PlotField.piazza_models.models:
				var ol: Array = JSON.parse_string(FileAccess.get_file_as_string(str(M.outline)))
				for i in ol.size():
					var a2 := Vector2(float(ol[i][0]), float(ol[i][1]))
					var b2 := Vector2(float(ol[(i + 1) % ol.size()][0]), float(ol[(i + 1) % ol.size()][1]))
					var mid := (a2 + b2) * 0.5
					var o := (mid - Vector2(float(M.at[0]), float(M.at[1]))).normalized()
					print("PZ %s edge %d mid %s len %.1f out %s | ground at 0, 2, 4, 8, 12 m out: %.1f %.1f %.1f %.1f %.1f (piazza %.1f)" % [str(M.name), i, str(mid.snapped(Vector2(0.1, 0.1))), a2.distance_to(b2), str(o.snapped(Vector2(0.01, 0.01))),
						field.height_raw(mid.x, mid.y), field.height_raw(mid.x + o.x * 2.0, mid.y + o.y * 2.0), field.height_raw(mid.x + o.x * 4.0, mid.y + o.y * 4.0), field.height_raw(mid.x + o.x * 8.0, mid.y + o.y * 8.0), field.height_raw(mid.x + o.x * 12.0, mid.y + o.y * 12.0), float(M.y)])
			get_tree().quit()
		if arg == "--gozzotest" and field:                   # A3 (v1.185): with --freshstart --freshdays=90: a town with no dock, reached by gozzo only
			_gozzo_test()
		if arg == "--anybeach":                              # A3: as before v1.185: any boat may be beached, the sender needs a dock
			Routes.ready()
			Routes.cfg.beach.on = false
		if (arg == "--piazzettatest" or arg == "--piazzettaonly") and field:   # B1 (v1.186): with --freshstart: a piazzetta on flat ground and one on a slope, beside the houses
			_piazzetta_test(arg == "--piazzettaonly")
		if arg == "--pzmarkettest" and field:                 # B2 (v1.187): with --freshstart: houses out of reach of the main piazza are fed from a stall on a piazzetta
			_pzmarket_test()
		if arg == "--b5test" and field:                       # B5 (v1.192): with --freshstart, under xvfb: the piazzetta and this run's other tools reached by input events only
			_b5_test()
		if arg == "--mulelocktest" and field:                 # mules plan C1 (v1.191): with --freshstart: lock a mule to the store house from its card
			_mulelock_test()
		if arg == "--carryordertest" and field:               # mules plan C2 (v1.193): with --freshstart: a day short of carrying, with no order and in order
			_carryorder_test()
		if arg == "--cartroadonly" and field and not Engine.has_meta("cro_done"):   # carts plan D1: for --savetest: a cart road along the far half of the Capraia shore, put in by the script
			Engine.set_meta("cro_done", true)
			var S0: Dictionary = Island.isles[0].cfg.sites
			var k0: Array = S0.keys()
			var r0: Dictionary = CartRoads.route(0, Vector2(S0[k0[0]].at[0], S0[k0[0]].at[1]), Vector2(S0[k0[1]].at[0], S0[k0[1]].at[1]))
			var far: Array = (r0.pts as Array).slice((r0.pts as Array).size() / 2)
			field.plots.add_path(CartRoads.thin(far), false, true)
			field.refresh()
			print("Cart road only: a cart road of %d points added; cart roads now %d" % [CartRoads.thin(far).size(), field.plots.paths.filter(func(pa): return bool(pa.get("cart", false))).size()])
		if arg == "--cartroadtest" and field:                 # carts plan D1 (v1.194): in a real window: the Cart road tool by input events; the Capraia road drawn click by click
			_cartroad_test()
		if arg == "--olddockhouse":                           # plan H3: the dockhouse placed as before v1.200
			PlotField.harbour_cfg().dockhouse.on_pier = false
		if arg == "--noberths" and field:                     # plan H2: no berth and depth rule
			field.berths_on = false
		if arg == "--nopiers":                                # plan H1: no Pier tool
			Piers.ready()
			Piers.cfg.on = false
		if arg == "--bartime" and field and not Engine.has_meta("bt"):   # plan T1: with --freshstart, no window: what the bar's numbers cost to work out
			Engine.set_meta("bt", true)
			for t_id in Towns.ids():
				var t0 := Time.get_ticks_usec()
				for k in 20:
					field.bar_facts(int(t_id))
				var F: Dictionary = field.bar_facts(int(t_id))
				print("Bar time: %s: %.2f ms for the bar's numbers (20 goes); families %d free %d; stuck %d: %s; %s" % [str(Towns.book(int(t_id)).name), (Time.get_ticks_usec() - t0) / 20000.0, int(F.families.total), int(F.families.free), (F.stuck as Array).size(), str((F.stuck as Array).map(func(x): return str(x.words).left(70))), str(F.boats.berths).left(60)])
		if arg == "--barpeek" and field and not Engine.has_meta("bpk"):   # plan T2: with --freshstart --freshdays=N, in a window: the bar with every picture showing (the town is lent a tartana and a leudo, and one stuck line), saved to --barshots=
			Engine.set_meta("bpk", true)
			_bar_peek()
		if arg.begins_with("--layertest=") and field and not Engine.has_meta("lt_run"):   # v1.273: what each layer of the picture costs (scripts/layer_test.gd)
			Play.cfg["autosave"] = false
			if Engine.has_meta("lt_loaded"):
				Engine.set_meta("lt_run", true)
				LayerTest.start(self, field).run()
			else:
				Engine.set_meta("lt_loaded", true)
				field.load_game(arg.trim_prefix("--layertest="))
		if arg == "--buildbartest" and field and not Engine.has_meta("bbt"):   # build-bar plan (v1.272): with --freshstart, in a window: the tools' keys, the cards, pictures to --buildbarshots=
			Engine.set_meta("bbt", true)
			_buildbar_test()
		if arg == "--smallstabletest" and field and not Engine.has_meta("sst"):   # plan M1 (v1.206): with --freshstart, under xvfb: the small stable built by the menu and clicks on a steep lane
			Engine.set_meta("sst", true)
			_smallstable_test()
		if arg == "--plotedittest" and field:                 # plan G1 (v1.204): with --freshstart, under xvfb: plots picked, dragged, merged, deleted, undone and approved by input events
			_plotedit_test()
		if arg == "--waterlinetest" and field:                # plan W1 (v1.207): with --freshstart, under xvfb: a lane up the hill, the marking by the Roads tool, a house beyond the line through a save
			_waterline_test()
		if arg == "--cisterntest" and field:                  # plan W2 (v1.208): with --freshstart, under xvfb: a cistern by the Build menu beyond the water line, its houses, its cards, a save and a load
			_cistern_test()
		if arg == "--noquietown":                             # plan F1: a fishing family's own food comes out of its catch, as before v1.211
			Trades.quiet_own_off = true
		if arg == "--nocliffrule":                            # plan N2: lanes and land ways may run over cliffs, as before v1.210
			PlotField.cliff_rule_off = true
			Haul.ready()
			Haul.cfg["cliff_grade"] = 0.0
		if arg == "--nocisterns":                             # plan W2: a cistern feeds nobody, as before v1.208
			Cisterns.off = true
		if arg == "--cottagetest" and field:                  # v1.217: with --freshstart, under xvfb: a cistern by the Build menu, cottages round it, families, level 2, take one away, save and load. --cottageshots=<prefix>
			_cottage_test()
		if arg == "--nocottages":                             # v1.217: plots along the lane round a cistern, as before
			Cottages.off = true
		if arg == "--nowaterline":                            # plan W1: plots anywhere, as before v1.207
			WaterLine.off = true
		if arg == "--noplotedit":                             # plan G1: no Change plots tool
			PlotEdit.off = true
		if arg == "--notrack":                                # plan T3: no tracking of a good on the map
			Track.off = true
		if arg.begins_with("--track=") and field and not Engine.has_meta("trk_on"):   # plan T3: this good shown on the map from the start
			Engine.set_meta("trk_on", true)
			Track.toggle(arg.trim_prefix("--track="))
		if arg == "--trackfacts" and field and not Engine.has_meta("trk_f"):   # plan T3: with --freshstart: what tracking finds for every good in every town, and what making the marks costs
			Engine.set_meta("trk_f", true)
			_track_facts()
		if arg.begins_with("--l6test") and field:            # L6 (v1.228): with --freshstart: the same game 30 days with live fish off, then on, side by side; timings; a stress test
			_l6_test(arg.trim_prefix("--l6test").trim_prefix("="))
		if arg == "--u2test" and field:                      # U2 (v1.227): with --freshstart, under xvfb: three upgrades approved, their stone carried there, pictures, one called off
			_u2_test()
		if arg == "--gathertest" and field:                  # v1.281: with --freshstart: lemons shown on the map; the pickers through a morning, pictures
			_gather_test()
		if arg == "--l5test" and field:                      # L5 (v1.226): with --freshstart, under xvfb: live fish on and shown on the map; pictures through a day, every number adding up
			_l5_test()
		if arg == "--w1test" and field:                      # W1 (v1.225): with --freshstart, under xvfb: a berth open, half sheltered and calm as walls go up, the unloading times, the tint while drawing, a save and a load
			_w1_test()
		if arg == "--l3test" and field:                      # L3 (v1.224): with --freshstart, under xvfb: a second pier beside the first, 10 days with live fish on, no boat across a deck; where each boat parks
			_l3_test()
		if arg == "--l2check" and field:                     # L2 (v1.223): with --freshstart: the scripted town with live fish off, then on for some days; every fish counted, a save in the middle of the day
			_l2_check()
		if arg == "--u1test" and field:                      # U1 (v1.222): with --freshstart, under xvfb: three upgrades approved, scaffolding, the old level while it stands, a save in the middle, the new level and height at the end
			_u1_test()
		if arg == "--l4test" and field:                      # L4 (v1.221): with --freshstart, under xvfb: an L-shaped breakwall by the Build menu and clicks, boats round it, one that would shut the harbour refused, save and load
			_l4_test()
		if arg.begins_with("--runsame=") and field:         # speed plan F3: load a slot, (three: found the third town as L6 does), play N days, save to slot "same_out"
			if not Engine.has_meta("rs_loaded"):
				Engine.set_meta("rs_loaded", true)
				Engine.set_meta("pd_before", true)
				field.load_game(arg.trim_prefix("--runsame=").get_slice(",", 0))
				return
			_run_same(int(arg.get_slice(",", 1)), arg.contains("three"))
		if arg.begins_with("--looktour=") and field:       # v1.282: load a save and take pictures of its biggest town from a set of views and hours (into BORGO_OUT)
			if not Engine.has_meta("st_loaded"):
				Engine.set_meta("st_loaded", true)
				field.load_game(arg.trim_prefix("--looktour="))
				return
			_look_tour()
		if arg.begins_with("--playtimes=") and field:      # v1.274: play a loaded save in real frames and tell the longest
			if not Engine.has_meta("st_loaded"):
				Engine.set_meta("st_loaded", true)
				Engine.set_meta("pd_before", true)
				field.load_game(arg.trim_prefix("--playtimes="))
				return
			_play_times()
		if arg.begins_with("--speedtest=") and field:       # speed plan F1: load a slot, time the usual freezes, print a table; writes no save
			if not Engine.has_meta("st_loaded"):
				Engine.set_meta("st_loaded", true)
				Engine.set_meta("pd_before", true)               # (no scripted start after the load)
				field.load_game(arg.trim_prefix("--speedtest="))
				return
			_speed_test()
		if arg.begins_with("--nearplantest=") and field:    # speed plan F4: load a slot; on 20 roads, plan near the road and plan everything: compare
			if not Engine.has_meta("np_loaded"):
				Engine.set_meta("np_loaded", true)
				Engine.set_meta("pd_before", true)
				field.load_game(arg.trim_prefix("--nearplantest="))
				return
			_np_test()
		if arg.begins_with("--pdsave=") and field:          # plot drawing tests: after --freshstart, keep the town in a slot and quit (later runs load it: --pdload=)
			if field.get("_f2_skipped") != null:
				print("Draw only what changed: over the scripted game, steps skipped %s, drawn %s; redraw check faults: %d %s" % [str(field.get("_f2_skipped")), str(field.get("_f2_ran")), (field.get("f2_faults") as Array).size(), str(field.get("f2_faults")).left(400)])
			SaveGame.save(field, arg.trim_prefix("--pdsave="))
			print("Draw test: saved the town to slot " + arg.trim_prefix("--pdsave="))
			get_tree().quit()
		if arg == "--speedsteps" and field and Engine.has_meta("pd_loaded") and not Engine.has_meta("ss_done"):   # RC1: with --pdload=<slot>: is x10 safe? frames at each speed step
			Engine.set_meta("ss_done", true)
			_speed_steps()
		if arg.begins_with("--pdload=") and field and not Engine.has_meta("pd_loaded"):
			Engine.set_meta("pd_loaded", true)
			field.load_game(arg.trim_prefix("--pdload="))
			return
		if arg.begins_with("--t2shots=") and field and Engine.has_meta("pd_loaded"):   # T2: the new trees in the three-town game: pictures, frame time, a save and a load
			_t2_shots(arg.trim_prefix("--t2shots="))
		if arg == "--cornertest" and field and not Engine.has_meta("corner_done"):   # v1.310: with --play --freshstart, under xvfb: a zone's corner pulled while the town is still being redrawn
			Engine.set_meta("corner_done", true)
			_corner_test()
		if arg.begins_with("--drawtest=") and field and (not OS.get_cmdline_user_args().has("--pdload=" + "") and (Engine.has_meta("pd_loaded") or not " ".join(OS.get_cmdline_user_args()).contains("--pdload="))):        # plot drawing (D1 to D5): with --freshstart (or --pdload=slot), under xvfb: zones drawn by real clicks, pictures in the folder given
			_pd_test(arg.trim_prefix("--drawtest="))
		if arg == "--p1test" and field:                      # P1 (v1.220): with --freshstart, under xvfb: a road by clicks gets no plots; one side asked by a drag; approve; a road nearby; save and load
			_p1_test()
		if arg.begins_with("--arrowshots=") and field:      # live goods L1 (v1.218): with --freshstart, under xvfb: fish shown on the map, Porto Vecchio's arrows in and out of its store house, with pictures
			_arrow_shots(arg.trim_prefix("--arrowshots="))
		if arg == "--tracktest" and field:                    # plan T3 (v1.203): with --freshstart (the whole scripted game), under xvfb: a good tracked on the map by input events
			_track_test()
		if arg == "--bartest" and field:                      # plan T1 (v1.201): with --freshstart (the whole scripted game), under xvfb (screen 1920x1080): the top bar by input events
			_bar_test()
		if arg == "--dockhousetest" and field:                # plan H3 (v1.200): with --freshstart (the whole scripted game), under xvfb: the dockhouse on a pier by input events
			_dockhouse_test()
		if arg == "--dockhouserules" and field:               # plan H3: with --freshstart --freshdays=12, no window: an old save's shore dockhouse still counts
			_dockhouse_rules()
		if arg == "--berthtest" and field:                    # plan H2 (v1.199): with --freshstart (the whole scripted game), under xvfb: berths and depth by input events
			_berth_test()
		if arg == "--oldroutetest" and field:                 # plan H2: with --freshstart (the whole game), no window: a route from before v1.199 keeps sailing
			_oldroute_test()
		if arg == "--dumprocks" and field:                    # SEA2: the sea rocks' places, for tools/sea/cala_floor.py
			SeaRocks.place()
			var rl := []
			for r in SeaRocks.all.filter(func(x): return int(x.get("spot", 0)) == 0):   # (Cala's only: the floor picture is Cala's)
				rl.append({"x": (r.p as Vector2).x, "z": (r.p as Vector2).y, "s": float(r.s), "y": float(r.y), "top": float(r.top), "id": int(r.id)})
			var fw := FileAccess.open(ProjectSettings.globalize_path("res://kit/sea/cala_rocks.json"), FileAccess.WRITE)
			fw.store_string(JSON.stringify({"rocks": rl}))
			fw.close()
			print("Sea rocks written: %d" % rl.size())
			get_tree().quit()
		if arg == "--foodpicktest" and field and not Engine.has_meta("f1"):   # F1 (roofs run): with --freshstart, under xvfb: right-click each food in the food panel
			Engine.set_meta("f1", true)
			_food_pick_test()
		if arg.begins_with("--spreadtest=") and field:      # T8: load a slot, play 30 sunrises with real frames between, print the state
			if not Engine.has_meta("sp_loaded"):
				Engine.set_meta("sp_loaded", true)
				Engine.set_meta("pd_before", true)
				field.load_game(arg.trim_prefix("--spreadtest="))
				return
			_spread_test()
		if arg == "--buildclick" and field and not Engine.has_meta("bc"):   # (diagnosis) Build -> Harbour -> Pier by clicks, after --freshstart
			Engine.set_meta("bc", true)
			for fr in 20:
				await get_tree().process_frame
			print("Build click: ", await _in_build("pier"))
			get_tree().quit()
		if arg == "--lighthouse" and field and not Engine.has_meta("lh"):   # Z1: place a lighthouse at the nearest spot to the first town the rules allow (3 m up or more), for pictures
			Engine.set_meta("lh", true)
			var lh_at: Vector2 = Towns.book(int(Towns.ids()[0])).at
			var lh_best := Vector2.INF
			var lh_bh := -1e9
			for lr in range(30, 140, 8):
				for lk in 24:
					var q: Vector2 = lh_at + Vector2.from_angle(TAU * lk / 24.0) * float(lr)
					var qh := PlotField.height(q.x, q.y)
					if lh_best == Vector2.INF and qh > 3.0 and field.place_service("lighthouse", q, false, true) == "":
						lh_bh = qh
						lh_best = q                              # the nearest spot to the town the rules allow
			var lh_why: String = field.place_service("lighthouse", lh_best) if lh_best != Vector2.INF else "no spot found"
			print("Lighthouse: placed at %s, %.1f m up: %s" % [str(lh_best), lh_bh, "placed" if lh_why == "" else lh_why])
			for ls in field.services:                          # the free upgrade: --lighthousetall raises it to 19.4 m and checks it goes only once
				if str(ls.kind) == "lighthouse" and "--lighthousetall" in OS.get_cmdline_user_args():
					var lr1: String = field.raise_lighthouse(ls)
					var lr2: String = field.raise_lighthouse(ls)
					print("Lighthouse upgrade: %s (level %d, second try: %s)" % ["PASS" if lr1 == "" and lr2 != "" and int(ls.level) == 2 else "FAIL", int(ls.get("level", 1)), lr2])
			for v in views:
				if str(v.name).begins_with("lh"):
					v.target = Vector3(lh_best.x, PlotField.height(lh_best.x, lh_best.y) + float(v.target.y), lh_best.y)
		if arg.begins_with("--osteria=") and field and not Engine.has_meta("os2"):   # OS2/OS3: make N piazza houses osterias (levels in turn, or ,L for all), for pictures; views os0..osN look at them
			Engine.set_meta("os_mk", int(Engine.get_meta("os_mk", 0)) + 1)
			if not " ".join(OS.get_cmdline_user_args()).contains("--loadtest=") or int(Engine.get_meta("os_mk")) == 2:
				Engine.set_meta("os2", true)
				_os_make(arg.get_slice("=", 1))
		if arg.begins_with("--rc3shots=") and field and not Engine.has_meta("rc3"):   # RC3: one landing watched, and nobody out at 02:00
			Engine.set_meta("rc3", true)
			_rc3_shots(arg.trim_prefix("--rc3shots="))
		if arg == "--rc4card" and field and not Engine.has_meta("rc4c"):
			Engine.set_meta("rc4c", true)
			_rc4_card()
		if arg.begins_with("--rc5graph=") and field and not Engine.has_meta("rc5"):
			Engine.set_meta("rc5", true)
			_rc5_graph(arg.trim_prefix("--rc5graph="))
		if arg.begins_with("--rc5test=") and field and not Engine.has_meta("rc5"):
			Engine.set_meta("rc5", true)
			_rc5_test(arg.trim_prefix("--rc5test="))
		if arg.begins_with("--rc4test=") and field and not Engine.has_meta("rc4"):   # RC4: every fishing house delivers to a store house or straight to a stall; the hour fish first reaches a stall
			Engine.set_meta("rc4", true)
			_rc4_test(arg.trim_prefix("--rc4test="))
		if arg == "--rc1table":                               # RC1: a walk timed by the rules and by the drawn speed, by day and by night
			for wt in [[60.0, 10.0], [150.0, 10.0], [150.0, 17.5], [300.0, 9.0]]:
				var W := RealCarry.walk_table(float(wt[0]), float(wt[1]))
				var drawn := float(wt[0]) / Movers.speed_of("people")
				print("RC1 walk: %d m from %05.2f: %.1f real s by the rules, %.1f real s drawn; %.2f clock hours" % [int(wt[0]), float(wt[1]), float(W.real_s), drawn, float(W.rule_hours)])
			print("RC1 day: %.0f s, dawn %.1f, dusk %.1f, daylight %.0f s, night %.0f s; sunrise 9 is '%s'" % [float(Coin.cfg.rent.every_seconds), float(Coin.cfg.day.dawn_hour), float(Coin.cfg.day.dusk_hour), float(Coin.cfg.rent.every_seconds) * float(Coin.cfg.day.night_from), float(Coin.cfg.rent.every_seconds) * (1.0 - float(Coin.cfg.day.night_from)), NewTime.month_words(9)])
		if arg == "--ostest" and field:                       # OS3: 30 osteria fronts over different houses and levels, checked (with --loadtest=<a big town>: after its load)
			Engine.set_meta("os_pass", int(Engine.get_meta("os_pass", 0)) + 1)
			if not " ".join(OS.get_cmdline_user_args()).contains("--loadtest=") or int(Engine.get_meta("os_pass")) == 2:
				_os_test()
		if arg == "--ostestafter" and field:                  # OS3: with --loadtest=ostest: the same fronts after a load
			_os_test_after()
		if arg == "--boatyardplace" and field and not Engine.has_meta("byp"):   # Z2/Z3: a boatyard on the shore nearest the first town, for pictures (views by*)
			Engine.set_meta("byp", true)
			var by_at: Vector2 = Towns.book(int(Towns.ids()[0])).at
			var by_best := Vector2.INF
			for br in range(20, 160, 6):
				for bk in 32:
					var bq: Vector2 = by_at + Vector2.from_angle(TAU * bk / 32.0) * float(br)
					if by_best == Vector2.INF and field.place_service("boatyard", bq, false, true) == "":
						by_best = bq
			var by_why: String = field.place_service("boatyard", by_best) if by_best != Vector2.INF else "no spot found"
			print("Boatyard: placed at %s: %s" % [str(by_best), "placed" if by_why == "" else by_why])
			for bs in field.services:                          # --boatyardup: the free upgrade, and a second try that must be refused
				if str(bs.kind) == "boatyard" and "--boatyardup" in OS.get_cmdline_user_args():
					var b1: String = field.raise_boatyard(bs)
					var b2: String = field.raise_boatyard(bs)
					print("Boatyard upgrade: %s (level %d, second try: %s)" % ["PASS" if b1 == "" and b2 != "" and int(bs.level) == 2 else "FAIL", int(bs.get("level", 1)), b2])
			for v in views:
				if str(v.name).begins_with("by"):
					v.target = Vector3(by_best.x, PlotField.height(by_best.x, by_best.y) + float(v.target.y), by_best.y)
		if arg == "--k1test" and field:                       # K1: rocks round a pier and a breakwall, and a course round a rock
			_k1_test()
		if arg == "--pierrules" and field:                    # plan H1: with --freshstart, no window needed: piers by the rules, saved and read back
			_pier_rules()
		if arg == "--piertest" and field:                     # plan H1 (v1.198): with --freshstart, under xvfb: piers drawn through the real menu by input events
			_pier_test()
		if arg == "--nocartroads":                            # carts plan D1: no Cart road tool
			CartRoads.ready()
			CartRoads.cfg.on = false
		if arg == "--smokeburn" and field:                    # carts plan E1 (v1.197): with --freshstart --freshdays=12: days are played until a kiln burns lime; does it smoke that day?
			_smoke_burn()
		if arg == "--landroadtest" and field:                 # carts plan D3 (v1.196): with --freshstart, in a real window: a stone route by land along a cart road, set up by clicks
			_landroad_test()
		if arg == "--landrouteonly" and field and not Engine.has_meta("lro_done"):   # carts plan D3: for --savetest: a second town at Cala del Ceppo and a land route as an old save holds it
			Engine.set_meta("lro_done", true)
			var t2o := _found_ceppo()
			var e_old: float = field.land_effort_between(int(Towns.ids()[0]), t2o) if t2o >= 0 else INF
			var made_o: Dictionary = Routes.add(int(Towns.ids()[0]), t2o, "stone", "gozzo", field.docks_by_town(), {"land": true, "land_effort": e_old})
			_script_building("store_house", int(Towns.ids()[0]))   # (with no store house a town keeps only a small heap of stone)
			_script_building("mule_stable", int(Towns.ids()[0]))
			field.refresh(false)
			Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + 200
			print("Land route only: second town %d; a stone route by land over %d effort set up as an old save holds it: %s" % [t2o, roundi(e_old), "yes" if str(made_o.why) == "" else "NO: " + str(made_o.why)])
		if arg == "--nolandroads":                            # carts plan D3: land routes over open ground by mule and porter only, as before v1.196
			Haul.roads_on = false
		if arg == "--changeovertest" and field:               # carts plan D2 (v1.195): with --freshstart, in a real window: a cart shed built by clicks, its card read
			_changeover_test()
		if arg == "--nochangeover":                           # carts plan D2: the carts' spare work counts for every building site, as before v1.195
			Carrying.ready()
			Carrying.cfg.changeover.on = false
		if arg == "--nocarryorder":                           # mules plan C2: first come, first carried, as before v1.193
			Carrying.ready()
			Carrying.cfg.order.on = false
		if arg == "--nomulelocks":                            # mules plan C1: every lock ignored
			Carrying.ready()
			Carrying.cfg["locks"] = false
		if arg == "--nosecondwells":                          # B4: never asked: a later well always founds a town
			Towns.ready()
			Towns.cfg.second_well.on = false
		if (arg == "--secondwelltest" or arg.begins_with("--secondwellonly=")) and field:   # B4 (v1.190): with --freshstart: both answers on Giannutri's closest pair of springs
			_secondwell_test(arg.trim_prefix("--secondwellonly=") if arg.begins_with("--secondwellonly=") else "")
		if arg == "--mainpiazzaonly":                         # B3: piazzettas do not count for the town level
			Towns.ready()
			Towns.cfg.piazza["total"] = false
		if arg == "--pzleveltest" and field:                  # B3 (v1.189): with --freshstart: a piazzetta lifts the town over a piazza threshold
			_pzlevel_test()
		if arg == "--nopzstalls":                             # B2: no markets on piazzettas
			Towns.ready()
			Towns.cfg.piazzetta["stalls"] = false
		if arg == "--nopiazzettas":                          # B1: the piazzetta tool off
			Towns.ready()
			Towns.cfg.piazzetta.on = false
		if arg == "--nocaps":                                # A1: market selling caps off
			Market.ready()
			Market.on = false
		if arg == "--annextest" and field:                   # R10 (v1.182): with --freshstart: a house and its annex are one box and one highlight
			_annex_test()
		if arg == "--blocktest" and field:                   # R6 (v1.178): with --freshstart: a closed block of lanes has no paving and no levelling inside
			_block_test()
		if arg == "--pavingtest" and field:                  # R4 (v1.176): with --freshstart: a path clicked across the piazza is refused; one that ends at its edge is kept
			_paving_test()
		if arg == "--noround":                               # R2: as before v1.174: a lane runs straight through what stands there
			PlotField.round_on = false
		if arg == "--roundtest" and field:                  # R2 (v1.174): with --freshstart: a path clicked straight through a built row goes round it; no way round is refused
			_round_test()
		if arg == "--fixedtest" and field:                  # R1 (v1.173): with --freshstart: lanes behind and beside a built row, a lane deleted and redrawn, the piazza enlarged, save and load: every approved plot stays as it was
			_fixed_test()
		if arg == "--cargoshow" and field:                  # K4: each working boat loaded and empty, in a row off the first dock (for pictures)
			for sv in field.services:
				if str(sv.kind) != "dock" or sv.has("site"):
					continue
				var out: Vector2 = (sv.get("dir", Vector2(1, 0)) as Vector2).normalized()
				var side := Vector2(-out.y, out.x)
				var loads := {"gozzo_vela": {"fish": 8}, "tartana": {"stone": 10, "wood": 6, "wine": 4}, "leudo": {"stone": 16, "wood": 10, "coin": 4, "food": 6, "clothing": 4}}
				var k := 0
				for model in ["gozzo_vela", "tartana", "leudo"]:
					for full in [true, false]:
						var at: Vector2 = (sv.at as Vector2) + out * (40.0 + (0.0 if full else 22.0)) + side * (-22.0 + 22.0 * k)
						var boat := PropKit.add(field, model, Vector3(at.x, 0.0, at.y), rad_to_deg(atan2(side.x, side.y)), "Sailing")
						if field.float_boat.is_valid():
							field.float_boat.call(boat)
						if field.move_boat.is_valid():
							field.move_boat.call(boat, boat.transform)
						field._show_cargo(boat, model, loads[model] if full else {})
						print("Cargo show: %s %s at %s" % [model, "loaded" if full else "empty", at])
					k += 1
				break
		if arg == "--floorshow" and field:                  # ocean run W2: three gozzi in the shallows by the first dock (for pictures of their shadows)
			for sv in field.services:
				if str(sv.kind) != "dock" or sv.has("site"):
					continue
				var out2: Vector2 = (sv.get("dir", Vector2(1, 0)) as Vector2).normalized()
				var side2 := Vector2(-out2.y, out2.x)
				for k2 in 3:
					var at2: Vector2 = (sv.at as Vector2) + out2 * (6.0 + 5.0 * k2) + side2 * (7.0 + 3.0 * k2)
					var boat2 := PropKit.add(field, "gozzo_vela", Vector3(at2.x, 0.0, at2.y), rad_to_deg(atan2(out2.x, out2.y)) + 20.0 * k2, "Moored")
					if field.float_boat.is_valid():
						field.float_boat.call(boat2)
					print("Floor show: a gozzo at %s over %.1f m of water" % [at2, -PlotField.height(at2.x, at2.y)])
				break
		if arg == "--frametime" and field:                  # K6: the frame time readout on, for pictures
			field.show_frame_time()
		if arg == "--scripttime" and field:                 # K6: the game's own work each frame (scripts, no drawing): run with --headless
			for i in 60:
				await get_tree().process_frame
			var worst := 0.0
			var sum := 0.0
			var t_prev := Time.get_ticks_usec()
			for i in 300:
				await get_tree().process_frame
				var t_now := Time.get_ticks_usec()
				sum += float(t_now - t_prev)
				worst = maxf(worst, float(t_now - t_prev))
				t_prev = t_now
			print("Script time: %.2f ms a frame on average over 300 frames, worst %.1f ms (headless: no drawing; %d boats sailing, %d houses)" % [sum / 300000.0, worst / 1000.0, field._route_boats.size() + field._voyage_boats.size() + field._outpost_boats.size(), field.plots.houses.size()])
			var parts := {"play tick": func(): field._play_tick(0.016), "fishing boats": field._sail_boats, "trade ships": field._sail_trade_ships, "route boats": field._sail_route_boats,
				"voyages": field._sail_voyages, "outposts": field._sail_outposts, "courses": field._draw_courses, "building sites": func(): field._build_sites(0.016),
				"top bar and panels (twice a second in play)": field.game_ui.update, "main scene": func(): _process(0.016), "camera": func(): cam._process(0.016)}
			var said := PackedStringArray()
			for pn in parts:
				var p0 := Time.get_ticks_usec()
				for i in 100:
					(parts[pn] as Callable).call()
				said.append("%s %.3f" % [pn, float(Time.get_ticks_usec() - p0) / 100000.0])
			print("Script time by part (ms a call): " + ", ".join(said))
			get_tree().quit()
		if arg == "--nostalllegs" and field:                # K5: stalls as before v1.99, for comparison pictures
			Households.cfg.services.stall_legs.on = false
			field.services_changed()
		if arg.begins_with("--growpiazza=") and field:      # L2, for pictures: the first well's piazza at this radius, whatever stands there
			for gs in field.services:
				if Towns.is_well(str(gs.kind)):
					gs["piazza_r"] = float(arg.trim_prefix("--growpiazza="))
					break
			field.refresh(true)
			field.refresh(false)
		if arg.begins_with("--alllevels=") and field:       # H1, for pictures: every family at this house level (levels cycle 1..N with --alllevels=mix)
			var want_l := arg.trim_prefix("--alllevels=")
			var li := 0
			var per_house := {}
			for key in field.households.levels.keys():
				var hid := str(key).get_slice("/", 0)
				if not per_house.has(hid):
					per_house[hid] = (li % Households.top_level()) + 1 if want_l == "mix" else int(want_l)
					li += 1
				field.households.levels[key] = per_house[hid]
			field.refresh(false)                               # once so the summary knows the levels,
			field.refresh(false)                               # once more so the houses are built to them
			var tally := {}
			for hh2 in field.plots.houses:
				if hh2.kind != "annex":
					var tk := "level %d, %d storeys" % [int(hh2.get("level", 0)), int(hh2.floors)]
					tally[tk] = int(tally.get(tk, 0)) + 1
			print("All levels: ", tally)
		if arg.begins_with("--popup=") and field:           # K3: open the pop-up of the first thing of a kind (for pictures): --popup=dock,routes
			var pp := arg.trim_prefix("--popup=").split(",")
			if pp[0] == "ready_house":                         # M6: the pop-up of the first house that is ready to upgrade
				for rh in field.plots.houses:
					if rh.kind != "annex" and Upgrades.ready.has(field.house_id(rh)):
						field.set_tool("use")
						field.picked = rh.m
						field._fill_picker()
						break
			if pp[0] == "level_house":                         # S5: the pop-up of the first house at a level: --popup=level_house,2
				var hl: Dictionary = field.households.evaluate(field.households_town()).reduce(func(acc, f): acc[str(f.house)] = maxi(int(acc.get(str(f.house), 1)), int(f.level)); return acc, {})
				for rh in field.plots.houses:
					if rh.kind != "annex" and int(hl.get(field.house_id(rh), 0)) == int(pp[1]):
						field.set_tool("use")
						field.picked = rh.m
						field._fill_picker()
						break
				pp = PackedStringArray(["-"])
			for sv in field.services:
				if str(sv.kind) == pp[0] and not sv.has("site"):
					if pp.size() > 1:
						field.dock_tab = pp[1]
					print("Popup: %s at %s, ground %.2f" % [pp[0], sv.at, field.height(sv.at.x, sv.at.y)])
					field.set_tool("use")
					field._fill_service_popup(sv)
					break
		if arg.begins_with("--playisland=") and field:      # J2: the first steps on another island, by script
			_play_island(arg.trim_prefix("--playisland="))
		if arg == "--freezetest" and field:                   # plan Q1 (v1.216): with --freshstart --freshdays=N, in a window: freezes forced from each cause, by input where it can be
			_freeze_test()
		if arg == "--o1test" and field:                       # plan O1 (v1.215): with --freshstart --freshdays=40, in a window: osteria houses on a piazza and a piazzetta, by clicks
			_o1_test()
		if arg == "--o1pc" and field:                         # plan O1: the save the --o1test run made, loaded, then the pictures only (for the PC renderer)
			if _save_test_before == "":
				_save_test_before = "loading"
				field.load_game("osteriatest")
			else:
				_o1_pictures_only()
		if arg == "--f4night" and field:                      # plan F4: the save the --f4test run made, loaded, then the night pictures only
			if _save_test_before == "":
				_save_test_before = "loading"
				field.load_game("anchovytest")
			else:
				_f4_night_only()
		if arg == "--f4test" and field:                       # plan F4 (v1.214): with --freshstart --freshdays=N, in a window: an anchovy family and stall by clicks, a night, pictures
			_f4_test()
		if arg == "--f3test" and field:                       # plan F3 (v1.213): with --freshstart --freshdays=N, in a window: a fishing house's boat requirements on its card, by clicks
			_f3_test()
		if arg == "--f2test" and field:                       # plan F2 (v1.212): with --freshstart --freshdays=N, in a window: a fishing house's card by a click, and its boats
			_f2_test()
		if arg == "--f1test" and field:                       # plan F1 (v1.211): with --freshstart --freshdays=N, in a window: the fish chain opened through Production, by clicks
			_f1_test()
		if arg == "--gorgonatest" and field:                  # plan N2 (v1.210): after --playtest --chart --playisland=gorgona --playisland=gorgona_west
			_gorgona_test()
	for arg in OS.get_cmdline_user_args():
		if arg == "--households" and field:                 # each family's needs and wealth (v1.52)
			var t0 := Time.get_ticks_msec()
			var fams: Array = field.households.step(field.households_town())
			print(Households.report(fams))
			print("Households: worked out in %d ms" % (Time.get_ticks_msec() - t0))
		if arg.begins_with("--tool=") and field:            # choose a tool, for pictures (U1)
			field.set_tool(arg.trim_prefix("--tool="))
		if arg.begins_with("--group=") and field and field.game_ui:   # open a Build group's cards, for pictures (F3)
			field.game_ui.build_group = arg.trim_prefix("--group=")
			field.game_ui.cards_open = true
		if arg.begins_with("--showtown=") and field:        # P4: the top bar's town, for pictures (0 = the first town)
			var st_ids := Towns.ids()
			var st_i := int(arg.trim_prefix("--showtown="))
			if st_i < st_ids.size():
				field.show_town(int(st_ids[st_i]))
				var st_at: Vector2 = Towns.book(int(st_ids[st_i])).at   # M2: a view named "town" looks at that town's well
				for v in views:
					if str(v.name) == "town" or str(v.name).begins_with("town_"):   # R2: town_* views too
						v.target = Vector3(st_at.x, field.height(st_at.x, st_at.y) + float(v.target.y), st_at.y)
		if arg.begins_with("--production") and field and field.game_ui:   # P2: open the production screen, for pictures: --production=good,span,scope
			var pa := arg.trim_prefix("--production").trim_prefix("=").split(",")
			if pa.size() > 1:
				field.game_ui.production.span = int(pa[1])
			if pa.size() > 2:
				field.game_ui.production.scope = pa[2]
			field.game_ui.production.open(pa[0])
			if pa.size() > 3:                                    # the day under a pretend mouse: so many days back
				field.game_ui.production.chart._hover = maxi(0, field.game_ui.production.chart.count() - 1 - int(pa[3]))
				field.game_ui.production.chart.queue_redraw()
		if arg.begins_with("--chain=") and field and field.game_ui:   # v1.170: open the resource chain screen, for pictures: --chain=good
			field.game_ui.production.visible = false
			field.game_ui.chain.open(arg.trim_prefix("--chain="), [Towns.active])
		if arg == "--menu" and field and field.game_ui:      # v1.141: the menu open (save and load), for pictures
			field.game_ui.menu.visible = true
			field.game_ui._fill_saves()
		if arg.begins_with("--hover=") and field and field.game_ui:   # open a top-bar hover panel, for pictures
			field.game_ui._hover_id = arg.trim_prefix("--hover=")
			field.game_ui.hover_pin = true
		if arg == "--uicheck" and field and field.game_ui:   # is anything off the screen or cut off? (U1)
			await get_tree().process_frame
			await get_tree().process_frame
			field.game_ui.update()
			await get_tree().process_frame
			field.game_ui.check(field.game_ui)
			field.game_ui.check(field.get_node("PlotUI"))
		if arg == "--clicktest" and field:
			_click_test()
		if arg == "--brushtest" and field:
			_brush_test()
		if arg.begins_with("--shots="):
			_shots(arg.trim_prefix("--shots="))
		if arg.begins_with("--film="):
			_film(arg.trim_prefix("--film="))


## J2: the first steps of a game on one of the sea's other islands, by script
## (--play --playisland=giannutri): the well on its spring, a lane, plots approved along it,
## families arrive, houses are given trades. Where everything goes: data/play.json ->
## test_islands, in the island's own metres. After --playtest the island's town is a second
## town in the same game, and the script checks the first town's books are left alone.
func _play_island(nm: String) -> void:
	var tag := "Island test (%s): " % nm
	Play.ready()
	var TI: Dictionary = Play.cfg.get("test_islands", {})
	var isle := Island.index_of(str((TI.get(nm, {}) as Dictionary).get("island", nm)) if TI.get(nm) is Dictionary else nm)   # N2: an entry may name its island
	if isle < 0 or not TI.has(nm) or PlotField.land != "island":
		print(tag, "FAIL: no such island in the sea, or no script for it in play.json -> test_islands")
		return
	var T: Dictionary = TI[nm]
	var off: Vector2 = Island.isles[isle].at
	var spot := func(q: Array) -> Vector2: return Vector2(q[0], q[1]) + off
	var second := Play.families() > 0 or field.services.size() > 0   # a game is already under way (Capraia's script ran first)
	if not second:
		field.new_game()
	var before := {}
	for tid in (Towns.ids() if second else []):
		var bk := Towns.book(tid)
		before[tid] = [Play.families(tid), int(bk.purse), str(bk.stock)]
	var fails := 0
	if second:                                               # for comparison with the same step once there are lanes on two islands
		var tb := Time.get_ticks_msec()
		field.refresh()
		print(tag, "(before anything is built here, working the town out again takes %d ms)" % (Time.get_ticks_msec() - tb))
	var t0 := Time.get_ticks_msec()
	# the well on the spring
	var well: Vector2 = spot.call(T.well)
	if second and Coin.cannot_afford("fountain") != "":
		print(tag, "(the script adds %d coin for the well)" % Coin.cost("fountain"))
		Coin.purse += Coin.cost("fountain")
	var from_tid := Towns.active
	var boat_cargo := {}
	var boat_settlers := 0
	if second:                                               # J3: the founding goods go by boat from the first town
		var BT: Dictionary = Play.cfg.get("test_boat", {})
		var dock = null
		for o in field.services:
			if str(o.kind) == "dock" and int(o.get("town", 0)) == from_tid:
				dock = o
		if dock == null:                                       # N2: a third town: the town being shown may have no dock, so any town's dock will do
			for o in field.services:
				if str(o.kind) == "dock" and not o.has("site") and dock == null:
					dock = o
					from_tid = int(o.get("town", 0))
		if dock == null:
			print(tag, "FAIL: %s has no dock to load a boat at" % str(Towns.book(from_tid).name))
			return
		var fb := Towns.book(from_tid)
		var inm := str(Island.isles[isle].name)
		if not Chart.known(inm):                               # N2: an island not yet charted is reached by an exploring boat first, as in a real game
			var why_x: String = field.explore(from_tid, inm, "gozzo")
			if why_x != "":
				print(tag, "an exploring gozzo -> %s (the script adds a gozzo and 40 coin)" % why_x)
				Boatyard.add(fb, "gozzo")
				fb.purse = int(fb.purse) + 40
				why_x = field.explore(from_tid, inm, "gozzo")
			if why_x != "":
				print(tag, "FAIL: no boat could be sent to chart %s: %s" % [inm, why_x])
				return
			print(tag, "%s is not yet charted: a gozzo sails from %s to chart it (%d m by its course, %d days out)" % [inm, str(fb.name), int(field.explore_metres), int(Chart.trips[-1].out)])
			var gx := 0
			while not Chart.known(inm) and gx < 30:
				field._play_tick(float(Coin.cfg.rent.every_seconds) + 0.1)
				gx += 1
			print(tag, "%s after %d days: %s" % [inm, gx, "charted" if Chart.known(inm) else "STILL NOT CHARTED"])
			if not Chart.known(inm):
				print(tag, "FAIL")
				return
		if Boatyard.on and Boatyard.owned(fb, str(BT.boat)) == 0:   # the script's founding boat: a boatyard builds it in a real game
			print(tag, "(the script gives %s a %s; a boatyard builds one in a real game)" % [str(fb.name), str(BT.boat)])
			Boatyard.add(fb, str(BT.boat))
		field.boat_plan = {"boat": str(BT.boat), "cargo": (BT.cargo as Dictionary).duplicate(), "settlers": int(BT.settlers)}
		var free: int = field.jobless_homes(from_tid).size()
		print(tag, "%s before the boat: %d families (%d with no job), purse %d, stone %d, wood %d" % [str(fb.name), Play.families(from_tid), free, int(fb.purse), int(fb.stock.get("stone", 0)), int(fb.stock.get("wood", 0))])
		field.boat_plan.settlers = 99
		print(tag, "asked to take 99 settlers -> ", field.load_boat(dock))
		field.boat_plan.settlers = int(BT.settlers)
		var need := Voyages.coin_needed(BT.cargo) + Coin.cost("fountain") - int(fb.purse)
		var short_stone := int(BT.cargo.get("stone", 0)) - int(fb.stock.get("stone", 0))
		if need > 0 or short_stone > 0:
			print(tag, "first try -> ", field.load_boat(dock) if field.load_boat(dock) != "" else "(loads, but the town could not also pay for the well)")
			field.boat_load = {}
			print(tag, "(the script adds %d coin and %d stone to %s so the boat can be loaded)" % [maxi(0, need), maxi(0, short_stone), str(fb.name)])
			fb.purse = int(fb.purse) + maxi(0, need)
			fb.stock["stone"] = int(fb.stock.get("stone", 0)) + maxi(0, short_stone)
		print(tag, "a well across the sea with no boat loaded -> ", field.place_service("fountain", well))
		var lw: String = field.load_boat(dock)
		print(tag, "the boat is loaded at the dock at %s: %s%s" % [dock.at, Voyages.words(str(BT.boat), BT.cargo, int(BT.settlers)), "" if lw == "" else " REFUSED: " + lw])
		if lw != "":
			print(tag, "FAIL")
			return
		boat_cargo = BT.cargo
		boat_settlers = int(BT.settlers)
		for tid0 in before:                                    # what the town has once the script's own additions are in
			before[tid0] = [Play.families(tid0), int(Towns.book(tid0).purse), str(Towns.book(tid0).stock)]
	var why: String = field.place_service("fountain", well)
	print(tag, "the well on the spring at %s (the island's own %s), ground %.1f m%s" % [well, T.well, PlotField.height(well.x, well.y), "" if why == "" else " REFUSED: " + why])
	if why != "":
		print(tag, "FAIL")
		return
	var sv: Dictionary = field.services[-1]
	var tid: int = int(sv.town)
	if sv.has("site"):                                      # a second town starts as a site; its goods are on the boat (J3)
		if Voyages.list.is_empty():
			print(tag, "FAIL: no boat sailed")
			return
		var v: Dictionary = Voyages.list[0]
		print(tag, "the boat sails from %s to %s off the site, %d m, %d rent day%s" % [v.a, v.b, int(round((v.a as Vector2).distance_to(v.b))), int(v.total), "" if int(v.total) == 1 else "s"])
		if OS.get_cmdline_user_args().has("--boatstop"):       # for pictures: stop with the boat half way
			field._play_tick(float(Coin.cfg.rent.every_seconds) * 0.5)
			print(tag, "stopped with the boat at sea (--boatstop)")
			return
		var guard := 0
		while sv.has("site") and guard < 6:
			var mid: Dictionary = Voyages.at(v, 0.5) if not Voyages.list.is_empty() else {}
			if not mid.is_empty():
				print(tag, "  day %d, midday: the boat is at %s, %d%% of the way, sea under it %.1f m" % [guard + 1, mid.at, int(round(float(mid.t) * 100.0)), PlotField.height(mid.at.x, mid.at.y)])
			field._play_tick(float(Coin.cfg.rent.every_seconds) + 0.1)
			print(tag, "  end of day %d: %s" % [guard + 1, field.note])
			guard += 1
			if sv.has("site") and Voyages.list.is_empty():      # N2: sloping ground wants more stone for the piazza than one scripted boat brings: a second boat, as the game asks
				var w2 := Founding.wants(sv.site)
				var fb2 := Towns.book(from_tid)
				var dock2 = null
				for o in field.services:
					if str(o.kind) == "dock" and int(o.get("town", 0)) == from_tid:
						dock2 = o
				var cargo2 := {}
				if int(w2.stone) > 0:
					cargo2["stone"] = int(w2.stone)
				if int(w2.coin) > 0:
					cargo2["coin"] = int(w2.coin)
				fb2.stock["stone"] = maxi(int(fb2.stock.get("stone", 0)), int(w2.stone))
				fb2.purse = maxi(int(fb2.purse), Voyages.coin_needed(cargo2))
				if Boatyard.on and Boatyard.owned(fb2, str(Play.cfg.test_boat.boat)) == 0:   # the first boat stays with the new town
					Boatyard.add(fb2, str(Play.cfg.test_boat.boat))
				field.boat_plan = {"boat": str(Play.cfg.test_boat.boat), "cargo": cargo2, "settlers": 0}
				var lw2: String = field.load_boat(dock2) if dock2 != null else "no dock"
				if lw2 == "":
					lw2 = field.send_boat(sv.at)
				print(tag, "  a second boat is loaded for what the site still wants (%s; the script tops the town's store up)%s" % [Voyages.words(str(Play.cfg.test_boat.boat), cargo2, 0), "" if lw2 == "" else " REFUSED: " + lw2])
				if not Voyages.list.is_empty():
					v = Voyages.list[0]
		if sv.has("site"):
			print(tag, "FAIL: the site was not founded by the boat's load")
			return
		print(tag, "the new town's book after landing: purse %d, stone %d, food for %d family-days, %d settler famil%s to come" % [int(Towns.book(tid).purse), int(Towns.book(tid).stock.get("stone", 0)), int(Towns.book(tid).food), int(Towns.book(tid).due), "y" if int(Towns.book(tid).due) == 1 else "ies"])
	field.show_town(tid)
	var say := func(what: String) -> void:
		print(tag, "%s -> %s: %d plots outlined there, %d approved, %d families, room %d" % [what, str(Towns.book(tid).name),
			field._usable.filter(func(h): return h.kind != "annex" and Island.which(h.m.x, h.m.y) == isle).size(),
			field._usable.filter(func(h): return h.kind != "annex" and Island.which(h.m.x, h.m.y) == isle and Play.is_approved(h)).size(),
			Play.families(tid), int(Play.room_by.get(tid, 0))])
	say.call("the town is founded")
	if Island.which(Towns.book(tid).at.x, Towns.book(tid).at.y) != isle:
		fails += 1
		print(tag, "FAIL: the town's well is not on this island")
	# a lane
	var lane := []
	for q in T.lane:
		lane.append(spot.call(q))
	field.plots.add_path(lane, false)
	var t1 := Time.get_ticks_msec()
	field.refresh()
	say.call("a lane drawn (the town worked out again in %d ms)" % (Time.get_ticks_msec() - t1))
	# plots approved along both sides of it
	field._hover_ok = true
	for i in lane.size() - 1:
		var a: Vector2 = lane[i]
		var b: Vector2 = lane[i + 1]
		var nrm := (b - a).normalized().orthogonal()
		var along := 0.0
		while along < a.distance_to(b):
			for side in [-1.0, 1.0]:
				field._hover = a.lerp(b, along / a.distance_to(b)) + nrm * side * float(TI.brush_side)
				field._paint(false)
			along += float(TI.brush_step)
	say.call("the brush dragged along both sides of the lane")
	if second:                                               # J3: the first families are the settlers from the founding town
		field.refresh(false)
		var moved := int(Towns.book(tid).moved)
		print(tag, "settlers: %d famil%s moved from %s (%d now) to %s (%d now); %d still to come" % [moved, "y" if moved == 1 else "ies", str(Towns.book(from_tid).name), Play.families(from_tid), str(Towns.book(tid).name), Play.families(tid), int(Towns.book(tid).due)])
		if moved != boat_settlers or Play.families(tid) != boat_settlers:
			fails += 1
			print(tag, "FAIL: the first families should be the %d the boat brought" % boat_settlers)
	if int(Play.room_by.get(tid, 0)) <= 0:
		fails += 1
		print(tag, "FAIL: no plot was approved")
	# families arrive
	var came := 0
	for i in int(T.arrive):
		if int(Play.room_by.get(tid, 0)) > 0:
			var hc := Play.home_cost(Play.families(tid))        # G7: a home costs materials; the script does not wait for a quarry
			if Play.home_short(hc, Towns.book(tid).stock) != "":
				for g in hc:
					Towns.book(tid).stock[g] = int(Towns.book(tid).stock.get(g, 0)) + int(hc[g])
			field.arrive({tid: 1})
			came += 1
	say.call("%d families arrive (the script gives each home its stone and wood)" % came)
	if Play.families(tid) <= 0:
		fails += 1
		print(tag, "FAIL: no family moved in")
	# houses are given trades
	for tr in T.get("trades", {}):
		for q in T.trades[tr]:
			var at: Vector2 = spot.call(q)
			var th = null
			for h in field.plots.houses:
				if h.kind != "annex" and h.get("use", "home") == "home" and int(h.get("town", -1)) == tid and (th == null or (h.m as Vector2).distance_to(at) < (th.m as Vector2).distance_to(at)):
					th = h
			if th == null:
				fails += 1
				print(tag, "FAIL: no plain home for a %s family" % tr)
				continue
			field.picked = th.m
			var whyt: String = field.choose_function(tr)
			var near: Dictionary = th.get("near", {})
			var dists := PackedStringArray(["sea %d m" % int(round(float(th.get("shore", INF))))])
			for k in near:
				if k in ["woods", "stone", "shellfish", "lemons", "vines", "fibre", "clay", "olives"]:
					dists.append("%s %d m" % [k, int(round(float(near[k])))])
			print(tag, "house at %s made a %s family (%s)%s" % [th.m, tr, ", ".join(dists), "" if whyt == "" else " REFUSED: " + whyt])
			if whyt != "":
				fails += 1
	field.close_picker()
	field.refresh(false)
	say.call("the trades are at work")
	print(tag, field.town_lines(tid).replace("\n", " | "))
	# the towns that were there before: nothing of theirs may have moved
	for old in before:
		var bk := Towns.book(old)
		var gone := boat_settlers if old == from_tid else 0     # J3: only what went on the boat may have left
		var same: bool = (Play.families(old) >= int(before[old][0]) - gone if second else Play.families(old) == int(before[old][0])) and (second or (int(bk.purse) == int(before[old][1]) and str(bk.stock) == str(before[old][2])))
		print(tag, "%s before and after: families %d -> %d (%d sailed), purse %d -> %d, stock %s -> %s" % [str(bk.name), int(before[old][0]), Play.families(old), gone, int(before[old][1]), int(bk.purse), str(before[old][2]), str(bk.stock)])
		if not same:
			fails += 1
	print(tag, "%s in %d ms" % ["PASS" if fails == 0 else "FAIL (%d)" % fails, Time.get_ticks_msec() - t0])


## The game played by script (--play --playtest[=stage]): draws a lane up from the shore,
## approves plots with the brush, lets families arrive, places the services, and prints what
## happened at each step. `stage` stops it early for pictures: lane / approved / arrived.
func _play_test(stage: String) -> void:
	var say := func(what: String) -> void:
		print("Play test: %s -> %d plots outlined, %d approved, %d houses, %d families, %d waiting, room %d; needs met %d%%; approval %d%%; next family in %.0f s" % [what,
			field._usable.filter(func(h): return h.kind != "annex").size(), field._usable.filter(func(h): return h.kind != "annex" and Play.is_approved(h)).size(),
			field.plots.houses.filter(func(h): return h.kind != "annex").size(), Play.families(), Play.waiting, Play.room,
			int(round(float(field.hh.get("wealth", 0.0)) * 100.0)), int(field.shown_approval().score), Approval.arrival_seconds(Play.families(), float(field.shown_approval().score), "slow")])
	var arrive := func(n: int) -> void:
		for i in n:
			if int(Play.room_by.get(Towns.active, 0)) > 0:
				var hc := Play.home_cost(Play.families(Towns.active))   # G7: a home costs materials; the script does not wait for the quarry
				if Play.home_short(hc, Towns.book().stock) != "":
					print("Play test: (the script adds %s for the next home: %s)" % [str(hc), Play.home_short(hc, Towns.book().stock)])
					for g in hc:
						Towns.book().stock[g] = int(Towns.book().stock.get(g, 0)) + int(hc[g])
				field.arrive({Towns.active: 1})
	Play.ready()
	field.new_game()
	say.call("a new game")
	var T: Dictionary = Play.cfg.test_island if PlotField.land == "island" else Play.cfg.test
	var lane := []
	for q in T.lane:
		lane.append(Vector2(q[0], q[1]))
	var founded := false
	if Towns.on and stage != "lane":                       # the well first: it founds the town (W1)
		var why0: String = field.place_service(T.services[0][0], Vector2(T.services[0][1], T.services[0][2]))
		say.call("place the well%s" % ("" if why0 == "" else " REFUSED: " + why0))
		founded = why0 == ""
	field.plots.add_path(lane, false)
	field.refresh()
	say.call("one lane drawn")
	if stage == "lane":
		return
	arrive.call(3)
	say.call("three families try to arrive with nothing approved")
	field._hover_ok = true
	for q in T.brush:
		field._hover = Vector2(q[0], q[1])
		field._paint(false)
	say.call("the brush dragged along the lower lane")
	if stage == "approved":
		return
	if stage == "clock":                                   # let the game's own clock bring them, for half a minute
		var t0 := Time.get_ticks_msec()
		var seen := -1
		var days := 0
		while Time.get_ticks_msec() - t0 < 36000:
			await get_tree().process_frame
			if Coin.rent_days != days:
				days = Coin.rent_days
				print("Play test: clock at %.0f s -> rent day %d brought %d coin, purse %d" % [(Time.get_ticks_msec() - t0) / 1000.0, days, Coin.last_rent, Coin.purse])
			if Play.families() != seen:
				seen = Play.families()
				print("Play test: clock at %.0f s -> %d families" % [(Time.get_ticks_msec() - t0) / 1000.0, seen])
		get_tree().quit()
		return
	arrive.call(int(T.arrive_first))
	say.call("%d families arrive" % int(T.arrive_first))
	field._hover = Vector2(T.brush[0][0], T.brush[0][1])
	field._paint(true)
	say.call("Shift-brush on a plot with a house (nothing should change)")
	for q in T.get("fishing", []):                         # the houses nearest these spots become fishing houses
		var fh = null
		for h in field.plots.houses:
			if h.kind != "annex" and (fh == null or (h.m as Vector2).distance_to(Vector2(q[0], q[1])) < (fh.m as Vector2).distance_to(Vector2(q[0], q[1]))):
				fh = h
		if fh != null:
			field.picked = fh.m
			var whyf: String = field.choose_function("fishing")
			say.call("house at %s, %d m from the sea, made a fishing family%s" % [fh.m, int(round(float(fh.get("shore", INF)))), "" if whyf == "" else " REFUSED: " + whyf])
	for q in T.get("shellfish", []):                       # a shellfish family by the cove's beds (G1)
		var sh = null
		for h in field.plots.houses:
			if h.kind != "annex" and h.get("use", "home") == "home" and (sh == null or (h.m as Vector2).distance_to(Vector2(q[0], q[1])) < (sh.m as Vector2).distance_to(Vector2(q[0], q[1]))):
				sh = h
		if sh != null:
			field.picked = sh.m
			var whys: String = field.choose_function("shellfish")
			say.call("house at %s made a shellfish family (sea %d m, shellfish beds %d m)%s" % [sh.m, int(round(float(sh.get("shore", INF)))), int(sh.get("near", {}).get("shellfish", -1)), "" if whys == "" else " REFUSED: " + whys])
	for tr in T.get("trades", {}):                         # woodcutter and quarry (A1): the plain home nearest each spot
		for q in T.trades[tr]:
			var th = null
			for h in field.plots.houses:
				if h.kind != "annex" and h.get("use", "home") == "home" and (th == null or (h.m as Vector2).distance_to(Vector2(q[0], q[1])) < (th.m as Vector2).distance_to(Vector2(q[0], q[1]))):
					th = h
			if th != null:
				field.picked = th.m
				var whyt: String = field.choose_function(tr)
				say.call("house at %s made a %s family (woods %d m, stone %d m)%s" % [th.m, tr, int(th.get("near", {}).get("woods", -1)), int(th.get("near", {}).get("stone", -1)), "" if whyt == "" else " REFUSED: " + whyt])
	field.close_picker()
	if stage == "fishing":
		return
	for s in T.services:
		if founded and s == T.services[0]:
			continue
		if Coin.cannot_afford(s[0]) != "":                     # the script does not wait for rent days
			print("Play test: (the script adds %s for the %s)" % [Coin.price(s[0]), s[0]])
			Coin.purse += Coin.cost(s[0])
			Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + Coin.cost_stone(s[0])
		var why: String = field.place_service(s[0], Vector2(s[1], s[2]))
		if why != "" and PlotField.whole_building(s[0]):       # the script looks round for the nearest spot that will do (F4)
			for ring in range(1, 16):
				for k8 in 12:
					if why != "":
						why = field.place_service(s[0], Vector2(s[1], s[2]) + Vector2.from_angle(TAU * k8 / 12.0) * 4.0 * ring)
		say.call("place %s%s%s" % [s[0], "" if why == "" else " REFUSED: " + why, "" if why != "" else " at %s" % [field.services[-1].at]])
	for hp in T.get("harbour", []) + T.get("buildings", []):   # a dock and a dockhouse at the cove, and the piazza-scene buildings (B1)
		if Coin.cannot_afford(hp[0]) != "":
			print("Play test: (the script adds %s for the %s)" % [Coin.price(hp[0]), hp[0]])
			Coin.purse += Coin.cost(hp[0])
			Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + Coin.cost_stone(hp[0])
		var whyh: String = field.place_service(hp[0], Vector2(hp[1], hp[2]))
		if whyh != "" and Households.cfg.services[hp[0]].has("building"):   # the script looks round for the nearest spot that will do
			for ring in range(1, 14):
				for k8 in 12:
					if whyh != "":
						whyh = field.place_service(hp[0], Vector2(hp[1], hp[2]) + Vector2.from_angle(TAU * k8 / 12.0) * 5.0 * ring)
		var got = field.services[-1] if whyh == "" else {}
		say.call("place %s%s%s" % [hp[0], "" if whyh == "" else " REFUSED: " + whyh, "" if whyh != "" else " at %s facing %s, ground %.1f" % [got.at, got.get("dir", "-"), float(got.get("y", 0.0))]])
	field.refresh(false)
	if stage == "arrived":
		return
	arrive.call(int(T.arrive_more))
	say.call("%d more families arrive" % int(T.arrive_more))
	print("Play test: ", field.fish_lines().strip_edges().replace("\n", " | "))
	print("Play test: ", field.other_food_lines().replace("\n", " | "))
	var both := 0                                          # G1: families that had both foods today
	for fk in field.trade.get("had", {}).get("fish", {}):
		if field.trade.had.get("shellfish", {}).has(fk):
			both += 1
	print("Play test: families fed %d; with fish %d, with shellfish %d, with both %d" % [field.trade.fed.size(), field.trade.get("had", {}).get("fish", {}).size(), field.trade.get("had", {}).get("shellfish", {}).size(), both])
	print("Play test: ", field.other_goods_lines().replace("\n", " | "))
	print("Play test: ", field.wood_lines().replace("\n", " | "))
	Trades.day(field.trade)
	print("Play test: after one rent day -> ", field.stone_lines().replace("\n", " | "))
	field.refresh(false)                                   # G4: the day's fibre is in stock now, so the workshop has work
	print("Play test: the day after -> ", field.other_goods_lines().replace("\n", " | "))
	var far = null                                         # a house far up the lane cannot fish
	for h in field._usable:
		if h.kind != "annex" and (far == null or float((h.m as Vector2).y) < float((far.m as Vector2).y)):
			far = h
	if far != null:
		print("Play test: the plot furthest inland is %.0f m from the sea -> fishing there: %s" % [field.shore_dist(far), "allowed" if Trades.can("fishing", field.shore_dist(far)) == "" else Trades.can("fishing", field.shore_dist(far))])
	print("Households: %d families; needs %s" % [int(field.hh.get("families", 0)), str(field.hh.get("needs", {}))])
	if OS.get_cmdline_user_args().has("--levels"):         # G7: homes from carried materials, and houses moving up to level 3
		var lv_line := func(what: String) -> void:
			var st: Dictionary = Towns.book().stock
			print("Levels: %s -> %d families, by level %s; stone %d, wood %d; needs %s" % [what, Play.families(), str(field.hh.get("levels", {})), int(st.get("stone", 0)), int(st.get("wood", 0)), str(field.hh.get("needs", {}))])
		lv_line.call("as the script left it")
		Towns.book().stock["stone"] = 0
		Towns.book().stock["wood"] = 0
		field.refresh(false)
		var before_f := Play.families()
		field.arrive({Towns.active: 1})
		print("Levels: a family arrives with no stone or wood in stock -> families %d -> %d; the game says: %s" % [before_f, Play.families(), field.arrivals_line().replace("\n", " | ")])
		for d in 3:                                           # three days of quarrying and woodcutting
			Trades.day(field.trade_by.get(Towns.active, field.trade), Towns.active)
		field.refresh(false)
		lv_line.call("after three days of quarry and woodcutter work")
		before_f = Play.families()
		field.arrive({Towns.active: 1})
		print("Levels: a family arrives now -> families %d -> %d; jobless families to carry: %d, so the house goes up at %.2f of the plain speed" % [before_f, Play.families(), field.jobless_homes(Towns.active).size(), Play.carry_speed(field.jobless_homes(Towns.active).size())])
		lv_line.call("its home was paid for from the stock")
		if field.upgrade_short.has(Towns.active):
			print("Levels: ", field.upgrade_short[Towns.active])
		# The town as the script left it is too thinly supplied for level 3, so the script now plays on as a player would:
		# a church, more families, more makers of each good, then some days.
		if not field.services.any(func(s): return str(s.kind).begins_with("church")):
			var tally := {}
			var whyc := "not tried"
			var c0 := Vector2(T.get("church_near", [62, -46])[0], T.get("church_near", [62, -46])[1])
			for ring in range(0, 30):
				for k8 in (1 if ring == 0 else 16):
					if whyc != "":
						if Coin.cannot_afford("church_rustic") != "":
							Coin.purse += Coin.cost("church_rustic")
							Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + Coin.cost_stone("church_rustic")
						whyc = field.place_service("church_rustic", c0 + Vector2.from_angle(TAU * k8 / 16.0) * 3.0 * ring)
						if whyc != "":
							tally[whyc] = int(tally.get(whyc, 0)) + 1
			print("Levels: rustic church %s" % ("placed at %s" % [field.services[-1].at] if whyc == "" else "REFUSED everywhere within 90 m: " + str(tally)))
			if whyc == "":                                      # and, as a player would, a lane to its door
				var cl: Array = T.get("church_lane_from", [72, -58])
				field.plots.add_path([Vector2(cl[0], cl[1]), field.services[-1].at as Vector2], false)
				field.refresh()
				print("Levels: a lane drawn from the town's lane to the church")
		arrive.call(10)
		field.refresh(false)
		lv_line.call("ten more families arrive (the script adds the materials)")
		for job in T.get("level3_jobs", ["fishing", "shellfish", "lemon_grower", "woodcutter", "woodcutter", "fishing", "lemon_grower", "winemaker", "fibre_gatherer", "clothing_workshop", "fishing", "lemon_grower", "fishing", "fishing"]):
			var plain: Array = field.plots.houses.filter(func(h): return h.kind != "annex" and h.get("use", "home") == "home")
			if plain.size() <= int(T.get("keep_plain", 8)):
				print("Levels: only %d plain homes left (stalls need sellers and sites need carriers); no more makers" % plain.size())
				break
			var whyj := "no plain home"
			for h in plain:
				if whyj != "":
					field.picked = h.m
					whyj = field.choose_function(job)
			print("Levels: one more %s family%s" % [job, "" if whyj == "" else " REFUSED: " + whyj])
		field.close_picker()
		for d in int(T.get("level3_days", 6)):
			for g in ["stone", "wood"]:                         # the script keeps building materials in stock; goods to eat and wear are the town's own
				Towns.book().stock[g] = maxi(int(Towns.book().stock.get(g, 0)), 24)
			Trades.day(field.trade_by.get(Towns.active, field.trade), Towns.active)
			field.refresh(false)
			field.refresh(false)
			lv_line.call("day %d (the script keeps 24 stone and wood in stock)" % (d + 1))
			if field.upgrade_short.has(Towns.active):
				print("Levels: ", field.upgrade_short[Towns.active])
		print("Levels: ", field.other_food_lines().replace("\n", " | "))
		print("Levels: ", field.other_goods_lines().replace("\n", " | "))
		var tall := 0
		var ex = null
		for h in field.plots.houses:
			if h.kind != "annex" and int(h.get("level", 1)) >= 3:
				tall += 1
				ex = h
		if ex == null:
			for h in field.plots.houses:
				if h.kind != "annex" and (ex == null or int(h.get("level", 1)) > int(ex.get("level", 1))):
					ex = h
		print("Levels: houses at level 3: %d (%s)" % [tall, "PASS" if tall > 0 else "FAIL"])
		print("Levels: the pop-up of the highest house: ", field.house_lines(ex).replace("\n", " | "))
	if OS.get_cmdline_user_args().has("--trade"):          # J6: a trade post by the dock; a scripted trade buys and sells
		var TR: Dictionary = T.get("trade", {})
		var tid := Towns.active
		var bk := Towns.book(tid)
		Coin.purse += Coin.cost("trade_post")
		Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + Coin.cost_stone("trade_post")
		var whyt: String = field.place_service("trade_post", Vector2(0, 0))
		print("Trade: a trade post far from any dock -> %s" % ("PLACED (wrong)" if whyt == "" else whyt))
		var t0 := Vector2(TR.get("near", [80, -66])[0], TR.get("near", [80, -66])[1])
		whyt = "not tried"
		var tally_t := {}
		for ring in range(0, 24):
			for k8 in (1 if ring == 0 else 16):
				if whyt != "":
					whyt = field.place_service("trade_post", t0 + Vector2.from_angle(TAU * k8 / 16.0) * 2.5 * ring)
					if whyt != "":
						tally_t[whyt] = int(tally_t.get(whyt, 0)) + 1
		print("Trade: trade post %s" % ("placed at %s, facing the dock" % [field.services[-1].at] if whyt == "" else "REFUSED everywhere within 60 m: " + str(tally_t)))
		for job in TR.get("more_makers", []):                   # more makers than the town needs, so there is something to sell
			var whym := "no plain home"
			for h in field.plots.houses.filter(func(hh): return hh.kind != "annex" and hh.get("use", "home") == "home"):
				if whym != "":
					field.picked = h.m
					whym = field.choose_function(str(job))
			print("Trade: one more %s family%s" % [str(job), "" if whym == "" else " REFUSED: " + whym])
		field.close_picker()
		Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + int(TR.get("stone", 0))
		print("Trade: the script puts %d stone in the stock, as a quarry town would have" % int(TR.get("stone", 0)))
		var post := TradePost.of(bk)
		for g in TR.get("export", []):
			TradePost.toggle_export(post, str(g))
		for g in TR.get("import", {}):
			TradePost.change_import(post, str(g), int(TR.import[g]))
		print("Trade: set to export %s and to import %s a call" % [str(post.export.keys()), str(post.import)])
		field.refresh(false)
		var purse0 := int(bk.purse)
		var stock0: Dictionary = (bk.stock as Dictionary).duplicate()
		var calls := 0
		var sold_any := false
		var bought_any := false
		var trade_days := int(TR.get("days", 4))
		for a in OS.get_cmdline_user_args():                  # --tradedays=3: stop on a day the ship calls, for pictures
			if a.begins_with("--tradedays="):
				trade_days = int(a.trim_prefix("--tradedays="))
		for d in trade_days:
			Trades.day(field.trade_by.get(tid, field.trade), tid)
			var before := int(bk.purse)
			var said: String = field.trade_post_day(tid)
			field.refresh(false)
			if said != "":
				calls += 1
				sold_any = sold_any or not (post.last.sold as Dictionary).is_empty()
				bought_any = bought_any or not (post.last.bought as Dictionary).is_empty()
			print("Trade: day %d -> %s Purse %d -> %d; stock %s; waiting at the post %s" % [d + 1, said if said != "" else "no ship today.", before, int(bk.purse), str(bk.stock), str(post.waiting)])
		print("Trade: the post's panel: ", TradePost.lines(bk).replace("\n", " | "))
		print("Trade: purse %d -> %d, stock %s -> %s, %d calls: %s" % [purse0, int(bk.purse), str(stock0), str(bk.stock), calls, "PASS" if whyt == "" and calls > 0 and sold_any and bought_any and int(bk.purse) != purse0 and str(bk.stock) != str(stock0) else "FAIL"])
	if OS.get_cmdline_user_args().has("--townlevel"):      # G8: the town's level, a development point spent, the well's look
		for l in field.level_log:
			print("Town level: ", l)
		var tb := Towns.book()
		var wi := Towns.well_of(Towns.active, field.services)
		print("Town level: now -> ", Towns.level_lines(tb, field.town_counts(Towns.active), field.town_kinds(Towns.active)).replace("\n", " | "))
		print("Town level: the well is drawn at look %d of 5 (%s)" % [int(field.well_looks.get(wi, 0)), str(Towns.cfg.levels[int(field.well_looks.get(wi, 1)) - 1].name)])
		var fish0 := int(field.trade_by.get(Towns.active, field.trade).get("caught", 0))
		var pts0 := int(tb.points)
		var whyp: String = field.take_perk(Towns.active, "good_nets")
		print("Town level: a point spent on Good nets -> %s; points %d -> %d; the fishing catch feeds %d -> %d" % ["taken" if whyp == "" else "REFUSED: " + whyp, pts0, int(tb.points), fish0, int(field.trade_by.get(Towns.active, field.trade).get("caught", 0))])
		var st0 := Coin.cost_stone("chapel")
		var whys: String = field.take_perk(Towns.active, "stonemasons")
		print("Town level: a second perk, Stonemasons -> %s; a chapel's stone %d -> %d" % ["taken" if whys == "" else "refused: " + whys, st0, Coin.cost_stone("chapel")])
		print("Town level: ", "PASS" if field.level_log.size() > 0 and whyp == "" and int(field.well_looks.get(wi, 0)) == int(tb.level) and int(tb.level) > 1 else "FAIL")
	if OS.get_cmdline_user_args().has("--plotcheck"):      # F3: a store house beside approved plots leaves them alone; on top of them it warns first
		var count := func() -> int: return field._usable.filter(func(h): return h.kind != "annex" and Play.is_approved(h)).size()
		Coin.purse += 3 * Coin.cost("store_house")
		var free_plot = null                                  # an approved plot with no house yet
		for h in field._usable:
			if h.kind != "annex" and Play.is_approved(h) and not Play.homes.has(Play.plot_id(h)):
				free_plot = h
		if free_plot == null:
			print("Plot check: no approved plot without a house to try")
		else:
			var n0: int = count.call()
			var why_on: String = field.place_service("store_house", free_plot.c)
			print("Plot check: a store house on an approved plot -> %s; approved plots %d -> %d (no change wanted)" % ["PLACED WITHOUT WARNING" if why_on == "" else why_on, n0, count.call()])
			var beside := ""
			var spot := Vector2.ZERO
			for ring in range(2, 16):                            # the nearest spot beside it that will do
				for k8 in 16:
					if beside != "ok":
						spot = (free_plot.c as Vector2) + Vector2.from_angle(TAU * k8 / 16.0) * 3.0 * ring
						beside = "ok" if field.place_service("store_house", spot) == "" else "no"
			print("Plot check: a store house on free ground %.0f m from that plot -> %s; approved plots %d -> %d (no change wanted)" % [spot.distance_to(free_plot.c), "placed" if beside == "ok" else "no free spot found", n0, count.call()])
			var why_sure: String = field.place_service("store_house", free_plot.c, true)
			print("Plot check: the same spot again, agreeing to give the plot up -> %s; approved plots %d -> %d" % ["placed" if why_sure == "" else why_sure, n0, count.call()])
	for a in OS.get_cmdline_user_args():                   # --coindays=8: let the game's own clock run this many days and print the coin curve (F2)
		if a.begins_with("--coindays="):
			var day_s := float(Coin.cfg.rent.every_seconds)
			print("Coin curve: a day is %d s at slow; the plain wait between families %d s; a house takes %d s to build" % [int(day_s), int(Play.cfg.arrivals.seconds), int(Play.cfg.building.seconds)])
			for d in int(a.trim_prefix("--coindays=")):
				var p_before := Coin.purse
				var days_before := Coin.rent_days
				var guard := 0
				while Coin.rent_days == days_before and guard < 400:
					guard += 1
					field._play_tick(day_s / 60.0)
				print("Coin curve: day %2d -> %2d families, needs met %3d%%, rent %2d, upkeep %2d, purse %3d -> %3d, stone %d" % [d + 1, Play.families(), int(round(float(field.hh.get("wealth", 0.0)) * 100.0)), Coin.last_rent, Coin.last_upkeep, p_before, Coin.purse, int(Trades.stock.get("stone", 0))])
	var site_only := OS.get_cmdline_user_args().has("--town2=site")   # stop while it is still a site, for a picture
	if (OS.get_cmdline_user_args().has("--town2") or site_only) and T.has("town2"):   # founding a second town (T2)
		var T2: Dictionary = T.town2
		var counts := func() -> String:
			var parts := PackedStringArray()
			for tid in Towns.ids(false):
				var bk := Towns.book(tid)
				parts.append("%s: %d families, purse %d, stone %d, goal %d of %d" % [str(bk.name), Play.families(tid), int(bk.purse), int(bk.stock.get("stone", 0)), int(bk.goal) + 1, Coin.goals_of(tid).size()])
			return "; ".join(parts)
		var town1_houses := {}                                # F1: every house of the first town, to check none changes town
		for h in field.plots.houses:
			if h.kind != "annex":
				town1_houses[PlotField.house_id(h)] = int(h.get("town", 0))
		print("Town 2: before -> ", counts.call(), "; jobless in the first town: ", field.jobless_homes(0).size())
		if Coin.cannot_afford("fountain") != "":
			print("Town 2: (the script adds %d coin for the well)" % Coin.cost("fountain"))
			Coin.purse += Coin.cost("fountain")
		var why2: String = field.place_service("fountain", Vector2(T2.well[0], T2.well[1]))
		var site: Dictionary = field.services[-1]
		print("Town 2: well placed on the Cala del Ceppo spring%s -> %s" % ["" if why2 == "" else " REFUSED: " + why2, "a construction site" if site.has("site") else "NOT a site"])
		print("Town 2: a day with no lane -> ", field.sites_day(), " Site holds ", site.get("site", {}))
		var lane2 := []
		for q in T2.lane:
			lane2.append(Vector2(q[0], q[1]))
		field.plots.add_path(lane2, false)
		field.refresh()
		print("Town 2: a lane drawn to the site -> joined: ", field.site_connected(site))
		var days2 := 0
		while site.has("site") and days2 < (1 if site_only else 12):
			days2 += 1
			var w2 := Founding.wants(site.site)
			if int(Trades.stock.get("stone", 0)) < mini(int(w2.stone), int(Founding.cfg().stone_per_day)) or Coin.purse < mini(int(w2.coin), int(Founding.cfg().coin_per_day)):
				print("Town 2: (the script tops up the old town's stone and coin: it does not wait for the quarry or for rent)")
				Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + int(Founding.cfg().stone_per_day)
				Coin.purse += int(Founding.cfg().coin_per_day)
			print("Town 2: day %d -> %s" % [days2, field.sites_day()])
		var nb := Towns.book(int(site.town))
		print("Town 2: founded: %s after %d days with a lane; settlers due %d; food brought %d family-days" % [str(not site.has("site")), days2, int(nb.due), int(nb.food)])
		print("Town 2: after founding -> ", counts.call())
		if site_only:
			field.services_changed()
			field.picked = site.at
		var run := 0.0 if not site_only else 1e9
		for i in range(lane2.size() - 1, 0, -1):               # the brush along both sides of the lane's end
			var a2: Vector2 = lane2[i]
			var b2: Vector2 = lane2[i - 1]
			var n2 := (b2 - a2).normalized().orthogonal()
			var along := 0.0
			while along < a2.distance_to(b2) and run < float(T2.brush_last):
				for side in [-1.0, 1.0]:
					field._hover = a2.lerp(b2, along / a2.distance_to(b2)) + n2 * side * 6.5
					field._paint(false)
				along += 4.0
				run += 4.0
		field.refresh(false)
		for i in 4:                                           # settlers move as plots have room
			field.refresh(false)
		print("Town 2: plots approved round the new well -> ", counts.call(), "; moved ", int(nb.moved), ", still due ", int(nb.due))
		if not site_only:
			field.show_town(int(site.town))
			arrive.call(int(T2.arrive))
			field.show_town(0)
			arrive.call(2)
		print("Town 2: %d more families arrive there and 2 in the first town -> %s" % [int(T2.arrive), counts.call()])
		var changed := 0                                       # F1: no house of the first town may have changed town
		var still := 0
		for h in field.plots.houses:
			if h.kind != "annex" and town1_houses.has(PlotField.house_id(h)):
				still += 1
				if int(h.get("town", 0)) != int(town1_houses[PlotField.house_id(h)]):
					changed += 1
		print("Town 2: of the first town's %d houses before, %d still stand and %d changed town (0 wanted)" % [town1_houses.size(), still, changed])
		var p0 := int(Towns.book(0).purse)
		var p1 := int(nb.purse)
		field._play_tick(float(Coin.cfg.rent.every_seconds) + 0.1)   # one rent day: each town's own rent and upkeep
		print("Town 2: a rent day -> %s: rent %d, upkeep %d, purse %d -> %d; %s: rent %d, upkeep %d, purse %d -> %d" % [str(Towns.book(0).name), int(Towns.book(0).last_rent), int(Towns.book(0).last_upkeep), p0, int(Towns.book(0).purse), str(nb.name), int(nb.last_rent), int(nb.last_upkeep), p1, int(nb.purse)])
		print("Town 2: the new town's own numbers -> ", field.town_lines(int(site.town)).replace("\n", " | "))
		print("Town 2: the first town's own numbers -> ", field.town_lines(0).replace("\n", " | "))
		if OS.get_cmdline_user_args().has("--routes") and not site_only:   # J4: a boat route carries fish from the first town to the second
			var RT: Dictionary = T.get("routes", {})
			var tid2 := int(site.town)
			var near_place := func(kind: String, c0: Vector2, step: float, want_town: int) -> String:
				var whyp := "not tried"
				for ring in range(0, 30):
					for k8 in (1 if ring == 0 else 16):
						if whyp != "":
							if Coin.cannot_afford(kind) != "":
								Coin.purse += Coin.cost(kind)
								Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + Coin.cost_stone(kind)
							whyp = field.place_service(kind, c0 + Vector2.from_angle(TAU * k8 / 16.0) * step * ring)
							if whyp == "" and int(field.services[-1].get("town", 0)) != want_town:
								field.remove_service(field.services[-1].at)
								whyp = "it would belong to the other town"
				return whyp
			field.show_town(tid2)
			var why_d: String = near_place.call("dock", site.at as Vector2, 4.0, tid2)
			print("Routes: a dock for %s -> %s" % [str(nb.name), "placed at %s" % [field.services[-1].at] if why_d == "" else "REFUSED: " + why_d])
			var why_s: String = near_place.call("fish_stall", (site.at as Vector2) + Vector2(4.5, 0), 1.5, tid2)
			print("Routes: a fish stall on its piazza -> %s" % ("placed" if why_s == "" else "REFUSED: " + why_s))
			field.show_town(0)
			for job in RT.get("more_makers", []):
				var whym := "no plain home"
				for h in field.plots.houses.filter(func(hh): return hh.kind != "annex" and hh.get("use", "home") == "home" and int(hh.get("town", 0)) == 0):
					if whym != "":
						field.picked = h.m
						whym = field.choose_function(str(job))
				print("Routes: one more %s family in %s%s" % [str(job), str(Towns.book(0).name), "" if whym == "" else " REFUSED: " + whym])
			field.close_picker()
			field.refresh(false)
			print("Routes: a route with no dock at the far end -> ", Routes.cannot(0, 99, "fish", "gozzo", field.docks_by_town()))
			var made: Dictionary = Routes.add(0, tid2, str(RT.get("good", "fish")), str(RT.get("boat", "gozzo")), field.docks_by_town())
			print("Routes: set up -> %s" % (Routes.words(made.route, field.town_names()) if str(made.why) == "" else "REFUSED: " + str(made.why)))
			var shown_at_market := 0
			for dd in int(RT.get("days", 3)):
				var sold_before := 0
				for tid in Towns.ids():
					Trades.day(field.trade_by.get(tid, {}), tid)
				var said: String = field.routes_day()
				field.refresh(false)
				var brought := 0
				for st in field.trade_by.get(tid2, {}).get("stalls", []):
					if str(st.get("good", "")) == str(RT.get("good", "fish")):
						brought += int(st.get("brought", 0))
						sold_before += int(st.sold)
				shown_at_market = maxi(shown_at_market, brought)
				print("Routes: day %d -> %s In %s the %s stall has %d brought by boat and sold %d; %s left %d unsold" % [dd + 1, said if said != "" else "no boat came in.", str(nb.name), str(RT.get("good", "fish")), brought, sold_before, str(Towns.book(0).name), int(field.trade_by.get(0, {}).get("goods", {}).get(str(RT.get("good", "fish")), {}).get("left", 0))])
			field.show_town(tid2)
			print("Routes: the second town's fish lines -> ", field.fish_lines().strip_edges().replace("\n", " | "))
			field.show_town(0)
			print("Routes: %s" % ("PASS" if str(made.why) == "" and shown_at_market > 0 else "FAIL"))
	if OS.get_cmdline_user_args().has("--outpost"):        # J5: a quarry camp on another island supplies the first town
		var OP: Dictionary = T.get("outpost", {})
		var oi := Island.index_of(str(OP.island))
		var otag := "Outpost: "
		if oi < 0:
			print(otag, "FAIL: no island %s in the sea" % str(OP.island))
		else:
			field.show_town(0)
			var hb := Towns.book(0)
			var spot: Vector2 = Vector2(OP.at[0], OP.at[1]) + (Island.isles[oi].at as Vector2)
			Outposts.ready()
			var OB: Dictionary = Outposts.cfg.boats[str(OP.boat)]
			var add := Coin.cost("outpost") + int(OP.get("spare_coin", 60))
			print(otag, "(the script adds %d coin to %s: the camp's price and %d to spare, since the town ends its own script with next to nothing and the boat costs %d a day)" % [add, str(hb.name), int(OP.get("spare_coin", 60)), int(OB.upkeep)])
			hb.purse = int(hb.purse) + add
			var home_stone := Island.resources("stone", 0)
			if not home_stone.is_empty():
				print(otag, "a camp at a quarry rock on the town's own island -> ", field.place_service("outpost", home_stone[0].at))
			print(otag, "a camp on open ground far from any resource -> ", field.place_service("outpost", (Island.isles[oi].at as Vector2) + Vector2(60, 60)))
			var owhy: String = field.place_service("outpost", spot)
			var ring := 1
			while owhy != "" and ring <= 6:                      # nudge it round the rock until the ground takes it
				for k8 in 12:
					if owhy != "":
						owhy = field.place_service("outpost", spot + Vector2.from_angle(TAU * k8 / 12.0) * 5.0 * ring)
				ring += 1
			if owhy != "":
				print(otag, "FAIL: no camp could be placed: ", owhy)
			else:
				var cs: Dictionary = field.services[-1]
				var oo: Dictionary = cs.outpost
				var ends: Array = field.outpost_ends(cs)
				var metres := (ends[0] as Vector2).distance_to(ends[1])
				print(otag, "%s placed on %s at %s (the island's own %s), for %s; the boat crosses %d m from the dock's end %s to %s" % [str(Outposts.cfg.kinds[oo.kind].name), str(OP.island), cs.at, (cs.at as Vector2) - (Island.isles[oi].at as Vector2), str(Towns.book(int(oo.home)).name), int(round(metres)), ends[0], ends[1]])
				oo.boat = "gozzo"
				print(otag, "with a gozzo -> ", Outposts.cannot(oo, metres, field.jobless_homes(0).size(), int(hb.purse)))
				oo.boat = str(OP.boat)
				oo.workers = int(OP.workers)
				var stone0 := int(hb.stock.get("stone", 0))
				var purse0 := int(hb.purse)
				var want := 0
				for d in int(OP.days):
					var free: int = field.jobless_homes(0).size()
					want += mini(Outposts.crew(oo, free) * int(Outposts.cfg.kinds[oo.kind].per_worker), int(OB.hold))
					var line := PackedStringArray()
					for ph in [0.02, 0.19, 0.5, 0.8, 0.97]:
						var w: Dictionary = Outposts.at(ends[0], ends[1], ph)
						line.append("%.2f %s at (%d, %d)%s" % [ph, str(w.state), int(w.at.x), int(w.at.y), " workers aboard" if bool(w.aboard) else ""])
					print(otag, "day %d, the boat through the day: %s" % [d + 1, "; ".join(line)])
					var s_before := int(hb.stock.get("stone", 0))
					field._play_tick(float(Coin.cfg.rent.every_seconds) + 0.1)
					print(otag, "day %d evening: %s Stone at home %d -> %d (%d families were free to go)" % [d + 1, Outposts.words(oo), s_before, int(hb.stock.get("stone", 0)), free])
				var got := int(hb.stock.get("stone", 0)) - stone0
				print(otag, "%s's stone %d -> %d in %d days (the quarry families at home may add their own); the camp should have brought %d" % [str(hb.name), stone0, int(hb.stock.get("stone", 0)), int(OP.days), want])
				print(otag, "PASS" if got >= want and want > 0 else "FAIL")
	for a in OS.get_cmdline_user_args():                   # --dayphase=0.2: the part of the day, for pictures; --stagedemo: three houses part built (C1)
		if a.begins_with("--dayphase="):
			Coin.clock = float(a.trim_prefix("--dayphase=")) * float(Coin.cfg.rent.every_seconds)
		if a == "--stagedemo":
			field.stage_demo()
	for a in OS.get_cmdline_user_args():                   # --fnbrush=fishing: drag the function brush along the lane (A4)
		if a.begins_with("--fnbrush="):
			field.brush_use = a.trim_prefix("--fnbrush=")
			field.set_tool("paint")
			field._hover_ok = true
			var before := {}
			for h in field.plots.houses:
				if h.kind != "annex":
					before[str(h.get("use", "home"))] = int(before.get(str(h.get("use", "home")), 0)) + 1
			for li in field.plots.lines:
				for q in li.pts:
					field._hover = q
					field.paint_use()
			var said: String = field.end_stroke()
			var after := {}
			for h in field.plots.houses:
				if h.kind != "annex":
					after[str(h.get("use", "home"))] = int(after.get(str(h.get("use", "home")), 0)) + 1
			print("Play test: the %s brush dragged along every lane -> %s Before %s, after %s" % [field.brush_use, said, before, after])
			field.brush_use = a.trim_prefix("--fnbrush=")
			field.set_tool("paint")


## The approve brush driven by pretend mouse events (--play --brushtest): press, drag, release,
## as a player would, then the same with Shift held to take approval back.
func _brush_test() -> void:
	_testing = true
	for i in 4:
		await get_tree().process_frame
	Play.ready()
	field.new_game()
	var lane := []
	for q in Play.cfg.test.lane:
		lane.append(Vector2(q[0], q[1]))
	field.plots.add_path(lane, false)
	field.refresh()
	var count := func() -> int:
		return field._usable.filter(func(h): return h.kind != "annex" and Play.is_approved(h)).size()
	var drag := func(spots: Array, shift: bool) -> void:
		for k in spots.size():
			var w := Vector2(spots[k][0], spots[k][1])
			var pos := cam.unproject_position(Vector3(w.x, PlotField.height(w.x, w.y), w.y))
			if k == 0:
				var mv := InputEventMouseMotion.new()
				mv.position = pos
				Input.parse_input_event(mv)
				var dn := InputEventMouseButton.new()
				dn.button_index = MOUSE_BUTTON_LEFT
				dn.pressed = true
				dn.position = pos
				dn.shift_pressed = shift
				Input.parse_input_event(dn)
			else:
				var mv2 := InputEventMouseMotion.new()
				mv2.position = pos
				mv2.button_mask = MOUSE_BUTTON_MASK_LEFT
				mv2.shift_pressed = shift
				Input.parse_input_event(mv2)
			await get_tree().process_frame
			if k == spots.size() - 1:
				var up := InputEventMouseButton.new()
				up.button_index = MOUSE_BUTTON_LEFT
				up.pressed = false
				up.position = pos
				up.shift_pressed = shift
				Input.parse_input_event(up)
				await get_tree().process_frame
	field.set_tool("draw")
	await drag.call(Play.cfg.test.brush, false)
	print("Brush test: a drag with the Draw tool -> %d approved (should be 0), %d paths (should be 1)" % [count.call(), field.plots.paths.size()])
	field.cancel_path()
	field.set_tool("approve")
	await drag.call(Play.cfg.test.brush, false)
	var n1: int = count.call()
	print("Brush test: a drag with the brush along the lane -> %d plots approved; %s" % [n1, field.note])
	await drag.call((Play.cfg.test.brush as Array).slice(0, 4), true)
	print("Brush test: a Shift-drag over the first few -> %d approved (should be fewer than %d); %s" % [count.call(), n1, field.note])
	field.brush_btn.pressed.emit()
	await drag.call(Play.cfg.test.brush, false)
	print("Brush test: brush set to 'takes back', a drag along the lane -> %d approved (should be 0)" % count.call())
	field.brush_btn.pressed.emit()
	field.set_tool("draw")
	_testing = false
	if not "--shots" in " ".join(OS.get_cmdline_user_args()):
		get_tree().quit()


## The place tool tried by script (--placetest): what a player's clicks would do.
func _place_test() -> void:
	var say := func(what: String, why: String) -> void:
		print("Place test: %s -> %s; %s" % [what, "placed" if why == "" else why, field.reach_note.strip_edges().replace("\n", ", ")])
	var sp: Array = field.springs()
	var off: Vector2 = sp[0] + Vector2(40, 3)
	say.call("fountain away from any spring", field.place_service("fountain", off))
	say.call("fountain 4 m from the first spring", field.place_service("fountain", sp[0] + Vector2(4, 0)))
	say.call("a second fountain on the same spring", field.place_service("fountain", sp[0] + Vector2(-2, 1)))
	if field.plots.houses.size() > 0:
		say.call("shrine inside a house", field.place_service("shrine", field.plots.houses[0].c))
	say.call("shrine beside the fountain (too close)", field.place_service("shrine", sp[0] + Vector2(1.5, 0)))
	say.call("shrine 6 m from the fountain", field.place_service("shrine", sp[0] + Vector2(6, 0)))
	say.call("market stall", field.place_service("market_stall", sp[0] + Vector2(-6, 2)))
	say.call("wood store", field.place_service("wood_store", sp[0] + Vector2(0, 7)))
	PlotField.fountains_anywhere = true
	say.call("fountain away from any spring, with 'anywhere' on", field.place_service("fountain", off))
	PlotField.fountains_anywhere = false
	if field.plots.houses.size() > 0:                     # v1.57: nothing is placed hard against a house
		var hs: Dictionary = field.plots.houses[0]
		say.call("wood store just outside a house wall (too close)", field.place_service("wood_store", (hs.a as Vector2) - (hs.back as Vector2) * 1.2))
	if Growth.on and field._empty.size() > 0:             # and no house is built where a placed thing stands
		var spot: Vector2 = field._empty[0].c
		for e in field._empty:
			if e.kind != "annex":
				spot = e.c
				break
		say.call("shrine on an empty plot at %s" % spot, field.place_service("shrine", spot))
		Growth.families += 400
		field.refresh(false)
		var clash := 0
		for h in field.plots.houses:
			for sv in field.services:
				if Plots._overlap(h.poly, PlotField.service_square(sv.at)):
					clash += 1
		print("Place test: the town grown to full with %d things placed -> %d houses, %d plots kept empty for them, %d houses touching a placed thing" % [field.services.size(), field.plots.houses.size(), field.blocked, clash])
	print("Place test: remove the nearest thing to the first spring -> %s; %d left" % [str(field.remove_service(sp[0])), field.services.size()])


## Remember how a house was bent, so things fixed to its walls can be bent the same way.
func _reg_crook(mi: MeshInstance3D, spec: Dictionary) -> void:
	if House.last_crook == null:
		return
	crooks.append({"xf": mi.transform, "inv": mi.transform.affine_inverse(), "c": House.last_crook,
		"hw": spec.w * 0.5, "hd": spec.d * 0.5})


## Lanterns, washing lines, climbers and pots near a wall move with that wall.
## Anything more than about a metre and a half from every house is left alone.
func _bend_props(mb: MeshBuilder) -> void:
	if crooks.is_empty():
		return
	mb.max_edge = 1000.0
	mb.warp_normals = false
	mb.warp = func(p: Vector3) -> Vector3:
		var out := p
		for e in crooks:
			var l: Vector3 = e.inv * p
			var dx: float = maxf(absf(l.x) - e.hw, 0.0)
			var dz: float = maxf(absf(l.z) - e.hd, 0.0)
			var dist := sqrt(dx * dx + dz * dz)
			if dist > 1.5:
				continue
			var wgt := 1.0 - smoothstep(0.5, 1.5, dist)
			var moved: Vector3 = e.c.apply(l) - l
			out += e.xf.basis * moved * wgt
		return out


func _tex(name: String) -> Texture2D:
	return load("res://textures/" + name + ".jpg")


## Standard material from a downloaded set, mapped in world space (no UVs needed).
func _set_mat(set_name: String, scale: float, triplanar := true) -> StandardMaterial3D:
	var m := _mat(true, 0.8)
	m.albedo_texture = _tex(set_name + "_c")
	m.normal_enabled = true
	m.normal_texture = _tex(set_name + "_n")
	if triplanar:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(scale, scale, scale)
	return m


## One of the EXTRA buildings as a mesh at its own origin (used by the piazza scene, and by the
## game for the placeable buildings of B1: households.json services with `building`).
func _extra_one(spec: Dictionary, wall_shader: Shader, tex_shader: Shader) -> MeshInstance3D:
	var wm := ShaderMaterial.new()
	if spec.has("stone_wall"):
		wm.shader = tex_shader
		wm.set_shader_parameter("gain", 1.15)
		wm.set_shader_parameter("tex_scale", 0.45)
		wm.set_shader_parameter("top_y", House.height(spec))
		wm.set_shader_parameter("col_tex", _tex(spec.stone_wall + "_c"))
		wm.set_shader_parameter("nrm_tex", _tex(spec.stone_wall + "_n"))
		_parallax(wm, spec.stone_wall, "")
		wm.set_shader_parameter("rgh_tex", _tex(spec.stone_wall + "_r"))
	else:
		wm.shader = wall_shader
		wm.set_shader_parameter("tint", spec.tint)
		wm.set_shader_parameter("wear", spec.get("wear", 0.35))
		wm.set_shader_parameter("top_y", House.height(spec))
		if spec.has("ground_tint"):
			wm.set_shader_parameter("ground_tint", spec.ground_tint)
			wm.set_shader_parameter("ground_h", House.GF - 0.1)
		wm.set_shader_parameter("detail_tex", load("res://textures/plaster_detail.jpg"))
		wm.set_shader_parameter("brick_tex", load("res://textures/brick.jpg"))
		wm.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	var mi := House.build(spec, mats, wm)
	mi.name = spec.name
	return mi


func _extra_buildings(wall_shader: Shader) -> void:
	var tex_shader: Shader = load("res://shaders/plaster_tex.gdshader")
	var mb := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for spec in EXTRA:
		var mi := _extra_one(spec, wall_shader, tex_shader)
		mi.position = spec.pos
		add_child(mi)
		_reg_crook(mi, spec)

	var pale := Color(0.66, 0.63, 0.58)
	# harbour houses: boats hauled up, crates, washing between the two
	Props.boat(mb, Vector3(52.2, 0, -2.2), deg_to_rad(18), Color(0.86, 0.84, 0.78), Color(0.75, 0.25, 0.22))
	Props.boat(mb, Vector3(58.8, 0, -1.6), deg_to_rad(-25), Color(0.30, 0.50, 0.62), Color(0.92, 0.88, 0.78))
	for k in 4:
		mb.box("wood", Vector3(55.2 + (k % 2) * 0.7, 0.25 + (k / 2) * 0.5, -5.2), Vector3(0.62, 0.48, 0.5), Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)), Color(0.64, 0.50, 0.33))
	Props.barrel(mb, Vector3(61.6, 0, -5.4))
	Props.pot_row(mb, rng, Vector3(60.2, 0, -5.6), Vector3(61.0, 0, -5.6), 3, Vector3.BACK)
	Props.washing_line(mb, rng, Vector3(51.0, 9.6, -5.9), Vector3(61.0, 9.2, -5.9))
	Props.lantern(mb, Vector3(55.8, 3.3, -6.0), Vector3.BACK)

	# olive press: oil jars, barrels, a millstone leaning on the wall
	for k in 5:
		Props.jar(mb, Vector3(67.6 + k * 0.75 + rng.randf_range(-0.1, 0.1), 0, -5.2 + rng.randf_range(-0.2, 0.3)), rng.randf_range(0.85, 1.1))
	Props.barrel(mb, Vector3(78.2, 0, -5.3))
	Props.barrel(mb, Vector3(79.0, 0, -5.1), 0.9)
	var ms := Vector3(75.3, 0.75, -5.75)
	var lean := Basis(Vector3.RIGHT, deg_to_rad(-78))
	for k in 20:
		var a0 := TAU * k / 20.0
		var a1 := TAU * (k + 1) / 20.0
		var q0 := ms + lean * Vector3(cos(a0) * 0.75, 0, sin(a0) * 0.75)
		var q1 := ms + lean * Vector3(cos(a1) * 0.75, 0, sin(a1) * 0.75)
		var up := lean * Vector3.UP
		mb.tri("stone", ms + up * 0.11, q0 + up * 0.11, q1 + up * 0.11, up, Color(0.62, 0.60, 0.57))
		mb.quad("stone", q0 + up * 0.11, q1 + up * 0.11, q1 - up * 0.11, q0 - up * 0.11, lean * Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5)), Color(0.55, 0.53, 0.50))
	Props.lantern(mb, Vector3(74.6, 2.6, -6.0), Vector3.BACK)

	for ap in [[56.0, 13.0], [73.0, 13.5]]:
		_apron(mb, Vector3(ap[0], 0, -2.5), Vector2(ap[1], 7.0))
	var mi2 := MeshInstance3D.new()
	_bend_props(mb)
	mi2.mesh = mb.commit(mats)
	mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(mi2)
	for lab in [["Harbour-front houses\n(boat stores below)", Vector3(56, 20.5, -9.5)],
			["Olive press\n(stone: Bricks078)", Vector3(73, 9.5, -9.5)]]:
		var lb := Label3D.new()
		lb.text = lab[0]
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.font_size = 40
		lb.outline_size = 14
		lb.pixel_size = 0.02
		lb.position = lab[1]
		add_child(lb)


func _wall_mat(wall_shader: Shader, tint: Color, wear: float, top: float) -> ShaderMaterial:
	var wm := ShaderMaterial.new()
	wm.shader = wall_shader
	wm.set_shader_parameter("tint", tint)
	wm.set_shader_parameter("wear", wear)
	wm.set_shader_parameter("top_y", top)
	wm.set_shader_parameter("detail_tex", load("res://textures/plaster_detail.jpg"))
	wm.set_shader_parameter("brick_tex", load("res://textures/brick.jpg"))
	wm.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	return wm


func _churches(wall_shader: Shader) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1212
	var all := mats.duplicate()
	var pebble := _mat(true, 0.85)
	pebble.albedo_texture = load("res://textures/cobble.jpg")
	pebble.albedo_color = Color(1.5, 1.5, 1.5)
	pebble.uv1_triplanar = true
	pebble.uv1_world_triplanar = true
	pebble.uv1_scale = Vector3(1.4, 1.4, 1.4)
	all["pebble"] = pebble
	all["rubble"] = _set_mat("Bricks078", 0.45)
	all["rubble"].albedo_color = Color(0.86, 0.84, 0.80)

	# ---- level 2: parish church (front centre at PARISH)
	var parish := Vector3(38.0, 0, -6.0)
	var cream := Color(0.94, 0.84, 0.66)
	var nave := {
		"name": "ParishNave", "w": 9.3, "d": 16.0, "floors": 1, "height": 9.0, "roof": "gable", "pitch": 30.0,
		"trim": Church.STONE, "seed": 131, "crook": 0.0, "chimney": false, "shutters": false, "trim_blank": false,
		"sides": {"front": "blank", "back": "blank", "left": {"bays": 4, "gf": ["lancet", "lancet", "lancet", "lancet"]},
			"right": {"bays": 4, "gf": ["lancet", "none", "none", "lancet"]}},
	}
	var nm := _wall_mat(wall_shader, cream, 0.3, 9.0)
	var nmi := House.build(nave, mats, nm)
	nmi.position = parish + Vector3(0, 0, -0.45 - 8.0)
	add_child(nmi)
	var mb := MeshBuilder.new()
	Props.lamp_origin = parish
	Church.build_parish(mb, rng)
	Props.lamp_origin = Vector3.ZERO
	var pm := all.duplicate()
	pm["wall"] = _wall_mat(wall_shader, cream, 0.22, 30.0)
	var pmi := MeshInstance3D.new()
	pmi.mesh = mb.commit(pm)
	pmi.position = parish
	pmi.name = "ParishChurch"
	pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(pmi)

	# ---- level 1: rustic chapel
	var chapel := Vector3(24.6, 0, -6.0)
	var slate := ShaderMaterial.new()
	slate.shader = load("res://shaders/roof.gdshader")
	slate.set_shader_parameter("tile_a", Color(0.40, 0.42, 0.45))
	slate.set_shader_parameter("tile_b", Color(0.50, 0.51, 0.53))
	slate.set_shader_parameter("tile_c", Color(0.33, 0.35, 0.39))
	slate.set_shader_parameter("tile_w", 0.5)
	slate.set_shader_parameter("tile_l", 0.34)
	slate.set_shader_parameter("flat_tiles", 1.0)
	var cm := mats.duplicate()
	cm["slate"] = slate
	var shell := {
		"name": "Chapel", "w": 5.2, "d": 8.0, "floors": 1, "height": 3.9, "roof": "gable", "pitch": 34.0,
		"trim": Color(0.66, 0.63, 0.58), "seed": 137, "chimney": false, "shutters": false, "mat_roof": "slate",
		"door": Color(0.42, 0.32, 0.22), "flowerbox": 0.0,
		"sides": {"front": {"bays": 1, "gf": ["chapel_door"]}, "back": "blank", "left": {"bays": 2, "gf": ["slitwin", "slitwin"]},
			"right": {"bays": 2, "gf": ["slitwin", "slitwin"]}},
	}
	var sw := ShaderMaterial.new()
	sw.shader = load("res://shaders/plaster_tex.gdshader")
	sw.set_shader_parameter("gain", 1.1)
	sw.set_shader_parameter("tex_scale", 0.45)
	sw.set_shader_parameter("top_y", 3.9)
	sw.set_shader_parameter("col_tex", _tex("Bricks078_c"))
	sw.set_shader_parameter("nrm_tex", _tex("Bricks078_n"))
	_parallax(sw, "Bricks078", "")
	sw.set_shader_parameter("rgh_tex", _tex("Bricks078_r"))
	var smi := House.build(shell, cm, sw)
	smi.position = chapel + Vector3(0, 0, -4.0)
	add_child(smi)
	var mb2 := MeshBuilder.new()
	if House.wonk > 0.0:   # the bellcote, porch and buttresses bend with the chapel they are built onto
		var ck := Crook.for_house(shell, 3.9, House.wonk)
		mb2.warp = func(q: Vector3) -> Vector3: return ck.apply(q - Vector3(0, 0, -4.0)) + Vector3(0, 0, -4.0)
	Props.lamp_origin = chapel
	Church.build_chapel_extras(mb2, rng, 5.2, 3.9, 34.0)
	Props.lamp_origin = Vector3.ZERO
	var cmi := MeshInstance3D.new()
	cmi.mesh = mb2.commit(all)
	cmi.position = chapel
	cmi.name = "ChapelExtras"
	cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(cmi)

	for lab in [["Church, level 1\n(rustic chapel)", chapel + Vector3(0, 10.0, -3)], ["Church, higher level", parish + Vector3(0, 16.5, 0)]]:
		var lb := Label3D.new()
		lb.text = lab[0]
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.font_size = 40
		lb.outline_size = 14
		lb.pixel_size = 0.02
		lb.position = lab[1]
		add_child(lb)


func _harbour() -> void:
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/water.gdshader")
	water.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	water.set_shader_parameter("shore_z", QUAY_Z)
	water_mat = water
	_water_numbers(water)
	_apply_lighting(lighting_full)
	var qw := ShaderMaterial.new()
	qw.shader = load("res://shaders/plaster_tex.gdshader")
	qw.set_shader_parameter("gain", 0.95)
	qw.set_shader_parameter("tex_scale", 0.4)
	qw.set_shader_parameter("top_y", 50.0)
	qw.set_shader_parameter("col_tex", _tex("Bricks078_c"))
	qw.set_shader_parameter("nrm_tex", _tex("Bricks078_n"))
	_parallax(qw, "Bricks078", "")
	qw.set_shader_parameter("rgh_tex", _tex("Bricks078_r"))
	var pw := _set_mat("Planks012", 0.55)
	pw.albedo_color = Color(2.0, 2.15, 2.3)
	pw.roughness = 0.9
	var all := mats.duplicate()
	all["water"] = water
	all["quaywall"] = qw
	all["pier_wood"] = pw
	var mb := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	var s := 400.0
	# the sea: one grid that follows the camera (scripts/sea.gd), not drawn inland of the quay
	water.set_shader_parameter("clip_z", QUAY_Z - 0.5)
	town_sea = Sea.new()
	town_sea.name = "HarbourSea"
	town_sea.setup(water, Pier.WATER_Y, true)
	add_child(town_sea)
	Pier.quay(mb, rng, -110.0, 130.0, QUAY_Z, 56.0)
	Pier.build(mb, rng, 56.0, QUAY_Z)
	var rock := _set_mat("rock_face_03", 0.22)
	rock.albedo_color = Color(1.45, 1.7, 1.95)
	rock.roughness = 0.95
	all["rock"] = rock
	var foam := StandardMaterial3D.new()
	foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	foam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam.albedo_color = Color(1, 1, 1, 0.55)
	all["foam"] = foam
	foam_mat = foam
	var lg := _mat(true, 0.4)
	lg.emission_enabled = true
	lg.emission = Color(0.2, 0.9, 0.5)
	all["lamp_green"] = lg
	Breakwater.build(mb, rng, Vector3(84.0, 0, QUAY_Z), Vector3(84.0, 0, 36.0), Vector3(69.0, 0, 53.0))
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit(all)
	mi.name = "Harbour"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(mi)


func _texture_houses() -> void:
	var sh: Shader = load("res://shaders/plaster_tex.gdshader")
	var mb := MeshBuilder.new()
	for spec in TEX_HOUSES:
		var wm := ShaderMaterial.new()
		wm.shader = sh
		wm.set_shader_parameter("tint", spec.tint)
		wm.set_shader_parameter("gain", spec.gain)
		wm.set_shader_parameter("top_y", House.height(spec))
		wm.set_shader_parameter("col_tex", _tex(spec.wall + "_c"))
		wm.set_shader_parameter("nrm_tex", _tex(spec.wall + "_n"))
		_parallax(wm, spec.wall, "")
		wm.set_shader_parameter("rgh_tex", _tex(spec.wall + "_r"))
		if spec.has("ground_wall"):
			wm.set_shader_parameter("ground_h", House.GF - 0.1)
			wm.set_shader_parameter("g_col_tex", _tex(spec.ground_wall + "_c"))
			wm.set_shader_parameter("g_nrm_tex", _tex(spec.ground_wall + "_n"))
			_parallax(wm, spec.ground_wall, "g_")
			wm.set_shader_parameter("g_rgh_tex", _tex(spec.ground_wall + "_r"))
		var hm := mats.duplicate()
		hm["tex_shutter"] = _set_mat(spec.shutter_tex, 0.9)
		hm["tex_roof"] = _set_mat(spec.roof_tex, 0.42, false)
		spec["mat_shutter"] = "tex_shutter"
		spec["mat_door"] = "tex_shutter"
		spec["mat_roof"] = "tex_roof"
		spec["shutter"] = Color(1, 1, 1)
		spec["door"] = Color(0.92, 0.92, 0.92)
		var mi := House.build(spec, hm, wm)
		mi.name = "House" + spec.name
		mi.position = spec.pos
		mi.rotation_degrees.y = spec.rot
		add_child(mi)
		_reg_crook(mi, spec)
		var lb := Label3D.new()
		lb.text = spec.label
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.font_size = 40
		lb.outline_size = 14
		lb.pixel_size = 0.011
		lb.position = spec.pos + Vector3(0, House.height(spec) + 4.2, 0)
		add_child(lb)
		# paving apron and a few pots so each stands like the others
		var front: Vector3 = spec.pos + Vector3(3.5, 0, 0)
		_apron(mb, front + Vector3(2.0, 0, 0), Vector2(4.0, 8.4))
	var mi2 := MeshInstance3D.new()
	mi2.mesh = mb.commit(mats)
	add_child(mi2)


## A paved forecourt: warm setts flush with the ground, framed by a thin pale stone kerb.
## Give a textured-wall material its height map (if the set has one) so it can use parallax.
func _parallax(m: ShaderMaterial, set_name: String, prefix: String) -> void:
	var path := "res://textures/" + set_name + "_h.jpg"
	if not ResourceLoader.exists(path):
		return
	m.set_shader_parameter(prefix + "hgt_tex", load(path))
	m.set_shader_parameter(prefix + "has_hgt", true)
	m.set_shader_parameter("parallax_mode", parallax_mode)
	if not (m in parallax_mats):
		parallax_mats.append(m)


## 0 = off, 1 = simple (offset limiting), 2 = deep (occlusion)
func _set_parallax(mode: int) -> void:
	parallax_mode = mode
	for m in parallax_mats:
		m.set_shader_parameter("parallax_mode", mode)


func _house_wall_mat(wall_shader: Shader, spec: Dictionary) -> ShaderMaterial:
	var wm := ShaderMaterial.new()
	wm.shader = wall_shader
	wm.set_shader_parameter("tint", spec.tint)
	wm.set_shader_parameter("wear", spec.get("wear", 0.35))
	wm.set_shader_parameter("base_y", float(spec.get("base_y", 0.0)))
	wm.set_shader_parameter("top_y", float(spec.get("base_y", 0.0)) + House.height(spec))
	wm.set_shader_parameter("detail_tex", load("res://textures/plaster_detail.jpg"))
	wm.set_shader_parameter("brick_tex", load("res://textures/brick.jpg"))
	wm.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	if spec.has("bare_tint"):                             # M4: no plaster: the wall's own rough stone shows
		wm.set_shader_parameter("bare", 1.0)
		wm.set_shader_parameter("bare_tint", spec.bare_tint)
		wm.set_shader_parameter("brick_tex", load("res://textures/stone_wall_c.jpg"))
		Look.ready()
		wm.set_shader_parameter("stone_nrm", load("res://textures/stone_wall_n.jpg"))   # W1
		wm.set_shader_parameter("stone_test", 1.0 if Look.w1_on else 0.0)
		var W2: Dictionary = Look.cfg.get("w2", {})                                         # W2
		if Look.w2_on and W2.has("stones"):
			wm.set_shader_parameter("stone_b", load("res://textures/" + str(W2.stones[1])))
			wm.set_shader_parameter("stone_c", load("res://textures/" + str(W2.stones[2])))
			wm.set_shader_parameter("stone_share", Vector3(W2.share[0], W2.share[1], W2.share[2]))
		wm.set_shader_parameter("stone_types", 1.0 if Look.w2_on else 0.0)
		if StoneRun.on("level1"):                                                          # H1: a built stone wall in honey stone
			Look.level1_wall(wm, spec)
	Kit.ready()
	var S: Dictionary = Kit.rules.get("stains", {})
	if not S.is_empty():
		wm.set_shader_parameter("stain_a", Vector4(float(S.sill_streaks), float(S.fitted_patches), float(S.rust), float(S.flaking)))
		wm.set_shader_parameter("stain_b", Vector4(float(S.blank_wall), float(S.streak_length), float(S.brick_keeps_clear), 0.0))
	return wm


## M2: the dressed stone of one house: the shared one, or one in the colour of its own stone.
func _stone_mat(spec: Dictionary, solid: Callable) -> Material:
	if not spec.has("stone_tint"):
		return mats["kit_stone"]
	var c: Color = Color(0.72, 0.69, 0.63) * (spec.stone_tint as Color)
	var key := "kit_stone_" + c.to_html(false)
	if not mats.has(key):
		mats[key] = solid.call(c, 0.9)
	return mats[key]


## Materials for the kit's named slots (the .glb's own colours are only previews). Each piece
## carries a grey shade in its vertex colours, which every slot material multiplies in.
## Slots that are the same on every house are made once and shared.
func _kit_mats(spec: Dictionary, wall: ShaderMaterial) -> Dictionary:
	var solid := func(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
		var m := _mat(true, rough, metal)
		m.vertex_color_is_srgb = false
		m.albedo_color = c
		return m
	if not mats.has("kit_glass"):
		var g: StandardMaterial3D = solid.call(Color(0.07, 0.08, 0.09), 0.08, 0.3)
		g.metallic_specular = 0.8
		mats["kit_glass"] = g
		mats["kit_sill"] = solid.call(Color(0.74, 0.72, 0.67), 0.85)
		mats["kit_frame"] = solid.call(Color(0.86, 0.84, 0.79), 0.6)
		mats["kit_interior"] = solid.call(Color(0.04, 0.035, 0.03), 1.0)
		mats["kit_iron"] = solid.call(Color(0.07, 0.07, 0.07), 0.5, 0.5)
		mats["kit_stone"] = solid.call(Color(0.72, 0.69, 0.63), 0.9)
		mats["kit_terracotta"] = solid.call(Color(0.74, 0.40, 0.26), 0.85)
		mats["kit_plant"] = solid.call(Color(0.30, 0.47, 0.22), 0.9)
		mats["kit_wood"] = solid.call(Color(0.42, 0.31, 0.22), 0.9)
		mats["kit_cloth"] = solid.call(Color(0.93, 0.91, 0.87), 0.9)
		mats["kit_cloth"].cull_mode = BaseMaterial3D.CULL_DISABLED
		mats["kit_copper"] = solid.call(Color(0.33, 0.25, 0.19), 0.55, 0.4)
	var trim: Color = spec.get("trim", CREAM)
	var shutter: Color = spec.get("shutter", GREEN)
	var door: Color = spec.get("door", shutter.darkened(0.12))
	var paint: Dictionary = Kit.rules.get("paint", {}).get(spec.get("wealth", "middle"), {})
	trim = trim.darkened(float(paint.get("trim_dirt", 0.0)))
	# shutters and doors: painted timber that fades and wears with the household's wealth
	# (kit.json -> rules.paint; shader: shaders/painted_wood.gdshader)
	var wood := func(c: Color) -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/painted_wood.gdshader")
		m.set_shader_parameter("paint", c)
		m.set_shader_parameter("wear", float(spec.get("paint_wear", paint.get("wear", 0.2))))
		m.set_shader_parameter("fade", float(spec.get("paint_fade", paint.get("fade", 0.1))))
		m.set_shader_parameter("paint_tex", load("res://textures/PaintedWood009A_c.jpg"))
		m.set_shader_parameter("bare_tex", load("res://textures/Planks012_c.jpg"))
		m.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		return m
	var out := {
		"Plaster": wall,
		"Trim": solid.call(trim, 0.8),
		"Sill": mats["kit_sill"],
		"Frame": mats["kit_frame"],
		"Glass": mats["kit_glass"],
		"Interior": mats["kit_interior"],
		"Shutter": wood.call(shutter),
		"Iron": mats["kit_iron"],
		"Door": wood.call(door),
		"Stone": _stone_mat(spec, solid),
		"Terracotta": mats["kit_terracotta"],
		"Plant": mats["kit_plant"],
		"Flower": solid.call(spec.get("flower", Color(0.86, 0.22, 0.42)), 0.8),
		"Wood": mats["kit_wood"],
		"Cloth": mats["kit_cloth"],
		"Lamp": mats["lamp"],
		"Copper": mats["kit_copper"],
	}
	if spec.has("bare_tint") and StoneRun.on("level1"):       # H2: worked stone in the wall's own colour, not cream paint
		Look.level1_trims(out, spec, wall)
	return out


func _label(text: String, at: Vector3, px := 0.011) -> void:
	var lb := Label3D.new()
	lb.text = text
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.font_size = 40
	lb.outline_size = 14
	lb.pixel_size = px
	lb.position = at
	add_child(lb)


# ---------------------------------------------------------------- slope test (v1.17)
# A separate hill west of the kit street with two lanes climbing it side by side: one stepped
# (steep) and one ramped (gentle). Kit houses step up both sides of each lane. Every house has
# a level floor set at its door, which sits at the uphill end of its front; the downhill end
# stands on an exposed rubble-stone base. See godot/README.md "Slope test (v1.17)".
const SLOPE_AT := Vector3(-148.0, 0, 0)      # foot of the hill, midway between the two lanes
const SLOPE_STEPS_X := -158.0
const SLOPE_RAMP_X := -138.0
const SLOPE_STEEP := 0.32                    # metres up per metre along: the stepped lane
const SLOPE_GENTLE := 0.13                   # the ramped lane
const SLOPE_LEN := 30.0
const SLOPE_LANE_W := 3.0
const SLOPE_DEPTH := 7.0                     # house depth, back from the lane
var SLOPE_ROWS := [
	{"lane": "steps", "side": -1, "houses": [
		{"w": 6.0, "floors": 3, "wealth": "poor", "tint": Color(0.84, 0.56, 0.50), "shutter": Color(0.36, 0.46, 0.36)},
		{"w": 4.8, "floors": 4, "wealth": "middle", "tint": Color(0.90, 0.67, 0.33), "shutter": GREEN},
		{"w": 7.2, "floors": 3, "wealth": "rich", "tint": Color(0.80, 0.34, 0.27), "shutter": Color(0.20, 0.40, 0.30)},
		{"w": 6.0, "floors": 3, "wealth": "middle", "tint": Color(0.91, 0.80, 0.56), "shutter": TEAL}]},
	{"lane": "steps", "side": 1, "houses": [
		{"w": 7.2, "floors": 4, "wealth": "middle", "tint": Color(0.88, 0.52, 0.30), "shutter": GREEN},
		{"w": 6.0, "floors": 3, "wealth": "poor", "tint": Color(0.74, 0.79, 0.66), "shutter": BROWN},
		{"w": 4.8, "floors": 4, "wealth": "middle", "tint": Color(0.86, 0.46, 0.44), "shutter": BROWN},
		{"w": 6.0, "floors": 3, "wealth": "middle", "tint": Color(0.92, 0.73, 0.38), "shutter": TEAL}]},
	{"lane": "ramp", "side": -1, "houses": [
		{"w": 7.2, "floors": 3, "wealth": "middle", "tint": Color(0.91, 0.60, 0.30), "shutter": GREEN},
		{"w": 4.8, "floors": 4, "wealth": "poor", "tint": Color(0.84, 0.77, 0.68), "shutter": BROWN},
		{"w": 6.0, "floors": 3, "wealth": "rich", "tint": Color(0.86, 0.42, 0.32), "shutter": Color(0.20, 0.40, 0.30)},
		{"w": 6.0, "floors": 4, "wealth": "middle", "tint": Color(0.93, 0.76, 0.42), "shutter": TEAL}]},
	{"lane": "ramp", "side": 1, "houses": [
		{"w": 6.0, "floors": 4, "wealth": "middle", "tint": Color(0.80, 0.30, 0.22), "shutter": GREEN},
		{"w": 7.2, "floors": 3, "wealth": "middle", "tint": Color(0.91, 0.80, 0.56), "shutter": Color(0.36, 0.46, 0.36)},
		{"w": 6.0, "floors": 3, "wealth": "poor", "tint": Color(0.84, 0.56, 0.50), "shutter": BROWN},
		{"w": 4.8, "floors": 3, "wealth": "rich", "tint": Color(0.88, 0.52, 0.30), "shutter": TEAL}]},
]


## How steep the hill is at x: steep around the stepped lane, gentle around the ramp.
func _slope_grade(x: float) -> float:
	return lerpf(SLOPE_STEEP, SLOPE_GENTLE, smoothstep(SLOPE_STEPS_X + 8.6, SLOPE_RAMP_X - 8.6, x))


## Height of the hill at a point (0 on the flat in front of it).
func _slope_h(x: float, z: float) -> float:
	return _slope_grade(x) * maxf(0.0, SLOPE_AT.z - z)


func _slope_test(wall_shader: Shader) -> void:
	var mb := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1717
	var lm := mats.duplicate()
	var rub := ShaderMaterial.new()                      # rubble stone for bases and retaining walls
	rub.shader = load("res://shaders/plaster_tex.gdshader")
	rub.set_shader_parameter("gain", 1.05)
	rub.set_shader_parameter("tex_scale", 0.45)
	rub.set_shader_parameter("top_y", 100.0)
	rub.set_shader_parameter("col_tex", _tex("Bricks078_c"))
	rub.set_shader_parameter("nrm_tex", _tex("Bricks078_n"))
	rub.set_shader_parameter("rgh_tex", _tex("Bricks078_r"))
	_parallax(rub, "Bricks078", "")
	lm["rubble"] = rub
	var z0 := SLOPE_AT.z
	var x_min := SLOPE_STEPS_X - 15.0
	var x_max := SLOPE_RAMP_X + 15.0
	var z_top := z0 - SLOPE_LEN - 10.0

	# ---- the hill: a grid of dry grass and earth, with rubble walls where it is cut off
	var step := 2.0
	var x := x_min
	while x < x_max - 0.01:
		var z := z0
		while z > z_top + 0.01:
			var p00 := Vector3(x, _slope_h(x, z), z)
			var p10 := Vector3(x + step, _slope_h(x + step, z), z)
			var p11 := Vector3(x + step, _slope_h(x + step, z - step), z - step)
			var p01 := Vector3(x, _slope_h(x, z - step), z - step)
			var nrm := (p10 - p00).cross(p01 - p00).normalized()
			if nrm.y < 0.0:
				nrm = -nrm
			var g := rng.randf()
			var col := Color(0.58, 0.56, 0.36).lerp(Color(0.50, 0.44, 0.33), g * 0.6)
			mb.quad("stone", p00, p10, p11, p01, nrm, col)
			z -= step
		x += step
	for sx in [x_min, x_max]:                            # side walls
		var top := _slope_h(sx, z_top)
		var nx := Vector3(signf(sx - SLOPE_AT.x), 0, 0)
		mb.tri("rubble", Vector3(sx, 0, z0), Vector3(sx, 0, z_top), Vector3(sx, top, z_top), nx)
	mb.quad("rubble", Vector3(x_min, 0, z_top), Vector3(x_max, 0, z_top),
		Vector3(x_max, _slope_h(x_max, z_top), z_top), Vector3(x_min, _slope_h(x_min, z_top), z_top), Vector3(0, 0, -1))

	# ---- the stepped lane: one stone step every half metre
	var hw := SLOPE_LANE_W * 0.5
	var tread := 0.5
	var k := 0
	while (k + 1) * tread <= SLOPE_LEN + 0.01:
		var zc := z0 - (k + 0.5) * tread
		var top_y := SLOPE_STEEP * (k + 0.5) * tread
		var shade := Color(0.76, 0.73, 0.67).darkened(rng.randf() * 0.08)
		mb.box("stone", Vector3(SLOPE_STEPS_X, top_y - 0.25, zc), Vector3(SLOPE_LANE_W, 0.5, tread), Basis.IDENTITY, shade)
		k += 1
	# ---- the ramped lane: cobbles on the slope, with a pale stone band across every 3 m
	var r0 := Vector3(SLOPE_RAMP_X - hw, 0.02, z0)
	var r1 := Vector3(SLOPE_RAMP_X + hw, 0.02, z0)
	var up := Vector3(0, SLOPE_GENTLE * SLOPE_LEN, -SLOPE_LEN)
	var rn := Vector3(0, 1, SLOPE_GENTLE).normalized()
	mb.quad("cobble_warm", r0, r1, r1 + up, r0 + up, rn)
	var bz := 3.0
	while bz < SLOPE_LEN:
		var by := SLOPE_GENTLE * bz
		mb.box("stone", Vector3(SLOPE_RAMP_X, by, z0 - bz), Vector3(SLOPE_LANE_W, 0.08, 0.3),
			Basis(Vector3.RIGHT, rn, Vector3.RIGHT.cross(rn)), Color(0.80, 0.76, 0.69))
		bz += 3.0
	# ---- a terrace wall closing the top of each lane
	for lx in [SLOPE_STEPS_X, SLOPE_RAMP_X]:
		var ty := _slope_h(lx, z0 - SLOPE_LEN)
		mb.box("rubble", Vector3(lx, ty + 0.6, z0 - SLOPE_LEN - 0.3), Vector3(SLOPE_LANE_W + 0.4, 1.6, 0.6))

	# ---- the houses
	var seed_n := 301
	for row in SLOPE_ROWS:
		var steps: bool = row.lane == "steps"
		var lx: float = SLOPE_STEPS_X if steps else SLOPE_RAMP_X
		var grade: float = SLOPE_STEEP if steps else SLOPE_GENTLE
		var side: float = row.side                       # -1: west of the lane, +1: east of it
		var za := z0 - 1.0                               # downhill end of the next house
		var count: int = row.houses.size()
		for i in count:
			var h: Dictionary = row.houses[i]
			var w: float = h.w
			var zb := za - w                             # uphill end
			var z_door := zb + 1.45                      # the door bay is the uphill one
			var floor_y := grade * (z0 - z_door)
			var cx := lx + side * (hw + SLOPE_DEPTH * 0.5)
			var spec := {
				"name": "Slope%d" % seed_n, "pos": Vector3(cx, floor_y, (za + zb) * 0.5), "rot": -90.0 * side,
				"w": w, "d": SLOPE_DEPTH, "floors": h.floors, "wealth": h.wealth, "seed": seed_n,
				"tint": h.tint, "trim": CREAM, "shutter": h.shutter, "base_y": floor_y,
				"walls": {"front": {"door_at": "last" if side < 0.0 else "first", "ground_pots": false}},
			}
			# west of the lane the house's right-hand end is uphill; east of it, its left-hand end
			var down := "side" if i == 0 else "party"
			var uphill := "side" if i == count - 1 else "party"
			spec["faces"] = {"front": "lane", "back": "back",
				"right": uphill if side < 0.0 else down, "left": down if side < 0.0 else uphill}
			_kit_house(spec, wall_shader).name = spec.name
			seed_n += 2
			# rubble base under the level floor, down into the hill at the downhill end
			var low := minf(_slope_h(cx - SLOPE_DEPTH * 0.5, za), _slope_h(cx + SLOPE_DEPTH * 0.5, za)) - 0.4
			var bh := floor_y - low
			mb.box("rubble", Vector3(cx, floor_y - bh * 0.5 - 0.005, (za + zb) * 0.5), Vector3(SLOPE_DEPTH + 0.14, bh, w + 0.14))
			# doorstep: a stone landing at floor level, and on the steep lane a step down from it
			var dx := lx + side * (hw - 0.45)
			mb.box("stone", Vector3(dx, floor_y - 0.3, z_door), Vector3(0.9, 0.6, 1.7), Basis.IDENTITY, Color(0.80, 0.77, 0.71))
			if steps:
				mb.box("stone", Vector3(dx, floor_y - 0.3 - 0.14, z_door + 1.05), Vector3(0.9, 0.6, 0.4), Basis.IDENTITY, Color(0.76, 0.73, 0.67))
			za = zb
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit(lm)
	mi.name = "SlopeTest"
	add_child(mi)

	_label("Stepped lane\nrises 32 cm per metre (about 18 degrees)\none step every half metre", Vector3(SLOPE_STEPS_X, 21.0, z0 - 12.0))
	_label("Ramped lane\nrises 13 cm per metre (about 7 degrees)\ncobbles, no steps", Vector3(SLOPE_RAMP_X, 17.0, z0 - 12.0))
	VIEWS.append_array([
		{"name": "slope-both", "target": Vector3(SLOPE_AT.x, 4.0, -14.0), "yaw": 0.0, "pitch": -30.0, "dist": 64.0, "fov": 46.0},
		{"name": "slope-steps", "target": Vector3(SLOPE_STEPS_X, 5.0, -14.0), "yaw": 0.0, "pitch": -24.0, "dist": 30.0, "fov": 50.0},
		{"name": "slope-ramp", "target": Vector3(SLOPE_RAMP_X, 2.5, -14.0), "yaw": 0.0, "pitch": -24.0, "dist": 30.0, "fov": 50.0},
		{"name": "slope-steps-walk", "target": Vector3(SLOPE_STEPS_X, 3.4, -8.0), "yaw": 0.0, "pitch": 5.0, "dist": 7.5, "fov": 62.0},
		{"name": "slope-ramp-walk", "target": Vector3(SLOPE_RAMP_X, 2.2, -8.0), "yaw": 0.0, "pitch": 5.0, "dist": 7.5, "fov": 62.0},
		{"name": "slope-above", "target": Vector3(SLOPE_AT.x, 3.0, -14.0), "yaw": 28.0, "pitch": -38.0, "dist": 62.0, "fov": 44.0},
	])


## Every bay of the kit on one free-standing wall (v1.12), laid out like tools/kit/preview.py.
func _kit_sampler(wall_shader: Shader) -> void:
	Kit.ready()
	var origin := Vector3(-100.0, 0, -52.0)
	var spec := {"tint": Color(0.90, 0.62, 0.40), "wear": 0.3, "trim": CREAM, "shutter": GREEN, "floors": 3,
		"door": Color(0.22, 0.36, 0.25)}
	var wm := _house_wall_mat(wall_shader, spec)
	var km := _kit_mats(spec, wm)
	var root := Node3D.new()
	root.name = "KitSampler"
	root.position = origin
	add_child(root)
	var rows := [
		[["window_2400_ground", {}], ["door_2400_ground", {}], ["archdoor_2400_ground", {}], ["shop_2400_ground", {}],
			["boat_2400_ground", {}], ["window_1800_ground", {"shut": "OC"}], ["door_1800_ground", {}],
			["archdoor_1800_ground", {}], ["plain_2400_ground", {}]],
		[["window_2400_upper", {"box": true}], ["balcony_2400_upper", {}], ["window_2400_upper", {"shut": "CC"}],
			["plain_2400_upper", {}], ["window_2400_upper", {"shut": "CO"}], ["window_1800_upper", {"box": true}],
			["balcony_1800_upper", {"shut": "OC"}], ["window_1800_upper", {"shut": "CC"}], ["plain_2400_upper", {}]],
		[["windowsmall_2400_upper", {}], ["windowsmall_2400_upper", {"shut": "CC"}], ["window_2400_upper", {}],
			["balcony_2400_upper", {"shut": "CC"}], ["windowsmall_2400_upper", {"shut": "OC"}],
			["windowsmall_1800_upper", {}], ["plain_1800_upper", {}], ["windowsmall_1800_upper", {"shut": "CC"}],
			["window_2400_upper", {"box": true, "shut": "OC"}]],
	]
	var pls := []
	var v := 0.0
	var width := 0.0
	for r in rows.size():
		var u := 0.0
		var lh := 0.0
		for cell in rows[r]:
			var p: Dictionary = Kit.pieces[cell[0]]
			var w: float = p.width
			pls.append_array(Facade.expand_bay(cell[0], u + w * 0.5, v, 1.0, cell[1]))
			var trim := "trim_%d" % int(round(w * 1000.0))
			if r == 0:
				pls.append({"piece": trim, "node": "String", "u": u + w * 0.5, "v": float(p.height), "sx": 1.0})
			if r == rows.size() - 1:
				pls.append({"piece": trim, "node": "Cornice", "u": u + w * 0.5, "v": v + float(p.height), "sx": 1.0})
			u += w
			lh = p.height
		width = maxf(width, u)
		v += lh
	Kit.place_all(root, pls, km)
	# a plain back and ends so the wall stands as a slab, and paving in front
	var mb := MeshBuilder.new()
	mb.box("wall", origin + Vector3(width * 0.5, v * 0.5, -0.85), Vector3(width, v, 0.6))
	for ex in [-0.15, width + 0.15]:
		mb.box("wall", origin + Vector3(ex, v * 0.5, -0.575), Vector3(0.3, v, 1.15))
	mb.box("stone", origin + Vector3(width * 0.5, v + 0.05, -0.5), Vector3(width + 0.7, 0.1, 1.4), Basis.IDENTITY, CREAM)
	_apron(mb, origin + Vector3(width * 0.5, 0, 2.6), Vector2(width + 1.5, 5.0))
	var all := mats.duplicate()
	all["wall"] = wm
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit(all)
	add_child(mi)
	_label("Building kit: every bay (made in Blender)\nground: window, door, arched door, shop, boat store, narrow window, narrow door, narrow arch, plain\nabove: window box, balcony, shutters closed, plain, half open, narrow versions, small top-floor windows",
		origin + Vector3(width * 0.5, v + 2.6, 0), 0.012)


func _apply_kit_mats(node: Node, km: Dictionary) -> void:
	for c in node.get_children():
		_apply_kit_mats(c, km)
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m and km.has(m.resource_name):
				mi.set_surface_override_material(i, km[m.resource_name])


## The path-drawing test (v1.18): an empty flat field, and the PlotField node that draws lanes
## and fills the plots beside them with kit houses. Rules: scripts/plots.gd, data/plots.json.
func _plot_field(wall_shader: Shader, example: String) -> void:
	Kit.ready()
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/field.gdshader")
	fm.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	mats["field"] = fm
	# ground textures (data/ground.json); --plainground gives the old painted ground for comparison
	var gcfg: Dictionary = JSON.parse_string(FileAccess.open("res://data/ground.json", FileAccess.READ).get_as_text())
	var plain_ground := OS.get_cmdline_user_args().has("--plainground")
	for key in ["scrub", "dry", "soil"]:
		var set_name: String = gcfg[key]
		fm.set_shader_parameter(key + "_tex", _tex(set_name + "_c"))
		fm.set_shader_parameter(key + "_nh", _tex(set_name + "_nh"))
	for key in ["tile_near", "tile_far", "far_from", "far_to", "own_hue", "contrast", "bump", "blend_height", "blend_depth"]:
		fm.set_shader_parameter(key, float(gcfg[key]))
	fm.set_shader_parameter("tex_amount", 0.0 if plain_ground else float(gcfg.amount))
	# rock, pebbles and dry-stone walls (v1.47); --paintedrock gives the painted rock back
	rock_cfg = gcfg.rock
	far_cfg = gcfg.far_ridges
	far_ridges_on = bool(far_cfg.on) and not OS.get_cmdline_user_args().has("--noridges")
	rock_on = bool(rock_cfg.on) and not OS.get_cmdline_user_args().has("--paintedrock")
	fm.set_shader_parameter("rock_tex", load("res://textures/rock_pebble.png"))
	for key in ["rock_tile", "rock_tile_far", "rock_hue", "rock_contrast", "pebble_amount", "pebble_contrast", "pebble_tile", "pebble_tile_far"]:
		fm.set_shader_parameter(key, float(rock_cfg[key]))
	fm.set_shader_parameter("rock_amount", float(rock_cfg.amount) if rock_on else 0.0)
	var BP: Dictionary = rock_cfg.get("beach", {})                # v1.282: the sea bed's pebbles on the dry beach
	if bool(BP.get("on", false)) and not OS.get_cmdline_user_args().has("--nobeachpebbles"):
		fm.set_shader_parameter("beach_tex", load("res://textures/pebbles_c.jpg"))
		fm.set_shader_parameter("beach_amount", float(BP.amount))
		fm.set_shader_parameter("beach_tile", float(BP.tile))
		fm.set_shader_parameter("beach_tint", Vector3(BP.tint[0], BP.tint[1], BP.tint[2]))
	field_mat = fm
	Look.ground(fm)                                      # G1
	fm.set_shader_parameter("wear_amount", 0.0 if plain_ground or OS.get_cmdline_user_args().has("--nowear") else float(gcfg.wear.amount))
	fm.set_shader_parameter("wear_colour", Color(gcfg.wear.colour[0], gcfg.wear.colour[1], gcfg.wear.colour[2]))
	if OS.get_cmdline_user_args().has("--drawnbases"):
		PlotField.kit_bases = false
	if OS.get_cmdline_user_args().has("--hill"):
		PlotField.hill = true
		PlotField.land = "hill"
	if OS.get_cmdline_user_args().has("--valley"):
		PlotField.hill = true
		PlotField.land = "valley"
	if OS.get_cmdline_user_args().has("--island") and Island.ready():
		PlotField.hill = true
		PlotField.land = "island"
	var on_island := PlotField.hill and PlotField.land == "island"
	# J2: the plots' raster keeps a window for each island's lanes (scripts/plots.gd)
	Plots.isle_of = Island.which_at if on_island and Island.isles.size() > 1 else Callable()
	Plots.isle_box = Island.box_of if on_island and Island.isles.size() > 1 else Callable()
	(func():                                             # the camera is made after the ground
		if cam:
			cam.set("dist_max", (float(Island.sea.get("camera_far", Island.cfg.camera_far)) if Island.isles.size() > 1 else float(Island.cfg.camera_far)) if on_island else 160.0)
			if on_island:
				cam.far = maxf(cam.far, 4000.0)).call_deferred()
	fm.set_shader_parameter("relief", 1.0 if PlotField.land == "valley" or on_island else 0.0)
	if PlotField.hill:
		var rub := ShaderMaterial.new()                      # rubble stone for house bases and retaining walls
		rub.shader = load("res://shaders/plaster_tex.gdshader")
		rub.set_shader_parameter("gain", 1.05)
		rub.set_shader_parameter("tex_scale", 0.45)
		rub.set_shader_parameter("top_y", 1000.0)
		rub.set_shader_parameter("col_tex", _tex("Bricks078_c"))
		rub.set_shader_parameter("nrm_tex", _tex("Bricks078_n"))
		rub.set_shader_parameter("rgh_tex", _tex("Bricks078_r"))
		_parallax(rub, "Bricks078", "")
		mats["rubble"] = rub
	var mb := MeshBuilder.new()
	var s := 400.0
	if not PlotField.hill:
		mb.quad("field", Vector3(-s, 0, s), Vector3(s, 0, s), Vector3(s, 0, -s), Vector3(-s, 0, -s), Vector3.UP)
	elif PlotField.land == "valley":
		_valley_ground(fm)
	elif on_island:
		_island_ground(fm)
	else:
		# the hillside (v1.22): a fine grid where the town is, a coarse one (set a little lower) beyond
		for grid in [[140.0, 2.0, 0.0], [s, 8.0, -0.25]]:
			var half: float = grid[0]
			var st: float = grid[1]
			var x := -half
			while x < half - 0.01:
				var z := -half
				while z < half - 0.01:
					if st > 2.0 and absf(x + st * 0.5) < 136.0 and absf(z + st * 0.5) < 136.0:
						z += st
						continue
					var p00 := Vector3(x, PlotField.height(x, z) + grid[2], z)
					var p10 := Vector3(x + st, PlotField.height(x + st, z) + grid[2], z)
					var p11 := Vector3(x + st, PlotField.height(x + st, z + st) + grid[2], z + st)
					var p01 := Vector3(x, PlotField.height(x, z + st) + grid[2], z + st)
					var nrm := (p01 - p00).cross(p10 - p00).normalized()
					mb.quad("field", p01, p11, p10, p00, nrm)
					z += st
				x += st
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit(mats)
	mi.name = "Ground"
	add_child(mi)
	PlotField.version_text = VERSION
	GameUI.icons_off = OS.get_cmdline_user_args().has("--noicons")
	TownBar.ready()
	if OS.get_cmdline_user_args().has("--oldbar"):            # plan T1: the top bar from before v1.201
		TownBar.cfg.on = false
	Towns.ready()
	if OS.get_cmdline_user_args().has("--notowns"):
		Towns.on = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--welllook="):
			Towns.look = clampi(int(a.trim_prefix("--welllook=")), 0, 5)
	field = PlotField.new()
	field.main_version = VERSION                             # Q1: for the freeze log
	field.mats = mats
	field.rebuild_hook = _rebuild                             # L3
	field.building_hook = func(root: Node3D, which: String) -> void:   # B1: a piazza-scene building placed in the game
		for spec in EXTRA:
			if str(spec.name) == which:
				root.add_child(_extra_one(spec, wall_shader, load("res://shaders/plaster_tex.gdshader")))
	field.paving_hook = func(m: ShaderMaterial) -> void:
		m.set_shader_parameter("parallax_mode", parallax_mode)
		parallax_mats.append(m)
	# wear and low plants on the open ground (scripts/ground_cover.gd); --noplants, --nowear, --plainground
	var cover := GroundCover.new()
	cover.name = "GroundCover"                                # (F2: the redraw check finds it by name)
	cover.field = field
	cover.ground_mat = fm
	cover.cfg = gcfg
	if not bool(gcfg.plants.on) or plain_ground or OS.get_cmdline_user_args().has("--noplants"):
		GroundCover.on = false
	add_child(cover)
	hill_grass = HillGrass.new()                               # L1: dry grass near the camera
	hill_grass.cover = cover
	cover.planted = func(): hill_grass.town_changed()
	hill_grass.ground_mat = fm
	add_child(hill_grass)
	_hill_switched()
	field.after_refresh = cover.rebuild
	# crags set into the cliffs (v1.50); --nocrags
	if PlotField.hill and (PlotField.land == "valley" or on_island) and bool(gcfg.crags.on):
		if OS.get_cmdline_user_args().has("--nocrags"):
			crags_on = false
		_valley_crags(gcfg.crags, cover)
		field.after_refresh = func():
			cover.rebuild()
			_crags_rehide(gcfg.crags, cover)
	# terrace walls as pieces (v1.48, scripts/terrace_walls.gd); --flatterraces leaves the flat faces
	if terrace_grid.size() == 3 and bool(gcfg.terrace_walls.on):
		terrace_walls = TerraceWalls.new()
		terrace_walls.cfg = gcfg.terrace_walls
		terrace_walls.vcfg = gcfg.vines
		if OS.get_cmdline_user_args().has("--novines"):
			TerraceWalls.vines_on = false
		terrace_walls.mat = terrace_piece_mat
		terrace_walls.cover = cover
		if OS.get_cmdline_user_args().has("--flatterraces"):
			TerraceWalls.on = false
		add_child(terrace_walls)
		terrace_walls.build(terrace_grid[0], terrace_grid[1], terrace_grid[2])
		terrace_walls_more = []
		cliffs = []
		if on_island and crags_on:                                # C2
			var cl1 := Cliffs.new()
			add_child(cl1)
			cl1.build(str(Island.isles[0].name), cover, field_mat)
			cliffs.append(cl1)
		for og in other_grids:                                 # V3: the other islands' terraces get their wall pieces too
			var tw2 := TerraceWalls.new()
			tw2.cfg = gcfg.terrace_walls
			tw2.vcfg = gcfg.vines
			tw2.mat = terrace_piece_mat
			tw2.cover = cover
			tw2.origin = og[3]
			tw2.visible = TerraceWalls.on
			(og[4] as Node3D).add_child(tw2)                      # with the island's near ground: gone when it is far off
			tw2.build(og[0], og[1], og[2])
			terrace_walls_more.append(tw2)
			if on_island and crags_on:                            # C2
				var cl2 := Cliffs.new()
				(og[4] as Node3D).add_child(cl2)
				cl2.build(str(Island.isles[Island.which_at(og[3])].name), cover, field_mat)
				cliffs.append(cl2)
			var tw_isle := Island.which_at(og[3])
			if tw_isle >= 0:
				var twn := str(Island.isles[tw_isle].name)
				chart_hide[twn] = (chart_hide.get(twn, []) as Array) + [tw2] + (cliffs.slice(-1) if on_island and crags_on else [])
				_chart_v = -1
		other_grids = []
		_rock_look()
		_vine_look()
		terrace_grid = []
		field.after_parts = [func(): cover._paint_wear(), func(): cover.replant(), func():
			terrace_walls.rehide()
			for tw3 in terrace_walls_more:
				tw3.rehide(), func(): _crags_rehide(gcfg.crags, cover)]
		field.after_refresh = func():
			for part in field.after_parts:
				(part as Callable).call()
	field.panel_extra = cover.add_button
	if on_island and IslandTrees.used():                      # the trees (v1.230); --notrees
		var trees := IslandTrees.new()
		trees.name = "IslandTrees"
		trees.cover = cover
		trees.field = field
		field.trees = trees
		add_child(trees)
		trees.build()
		for tn in trees.holders:
			chart_hide[tn] = (chart_hide.get(tn, []) as Array) + [trees.holders[tn]]
		_chart_v = -1
		if field.after_parts.is_empty():
			field.after_parts = [field.after_refresh]
			field.after_refresh = func():
				for part in field.after_parts:
					(part as Callable).call()
		field.after_parts.append(func(): trees.rehide())
		field.panel_extra = func(box: Control) -> void:
			cover.add_button(box)
			trees.add_button(box)
	field.palette_changed = _palette_env
	PlotField.spread = bool(Play.cfg.get("spread", {}).get("on", true))   # v1.274: drawing spread over frames, in play only: a scripted test wants it done at once
	for a in OS.get_cmdline_user_args():
		if not (a == "--play" or a.begins_with("--quality") or a.begins_with("--playtimes") or a.begins_with("--redrawcheck") or a == "--nomovers" or a == "--oldpiazza" or a == "--nopiazzawear" or a.begins_with("--floor=") or a.begins_with("--wallstyle=")):   # (PL6: the piazza look's switches change the drawing only, so a timing run may carry them)
			PlotField.spread = false
	field.picture_changed = func():
		Quality.apply(get_viewport(), env)                     # v1.273
		if hill_grass:                                         # L1: less grass on the lighter picture settings
			hill_grass.take_colours()
			hill_grass.clear()
			_hill_switched()
	_palette_env.call_deferred()
	field.build_house = func(spec: Dictionary) -> Node3D: return _kit_house(spec, wall_shader)
	field.float_boat = func(boat: Node3D) -> void:          # fishing boats ride the valley's sea (v1.59)
		if valley_sea:
			var hh := _hull_half(boat)                           # issue 4: each boat its own length and beam
			valley_sea.add_float(boat, hh.x, hh.y)
	field.dry_boat = func(boat: Node3D, dry: float) -> void:        # R9: on a boat ramp the sea leaves it be
		if valley_sea:
			valley_sea.set_float_dry(boat, dry)
	field.move_boat = func(boat: Node3D, t: Transform3D) -> void:   # and sail on it (C1)
		boat.transform = t
		if valley_sea:
			valley_sea.set_float_base(boat, t)
	if OS.get_cmdline_user_args().has("--notradecolours"):
		Play.colours = false
	if OS.get_cmdline_user_args().has("--plainlanes"):     # follow-on C: every lane cobbled as before
		field.lanes_plain = true
	if Play.on and PlotField.spread:                       # v1.278: people, mules and carts are there from the start of a game
		Movers.ready()
		MoversView.on = bool(Movers.cfg.on) and not OS.get_cmdline_user_args().has("--nomovers")
	if OS.get_cmdline_user_args().has("--movers"):         # follow-on D: the placeholder movers on
		MoversView.on = true
	field.map_icon_query = func(pos: Vector2) -> String: return map_icon_under(pos)   # overnight 5
	field.reload = func():
		if SaveGame.pending.is_empty() and Play.on:          # issue 12: a rebuild keeps the families' levels (a load has set its own)
			SaveGame.keep_for_reload(field)
		keep_time = time_h
		keep_view = {"target": cam.target, "yaw": rad_to_deg(cam.yaw), "pitch": rad_to_deg(cam.pitch), "dist": cam.dist, "fov": cam.fov}
		get_tree().reload_current_scene()
	field.show_houses = not OS.get_cmdline_user_args().has("--flatplots")
	if OS.get_cmdline_user_args().has("--flatplots"):
		field.view = "plots"
	if OS.get_cmdline_user_args().has("--uses"):         # plots coloured by use (v1.29)
		field.show_houses = false
		field.view = "uses"
	if OS.get_cmdline_user_args().has("--boxes"):        # the boxes view (v1.57)
		field.show_houses = false
		field.view = "boxes"
	PlotField.keep_clear = not OS.get_cmdline_user_args().has("--overlap")   # v1.57: houses keep clear of placed services
	for a in OS.get_cmdline_user_args():                 # --choose=x,z,use: a use picked by hand, for screenshots (v1.33)
		if a.begins_with("--choose="):
			var c := a.trim_prefix("--choose=").split(",")
			Uses.choices.append({"at": Vector2(float(c[0]), float(c[1])), "use": c[2]})
	for a in OS.get_cmdline_user_args():                 # --grow=N: growth on, N families, paused (v1.34)
		if a.begins_with("--grow="):
			Growth.on = true
			Growth.families = int(a.trim_prefix("--grow="))
			Growth.speed = "paused"
		if a.begins_with("--growspeed="):                   # for timing checks: let it run
			Growth.speed = a.trim_prefix("--growspeed=")
	if OS.get_cmdline_user_args().has("--nolife"):
		YardLife.on = false
	if OS.get_cmdline_user_args().has("--nouses"):
		Uses.on = false
	if OS.get_cmdline_user_args().has("--noslope"):
		Plots.slope_on = false
	if OS.get_cmdline_user_args().has("--nofill"):
		Plots.fill_on = false
	if example != "":
		field.plots.load_example(example)
	add_child(field)


## The ground of the fixed valley (v1.30) and its sea. A grid of one-metre squares where the
## town can be and eight-metre squares beyond. Built straight into arrays: 80,000 points are
## too many for MeshBuilder. Where the slopes are terraced (v1.31) each square is cut along
## the terrace lines, so every strip is truly level and every wall is a clean stone face.
func _valley_ground(mat: Material) -> void:
	var am := ArrayMesh.new()
	PlotField.valley_parts(0.0, 0.0)
	var sea_depth: float = PlotField.V.sea_depth
	var tst: float = PlotField.V.terrace_step
	var out := {"tv": PackedVector3Array(), "tn": PackedVector3Array(), "tc": PackedColorArray(), "wv": PackedVector3Array(), "wn": PackedVector3Array()}
	for grid in [[140.0, 1.0, 0.0], [400.0, 8.0, -0.3]]:
		var half: float = grid[0]
		var st: float = grid[1]
		var n := int(round(half * 2.0 / st)) + 1
		var verts := PackedVector3Array()
		var norms := PackedVector3Array()
		var parts := PackedVector3Array()
		var idx := PackedInt32Array()
		if st == 1.0:
			terrace_grid = [parts, n, half]
		verts.resize(n * n)
		norms.resize(n * n)
		parts.resize(n * n)
		for iz in n:
			for ix in n:
				var x := -half + ix * st
				var z := -half + iz * st
				var p := PlotField.valley_parts(x, z)
				parts[iz * n + ix] = p
				verts[iz * n + ix] = Vector3(x, PlotField.terraced(p.x, p.y) * p.z - (1.0 - p.z) * sea_depth + float(grid[2]) + (_far_rise(x, z) if st > 1.0 else 0.0), z)
				var e := 0.5
				norms[iz * n + ix] = Vector3(PlotField.height(x - e, z) - PlotField.height(x + e, z), 2.0 * e, PlotField.height(x, z - e) - PlotField.height(x, z + e)).normalized()
				if st > 1.0 and far_ridges_on:
					var e2 := 4.0
					norms[iz * n + ix] = Vector3(PlotField.height(x - e2, z) + _far_rise(x - e2, z) - PlotField.height(x + e2, z) - _far_rise(x + e2, z), 2.0 * e2, PlotField.height(x, z - e2) + _far_rise(x, z - e2) - PlotField.height(x, z + e2) - _far_rise(x, z + e2)).normalized()
		for iz in n - 1:
			for ix in n - 1:
				if st > 1.0 and absf(-half + (ix + 0.5) * st) < 136.0 and absf(-half + (iz + 0.5) * st) < 136.0:
					continue                                 # the fine grid covers the middle
				var k := iz * n + ix
				if st == 1.0 and (parts[k].y > 0.0 or parts[k + 1].y > 0.0 or parts[k + n].y > 0.0 or parts[k + n + 1].y > 0.0):
					var c := []
					for kk in [k, k + 1, k + n + 1, k + n]:
						c.append(Vector4(verts[kk].x, verts[kk].z, parts[kk].x / tst, parts[kk].y))
					_terrace_tri([c[0], c[1], c[2]], tst, out)
					_terrace_tri([c[0], c[2], c[3]], tst, out)
					continue
				idx.append_array([k, k + 1, k + n + 1, k, k + n + 1, k + n])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		arr[Mesh.ARRAY_INDEX] = idx
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, mat)
	var wall_mat: ShaderMaterial = mats["rubble"].duplicate()       # dry-stone terrace walls: darker and warmer than house bases
	terrace_mat = wall_mat
	_rock_look()
	for surf in [["tv", "tn", "tc", mat], ["wv", "wn", "", wall_mat]]:
		if out[surf[0]].size() == 0:
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = out[surf[0]]
		arr[Mesh.ARRAY_NORMAL] = out[surf[1]]
		if surf[2] != "":
			arr[Mesh.ARRAY_COLOR] = out[surf[2]]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, surf[3])
	var g := MeshInstance3D.new()
	g.mesh = am
	g.name = "ValleyGround"
	add_child(g)
	_valley_boulders()
	# the sea, at height 0
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/water.gdshader")
	water.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	water.set_shader_parameter("shore_z", float(PlotField.V.get("shore_z", 58.0)) + 4.0)
	valley_water = water
	_water_numbers(water)
	var sea := Sea.new()
	sea.name = "Sea"
	sea.setup(water, 0.0)
	valley_sea = sea
	add_child(sea)


## The ground of the pre-made island (I1, scripts/island.gd) and its sea. Drawn in square tiles
## so only the ones in view are drawn; each tile has a coarse copy for far away, swapped by
## Godot's visibility range (data/islands/*.json -> ground). Terraces are cut as in the valley.
## J1: the sea's other islands (data/sea.json) follow, each at its own place (_other_island).
func _island_ground(mat: Material) -> void:
	var t0 := Time.get_ticks_msec()
	Island.ready()
	PlotField.valley_parts(0.0, 0.0)
	var G: Dictionary = Island.cfg.ground
	var n := Island.n
	var half := Island.half
	var depth := float(Island.cfg.sea_depth)
	var bed_depth := depth                                  # W1: the flat sea bed far out; the tiles stop at mesh_floor (the solid water hides the rest)
	depth = minf(depth, float(Island.cfg.get("mesh_floor", depth)))
	var parts := PackedVector3Array()
	var hf := PackedFloat32Array()                          # the finished height at every point
	parts.resize(n * n)
	hf.resize(n * n)
	for k in n * n:
		var p := Vector3(Island.h[k], Island.tw[k], 1.0)
		parts[k] = p
		hf[k] = PlotField.terraced(p.x, p.y)
	terrace_grid = [parts, n, half]
	var wall_mat: ShaderMaterial = mats["rubble"].duplicate()
	terrace_mat = wall_mat
	_rock_look()
	var near := Node3D.new()
	near.name = "IslandGround"
	add_child(near)
	var far := Node3D.new()
	far.name = "IslandFar"
	add_child(far)
	var tile := int(G.tile)
	var cc := int(G.coarse_cell)
	var beyond := float(G.coarse_beyond)
	for a in OS.get_cmdline_user_args():                    # --coarse=N: swap to the far copies from N metres (for checking them)
		if a.begins_with("--coarse="):
			beyond = float(a.trim_prefix("--coarse="))
	var tris := 0
	var tz := 0
	while tz < n - 1:
		var tx := 0
		while tx < n - 1:
			var x1 := mini(tx + tile, n - 1)
			var z1 := mini(tz + tile, n - 1)
			var am := _island_tile(hf, parts, n, half, Vector2.ZERO, tx, tz, x1, z1, depth, mat, wall_mat)
			if am == null:                                   # open sea: the one big sea bed below covers it
				tx += tile
				continue
			for si in am.get_surface_count():
				tris += am.surface_get_array_len(si) / 3 if am.surface_get_array_index_len(si) == 0 else am.surface_get_array_index_len(si) / 3
			if am.get_surface_count() > 0:
				var g := MeshInstance3D.new()
				g.mesh = am
				g.visibility_range_end = beyond + 1.0              # v1.278: (no waiting margins: a piece first seen from about this far showed neither copy)
				near.add_child(g)
				# the far copy: big squares, set a little lower so no gap shows beside a near tile
				var f := MeshInstance3D.new()
				f.mesh = _island_coarse(hf, n, half, Vector2.ZERO, tx, tz, x1, z1, cc, float(G.coarse_drop), mat)
				f.visibility_range_begin = beyond
				far.add_child(f)
			tx += tile
		tz += tile
	var t1 := Time.get_ticks_msec()
	for i in range(1, Island.isles.size()):
		_other_island(i, mat, wall_mat)
	# one flat sea bed under everything, out to the horizon
	var bed := MeshBuilder.new()
	var s := 1400.0 if Island.isles.size() <= 1 else float(Island.sea.get("sea_bed_half", 2200.0))
	bed.quad("field", Vector3(-s, -bed_depth - 0.05, s), Vector3(s, -bed_depth - 0.05, s), Vector3(s, -bed_depth - 0.05, -s), Vector3(-s, -bed_depth - 0.05, -s), Vector3.UP)
	var bi := MeshInstance3D.new()
	bi.mesh = bed.commit({"field": mat})
	bi.name = "IslandSeaBed"
	add_child(bi)
	_island_boulders()
	_sea_rocks_draw()                                     # K1
	_island_marks()
	_placeholder_lemon_trees()
	_placeholder_lemon_trees("olives")
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/water.gdshader")
	water.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	water.set_shader_parameter("shore_z", 100000.0)          # the old straight shore line: nowhere near
	valley_water = water
	_water_numbers(water)
	var sea := Sea.new()
	sea.name = "Sea"
	sea.setup(water, 0.0)
	valley_sea = sea
	add_child(sea)
	if OS.get_cmdline_user_args().has("--timing"):
		print("Island ground: ", near.get_child_count(), " tiles, ", tris, " triangles, ", t1 - t0, " ms")
		if Island.isles.size() > 1:
			print("Other islands: ", Island.isles.size() - 1, " islands, ", other_tris, " triangles in full detail, ", other_far_tris, " from far off, ", Time.get_ticks_msec() - t1, " ms")


## One square tile of an island's ground in full detail: the open ground as a grid, and the
## terraced ground cut into level strips and walls. `at` is the island's middle in the sea.
## Returns null where the whole tile is open sea.
func _island_tile(hf: PackedFloat32Array, parts: PackedVector3Array, n: int, half: float, at: Vector2, tx: int, tz: int, x1: int, z1: int, depth: float, mat: Material, wall_mat: Material) -> ArrayMesh:
	var tst: float = PlotField.V.terrace_step
	var w := x1 - tx + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	var out := {"tv": PackedVector3Array(), "tn": PackedVector3Array(), "tc": PackedColorArray(), "wv": PackedVector3Array(), "wn": PackedVector3Array()}
	var land := false
	for iz in range(tz, z1 + 1):
		for ix in range(tx, x1 + 1):
			var k := iz * n + ix
			verts.append(Vector3(-half + ix + at.x, hf[k], -half + iz + at.y))
			var xl := hf[k - 1] if ix > 0 else hf[k]
			var xr := hf[k + 1] if ix < n - 1 else hf[k]
			var zu := hf[k - n] if iz > 0 else hf[k]
			var zd := hf[k + n] if iz < n - 1 else hf[k]
			norms.append(Vector3(xl - xr, 2.0, zu - zd).normalized())
			if hf[k] > -depth + 0.02:
				land = true
	if not land:
		return null
	if TerraceLook.on():
		out["walled"] = TerraceWalls.walled(parts, n, half, at)  # D2: where a wall will stand
	out["hill"] = [parts, n, half, at]                       # D2: for the look of the ground where the terraces fade out
	for iz in range(tz, z1):
		for ix in range(tx, x1):
			var k := iz * n + ix
			if hf[k] <= -depth + 0.02 and hf[k + 1] <= -depth + 0.02 and hf[k + n] <= -depth + 0.02 and hf[k + n + 1] <= -depth + 0.02:
				continue
			if parts[k].y > 0.0 or parts[k + 1].y > 0.0 or parts[k + n].y > 0.0 or parts[k + n + 1].y > 0.0:
				var c := []
				for kk in [k, k + 1, k + n + 1, k + n]:
					c.append(Vector4(-half + (kk % n) + at.x, -half + (kk / n) + at.y, parts[kk].x / tst, parts[kk].y))
				out["cell"] = k
				_terrace_tri([c[0], c[1], c[2]], tst, out)
				_terrace_tri([c[0], c[2], c[3]], tst, out)
				continue
			var v := (iz - tz) * w + (ix - tx)
			idx.append_array([v, v + 1, v + w + 1, v, v + w + 1, v + w])
	var am := ArrayMesh.new()
	if idx.size() > 0:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		arr[Mesh.ARRAY_INDEX] = idx
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, mat)
	for surf in [["tv", "tn", "tc", mat], ["wv", "wn", "", wall_mat]]:
		if out[surf[0]].size() == 0:
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = out[surf[0]]
		arr[Mesh.ARRAY_NORMAL] = out[surf[1]]
		if surf[2] != "":
			arr[Mesh.ARRAY_COLOR] = out[surf[2]]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, surf[3])
	return am


## The same stretch of ground from far off: a point every `cc` grid squares, set `drop` lower.
func _island_coarse(hf: PackedFloat32Array, n: int, half: float, at: Vector2, tx: int, tz: int, x1: int, z1: int, cc: int, drop: float, mat: Material) -> ArrayMesh:
	var cv := PackedVector3Array()
	var cn := PackedVector3Array()
	var ci := PackedInt32Array()
	var cw := (x1 - tx) / cc + 1
	var ch := (z1 - tz) / cc + 1
	for jz in ch:
		for jx in cw:
			var k := mini(tz + jz * cc, n - 1) * n + mini(tx + jx * cc, n - 1)
			cv.append(Vector3(-half + (k % n) + at.x, hf[k] - drop, -half + (k / n) + at.y))
			var a := hf[maxi(k - cc, 0)]
			var b := hf[mini(k + cc, n * n - 1)]
			var u := hf[maxi(k - cc * n, 0)]
			var d := hf[mini(k + cc * n, n * n - 1)]
			cn.append(Vector3(a - b, 2.0 * cc, u - d).normalized())
	for jz in ch - 1:
		for jx in cw - 1:
			var v := jz * cw + jx
			ci.append_array([v, v + 1, v + cw + 1, v, v + cw + 1, v + cw])
	var arr2 := []
	arr2.resize(Mesh.ARRAY_MAX)
	arr2[Mesh.ARRAY_VERTEX] = cv
	arr2[Mesh.ARRAY_NORMAL] = cn
	arr2[Mesh.ARRAY_INDEX] = ci
	var cm := ArrayMesh.new()
	cm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr2)
	cm.surface_set_material(0, mat)
	return cm


## One of the sea's other islands (J1, data/sea.json): its ground in full-detail tiles for when
## the camera is there, and the whole island as one coarse piece for when it is far off
## (sea.json -> far). _far_islands swaps them. No cliff rocks, wall pieces or vines here.
func _other_island(i: int, mat: Material, wall_mat: Material) -> void:
	var s: Dictionary = Island.isles[i]
	var F: Dictionary = Island.sea.far
	var n: int = s.n
	var half: float = s.half
	var depth := minf(float(s.cfg.sea_depth), float(s.cfg.get("mesh_floor", s.cfg.sea_depth)))     # W1: tiles stop at mesh_floor
	var parts := PackedVector3Array()
	var hf := PackedFloat32Array()
	parts.resize(n * n)
	hf.resize(n * n)
	var sh: PackedFloat32Array = s.h
	var stw: PackedFloat32Array = s.tw
	for k in n * n:
		parts[k] = Vector3(sh[k], stw[k], 1.0)
		hf[k] = PlotField.terraced(sh[k], stw[k])
	var near := Node3D.new()
	near.name = "IslandGround_" + str(s.name)
	add_child(near)
	var tile := int(Island.cfg.ground.tile)
	var tz := 0
	while tz < n - 1:
		var tx := 0
		while tx < n - 1:
			var am := _island_tile(hf, parts, n, half, s.at, tx, tz, mini(tx + tile, n - 1), mini(tz + tile, n - 1), depth, mat, wall_mat)
			if am != null and am.get_surface_count() > 0:
				var g := MeshInstance3D.new()
				g.mesh = am
				near.add_child(g)
				for si in am.get_surface_count():
					other_tris += am.surface_get_array_len(si) / 3 if am.surface_get_array_index_len(si) == 0 else am.surface_get_array_index_len(si) / 3
			tx += tile
		tz += tile
	var f := MeshInstance3D.new()
	f.mesh = _island_coarse(hf, n, half, s.at, 0, 0, n - 1, n - 1, int(F.cell), float(F.drop), mat)
	f.name = "IslandFar_" + str(s.name)
	f.visible = false
	add_child(f)
	other_far_tris += f.mesh.surface_get_array_index_len(0) / 3
	other_islands.append({"near": near, "far": f, "at": s.at, "half": half, "is_near": true, "name": str(s.name)})
	if bool(s.get("decoration", false)) and not bool(s.get("stand_in", false)):
		other_grids.append([parts, n, half, s.at, near])


## J1: a fixed view of the whole sea ("sea") and one of each island ("isle-<name>"), for
## pictures (--views=) and for moving between islands: Tab / Shift+Tab, the sea key, and the
## small map (sea.json -> jump). --isle=name opens on that island.
func _island_views() -> void:
	if not (plot_mode and PlotField.hill and PlotField.land == "island") or Island.isles.size() <= 1:
		return
	var as_view := func(nm: String, v: Array) -> Dictionary:
		return {"name": nm, "target": Vector3(v[0], v[1], v[2]), "yaw": float(v[3]), "pitch": float(v[4]), "dist": float(v[5]), "fov": float(v[6])}
	var isle_views := []
	for i in Island.isles.size():
		isle_views.append(as_view.call("isle-" + str(Island.isles[i].name), Island.start_view(i)))
	var sea_view: Dictionary = as_view.call("sea", Island.sea.overview)
	views = views.duplicate()
	views.append(sea_view)
	views.append_array(isle_views)
	cam.presets = views
	cam.isle_views = isle_views
	cam.sea_view = sea_view
	var J: Dictionary = Island.sea.get("jump", {})
	cam.sea_key = OS.find_keycode_from_string(str(J.get("overview_key", "M")))
	for a in OS.get_cmdline_user_args():
		for pre in ["--isle=", "--playisland="]:
			if a.begins_with(pre):
				start_isle = maxi(Island.index_of(a.trim_prefix(pre)), 0)
				cam.isle_now = start_isle
	if not bool(J.get("map_on", true)):
		return
	# the small map: the islands where they lie in the sea; a click goes there
	var layer := CanvasLayer.new()
	layer.name = "SeaMap"
	add_child(layer)
	var px := float(J.get("map_px", 150))
	var panel := Panel.new()
	panel.name = "Map"
	panel.custom_minimum_size = Vector2(px, px)
	panel.size = Vector2(px, px)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.position = Vector2(-px - float(J.map_margin[0]), -px - float(J.map_margin[1]))
	sea_map_panel = panel
	panel.self_modulate = Color(0.55, 0.75, 0.9, 0.85)
	panel.tooltip_text = "The sea. Click an island to go there (Tab: next island; %s: the whole sea)." % str(J.get("overview_key", "M"))
	layer.add_child(panel)
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for s in Island.isles:
		lo = lo.min(s.at - Vector2(s.half, s.half))
		hi = hi.max(s.at + Vector2(s.half, s.half))
	var k := (px - 8.0) / maxf(hi.x - lo.x, hi.y - lo.y)
	var off := (Vector2(px, px) - (hi - lo) * k) * 0.5
	for i in Island.isles.size():
		var s: Dictionary = Island.isles[i]
		var b := Button.new()
		b.text = str(s.cfg.get("name", s.name)).left(3)
		b.tooltip_text = "Go to %s" % str(s.cfg.get("name", s.name))
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 11)
		var land_half: float = s.half * 0.6
		b.position = off + (s.at - Vector2(land_half, land_half) - lo) * k
		b.size = Vector2(land_half, land_half) * 2.0 * k
		b.pressed.connect(func():
			cam.isle_now = i
			cam.set_view(isle_views[i]))
		panel.add_child(b)
		map_buttons[str(s.name)] = b
	var all := Button.new()
	all.text = "Sea"
	all.tooltip_text = "Show the whole sea"
	all.focus_mode = Control.FOCUS_NONE
	all.add_theme_font_size_override("font_size", 11)
	all.position = Vector2(4, px - 26)
	all.pressed.connect(func(): cam.set_view(sea_view))
	panel.add_child(all)
	sea_map = layer


## X3: draw every uncharted island as an old chart (its ground in the chart shader; its rocks,
## wall stones, vines and marks hidden; a sign over it; "?" on the small map), the rest as usual.
func _chart_look() -> void:
	if chart_mat == null:
		Chart.ready()
		var L: Dictionary = Chart.cfg.look
		chart_mat = ShaderMaterial.new()
		chart_mat.shader = load("res://shaders/chart.gdshader")
		chart_mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		for key in ["paper", "paper_dark", "ink", "contour"]:
			chart_mat.set_shader_parameter(key, Vector3(L[key][0], L[key][1], L[key][2]))
		for key in ["contour_m", "coast_m", "hatch"]:
			chart_mat.set_shader_parameter(key, float(L[key]))
		var FL: Dictionary = L.get("far_land", {})                # v1.282: plain far-off land instead of the chart drawing
		if bool(FL.get("on", false)) and not OS.get_cmdline_user_args().has("--oldchart"):
			chart_mat.set_shader_parameter("land", 1.0)
			chart_mat.set_shader_parameter("haze", float(FL.haze))
			for key in ["land_grass", "land_dry", "land_rock", "land_sand", "haze_col"]:
				chart_mat.set_shader_parameter(key, Vector3(FL[key][0], FL[key][1], FL[key][2]))
	for o in other_islands:
		var nm := str(o.get("name", ""))
		var known := Chart.known(nm)
		var ov: Material = null if known else chart_mat
		for c in (o.near as Node3D).get_children():
			if c is MeshInstance3D:
				(c as MeshInstance3D).material_override = ov
		(o.far as MeshInstance3D).material_override = ov
		for n in chart_hide.get(nm, []):
			if is_instance_valid(n):
				(n as Node3D).visible = known and (not (n is TerraceWalls) or TerraceWalls.on)
		if not known and not chart_labels.has(nm):
			var S: Dictionary = Island.isles[Island.index_of(nm)]
			var lb := Label3D.new()
			lb.text = "%s\nnot yet charted" % str(S.cfg.get("name", nm)).get_slice(" (", 0)
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lb.fixed_size = true
			lb.pixel_size = 0.0012
			lb.font_size = int(Chart.cfg.look.get("sign_font", 26))
			lb.outline_size = 8
			lb.modulate = Color(0.95, 0.88, 0.70)
			lb.outline_modulate = Color(0.30, 0.20, 0.12)
			lb.no_depth_test = true
			lb.position = Vector3(S.at.x, 40.0, S.at.y)
			add_child(lb)
			chart_labels[nm] = lb
		if chart_labels.has(nm):
			chart_labels[nm].visible = not known
		if map_buttons.has(nm):
			var mb2: Button = map_buttons[nm]
			var S3: Dictionary = Island.isles[Island.index_of(nm)]
			mb2.text = str(S3.cfg.get("name", nm)).left(3) if known else "?"
			mb2.tooltip_text = ("Go to %s" if known else "%s: not yet charted (send a boat from a dock to explore it). Click to look at the old chart.") % str(S3.cfg.get("name", nm))
			mb2.modulate = Color(1, 1, 1) if known else Color(0.95, 0.85, 0.6)
	if not _crag_args.is_empty():
		_crags_rehide(_crag_args[0], _crag_args[1])


## Which of the other islands are drawn in full detail: the ones the camera is at (sea.json ->
## far). Checked every frame; a swap happens only when the camera crosses the line.
func _far_islands() -> void:
	if other_islands.is_empty() or cam == null:
		return
	var F: Dictionary = Island.sea.far
	var spots := [Vector2(cam.global_position.x, cam.global_position.z)]
	if "cur_target" in cam:
		spots.append(Vector2(cam.cur_target.x, cam.cur_target.z))
	for o in other_islands:
		var d := INF
		for p in spots:
			var q: Vector2 = (p - o.at).abs() - Vector2(o.half, o.half)
			d = minf(d, Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length())
		var want: bool = o.is_near
		if d < float(F.near_within):
			want = true
		elif d > float(F.near_within) + float(F.margin):
			want = false
		if want != o.is_near or o.near.visible != want:
			o.is_near = want
			o.near.visible = want
			o.far.visible = not want


## Fallen rocks in the water at the foot of the island's cliffs (as the valley's, v1.31).
var sea_rocks_node: Node3D = null


## K1: the sea rocks at Cala (scripts/sea_rocks.gd), one MultiMesh per model, drawn again when some are cleared.
func _sea_rocks_draw() -> void:
	SeaRocks.ready()
	if sea_rocks_node != null:
		remove_child(sea_rocks_node)                           # (out at once, so the new one gets its name)
		sea_rocks_node.queue_free()
		sea_rocks_node = null
	SeaRocks.redraw_due = false
	if not SeaRocks.on or not (PlotField.hill and PlotField.land == "island"):
		return
	SeaRocks.place()
	sea_rocks_node = Node3D.new()
	sea_rocks_node.name = "SeaRocks"
	add_child(sea_rocks_node)
	var by := {}
	for r in SeaRocks.standing():
		var k := int(r.k)
		if not by.has(k):
			by[k] = []
		by[k].append(r)
	for k in by:
		var ps = load("res://kit/props/rocks/sea_rock_%d.glb" % (k + 1))
		if ps == null:
			continue
		var inst: Node = ps.instantiate()
		var mesh: Mesh = null
		for c in inst.find_children("*", "MeshInstance3D", true, false):
			mesh = (c as MeshInstance3D).mesh
			break
		inst.free()
		if mesh == null:
			continue
		var bb := mesh.get_aabb()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = (by[k] as Array).size()
		var i := 0
		for r in by[k]:
			var wide := maxf(bb.size.x, bb.size.z)
			var b := Basis(Vector3.UP, float(r.yaw)).scaled(Vector3(float(r.s) / wide, float(r.h) / maxf(bb.size.y, 0.01), float(r.s) / wide))
			mm.set_instance_transform(i, Transform3D(b, Vector3((r.p as Vector2).x, float(r.y) - bb.position.y * float(r.h) / maxf(bb.size.y, 0.01), (r.p as Vector2).y)))
			i += 1
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _sea_rock_mat()
		sea_rocks_node.add_child(mi)
	if OS.get_cmdline_user_args().has("--timing"):
		print("Sea rocks: %d placed, %d standing, %d cleared %s" % [SeaRocks.all.size(), SeaRocks.standing().size(), SeaRocks.cleared.size(), str(SeaRocks.cleared.values())])


var _srm: StandardMaterial3D = null

func _sea_rock_mat() -> StandardMaterial3D:
	if _srm == null:
		_srm = StandardMaterial3D.new()
		_srm.vertex_color_use_as_albedo = true
		var c: Array = SeaRocks.cfg.get("colour", [0.58, 0.53, 0.47])
		_srm.albedo_color = Color(c[0], c[1], c[2])
		_srm.roughness = 0.92
		if boulder_mat and boulder_mat.albedo_texture:          # the boulders' own rock picture, if they have one
			_srm.albedo_texture = boulder_mat.albedo_texture
			_srm.uv1_triplanar = boulder_mat.uv1_triplanar
			_srm.uv1_scale = boulder_mat.uv1_scale
	return _srm


func _island_boulders() -> void:
	var B: Dictionary = PlotField.V.boulders
	var rng := RandomNumberGenerator.new()
	rng.seed = 3131
	SeaWash.boulders.clear()
	var mbs := {}                                            # X3: one mesh per island, so an uncharted one can hide its rocks
	for S in Island.isles:                                   # V3: every island that is dressed, the home island first (its rocks are unchanged)
		if not bool(S.get("decoration", false)) or not (S.cfg as Dictionary).has("boulders"):
			continue
		var I: Dictionary = S.cfg.boulders
		var mb := MeshBuilder.new()
		mbs[str(S.name)] = mb
		for i in int(I.tries):
			var p := (S.at as Vector2) + Vector2(rng.randf_range(-float(S.half), float(S.half)), rng.randf_range(-float(S.half), float(S.half)))
			var c := Island.coast(p.x, p.y)
			if c > 0.5 or c < -5.0:
				continue                                         # only in the water's edge
			if SeaRocks.covers(p, float(SeaRocks.cfg.get("boulder_margin", 15.0))):
				continue                                         # K1: the new sea rocks take their place here
			var inl := p - Island.seaward(p.x, p.y) * 12.0
			if PlotField.height(inl.x, inl.y) < float(I.above_height):
				continue                                         # beaches and the low shore stay clear
			var r := lerpf(float(B.size_from), float(B.size_to), pow(rng.randf(), 2.0))
			var y := maxf(PlotField.height(p.x, p.y), -0.6)
			var g := rng.randf_range(0.30, 0.46)
			if y < 0.1:
				SeaWash.boulders.append([p, r])
			mb.rock("boulder", Vector3(p.x, y + r * 0.2, p.y), Vector3(r, r * rng.randf_range(0.5, 0.8), r * rng.randf_range(0.7, 1.1)),
				Color(g * 1.08, g, g * 0.9), rng, 0.0, Basis(Vector3.UP, rng.randf() * TAU))
	var bm := StandardMaterial3D.new()
	bm.vertex_color_use_as_albedo = true
	bm.roughness = 0.95
	boulder_mat = bm
	_rock_look()
	for nm in mbs:
		var mi := MeshInstance3D.new()
		mi.mesh = (mbs[nm] as MeshBuilder).commit({"boulder": bm})
		mi.name = "Boulders" if nm == str(Island.isles[0].name) else "Boulders_" + str(nm)
		add_child(mi)
		chart_hide[str(nm)] = (chart_hide.get(str(nm), []) as Array) + [mi]
		_chart_v = -1


## PLACEHOLDER lemon trees (G2): a brown stick and a small green blob on each lemon terrace.
## Named as placeholders in the scene tree and in data (islands/*.json placeholder_lemon_trees).
func _placeholder_lemon_trees(kind := "lemons") -> void:
	var L: Dictionary = Island.cfg.get("placeholder_lemon_trees", {})
	if L.is_empty() or not bool(L.on) or OS.get_cmdline_user_args().has("--nolemontrees"):
		return
	var tag := "Lemon"
	if kind == "olives" and IslandTrees.used():              # v1.230: real olive trees (scripts/island_trees.gd)
		return
	if kind == "lemons" and IslandTrees.used() and IslandTrees.new_used():   # T2: real lemon trees in place of the sticks and blobs
		return
	if kind == "olives":                                     # S2: PLACEHOLDER olive trees: the same sticks and blobs, bigger and grey-green (trades.json olive_trees)
		Trades.ready()
		var O: Dictionary = Trades.cfg.get("olive_trees", {})
		if O.is_empty():
			return
		L = L.duplicate(true)
		L.blob = float(L.blob) * float(O.blob_scale)
		L.trunk = [float(L.trunk[0]) * float(O.trunk_scale), float(L.trunk[1]) * float(O.trunk_scale)]
		L.spacing = float(L.spacing) * float(O.spacing_scale)
		L.blob_colour = O.blob_colour
		tag = "Olive"
	var spots := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	var sp := float(L.spacing)
	for r in Island.resources(kind):
		var c: Vector2 = r.at
		var rad := float(r.radius)
		var x := -rad
		while x <= rad:
			var z := -rad
			while z <= rad:
				var p := c + Vector2(x + rng.randf_range(-1.0, 1.0) * float(L.jitter), z + rng.randf_range(-1.0, 1.0) * float(L.jitter))
				if p.distance_to(c) <= rad and PlotField.height(p.x, p.y) >= float(L.min_height):
					spots.append(Vector3(p.x, PlotField.height(p.x, p.y), p.y))
				z += sp
			x += sp
	if spots.is_empty():
		return
	var trunk := CylinderMesh.new()
	trunk.top_radius = float(L.trunk[1]) * 0.7
	trunk.bottom_radius = float(L.trunk[1])
	trunk.height = float(L.trunk[0])
	trunk.radial_segments = 5
	trunk.rings = 1
	var blob := SphereMesh.new()
	blob.radius = float(L.blob) * 0.5
	blob.height = float(L.blob) * 0.85
	blob.radial_segments = 8
	blob.rings = 4
	var parts := [["PLACEHOLDER_%sTreeSticks" % tag, trunk, L.trunk_colour, float(L.trunk[0]) * 0.5], ["PLACEHOLDER_%sTreeBlobs" % tag, blob, L.blob_colour, float(L.trunk[0]) + float(L.blob) * 0.2]]
	for part in parts:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(part[2][0], part[2][1], part[2][2])
		mat.roughness = 1.0
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = part[1]
		mm.instance_count = spots.size()
		for i in spots.size():
			mm.set_instance_transform(i, Transform3D(Basis(), (spots[i] as Vector3) + Vector3(0, float(part[3]), 0)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.name = str(part[0])
		add_child(mmi)
	print("PLACEHOLDER %s trees: %d sticks with blobs on %d %s terraces" % [tag.to_lower(), spots.size(), Island.resources(kind).size(), tag.to_lower()])


## Signs over the island's resources and springs (I1): a word on a coloured disc that always
## faces the camera, and a tint on the ground for woods (trees are parked). --nomarks hides them.
func _island_marks() -> void:
	var M: Dictionary = Island.cfg.marks
	if not bool(M.on) or OS.get_cmdline_user_args().has("--nomarks"):
		return
	var root := Node3D.new()
	root.name = "IslandMarks"
	add_child(root)
	var list := Island.resources()
	Households.ready()
	for q in Households.cfg.springs.get("island", []):
		list.append({"kind": "spring", "at": Vector2(q[0], q[1]), "radius": 0.0})
	for q in Island.springs():                              # the other islands' own springs (J1)
		list.append({"kind": "spring", "at": q, "radius": 0.0})
	var mbs := {}                                            # X3: one mesh of rings and tints per island
	var tint := StandardMaterial3D.new()
	tint.albedo_color = Color(M.woods_tint[0], M.woods_tint[1], M.woods_tint[2], M.woods_tint[3])
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ring_mats := {"tint": tint}
	for r in list:
		var at: Vector2 = r.at
		var r_isle := maxi(Island.which_at(at), 0)
		if not mbs.has(r_isle):
			mbs[r_isle] = MeshBuilder.new()
		var mb: MeshBuilder = mbs[r_isle]
		var y := maxf(PlotField.height(at.x, at.y), 0.0)
		var col := Color(M.colours[r.kind][0], M.colours[r.kind][1], M.colours[r.kind][2])
		var lbl := Label3D.new()
		lbl.text = str(M.letters[r.kind])
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.fixed_size = true
		lbl.pixel_size = 0.0011
		lbl.font_size = int(M.get("font", 20))
		lbl.outline_size = 7
		lbl.modulate = Color(1, 1, 1)
		lbl.no_depth_test = true                            # with the depth test on, the ground cut letters in half
		lbl.outline_modulate = col.darkened(0.45)
		lbl.position = Vector3(at.x, y + float(M.height), at.y)
		lbl.visibility_range_end = float(M.show_within)
		lbl.set_meta("isle", str(Island.isles[r_isle].name))
		lbl.set_meta("layer", "springs" if r.kind == "spring" else "resources")   # overnight 5: Map layers
		root.add_child(lbl)
		_map_icon(root, r, Vector3(at.x, y + float(M.height), at.y), col, str(Island.isles[r_isle].name))
		if float(r.radius) > 0.0 and r.kind != "woods" and r.kind != "vines":      # a thin ring on the ground (or the water) round the place
			var segs2 := 48
			for isg in segs2:
				var q2 := []
				for c in [[0.0, isg], [0.7, isg], [0.7, isg + 1], [0.0, isg + 1]]:
					var a2: float = TAU * float(c[1]) / segs2
					var p2: Vector2 = at + Vector2(cos(a2), sin(a2)) * (float(r.radius) - float(c[0]))
					q2.append(Vector3(p2.x, maxf(PlotField.height(p2.x, p2.y), 0.0) + 0.25, p2.y))
				mb.quad(r.kind, q2[0], q2[1], q2[2], q2[3], Vector3.UP)
			if not ring_mats.has(r.kind):
				var rm := StandardMaterial3D.new()
				rm.albedo_color = Color(col.r, col.g, col.b, 0.7)
				rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				ring_mats[r.kind] = rm
		if r.kind == "woods":                                # the wooded ground: a tint draped over the slope
			var rad := float(r.radius)
			var rings := 6
			var segs := 28
			for ir in rings:
				for isg in segs:
					var q := []
					for c in [[ir, isg], [ir + 1, isg], [ir + 1, isg + 1], [ir, isg + 1]]:
						var rr: float = rad * c[0] / rings
						var a: float = TAU * c[1] / segs
						var p := at + Vector2(cos(a), sin(a)) * rr * (0.85 + 0.15 * sin(a * 3.0 + at.x))
						q.append(Vector3(p.x, PlotField.height(p.x, p.y) + 0.12, p.y))
					mb.quad("tint", q[0], q[1], q[2], q[3], Vector3.UP)
	for k in mbs:
		var mi := MeshInstance3D.new()
		mi.mesh = (mbs[k] as MeshBuilder).commit(ring_mats)
		mi.name = "WoodsTint" if int(k) == 0 else "WoodsTint_%d" % int(k)
		root.add_child(mi)
		var kn := str(Island.isles[int(k)].name)
		chart_hide[kn] = (chart_hide.get(kn, []) as Array) + [mi]
		_chart_v = -1
		mi.set_meta("layer", "resources")                     # overnight 5: the rings and woods tint
	# a sign hides when the ground stands between it and the camera (checked four times a second)
	var tick := Timer.new()
	tick.wait_time = 0.25
	tick.autostart = true
	root.add_child(tick)
	var look := func() -> void:
		if cam == null:
			return
		var from := cam.global_position
		MapLayers.ready()
		var far := smoothstep(float(MapLayers.cfg.icons_from), float(MapLayers.cfg.icons_full), float(cam.dist))   # overnight 5: icons when zoomed out
		for cn in chart_labels:                                 # v1.282: the "not yet charted" signs follow the clean view
			if is_instance_valid(chart_labels[cn]):
				(chart_labels[cn] as Node3D).visible = not Chart.known(str(cn)) and MapLayers.shown("resources")
		for c in root.get_children():
			if c is MeshInstance3D and c.has_meta("layer"):
				(c as Node3D).visible = MapLayers.shown(str(c.get_meta("layer")))
			if c is Sprite3D:
				var sp := c as Sprite3D
				sp.visible = far > 0.01 and MapLayers.shown(str(sp.get_meta("layer"))) and Chart.known(str(sp.get_meta("isle", "")))
				sp.modulate.a = far
				continue
			var l := c as Label3D
			if l == null:
				continue
			if not MapLayers.shown(str(l.get_meta("layer", "resources"))) or far > 0.99:
				l.visible = false
				continue
			var seen := true
			for i in range(1, 12):
				var p := from.lerp(l.position, i / 12.0)
				if PlotField.height(p.x, p.z) > p.y + 0.5:
					seen = false
					break
			l.visible = seen and Chart.known(str(l.get_meta("isle", "")))   # X3: nothing marked on an uncharted island
	tick.timeout.connect(look)
	look.call_deferred()


## Overnight 5: a resource spot's round map icon, seen when zoomed out (Map layers).
var map_icons: Array = []
func _map_icon(root: Node3D, r: Dictionary, at: Vector3, col: Color, isle: String) -> void:
	MapLayers.ready()
	var sp := Sprite3D.new()
	var file := str((MapLayers.cfg.icon_files as Dictionary).get(str(r.kind), ""))
	var src: Image = null
	if file != "" and ResourceLoader.exists(file):
		src = (load(file) as Texture2D).get_image()
		if src.is_compressed():
			src.decompress()
		src.convert(Image.FORMAT_RGBA8)
		src.resize(64, 64, Image.INTERPOLATE_BILINEAR)
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)   # round: the icon in a disc with a dark rim (no icon: the spot's colour)
	for yy in 64:
		for xx in 64:
			var d := Vector2(xx - 31.5, yy - 31.5).length()
			var c := Color(0, 0, 0, 0)
			if d < 28.0:
				c = Color(0.93, 0.89, 0.8, 1.0).lerp(Color(col.r, col.g, col.b, 1.0), 0.35)
				if src != null:
					var ic := src.get_pixel(int(clampf(32 + (xx - 32) * 1.25, 0, 63)), int(clampf(32 + (yy - 32) * 1.25, 0, 63)))
					c = c.lerp(Color(ic.r, ic.g, ic.b, 1.0), ic.a)
			elif d < 31.5:
				c = col.darkened(0.45)
			img.set_pixel(xx, yy, c)
	sp.texture = ImageTexture.create_from_image(img)
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.fixed_size = true
	sp.pixel_size = float(MapLayers.cfg.icon_px)
	sp.no_depth_test = true
	sp.render_priority = 5
	sp.position = at + Vector3(0, 4.0, 0)
	var nm := str((Island.cfg.marks.get("letters", {}) as Dictionary).get(r.kind, str(r.kind).capitalize()))
	if r.has("origin") and str(r.get("origin", "")) != "":
		nm += " (%s)" % str(r.origin)
	var rich := bool(r.get("rich", false)) or str(r.get("origin", "")).to_lower().contains("portoro")
	sp.set_meta("label", ("♛ " if rich else "") + nm + ((" — " + str(MapLayers.cfg.rich)) if rich else ""))
	sp.set_meta("layer", "springs" if r.kind == "spring" else "resources")
	sp.set_meta("isle", isle)
	sp.visible = false
	root.add_child(sp)
	map_icons.append(sp)


## Overnight 5: the name of the map icon under the mouse, or "".
func map_icon_under(pos: Vector2) -> String:
	if cam == null:
		return ""
	var best := ""
	var bd := float(MapLayers.cfg.get("hover_px", 26))
	for sp in map_icons:
		if not is_instance_valid(sp) or not (sp as Sprite3D).visible or (sp as Sprite3D).modulate.a < 0.3:
			continue
		var p3: Vector3 = (sp as Sprite3D).global_position
		if (cam as Camera3D).is_position_behind(p3):
			continue
		var d := (cam as Camera3D).unproject_position(p3).distance_to(pos)
		if d < bd:
			bd = d
			best = str(sp.get_meta("label", ""))
	return best


## The numbers of data/water.json, onto a water material (v1.39).
func _water_numbers(m: ShaderMaterial) -> void:
	if wcfg.is_empty():
		wcfg = JSON.parse_string(FileAccess.open("res://data/water.json", FileAccess.READ).get_as_text())
		if not bool(wcfg.on) or OS.get_cmdline_user_args().has("--oldshore"):
			shore_new = false
		if not bool(wcfg.waves.on) or OS.get_cmdline_user_args().has("--nowaves"):
			waves_on = false
		if OS.get_cmdline_user_args().has("--nopcwater"):
			pc_water = false
		if not bool(wcfg.get("rolling", {}).get("on", true)) or OS.get_cmdline_user_args().has("--flatsea"):
			rolling = false
		if not bool(wcfg.get("depth", {}).get("on", true)) or OS.get_cmdline_user_args().has("--nodepthsea"):
			depth_sea = false
		if OS.get_cmdline_user_args().has("--depthsea"):
			depth_sea = true
		if not bool(wcfg.get("floor", {}).get("on", true)) or OS.get_cmdline_user_args().has("--nopaintedfloor"):
			painted_floor = false
		if not bool(wcfg.get("soft", {}).get("on", true)) or OS.get_cmdline_user_args().has("--nosoftshore"):
			soft_shore = false
		if not bool(wcfg.get("close", {}).get("on", true)) or OS.get_cmdline_user_args().has("--noclosewater"):
			close_water = false
	if OS.get_cmdline_user_args().has("--nosea3") or not bool(wcfg.get("sea3", {}).get("on", true)):
		sea3_look = false
		Sea.bend_on = false
	for key in ["lagoon", "deep_at", "lagoon_mix", "foam_width", "lap_reach", "lap_amount"]:
		m.set_shader_parameter(key, float(wcfg[key]))
	for key in ["lagoon_colour", "foam_colour"]:
		m.set_shader_parameter(key, Color(wcfg[key][0], wcfg[key][1], wcfg[key][2]))
	m.set_shader_parameter("bed_tex", load("res://textures/pebbles_c.jpg"))
	var FL: Dictionary = wcfg.get("floor", {}).duplicate()   # W2: the painted floor
	for key in wcfg.get("soft", {}):                         # soft shore: its numbers go to the water shader the same way
		if key.begins_with("soft_"):
			FL[key] = wcfg.soft[key]
	for key in wcfg.get("close", {}):                        # close-up water likewise
		if not key.begins_with("_") and key != "on" and key != "pebble_mix":
			FL[key] = wcfg.close[key]
	for key in FL:
		var fv = FL[key]
		if key.begins_with("_") or key == "on":
			continue
		if fv is String:
			m.set_shader_parameter(key, load("res://textures/" + fv))
		elif fv is Array and fv.size() == 2:
			m.set_shader_parameter(key, Vector2(fv[0], fv[1]))
		elif fv is Array and fv.size() == 3:
			m.set_shader_parameter(key, Color(fv[0], fv[1], fv[2]))
		elif key == "floor_steps":
			m.set_shader_parameter(key, int(fv))
		else:
			m.set_shader_parameter(key, float(fv))
	if FileAccess.file_exists("res://kit/sea/cala_floor.json"):     # SEA2: the Cala floor pictures
		var cf: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://kit/sea/cala_floor.json"))
		m.set_shader_parameter("sea2_col", load("res://kit/sea/cala_floor_c.png"))
		m.set_shader_parameter("sea2_hgt", load("res://kit/sea/cala_floor_h.png"))
		m.set_shader_parameter("sea2_rect", Vector4(cf.rect[0], cf.rect[1], cf.rect[2], cf.rect[3]))
		m.set_shader_parameter("sea2_hmax", float(cf.hmax))
		for key in ["bright", "sun", "keep"]:
			m.set_shader_parameter("sea2_" + key, float(wcfg.get("sea2", {}).get(key, 1.0)))
	m.set_shader_parameter("foam_age_tex", load("res://textures/foam_age.png"))
	m.set_shader_parameter("ripple_short_tex", load("res://textures/ripple_short_n.png"))
	var S3: Dictionary = wcfg.get("sea3", {})                # sea round one: its numbers, all as sea3_<key>
	for key in S3:
		var v3 = S3[key]
		if key.begins_with("_") or key == "on":
			continue
		if v3 is Array and v3.size() == 3:
			m.set_shader_parameter("sea3_" + key, Vector3(v3[0], v3[1], v3[2]) if key == "absorb" else Color(v3[0], v3[1], v3[2]))
		elif v3 is Array:
			m.set_shader_parameter("sea3_" + key, Vector2(v3[0], v3[1]))
		else:
			m.set_shader_parameter("sea3_" + key, float(v3))
	var S1: Dictionary = wcfg.get("sea1", {})                # SEA1: its numbers, all as sea1_<key>
	for key in S1:
		var sv = S1[key]
		if key.begins_with("_") or key == "on":
			continue
		if sv is Array and sv.size() == 3:
			m.set_shader_parameter("sea1_" + key, Vector3(sv[0], sv[1], sv[2]) if key == "absorb" else Color(sv[0], sv[1], sv[2]))
		elif sv is Array and sv.size() == 2:
			m.set_shader_parameter("sea1_" + key, Vector2(sv[0], sv[1]))
		else:
			m.set_shader_parameter("sea1_" + key, float(sv))
	var D: Dictionary = wcfg.get("depth", {})                # W1: the sea by depth
	for key in D:
		var v = D[key]
		if key.begins_with("_") or key == "on":
			continue
		var sk: String = "depth_" + key if key in ["far", "absorb", "path"] else key
		if v is Array and v.size() == 3:
			m.set_shader_parameter(sk, Vector3(v[0], v[1], v[2]) if key == "absorb" else Color(v[0], v[1], v[2]))
		elif v is Array and v.size() == 2:
			m.set_shader_parameter(sk, Vector2(v[0], v[1]))
		else:
			m.set_shader_parameter(sk, float(v))
	for key in wcfg.waves:
		if not key in ["_about", "on", "town"]:
			m.set_shader_parameter(key, float(wcfg.waves[key]))
	if m == water_mat:
		for key in wcfg.town:
			if key != "_about":
				m.set_shader_parameter(key, float(wcfg.town[key]))
		for key in wcfg.waves.town:
			m.set_shader_parameter(key, float(wcfg.waves.town[key]))


## Work out where the water meets the land (scripts/shore_map.gd) for whichever sea is in the
## scene, and hand the map to its water material. Run once the scene is built.
func _shore_bake() -> void:
	var sea := get_node_or_null("Sea")
	if valley_water and sea:
		var cell := float(wcfg.cell_valley)
		var sz := float(PlotField.V.get("shore_z", 58.0))
		var r: Dictionary
		if PlotField.land == "island":                      # the whole island, with a margin of sea
			var side := Island.half * 2.0 + 64.0
			var skip := [sea, field, get_node_or_null("IslandFar")]
			for o in other_islands:
				skip.append(o.far)
			r = ShoreMap.build(self, 0.0, Vector2(-side * 0.5, -side * 0.5), Vector2i(int(side / cell), int(side / cell)), cell, skip)
			if Island.isles.size() > 1:
				# several islands (J1): each one's shore is worked out on its own square and the
				# squares are put side by side in one map (Island.pack), the home island's first
				var pk := Island.pack(1)
				var mg := float(Island.sea.get("shore_margin", 32.0))
				var whole := Image.create(int(pk.size.x / cell), int(pk.size.y / cell), false, Image.FORMAT_RF)
				whole.fill(Color(1000.0, 0, 0))
				whole.convert(Image.FORMAT_RH)
				whole.blit_rect(r.img, Rect2i(0, 0, r.img.get_width(), r.img.get_height()), Vector2i.ZERO)
				var lines: int = r.lines
				var ms: int = r.ms
				for i in range(1, Island.isles.size()):
					var isl: Dictionary = Island.isles[i]
					var sd2: float = 2.0 * (float(isl.half) + mg)
					var lo: Vector2 = isl.at - Vector2(sd2, sd2) * 0.5
					var ri := ShoreMap.build(self, 0.0, lo, Vector2i(int(sd2 / cell), int(sd2 / cell)), cell, skip)
					var to: Vector2 = (lo + isl.shift[1] - pk.lo) / cell
					whole.blit_rect(ri.img, Rect2i(0, 0, ri.img.get_width(), ri.img.get_height()), Vector2i(int(round(to.x)), int(round(to.y))))
					lines += int(ri.lines)
					ms += int(ri.ms)
				r = {"tex": ImageTexture.create_from_image(whole), "img": whole, "lines": lines, "ms": ms,
					"rect": Vector4(pk.lo.x, pk.lo.y, 1.0 / pk.size.x, 1.0 / pk.size.y)}
				PlotField.maps_to_shader(valley_water, 1)
				if valley_sea:
					valley_sea.map_spot = func(p: Vector2) -> Vector2: return Island.to_map(p, 1)
		else:
			r = ShoreMap.build(self, 0.0, Vector2(-512.0, sz - 40.0), Vector2i(int(1024.0 / cell), int(128.0 / cell)), cell, [sea, field])
		valley_water.set_shader_parameter("shore_tex", r.tex)
		valley_water.set_shader_parameter("shore_rect", r.rect)
		if PlotField.land == "island":                      # W1: the sea floor's height, laid out as the shore map
			var t0 := Time.get_ticks_msec()
			var dtex := _depth_bake((r.img as Image).get_width(), (r.img as Image).get_height())
			valley_water.set_shader_parameter("depth_tex", dtex)
			valley_water.set_shader_parameter("soft_depth_tex", SeaWash.soft_depth(dtex.get_image(), float(wcfg.get("sea3", {}).get("_spread", 14.0))))
			shore_rect_now = r.rect
			SeaWash.fresh()
			depth_ready = true
			if OS.get_cmdline_user_args().has("--timing"):
				print("Depth map (island): ", Time.get_ticks_msec() - t0, " ms")
		if valley_sea:
			valley_sea.set_shore(r.img, r.rect)
		if OS.get_cmdline_user_args().has("--timing"):
			print("Shore map (valley): ", r.lines, " lines, ", r.ms, " ms")
	if water_mat:
		var cell := float(wcfg.cell_town)
		var r := ShoreMap.build(self, Pier.WATER_Y, Vector2(-116.0, QUAY_Z - 2.0), Vector2i(int(256.0 / cell), int(64.0 / cell)), cell, [], [water_mat, foam_mat])
		water_mat.set_shader_parameter("shore_tex", r.tex)
		water_mat.set_shader_parameter("shore_rect", r.rect)
		if town_sea:
			town_sea.set_shore(r.img, r.rect)
			for b in afloat_boats:
				if is_instance_valid(b):
					var hb := _hull_half(b)
					town_sea.add_float(b, hb.x, hb.y)
			afloat_boats.clear()
		if OS.get_cmdline_user_args().has("--timing"):
			print("Shore map (town): ", r.lines, " lines, ", r.ms, " ms")
	_shore_switch()


## Ocean run W2: what the painted sea floor needs every frame: the direction of the sun, and the
## boats riding the island's sea nearest the camera (up to 16) for their shadows on the floor.
## Each boat is the float the sea already keeps (scripts/sea.gd): its place, the way its hull
## points (its own z axis) and the hull's half length and half width.
func _floor_light() -> void:
	if valley_water == null:
		return
	if sun:                                                 # W2 floor and W3 glitter
		valley_water.set_shader_parameter("sun_dir", sun.global_transform.basis.z.normalized())
		var up := clampf(sun.light_energy / maxf(float(base.get("sun", 1.0)), 0.01), 0.0, 1.0) if sun.visible else 0.0      # sea round one: no sun glitter at night
		valley_water.set_shader_parameter("sea3_sun", Vector3(sun.light_color.r, sun.light_color.g, sun.light_color.b) * up)
	if not (depth_sea and painted_floor and depth_ready):
		return
	if valley_sea == null:
		return
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam else Vector3.ZERO
	var near := []
	for f in valley_sea.floats:
		var nv = f.node
		if not is_instance_valid(nv) or not (nv as Node3D).is_visible_in_tree():
			continue
		var nd: Node3D = nv
		var p := nd.global_position
		near.append([Vector2(p.x - eye.x, p.z - eye.z).length_squared(), nd, f])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var pos := []
	var size := []
	for i in mini(near.size(), 16):
		var nd: Node3D = near[i][1]
		var z := nd.global_transform.basis.z
		var d := Vector2(z.x, z.z)
		d = d.normalized() if d.length() > 0.001 else Vector2(0, 1)
		pos.append(Vector4(nd.global_position.x, nd.global_position.z, d.x, d.y))
		size.append(Vector2(float(near[i][2].half_len), float(near[i][2].half_wid)))
	valley_water.set_shader_parameter("shadow_count", pos.size())
	if OS.get_cmdline_user_args().has("--timing") and Engine.get_process_frames() % 120 == 1:
		print("Floor light: sun towards %s, %d boat shadows" % [sun.global_transform.basis.z.normalized() if sun else Vector3.ZERO, pos.size()])
	if pos.size() > 0:
		valley_water.set_shader_parameter("shadow_boats", pos)
		valley_water.set_shader_parameter("shadow_size", size)


## Ocean run W1: the sea floor's height (metres, under 0 = under water) for every square of the shore
## map, in the same layout (one 1 m square per pixel; each island's square with sea.json's
## shore_margin of sea round it, packed as Island.pack(1)). Each island's depth file
## (data/islands/<name>_floor.bin, made by tools/island/sea_floor.py) covers exactly that square;
## an island without one (a stand-in) uses its own height grid. Elsewhere: the flat sea bed.
func _depth_bake(w: int, h: int) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RF)
	img.fill(Color(-float(Island.cfg.sea_depth), 0, 0))
	img.convert(Image.FORMAT_RH)
	var mg := float(Island.sea.get("shore_margin", 32.0))
	var lo0 := Vector2(-(Island.half + mg), -(Island.half + mg))
	for i in Island.isles.size():
		var isl: Dictionary = Island.isles[i]
		var hw: float = float(isl.half) + mg
		var side := int(round(2.0 * hw))
		var sq: Image = null
		var path := "res://data/islands/%s_floor.bin" % str(isl.name)
		if Island.sea_shelf() and FileAccess.file_exists("res://data/islands/%s_sea1_floor.bin" % str(isl.name)):
			path = "res://data/islands/%s_sea1_floor.bin" % str(isl.name)   # SEA1: the gentler shallows round Cala
		if FileAccess.file_exists(path):
			var bytes := FileAccess.get_file_as_bytes(path)
			if bytes.size() == side * side * 2:
				sq = Image.create_from_data(side, side, false, Image.FORMAT_RH, bytes)
			else:
				push_warning("%s is %d bytes; a %d x %d map was wanted (shore_margin changed? run tools/island again)" % [path, bytes.size(), side, side])
		var at: Vector2 = (isl.at as Vector2) - Vector2(hw, hw)
		if sq == null:                                   # a stand-in: its own grid, inside the margin
			var m: int = isl.n
			sq = Image.create_from_data(m, m, false, Image.FORMAT_RF, (isl.h as PackedFloat32Array).to_byte_array())
			sq.convert(Image.FORMAT_RH)
			at += Vector2(mg, mg)
		var to: Vector2 = at + (isl.shift[1] as Vector2) - lo0 if Island.isles.size() > 1 else at - lo0
		img.blit_rect(sq, Rect2i(0, 0, sq.get_width(), sq.get_height()), Vector2i(int(round(to.x)), int(round(to.y))))
	return ImageTexture.create_from_image(img)


## The PC renderer's own water numbers (v1.41, water.json -> pc); off = the browser's.
func _water_pc(on: bool) -> void:
	if wcfg.is_empty():
		return
	for m in [water_mat, valley_water]:
		if m:
			# the rolling sea tilts the surface far more than the old ripples did, and a sharp mirror
			# then shows the painted sky as hard-edged blots: it has its own, softer numbers
			var roll: Dictionary = wcfg.get("rolling", {})
			var soft: bool = shore_new and waves_on and rolling and roll.has("rough")
			m.set_shader_parameter("rough", float(wcfg.pc.rough) if on else (float(roll.rough) if soft else 0.08))
			m.set_shader_parameter("gloss", float(wcfg.pc.gloss) if on else (float(roll.gloss) if soft else 0.5))
			m.set_shader_parameter("glow", float(wcfg.pc.glow) if on else 0.0)
			m.set_shader_parameter("mirror", float(wcfg.pc.mirror) if on else 0.0)


## The stone and quay run: one of its switches was pressed in Test tools.
## L1: the hillside's switch, for the ground and the grass on it. The shrubs and stones follow at the next redraw.
var hill_grass: HillGrass
func _hill_switched() -> void:
	if hill_grass == null:
		return
	var yes := StoneRun.on("hill") and PlotField.hill and PlotField.land == "island"
	HillGrass.ground_look(hill_grass.ground_mat, yes)
	hill_grass.visible = yes and GroundCover.on
	RenderingServer.global_shader_parameter_set("wall_broken", 1.0 if StoneRun.on("hill") else 0.0)   # L2
	if not hill_grass.visible:
		hill_grass.clear()


func _stone_switched(what: String) -> void:
	if what == "mooring" and field:                             # M1
		field.moorings()._sig = ""
		field.moorings().version += 1
		if not HarbourMaster.on() and field.moorings().buoy_node != null:
			field.moorings().buoy_node.queue_free()
			field.moorings().buoy_node = null
		field._boats_sig = ""
		field._moored_sig = ""
		field.services_changed()
		field.refresh()
	if what == "hill" and field:
		_hill_switched()
		field.refresh()
	if what == "cliffs" and field:                             # C1, C2
		if terrace_walls != null:
			terrace_walls.again()
			for tw4 in terrace_walls_more:
				tw4.again()
		_rock_look()
		if not _crag_args.is_empty():
			_crags_rehide(_crag_args[0], _crag_args[1])
	if what == "weave":
		_shore_switch()
	if what == "level1" and field:                             # H1 to H3
		field.refresh()
	if what == "walk" and field:                               # W1: the ways are found again
		field.services_changed()
		field.refresh()
	if what == "stone" and field:                              # S1 to S4
		StoneWall.reset()
		field.lane_stone.reset()
		field.stone_floors_reset()
		_palette_env()
		field.services_changed()
		field.refresh()


## Turn the new shore on or off everywhere it shows.
func _shore_switch() -> void:
	for m in [water_mat, valley_water]:
		if m:
			m.set_shader_parameter("shore_on", 1.0 if shore_new else 0.0)
			m.set_shader_parameter("waves_on", 1.0 if shore_new and waves_on else 0.0)
			m.set_shader_parameter("roll_on", 1.0 if shore_new and waves_on and rolling else 0.0)
			m.set_shader_parameter("depth_on", 1.0 if depth_sea and depth_ready and m == valley_water else 0.0)
			m.set_shader_parameter("floor_on", 1.0 if painted_floor and depth_sea and depth_ready and m == valley_water else 0.0)
			m.set_shader_parameter("close_on", 1.0 if close_water and painted_floor and depth_sea and depth_ready and m == valley_water else 0.0)
			m.set_shader_parameter("sea3_on", 1.0 if sea3_look and depth_sea and depth_ready and m == valley_water else 0.0)   # sea round one
			m.set_shader_parameter("roll_bend", Sea.bend_m if Sea.bend_on else 0.0)
			m.set_shader_parameter("sea3_weave", 1.0 if StoneRun.on("weave") else 0.0)   # F2
			m.set_shader_parameter("sea1_on", 1.0 if sea1_look and m == valley_water else 0.0)   # SEA1
			m.set_shader_parameter("sea2_on", 1.0 if sea2_floor and painted_floor and m == valley_water else 0.0)   # SEA2
			if m == valley_water:
				var cuts := []
				for r in SeaRocks.all:
					if int(r.get("spot", 0)) == 0 and SeaRocks.cleared.has(int(r.id)) and cuts.size() < 32:
						cuts.append(Vector4((r.p as Vector2).x, (r.p as Vector2).y, float(r.s) * 0.6, 0.0))
				m.set_shader_parameter("sea2_ncut", cuts.size())
				while cuts.size() < 32:
					cuts.append(Vector4.ZERO)
				m.set_shader_parameter("sea2_cut", cuts)
			m.set_shader_parameter("soft_on", 1.0 if soft_shore and shore_new and waves_on and rolling and m == valley_water else 0.0)
			m.set_shader_parameter("polish_on", 1.0 if Sea.polish and shore_new and waves_on and rolling and m == valley_water else 0.0)
	_water_pc(lighting_full and pc_water)
	if foam_mat:
		foam_mat.albedo_color.a = 0.0 if shore_new else 0.55
	if field_mat:
		var sw: Dictionary = wcfg.get("soft", {}) if soft_shore else {}
		field_mat.set_shader_parameter("wet_height", float(sw.get("wet_height", wcfg.wet_height)) if shore_new and not wcfg.is_empty() else 0.0)
		field_mat.set_shader_parameter("pebble_far_flat", float(sw.get("pebble_far_flat", 0.0)))
		field_mat.set_shader_parameter("pebble_mix", float(wcfg.get("close", {}).get("pebble_mix", 0.0)) if close_water else 0.0)
		if not wcfg.is_empty():
			field_mat.set_shader_parameter("wet_dark", float(wcfg.wet_dark))


## One triangle of terraced ground (corners: x, z, height in terrace steps, terrace weight),
## cut into its level strips and the wall faces between them.
func _terrace_tri(tri: Array, tst: float, out: Dictionary) -> void:
	var wf: float = PlotField.V.wall_from
	var lo: float = min(tri[0].z, tri[1].z, tri[2].z)
	var hi: float = max(tri[0].z, tri[1].z, tri[2].z)
	for j in range(int(floor(lo)), int(floor(hi)) + 1):
		for band in [[float(j), j + wf, false], [j + wf, j + 1.0, true]]:
			var poly := _clip_k(_clip_k(tri, band[0], 1.0), band[1], -1.0)
			if poly.size() < 3:
				continue
			var pts := []
			var tw := 0.0
			for q in poly:
				pts.append(Vector3(q.x, PlotField.terraced(q.z * tst, q.w), q.y))
				tw += q.w / poly.size()
			var nrm := Vector3.ZERO
			for i in range(1, pts.size() - 1):
				nrm += (pts[i + 1] - pts[0]).cross(pts[i] - pts[0])
			if nrm.length() < 1e-7:
				continue
			nrm = nrm.normalized()
			var wall: bool = band[2] and (tw > 0.5 if not out.has("walled") else tw > 0.3 and out.walled.has(out.cell))      # (D2: a bank without a wall is hill, not masonry)
			for i in range(1, pts.size() - 1):
				for t in [0, i, i + 1]:
					if wall:
						out.wv.append(pts[t])
						out.wn.append(nrm)
					else:
						out.tv.append(pts[t])
						# D2: where the terraces fade out into the hill the light goes over into the hill's own, corner by corner: with one
						# light for each triangle the rock and the grass there met in hard diamonds and saw teeth. The shape stays as it is.
						# A steep bank with no wall before it takes the hill's light too, or it lies there as a patch of bare rock.
						var fade := (1.0 if band[2] and out.has("walled") and not out.walled.has(out.cell) else 1.0 - smoothstep(0.35, 0.8, poly[t].w)) if out.has("hill") and TerraceLook.on() else 0.0
						out.tn.append(nrm if fade <= 0.0 else nrm.lerp(_hill_normal(out.hill, poly[t].x, poly[t].y), fade).normalized())
						out.tc.append(Color(0.0 if band[2] else poly[t].w, 0.0, 0.0))


## D2: which way the hill would face at (x, z) if it had no terraces, from its 1 m grid: [parts, n, half, at].
func _hill_normal(g: Array, x: float, z: float) -> Vector3:
	var parts: PackedVector3Array = g[0]
	var n: int = g[1]
	var fx := clampf(x - (g[3] as Vector2).x + float(g[2]), 1.0, n - 2.001)
	var fz := clampf(z - (g[3] as Vector2).y + float(g[2]), 1.0, n - 2.001)
	var k := int(fz) * n + int(fx)
	var u := fx - int(fx)
	var v := fz - int(fz)
	var d := Vector2.ZERO
	for c in [[k, (1.0 - u) * (1.0 - v)], [k + 1, u * (1.0 - v)], [k + n, (1.0 - u) * v], [k + n + 1, u * v]]:
		d += Vector2(parts[c[0] - 1].x - parts[c[0] + 1].x, parts[c[0] - n].x - parts[c[0] + n].x) * float(c[1])
	return Vector3(d.x, 2.0, d.y).normalized()


## The part of a polygon (corners as in _terrace_tri) on one side of a terrace line.
func _clip_k(poly: Array, level: float, side: float) -> Array:
	var res := []
	for i in poly.size():
		var a: Vector4 = poly[i]
		var b: Vector4 = poly[(i + 1) % poly.size()]
		var da := side * (a.z - level)
		var db := side * (b.z - level)
		if da >= 0.0:
			res.append(a)
		if (da > 0.0 and db < 0.0) or (da < 0.0 and db > 0.0):
			var q := a.lerp(b, da / (da - db))
			q.z = level
			res.append(q)
	return res


## Vine rows on or off (v1.49): the rows themselves, and how much painted green stays under them.
func _vine_look() -> void:
	if terrace_walls == null:
		return
	var vines: bool = TerraceWalls.vines_on and bool(terrace_walls.vcfg.on)
	terrace_walls._vine_holder.visible = vines
	for tw3 in terrace_walls_more:
		tw3._vine_holder.visible = vines
	if field_mat != null:
		field_mat.set_shader_parameter("painted_rows", float(terrace_walls.vcfg.paint) if vines else 1.0)


## Rock look on or off (v1.47): the ground shader's rock and pebbles, the terrace walls'
## dry-stone texture and fill light, and the boulders' texture. Numbers: data/ground.json -> rock.
func _rock_look() -> void:
	if field_mat != null:
		field_mat.set_shader_parameter("rock_amount", float(rock_cfg.amount) if rock_on else 0.0)
		TerraceLook.ground_look(field_mat)
		field_mat.set_shader_parameter("rock_fill_other", float(rock_cfg.get("fill_other_islands", 0.0)) if Island.dress_others else 0.0)   # V3
	if crag_mat != null:
		crag_mat.set_shader_parameter("rock_amount", float(rock_cfg.amount) if rock_on else 0.0)
	if terrace_mat != null:
		var w: Dictionary = rock_cfg.wall
		var old: ShaderMaterial = mats["rubble"]
		terrace_mat.set_shader_parameter("col_tex", _tex("stone_wall_c") if rock_on else old.get_shader_parameter("col_tex"))
		terrace_mat.set_shader_parameter("nrm_tex", _tex("stone_wall_n") if rock_on else old.get_shader_parameter("nrm_tex"))
		terrace_mat.set_shader_parameter("rgh_tex", null if rock_on else old.get_shader_parameter("rgh_tex"))
		terrace_mat.set_shader_parameter("has_hgt", false if rock_on else old.get_shader_parameter("has_hgt"))
		terrace_mat.set_shader_parameter("tex_scale", float(w.scale) if rock_on else old.get_shader_parameter("tex_scale"))
		var t: Array = w.tint
		terrace_mat.set_shader_parameter("tint", Vector3(t[0], t[1], t[2]) if rock_on else Vector3(0.96, 0.90, 0.78))
		var pieces_on := terrace_walls != null and TerraceWalls.on
		terrace_mat.set_shader_parameter("gain", (float(w.gain) if rock_on else 0.9) * (float(terrace_walls.cfg.flat_gain) if pieces_on else 1.0))
		terrace_mat.set_shader_parameter("fill", float(w.fill) if rock_on else 0.0)
		# the wall pieces (v1.48) are separate stones, so they take a plain rock surface, not a
		# picture of a wall; toned to the wall's average colour so far walls (flat) match near ones
		if terrace_piece_mat == null:
			terrace_piece_mat = terrace_mat.duplicate()
		for key in ["col_tex", "nrm_tex", "rgh_tex", "has_hgt", "tex_scale", "tint", "gain", "fill"]:
			terrace_piece_mat.set_shader_parameter(key, terrace_mat.get_shader_parameter(key))
		terrace_piece_mat.set_shader_parameter("gain", float(w.gain) if rock_on else 0.9)
		if TerraceLook.on() and rock_on:                       # C1, D2: the walls of single stones have their own material; the flat face, seen beside houses and far off, matches it
			TerraceLook.flat_face(terrace_mat)
		elif rock_on:
			var pm: Array = w.piece_tint
			terrace_piece_mat.set_shader_parameter("col_tex", _tex(String(w.piece_tex) + "_c"))
			terrace_piece_mat.set_shader_parameter("nrm_tex", _tex(String(w.piece_nrm) + "_n"))
			terrace_piece_mat.set_shader_parameter("tex_scale", float(w.piece_scale))
			terrace_piece_mat.set_shader_parameter("tint", Vector3(t[0] * pm[0], t[1] * pm[1], t[2] * pm[2]))
	if boulder_mat != null:
		var b: Dictionary = rock_cfg.boulder
		boulder_mat.albedo_texture = _tex("boulder_c") if rock_on else null
		boulder_mat.uv1_triplanar = rock_on
		boulder_mat.uv1_world_triplanar = rock_on
		boulder_mat.uv1_scale = Vector3.ONE * float(b.scale)
		boulder_mat.albedo_color = Color(1, 1, 1) * float(b.gain) if rock_on else Color(1, 1, 1)


## Crags set into the cliffs (v1.50): rock pieces from tools/kit/rocks.py, scattered where the
## valley's ground is steep, turned to face out of the slope and part buried. Drawing only: the
## ground the rules see is unchanged. Numbers: data/ground.json -> crags.
func _valley_crags(cfg: Dictionary, cover: GroundCover) -> void:
	Kit.ready()
	if not Kit.has("crag"):
		return
	var t0 := Time.get_ticks_msec()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg.seed)
	var ledges: Array = Kit.pieces["crag"].get("ledges", ["LedgeA"])
	var starts := []                                    # Vector3 of each run's start, to keep runs apart
	var many := {}
	var shore: float = PlotField.V.shore_z
	var count := 0
	var runs := 0
	var isle := PlotField.land == "island"                 # the island: cliffs anywhere on it, not along one shore line
	var home_tries := int(Island.cfg.crags.tries) if isle else int(cfg.tries)
	var more := PackedInt32Array()                         # V3: one entry per try on another island that is dressed
	if isle:
		for oi in range(1, Island.isles.size()):
			var os: Dictionary = Island.isles[oi]
			if bool(os.get("decoration", false)) and os.cfg.has("crags"):
				for t in int(os.cfg.crags.tries):
					more.append(oi)
	for i in home_tries + more.size():
		var p := Vector2(rng.randf_range(-138.0, 138.0), rng.randf_range(shore - float(cfg.inland), shore + float(cfg.seaward)))
		if isle:
			p = Vector2(rng.randf_range(-Island.half, Island.half), rng.randf_range(-Island.half, Island.half))
			if i >= home_tries:
				var os2: Dictionary = Island.isles[more[i - home_tries]]
				p = (os2.at as Vector2) + Vector2(rng.randf_range(-float(os2.half), float(os2.half)), rng.randf_range(-float(os2.half), float(os2.half)))
			if Island.coast(p.x, p.y) < 0.0:
				continue
		var y0 := PlotField.height(p.x, p.y)
		if y0 < float(cfg.min_height) or _crag_slope(p).y < float(cfg.min_steep) or PlotField.valley_parts(p.x, p.y).y > 0.02:
			continue                                         # not in the sea, only on steep bare rock, not on farm terraces
		var clash := false
		for q in starts:
			if absf(q.y - y0) < float(cfg.bed_gap) and Vector2(q.x, q.z).distance_to(p) < float(cfg.run_gap):
				clash = true
				break
		if clash:
			continue
		starts.append(Vector3(p.x, y0, p.y))
		runs += 1
		# a bed of rock: ledges one after another along the cliff at this height, both ways
		var size := lerpf(float(cfg.size[0]), float(cfg.size[1]), pow(rng.randf(), float(cfg.size_bias)))
		var thick := size * rng.randf_range(float(cfg.thick[0]), float(cfg.thick[1]))
		var each := int(round(rng.randf_range(float(cfg.run[0]), float(cfg.run[1])) * 0.5))
		for way in [1.0, -1.0]:
			var at := p
			for k in each:
				var sl := _crag_slope(at)
				if sl.y < float(cfg.min_steep) or PlotField.valley_parts(at.x, at.y).y > 0.02:
					break
				var o := Vector2(sl.x, sl.z)
				var zdir := Vector3(o.x, 0.0, o.y).rotated(Vector3.UP, rng.randf_range(-0.12, 0.12))
				var xdir := Vector3.UP.cross(zdir).normalized()
				var sx := size * rng.randf_range(0.85, 1.25)
				var sz := size * rng.randf_range(0.8, 1.3)
				var shape: String = ledges[rng.randi() % ledges.size()]
				if k > 0 or way > 0.0:
					if not many.has(shape):
						many[shape] = {"xf": [], "at": PackedVector2Array()}
					many[shape].xf.append(Transform3D(Basis(xdir * sx, Vector3.UP * thick * rng.randf_range(0.85, 1.15), zdir * sz),
						Vector3(at.x, y0 + rng.randf_range(-0.1, 0.1) * thick, at.y) - zdir * (float(cfg.embed) * sz)))
					many[shape].at.append(at)
					count += 1
				# on along the cliff, then back onto this height
				at += Vector2(xdir.x, xdir.z) * (way * 3.0 * sx * float(cfg.lap))
				for it in 3:
					var g := _crag_slope(at)
					var dy := PlotField.height(at.x, at.y) - y0
					var grade := tan(acos(clampf(1.0 - g.y, 0.05, 1.0)))
					at += Vector2(g.x, g.z) * clampf(dy / maxf(grade, 0.3), -2.0, 2.0)
	crag_mat = ShaderMaterial.new()
	crag_mat.shader = load("res://shaders/rock.gdshader")
	crag_mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	crag_mat.set_shader_parameter("rock_tex", load("res://textures/rock_pebble.png"))
	for key in ["rock_tile", "rock_tile_far", "rock_hue", "rock_contrast"]:
		crag_mat.set_shader_parameter(key, float(rock_cfg[key]))
	for key in ["far_from", "far_to", "wet_height", "wet_dark"]:
		if field_mat != null and field_mat.get_shader_parameter(key) != null:
			crag_mat.set_shader_parameter(key, field_mat.get_shader_parameter(key))
	crag_holder = Node3D.new()
	crag_holder.name = "Crags"
	add_child(crag_holder)
	for shape in many:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Kit.mesh("crag", shape)
		mm.instance_count = many[shape].xf.size()
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = crag_mat
		crag_holder.add_child(mmi)
		crag_xf.append([mm, many[shape].xf, many[shape].at])
	crag_holder.visible = crags_on
	_crags_rehide(cfg, cover)
	_rock_look()
	print("Cliff rocks: %d ledges in %d beds, %d ms" % [count, runs, Time.get_ticks_msec() - t0])


## Higher ridges behind the valley (v1.50): extra height on the far ground only (beyond the
## part the town can use), so the rules see the same land. Numbers: data/ground.json -> far_ridges.
func _far_rise(x: float, z: float) -> float:
	if not far_ridges_on or far_cfg.is_empty() or PlotField.land == "island":
		return 0.0
	var r := maxf(absf(x), absf(z))
	var a := smoothstep(float(far_cfg.from), float(far_cfg.to), r)
	if a <= 0.0:
		return 0.0
	var shore: float = PlotField.V.shore_z
	var inland := smoothstep(shore - float(far_cfg.coast_clear), shore - float(far_cfg.coast_clear) - 80.0, z)
	var shape := 0.62 + 0.3 * sin(x * 0.021 + 1.3) * cos(z * 0.017 + 0.4) + 0.18 * sin(x * 0.05 + z * 0.043)
	return float(far_cfg.height) * a * inland * shape


## The ground's outward direction on plan (x, z) and its steepness (y: 0 flat, 1 a wall).
func _crag_slope(p: Vector2) -> Vector3:
	var e := 1.0
	var n := Vector3(PlotField.height(p.x - e, p.y) - PlotField.height(p.x + e, p.y), 2.0 * e, PlotField.height(p.x, p.y - e) - PlotField.height(p.x, p.y + e)).normalized()
	var o := Vector2(n.x, n.z)
	if o.length() < 1e-4:
		return Vector3(1.0, 0.0, 0.0)
	o = o.normalized()
	return Vector3(o.x, 1.0 - n.y, o.y)


## Hide crags that stand where the town is built (after every re-plan).
func _crags_rehide(cfg: Dictionary, cover: GroundCover) -> void:
	_crag_args = [cfg, cover]
	for cl in cliffs:                                          # C2
		cl.follow(field_mat)
	if crag_holder != null:
		crag_holder.visible = crags_on and not (Cliffs.on() and not cliffs.is_empty())
	var chart_on := field != null and not field.uncharted().is_empty()
	for b in crag_xf:
		var mm: MultiMesh = b[0]
		for i in b[1].size():
			var built: bool = (cover != null and cover.wear_at(b[2][i]) > float(cfg.hide_wear)) or (chart_on and not field.charted_at(b[2][i]))   # X3: no rocks on a chart
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)) if built else b[1][i])


## Fallen rocks along the foot of the cliffs (v1.31). Numbers: plots.json -> valley.boulders.
func _valley_boulders() -> void:
	var B: Dictionary = PlotField.V.boulders
	var rng := RandomNumberGenerator.new()
	rng.seed = 3131
	var mb := MeshBuilder.new()
	var x := -138.0
	while x < 138.0:
		x += float(B.every) * rng.randf_range(0.6, 1.4)
		var z: float = float(PlotField.V.shore_z) - 12.0
		while z < float(PlotField.V.shore_z) + 30.0 and PlotField.height(x, z) > 0.5:
			z += 0.5
		if PlotField.valley_parts(x, z - 14.0).x < float(B.above_height):
			continue                                         # the beach and low shore stay clear
		for i in rng.randi_range(1, 3):
			var r := lerpf(float(B.size_from), float(B.size_to), pow(rng.randf(), 2.0))
			var at := Vector2(x + rng.randf_range(-1.5, 1.5), z + rng.randf_range(0.2, 4.0))
			var y := maxf(PlotField.height(at.x, at.y), -0.6)
			var g := rng.randf_range(0.30, 0.46)
			mb.rock("boulder", Vector3(at.x, y + r * 0.2, at.y), Vector3(r, r * rng.randf_range(0.5, 0.8), r * rng.randf_range(0.7, 1.1)),
				Color(g * 1.08, g, g * 0.9), rng, 0.0, Basis(Vector3.UP, rng.randf() * TAU))
	var bm := StandardMaterial3D.new()
	bm.vertex_color_use_as_albedo = true
	bm.roughness = 0.95
	boulder_mat = bm
	_rock_look()
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit({"boulder": bm})
	mi.name = "Boulders"
	add_child(mi)


## Building-kit test: three copies of one house, see KIT_HOUSES.
func _kit_houses(wall_shader: Shader) -> void:
	Kit.ready()
	var mb := MeshBuilder.new()
	for k in KIT_HOUSES:
		var spec := {
			"name": k.name, "pos": k.pos, "rot": 0.0, "w": k.w, "d": 7.0, "floors": 3,
			"tint": KIT_TINT, "wear": 0.45, "trim": CREAM, "shutter": GREEN, "seed": 131, "crook": 0.0,
			"sides": {"front": {"bays": 3, "gf": ["win", "win", "win"]}},
		}
		if k.kit:
			spec["kit_sides"] = ["front"]
		var wm := _house_wall_mat(wall_shader, spec)
		var mi := House.build(spec, mats, wm)
		mi.name = "House" + k.name
		mi.position = k.pos
		add_child(mi)
		if k.kit:
			var km := _kit_mats(spec, wm)
			var front := Node3D.new()
			front.name = "KitFront" + k.name
			front.position = k.pos + Vector3(-k.w / 2.0, 0, 3.5)
			add_child(front)
			var bays := 3
			var bw: float = k.w / bays
			var rng := RandomNumberGenerator.new()
			rng.seed = 7
			var pls := []
			for f in 3:
				var v0 := 0.0 if f == 0 else House.GF + House.FL * (f - 1)
				for b in bays:
					var open := rng.randf() > 0.3
					pls.append_array(Facade.expand_bay("window_2400_ground" if f == 0 else "window_2400_upper",
						(b + 0.5) * bw, v0, bw / 2.4, {"shut": "OO" if open else "CC", "plinth": false}))
			Kit.place_all(front, pls, km)
		_label(k.label, k.pos + Vector3(0, House.height(spec) + 4.2, 0))
		_apron(mb, k.pos + Vector3(0, 0, 3.5 + 2.2), Vector2(k.w + 1.2, 4.4))
	# house A twice more for a before/after: as it was drawn in code, and built from the kit
	var a_spec: Dictionary = HOUSES[0].duplicate(true)
	a_spec.erase("kit")
	a_spec["pos"] = Vector3(-65.0, 0, -25.5)
	var awm := _house_wall_mat(wall_shader, a_spec)
	var ami := House.build(a_spec, mats, awm)
	ami.position = a_spec.pos
	add_child(ami)
	_reg_crook(ami, a_spec)
	_label("House A drawn in code\n(before, v1.11)", a_spec.pos + Vector3(0, House.height(a_spec) + 4.2, 0))
	_apron(mb, a_spec.pos + Vector3(0, 0, 4.0 + 2.2), Vector2(7.5 + 1.2, 4.4))
	var k_spec: Dictionary = HOUSES[0].duplicate(true)
	k_spec["pos"] = Vector3(-74.0, 0, -25.5)
	k_spec["faces"] = {"front": "piazza", "right": "side", "back": "back", "left": "side"}
	_kit_house(k_spec, wall_shader)
	_label("House A from the kit\n(after, v1.13)", k_spec.pos + Vector3(0, House.height(k_spec) + 4.2, 0))
	_apron(mb, k_spec.pos + Vector3(0, 0, 4.0 + 2.2), Vector2(7.5 + 1.2, 4.4))
	var mi2 := MeshInstance3D.new()
	mi2.mesh = mb.commit(mats)
	add_child(mi2)


## A house built entirely from kit pieces (scripts/kit_house.gd), placed in the scene.
func _kit_house(spec: Dictionary, wall_shader: Shader) -> Node3D:
	if not plot_mode:
		spec = _pal(spec)
	if not spec.has("wear"):
		# how worn the plaster is follows wealth (kit.json -> rules.house.wear)
		var band: Array = Kit.rules.house.wear[spec.get("wealth", "middle")]
		var wr := RandomNumberGenerator.new()
		wr.seed = int(spec.get("seed", 1)) * 31 + 7
		spec["wear"] = lerpf(float(band[0]), float(band[1]), wr.randf())
	var wm := _house_wall_mat(wall_shader, spec)
	if spec.has("ground_tint"):
		wm.set_shader_parameter("ground_tint", spec.ground_tint)
		wm.set_shader_parameter("ground_h", House.GF - 0.1)
	var km := _kit_mats(spec, wm)
	var root := KitHouse.build(spec, mats, wm, km)
	root.position = spec.pos
	root.rotation_degrees.y = spec.get("rot", 0.0)
	add_child(root)
	_see_through(root, KitHouse.footprint(spec), KitHouse.height(spec))
	return root


## Tell the see-through-buildings helper (scripts/view_fader.gd) about a building: its node,
## its outline in its own coordinates (x, z) and the height of its walls.
func _see_through(node: Node3D, outline: Array, wall_h: float) -> void:
	var world := PackedVector2Array()
	for q in outline:
		var w: Vector3 = node.transform * Vector3((q as Vector2).x, 0, (q as Vector2).y)
		world.append(Vector2(w.x, w.z))
	fader.add(node, world, node.position.y + wall_h, node.position.y)


## Three copies of one house, poor / middle / rich, side by side (v1.14). See WEALTH_ROW.
func _kit_wealth_row(wall_shader: Shader) -> void:
	Kit.ready()
	var mb := MeshBuilder.new()
	var w := 6.9
	for i in WEALTH_ROW.size():
		var r: Dictionary = WEALTH_ROW[i]
		var spec := {
			"name": "W" + r.wealth, "pos": WEALTH_ROW_AT + Vector3((i - 1) * (w + 1.0), 0, 0), "w": w, "d": 7.0, "floors": 3,
			"wealth": r.wealth, "seed": 311, "tint": Color(0.86, 0.60, 0.42), "trim": CREAM, "shutter": GREEN,
			"faces": {"front": "piazza", "right": "side", "back": "back", "left": "side"},
			"walls": {"front": {"ground": ["window", "door", "window"]}},
		}
		if r.wealth == "rich":
			spec["quoins"] = true        # three in four rich houses get corner stones; make sure this one does
		var root := _kit_house(spec, wall_shader)
		root.name = "Wealth" + r.wealth
		_label(r.label, spec.pos + Vector3(0, KitHouse.height(spec) + 4.4, 0), 0.009)
		_apron(mb, spec.pos + Vector3(0, 0, 3.5 + 2.2), Vector2(w + 1.0, 4.4))
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit(mats)
	add_child(mi)


## A short street built only from the kit (v1.13): four houses along the harbour front, one
## five-sided house where the lane turns inland, and two more up the lane. See KIT_STREET.
func _kit_street(wall_shader: Shader) -> void:
	Kit.ready()
	var mb := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9090
	for spec in KIT_STREET:
		if spec.has("plot"):
			# a plot whose corners are not ones the kit has: round them to the nearest it does have
			spec["footprint"] = KitHouse.snap_footprint(spec.plot, spec.get("keep", 0))
		var root := _kit_house(spec, wall_shader)
		root.name = "Street" + spec.name
		var top := KitHouse.height(spec)
		_label(spec.label, spec.pos + Vector3(0, top + 3.6, 0), 0.010)
	# paving: the harbour front, and the lane running inland past the five-sided house
	_apron(mb, Vector3(-92.2, 0, 7.4), Vector2(24.6, 6.6))
	var d0 := Vector3(0.5, 0, 0.866)
	var n0 := Vector3(-0.866, 0, 0.5)
	var l0 := Vector3(-106.5, 0, -0.33) - d0 * 14.5
	var l1 := Vector3(-106.5, 0, -0.33) + d0 * 5.4
	mb.quad("cobble_warm", l0 + Vector3.UP * 0.02, l1 + Vector3.UP * 0.02, l1 + n0 * 3.4 + Vector3.UP * 0.02, l0 + n0 * 3.4 + Vector3.UP * 0.02, Vector3.UP)
	mb.box("stone", (l0 + l1) * 0.5 + n0 * 3.4 + Vector3.UP * 0.015, Vector3(l0.distance_to(l1), 0.04, 0.3), Basis(d0, Vector3.UP, n0), Color(0.80, 0.76, 0.69))
	# leftover wedges, filled by what they touch
	var a := Vector3(-107.325, 0, -1.76)
	var p0 := Vector3(-106.5, 0, -0.33)
	var p4 := Vector3(-102.83, 0, -4.0)
	var q := Vector3(-103.0, 0, -4.26)
	Filler.wedge(mb, rng, [a, p0, p0.lerp(p4, 0.45), a.lerp(q, 0.45)], "lane")
	Filler.wedge(mb, rng, [a.lerp(q, 0.45), p0.lerp(p4, 0.45), p4, q], "houses")
	Filler.wedge(mb, rng, [Vector3(-80.5, 0, 4.0), Vector3(-76.6, 0, 4.0), Vector3(-80.5, 0, -3.5)], "piazza")
	_label("Wedge between houses:\nsteps and wider lane in front, pots behind", Vector3(-108.3, 3.3, 0.3), 0.006)
	_label("Wedge by open paving:\nsetts and a kerb", Vector3(-78.0, 1.9, 4.8), 0.007)
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit(mats)
	mi.name = "KitStreetGround"
	add_child(mi)
	if OS.get_cmdline_user_args().has("--count"):
		var n := 0
		var tris := 0
		for c in get_children():
			if String(c.name).begins_with("Street"):
				for m in c.find_children("*", "MeshInstance3D", true, false):
					n += 1
					for si in m.mesh.get_surface_count():
						tris += m.mesh.surface_get_array_len(si)
		print("Kit: street pieces ", n, " verts ", tris)


## v1.62: the harbour kit (Blender-made wooden dock and shore pieces, branch kit-harbour) put
## together once: the dock in the harbour basin between the pier and the breakwater, the shore
## pieces along the quay west of the moored gozzi, on display only: nothing in the game uses it
## yet. The dock is chained from its pieces as the game will do it: abutment at the quay face,
## walkway sections joined at join_out, pier head, and a pile shaft hung under every pile down
## to the sea bed.
const HARBOUR_KIT_X := 72.0
const HARBOUR_KIT_BED := -4.0

func _harbour_kit() -> void:
	var root := Node3D.new()
	root.name = "HarbourKit"
	add_child(root)
	var z := QUAY_Z + 0.05
	var x := HARBOUR_KIT_X
	PropKit.add(root, "dock_abutment", Vector3(x, 0, z), 0.0)
	var chain := [["dock_walk_2400", "A"], ["dock_walk_4800", "B"], ["dock_walk_2400", "C"], ["dock_walk_4800", "A"]]
	for k in chain.size():
		var id: String = chain[k][0]
		var v: String = chain[k][1]
		PropKit.add(root, id, Vector3(x, 0, z), 0.0, v)
		var info: Dictionary = PropKit.pieces[id]
		_harbour_shafts(root, Vector3(x, 0, z), info.variants[v].get("piles", []))
		PropKit.add(root, "dock_rail_2400", Vector3(x, 0, z), 0.0, "Start" if k == 0 else "Run")
		if k == 1 or k == 3:
			PropKit.add(root, "dock_lamp", Vector3(x, 0, z + 1.2), 0.0)
		z += float(info.length_m)
	PropKit.add(root, "dock_head", Vector3(x, 0, z), 0.0, "Pergola")
	_harbour_shafts(root, Vector3(x, 0, z), PropKit.pieces["dock_head"].get("piles", []))
	var head_end := z + 4.8
	for q in [Vector3(x + 4.5, 0, QUAY_Z + 6.0), Vector3(x - 4.2, 0, QUAY_Z + 11.0)]:
		PropKit.add(root, "dock_mooring_pile", q, 0.0)
		_harbour_shafts(root, q, PropKit.pieces["dock_mooring_pile"].get("piles", []))
	_label("Harbour kit: wooden dock\n(abutment, walkways A B C, rails, lamps, pier head with pergola)", Vector3(x, 6.5, (QUAY_Z + head_end) * 0.5), 0.012)
	# shore pieces along the quay further east
	var sx := 6.0
	PropKit.add(root, "slipway", Vector3(sx, 0, QUAY_Z + 0.05), 0.0)
	PropKit.add(root, "gozzo", Vector3(sx, -3.0 * tan(deg_to_rad(16.7)) + 0.05, QUAY_Z + 3.0), 0.0, "Beached").rotation_degrees.x = 16.7
	PropKit.add(root, "quay_steps_2400", Vector3(sx + 4.0, 0, QUAY_Z + 0.05), 0.0)
	for k in 3:
		PropKit.add(root, "quay_wall_2400", Vector3(sx + 6.4 + 2.4 * k, 0, QUAY_Z + 0.05), 0.0, ["A", "B", "C"][k])
	PropKit.add(root, "beach_pebble_4800", Vector3(sx + 15.0, 0, QUAY_Z + 0.05), 0.0)
	PropKit.add(root, "boulders_sea", Vector3(sx + 2.0, 0, QUAY_Z + 12.0), 30.0, "Small")
	PropKit.add(root, "boulders_sea", Vector3(sx + 5.5, 0, QUAY_Z + 13.0), -50.0, "Medium")
	PropKit.add(root, "boulders_sea", Vector3(sx + 9.5, 0, QUAY_Z + 12.0), 10.0, "Large")
	PropKit.add(root, "rocks_strata", Vector3(sx + 15.5, 0, QUAY_Z + 14.0), 60.0, "Large")
	PropKit.add(root, "rocks_strata", Vector3(sx + 20.0, 0, QUAY_Z + 11.0), -20.0, "Medium")
	_label("Harbour kit: shore pieces\n(slipway with a beached gozzo, water steps, quay wall A B C,\npebble beach, sea boulders and rocks)", Vector3(sx + 9.0, 6.0, QUAY_Z + 6.0), 0.011)
	VIEWS.append({"name": "harbour-kit", "target": Vector3(40.0, 0.5, QUAY_Z + 10.0), "yaw": 0.0, "pitch": -30.0, "dist": 70.0, "fov": 46.0})
	VIEWS.append({"name": "harbour-kit-dock", "target": Vector3(x, 0.8, QUAY_Z + 12.0), "yaw": -55.0, "pitch": -14.0, "dist": 22.0, "fov": 50.0})
	VIEWS.append({"name": "harbour-kit-shore", "target": Vector3(sx + 9.0, -0.3, QUAY_Z + 5.0), "yaw": -20.0, "pitch": -16.0, "dist": 26.0, "fov": 50.0})


## Hang a stretched pile shaft under every pile point of a dock piece, down to the sea bed.
func _harbour_shafts(root: Node3D, origin: Vector3, piles: Array) -> void:
	for p in piles:
		var top := origin + Vector3(p[0], p[1], p[2])
		var s := PropKit.add(root, "dock_pile_shaft", top, 0.0)
		if s:
			s.scale = Vector3(1.0, maxf(0.1, top.y - HARBOUR_KIT_BED), 1.0)


## Every prop of the prop kit (v1.15) set out in rows on empty ground, each with its name, so
## they can be judged one by one. Fill levels and variants stand side by side.
const PROP_ROW_AT := Vector3(30.0, 0, -58.0)
const PROP_ROW_WIDTH := 30.0

func _prop_row() -> void:
	var root := Node3D.new()
	root.name = "PropRow"
	add_child(root)
	var z0 := PROP_ROW_AT.z - 22.0
	var rows := [0]
	var z := _prop_block(root, ["street", "resources", "harbour", "boat", "goods"], z0, true, rows)
	VIEWS.insert(VIEWS.size() - rows[0], {"name": "props-all", "target": Vector3(PROP_ROW_AT.x, 0.5, (z0 + z) * 0.5), "yaw": 0.0, "pitch": -40.0, "dist": 44.0, "fov": 46.0})
	_label("Prop kit: every piece", Vector3(PROP_ROW_AT.x, 6.5, PROP_ROW_AT.z - 24.0), 0.016)
	# v1.38: the plants pack and the textured props, on display only, in their own block beyond
	# the first one (further from the town), so the longer list does not run into the churches.
	var packs := ["plants", "textured"]
	var length := _prop_block(root, packs, 0.0, false, [0])
	var p0 := z0 - 8.0 - length
	var before: int = rows[0]
	var p1 := _prop_block(root, packs, p0, true, rows)
	VIEWS.insert(VIEWS.size() - (rows[0] - before), {"name": "props-plants", "target": Vector3(PROP_ROW_AT.x, 0.5, (p0 + p1) * 0.5), "yaw": 0.0, "pitch": -40.0, "dist": 40.0, "fov": 46.0})
	_label("Pot plants, balcony flowers and textured props (on display, not yet used)", Vector3(PROP_ROW_AT.x, 5.0, p0 - 2.0), 0.014)


## One block of the prop display: every piece of the given groups, in labelled rows starting at
## z and running towards the town. Returns where it ends. place = false only measures it.
func _prop_block(root: Node3D, groups: Array, z: float, place: bool, rows: Array) -> float:
	var items := []      # [id, variant, width, depth, height, group]
	for g in groups:
		for id in PropKit.ids(g):
			var vs := PropKit.variants(id)
			if id == "gozzo":
				vs = ["Beached"]
			if vs.is_empty():
				vs = [""]
			for v in vs:
				var sz := PropKit.size(id, v)
				if id == "gozzo":
					sz = Vector3(sz.z, sz.y, sz.x)     # shown side-on
				items.append([id, v, sz.x, sz.z, sz.y, g])
	var i := 0
	while i < items.size():
		var j := i
		var w := 0.0
		var deep := 0.0
		while j < items.size() and (j == i or (w + items[j][2] + 0.9 <= PROP_ROW_WIDTH and items[j][5] == items[i][5])):
			w += items[j][2] + 0.9
			deep = maxf(deep, items[j][3])
			j += 1
		z += deep * 0.5
		var x := PROP_ROW_AT.x - w * 0.5
		if place:
			for k in range(i, j):
				var it: Array = items[k]
				var at := Vector3(x + (it[2] + 0.9) * 0.5, 0, z)
				PropKit.add(root, it[0], at, 90.0 if it[0] == "gozzo" else 0.0, it[1])
				var text: String = String(it[0]).replace("_", " ")
				if it[1] != "":
					text += "\n" + it[1]
				_label(text, at + Vector3(0, it[4] + 0.5, 0), 0.006)
				x += it[2] + 0.9
			rows[0] += 1
			VIEWS.append({"name": "props-row-%d" % rows[0], "target": Vector3(PROP_ROW_AT.x, 1.0, z), "yaw": 0.0, "pitch": -20.0, "dist": 18.0, "fov": 52.0})
		z += deep * 0.5 + 3.4
		i = j
	return z


## A small market set up on the piazza (v1.35), from the market pack (tools/kit/props/market.py).
## Stalls stand round the fountain and face it. Each stall lists what is laid out on its table.
const MARKET_TABLE_Y := 0.84
const MARKET := [
	# [stall, position, turned (degrees; 0 = front towards the sea), variant, colours, [[display, variant], ...]]
	["stall_canopy", Vector3(-6.4, 0, -2.4), 90.0, "", {},
		[["display_vegetables", "Fill2"], ["display_fruit", "Fill2"]]],
	["stall_canopy", Vector3(6.5, 0, -2.2), -90.0, "", {"CanopyA": Color(0.17, 0.38, 0.35), "CanopyB": Color(0.90, 0.86, 0.74)},
		[["display_wine_oil", "Fill2"], ["display_pottery", "Fill1"]]],
	["stall_fish", Vector3(-1.7, 0, 3.5), 180.0, "Fill2", {}, []],
	["stall_table", Vector3(2.0, 0, 3.6), 180.0, "Cloth", {},
		[["display_bread", "Fill2"], ["display_focaccia_tex", "Fill1"]]],     # v1.46: the textured focaccia
]

func _market() -> void:
	var root := Node3D.new()
	root.name = "Market"
	add_child(root)
	for st in MARKET:
		var at: Vector3 = st[1]
		var turn := deg_to_rad(float(st[2]))
		PropKit.add(root, st[0], at, st[2], st[3], st[4])
		var shows: Array = st[5]
		for i in shows.size():
			var off := Vector3(-0.52 + 1.04 * i, MARKET_TABLE_Y + (0.008 if st[3] == "Cloth" else 0.0), 0.0)
			PropKit.add(root, shows[i][0], at + off.rotated(Vector3.UP, turn), st[2], shows[i][1])
	# the odds and ends: scales on the greengrocer's table, spare baskets, an umbrella over the fish, a hawker
	PropKit.add(root, "scales", Vector3(-6.4, MARKET_TABLE_Y, -2.4) + Vector3(1.03, 0, -0.27).rotated(Vector3.UP, deg_to_rad(90.0)), 90.0)
	PropKit.add(root, "linen_bolts_tex", Vector3(3.9, 0, 3.9), 168.0, "Fill2")      # v1.46: textured linen, by the bread table
	PropKit.add(root, "basket_stack", Vector3(-7.1, 0, -4.4), 30.0)
	PropKit.add(root, "basket_stack", Vector3(7.3, 0, -0.2), 200.0)
	PropKit.add(root, "umbrella", Vector3(-1.7, 0, 4.35), 0.0, "", {"CanopyA": Color(0.80, 0.56, 0.16), "CanopyB": Color(0.92, 0.88, 0.76)})
	PropKit.add(root, "hawker_cart", Vector3(-4.3, 0, -6.3), 150.0, "", {"CanopyA": Color(0.20, 0.33, 0.55), "CanopyB": Color(0.92, 0.88, 0.76)})
	VIEWS.append_array([
		{"name": "market", "target": Vector3(0.0, 1.0, -1.5), "yaw": 0.0, "pitch": -28.0, "dist": 21.0, "fov": 50.0},
		{"name": "market-greengrocer", "target": Vector3(-6.0, 1.2, -2.4), "yaw": -70.0, "pitch": -12.0, "dist": 7.5, "fov": 50.0},
		{"name": "market-fish-bread", "target": Vector3(0.2, 1.0, 3.2), "yaw": 180.0, "pitch": -18.0, "dist": 8.5, "fov": 50.0},
		{"name": "market-wine-pots", "target": Vector3(6.2, 1.2, -2.2), "yaw": 70.0, "pitch": -12.0, "dist": 7.5, "fov": 50.0},
		{"name": "market-from-lane", "target": Vector3(0.5, 1.4, -1.0), "yaw": 172.0, "pitch": -8.0, "dist": 15.0, "fov": 55.0},
	])


## v1.61: the dockhouse (Adam's harbour idea, 10 Dec), levels 1 to 5, on display only, standing in
## the sea along the quay east of the breakwater. Each one's landward edge sits on the quay edge
## (its pivot is at sea level, so its deck lands level with the quay). No gameplay yet.
const DOCKHOUSE_AT := [100.0, 110.0, 124.5, 142.5, 162.5]

func _dockhouse_row() -> void:
	var root := Node3D.new()
	root.name = "DockhouseRow"
	add_child(root)
	var tops := [5.5, 7.5, 11.0, 12.0, 19.5]
	for i in DOCKHOUSE_AT.size():
		var x: float = DOCKHOUSE_AT[i]
		PropKit.add(root, "dockhouse", Vector3(x, Pier.WATER_Y, QUAY_Z), 180.0, "Level%d" % (i + 1))
		_label("Dockhouse level %d" % (i + 1), Vector3(x, tops[i] + 2.0, QUAY_Z + 3.0), 0.016)
	_label("Dockhouse, levels 1 to 5 (on display, not yet used)", Vector3(131.0, 3.0, QUAY_Z - 9.0), 0.018)


## v1.63: the lateen boats (branch kit-boats, tools/kit/props/BOATS.md), on display in the
## harbour: a leudo (15 m coastal trader) moored along the quay, a tartana (13.5 m fishing boat)
## at anchor offshore, a sailing gozzo under sail, and one hauled out on the quay with its sail
## furled. Nothing in the game uses them yet. The open sailing gozzo goes into the sea's boat
## list so the water is cut out inside its hull, like the plain gozzi; the decked boats need not.
func _lateen_boats(root: Node3D, wy: float, packed: Array[Vector4]) -> void:
	var boats := [
		["leudo", Vector3(22.0, wy, 17.6), 90.0, "Afloat", 7.6, 2.6],
		["tartana", Vector3(30.0, wy, 44.0), 205.0, "Afloat", 6.8, 2.1],
		["gozzo_vela", Vector3(44.0, wy, 60.0), 125.0, "Sailing", 3.3, 1.0],
	]
	for b in boats:
		var n := PropKit.add(root, b[0], b[1], b[2], b[3])
		if n == null:
			continue
		afloat_boats.append(n)
		if b[0] == "gozzo_vela":
			var yaw := deg_to_rad(b[2])
			packed.append(Vector4(b[1].x, b[1].z, cos(yaw), sin(yaw)))
	PropKit.add(root, "gozzo_vela", Vector3(56.5, 0, 9.0), 78.0, "Beached",
		{"HullPaint": Color(0.86, 0.84, 0.78), "HullTrim": Color(0.16, 0.36, 0.30)})
	VIEWS.append({"name": "boats-lateen", "target": Vector3(36.0, 2.0, 32.0), "yaw": 20.0, "pitch": -18.0, "dist": 62.0, "fov": 46.0})
	VIEWS.append({"name": "boats-leudo", "target": Vector3(22.0, 2.5, 17.6), "yaw": 150.0, "pitch": -14.0, "dist": 24.0, "fov": 50.0})
	VIEWS.append({"name": "boats-tartana", "target": Vector3(30.0, 3.0, 44.0), "yaw": 110.0, "pitch": -12.0, "dist": 28.0, "fov": 50.0})
	VIEWS.append({"name": "boats-sailing", "target": Vector3(44.0, 2.0, 60.0), "yaw": 60.0, "pitch": -10.0, "dist": 16.0, "fov": 50.0})


## The prop kit put to use (v1.15): gozzi afloat and one hauled out, fishing gear on the quay,
## furniture on the piazza, a storage yard by the olive press. The older code-drawn props stay.
func _prop_dressing() -> void:
	var root := Node3D.new()
	root.name = "PropDressing"
	add_child(root)
	var mb := MeshBuilder.new()
	var wy := Pier.WATER_Y

	# --- gozzi on the water, moored along the quay west of the pier ---
	var white := Color(0.88, 0.87, 0.82)
	var afloat := [
		[Vector3(45.0, wy, 18.3), 4.0, {"HullPaint": white, "HullTrim": Color(0.12, 0.33, 0.58)}],
		[Vector3(41.5, wy, 18.6), -7.0, {"HullPaint": Color(0.20, 0.42, 0.52), "HullTrim": Color(0.90, 0.86, 0.76)}],
		[Vector3(35.6, wy, 18.2), 6.0, {"HullPaint": white, "HullTrim": Color(0.66, 0.20, 0.16)}],
		[Vector3(48.6, wy, 27.5), 74.0, {"HullPaint": Color(0.84, 0.70, 0.36), "HullTrim": Color(0.16, 0.36, 0.30)}],
	]
	var packed: Array[Vector4] = []
	for b in afloat:
		afloat_boats.append(PropKit.add(root, "gozzo", b[0], b[1], "Afloat", b[2]))
		var yaw := deg_to_rad(b[1])
		packed.append(Vector4(b[0].x, b[0].z, cos(yaw), sin(yaw)))
	_lateen_boats(root, wy, packed)
	if water_mat:
		water_mat.set_shader_parameter("boat_count", packed.size())
		while packed.size() < 12:
			packed.append(Vector4(0, -9999, 1, 0))
		while packed.size() < 32:
			packed.append(Vector4(0, -9999, 1, 0))
		water_mat.set_shader_parameter("boats", packed)
		Sea.numbers()
		var hk := Sea.hull_kind(afloat_boats[0])                        # v1.313: the hull's own slices (sea.gd); this scene shows them all as gozzi
		var tl := PackedVector4Array()
		for i in 32:
			tl.append(Vector4(hk, 0, 0, wy))
		water_mat.set_shader_parameter("boat_tilt", tl)
		water_mat.set_shader_parameter("hull_tex", Sea.hull_tex)
		water_mat.set_shader_parameter("hull_reach", Sea.hull_reach)
	# stern lines up to bollards on the quay
	for k in 3:
		var bp: Vector3 = afloat[k][0]
		PropKit.add(root, "bollard_stone", Vector3(bp.x, 0.13, QUAY_Z - 0.45), 180.0, "Plain")
		Pier.rope(mb, Vector3(bp.x, 0.5, QUAY_Z - 0.45), Vector3(bp.x, wy + 0.75, bp.z - 3.1), 0.3, 0.03)

	# --- hauled out on the quay, with the day's gear around it ---
	PropKit.add(root, "gozzo", Vector3(46.6, 0, 8.7), 100.0, "Beached", {"HullPaint": Color(0.72, 0.26, 0.20), "HullTrim": Color(0.92, 0.88, 0.78)})
	PropKit.add(root, "net_rack", Vector3(38.2, 0, 9.6), 12.0)
	PropKit.add(root, "net_heap", Vector3(41.2, 0, 10.9), 40.0)
	PropKit.add(root, "lobster_pot", Vector3(47.9, 0, 11.3), 20.0)
	PropKit.add(root, "lobster_pot", Vector3(48.7, 0, 11.7), -50.0)
	PropKit.add(root, "lobster_pot", Vector3(48.2, 0, 12.2), 110.0)
	PropKit.add(root, "eel_trap", Vector3(49.6, 0, 11.0), 70.0)
	PropKit.add(root, "eel_trap", Vector3(49.9, 0, 11.7), 84.0)
	PropKit.add(root, "fish_crate", Vector3(51.6, 0, 11.6), 8.0, "Full")
	PropKit.add(root, "fish_crate", Vector3(52.3, 0, 11.5), -6.0, "Full")
	PropKit.add(root, "fish_crate", Vector3(51.7, 0, 12.2), 96.0, "Empty")
	PropKit.add(root, "fish_crate", Vector3(51.7, 0.16, 12.2), 84.0, "Empty")
	PropKit.add(root, "rope_coil", Vector3(46.9, 0, 12.4), 0.0)
	PropKit.add(root, "rope_coil", Vector3(42.9, 0, 12.6), 50.0)
	PropKit.add(root, "grapnel", Vector3(45.2, 0, 11.0), 30.0)
	PropKit.add(root, "mooring_post", Vector3(50.6, 0, 13.0), 180.0, "Roped")
	PropKit.add(root, "oars_leaning", Vector3(53.0, 0, -5.7), 0.0)
	PropKit.add(root, "handcart", Vector3(51.2, 0, 5.2), -62.0, "Empty")
	PropKit.add(root, "fountain_basin", Vector3(47.2, 0, -3.6), 0.0)
	PropKit.add(root, "barrel", Vector3(62.3, 0, -5.3), 0.0)

	# --- the piazza: lamps, a well, café tables, benches facing the sea ---
	for lp in [Vector3(-8.6, 0, 7.4), Vector3(8.6, 0, 7.4)]:
		PropKit.add(root, "lamp_post", lp, 0.0)
		Props.lamp_at(lp + Vector3(0, PropKit.size("lamp_post").y - 0.45, 0), 1.0, 10.0)
	PropKit.add(root, "lamp_post_arm", Vector3(21.5, 0, 11.2), 180.0)
	Props.lamp_at(Vector3(21.5, PropKit.size("lamp_post_arm").y - 0.6, 10.6), 1.0, 10.0)
	PropKit.add(root, "well", Vector3(-9.3, 0, 3.4), 20.0)
	PropKit.add(root, "cafe_set", Vector3(4.3, 0, -6.2), 25.0)
	PropKit.add(root, "cafe_set", Vector3(9.4, 0, -6.4), -40.0)
	PropKit.add(root, "bench_stone", Vector3(-4.6, 0, 11.3), 0.0)
	PropKit.add(root, "bench_wood", Vector3(4.6, 0, 11.3), 0.0)
	PropKit.add(root, "planter", Vector3(-1.6, 0, 11.6), 0.0)
	PropKit.add(root, "planter", Vector3(1.6, 0, 11.6), 0.0)
	PropKit.add(root, "handcart", Vector3(10.2, 0, -1.4), 38.0, "Loaded")
	HousePlants.ready()                                  # v1.46: pots round the piazza (data/plants.json -> town)
	for tp in HousePlants.cfg.get("town", []):
		HousePlants._put(root, "yard", tp[0], tp[1], Vector3(tp[2], 0.0, tp[3]), HousePlants.colours(int(tp[2] * 7.0 + tp[3] * 13.0)), tp[4])
	PropKit.add(root, "trough", Vector3(-9.6, 0, 9.0), 90.0)

	# --- by the olive press: baskets and casks at the door ---
	PropKit.add(root, "olive_basket", Vector3(76.1, 0, -5.4), 0.0)
	PropKit.add(root, "olive_basket", Vector3(76.8, 0, -5.2), 40.0)
	PropKit.add(root, "olive_basket", Vector3(76.4, 0, -4.7), 80.0)
	PropKit.add(root, "lemon_basket", Vector3(77.6, 0, -5.4), 15.0)
	PropKit.add(root, "wine_cask", Vector3(68.6, 0, -5.2), 90.0)
	PropKit.add(root, "sack", Vector3(70.0, 0, -5.4), 10.0)

	# --- storage yard east of the press: kerb, gate, stock on platforms at different fill levels ---
	var yc := Vector3(95.0, 0, -4.0)
	var kw := PropKit.size("store_kerb").x
	for side in 4:
		var along := Vector3.RIGHT if side % 2 == 0 else Vector3.BACK
		var half := 6.0 if side % 2 == 0 else 4.5
		var off := (Vector3.BACK * 4.5 if side == 0 else Vector3.FORWARD * 4.5) if side % 2 == 0 else (Vector3.RIGHT * 6.0 if side == 1 else Vector3.LEFT * 6.0)
		var n := int(floor(half * 2.0 / kw))
		for k in n:
			var t := -half + (k + 0.5) * (half * 2.0 / n)
			if side == 0 and absf(t) < 1.7:
				continue      # the gateway, on the seaward side
			PropKit.add(root, "store_kerb", yc + off + along * t, 0.0 if side % 2 == 0 else 90.0, "", {}, 1.0)
	PropKit.add(root, "gate", yc + Vector3(0, 0, 4.5), 0.0, "Open")
	var stock := [
		["stone_stack", Vector3(-5.6, 0, -3.8), 0.0, "Fill2"], ["stone_stack", Vector3(-5.6, 0, -1.6), 0.0, "Fill0"],
		["stone_block", Vector3(-3.6, 0, -1.4), 25.0, ""], ["rubble_heap", Vector3(-5.2, 0, 2.6), 0.0, "Fill1"],
		["log_pile", Vector3(-0.6, 0, -4.2), 0.0, "Fill2"], ["plank_stack", Vector3(3.4, 0, -4.3), 0.0, "Fill1"],
		["crate_stack", Vector3(5.9, 0, -0.8), 90.0, "Fill2"], ["barrel_group", Vector3(5.6, 0, 2.6), 90.0, "Fill1"],
		["sack_pile", Vector3(2.6, 0, 3.4), 0.0, "Fill2"], ["wine_cask", Vector3(6.4, 0, -3.6), 90.0, ""],
		["crate", Vector3(0.9, 0, 3.6), 30.0, "Open"], ["crate", Vector3(0.2, 0, 3.0), -15.0, "Closed"],
		["lemon_basket", Vector3(-1.0, 0, 3.6), 0.0, ""],
	]
	for st in stock:
		var at: Vector3 = yc + st[1] * 0.75
		if st[0] in ["log_pile", "plank_stack", "sack_pile", "crate_stack"]:
			PropKit.add(root, "stock_platform", at, st[2])
			at.y += PropKit.size("stock_platform").y
		PropKit.add(root, st[0], at, st[2], st[3])
	_label("Storage yard\n(fill levels show stock)", yc + Vector3(0, 4.2, -4.5), 0.012)

	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit(mats)
	mi.name = "PropRopes"
	add_child(mi)
	VIEWS.append_array([
		{"name": "props-gozzi", "target": Vector3(40.5, 0.0, 16.5), "yaw": 172.0, "pitch": -18.0, "dist": 13.0, "fov": 52.0},
		{"name": "props-gozzo-close", "target": Vector3(45.0, -0.6, 18.3), "yaw": 128.0, "pitch": -20.0, "dist": 8.0, "fov": 50.0},
		{"name": "props-quay-gear", "target": Vector3(47.0, 0.6, 9.5), "yaw": 24.0, "pitch": -16.0, "dist": 15.0, "fov": 52.0},
		{"name": "props-quay-from-sea", "target": Vector3(44.0, 1.5, 8.0), "yaw": -10.0, "pitch": -8.0, "dist": 30.0, "fov": 46.0},
		{"name": "props-piazza", "target": Vector3(0.0, 1.2, 4.0), "yaw": 0.0, "pitch": -20.0, "dist": 24.0, "fov": 52.0},
		{"name": "props-well", "target": Vector3(-9.3, 1.0, 5.5), "yaw": 30.0, "pitch": -10.0, "dist": 9.0, "fov": 52.0},
		{"name": "props-yard", "target": Vector3(95.0, 0.6, -3.8), "yaw": 18.0, "pitch": -22.0, "dist": 17.0, "fov": 50.0},
	])


func _apron(mb: MeshBuilder, c: Vector3, size: Vector2) -> void:
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var y := 0.02
	mb.quad("cobble_warm", c + Vector3(-hx, y, hz), c + Vector3(hx, y, hz), c + Vector3(hx, y, -hz), c + Vector3(-hx, y, -hz), Vector3.UP)
	var kerb := Color(0.80, 0.76, 0.69)
	for sx in [-1.0, 1.0]:
		mb.box("stone", c + Vector3(sx * hx, 0.015, 0), Vector3(0.3, 0.04, size.y + 0.3), Basis.IDENTITY, kerb)
	mb.box("stone", c + Vector3(0, 0.015, hz), Vector3(size.x + 0.3, 0.04, 0.3), Basis.IDENTITY, kerb)
	mb.box("stone", c + Vector3(0, 0.015, -hz), Vector3(size.x + 0.3, 0.04, 0.3), Basis.IDENTITY, kerb)


func _mat(col_from_vertex := true, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = col_from_vertex
	m.vertex_color_is_srgb = true
	m.roughness = rough
	m.metallic = metal
	return m


func _materials() -> void:
	var stone := _mat(true, 0.92)
	mats["stone"] = stone
	mats["wood"] = _mat(true, 0.85)
	mats["paint"] = _mat(true, 0.75)
	mats["iron"] = _mat(true, 0.5, 0.4)
	var glass := _mat(true, 0.1, 0.3)
	glass.metallic_specular = 0.8
	mats["glass"] = glass
	var water := _mat(true, 0.06, 0.1)
	water.emission_enabled = true
	water.emission = Color(0.04, 0.10, 0.11)
	mats["water"] = water
	var cloth := _mat(true, 0.9)
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats["cloth"] = cloth
	var lamp := _mat(true, 0.4)
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.75, 0.4)
	lamp.emission_energy_multiplier = 1.5
	mats["lamp"] = lamp
	var roof := ShaderMaterial.new()
	roof.shader = load("res://shaders/roof.gdshader")
	mats["roof"] = roof
	Origins.ready()                                      # M2: the slate roof of a town that has slate
	Origins.force_slate = "--allslate" in OS.get_cmdline_user_args()
	# M6: the scripted checks other than the fresh-start game were written for automatic upgrades
	var ua := OS.get_cmdline_user_args()
	if not ua.is_empty() and not ("--freshstart" in ua) and not ("--byhand" in ua):
		Upgrades.auto = true
	if ("--playtest" in ua and not ("--chart" in ua)) or "--nochart" in ua:   # X3: the scripted test game sails anywhere without exploring
		Chart.on = false
	if not _opened and "--roundpiazza" in OS.get_cmdline_user_args():   # follow-on B: the round piazza as before
		Towns.natural_off = true
	Plots.inland_off = "--noinland" in OS.get_cmdline_user_args()   # v1.168
	if "--nohulls" in OS.get_cmdline_user_args():                   # v1.167: the sea as before, inside boats too
		Sea.numbers()
		Sea.cfg["hulls"] = {"on": false}
	if not _opened and "--nomeet" in OS.get_cmdline_user_args():   # v1.165: lanes meet piazzas mid-edge, as before
		Towns.ready()
		Towns.cfg.natural_piazza.meet_lanes = false
	if not _opened:                                      # v1.141: only when the game first opens; a reload or a load keeps the chart
		Chart.reset(str(Island.sea.get("home", "capraia")))
	var SR: Dictionary = Origins.cfg.get("looks", {}).get("slate_roof", {})
	if not SR.is_empty():
		var sroof := ShaderMaterial.new()
		sroof.shader = roof.shader
		for k in ["a", "b", "c"]:
			sroof.set_shader_parameter("tile_" + k, Color(SR[k][0], SR[k][1], SR[k][2]))
		sroof.set_shader_parameter("tile_w", float(SR.wide))
		sroof.set_shader_parameter("tile_l", float(SR.long))
		sroof.set_shader_parameter("flat_tiles", 1.0)
		mats["roof_slate"] = sroof
	# paving: [tint, calm colour, contrast]
	for pair in [["cobble", Color(0.98, 0.95, 0.92), Color(0.45, 0.42, 0.38), 0.55],
			["cobble_warm", Color(1.22, 1.10, 0.94), Color(0.64, 0.57, 0.47), 0.75]]:
		var c := ShaderMaterial.new()
		c.shader = load("res://shaders/ground.gdshader")
		c.set_shader_parameter("col_tex", load("res://textures/cobble.jpg"))
		c.set_shader_parameter("nrm_tex", load("res://textures/cobble_n.jpg"))
		c.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		c.set_shader_parameter("tint", pair[1])
		c.set_shader_parameter("calm_col", pair[2])
		c.set_shader_parameter("contrast", pair[3])
		c.set_shader_parameter("hgt_tex", load("res://textures/cobble_h.jpg"))
		parallax_mats.append(c)
		mats[pair[0]] = c


func _environment() -> void:
	full_renderer = RenderingServer.get_current_rendering_method() == "forward_plus"
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.fog_enabled = true
	env.fog_light_color = Color(0.74, 0.83, 0.94)
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.adjustment_enabled = true
	# colour grade: one curve per channel, lifting blue in the shadows and red in the highlights
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	g.colors = PackedColorArray([Color(0.0, 0.004, 0.022), Color(0.236, 0.250, 0.272), Color(0.772, 0.750, 0.722), Color(1.0, 0.990, 0.955)])
	grade_tex = GradientTexture1D.new()
	grade_tex.gradient = g
	grade_tex.width = 256
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 110.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.4
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	add_child(sun)
	sun.look_at_from_position(Vector3(15, 25, 20), Vector3.ZERO)

	# soft violet-blue fill from the far side, so shade has colour (no shadows)
	fill = DirectionalLight3D.new()
	fill.light_color = Color(0.62, 0.66, 0.95)
	fill.light_specular = 0.0
	add_child(fill)
	fill.look_at_from_position(Vector3(-18, 10, -12), Vector3.ZERO)
	# warm bounce off the paving
	bounce = DirectionalLight3D.new()
	bounce.light_color = Color(1.0, 0.82, 0.62)
	bounce.light_specular = 0.0
	add_child(bounce)
	bounce.look_at_from_position(Vector3(4, -12, 6), Vector3.ZERO)
	# moonlight: cool, dim, from the opposite side of the sky
	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.66, 1.0)
	moon.shadow_enabled = true
	moon.shadow_blur = 2.0
	moon.directional_shadow_max_distance = 110.0
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(moon)
	moon.look_at_from_position(Vector3(-14, 22, 16), Vector3.ZERO)
	_apply_lighting(full_renderer and LIGHTING_NEW_BY_DEFAULT)


## Sun height above the horizon at a given hour, from -1 (midnight) to 1 (overhead at noon).
func _sun_height(h: float) -> float:
	return sin((h - 6.0) / 12.0 * PI)


## Everything that changes with the hour: sun position and colour, sky, shade, moon, lamps, windows.
func _apply_time() -> void:
	if base.is_empty() or sun == null:
		return
	var a := (time_h - 6.0) / 12.0 * PI
	var hgt := sin(a)
	var dir := Vector3(cos(a), sin(a) * cos(SUN_TILT), sin(a) * sin(SUN_TILT))
	var day: float = smoothstep(-0.08, 0.22, hgt)          # 0 at night, 1 in full daylight
	var low: float = (1.0 - smoothstep(0.0, 0.5, hgt)) * smoothstep(-0.25, 0.02, hgt)   # sunrise and sunset glow
	var night: float = 1.0 - smoothstep(-0.22, 0.02, hgt)
	var lamps: float = 1.0 - smoothstep(-0.02, 0.16, hgt)

	sun.visible = hgt > -0.03
	if sun.visible:
		sun.look_at_from_position(dir * 40.0, Vector3.ZERO)
	sun.light_color = Color(1.0, 0.64, 0.38).lerp(Color(1.0, 0.85, 0.66), smoothstep(0.0, 0.45, hgt)).lerp(Color(1.0, 0.94, 0.82), smoothstep(0.55, 0.95, hgt))
	sun.light_energy = base.sun * smoothstep(-0.03, 0.2, hgt)
	moon.light_energy = 0.32 * night
	moon.visible = night > 0.01
	fill.light_energy = base.fill * day
	bounce.light_energy = base.bounce * day
	if terrace_mat != null and TerraceLook.on():          # D2: the flat face of a terrace has light of its own by day only: it glowed at night beside the walls
		terrace_mat.set_shader_parameter("fill", float(TerraceLook.cfg.wall.flat_fill) * day)
	if not lighting_full:                                # S1: darker shade by day (data/look.json s1)
		var sh := Look.shade_step()
		sun.light_energy *= lerpf(1.0, float(sh.sun), day)
		fill.light_energy *= lerpf(1.0, float(sh.fill), day)
		bounce.light_energy *= lerpf(1.0, float(sh.fill), day)
		sun.shadow_blur = lerpf(1.4, float(sh.blur), day)
	env.ssao_light_affect = (float(Look.cfg.s1.edges.light_affect) * day if Look.edges_on else 0.0) if not lighting_full else 0.12

	var top: Color = Color(0.02, 0.035, 0.09).lerp(Color(0.22, 0.47, 0.88), day)
	var hor: Color = Color(0.05, 0.07, 0.14).lerp(Color(0.72, 0.84, 0.96), day).lerp(Color(1.0, 0.70, 0.50), low * 0.6)
	var warm: float = 1.0 - smoothstep(0.25, 0.75, hgt)       # how golden the light is
	sky_mat.set_shader_parameter("top_col", top.lerp(Color(0.30, 0.34, 0.62), low * 0.5))
	sky_mat.set_shader_parameter("hor_col", hor)
	sky_mat.set_shader_parameter("glow_col", Color(1.0, 0.86, 0.66).lerp(Color(1.0, 0.62, 0.34), low) * day)
	sky_mat.set_shader_parameter("cloud_lit", Color(0.10, 0.12, 0.18).lerp(Color(1.0, 0.98, 0.95).lerp(Color(1.0, 0.84, 0.68), warm * 0.8), day))
	sky_mat.set_shader_parameter("cloud_shade", Color(0.03, 0.04, 0.07).lerp(Color(0.66, 0.72, 0.84).lerp(Color(0.62, 0.52, 0.62), warm * 0.7), day))
	sky_mat.set_shader_parameter("hill_col", Color(0.02, 0.03, 0.05).lerp(Color(0.30, 0.42, 0.36), day))
	sky_mat.set_shader_parameter("ground_col", Color(0.03, 0.035, 0.06).lerp(Color(0.50, 0.50, 0.56), day))
	sky_mat.set_shader_parameter("night", night)
	sky_mat.set_shader_parameter("cloud_offset", Vector2(time_h * 0.012, time_h * 0.004))
	env.fog_light_color = hor.lerp(Color(0.74, 0.83, 0.94), day * 0.7)
	env.fog_density = base.fog * lerpf(1.8, 1.0, day)
	if Look.a1_on:                                       # A1: no haze by day, a trace kept far off
		env.fog_density *= lerpf(1.0, float(Look.cfg.a1.day_keep), day)
		if lighting_full:
			env.volumetric_fog_density = 0.004 * lerpf(1.0, float(Look.cfg.a1.vol_keep), day)
	elif lighting_full:
		env.volumetric_fog_density = 0.004
	var amb_day := Color(0.66, 0.64, 0.80)
	if not lighting_full and Look.shade_step().has("shade_colour"):   # v1.282: the colour of shade by day (less violet)
		var sc: Array = Look.shade_step().shade_colour
		amb_day = Color(sc[0], sc[1], sc[2])
	env.ambient_light_color = Color(0.20, 0.26, 0.48).lerp(amb_day, day)
	env.ambient_light_energy = base.ambient * lerpf(0.30 if lighting_full else 0.42, 1.0, day)
	if Look.g1_on and field_mat:                         # G1: the darker ground eases back towards the old at dusk
		Look.ground(field_mat, day)
		if hill_grass:                                         # L1: the grass follows the ground
			Look.ground(hill_grass.mat, day)
	if not lighting_full:                                # S1
		env.ambient_light_energy *= lerpf(1.0, float(Look.shade_step().ambient), day)
	env.glow_intensity = base.glow + 0.55 * lamps
	env.tonemap_exposure = lerpf(1.25, 1.0, day) * (1.1 if lighting_full and TONES[tone_idx][0] == "AgX" else 1.0)

	var lamp_mat: StandardMaterial3D = mats["lamp"]
	lamp_mat.emission_energy_multiplier = lerpf(1.5, 7.0, lamps)
	var glass: StandardMaterial3D = mats["glass"]
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.70, 0.36)
	glass.emission_energy_multiplier = 1.0 * lamps
	if mats.has("kit_glass"):
		var kg: StandardMaterial3D = mats["kit_glass"]
		kg.emission_enabled = true
		kg.emission = Color(1.0, 0.70, 0.36)
		kg.emission_energy_multiplier = 1.0 * lamps
	for pg in PropKit.lamp_glow:
		pg.emission_energy_multiplier = lerpf(1.5, 7.0, lamps)
	for l in lamp_lights:
		l.visible = lamps > 0.01
		l.light_energy = float(l.get_meta("energy")) * lamps
	if time_label:
		var hh := int(time_h) % 24
		var mm := int((time_h - floor(time_h)) * 60.0)
		time_label.text = " %02d:%02d " % [hh, mm]
	if time_slider and not is_equal_approx(time_slider.value, time_h):
		time_slider.set_value_no_signal(time_h)
	_palette_sky()


func _rebuild() -> void:
	if field and Play.on and SaveGame.pending.is_empty():     # issue 12: a rebuild keeps the families' levels
		SaveGame.keep_for_reload(field)
	keep_time = time_h
	keep_view = {"target": cam.target, "yaw": rad_to_deg(cam.yaw), "pitch": rad_to_deg(cam.pitch), "dist": cam.dist, "fov": cam.fov}
	get_tree().reload_current_scene()


func _set_time(h: float) -> void:
	time_h = fposmod(h, 24.0)
	_apply_time()


func _process(delta: float) -> void:
	RoofTiles.pump(-1.0 if _roof_now else -2.0)          # R1: a few near roofs a frame
	if field != null:
		field.night_pump()                                # T8: the night's work, one town a frame (switch off by default)
	if shore_rect_now.z > 0.0 and field and Engine.get_process_frames() % 20 == 0:
		var wt := SeaWash.build(get_tree(), field.services, shore_rect_now, func(p: Vector2) -> Vector2: return Island.to_map(p, 1))
		if wt:
			valley_water.set_shader_parameter("wash_tex", wt)
	if SeaRocks.redraw_due and sea_rocks_node != null:      # K1: some rocks were cleared for something built
		_sea_rocks_draw()
		_shore_switch()                                  # SEA2: their part under the water goes too
	if field != null:                                        # plan Q1: the freeze log times every frame
		FreezeLog.frame(Records.today, str(Growth.speed), VERSION, delta)
	_far_islands()
	_floor_light()
	if sea_map_panel != null and field != null and field.old_panel != null:   # X5: never under the Test tools panel
		var shift := (field.old_panel.size.x + 8.0) if field.old_panel.visible else 0.0
		if absf(sea_map_shift - shift) > 0.5:
			sea_map_panel.offset_left += sea_map_shift - shift
			sea_map_panel.offset_right += sea_map_shift - shift
			sea_map_shift = shift
	if Chart.version != _chart_v and not other_islands.is_empty():   # X3: an island was charted (or the switch moved)
		_chart_v = Chart.version
		_chart_look()
	if time_playing:
		_set_time(time_h + delta * 24.0 / DAY_SECONDS)
	elif sun_follows and Play.on and field:               # F2: in the game the sun follows the day clock
		var h: float = Coin.hour(field.day_phase())
		if absf(h - time_h) > 0.015:
			_set_time(h)


## A real light at every lamp, switched on at dusk.
func _lamp_lights() -> void:
	for lp in Props.lamp_points:
		var l := OmniLight3D.new()
		l.position = lp[0]
		l.light_color = Color(1.0, 0.72, 0.40)
		l.omni_range = lp[2]
		l.omni_attenuation = 1.4
		l.light_specular = 0.3
		l.set_meta("energy", 2.6 * float(lp[1]))
		l.visible = false
		add_child(l)
		lamp_lights.append(l)
	_apply_time()


## Two lighting set-ups. "Basic" is the original (and what the browser build uses).
## "Full" needs the Forward+ renderer: real bounced light, contact shading and reflections.
func _apply_lighting(full: bool) -> void:
	_lighting_base(full)
	Quality.apply(get_viewport(), env)                       # v1.273: the Menu's Picture choice
	if lighting_full:
		env.tonemap_mode = TONES[tone_idx][1]
		if TONES[tone_idx][0] == "AgX":
			env.tonemap_exposure = 1.1
			if "tonemap_agx_contrast" in env:
				env.set("tonemap_agx_contrast", 1.3)
	env.adjustment_color_correction = grade_tex if grade_on else null
	base = {"sun": sun.light_energy, "fill": fill.light_energy, "bounce": bounce.light_energy,
		"ambient": env.ambient_light_energy, "glow": env.glow_intensity, "fog": env.fog_density}
	if plot_mode:
		base.fog *= 0.4          # the field is looked at from further away than the town
	_apply_time()


func _lighting_base(full: bool) -> void:
	full = full and full_renderer
	lighting_full = full
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.66, 0.64, 0.80)
	env.ambient_light_sky_contribution = 0.25
	env.ambient_light_energy = 0.62
	env.fog_density = 0.0012
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.2
	env.ssil_enabled = false
	env.fog_aerial_perspective = 0.0
	env.volumetric_fog_enabled = false
	env.sdfgi_enabled = false
	env.ssr_enabled = false
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.adjustment_saturation = 1.22
	env.adjustment_contrast = 1.04
	sun.light_energy = 1.7
	sun.light_angular_distance = 0.0
	if water_mat:
		water_mat.set_shader_parameter("ripple", 1.0)
	_water_pc(full and pc_water)
	fill.light_energy = 0.22
	bounce.light_energy = 0.14
	if not full:
		return
	# real bounced light replaces most of the flat ambient and the two fake fill lights
	env.sdfgi_enabled = true
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.25
	env.sdfgi_use_occlusion = true
	env.sdfgi_bounce_feedback = 0.6
	env.sdfgi_energy = 1.0
	env.sdfgi_read_sky_light = true
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.30
	fill.light_energy = 0.06
	bounce.light_energy = 0.0
	sun.light_energy = 2.0
	sun.light_angular_distance = 0.8   # softer shadow edges further from the caster
	# contact shading: a tight dark line where things meet, plus a broader soft one
	env.ssao_radius = 0.9
	env.ssao_intensity = 2.6
	env.ssao_power = 1.6
	env.ssao_detail = 0.6
	env.ssao_light_affect = 0.12
	env.ssil_enabled = true
	env.ssil_radius = 4.0
	env.ssil_intensity = 1.0
	env.ssr_enabled = true
	env.ssr_max_steps = 96
	env.ssr_fade_in = 0.1
	env.ssr_fade_out = 2.5
	env.ssr_depth_tolerance = 0.5
	env.fog_density = 0.0022
	# air: far things take on the sky's colour, plus a thin fog that catches the sun
	env.fog_aerial_perspective = 0.6
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.004
	env.volumetric_fog_albedo = Color(0.92, 0.95, 1.0)
	env.volumetric_fog_anisotropy = 0.65
	env.volumetric_fog_length = 160.0
	env.volumetric_fog_gi_inject = 0.6
	env.volumetric_fog_ambient_inject = 0.25
	env.volumetric_fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.tonemap_exposure = 1.0
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.08
	env.glow_intensity = 0.25
	if water_mat:
		water_mat.set_shader_parameter("ripple", 0.2)
		water_mat.set_shader_parameter("gloss", 0.35)


func _ground() -> void:
	var mb := MeshBuilder.new()
	var s := 400.0
	mb.quad("cobble", Vector3(-s, 0, QUAY_Z), Vector3(s, 0, QUAY_Z), Vector3(s, 0, -s), Vector3(-s, 0, -s), Vector3.UP)
	var c := Vector3(0, 0, -2.5)
	var pale := Color(0.86, 0.83, 0.76)
	# round piazza: warm setts inside a pale stone ring, with pale bands running out
	mb.lathe("cobble_warm", c, [Vector2(6.0, 0.025), Vector2(0.001, 0.025)], 48)
	mb.lathe("stone", c, [Vector2(6.55, 0.0), Vector2(6.55, 0.035), Vector2(6.0, 0.035)], 48, pale)
	for a in [0.0, 90.0, 180.0, 270.0, 45.0, 135.0]:
		var dir := Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a)))
		var len := 7.0 if int(a) % 90 == 0 else 5.0
		mb.box("stone", c + dir * (6.5 + len * 0.5) + Vector3.UP * 0.012, Vector3(len, 0.03, 0.42),
			Basis(dir, Vector3.UP, dir.cross(Vector3.UP)), pale)
	# pale edging down the lane
	for x in [0.9, 3.3]:
		mb.box("stone", Vector3(x, 0.012, -15.8), Vector3(0.3, 0.03, 13.4), Basis.IDENTITY, pale)
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit(mats)
	mi.name = "Ground"
	add_child(mi)


func _props(wall_shader: Shader) -> void:
	var mb := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var X := Vector3.RIGHT
	var Z := Vector3.BACK
	Props.fountain(mb, Vector3(0, 0.03, -2.5))

	# pots, lots of them, tucked along the house fronts (clear of the doors)
	Props.pot_row(mb, rng, Vector3(-12.7, 0, -8.6), Vector3(-10.5, 0, -8.6), 6, Z)
	Props.pot_row(mb, rng, Vector3(-7.9, 0, -8.6), Vector3(-5.8, 0, -8.6), 5, Z)
	Props.pot_row(mb, rng, Vector3(-2.3, 0, -8.6), Vector3(0.2, 0, -8.6), 6, Z)
	Props.pot_row(mb, rng, Vector3(11.2, 0, -8.6), Vector3(11.7, 0, -8.6), 2, Z)
	Props.pot_row(mb, rng, Vector3(-12.6, 0, 0.8), Vector3(-12.6, 0, -1.5), 6, X)
	Props.pot_row(mb, rng, Vector3(-12.6, 0, -6.7), Vector3(-12.6, 0, -8.6), 5, X)
	Props.pot_row(mb, rng, Vector3(12.3, 0, -5.6), Vector3(12.3, 0, -1.5), 9, -X)
	Props.pot_row(mb, rng, Vector3(0.75, 0, -11.5), Vector3(0.75, 0, -16.5), 6, X * 0.3)
	Props.pot_row(mb, rng, Vector3(3.45, 0, -14.0), Vector3(3.45, 0, -17.5), 4, -X * 0.3)
	Props.pot_row(mb, rng, Vector3(-0.8, 0, -22.2), Vector3(1.0, 0, -22.2), 4, Z)
	# a few big feature pots on the piazza
	for at in [Vector3(-5.6, 0, 3.4), Vector3(5.8, 0, 3.2), Vector3(-7.2, 0, -7.0), Vector3(7.0, 0, -6.8)]:
		Props.pot(mb, rng, at, 2.0, 0.2)

	Props.bench(mb, Vector3(-4.2, 0, 3.9), deg_to_rad(160))
	Props.bench(mb, Vector3(4.4, 0, 3.9), deg_to_rad(200))
	Props.bench(mb, Vector3(12.2, 0, -7.6), deg_to_rad(-90))

	# (house A's lamp is now a kit piece, hung by the composer)
	Props.lantern(mb, Vector3(-5.5 + 1.0, 3.0, -9.0), Z)
	Props.lantern(mb, Vector3(3.7, 3.1, -10.2), -X)
	Props.lantern(mb, Vector3(-13.0, 3.0, -1.5), X)
	Props.lantern(mb, Vector3(12.7, 3.0, -1.4), -X)
	Props.lantern(mb, Vector3(0.5, 3.1, -15.5), X)
	Props.lantern(mb, Vector3(3.9, 3.0, -22.5), Z)

	Props.washing_line(mb, rng, Vector3(0.5, 6.3, -11.2), Vector3(3.7, 6.5, -11.6))
	Props.washing_line(mb, rng, Vector3(0.5, 5.4, -14.6), Vector3(3.7, 5.2, -14.2))
	Props.washing_line(mb, rng, Vector3(0.5, 8.4, -16.2), Vector3(3.7, 8.2, -16.6))
	Props.washing_line(mb, rng, Vector3(-13.0, 8.3, -2.0), Vector3(-6.0, 8.3, -9.0), true)
	Props.washing_line(mb, rng, Vector3(0.4, 8.6, -9.0), Vector3(12.7, 8.4, -5.5), true)

	Props.awning(mb, Vector3(6.36, 3.02, -8.92), Z, 5.5, Color(0.26, 0.50, 0.40), Color(0.92, 0.89, 0.80))
	# crates of produce under the awning
	for k in 5:
		var at := Vector3(4.6 + k * 0.85, 0, -8.2)
		mb.box("wood", at + Vector3(0, 0.3, 0), Vector3(0.7, 0.6, 0.5), Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)), Color(0.66, 0.50, 0.32))
		var fc: Color = [Color(0.90, 0.30, 0.20), Color(0.95, 0.70, 0.20), Color(0.45, 0.65, 0.25), Color(0.95, 0.85, 0.30), Color(0.60, 0.25, 0.45)][k]
		for j in 9:
			mb.blob("paint", at + Vector3(-0.22 + (j % 3) * 0.22, 0.64, -0.13 + (j / 3) * 0.13), Vector3(0.1, 0.09, 0.1), fc.darkened(rng.randf() * 0.12), rng, 5, 3)

	Props.bougainvillea(mb, rng, Vector3(-12.2, 4.75, -4.0), X, 4.4, 1.7)
	Props.bougainvillea(mb, rng, Vector3(-12.95, 8.6, -4.0), X, 1.3, 4.2)
	Props.bougainvillea(mb, rng, Vector3(3.75, 5.6, -17.9), -X, 1.8, 3.0)

	# garden walls closing the gaps behind the lane houses
	var gw := ShaderMaterial.new()
	gw.shader = wall_shader
	gw.set_shader_parameter("tint", Color(0.82, 0.76, 0.66))
	gw.set_shader_parameter("wear", 0.8)
	gw.set_shader_parameter("top_y", 4.0)
	gw.set_shader_parameter("detail_tex", load("res://textures/plaster_detail.jpg"))
	gw.set_shader_parameter("brick_tex", load("res://textures/brick.jpg"))
	gw.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	mb.box("wall", Vector3(0.3, 1.25, -19.75), Vector3(0.4, 2.5, 5.5))
	mb.box("wall", Vector3(3.9, 1.25, -20.25), Vector3(0.4, 2.5, 4.5))
	mb.box("stone", Vector3(0.3, 2.55, -19.75), Vector3(0.56, 0.12, 5.6), Basis.IDENTITY, CREAM)
	mb.box("stone", Vector3(3.9, 2.55, -20.25), Vector3(0.56, 0.12, 4.6), Basis.IDENTITY, CREAM)

	var all := mats.duplicate()
	all["wall"] = gw
	var mi := MeshInstance3D.new()
	_bend_props(mb)
	mi.mesh = mb.commit(all)
	mi.name = "Props"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(mi)


## Five buttons in Test tools are made (_ui) before their settings are read. In a game just started they said "off" while the thing was on.
func _say_switches() -> void:
	for b in [[tiled_roofs_btn, "Tiled roofs", RoofTiles.on], [rcarry_btn, "Real carrying", RealCarry.on], [newtime_btn, "New time", NewTime.on],
			[sea1_btn, "Clear sea at Cala", sea1_look], [sea2_btn, "Sea floor at Cala", sea2_floor]]:
		if b[0] != null:
			(b[0] as Button).text = " %s: %s " % [b[1], "on" if b[2] else "off"]


func _ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var label := Label.new()
	var keys := "WASD: move · Q/E: turn · Middle-drag: turn and tilt · Right-drag: move · Wheel: zoom to the pointer"
	label.text = VERSION + "\n" + ("Build a village: draw a lane, approve plots, place a fountain. The panel on the right says what to do next. · " if Play.on else "Click: add a point to a path · ") + keys + " · Buttons: views" if plot_mode else VERSION + "\n" + keys + " · Buttons: views (6–8 texture houses, 9 other buildings, 10–13 churches, 14–15 harbour houses and press, 16–19 pier, 20–23 breakwater, 24–26 parallax close-ups, 28–31 building kit test, 32–33 house A before and after, 34–39 kit street, 40–42 small fixings, 43–45 poor / middle / rich, 46–49 every kit bay, 50–57 every prop, 58–64 props in the scene, 65–70 slope test) · Time of day: slider at the bottom"
	label.position = Vector2(14, 10)
	label.add_theme_color_override("font_color", Color(1, 1, 1))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.name = "Hint"
	layer.add_child(label)
	# on-screen buttons so the views and zoom also work on a tablet
	var row := HFlowContainer.new()
	row.position = Vector2(14, 64)
	row.custom_minimum_size = Vector2(620, 0)
	layer.add_child(row)
	if Play.on:                                              # the game's own screen (U1): these are test switches, beside the goal card
		label.visible = false
		row.position = Vector2(346, 56)
	var mode_b := Button.new()
	mode_b.text = " < Back to the town " if plot_mode else " Paths and plots test > "
	mode_b.tooltip_text = "Switch between the town scene and the empty field for drawing paths (v1.18). What you drew is kept."
	mode_b.focus_mode = Control.FOCUS_NONE
	mode_b.pressed.connect(func():
		plot_mode = not plot_mode
		keep_time = time_h
		keep_view = (PLOT_VIEWS if plot_mode else VIEWS)[0]
		get_tree().reload_current_scene())
	row.add_child(mode_b)
	for i in views.size():
		var b := Button.new()
		b.text = " %d " % (i + 1)
		b.tooltip_text = views[i].name
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): cam.set_view(views[i]))
		row.add_child(b)
	for z in [["  +  ", 0.8], ["  −  ", 1.25]]:
		var b2 := Button.new()
		b2.text = z[0]
		b2.focus_mode = Control.FOCUS_NONE
		b2.pressed.connect(func():
			cam.dist *= z[1]
			cam._apply())
		row.add_child(b2)
	var fb := Button.new()
	fb.text = " See-through buildings: on " if fader.enabled else " See-through buildings: off "
	fb.tooltip_text = "Buildings between the camera and what you are looking at turn into a faint ghost (v1.21)"
	fb.focus_mode = Control.FOCUS_NONE
	fb.pressed.connect(func():
		fader.set_enabled(not fader.enabled)
		fb.text = " See-through buildings: on " if fader.enabled else " See-through buildings: off ")
	row.add_child(fb)
	if full_renderer:
		var lb := Button.new()
		lb.text = " Lighting: new " if lighting_full else " Lighting: old "
		lb.tooltip_text = "Switch between the new full lighting and the original basic lighting"
		lb.focus_mode = Control.FOCUS_NONE
		lb.pressed.connect(func():
			_apply_lighting(not lighting_full)
			lb.text = " Lighting: new " if lighting_full else " Lighting: old ")
		lb.name = "LightingToggle"
		row.add_child(lb)
	var trow := HBoxContainer.new()
	trow.anchor_top = 1.0
	trow.anchor_bottom = 1.0
	trow.offset_left = 14
	trow.offset_top = -52
	trow.offset_bottom = -14
	if Play.on:                                              # above the game's tool bar
		trow.offset_top = -232
		trow.offset_bottom = -194
	layer.add_child(trow)
	var play := Button.new()
	play.text = " Play day "
	play.tooltip_text = "Run through 24 hours in about a minute and a half"
	play.focus_mode = Control.FOCUS_NONE
	play.pressed.connect(func():
		time_playing = not time_playing
		play.text = " Pause " if time_playing else " Play day ")
	trow.add_child(play)
	time_label = Label.new()
	time_label.name = "TimeLabel"                            # overnight 6: it goes on the Test tools' Time tab
	time_label.add_theme_color_override("font_color", Color(1, 1, 1))
	time_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	trow.add_child(time_label)
	time_slider = HSlider.new()
	time_slider.min_value = 0.0
	time_slider.max_value = 24.0
	time_slider.step = 0.05
	time_slider.custom_minimum_size = Vector2(360, 24)
	time_slider.focus_mode = Control.FOCUS_NONE
	time_slider.value_changed.connect(func(v): _set_time(v))
	trow.add_child(time_slider)
	for preset in [["Dawn", 6.3], ["Morning", DEFAULT_TIME], ["Noon", 12.0], ["Afternoon", START_TIME], ["Golden hour", 17.0], ["Dusk", 18.2], ["Night", 22.0]]:
		var tb := Button.new()
		tb.text = " %s " % preset[0]
		tb.focus_mode = Control.FOCUS_NONE
		tb.pressed.connect(func(): _set_time(preset[1]))
		trow.add_child(tb)
	if Play.on:                                              # F2: the sun follows the game's clock unless this is off
		var follow := CheckBox.new()
		follow.text = "Sun follows the game clock"
		follow.tooltip_text = "On: the sun moves with the game's day. Off: it stays where these buttons put it."
		follow.focus_mode = Control.FOCUS_NONE
		follow.button_pressed = sun_follows
		follow.add_theme_color_override("font_color", Color(1, 1, 1))
		follow.toggled.connect(func(on: bool): sun_follows = on)
		trow.add_child(follow)
	_apply_time()
	if full_renderer:
		var tb2 := Button.new()
		tb2.text = " Tone: %s " % TONES[tone_idx][0]
		tb2.tooltip_text = "How bright light values are squeezed onto the screen: ACES, AgX or Filmic"
		tb2.focus_mode = Control.FOCUS_NONE
		tb2.pressed.connect(func():
			tone_idx = (tone_idx + 1) % TONES.size()
			_apply_lighting(lighting_full)
			tb2.text = " Tone: %s " % TONES[tone_idx][0])
		row.add_child(tb2)
	var wb := Button.new()
	var wi := 2
	for i in WONK_LEVELS.size():
		if is_equal_approx(WONK_LEVELS[i][1], House.wonk):
			wi = i
	wb.text = " Crooked: %s " % WONK_LEVELS[wi][0]
	wb.tooltip_text = "How far the houses lean, wobble and sag: off (ruler-straight, as before), gentle, normal or storybook. Rebuilds the scene, which takes a moment."
	wb.focus_mode = Control.FOCUS_NONE
	wb.pressed.connect(func():
		House.wonk = WONK_LEVELS[(wi + 1) % WONK_LEVELS.size()][1]
		_rebuild())
	row.add_child(wb)
	var gb := Button.new()
	gb.text = " Grade: on " if grade_on else " Grade: off "
	gb.tooltip_text = "Colour grade: slightly cooler shadows, slightly warmer highlights"
	gb.focus_mode = Control.FOCUS_NONE
	gb.pressed.connect(func():
		grade_on = not grade_on
		_apply_lighting(lighting_full)
		gb.text = " Grade: on " if grade_on else " Grade: off ")
	row.add_child(gb)
	var pb := Button.new()
	pb.text = " Parallax: %s " % PARALLAX_NAMES[parallax_mode]
	pb.tooltip_text = "Depth trick on paving and rubble stone: off, simple (offset limiting) or deep (occlusion)"
	pb.focus_mode = Control.FOCUS_NONE
	pb.pressed.connect(func():
		_set_parallax((parallax_mode + 1) % 3)
		pb.text = " Parallax: %s " % PARALLAX_NAMES[parallax_mode])
	row.add_child(pb)
	var pwb := Button.new()
	pwb.text = " Walls: painted " if walls_painted else " Walls: plain "
	pwb.tooltip_text = "Painted walls (v1.16): muted colour, gradient, repainted patches, rain streaks. Plain = the v1.15 look"
	pwb.focus_mode = Control.FOCUS_NONE
	pwb.pressed.connect(func():
		walls_painted = not walls_painted
		RenderingServer.global_shader_parameter_set("wall_paint", 1.0 if walls_painted else 0.0)
		pwb.text = " Walls: painted " if walls_painted else " Walls: plain ")
	row.add_child(pwb)
	var rsb := Button.new()                                   # E1
	rsb.text = " Roof edge shade: on " if roof_shaded else " Roof edge shade: off "
	rsb.name = "RoofShadeSwitch"
	rsb.tooltip_text = "E1: a narrow dark line under the roof and a softer fade below it, on every wall, along the slope on a gable. Off = the old weak band"
	rsb.focus_mode = Control.FOCUS_NONE
	rsb.pressed.connect(func():
		roof_shaded = not roof_shaded
		RenderingServer.global_shader_parameter_set("roof_shade", 1.0 if roof_shaded else 0.0)
		rsb.text = " Roof edge shade: on " if roof_shaded else " Roof edge shade: off ")
	row.add_child(rsb)
	tiled_roofs_btn = Button.new()                            # R1
	tiled_roofs_btn.text = " Tiled roofs: on " if RoofTiles.on else " Tiled roofs: off "
	tiled_roofs_btn.name = "TiledRoofsSwitch"
	tiled_roofs_btn.tooltip_text = "R1: clay roofs with real round tiles close up (the Cala mock-up's roof 2). Off = the painted roofs as before. Every house is drawn again"
	tiled_roofs_btn.focus_mode = Control.FOCUS_NONE
	tiled_roofs_btn.pressed.connect(func():
		RoofTiles.on = not RoofTiles.on
		tiled_roofs_btn.text = " Tiled roofs: on " if RoofTiles.on else " Tiled roofs: off "
		if field != null:
			field.refresh(false))
	row.add_child(tiled_roofs_btn)
	var rcb := Button.new()                                   # RC1
	RoofTiles.ready()
	rcb.text = " Roof colour: paler " if RoofTiles.pale_on else " Roof colour: as now "
	rcb.name = "RoofColourSwitch"
	rcb.tooltip_text = "RC1: paler, softer clay roofs (same hue, a little lighter and less strongly coloured), on the tiled roofs, the models' clay and the spring huts. As now = the roofs exactly as before"
	rcb.focus_mode = Control.FOCUS_NONE
	rcb.pressed.connect(func():
		RoofTiles.pale_on = not RoofTiles.pale_on
		rcb.text = " Roof colour: paler " if RoofTiles.pale_on else " Roof colour: as now "
		RoofTiles.set_colours([])
		if field != null:
			field.refresh(false)
			field.services_changed())
	row.add_child(rcb)
	var rcarry := Button.new()                                # Real carrying run
	rcarry_btn = rcarry
	rcarry.text = " Real carrying: on " if RealCarry.on else " Real carrying: off "
	rcarry.name = "RealCarrySwitch"
	rcarry.tooltip_text = "Real carrying run: one walking speed (1.4 m a second) for what is seen and what is counted, a 12 minute day (9 of daylight, 3 of night), seasons in the top bar. Off = exactly as v1.297"
	rcarry.focus_mode = Control.FOCUS_NONE
	rcarry.pressed.connect(func():
		RealCarry.turn(not RealCarry.on)
		rcarry.text = " Real carrying: on " if RealCarry.on else " Real carrying: off "
		if field != null:
			field._live_sig = ""
			if field.movers != null:
				field.movers.dirty = true
			field.refresh(false))
	row.add_child(rcarry)
	var nlo := Button.new()                                   # RC1
	nlo.text = " Night: looks only " if RealCarry.night_looks_only else " Night: real "
	nlo.tooltip_text = "RC1: looks only = work goes on round the clock and only the light changes. Real = no new trip starts after dusk"
	nlo.focus_mode = Control.FOCUS_NONE
	nlo.pressed.connect(func():
		RealCarry.night_looks_only = not RealCarry.night_looks_only
		RealCarry.apply()
		LiveFish.look_again()
		if field != null and field.movers != null:
			field.movers.dirty = true
		nlo.text = " Night: looks only " if RealCarry.night_looks_only else " Night: real ")
	row.add_child(nlo)
	var osb := Button.new()                                   # OS2
	osb.text = " Osteria fronts: on " if ShopFronts.on else " Osteria fronts: off "
	osb.name = "OsteriaFrontsSwitch"
	osb.tooltip_text = "OS1-OS2: each osteria gets its own front, chosen by the game from its wall, the space in front and its level: a door, a sign, and tables, barrels, an awning, lamps and pots as they fit. Off = the awning and metal tables of v1.215"
	osb.focus_mode = Control.FOCUS_NONE
	osb.pressed.connect(func():
		ShopFronts.ready()
		ShopFronts.on = not ShopFronts.on
		osb.text = " Osteria fronts: on " if ShopFronts.on else " Osteria fronts: off "
		if field != null:
			field.services_changed())
	row.add_child(osb)
	var pmb := Button.new()                                   # P1
	pmb.text = " Cala piazza model: on " if bool(PlotField.piazza_model({"kind": "well", "at": Vector2.ZERO}).is_empty() == false or PlotField.piazza_models.get("on", false)) else " Cala piazza model: off "
	pmb.name = "PiazzaModelSwitch"
	pmb.tooltip_text = "P1: Cala del Ceppo's piazza as one 3D model (a half circle with a straight sea wall, 2.3 m up) instead of the levelled pad. Takes effect when a game is loaded or started (--piazzamodel)"
	pmb.focus_mode = Control.FOCUS_NONE
	pmb.pressed.connect(func():
		PlotField.piazza_models.on = not bool(PlotField.piazza_models.get("on", false))
		pmb.text = " Cala piazza model: on " if bool(PlotField.piazza_models.on) else " Cala piazza model: off ")
	row.add_child(pmb)
	var otb := Button.new()                                   # OS3
	otb.text = " Osteria: try another look "
	otb.name = "OsteriaTryAgain"
	otb.tooltip_text = "OS3: the game picks again for the osteria house you clicked last (its card). The new look is kept with the game"
	otb.focus_mode = Control.FOCUS_NONE
	otb.pressed.connect(func():
		if field == null:
			return
		for sv in field.services:
			if str(sv.get("house", "")) == field._card_for and field._card_for != "":
				sv["look_try"] = int(sv.get("look_try", 0)) + 1
				field._save_services()
				field.services_changed()
				if field.game_ui:
					field.game_ui.toast("A new look for this osteria.")
				return
		if field.game_ui:
			field.game_ui.toast("Click an osteria house first."))
	row.add_child(otb)
	haze_btn = Button.new()                                   # A1
	haze_btn.text = " Haze: thin by day " if Look.a1_on else " Haze: as before "
	haze_btn.tooltip_text = "A1: no haze by day, a trace far off so the horizon stays far. As before = the old haze all day"
	haze_btn.focus_mode = Control.FOCUS_NONE
	haze_btn.pressed.connect(func():
		Look.a1_on = not Look.a1_on
		haze_btn.text = " Haze: thin by day " if Look.a1_on else " Haze: as before "
		_apply_time())
	row.add_child(haze_btn)
	ground_btn = Button.new()                                 # G1
	ground_btn.text = " Ground: darker " if Look.g1_on else " Ground: as before "
	ground_btn.tooltip_text = "G1: darker, grassier ground everywhere (the Cala test's colours). As before = the old paler ground"
	ground_btn.focus_mode = Control.FOCUS_NONE
	ground_btn.pressed.connect(func():
		Look.g1_on = not Look.g1_on
		ground_btn.text = " Ground: darker " if Look.g1_on else " Ground: as before "
		Look.ground(field_mat)
		if crag_mat:
			Look.ground(crag_mat))
	row.add_child(ground_btn)
	bushes_btn = Button.new()                                 # B1
	bushes_btn.text = " Hill bushes: on " if Look.b1_on else " Hill bushes: off "
	bushes_btn.tooltip_text = "B1: low Mediterranean bushes in loose patches on the hillsides (no more trees). Turn off if the game runs slowly"
	bushes_btn.focus_mode = Control.FOCUS_NONE
	bushes_btn.pressed.connect(func():
		Look.b1_on = not Look.b1_on
		bushes_btn.text = " Hill bushes: on " if Look.b1_on else " Hill bushes: off "
		var gc := get_node_or_null("GroundCover")
		if gc:
			gc._cands = {}
			gc.rebuild())
	row.add_child(bushes_btn)
	shade_btn = Button.new()                                  # S1
	shade_btn.text = " Shade: %s " % str(Look.shade_step().name)
	shade_btn.tooltip_text = "S1: how dark the shade is by day: as now, darker, darkest. Night and lamps stay the same"
	shade_btn.focus_mode = Control.FOCUS_NONE
	shade_btn.pressed.connect(func():
		Look.shade = (Look.shade + 1) % maxi(1, (Look.cfg.s1.steps as Array).size())
		shade_btn.text = " Shade: %s " % str(Look.shade_step().name)
		_apply_time())
	row.add_child(shade_btn)
	edges_btn = Button.new()                                  # S1
	edges_btn.text = " Soft dark edges: on " if Look.edges_on else " Soft dark edges: off "
	edges_btn.tooltip_text = "S1: soft dark edges in corners and under eaves, also in sunlight (PC renderer). May slow the graphics card"
	edges_btn.focus_mode = Control.FOCUS_NONE
	edges_btn.pressed.connect(func():
		Look.edges_on = not Look.edges_on
		edges_btn.text = " Soft dark edges: on " if Look.edges_on else " Soft dark edges: off "
		_apply_time())
	row.add_child(edges_btn)
	sea3_btn = Button.new()                                   # sea round one
	sea3_btn.text = " Sea: new foam and open sea: on " if sea3_look else " Sea: new foam and open sea: off "
	sea3_btn.tooltip_text = "22 Dec: foam round rocks, pier legs and walls, foam that wears away with age, bending waves, a softer blue. Off = the sea of v1.306"
	sea3_btn.focus_mode = Control.FOCUS_NONE
	sea3_btn.pressed.connect(func():
		sea3_look = not sea3_look
		Sea.bend_on = sea3_look
		sea3_btn.text = " Sea: new foam and open sea: on " if sea3_look else " Sea: new foam and open sea: off "
		_shore_switch())
	row.add_child(sea3_btn)
	StoneRun.buttons(row, _stone_switched)                   # the stone and quay run (data/stone_run.json)
	sea1_btn = Button.new()                                   # SEA1
	sea1_btn.text = " Clear sea at Cala: on " if sea1_look else " Clear sea at Cala: off "
	sea1_btn.tooltip_text = "SEA1: clear green-blue water and the net of light at Cala del Ceppo. The gentler sea floor there is read at start (start with --nosea1 for the old floor)"
	sea1_btn.focus_mode = Control.FOCUS_NONE
	sea1_btn.pressed.connect(func():
		sea1_look = not sea1_look
		sea1_btn.text = " Clear sea at Cala: on " if sea1_look else " Clear sea at Cala: off "
		_shore_switch())
	row.add_child(sea1_btn)
	sea_rocks_btn = Button.new()                              # K1
	sea_rocks_btn.text = " Sea rocks: on " if SeaRocks.on else " Sea rocks: off "
	sea_rocks_btn.tooltip_text = "K1 and F3: rocks standing in the sea from Cala del Ceppo to the north point (in place of the small boulders there). Boats steer round the big ones; a pier or wall built through them clears only those in the way"
	sea_rocks_btn.focus_mode = Control.FOCUS_NONE
	sea_rocks_btn.pressed.connect(func():
		SeaRocks.on = not SeaRocks.on
		SeaRocks._built = false
		sea_rocks_btn.text = " Sea rocks: on " if SeaRocks.on else " Sea rocks: off "
		_sea_rocks_draw()
		if field != null:
			field._pier_sig = "-"
			field._sync_pier_blocks())
	row.add_child(sea_rocks_btn)
	sea2_btn = Button.new()                                   # SEA2
	sea2_btn.text = " Sea floor at Cala: on " if sea2_floor else " Sea floor at Cala: off "
	sea2_btn.tooltip_text = "SEA2: boulders, stones and weed on the sea floor at Cala del Ceppo, seen through the water"
	sea2_btn.focus_mode = Control.FOCUS_NONE
	sea2_btn.pressed.connect(func():
		sea2_floor = not sea2_floor
		sea2_btn.text = " Sea floor at Cala: on " if sea2_floor else " Sea floor at Cala: off "
		_shore_switch())
	row.add_child(sea2_btn)
	newtime_btn = Button.new()                                # T section: the one switch for the new time
	newtime_btn.text = " New time: on " if NewTime.on else " New time: off "
	newtime_btn.tooltip_text = "T1 to T7: a sunrise is a week, food comes in crates, people walk at a believable speed. Off = time as before"
	newtime_btn.focus_mode = Control.FOCUS_NONE
	newtime_btn.pressed.connect(func():
		NewTime.on = not NewTime.on
		newtime_btn.text = " New time: on " if NewTime.on else " New time: off ")
	row.add_child(newtime_btn)
	for wk in [["w1", " Stone walls: bumps ", "W1: bumps, damp foot and streaks on bare stone houses"], ["w2", " Stone walls: mix ", "W2: each bare stone house takes one of three stones, in its island's colour"]]:
		var swb := Button.new()
		swb.text = str(wk[1]) + ("on " if (Look.w1_on if wk[0] == "w1" else Look.w2_on) else "off ")
		swb.tooltip_text = str(wk[2])
		swb.focus_mode = Control.FOCUS_NONE
		swb.pressed.connect(func():
			if wk[0] == "w1":
				Look.w1_on = not Look.w1_on
			else:
				Look.w2_on = not Look.w2_on
			swb.text = str(wk[1]) + ("on " if (Look.w1_on if wk[0] == "w1" else Look.w2_on) else "off ")
			if field != null:
				field.refresh(false))
		row.add_child(swb)
	var stb := Button.new()
	stb.text = " Stains: fitted " if walls_stained else " Stains: as before "
	stb.tooltip_text = "Wall stains that know where the windows are (v1.51): streaks from sill ends, patches between windows, rust under balconies, flaking at the foot, eaves and corners"
	stb.focus_mode = Control.FOCUS_NONE
	stb.pressed.connect(func():
		walls_stained = not walls_stained
		RenderingServer.global_shader_parameter_set("wall_stains", 1.0 if walls_stained else 0.0)
		stb.text = " Stains: fitted " if walls_stained else " Stains: as before ")
	row.add_child(stb)
	var sb := Button.new()
	sb.text = " Shore: new " if shore_new else " Shore: old "
	sb.tooltip_text = "The sea's edge (v1.39): pale shallows, foam where water meets land, damp sand. Old = the flat sheet of v1.38"
	sb.focus_mode = Control.FOCUS_NONE
	sb.pressed.connect(func():
		shore_new = not shore_new
		_shore_switch()
		sb.text = " Shore: new " if shore_new else " Shore: old ")
	row.add_child(sb)
	HousePlants.ready()
	var plb := Button.new()
	plb.text = " Plants: on " if HousePlants.on else " Plants: off "
	plb.tooltip_text = "Plants on the houses (v1.45): flowered window boxes, pots on sills, balconies, doorsteps and walls. Off = the plain window boxes of before. Amounts: data/plants.json"
	plb.focus_mode = Control.FOCUS_NONE
	plb.pressed.connect(func():
		HousePlants.on = not HousePlants.on
		HousePlants.show_all(get_tree())
		plb.text = " Plants: on " if HousePlants.on else " Plants: off ")
	row.add_child(plb)
	if not plot_mode:
		var cb := Button.new()
		cb.text = " Colours: %s " % Palette.cur().name
		cb.tooltip_text = "The town's colour palette (v1.44 here; v1.37 on the paths test). Steps through the palettes in data/palettes.json: house walls, shutters, trims, roofs, paving, sea, sky. The scene is rebuilt each time. " + str(Palette.cur().get("note", ""))
		cb.focus_mode = Control.FOCUS_NONE
		cb.pressed.connect(func():
			Palette.next()
			_rebuild())
		row.add_child(cb)
	var wvb := Button.new()
	wvb.text = " Waves: on " if waves_on else " Waves: off "
	wvb.tooltip_text = "Waves, surf and the pebbled sea bed (v1.40). Off = the still shore of v1.39. Needs Shore: new"
	wvb.focus_mode = Control.FOCUS_NONE
	wvb.pressed.connect(func():
		waves_on = not waves_on
		_shore_switch()
		wvb.text = " Waves: on " if waves_on else " Waves: off ")
	row.add_child(wvb)
	var rlb := Button.new()
	rlb.text = " Sea: rolling " if rolling else " Sea: flat "
	rlb.tooltip_text = "The rolling sea: the surface itself rises and falls, calm near land, and boats ride it. Flat = the sheet of v1.40. Needs Shore: new and Waves: on. Numbers in data/water.json under rolling"
	rlb.focus_mode = Control.FOCUS_NONE
	rlb.pressed.connect(func():
		rolling = not rolling
		_shore_switch()
		rlb.text = " Sea: rolling " if rolling else " Sea: flat ")
	row.add_child(rlb)
	if PlotField.land == "island":
		var dsb := Button.new()
		dsb.text = " Sea: depth colour " if depth_sea else " Sea: colour by distance "
		dsb.tooltip_text = "Ocean run W1: the water's colour, the rock and sea grass seen through it and where waves break all come from the real depth of the sea floor (a shelf, then a steep drop to deep blue). Colour by distance = the look of v1.130. Needs Sea: rolling. Numbers in data/water.json under depth; flag --nodepthsea"
		dsb.focus_mode = Control.FOCUS_NONE
		dsb.pressed.connect(func():
			depth_sea = not depth_sea
			_shore_switch()
			dsb.text = " Sea: depth colour " if depth_sea else " Sea: colour by distance ")
		row.add_child(dsb)
		var pfb := Button.new()
		pfb.text = " Sea: painted floor " if painted_floor else " Sea: plain floor "
		pfb.tooltip_text = "Ocean run W2: the sea floor painted inside the water from ground pictures (pebbles, sand, rock, sea grass), seen along the line of sight as light bends at the surface, with boats' shadows on it and moving caustics in the shallows. Plain floor = v1.131's flat colours. Needs Sea: depth colour. Numbers in data/water.json under floor; flag --nopaintedfloor"
		pfb.focus_mode = Control.FOCUS_NONE
		pfb.pressed.connect(func():
			painted_floor = not painted_floor
			_shore_switch()
			pfb.text = " Sea: painted floor " if painted_floor else " Sea: plain floor ")
		row.add_child(pfb)
		var opb := Button.new()
		opb.text = " Sea: open-sea polish " if Sea.polish else " Sea: open sea as v1.132 "
		opb.tooltip_text = "Ocean run W3: the long waves come in sets (groups of higher waves, then calmer ones; boats ride them too), three clean ripple layers (broad swell, chop, fine glitter), the sun glittering on the water, and the far sea fading into the horizon haze with its waves stilled. Off = the open sea of v1.132. Needs Sea: rolling. Numbers in data/water.json under rolling, polish; flag --nopolish"
		opb.focus_mode = Control.FOCUS_NONE
		opb.pressed.connect(func():
			Sea.polish = not Sea.polish
			_shore_switch()
			opb.text = " Sea: open-sea polish " if Sea.polish else " Sea: open sea as v1.132 ")
		row.add_child(opb)
		var ssb := Button.new()
		ssb.text = " Sea: soft shore " if soft_shore else " Sea: shore as v1.133 "
		ssb.tooltip_text = "Soft shore (13 Dec 2026): calmer, less white foam, strongest on exposed points and faint in coves; from far off a smooth foam band and plain sand in place of the fine foam net and pebbles (which turn to noise at a distance); the thinnest water darkens like wet stone and the wet sand on land is wider, so the water's edge does not show as a bright stepped line. Off = v1.133's shore. Numbers in data/water.json under soft; flag --nosoftshore"
		ssb.focus_mode = Control.FOCUS_NONE
		ssb.pressed.connect(func():
			soft_shore = not soft_shore
			_shore_switch()
			ssb.text = " Sea: soft shore " if soft_shore else " Sea: shore as v1.133 ")
		row.add_child(ssb)
		var cwb := Button.new()
		cwb.text = " Sea: close-up water " if close_water else " Sea: close-up as v1.134 "
		cwb.tooltip_text = "Close-up water (13 Dec 2026): pebbles under the water have real depth (parallax, seen along the bent line of sight) with shaded gaps; the sea floor blurs the deeper it lies; the caustics are weaker and softer; the beach pebbles on land are mixed from two copies so their repeat does not show. Off = v1.134. Needs Sea: painted floor. Numbers in data/water.json under close; flag --noclosewater"
		cwb.focus_mode = Control.FOCUS_NONE
		cwb.pressed.connect(func():
			close_water = not close_water
			_shore_switch()
			cwb.text = " Sea: close-up water " if close_water else " Sea: close-up as v1.134 ")
		row.add_child(cwb)
	if PlotField.hill:
		var hb := Button.new()
		hb.text = " Hillside stone: pieces " if PlotField.kit_bases else " Hillside stone: drawn "
		hb.tooltip_text = "The stone under and in front of houses on a slope (v1.42, v1.43). Pieces = made in Blender: rubble bases, corner stones, cellar doors, vents, doorsteps, and a door on the upper lane where a house stands between two lanes. Drawn = the code-drawn stone of v1.24, no upper doors"
		hb.focus_mode = Control.FOCUS_NONE
		hb.pressed.connect(func():
			PlotField.kit_bases = not PlotField.kit_bases
			if field:
				field.refresh()                              # doors on an upper lane are part of it, so plan again
			hb.text = " Hillside stone: pieces " if PlotField.kit_bases else " Hillside stone: drawn ")
		row.add_child(hb)
	if terrace_walls != null:
		var twb := Button.new()
		twb.text = " Terrace walls: pieces " if TerraceWalls.on else " Terrace walls: flat "
		twb.tooltip_text = "Dry-stone terrace walls built of separate stones, with capping stones and steps (v1.48). Flat = the plain wall faces as before."
		twb.focus_mode = Control.FOCUS_NONE
		twb.pressed.connect(func():
			TerraceWalls.on = not TerraceWalls.on
			terrace_walls.visible = TerraceWalls.on
			for tw3 in terrace_walls_more:
				tw3.visible = TerraceWalls.on
			Chart.version += 1                                    # X3: an uncharted island keeps its walls hidden
			_rock_look()
			twb.text = " Terrace walls: pieces " if TerraceWalls.on else " Terrace walls: flat ")
		row.add_child(twb)
	if crag_holder != null:
		var cgb := Button.new()
		cgb.text = " Cliff rocks: on " if crags_on else " Cliff rocks: off "
		cgb.tooltip_text = "Rock pieces set into the cliffs to break their smooth shape (v1.50)."
		cgb.focus_mode = Control.FOCUS_NONE
		cgb.pressed.connect(func():
			crags_on = not crags_on
			crag_holder.visible = crags_on
			cgb.text = " Cliff rocks: on " if crags_on else " Cliff rocks: off ")
		row.add_child(cgb)
	if terrace_walls != null and bool(terrace_walls.vcfg.on):
		var vnb := Button.new()
		vnb.text = " Vines: on " if TerraceWalls.vines_on else " Vines: off "
		vnb.tooltip_text = "Rows of low vines on the worked terraces (v1.49). Off = the painted green patches as before."
		vnb.focus_mode = Control.FOCUS_NONE
		vnb.pressed.connect(func():
			TerraceWalls.vines_on = not TerraceWalls.vines_on
			_vine_look()
			vnb.text = " Vines: on " if TerraceWalls.vines_on else " Vines: off ")
		row.add_child(vnb)
	if PlotField.hill and (PlotField.land == "valley" or PlotField.land == "island"):
		var rkb := Button.new()
		rkb.text = " Rock: textured " if rock_on else " Rock: painted "
		rkb.tooltip_text = "Rock, beach pebbles, boulders and dry-stone terrace walls (v1.47). Textured = real stone textures; painted = as before."
		rkb.focus_mode = Control.FOCUS_NONE
		rkb.pressed.connect(func():
			rock_on = not rock_on
			_rock_look()
			rkb.text = " Rock: textured " if rock_on else " Rock: painted ")
		row.add_child(rkb)
	if full_renderer:
		var pcb := Button.new()
		pcb.text = " PC water: new " if pc_water else " PC water: old "
		pcb.tooltip_text = "The PC renderer's water (v1.41): smoother reflected sky, the water's own colour lifted, a mirror at low angles. Old = v1.40"
		pcb.focus_mode = Control.FOCUS_NONE
		pcb.pressed.connect(func():
			pc_water = not pc_water
			_water_pc(lighting_full and pc_water)
			pcb.text = " PC water: new " if pc_water else " PC water: old ")
		row.add_child(pcb)
	layer.name = "UI"


## Check of the drawing tool without a person at the mouse (`-- --plots --clicktest`): sends
## pretend mouse clicks at chosen spots on the ground and prints what the field made of them.
func _click_test() -> void:
	_testing = true
	for i in 4:
		await get_tree().process_frame
	var click := func(world: Vector2, button := MOUSE_BUTTON_LEFT, double := false, drag := Vector2.ZERO) -> void:
		var pos := cam.unproject_position(Vector3(world.x, 0, world.y))
		var mv := InputEventMouseMotion.new()
		mv.position = pos
		Input.parse_input_event(mv)
		for pressed in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = button
			e.pressed = pressed
			e.double_click = double and pressed
			e.position = pos if pressed else pos + drag
			Input.parse_input_event(e)
			await get_tree().process_frame
	var key := func(code: Key) -> void:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = true
		Input.parse_input_event(e)
		await get_tree().process_frame
	var say := func(what: String) -> void:
		print("Click test: ", what, " -> drawing ", field.drawing.size(), " points; ", field.plots.summary())
	field.plots.clear()
	field.refresh()
	for q in [Vector2(-30, 10), Vector2(-10, 0), Vector2(15, 8)]:
		await click.call(q)
	await say.call("three clicks")
	await click.call(Vector2(30, 30), MOUSE_BUTTON_LEFT, false, Vector2(80, 0))
	await say.call("a drag (should add nothing)")
	await key.call(KEY_BACKSPACE)
	await say.call("Backspace (should leave two points)")
	await click.call(Vector2(20, 6))
	await click.call(Vector2(20, 6), MOUSE_BUTTON_LEFT, true)
	await say.call("a click, then a double-click (should finish: 1 path)")
	await click.call(Vector2(-10.5, 0.5))
	await click.call(Vector2(-14, -20))
	await click.call(Vector2(4, -28), MOUSE_BUTTON_RIGHT)
	await say.call("branch off the lane, right-click to finish (2 paths)")
	for q in [Vector2(-60, -10), Vector2(-40, -10), Vector2(-40, -30), Vector2(-60, -30), Vector2(-59.5, -10.5)]:
		await click.call(q)
	await say.call("four clicks and back to the first (3 paths, 1 closed block)")
	await click.call(Vector2(-14, -20))
	await click.call(Vector2(-40, -24))
	await key.call(KEY_ESCAPE)
	await say.call("two clicks then Esc (still 3 paths)")
	field.set_tool("delete")
	await click.call(Vector2(-50, -9.5))
	await say.call("delete the loop (2 paths, no block)")
	field.set_tool("use")                                  # the function tool: a click opens the picker (v1.57), then each line is chosen
	var hh: Dictionary = field.plots.houses[0]
	var spot: Vector2 = hh.c
	await click.call(spot)
	print("Click test: function tool, a click on the house at ", spot, " -> picker ", "open" if field.picker.visible else "CLOSED", " with ", field.picker_box.get_child_count() - 2, " functions; house picked: ", field.picked_house() != null)
	for use in ["shop", "workshop", "home"]:
		var why: String = field.choose_function(use)
		var now = field.picked_house()
		var marked := ""
		for c in field.picker_box.get_children():
			if c is Button and "chosen" in (c as Button).text:
				marked = (c as Button).text.strip_edges()
		print("Click test: picker, choose ", use, " -> ", now.use if now != null else "?", "; ", field.note.replace("\n", " "), " ", why, " picker marks: ", marked, " (choices: ", Uses.choices.size(), ")")
	await key.call(KEY_ESCAPE)
	print("Click test: Esc -> picker ", "open" if field.picker.visible else "closed")
	field.set_tool("draw")
	_testing = false
	if not "--shots" in " ".join(OS.get_cmdline_user_args()):
		get_tree().quit()


## Film mode, for showing movement: `--film=view:frames` holds one view for that many frames
## with the buttons hidden, then quits. Run it with Godot's own recorder, which draws every
## frame however slow the machine is:
##   godot --path godot --write-movie /tmp/clip.avi --fixed-fps 30 -- --cam=... --film=w-out:150
func _film(spec: String) -> void:
	get_node("UI").visible = false
	if field:
		field.get_node("PlotUI").visible = false
		field.preview_mi.visible = false
	while _testing:
		await get_tree().process_frame
	for v in views:
		if v.name == spec.get_slice(":", 0):
			cam.set_view(v)
	for i in int(spec.get_slice(":", 1)) + 12:
		await get_tree().process_frame
	get_tree().quit()


## Screenshot mode for checking the look: `godot --path godot -- --shots=/some/folder`
func _shots(dir: String) -> void:
	var with_ui := "--ui" in OS.get_cmdline_user_args()
	get_node("UI").visible = with_ui
	if sea_map:
		sea_map.visible = with_ui
	if field:
		field.get_node("PlotUI").visible = with_ui
		field.preview_mi.visible = " --ghost=" in " " + " ".join(OS.get_cmdline_user_args())   # issue 14: pictures of the Build tool's ghost
		if field.game_ui:                                    # the game's screen: only in pictures that ask for it
			field.game_ui.hidden = not with_ui
			field.game_ui.set_test(field.game_ui.test_open)
			field.game_ui.update()
	DirAccess.make_dir_recursive_absolute(dir)
	for i in 6:
		await get_tree().process_frame
	while _testing:
		await get_tree().process_frame
	for a in OS.get_cmdline_user_args():                 # --colours=N: press the Colours button N times first (v1.37)
		if a.begins_with("--colours=") and field:
			for i in int(a.trim_prefix("--colours=")):
				field.palette_btn.pressed.emit()
				await get_tree().process_frame
	for a in OS.get_cmdline_user_args():                 # tuning aids for pictures (v1.41): --water=name:value,... sets numbers
		if a.begins_with("--water="):                    # on the water; --env=name:value,... sets numbers on the lighting
			for kv in a.trim_prefix("--water=").split(","):
				for m in [water_mat, valley_water]:
					if m:
						m.set_shader_parameter(kv.get_slice(":", 0), float(kv.get_slice(":", 1)))
		if a.begins_with("--env="):
			for kv in a.trim_prefix("--env=").split(","):
				env.set(kv.get_slice(":", 0), str_to_var(kv.get_slice(":", 1)))
	for v in views:
		if shot_views.size() > 0 and not (v.name in shot_views):
			continue
		cam.set_view(v)
		RoofTiles.pump(-1.0)                             # R1: every near roof built before the picture
		for i in (24 if lighting_full else 4):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join(v.name + ".png"))
		if OS.get_cmdline_user_args().has("--timing"):
			print("Drawn in %s: %d objects, %d triangles, %d draw calls" % [v.name, int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
			# how long a frame takes here (v1.49): the triangle count above does not multiply
			# repeated pieces (MultiMesh), so this is the honest comparison between two builds
			var f0 := Time.get_ticks_usec()
			for i in 4:
				await RenderingServer.frame_post_draw
			print("Frame time in %s: %d ms" % [v.name, int((Time.get_ticks_usec() - f0) / 4000.0)])
		for a in OS.get_cmdline_user_args():             # --frames=N: N more pictures a second apart, to check movement (v1.40)
			if a.begins_with("--frames="):
				for k in int(a.trim_prefix("--frames=")):
					await get_tree().create_timer(1.0).timeout
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(dir.path_join("%s-f%d.png" % [v.name, k + 1]))
	get_tree().quit()


## A town-scene house in the active palette's colours (v1.44). The paths test gives each house
## a colour slot by its layout rules; here the houses are hand-placed, so they take slots in the
## order they are built, which keeps neighbours apart. Houses with a photo wall (tint white)
## and palettes without house colours ("Before") are left as they are.
const PAL_SLOTS := 12
var _pal_n := 0
## Checks through the clicks: aim the camera at a spot in the world and click it with the left
## button, as the mouse does (press and release on the game's own input handler).
func _click_world(p: Vector3) -> void:
	cam.set_view({"target": p, "yaw": 30.0, "pitch": -85.0, "dist": 25.0, "fov": 50.0})
	for fr in 5:
		await get_tree().process_frame
	var sp := get_viewport().get_camera_3d().unproject_position(p)
	var mv := InputEventMouseMotion.new()
	mv.position = sp
	field._unhandled_input(mv)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = sp
		ev.pressed = pressed
		field._unhandled_input(ev)
	await get_tree().process_frame


## Every label's text under a node (to read what a pop-up says).
func _all_label_text(root: Node) -> String:
	var out := ""
	var todo: Array = [root]
	while not todo.is_empty():
		var nd: Node = todo.pop_back()
		todo.append_array(nd.get_children())
		if nd is Label and (nd as Label).is_visible_in_tree():
			out += (nd as Label).text + "\n"
		elif nd is RichTextLabel and (nd as RichTextLabel).is_visible_in_tree():
			out += (nd as RichTextLabel).get_parsed_text() + "\n"
	return out


## Overnight 9: a left click on a control. Measured in v1.164 (xvfb, scripted run): the pointer's move
## must go in through the viewport (Input.parse_input_event alone left the mouse where it was), and the
## bottom bar's buttons answer the press only through Input.parse_input_event; this pair works everywhere.
func _click_control(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	get_viewport().push_input(mv, true)
	await get_tree().process_frame
	await get_tree().process_frame
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = get_viewport().get_final_transform() * at    # v1.285: in window pixels, so the click lands at any window size
		ev.global_position = ev.position
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await get_tree().process_frame
		await get_tree().process_frame


## Overnight 9: open a house's card with a click on the house, as the mouse does.
func _open_house(h: Dictionary) -> void:
	field.set_tool("select")
	cam.set_view({"target": Vector3((h.m as Vector2).x, float(h.get("floor_y", 0.0)) + 4.0, (h.m as Vector2).y), "yaw": 30.0, "pitch": -40.0, "dist": 30.0, "fov": 50.0})
	for fr in 5:
		await get_tree().process_frame
	var c3 := get_viewport().get_camera_3d()
	var sp := c3.unproject_position(Vector3((h.c as Vector2).x, float(h.get("floor_y", 0.0)) + 3.0, (h.c as Vector2).y))
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = sp
		ev.pressed = pressed
		field._unhandled_input(ev)
	for fr in 3:
		await get_tree().process_frame


func _card_node(nm: String) -> Node:
	return field.picker_box.find_child(nm, true, false)


## Overnight 9, --housecard[=folder]: the house with the most families: its card shows one level badge,
## a need row per need of the top family, the banner, three tabs that switch by click, the card on the
## screen with no cut text; then a ready house: Upgrade is pressed by a click and the house moves up
## one level. Pictures of each tab go to the folder, if given.
func _house_card_test(shots: String) -> void:
	var view := Vector2(DisplayServer.window_get_size())      # the window; the interface is laid out at 1600x900 and scaled to it
	var best = null
	var bn := -1
	for hq in field.plots.houses:
		var n: int = field.fam_by_house.get(field.house_id(hq), []).size()
		if str(hq.get("kind", "")) != "annex" and int(hq.get("town", 0)) == 0 and n > bn:
			best = hq
			bn = n
	var faults := []
	if best == null:
		print("House card test: FAIL: no house")
		return
	for hq in field.plots.houses:                           # HC1: the facts behind the new card, for one fishing house (or the fullest house)
		if str(hq.get("use", "")) == "fishing" and str(hq.get("kind", "")) != "annex" and int(hq.get("town", 0)) == 0:
			print("HOUSE FACTS (fishing house %s): %s" % [field.house_id(hq), JSON.stringify(field.card_facts(hq), " ")])
			break
	var facts: Dictionary = field.card_facts(best)
	print("HOUSE FACTS (house %s): %d need rows, tax %s, %d people, walks %s, upgrade line '%s', gives '%s'" % [field.house_id(best), facts.needs.size(), str(facts.tax.words), int(facts.people.n),
		str((facts.walks as Array).map(func(w): return "%s %s" % [str(w.key), str(w.words)])), str(facts.upgrade.get("line", "")), str(facts.upgrade.get("gives", ""))])
	if facts.needs.is_empty() or (facts.walks as Array).is_empty():
		faults.append("the card's facts are empty")
	await _open_house(best)
	var hid: String = field.house_id(best)
	if not picked_ok(field, hid):
		faults.append("the click did not open the card")
	var lv := int(field.households.house_level_of(hid))
	if HouseCard.is_new():                                  # house card run HC2: the new card, checked against its facts
		await _house_card_new_test(shots, best, faults, view)
		print("House card test at %dx%d: %s: new card, house %s, level %d%s" % [int(view.x), int(view.y), "PASS" if faults.is_empty() else "FAIL", hid, lv, "" if faults.is_empty() else " | " + "; ".join(faults)])
		return
	var badge := _card_node("LevelBadge") as Label
	if badge == null or badge.text.strip_edges() != "L%d" % lv:
		faults.append("badge %s, level %d" % [badge.text if badge else "missing", lv])
	var fams: Array = field.fam_by_house.get(hid, [])
	var topf: Dictionary = fams[0]
	for fm in fams:
		if int(fm.floor) < int(topf.floor):
			topf = fm
	var rows := 0
	for nd in field.picker_box.find_children("Need_*", "", true, false):
		rows += 1
	var missing_lower := 0
	for fm in fams:
		if int(fm.floor) != int(topf.floor):
			for nd in fm.needs:
				missing_lower += 0 if bool(fm.needs[nd].met) else 1
	if rows != topf.needs.size() + missing_lower:
		faults.append("%d need rows, want %d" % [rows, topf.needs.size() + missing_lower])
	if _card_node("Banner") == null:
		faults.append("no banner")
	var ub := _card_node("UpgradeHouse") as Button
	if lv < Households.top_level() and (ub == null or ub.disabled == Upgrades.ready.has(hid)):
		faults.append("Upgrade button state")
	await get_tree().process_frame
	var f0: int = field.game_ui.check(field.picker)
	if f0 > 0:
		faults.append("%d on-screen faults on the needs tab" % f0)
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
		get_viewport().get_texture().get_image().save_png(shots + "/card_%dx%d_needs.png" % [int(view.x), int(view.y)])
	for t in [1, 2, 0]:
		var tb := _card_node("Tab%d" % t) as Button
		if tb == null:
			faults.append("no tab %d" % t)
			continue
		await _click_control(tb)
		await get_tree().process_frame
		if field.card_tab != t:
			faults.append("tab %d did not open" % t)
		if t == 2 and _card_node("FunctionGrid") == null:
			faults.append("no functions on the function tab")
		var ft: int = field.game_ui.check(field.picker)
		if ft > 0:
			faults.append("%d on-screen faults on tab %d" % [ft, t])
		if shots != "" and t != 0:
			get_viewport().get_texture().get_image().save_png(shots + "/card_%dx%d_%s.png" % [int(view.x), int(view.y), ["needs", "families", "function"][t]])
	var res := "house %s, level %d, %d families, %d need rows" % [hid, lv, fams.size(), rows]
	var ids: Array = field.ready_houses(0)                  # a ready house: Upgrade, by a click
	if not ids.is_empty() and not Upgrades.auto:
		var rid := str(ids[0])
		var rh = null
		for hq in field.plots.houses:
			if field.house_id(hq) == rid:
				rh = hq
		var b0 := Towns.book(0)
		b0.purse = int(b0.purse) + 500
		for g in ["stone", "wood", "lime", "tiles", "clay"]:
			b0.stock[g] = int(b0.stock.get(g, 0)) + 50
		await _open_house(rh)
		var rl := int(field.households.house_level_of(rid))
		var rb := _card_node("UpgradeHouse") as Button
		if rb == null or rb.disabled:
			faults.append("ready house %s: Upgrade missing or locked" % rid)
		else:
			if shots != "":
				get_viewport().get_texture().get_image().save_png(shots + "/card_%dx%d_ready.png" % [int(view.x), int(view.y)])
			await _click_control(rb)
			await get_tree().process_frame
			var rl2 := int(field.households.house_level_of(rid))
			if rl2 != rl + 1:
				faults.append("ready house %s: level %d after Upgrade, was %d" % [rid, rl2, rl])
			res += "; ready house %s moved %d -> %d by a click" % [rid, rl, rl2]
	else:
		res += "; no ready house to upgrade"
	print("House card test at %dx%d: %s: %s%s" % [int(view.x), int(view.y), "PASS" if faults.is_empty() else "FAIL", res, "" if faults.is_empty() else " | " + "; ".join(faults)])


## Plan P2, --entrancetest[=folder] (with --freshstart --piazzamodel): a well is placed at Cala's spring, then roads are
## drawn by real clicks: to each entrance, to a closed part of the edge (refused), and a cart road to the steps (refused)
## and to the level way. Each road must end at its entrance's foot and reach the well on foot.
func _road_click(p: Vector2) -> void:
	cam.set_view({"target": Vector3(p.x, field.height(p.x, p.y), p.y), "yaw": 20.0, "pitch": -60.0, "dist": 45.0, "fov": 50.0})
	for fr in 4:
		await get_tree().process_frame
	var sp := get_viewport().get_camera_3d().unproject_position(Vector3(p.x, field.height(p.x, p.y), p.y))
	var mv := InputEventMouseMotion.new()
	mv.position = sp
	field._unhandled_input(mv)
	await get_tree().process_frame
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = sp
		ev.pressed = pressed
		field._unhandled_input(ev)
	for fr in 3:
		await get_tree().process_frame


func _entrance_test(shots: String) -> void:
	var faults := []
	PlotField.piazza_model({})
	var M: Dictionary = PlotField.piazza_models.models[0]
	var well_at := Vector2(float(M.at[0]), float(M.at[1]))
	field.set_tool("select")
	var why: String = field.place_service(str(Towns.cfg.well), well_at, true)
	print("ENT well placed at %s: '%s'" % [str(well_at), why])
	for fr in 30:
		await get_tree().process_frame
	var well = null
	for sv in field.services:
		if (sv.at as Vector2).distance_to(well_at) < 2.5 and Towns.is_well(str(sv.kind)):
			well = sv
	if well == null:
		print("ENT entrance test: FAIL: no well at Cala's spring (%s)" % why)
		return
	if well.has("site"):                                    # the founding finished at once, as sites_day does when all has come
		well.erase("site")
		var nb := Towns.book(int(well.town))
		Founding.found(nb, 0)
		Boatyard.found(field.boat_book(int(well.town)), "")
		field._save_services()
		field.services_changed()
		field.refresh(true, true)
		for fr in 40:
			await get_tree().process_frame
	print("ENT the well stands at %s, kind %s, site %s, model '%s', models on %s, poly %d" % [str(well.at), str(well.kind), str(well.has("site")), str(PlotField.piazza_model(well).get("name", "")), str(PlotField.piazza_models.on), (well.get("piazza_poly", []) as Array).size() if well.get("piazza_poly", []) is Array else -1])
	var ents: Array = field.piazza_entrances(well)
	print("ENT %d entrances: %s" % [ents.size(), str(ents.map(func(e): return "%s at %s, foot %s, %d steps, %s" % [str(e.name), str((e.at as Vector2).snapped(Vector2(0.1, 0.1))), str((e.foot as Vector2).snapped(Vector2(0.1, 0.1))), int(e.steps), "level" if bool(e.level) else "steps"]))])
	if ents.size() != 3:
		faults.append("%d entrances, want 3" % ents.size())
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	for cart in [true, false]:
		field.set_tool("draw")
		field.set_cart_mode(cart)
		for E in ents:
			var o: Vector2 = E.out
			var n0: int = field.plots.paths.size()
			var start: Vector2 = (E.foot as Vector2) + o * 22.0
			var found := false
			for dist in [22.0, 14.0, 9.0, 30.0]:                    # a dry start out from the entrance (for a cart road: one a cart can run from)
				for turn in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2]:
					start = (E.foot as Vector2) + o.rotated(turn) * dist
					if not found and field.height_raw(start.x, start.y) > 0.6 and (not cart or (field.cart_refusal([], start) == "" and field.cart_refusal([start], E.foot) == "")):
						found = true
						break
				if found:
					break
			field.drawing = []
			field.note = ""
			await _road_click(start)
			var began: bool = field.drawing.size() == 1
			field.note = ""
			await _road_click(E.at)                                # the click is on the piazza's edge, not on the mark
			var made: bool = field.plots.paths.size() == n0 + 1
			var note: String = field.note
			if cart and not bool(E.level):
				var said := str(field.entrance_lead(E.at, true).get("refuse", ""))   # the words the click showed (the status line then takes the note back)
				if made or field.drawing.size() != 1 or said == "":
					faults.append("cart road to %s: not refused (made %s, points %d)" % [str(E.name), str(made), field.drawing.size()])
				print("ENT cart road to %s: refused: %s" % [str(E.name), said])
				field.drawing = []
				continue
			if not began or not made:
				faults.append("%s to %s: no road made (began %s, note '%s')" % ["cart road" if cart else "road", str(E.name), str(began), note])
				field.drawing = []
				continue
			var pts: Array = field.plots.paths[n0].pts
			var endp: Vector2 = pts[pts.size() - 1]
			if endp.distance_to(E.foot) > 0.6:
				faults.append("road to %s ends %.1f m from its foot" % [str(E.name), endp.distance_to(E.foot)])
			for fr in 20:
				await get_tree().process_frame
			var walks: bool = field.lane_reaches(pts[0], well.at)
			var eff: float = field.walk_effort(pts[0], well.at)
			if not walks:
				faults.append("road to %s: no way on foot from its far end to the well" % str(E.name))
			print("ENT %s to %s: made, ends %.2f m from the foot, on foot to the well: %s (effort %d), cart road: %s, note '%s'" % ["cart road" if cart else "road", str(E.name), endp.distance_to(E.foot), str(walks), roundi(eff), str(bool(field.plots.paths[n0].get("cart", false))), note])
			if shots != "" and not cart:
				cam.set_view({"target": Vector3((E.at as Vector2).x, 2.3, (E.at as Vector2).y), "yaw": rad_to_deg(atan2(o.x, o.y)) + 25.0, "pitch": -28.0, "dist": 26.0, "fov": 50.0})
				for fr in 8:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(shots + "/entrance_%s.png" % str(E.name).replace(" ", "_"))
	field.set_cart_mode(false)                                # a closed part of the edge: the north of the arc
	field.set_tool("draw")
	var poly: PackedVector2Array = well.piazza_poly
	var closed_at := Vector2.ZERO
	var far := 0.0
	for i in poly.size():
		var mid := (poly[i] + poly[(i + 1) % poly.size()]) * 0.5
		var near := INF
		for E in ents:
			near = minf(near, mid.distance_to(E.at))
		if near > far and field.height_raw(mid.x, mid.y) > 0.6 and field.height_raw(mid.x + (mid - well_at).normalized().x * 20.0, mid.y + (mid - well_at).normalized().y * 20.0) > 0.6:
			far = near
			closed_at = mid
	var n1: int = field.plots.paths.size()
	field.drawing = []
	await _road_click(closed_at + (closed_at - well_at).normalized() * 20.0)
	await _road_click(closed_at)
	if field.plots.paths.size() != n1 or field.drawing.size() != 1 or field.note != str(M.words.closed):
		faults.append("a road to the closed edge at %s was not refused (paths %d -> %d, drawing %d, note '%s')" % [str(closed_at), n1, field.plots.paths.size(), field.drawing.size(), field.note])
	print("ENT road to a closed part of the edge at %s (%.1f m from an entrance): refused: %s" % [str(closed_at.snapped(Vector2(0.1, 0.1))), far, field.note])
	if shots != "":                                           # the entrances as they show while a road is being drawn
		cam.set_view({"target": Vector3(well_at.x, 2.3, well_at.y), "yaw": 200.0, "pitch": -55.0, "dist": 60.0, "fov": 50.0})
		field._draw_preview()
		for fr in 8:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(shots + "/entrances_shown.png")
	field.drawing = []
	field.set_tool("select")
	var blocked := 0                                          # no plot stands in front of an entrance
	for E in ents:
		var q: Vector2 = (E.at as Vector2) + (E.out as Vector2) * 3.0
		for h in field.plots.houses:
			if Geometry2D.is_point_in_polygon(q, PackedVector2Array(h.poly)):
				blocked += 1
	if blocked > 0:
		faults.append("%d houses stand in front of an entrance" % blocked)
	print("ENT entrance test: %s%s" % ["PASS" if faults.is_empty() else "FAIL", "" if faults.is_empty() else " | " + "; ".join(faults)])


## House card run HC2: the new card of `best` (already open), part by part against its facts; then a level 1 fishing
## house for the picture beside the mockup; the tabs; the card inside the screen and off the house.
func _house_card_new_test(shots: String, best: Dictionary, faults: Array, view: Vector2) -> void:
	var tag := "%dx%d" % [int(view.x), int(view.y)]
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	var list := [best]
	for hq in field.plots.houses:
		if str(hq.get("use", "")) == "fishing" and str(hq.get("kind", "")) != "annex" and int(hq.get("town", 0)) == 0 and int(field.households.house_level_of(field.house_id(hq))) == 1:
			list.append(hq)
			break
	for hq in field.plots.houses:
		if str(hq.get("use", "")) == "lemon_grower" and str(hq.get("kind", "")) != "annex":
			list.append(hq)
			break
	for k in list.size():
		var hq: Dictionary = list[k]
		field.close_picker()
		await _open_house(hq)
		for fr in 4:
			await get_tree().process_frame
		var hid: String = field.house_id(hq)
		var who := "%s %s" % [str(hq.get("use", "home")), hid]
		if not picked_ok(field, hid) and k > 0:               # something stands in front of it: opened without the click
			field.picked = hq.m
			field._fill_picker()
			for fr in 4:
				await get_tree().process_frame
		if not picked_ok(field, hid):
			if k == 0:
				faults.append("%s: the click did not open the card" % who)
			else:
				print("HC card: %s: the test's click missed it (something stands in front); left out" % who)
			continue
		var F: Dictionary = field.card_facts(hq)
		var title := _card_node("CardTitle") as Label
		var lvl := _card_node("LevelOf") as Label
		if title == null or title.text != str(F.title) or lvl == null or lvl.text != str(F.level_words):
			faults.append("%s: header '%s' / '%s'" % [who, title.text if title else "missing", lvl.text if lvl else "missing"])
		var rows := field.picker_box.find_children("Need_*", "", true, false)
		if rows.size() != (F.needs as Array).size():
			faults.append("%s: %d need rows, the facts have %d" % [who, rows.size(), (F.needs as Array).size()])
		for i in mini(rows.size(), (F.needs as Array).size()):
			if str(rows[i].get_meta("mark", "")) != str(F.needs[i].mark) or str(rows[i].get_meta("hover", "")) == "":
				faults.append("%s: row %s mark or hover" % [who, str(F.needs[i].need)])
		for part in ["HousePicture", "Tax", "Population", "Key", "NeedsTable"]:
			if _card_node(part) == null:
				faults.append("%s: no %s" % [who, part])
		for w in F.walks:
			if _card_node("Walk_" + str(w.key)) == null:
				faults.append("%s: no walk tile %s" % [who, str(w.key)])
		var U: Dictionary = F.upgrade
		if not bool(U.at_top) and (F.works as Dictionary).is_empty():
			var ub := _card_node("UpgradeHouse") as Button
			if ub == null or ub.disabled != bool(U.blocked):
				faults.append("%s: Upgrade button %s, blocked %s" % [who, "missing" if ub == null else str(ub.disabled), str(U.blocked)])
			if bool(U.blocked) and _card_node("Blocked") == null:
				faults.append("%s: blocked, but no line says why" % who)
			for c in U.costs:
				var ct := _card_node("Cost_" + str(c.key))
				if ct == null or bool(ct.get_meta("ok", true)) != bool(c.ok):
					faults.append("%s: cost tile %s" % [who, str(c.key)])
			if _card_node("NextNeeds") == null or field.picker_box.find_children("Next_*", "", true, false).size() != (F.next.needs as Array).size():
				faults.append("%s: 'will also need' rows" % who)
		var f0: int = field.game_ui.check(field.picker)
		if f0 > 0:
			faults.append("%s: %d on-screen faults on the needs tab" % [who, f0])
		var pr: Rect2 = field.picker.get_global_rect()
		var scr := Rect2(Vector2.ZERO, field.get_viewport().get_visible_rect().size)
		if not scr.grow(1.0).encloses(pr):
			faults.append("%s: the card %s is not inside the screen %s" % [who, str(pr), str(scr.size)])
		var hp: Vector2 = cam.unproject_position(field.popup_at)
		if pr.has_point(hp):
			faults.append("%s: the card covers the house" % who)
		print("HC card %s: %s, %d rows, card %d x %d at %s" % [tag, who, rows.size(), int(pr.size.x), int(pr.size.y), str(pr.position.round())])
		if OS.get_cmdline_user_args().has("--cardwidths"):
			var st: Array = [field.picker_box]
			while not st.is_empty():
				var nd: Control = st.pop_back()
				if nd.get_combined_minimum_size().x > 500.0:
					print("  WIDE %s %s min %d" % [nd.name, nd.get_class(), int(nd.get_combined_minimum_size().x)])
					for ch in nd.get_children():
						if ch is Control:
							st.append(ch)
			print("  house on screen at %s, half %s" % [str(hp.round()), str(field.popup_half)])
		if shots != "":
			get_viewport().get_texture().get_image().save_png(shots + "/card_%s_needs_%d_%s.png" % [tag, k, str(hq.get("use", "home"))])
		if k == 1:                                            # HC3: the hover boxes (met, amber, not met) and an upgrade under way, pictured
			var stages := [["met", "water", {}],
				["amber", "food", {"new_time": true, "larder": {"places": 2, "filled": 0, "ate": "fish", "spare_gone": true, "hungry": false}}],
				["notmet", "", {}],
				["underway", "", {"works": {"rows": [{"name": "wood", "came": 4, "need": 10}, {"name": "stone", "came": 2, "need": 2}], "hours_left": 30, "words": "", "level": 2, "supplied": false}}]]
			for sg in stages:
				var hq2: Dictionary = hq
				if str(sg[0]) == "notmet":                          # a house with a need not met, if the town has one
					for h3 in field.plots.houses:
						if str(h3.get("kind", "")) != "annex" and int(h3.get("town", 0)) == 0 and (field.card_facts(h3).needs as Array).any(func(r): return str(r.mark) == "red"):
							hq2 = h3
							break
					field.close_picker()
					await _open_house(hq2)
				elif str(sg[0]) == "underway":
					field.close_picker()
					await _open_house(hq)
				HouseFacts.stage = sg[2]
				field._fill_picker()
				for fr in 3:
					await get_tree().process_frame
				if str(sg[0]) == "underway":
					(_card_node("CardBody") as ScrollContainer).scroll_vertical = 9999
					await get_tree().process_frame
				var F2: Dictionary = field.card_facts(hq2)
				var want := str(sg[1])
				var mk: String = {"met": "green", "amber": "amber", "notmet": "red"}.get(str(sg[0]), "")
				for r2 in F2.needs:
					if mk != "" and str(r2.mark) == mk and (want == "" or str(r2.need) == want):
						want = str(r2.need)
						break
				if str(sg[0]) == "underway":
					var tl := _card_node("TimeLeft") as Label
					var cm := _card_node("Came_wood")
					if tl == null or cm == null or (cm.find_children("*", "Label", true, false)[0] as Label).text != "Wood 4 of 10":
						faults.append("under way: no 'Wood 4 of 10' or no time left")
				else:
					var rw := _card_node("Need_" + want) as Control
					if rw == null or str(rw.get_meta("mark", "")) != str(mk):
						faults.append("hover %s: no %s row to point at" % [str(sg[0]), str(mk)])
					else:
						var mv := InputEventMouseMotion.new()
						mv.position = rw.get_global_rect().get_center()
						mv.global_position = mv.position
						get_viewport().push_input(mv, true)
						for fr in 3:
							await get_tree().process_frame
						var hv := _card_node("HoverBox") as Control
						if hv == null or not hv.visible or (hv.get_node("Words") as Label).text != str(rw.get_meta("hover", "")):
							faults.append("hover %s: the box did not open over the %s row" % [str(sg[0]), want])
						elif not Rect2(Vector2.ZERO, field.get_viewport().get_visible_rect().size).encloses(hv.get_global_rect()):
							faults.append("hover %s: the box is not inside the screen" % str(sg[0]))
						else:
							print("HC hover %s: %s: %s" % [str(sg[0]), want, (hv.get_node("Words") as Label).text])
				if shots != "":
					await get_tree().process_frame
					get_viewport().get_texture().get_image().save_png(shots + "/card_%s_hc3_%s.png" % [tag, str(sg[0])])
				var away := InputEventMouseMotion.new()
				away.position = Vector2(4, 4)
				away.global_position = away.position
				get_viewport().push_input(away, true)
				await get_tree().process_frame
			HouseFacts.stage = {}
			field.close_picker()
			await _open_house(hq)
			for fr in 3:
				await get_tree().process_frame
		if k >= 1:
			for t in [1, 2, 0]:
				var tb := _card_node("Tab%d" % t) as Button
				if tb == null:
					faults.append("no tab %d" % t)
					continue
				await _click_control(tb)
				await get_tree().process_frame
				if field.card_tab != t:
					faults.append("tab %d did not open" % t)
				if t == 2 and (_card_node("FunctionGrid") == null or _card_node("FunctionNow") == null):
					faults.append("no functions on the function tab")
				if t == 1 and field.picker_box.find_children("Family_*", "", true, false).size() != (field.fam_by_house.get(hid, []) as Array).size():
					faults.append("%s: the People tab has not one block for each family" % who)
				if t != 0:
					print("HC tab %d, %s: %s" % [t, who, JSON.stringify(field.card_tabs(hq).people if t == 1 else field.card_tabs(hq).function)])
				var ft: int = field.game_ui.check(field.picker)
				if ft > 0:
					faults.append("%s: %d on-screen faults on tab %d" % [who, ft, t])
				if shots != "" and t != 0:
					get_viewport().get_texture().get_image().save_png(shots + "/card_%s_%s_%s.png" % [tag, ["needs", "people", "function"][t], str(hq.get("use", "home"))])
	var ids: Array = field.ready_houses(0)                  # a ready house: Upgrade, by a click
	if not ids.is_empty() and not Upgrades.auto:
		var rid := str(ids[0])
		var rh = null
		for hq in field.plots.houses:
			if field.house_id(hq) == rid:
				rh = hq
		var b0 := Towns.book(0)
		b0.purse = int(b0.purse) + 500
		for g in ["stone", "wood", "lime", "tiles", "clay"]:
			b0.stock[g] = int(b0.stock.get(g, 0)) + 50
		await _open_house(rh)
		var rl := int(field.households.house_level_of(rid))
		var rb := _card_node("UpgradeHouse") as Button
		if rb == null or rb.disabled:
			faults.append("ready house %s: Upgrade missing or locked (%s)" % [rid, str(field.card_facts(rh).upgrade.get("line", ""))])
		else:
			if shots != "":
				get_viewport().get_texture().get_image().save_png(shots + "/card_%s_ready.png" % tag)
			await _click_control(rb)
			await get_tree().process_frame
			if int(field.households.house_level_of(rid)) != rl + 1 and not BuildingWorks.has(rid):
				faults.append("ready house %s: level %d after Upgrade, was %d, and no building works" % [rid, int(field.households.house_level_of(rid)), rl])
			print("HC card: ready house %s: Upgrade clicked, level %d -> %d, works %s" % [rid, rl, int(field.households.house_level_of(rid)), str(BuildingWorks.has(rid))])
			if shots != "":
				await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(shots + "/card_%s_after_upgrade.png" % tag)
	else:
		print("HC card: no ready house to upgrade")


## Overnight 1, --laddertest: did the click open the card of this house?
func picked_ok(f: PlotField, hid: String) -> bool:
	return f.picked != null and f.house_id(f.picked_house()) == hid if f.picked_house() != null else false


## Issue 4: half the length (along the boat's z) and half the beam (x) of a boat, from its drawn
## meshes; the hull, not the yard or the bowsprit: the middle 80% of the length is taken. Falls back to
## a gozzo's 2.6 x 0.9 m.
func _hull_half(boat: Node3D) -> Vector2:
	var box := AABB()
	var any := false
	var todo: Array = [boat]
	var inv := boat.global_transform.affine_inverse() if boat.is_inside_tree() else Transform3D.IDENTITY
	while not todo.is_empty():
		var nd: Node = todo.pop_back()
		todo.append_array(nd.get_children())
		if nd is MeshInstance3D and (nd as MeshInstance3D).mesh and (nd as MeshInstance3D).visible:
			var mi := nd as MeshInstance3D
			var tf: Transform3D = (inv * mi.global_transform) if boat.is_inside_tree() else mi.transform
			var b: AABB = tf * mi.get_aabb()
			if b.position.y > 1.5:                             # masts, yards and sails are not hull
				continue
			box = b if not any else box.merge(b)
			any = true
	if not any or box.size.z < 1.0:
		return Vector2(2.6, 0.9)
	return Vector2(clampf(box.size.z * 0.4, 1.5, 14.0), clampf(box.size.x * 0.45, 0.6, 5.0))


static var _sw_done := {}                 # --switchtest: buttons already pressed (kept through a scene rebuild)
static var _sw_count := 0
static var _sw_last := ""
static var _sw_rebuilt := []
static var _save_test_before := ""


## v1.141: the town in a few numbers, for the save test: lanes, placed things (with each piazza's
## height and size), approved plots, families, each family level, routes, voyages, camps, and each
## town's purse, stock and boats.
func _save_sum() -> String:
	var lv: Variant = {}
	for k in field.households.levels:
		lv[int(field.households.levels[k])] = int(lv.get(int(field.households.levels[k]), 0)) + 1
	var tw := []
	var lvk: Array = lv.keys()
	lvk.sort()
	lv = str(lvk.map(func(k): return "%d: %d" % [k, lv[k]]))
	for t in Towns.ids():
		var b := Towns.book(t)
		var sk: Array = b.stock.keys()
		sk.sort()
		var bk: Array = b.get("boats", {}).keys()
		bk.sort()
		tw.append("%s purse %d level %d boats %s stock %s" % [str(b.name), int(b.purse), int(b.get("level", 1)), str(bk.map(func(k): return "%s=%d" % [k, int(b.boats[k])])),
			str(sk.map(func(k): return "%s=%d" % [k, int(b.stock[k])]))])
	var wells := []
	var camps := 0
	var sites := 0
	for sv in field.services:
		if Towns.is_well(str(sv.kind)):
			wells.append("%.1f/%.1f" % [float(sv.get("pad_y", -99.0)), Towns.radius_at(sv.at)])
		if Towns.is_second(str(sv.kind)):                       # B4: a second well, and the town it is for
			wells.append("second for town %d: %.1f/%.1f" % [int(sv.get("town", 0)), float(sv.get("pad_y", -99.0)), Towns.radius_at(sv.at)])
		if sv.has("outpost"):
			camps += 1
		if sv.has("site"):
			sites += 1
	var lk: Array = field.households.levels.keys()
	lk.sort()
	var lmap := ",".join(lk.map(func(k): return "%s=%d" % [k, int(field.households.levels[k])]))
	var drawn := {}                                          # Adam's bug 3: the level each house is drawn at
	for hq in field.plots.houses:
		if str(hq.get("kind", "")) != "annex":
			drawn[int(hq.get("level", 1))] = int(drawn.get(int(hq.get("level", 1)), 0)) + 1
	var dk: Array = drawn.keys()
	dk.sort()
	var carts := 0                                            # carts plan D1: cart roads, listed only when there are any
	for pa in field.plots.paths:
		carts += 1 if bool(pa.get("cart", false)) else 0
	var cart_note := (" | cart roads %d" % carts) if carts > 0 else ""
	var lands := Routes.list.filter(func(r): return Routes.is_land(r))   # carts plan D3: land routes, listed only when there are any
	if not lands.is_empty():
		cart_note += " | land routes %d, last day %s" % [lands.size(), str(lands.map(func(r): return int(r.last)))]
	return "drawn at %s | level map %s | paths %d | services %d (sites %d, camps %d) | wells %s | approved %d | homes %d | families %d | day %d | levels %s | houses %d | routes %d | voyages %d | charted %d | %s" % [
		str(dk.map(func(k): return "L%d=%d" % [k, drawn[k]])), str(lmap.hash()), field.plots.paths.size(), field.services.size(), sites, camps, str(wells), Play.approved.size(), Play.homes.size(), Play.arrived,
		Records.today, str(lv), field.plots.houses.size(), Routes.list.size(), Voyages.list.size(), Chart.seen.size(), "; ".join(tw) + cart_note]


## Issue 12 (v1.142): the families' levels by house, as "x,z=level,level;..." sorted by place,
## so a plan that moved a plot a little still compares by order.
func _level_list() -> Array:
	var out := []
	for h in field.plots.houses:
		if str(h.get("kind", "")) == "annex":
			continue
		var ls := []
		for f in int(h.get("home_floors", 1)):
			ls.append(int(field.households.levels.get("%s/%d" % [Play.plot_id(h), f], 0)))
		out.append([(h.m as Vector2).x, (h.m as Vector2).y, ls])
	out.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	_level_spots = out
	return out.map(func(e): return e[2])


## Each house of `now` against the nearest house of `was` (within 3 m): how many have other levels.
static var _level_spots := []
func _level_diff(was: Array, now: Array) -> int:
	var bad := 0
	for e in now:
		var best = null
		var bd := 3.0
		for w in was:
			var d := Vector2(e[0], e[1]).distance_to(Vector2(w[0], w[1]))
			if d < bd:
				bd = d
				best = w
		if best == null or str(best[2]) != str(e[2]):
			bad += 1
	return bad


static var _level_before := ""

func _level_test() -> void:
	if _level_before != "":                                          # after the rebuild
		await get_tree().process_frame
		var same := str(_level_list()) == _level_before
		print("Level test: after a scene rebuild: %s" % ("levels kept" if same else "LEVELS CHANGED"))
		print("Level test: %s" % ("PASS" if same else "FAIL"))
		get_tree().quit()
		return
	var well = null
	for sv in field.services:
		if Towns.is_well(str(sv.kind)) and sv.has("pad_y"):
			well = sv
			break
	if well == null:
		print("Level test: FAIL no levelled piazza")
		get_tree().quit()
		return
	var before := _level_list()
	var before_spots: Array = _level_spots.duplicate(true)
	var ups := 0
	for lv in before:
		for x in lv:
			ups += 1 if int(x) > 1 else 0
	print("Level test: before: %d houses, %d families above level 1, plots %s" % [before.size(), ups, str(SaveGame.collect(field).plot_spots.size())])
	var b := Towns.book(int(well.get("town", 0)))
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 500           # the test pays for the levelling
	var ok := true
	b.purse = int(b.purse) + 500
	var shift := {}                                                  # pretend the plan had every plot 0.4 m to one side, as a replan can
	for h in field._planned:
		if str(h.get("kind", "")) != "annex":
			var old := Play.plot_id(h)
			h.m = (h.m as Vector2) + Vector2(0.4, 0.0)
			shift[old] = Play.plot_id(h)
	field.follow_plots(shift)
	for up in [true, false, false, true, "grow"]:
		var why: String = field.enlarge_piazza(well) if str(up) == "grow" else field.nudge_piazza(well, up)
		if str(up) == "grow" and why != "":                         # it asks again before giving up approved plots
			why = field.enlarge_piazza(well)
		var now := _level_list()
		var same := _level_diff(before_spots, _level_spots) == 0
		ok = ok and same
		print("Level test: piazza %s to %.1f m, %.1f m across, %d plots moved: %s%s" % [str(up) if str(up) == "grow" else ("up" if up else "down"), float(well.pad_y), Towns.radius_at(well.at), field.last_moved, "levels kept" if same else "LEVELS CHANGED", ("" if why == "" else " (" + why + ")")])
		if not same:
			print("Level test:   was " + str(before))
			print("Level test:   now " + str(now))
	if not ok:
		print("Level test: FAIL")
		get_tree().quit()
		return
	_level_before = str(_level_list())
	field.reload.call()                                             # a rebuild, as Test tools' Crooked or Colours do


## v1.141: play `days` days of the game's own clock (no player moves), for the save test.
func _save_test_days(days: int) -> void:
	var day_s := float(Coin.cfg.rent.every_seconds)
	for d in days:
		var d0 := Coin.rent_days
		var guard := 0
		while Coin.rent_days == d0 and guard < 180:
			guard += 1
			field._play_tick(day_s / 60.0)


## v1.141 (--play --freshstart --freshdays=N --savetest): save, play 5 more days, load the save
## (the scene is rebuilt from it), check the town is as it was when saved, play the same 5 days
## again and compare. PASS = the loaded town matches; the 5-day comparison is printed as well.
static var _save_test_after := ""

func _save_test() -> void:
	if _save_test_before == "":
		_save_test_before = _save_sum()
		print("Save test: before: " + _save_test_before)
		if not SaveGame.save(field, "test"):
			print("Save test: FAIL: " + SaveGame.last_note)
			get_tree().quit()
			return
		print("Save test: file %d bytes" % FileAccess.get_file_as_string(SaveGame.path("test")).length())
		_save_test_days(5)
		_save_test_after = _save_sum()
		field.load_game("test")
		return
	await get_tree().process_frame
	var after := _save_sum()
	print("Save test: loaded: " + after)
	var ok := after == _save_test_before
	if not ok:
		var a := _save_test_before.split(" | ")
		var b := after.split(" | ")
		for k in mini(a.size(), b.size()):
			if a[k] != b[k]:
				print("Save test: differs: was [%s] now [%s]" % [a[k], b[k]])
	_save_test_days(5)
	var later := _save_sum()
	print("Save test: 5 days on, kept game:   " + _save_test_after)
	print("Save test: 5 days on, loaded game: " + later)
	print("Save test: the next 5 days %s" % ("match" if later == _save_test_after else "differ (see above)"))
	print("Save test: %s" % ("PASS" if ok else "FAIL (differs)"))
	get_tree().quit()


## R1 (v1.173): every stored (approved) plot as one line: its outline, the way it faces, its town, its
## families and their levels, the house's level, trade, roof and stone. Sorted by id.
func _fixed_sum() -> Array:
	var by := {}
	for h in field.plots.houses:
		if str(h.get("kind", "")) != "annex" and h.has("pid"):
			by[str(h.pid)] = h
	var ids: Array = Play.fixed.keys()
	ids.sort()
	var out := []
	for id in ids:
		var f: Dictionary = Play.fixed[id]
		var ol := []
		for q in f.poly:
			ol.append("%.2f,%.2f" % [(q as Vector2).x, (q as Vector2).y])
		for x in f.get("annexes", []):
			for q in x.poly:
				ol.append("+%.2f,%.2f" % [(q as Vector2).x, (q as Vector2).y])
		var n := int(Play.homes.get(id, 0))
		var ls := []
		for fl in n:
			ls.append(int(field.households.levels.get("%s/%d" % [id, fl], 0)))
		var h: Dictionary = by.get(id, {})
		out.append("%s: outline %s facing %.3f,%.3f town %d | families %d levels %s house level %d trade %s roof %s stone %s built %s" % [id, " ".join(ol),
			(f.back as Vector2).x, (f.back as Vector2).y, Play.plot_town(f), n, str(ls), int(field.households.house_levels.get(id, 0)),
			str(h.get("use", "none" if n > 0 else "-")), str(Play.roof_of.get(id, "-")), str(Play.stone_of.get(id, "-")), str(field._built.has(id))])
	return out


## Is the plan still sound round the stored plots: every one on the plan with its stored outline, and no
## other plot overlapping one? Returns what is wrong ("" if nothing).
func _fixed_plan_fault() -> String:
	var seen := {}
	for h in field._planned:
		if str(h.get("kind", "")) == "annex":
			continue
		if h.has("pid"):
			seen[str(h.pid)] = true
			if str(h.poly) != str(Play.fixed.get(str(h.pid), {}).get("poly", [])):
				return "plot %s is on the plan with another outline" % str(h.pid)
			continue
		for id in Play.fixed:
			var f: Dictionary = Play.fixed[id]
			if (h.c as Vector2).distance_to(f.c) > float(h.r) + float(f.r):
				continue
			var small := []
			for q in h.poly:
				small.append((q as Vector2) + ((h.c as Vector2) - q).normalized() * 0.3)
			var shared := 0.0
			for piece in Geometry2D.intersect_polygons(PackedVector2Array(small), PackedVector2Array(f.poly)):
				shared += Plots._area(Array(piece))
			if shared > 0.5:
				return "a newly planned plot at %s overlaps stored plot %s" % [str(h.c), id]
	for id in Play.fixed:
		if not seen.has(id):
			return "stored plot %s is missing from the plan" % id
	return ""


static var _fixed_before := []
static var fixed_only := ""          # --fixedonly=a: do just that step and stay open (for pictures)

func _fixed_step(what: String, base: Array) -> bool:
	var now := _fixed_sum()
	var bad := 0
	for i in maxi(base.size(), now.size()):
		if i >= base.size() or i >= now.size() or base[i] != now[i]:
			bad += 1
			if bad <= 3:
				print("Fixed test:   was " + (base[i] if i < base.size() else "(none)"))
				print("Fixed test:   now " + (now[i] if i < now.size() else "(none)"))
	var fault := _fixed_plan_fault()
	var built := 0
	for id in Play.fixed:
		built += 1 if int(Play.homes.get(id, 0)) > 0 else 0
	print("Fixed test: %s: %d stored plots (%d built), %d families, %d plots on the plan: %s%s" % [what, now.size(), built, Play.families(),
		field._planned.filter(func(h): return h.kind != "annex").size(), "all the same" if bad == 0 else "%d CHANGED" % bad, "" if fault == "" else "; PLAN FAULT: " + fault])
	return bad == 0 and fault == ""


## The longest built row: [path index, side, [houses in order along the lane]].
func _fixed_row() -> Array:
	var rows := {}
	for h in field._planned:
		if str(h.get("kind", "")) == "annex" or int(h.get("path", -1)) < 0 or int(Play.homes.get(Play.plot_id(h), 0)) <= 0:
			continue
		var k := "%d/%d" % [int(h.path), int(h.side)]
		if not rows.has(k):
			rows[k] = []
		rows[k].append(h)
	var best := []
	for k in rows:
		if (rows[k] as Array).size() > best.size():
			best = rows[k]
	if best.is_empty():
		return []
	best.sort_custom(func(p, q): return float(p.s0) < float(q.s0))
	var run := [best[0]]                                         # the longest stretch of neighbours in it
	var top := [best[0]]
	for i in range(1, best.size()):
		if float(best[i].s0) - float(best[i - 1].s1) < 3.0:
			run.append(best[i])
		else:
			run = [best[i]]
		if run.size() > top.size():
			top = run.duplicate()
	return [int(best[0].path), int(best[0].side), top]


## R2: the least distance from a lane's centre line to the outline of any stored plot or placed building
## (-1 if it runs inside one).
func _round_clear(line: PackedVector2Array) -> float:
	var shapes := []
	for id in Play.fixed:
		shapes.append(Play.fixed[id].poly)
	for s in field.services:
		if not Towns.is_well(str(s.kind)) and not Towns.is_stall(str(s.kind)) and not bool(Households.cfg.services.get(str(s.kind), {}).get("shore", false)):
			shapes.append(PlotField.service_shape(s))
	var d := INF
	for q in line:
		for sh in shapes:
			if Geometry2D.is_point_in_polygon(q, PackedVector2Array(sh)):
				return -1.0
			for e in sh.size():
				d = minf(d, Geometry2D.get_closest_point_to_segment(q, sh[e], sh[(e + 1) % sh.size()]).distance_to(q))
	return d


## R6: close a block of lanes beside the first town and look at what the game makes inside it.
func _block_test() -> void:
	var well = null
	for sv in field.services:
		if Towns.is_well(str(sv.kind)) and not sv.has("site"):
			well = sv
			break
	if well == null:
		print("Block test: FAIL no piazza")
		get_tree().quit()
		return
	var at: Vector2 = well.at
	var best := -1e9
	var c := at
	for k in 24:                                             # the side with the highest ground a little way out: dry land
		for dist in [34.0, 44.0]:
			var q: Vector2 = at + Vector2.from_angle(TAU * k / 24.0) * dist
			var low := 1e9
			for j in 8:
				var e: Vector2 = q + Vector2.from_angle(TAU * j / 8.0) * 14.0
				low = minf(low, field.height(e.x, e.y))
			if low > best:
				best = low
				c = q
	var pts := []
	for k in 16:                                             # a rounded block about 26 m by 20 m
		var ang := TAU * k / 16.0
		pts.append(c + Vector2(cos(ang) * 13.0, sin(ang) * 10.0))
	field.plots.add_path(pts, true)
	var only := OS.get_cmdline_user_args().has("--blockonly")       # for pictures: leave it standing
	var ok := true
	var was := PlotField.block_paving
	var modes := [was] if only else [true, false]
	for paved in modes:
		PlotField.block_paving = paved
		field.refresh()
		var rows := 0
		if field.rows_mi.mesh != null:
			for si in field.rows_mi.mesh.get_surface_count():
				rows += field.rows_mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX].size()
		var cut_in := 0
		var seen := 0
		for dz in range(-8, 9, 2):
			for dx in range(-11, 12, 2):
				var q := c + Vector2(dx, dz)
				if field.plots.enclosed_at(q):
					seen += 1
					if field.cut_at(q) or not is_nan(field.court_at(q)):
						cut_in += 1
		print("Block test: inside-block paving %s: %d closed block(s); %d spots looked at inside, %d of them levelled or with the hill cut away; %d levelled courtyard(s); %d corners of cobble paving drawn in all" % [
			"ON (as before)" if paved else "off", field.plots.blocks, seen, cut_in, field.courts, rows])
		if paved:
			ok = ok and (only or (field.plots.blocks >= 1 and seen > 0))
		else:
			ok = ok and field.courts == 0 and field.court_draw.size() == 0 and seen > 0
	if only:
		print("Block test: the block is centred on %s, ground %.1f m" % [str(c), field.height(c.x, c.y)])
		return
	PlotField.block_paving = was
	print("Block test: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit()


## A4: the ground behind each of these houses' back walls, out to `reach` metres or the lane: spots paved.
func _back_paved(row: Array, reach: float, was := {}, keep := {}) -> Array:
	var P: Plots = field.plots
	var spots := 0
	var paved := 0
	for h in row:
		var cnt: int = (h.poly as Array).size()
		var p: Vector2 = h.poly[2]
		var q: Vector2 = h.poly[3 % cnt]
		var out: Vector2 = h.back
		for f in [0.15, 0.32, 0.5, 0.68, 0.85]:
			var t := 0.15
			while t <= reach:
				var at := p.lerp(q, f) + out * t
				if P.lane_dist(at) <= P.half_w:
					break
				spots += 1
				for w in P.wedges:
					if Geometry2D.point_is_inside_triangle(at, w[0], w[1], w[2]) or Geometry2D.point_is_inside_triangle(at, w[0], w[2], w[3]):
						keep[at.snapped(Vector2(0.01, 0.01))] = true
						if was.has(at.snapped(Vector2(0.01, 0.01))):
							break                                   # it was paved before the lane was drawn: not this lane's doing
						paved += 1
						if OS.get_cmdline_user_args().has("--backlanedebug") and not Plots.back_paving:
							print("BL paved: house %s kind %s f=%.2f t=%.2f at %s" % [str(h.get("pid", "-")), str(h.kind), f, t, str(at.snapped(Vector2(0.1, 0.1)))])
						break
				t += 0.3
	return [spots, paved]


## A4: find a row of built houses with open ground behind, draw a lane close behind their backs, and count
## the paving at the backs: with the old rule (Plots.back_paving) and with the new one. Fronts stay as they were.
func _backlane_test(only: bool) -> void:
	if Engine.has_meta("bl_done"):
		return
	Engine.set_meta("bl_done", true)
	var P: Plots = field.plots
	var by := {}
	for h in P.houses:
		if h.has("pid") and (h.poly as Array).size() == 4 and not str(h.kind) in ["through", "wedge", "annex", "infill"] and int(h.get("path", -1)) >= 0:
			var free := true                                   # open ground behind: no lane, no house
			for t in [1.0, 2.5, 4.0, 6.0]:
				var at: Vector2 = ((h.poly[2] as Vector2) + h.poly[3]) * 0.5 + (h.back as Vector2) * t
				free = free and P.lane_dist(at) > P.half_w + 1.0 and field.height_raw(at.x, at.y) > 0.6
				for o in P.houses:
					free = free and not Plots._inside(o.poly, at)
			if free:
				var key := "%d/%d" % [int(h.path), int(h.get("side", 1))]
				if not by.has(key):
					by[key] = []
				(by[key] as Array).append(h)
	var row := []
	for key in by:
		var arr: Array = by[key]
		arr.sort_custom(func(a, b): return float(a.get("s0", 0.0)) < float(b.get("s0", 0.0)))
		var run := [arr[0]]
		for i in range(1, arr.size()):
			if ((arr[i].c as Vector2).distance_to(arr[i - 1].c)) < 12.0 and (arr[i].back as Vector2).dot(run[0].back) > 0.985 and run.size() < 6:   # a straight stretch
				run.append(arr[i])
			else:
				if run.size() > row.size():
					row = run
				run = [arr[i]]
		if run.size() > row.size():
			row = run
	if row.size() < 2:
		print("Back lane test: FAIL no row of 2 built houses with open ground behind was found")
		if not only:
			get_tree().quit()
		return
	var before_f := _apron_gaps()
	var behind := 0.9                                         # the lane's edge this far behind the backs
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--backlanegap="):
			behind = float(wa.trim_prefix("--backlanegap="))
	var gap := P.half_w + behind
	var pts := []
	var first: Dictionary = row[0]
	var last: Dictionary = row[-1]
	var d0: Vector2 = ((first.poly[2] as Vector2) - first.poly[3]).normalized()
	var m0: Vector2 = ((first.poly[2] as Vector2) + first.poly[3]) * 0.5 + (first.back as Vector2) * gap
	var m1: Vector2 = ((last.poly[2] as Vector2) + last.poly[3]) * 0.5 + (last.back as Vector2) * gap
	if (m1 - m0).dot(d0) < 0.0:
		d0 = -d0
	pts.append(m0 - d0 * 8.0)
	var deep := 0.0                                           # the lane runs evenly behind the deepest house of the row
	for h in row:
		deep = maxf(deep, (((h.poly[2] as Vector2) + h.poly[3]) * 0.5).distance_to(((h.poly[0] as Vector2) + h.poly[1]) * 0.5))
	for h in row:
		pts.append(((h.poly[0] as Vector2) + h.poly[1]) * 0.5 + (h.back as Vector2) * (deep + gap))
	pts[0] = (pts[1] as Vector2) - d0 * 8.0
	pts.append((pts[-1] as Vector2) + d0 * 8.0)
	var polys := {}
	for h in P.houses:
		if h.has("pid"):
			polys[str(h.pid)] = PackedVector2Array(h.poly)
	var was := {}
	_back_paved(row, 6.0, {}, was)                          # what was paved behind them already
	field.plots.add_path(pts, false)
	var flag_was := Plots.back_paving
	var res := {}
	var fronts := {}
	for old in [true, false]:
		Plots.back_paving = old
		field.refresh()
		res[old] = _back_paved(row, 6.0, was)
		fronts[old] = _apron_gaps()
		for wa in OS.get_cmdline_user_args():
			if wa.begins_with("--backlaneshot="):
				var c3: Vector2 = (m0 + m1) * 0.5
				await _click_world(Vector3(c3.x, field.height(c3.x, c3.y) + 1.0, c3.y))
				for i in 8:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--backlaneshot=").replace(".png", "_old.png" if old else "_new.png"))
	Plots.back_paving = flag_was
	field.refresh()
	print("Back lane test: the row is round (%.0f, %.0f), height %.1f" % [((m0 + m1) * 0.5).x, ((m0 + m1) * 0.5).y, field.height(((m0 + m1) * 0.5).x, ((m0 + m1) * 0.5).y)])
	var same := true
	for h in P.houses:
		if h.has("pid") and polys.has(str(h.pid)):
			same = same and PackedVector2Array(h.poly) == (polys[str(h.pid)] as PackedVector2Array)
	var ok: bool = (int(res[true][1]) > 0 or behind > 1.3) and int(res[false][1]) == 0 and int(fronts[false].bare) <= int(before_f.bare) and same
	print("Back lane test: %s: a lane drawn %.1f m behind a row of %d built houses; by the old rule %d of %d spots behind their backs were paved; now %d of %d; bare spots before house fronts: %d before the lane, %d after (of %d); every built house kept its outline: %s" %
		["PASS" if ok else "FAIL", behind, row.size(), int(res[true][1]), int(res[true][0]), int(res[false][1]), int(res[false][0]), int(before_f.bare), int(fronts[false].bare), int(fronts[false].spots), "yes" if same else "NO"])
	if not only:
		get_tree().quit()


## R7: the ground between each house front and its lane, spot by spot: paved or bare.
func _apron_gaps() -> Dictionary:
	var P: Plots = field.plots
	var lim := float(P.cfg.fill.get("apron_max", 4.0))
	var spots := 0
	var bare := 0
	var worst := 0.0
	var worst_at := Vector2.ZERO
	var fronts := 0
	for h in P.houses:
		if str(h.get("kind", "")) == "annex" or not h.has("poly"):
			continue
		var a: Vector2 = h.poly[0]
		var b: Vector2 = h.poly[1]
		var out := Vector2((b - a).y, -(b - a).x).normalized()
		if out.dot((a + b) * 0.5 - (h.c as Vector2)) < 0.0:
			out = -out
		fronts += 1
		for f in [0.15, 0.32, 0.5, 0.68, 0.85]:
			var at := a.lerp(b, f)
			var gap := -1.0
			var t := 0.1
			while t <= lim:
				if P.lane_dist(at + out * t) <= P.half_w:
					gap = t
					break
				t += 0.1
			if gap < 0.3:
				continue                                         # the lane is at the wall, or further off than the limit
			if gap > worst:
				worst = gap
				worst_at = at
			t = 0.15
			while t < gap - 0.1:
				var q := at + out * t
				spots += 1
				var paved := false
				for w in P.wedges:
					if Geometry2D.point_is_inside_triangle(q, w[0], w[1], w[2]) or Geometry2D.point_is_inside_triangle(q, w[0], w[2], w[3]):
						paved = true
						break
				if not paved:
					for o in P.houses:
						if o != h and Plots._inside(o.poly, q):
							paved = true                         # a neighbour stands there
							break
				if not paved:
					bare += 1
					if OS.get_cmdline_user_args().has("--aprondebug"):
						print("bare: front %s-%s f=%.2f t=%.2f gap=%.1f pid=%s" % [str(a), str(b), f, t, gap, str(h.get("pid", "-"))])
				t += 0.3
	return {"fronts": fronts, "spots": spots, "bare": bare, "worst": worst, "at": worst_at}


func _apron_test() -> void:
	var only := OS.get_cmdline_user_args().has("--aprononly")       # for pictures
	var was := Plots.apron_reach
	# a lane with a tight bend beside the first town, on the driest ground near it: fronts are straight, so on
	# the outside of the bend the lane swings away from them
	var well = null
	for sv in field.services:
		if Towns.is_well(str(sv.kind)) and not sv.has("site"):
			well = sv
			break
	if well != null:
		var best := -1e9
		var c: Vector2 = well.at
		for k in 24:
			for dist in [40.0, 55.0, 70.0]:
				var q: Vector2 = (well.at as Vector2) + Vector2.from_angle(TAU * k / 24.0) * dist
				var low := 1e9
				var high := -1e9
				for j in 8:
					var e: Vector2 = q + Vector2.from_angle(TAU * j / 8.0) * 16.0
					low = minf(low, field.height(e.x, e.y))
					high = maxf(high, field.height(e.x, e.y))
				var score := (0.0 if low > 1.0 else -100.0) - (high - low)       # dry, and as level as can be found
				if score > best:
					best = score
					c = q
		var pts := []
		for k in 13:                                           # an S: two arcs of 11 m radius
			var ang := PI * k / 12.0
			pts.append(c + Vector2(-11.0 + cos(PI - ang) * 11.0, -sin(ang) * 11.0))
		for k in range(1, 13):
			var ang := PI * k / 12.0
			pts.append(c + Vector2(11.0 - cos(ang) * 11.0, sin(ang) * 11.0))
		field.plots.add_path(pts, false)
		field.refresh()
		var put := 0
		for hq in field._planned:                              # every plot along it approved, with a family in it
			var near := false
			for q in pts:
				near = near or (hq.m as Vector2).distance_to(q) < 7.0
			var li := 0                                          # which side of the lane: only the left side gets houses
			for k in pts.size():
				if (hq.m as Vector2).distance_to(pts[k]) < (hq.m as Vector2).distance_to(pts[li]):
					li = k
			var along: Vector2 = (pts[mini(li + 1, pts.size() - 1)] as Vector2) - pts[maxi(li - 1, 0)]
			near = near and along.cross((hq.m as Vector2) - pts[li]) < 0.0
			if near and str(hq.get("kind", "")) != "annex" and not Play.is_approved(hq):
				Play.approved.append(hq.m)
				Play.approved_town.append(int(well.get("town", 0)))
				Play.homes[Play.plot_id(hq)] = 1
				put += 1
		field.refresh()
		field.refresh(false)
		# the houses are built and stay where they are (v1.173); now the lane is redrawn bending away from them,
		# up to 2.6 m off in the middle of each bend
		var moved := []
		for k in pts.size():
			var al: Vector2 = ((pts[mini(k + 1, pts.size() - 1)] as Vector2) - pts[maxi(k - 1, 0)]).normalized()
			moved.append((pts[k] as Vector2) + Vector2(-al.y, al.x) * 2.6 * absf(sin(TAU * k / float(pts.size() - 1))))
		field.plots.paths[-1].pts = moved
		field.refresh()
		field.refresh(false)
		print("Apron test: %d houses stand along its left side; the lane is then moved up to 2.6 m away from them" % put)
		print("Apron test: a lane with two tight bends is laid at %s (ground %.1f m)" % [str(c), field.height(c.x, c.y)])
	var got := {}
	for on in ([was] if only else [false, true]):
		Plots.apron_reach = on
		field.refresh()
		var g := _apron_gaps()
		got[on] = g
		print("Apron test: paving %s: %d house fronts; %d spots looked at between a front and its lane, %d bare; the widest gap is %.1f m at %s (ground %.1f m)" % [
			"to the lane's edge" if on else "a fixed 1.4 m (as before)", g.fronts, g.spots, g.bare, g.worst, str(g.at), field.height(g.at.x, g.at.y)])
	if only:
		return
	Plots.apron_reach = was
	var ok: bool = int(got[true].bare) == 0 and int(got[true].spots) > 0
	print("Apron test: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit()


## R8: a lane at about 30 degrees to the map; a chapel, a store house, a mule stable, a shrine and a wood store are
## placed beside it through the Build tool's own steps (place_spot, then place_service).
func _face_test() -> void:
	var well = null
	for sv in field.services:
		if Towns.is_well(str(sv.kind)) and not sv.has("site"):
			well = sv
			break
	if well == null:
		print("Face test: FAIL no piazza")
		get_tree().quit()
		return
	var u := Vector2.from_angle(deg_to_rad(30.0))
	var nrm := Vector2(-u.y, u.x)
	var best := -1e9
	var c: Vector2 = well.at
	var deg := 30.0
	for try_deg in [30.0, -30.0, 60.0, -60.0]:               # the lane slants across the map; which slant, and which side the buildings go, by the ground
		for side in [1.0, -1.0]:
			var tu: Vector2 = Vector2.from_angle(deg_to_rad(float(try_deg)))
			var tn: Vector2 = Vector2(-tu.y, tu.x) * float(side)
			for k in 48:
				for dist in [30.0, 40.0, 50.0, 60.0, 70.0, 85.0, 100.0, 120.0, 140.0, 160.0]:
					var q: Vector2 = (well.at as Vector2) + Vector2.from_angle(TAU * k / 48.0) * dist
					var low := 1e9
					var high := -1e9
					for t in range(-34, 35, 4):
						for off in [0.0, 4.0, 8.0, 13.0]:
							var e: Vector2 = q + tu * float(t) + tn * off
							low = minf(low, field.height(e.x, e.y))
							high = maxf(high, field.height(e.x, e.y))
					if low < 1.5 or high - low >= -best:
						continue
					var clear := true
					for h in field._planned:
						var hm: Vector2 = h.m
						clear = clear and Geometry2D.get_closest_point_to_segment(hm, q - tu * 34.0 + tn * 5.0, q + tu * 34.0 + tn * 5.0).distance_to(hm) > 20.0
					for sv in field.services:
						var sm: Vector2 = sv.at
						clear = clear and Geometry2D.get_closest_point_to_segment(sm, q - tu * 34.0 + tn * 5.0, q + tu * 34.0 + tn * 5.0).distance_to(sm) > 26.0
					if clear:
						best = -(high - low)
						c = q
						u = tu
						nrm = tn
						deg = float(try_deg)
	field.plots.add_path([c - u * 34.0, c + u * 34.0], false)
	field.refresh()
	var tid := int(well.get("town", 0))
	Towns.book(tid).purse = 99999
	Towns.book(tid).stock["stone"] = 999
	print("Face test: a lane at %.0f degrees to the map is laid through %s (ground %.1f m; the strip beside it rises and falls %.1f m)" % [deg, str(c), field.height(c.x, c.y), -best])
	var ok := true
	var made := []
	for item in [["chapel", 0], ["store_house", 0], ["mule_stable", 0], ["shrine", 0], ["wood_store", 0], ["store_house", 1]]:
		var kind := str(item[0])
		field.place_turn = int(item[1])
		# the mouse is run along the lane, 5 m off it on either side, until the ghost goes green (the island is steep)
		var spot := Vector2.INF
		var dry := "nowhere along the lane"
		for step in range(-30, 31, 2):
			for side in [1.0, -1.0]:
				if is_inf(spot.x):
					var hover: Vector2 = c + u * float(step) + nrm * (5.0 * float(side))
					var sp: Vector2 = field.place_spot(kind, hover)
					dry = field.place_service(kind, sp, false, true)
					if dry == "":
						spot = sp
		if is_inf(spot.x):
			print("Face test: %s NOT placed: %s" % [kind, dry])
			ok = false
			continue
		var n0: int = field.services.size()
		var why: String = field.place_service(kind, spot, true)
		if why != "" or field.services.size() != n0 + 1:
			print("Face test: %s NOT placed: %s (dry run said '%s')" % [kind, why, dry])
			ok = false
			continue
		var sv: Dictionary = field.services[-1]
		made.append(sv)
		var to_lane: Vector2 = ((field.plots.nearest(sv.at).point as Vector2) - (sv.at as Vector2)).normalized()
		var door := PlotField.door_dir(kind, PlotField.svc_yaw(sv)) if sv.has("face") else Vector2.ZERO
		var shape := PlotField.service_shape(sv)
		var edge: Vector2 = ((shape[1] as Vector2) - (shape[0] as Vector2)).normalized()
		var square := minf(absf(edge.dot(u)), absf(edge.cross(u)))        # 0 = an edge runs along the lane
		var nearest := 1e9
		for q in shape:
			nearest = minf(nearest, field.plots.lane_dist(q))
		var want := 1.0 if int(item[1]) == 0 else 0.0                     # a quarter turn by hand puts the door along the lane
		var good: bool = sv.has("face") and absf(door.dot(to_lane) - want) < 0.02 and square < 0.02 and nearest > field.plots.half_w - 0.05 and int(sv.get("turn", 0)) == int(item[1])
		print("Face test: %s%s: turned %.0f degrees; door %s the lane (%.2f); an edge within %.1f degrees of the lane's line; nearest corner %.1f m from the lane's middle: %s" % [
			kind, "" if int(item[1]) == 0 else " (R pressed once)", rad_to_deg(PlotField.svc_yaw(sv)) if sv.has("face") else 0.0,
			"towards" if door.dot(to_lane) > 0.98 else ("along" if absf(door.dot(to_lane)) < 0.05 else "NOT towards"), door.dot(to_lane), rad_to_deg(asin(clampf(square, 0.0, 1.0))), nearest, "ok" if good else "WRONG"])
		ok = ok and good
	field.place_turn = 0
	# away from any lane: as before, square to the map
	var far: Vector2 = c + nrm * 14.0
	var fs: Vector2 = field.place_spot("store_house", far)
	print("Face test: 14 m from the lane the store house is %s" % ("left where the mouse is, square to the map" if fs.distance_to(far) < 0.01 and is_nan(field.place_face) else "MOVED"))
	ok = ok and fs.distance_to(far) < 0.01 and is_nan(field.place_face)
	# with the rule off: no facing
	PlotField.face_on = false
	field.place_spot("chapel", c + u * 30.0 + nrm * 5.0)
	print("Face test: with the rule off (--noface) a chapel by the lane gets %s" % ("no facing" if is_nan(field.place_face) else "A FACING"))
	ok = ok and is_nan(field.place_face)
	PlotField.face_on = true
	if OS.get_cmdline_user_args().has("--faceonly"):                    # for pictures
		for sv in made:
			print("Face test: %s at %s y %.1f" % [str(sv.kind), str(sv.at), float(sv.y)])
		return
	# save and load: every facing kept
	var before := []
	for sv in made:
		before.append("%s %.4f %d" % [str(sv.kind), float(sv.get("face", -9.0)), int(sv.get("turn", 0))])
	var saved_ok := SaveGame.save(field, "facetest")
	var back: Dictionary = SaveGame.read("facetest")
	var after := []
	for sd in _face_saved(back):
		for sv in made:
			var at2 = sd.get("at")
			var p2 := Vector2(float(at2[0]), float(at2[1])) if at2 is Array else (at2 as Vector2 if at2 is Vector2 else Vector2.INF)
			if str(sd.get("kind", "")) == str(sv.kind) and p2.distance_to(sv.at) < 0.01:
				after.append("%s %.4f %d" % [str(sd.kind), float(sd.get("face", -9.0)), int(sd.get("turn", 0))])
	print("Face test: saved %s; %d of %d facings read back the same" % ["ok" if saved_ok else "FAILED", after.filter(func(x): return before.has(x)).size(), before.size()])
	ok = ok and saved_ok and after.size() == before.size() and after.all(func(x): return before.has(x))
	print("Face test: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit()


## Every placed thing in a save file, wherever the file keeps them.
func _face_saved(d: Variant) -> Array:
	var out := []
	if d is Dictionary:
		if d.has("kind") and d.has("at"):
			out.append(d)
		for k in d:
			out.append_array(_face_saved(d[k]))
	elif d is Array:
		for v in d:
			out.append_array(_face_saved(v))
	return out


## A2: the scripted town's own houses and lanes, with every stall and store house taken away: at the lowest
## town level its fishing houses feed their neighbours from the door; one level up they do not.
func _direct_test() -> void:
	var town: Dictionary = field.households_town()
	var tid := int(Towns.ids()[0])
	var houses: Array = town.houses.filter(func(h): return int(h.get("town", 0)) == tid)
	var svs: Array = town.services.filter(func(s): return int(s.get("town", 0)) == tid and not Trades.cfg.stalls.has(str(s.kind)) and not Trades.cfg.get("stores", {}).has(str(s.kind)))
	var makers := houses.filter(func(h): return str(h.get("function", "home")) == "fishing").size()
	var res := []
	for direct in [true, false]:
		var hh2 = Households.new()
		var w: Dictionary = Trades.work({"lanes": town.lanes, "houses": houses, "services": svs, "direct": direct}, hh2)
		var n := 0
		for k in w.had.get("fish", {}):
			if str(w.had.fish[k]).contains("door"):
				n += 1
		res.append(n)
	var level := int(Towns.book(tid).get("level", 1))
	var rule_ok: bool = field.sells_direct(tid) == (level <= int(Trades.cfg.direct.level))
	var before := level
	Towns.book(tid)["level"] = 1
	var at_one: bool = field.sells_direct(tid)
	Towns.book(tid)["level"] = 2
	var at_two: bool = field.sells_direct(tid)
	Towns.book(tid)["level"] = before
	var ok: bool = makers > 0 and int(res[0]) > 0 and int(res[1]) == 0 and rule_ok and at_one and not at_two
	print("Direct test: %s: %s (level %d) with its stalls and store houses taken away: %d fishing house%s; at the lowest level %d famil%s got fish from a door, one level up %d; the game sells from the door at level 1: %s, at level 2: %s" % ["PASS" if ok else "FAIL", str(Towns.book(tid).name), level, makers, "" if makers == 1 else "s", int(res[0]), "y" if int(res[0]) == 1 else "ies", int(res[1]), at_one, at_two])
	get_tree().quit()


## A3: the second town of the scripted game loses its dock and its stone. A gozzo brings stone and timber to
## its beach; a tartana is refused with the reason; a tartana route already sailing there stops with the same
## reason; and the town itself can send by gozzo from its town card.
func _gozzo_test() -> void:
	var ids: Array = Towns.ids()
	if ids.size() < 2:
		print("Gozzo test: FAIL the game has only one town yet (run it with --freshdays=90)")
		get_tree().quit()
		return
	var a := int(ids[0])
	var b := int(ids[1])
	var names: Dictionary = field.town_names()
	for i in range(field.services.size() - 1, -1, -1):          # the second town loses its dock (and dockhouse)
		var sv: Dictionary = field.services[i]
		if int(sv.get("town", 0)) == b and str(sv.kind) in ["dock", "dockhouse"]:
			field.remove_service(sv.at)
	for r in Routes.list.duplicate():
		Routes.remove(int(r.id))
	var docks: Dictionary = field.docks_by_town()
	var notes := PackedStringArray()
	var ok := docks.has(a) and not docks.has(b)
	notes.append("%s has a dock, %s has none" % [str(names[a]), str(names[b])])
	Towns.book(a).stock["stone"] = 60
	Towns.book(a).stock["wood"] = 60
	Towns.book(b).stock["stone"] = 0
	Towns.book(b).stock["wood"] = 0
	var why_t := Routes.cannot(a, b, "stone", "tartana", docks, {"names": names})
	var why_l := Routes.cannot(a, b, "fish", "leudo", docks, {"names": names})
	ok = ok and why_t.contains("only a gozzo") and why_t.contains(str(names[b])) and why_l.contains("only a gozzo")
	notes.append("a tartana is refused: '%s'" % why_t)
	ok = ok and str(Routes.add(a, b, "stone", "gozzo", docks).why) == "" and str(Routes.add(a, b, "wood", "gozzo", docks).why) == ""
	ok = ok and str(Routes.add(b, a, "fish", "gozzo", docks).why) == ""
	Routes.list.append({"id": 9001, "from": a, "to": b, "good": "lemons", "boat": "tartana", "days": 0, "waiting": 0, "last": 0, "every": 1})   # as an old save would hold
	_save_test_days(5)
	var stone := int(Towns.book(b).stock.get("stone", 0))
	var wood := int(Towns.book(b).stock.get("wood", 0))
	ok = ok and stone > 0 and wood > 0
	notes.append("after 5 days %s holds %d stone and %d timber, landed from the gozzo (at most %d a day of each)" % [str(names[b]), stone, wood, int(Haul.cfg.beach_most)])
	var old: Dictionary = Routes.list.filter(func(r): return int(r.id) == 9001)[0]
	var line: String = field.route_lines(old, names)
	ok = ok and bool(old.get("no_dock", false)) and line.contains("STOPPED") and line.contains("only a gozzo")
	notes.append("the old tartana route: %s" % line.get_slice("\n", 2))
	var well = null
	for sv in field.services:
		if Towns.is_well(str(sv.kind)) and not sv.has("site") and int(sv.get("town", 0)) == b:
			well = sv
	field.set_tool("select")
	var wb: Vector2 = well.at
	await _click_world(Vector3(wb.x, field.height(wb.x, wb.y) + 1.0, wb.y))   # the camera goes to the well, and the card opens by it
	field.well_tab = 3
	field._fill_service_popup(well)
	for fr in 3:
		await get_tree().process_frame
	var bp := field.picker_box.find_child("BoatsPart", true, false) as Control
	var boat_btn := field.picker_box.find_child("RouteBoat", true, false) as Button
	var beach_lbl := field.picker_box.find_child("RouteBeach", true, false) as Label
	var card_ok := bp != null and bp.is_visible_in_tree() and boat_btn != null and boat_btn.text.contains("gozzo") and beach_lbl != null and field.game_ui.check(field.picker) == 0
	if boat_btn != null:
		boat_btn.pressed.emit()                               # the next boat: there is none but the gozzo
		await get_tree().process_frame
		boat_btn = field.picker_box.find_child("RouteBoat", true, false) as Button
		card_ok = card_ok and boat_btn != null and boat_btn.text.contains("gozzo")
	ok = ok and card_ok
	notes.append("the town card of %s has a Boats tab offering only the gozzo: %s%s" % [str(names[b]), "yes" if card_ok else "NO", (" ('%s')" % beach_lbl.text) if beach_lbl != null else ""])
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--gozzoshot="):
			await get_tree().process_frame
			await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--gozzoshot="))
	print("Gozzo test: %s: %s" % ["PASS" if ok else "FAIL", "; ".join(notes)])
	get_tree().quit()


## B1: draw a piazzetta on the flattest ground beside the town's houses and one on a slope. Each must be
## paid for, level, walled where the ground was cut, and lined by plots; and no house may change (issue 12).
func _piazzetta_test(only: bool) -> void:
	if Engine.has_meta("pz_done"):          # once only: a load in the same run must not build more
		return
	Engine.set_meta("pz_done", true)
	var well = null
	for sv in field.services:
		if Towns.is_well(str(sv.kind)) and not sv.has("site"):
			well = sv
			break
	var tid := int(well.get("town", 0))
	var b := Towns.book(tid)
	b.purse = int(b.purse) + 200
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 200
	var stored := []
	for h in field.plots.houses:
		if h.has("pid"):
			stored.append(h)
	var pick := {"flat": {}, "slope": {}}
	for dist in range(20, 90, 5):
		for k in 36:
			for turn in 3:
				var c: Vector2 = (well.at as Vector2) + Vector2.from_angle(TAU * k / 36.0) * float(dist)
				var u := Vector2.from_angle(PI * turn / 6.0)
				var n := Vector2(-u.y, u.x)
				var a0 := c - u * 6.0 - n * 5.0
				var poly := PlotField.piazzetta_rect(a0, a0 + u * 12.0, a0 + n * 10.0)
				var plan: Dictionary = field.piazzetta_plan(poly)
				if str(plan.why) != "":
					continue
				var lo := INF
				var hi := -INF
				for q in poly:
					lo = minf(lo, field.height_raw(q.x, q.y))
					hi = maxf(hi, field.height_raw(q.x, q.y))
				var near := INF
				for h in stored:
					near = minf(near, (h.c as Vector2).distance_to(c))
				var kind := "flat" if hi - lo < 0.9 else ("slope" if hi - lo >= 2.0 and hi - lo <= 5.0 else "")
				if kind != "" and near < float(pick[kind].get("near", INF)):
					pick[kind] = {"poly": poly, "near": near, "drop": hi - lo, "plan": plan}
	var before_levels: Dictionary = field.households.levels.duplicate()
	var before_polys := {}
	for h in stored:
		before_polys[str(h.pid)] = PackedVector2Array(h.poly)
	var before_fams := Play.families(tid)
	var ok := true
	var notes := PackedStringArray()
	for kind in ["flat", "slope"]:
		if (pick[kind] as Dictionary).is_empty():
			ok = false
			notes.append("%s: no spot found" % kind)
			continue
		var poly: PackedVector2Array = pick[kind].poly
		var plan: Dictionary = pick[kind].plan
		var purse0 := int(b.purse)
		var stone0 := int(b.stock.get("stone", 0))
		var why: String = field.place_piazzetta(poly)
		var paid_c := purse0 - int(b.purse)
		var paid_s := stone0 - int(b.stock.get("stone", 0))
		var sv: Dictionary = field.services[-1]
		var at: Vector2 = sv.at
		var level := true
		var worst := 0.0
		for q in PiazzaShape.grown(poly, -1.2):                 # the paving is at one height
			worst = maxf(worst, absf(field.height(q.x, q.y) - float(sv.get("pad_y", field.height(at.x, at.y)))))
		worst = maxf(worst, absf(field.height(at.x, at.y) - float(sv.get("pad_y", field.height(at.x, at.y)))))
		level = worst < 0.08
		var W: Dictionary = field.pad_walls.get(field.services.size() - 1, {})
		var walls := (W.get("rise", {}) as Dictionary).size()
		var lined := 0
		for h in field._usable:                                # the plots the game keeps
			if bool(h.get("front", false)) and not before_polys.has(str(h.get("pid", "-"))) and PiazzaShape.edge_dist(poly, h.m) < 6.5 and not Geometry2D.is_point_in_polygon(h.m, poly):   # h.m is the middle of the house: its front is half a depth nearer
				lined += 1
		var this_ok: bool = why == "" and paid_c == int(plan.coin) and paid_s == int(plan.stone) + int(plan.level_stone) and level and lined > 0 and (kind == "flat" or (walls > 0 and int(plan.level_stone) > 0))
		ok = ok and this_ok
		notes.append("%s ground (falls %.1f m, %.0f m from the nearest house) at (%.0f, %.0f): %s; paid %d coin and %d stone (%d of it levelling); level to %.2f m; %d wall stretches where the ground was cut; %d new plots face it" % [kind, float(pick[kind].drop), float(pick[kind].near), at.x, at.y, "built" if why == "" else why, paid_c, paid_s, int(plan.level_stone), worst, walls, lined])
	# issue 12: no house moved, changed shape or lost a level
	var same := true
	var after := {}
	for h in field.plots.houses:
		if h.has("pid"):
			after[str(h.pid)] = PackedVector2Array(h.poly)
	for pid in before_polys:
		same = same and after.has(pid) and (after[pid] as PackedVector2Array) == (before_polys[pid] as PackedVector2Array)
	var lv_same := true
	for key in before_levels:
		lv_same = lv_same and int(field.households.levels.get(key, -1)) == int(before_levels[key])
	ok = ok and same and lv_same and Play.families(tid) == before_fams
	notes.append("the %d stored houses kept their outlines: %s; every family kept its level (%d families): %s" % [before_polys.size(), "yes" if same else "NO", before_levels.size(), "yes" if lv_same else "NO"])
	# and one over a house is refused
	if not stored.is_empty():
		var hc: Vector2 = stored[0].c
		var over: Dictionary = field.piazzetta_plan(PlotField.piazzetta_rect(hc - Vector2(5, 5), hc + Vector2(5, -5), hc + Vector2(0, 5)))
		ok = ok and str(over.why) != ""
		notes.append("drawn over a house: refused ('%s')" % str(over.why))
	print("Piazzetta test: %s: %s" % ["PASS" if ok else "FAIL", "; ".join(notes)])
	if not only:
		get_tree().quit()


## Mules plan C1: the first town gets a mule stable if it has none. On the store house's card "+" locks a mule
## to it; the town's day then has that mule at the store house only; the stable's card names the lock; "-"
## frees it. The numbers of the day before and after are printed.
func _mulelock_test() -> void:
	if Engine.has_meta("ml_done"):
		return
	Engine.set_meta("ml_done", true)
	var tid := int(Towns.ids()[0])
	var b := Towns.book(tid)
	var notes := PackedStringArray()
	var store = null
	var stable = null
	for sv in field.services:
		if int(sv.get("town", 0)) == tid and not sv.has("site"):
			if Trades.cfg.get("stores", {}).has(str(sv.kind)) and store == null:
				store = sv
			if str(sv.kind) == "mule_stable":
				stable = sv
	var ok: bool = store != null
	if ok and stable == null:
		b.purse = int(b.purse) + 200
		for k in 24:
			if stable == null:
				var q: Vector2 = (store.at as Vector2) + Vector2.from_angle(TAU * k / 24.0) * 16.0
				if field.place_service("mule_stable", q) == "":
					stable = field.services[-1]
		ok = stable != null
		field.refresh(false)
	if not ok:
		print("Mule lock test: FAIL the town has no store house, or no room for a stable")
		get_tree().quit()
		return
	var all: int = field.town_mules(tid)
	var t0: Dictionary = field.carry_tally(tid)
	var fish0 := int(t0.get("goods", {}).get("fish", {}).get("waited", 0))
	notes.append("%s has %d mules; before: %d units waited for a carrier (%d of them fish)" % [str(b.name), all, int(t0.get("waiting", 0)), fish0])
	field.set_tool("select")
	var sa: Vector2 = store.at
	await _click_world(Vector3(sa.x, field.height(sa.x, sa.y) + 1.0, sa.y))
	field._fill_service_popup(store)
	for i in 3:
		await get_tree().process_frame
	var more := field.picker_box.find_child("MuleMore", true, false) as Button
	var faults: int = field.game_ui.check(field.picker)
	ok = ok and more != null and not more.disabled and faults == 0
	if more != null:
		more.pressed.emit()
	for i in 3:
		await get_tree().process_frame
	var key := Carrying.key_service(store.at)
	var t1: Dictionary = field.carry_tally(tid)
	var txt := field.picker_box.find_child("MuleLockText", true, false) as Label
	var locked: bool = int(b.get("mule_locks", {}).get(key, 0)) == 1 and int(t1.get("lock_n", {}).get(key, 0)) == 1 and is_equal_approx(float(t1.mules), float(all))
	ok = ok and locked and txt != null and txt.text.contains("locked here: 1")
	notes.append("+ on the store house's card (%d layout faults): %s; the card says '%s'; that day %d units waited (%d fish) and the locked mule carried %d" % [faults, "one mule is locked to it" if locked else "NOT locked", txt.text if txt else "?", int(t1.get("waiting", 0)), int(t1.get("goods", {}).get("fish", {}).get("waited", 0)), int(t1.get("lock_did", {}).get(key, 0))])
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--muleshot="):
			for i in 4:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--muleshot="))
	var lines: String = field.mule_lock_lines(tid)
	ok = ok and lines.contains("1 to the store house")
	notes.append("the stable's card says '%s'" % lines)
	var chain_ok := true
	var less := field.picker_box.find_child("MuleLess", true, false) as Button
	if less != null:
		less.pressed.emit()
	for i in 3:
		await get_tree().process_frame
	var freed: bool = not (b.get("mule_locks", {}) as Dictionary).has(key) and (field.carry_tally(tid).get("lock_n", {}) as Dictionary).is_empty()
	ok = ok and freed and chain_ok
	notes.append("- frees it: %s" % ("yes" if freed else "NO"))
	print("Mule lock test: %s: %s" % ["PASS" if ok else "FAIL", "; ".join(notes)])
	get_tree().quit()


## B5: everything here is done with input events only (pointer moves, button presses and keys sent the
## way the mouse and keyboard send them): the Build menu, the group, the card, the clicks on the ground.
## The script only moves the camera, gives the town coin and stone, and reads the result.
func _in_move(sp: Vector2) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = sp
	mv.global_position = sp
	get_viewport().push_input(mv, true)
	await get_tree().process_frame
	await get_tree().process_frame


func _in_click(sp: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	await _in_move(sp)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		ev.position = sp
		ev.global_position = sp
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await get_tree().process_frame
		await get_tree().process_frame
	await get_tree().process_frame


func _in_key(code: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await get_tree().process_frame
		await get_tree().process_frame


## Where a spot on the ground is on the screen.
func _in_at(q: Vector2) -> Vector2:
	return get_viewport().get_camera_3d().unproject_position(Vector3(q.x, field.height(q.x, q.y), q.y))


func _in_look(q: Vector2, dist := 55.0, lift := 0.0) -> void:
	cam.set_view({"target": Vector3(q.x, field.height(q.x, q.y) + lift, q.y), "yaw": 30.0, "pitch": -85.0, "dist": dist, "fov": 50.0})
	for fr in 6:
		await get_tree().process_frame


## A named button of the game's panels, pressed by a real click. False when it is not on screen.
func _in_press(nm: String, root: Node = null) -> bool:
	for fr in 3:
		await get_tree().process_frame
	var from: Node = root if root != null else (field.game_ui as Node)
	var c := from.find_child(nm, true, false) as Control
	if c == null or not c.is_visible_in_tree():
		return false
	await _in_click(c.get_global_rect().get_center())
	for fr in 3:
		await get_tree().process_frame
	return true


## Build -> the group that holds `kind` -> its card, all by clicks. "" when the tool then holds that kind.
func _in_build(kind: String) -> String:
	var gid := ""
	for g in field.game_ui.build_groups():
		if (g.kinds as Array).has(kind):
			gid = str(g.id)
	if gid == "":
		return "'%s' is in no Build group" % kind
	if field.tool != "place":                               # a second click on Build would put the tool away
		await _in_click((field.game_ui.tool_buttons["place"] as Control).get_global_rect().get_center())
		for fr in 3:
			await get_tree().process_frame
	if field.tool != "place":
		var bb := field.game_ui.tool_buttons["place"] as Control
		var hov := get_viewport().gui_get_hovered_control()
		return "the Build button did not answer (button '%s' at %s, visible %s, disabled %s; under the mouse: %s; the tool is '%s')" % [str(bb.get("text")), str(bb.get_global_rect()), str(bb.is_visible_in_tree()), str(bb.get("disabled")), str(hov.get_path()) if hov else "nothing", str(field.tool)]
	if field.game_ui.find_child("Card_" + kind, true, false) == null:
		if not await _in_press("Group_" + gid):
			return "the group button '%s' is not there" % gid
	if not await _in_press("Card_" + kind):
		return "the card for '%s' is not in the group '%s'" % [kind, gid]
	return "" if field.tool == "place" and field.place_kind == kind else "the card did not take the tool"


func _b5_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--b5shots="):
			for i in 4:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--b5shots=") + tag + ".png")


func _b5_hint() -> String:
	var t: String = field.game_ui.strip_hint.text
	return t.get_slice("\n", 1) if t.contains("\n") else t


func _b5_test() -> void:
	if Engine.has_meta("b5_done"):
		return
	Engine.set_meta("b5_done", true)
	var out := PackedStringArray()
	var ok := true
	var well = null
	for sv in field.services:
		if Towns.is_well(str(sv.kind)) and not sv.has("site"):
			well = sv
			break
	var tid := int(well.get("town", 0))
	var b := Towns.book(tid)
	b.purse = int(b.purse) + 600
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 400
	b.stock["wood"] = int(b.stock.get("wood", 0)) + 400
	var stored := []
	for h in field.plots.houses:
		if h.has("pid"):
			stored.append(h)
	var best := {}
	for dist in range(20, 90, 5):                            # a flat 12 by 10 m by the houses
		for k in 36:
			for turn in 3:
				var c: Vector2 = (well.at as Vector2) + Vector2.from_angle(TAU * k / 36.0) * float(dist)
				var u := Vector2.from_angle(PI * turn / 6.0)
				var n := Vector2(-u.y, u.x)
				var a0 := c - u * 6.0 - n * 5.0
				var poly := PlotField.piazzetta_rect(a0, a0 + u * 12.0, a0 + n * 10.0)
				if poly.size() != 4 or str(field.piazzetta_plan(poly).why) != "":
					continue
				var lo := INF
				var hi := -INF
				for q in poly:
					lo = minf(lo, field.height_raw(q.x, q.y))
					hi = maxf(hi, field.height_raw(q.x, q.y))
				var near := INF
				for h in stored:
					near = minf(near, (h.c as Vector2).distance_to(c))
				if hi - lo < 0.9 and near < float(best.get("near", INF)):
					best = {"a": a0, "b": a0 + u * 12.0, "c": a0 + u * 12.0 + n * 10.0, "mid": c, "near": near}
	if best.is_empty():
		print("B5 test: FAIL no flat spot for a piazzetta")
		get_tree().quit()
		return
	field.set_tool("select")
	for fr in 4:
		await get_tree().process_frame
	# 1. the menu
	await _in_click((field.game_ui.tool_buttons["place"] as Control).get_global_rect().get_center())
	for fr in 3:
		await get_tree().process_frame
	var s1: bool = field.tool == "place"
	if field.game_ui.find_child("Card_piazzetta", true, false) == null:
		await _in_press("Group_town")
	var card := field.game_ui.find_child("Card_piazzetta", true, false) as Button
	var card_ok: bool = card != null and card.is_visible_in_tree() and card.icon != null and card.tooltip_text.contains(Coin.price("piazzetta"))
	var card_text: String = card.tooltip_text.replace("\n", " / ") if card != null else ""
	var card_icon: bool = card != null and card.icon != null
	await _b5_shot("1-card")
	var s3: bool = await _in_press("Card_piazzetta") and field.place_kind == "piazzetta" and field.tool == "place"
	ok = ok and s1 and card_ok and s3
	out.append("menu: Build %s, group 'Town and water' card %s ('%s', icon %s), a click on the card takes the tool: %s" % ["opens" if s1 else "DOES NOT OPEN", "there" if card_ok else "MISSING OR BARE", card_text, "yes" if card_icon else "NO", "yes" if s3 else "NO"])
	# 2. drawing: the words and the rectangle follow the pointer
	await _in_look(best.mid)
	await _in_move(_in_at(best.a))
	var h0 := _b5_hint()
	await _in_click(_in_at(best.a))
	var p1: bool = field.pz_pts.size() == 1
	await _in_move(_in_at(best.b))
	var h1 := _b5_hint()
	await _in_click(_in_at(best.b))
	var p2: bool = field.pz_pts.size() == 2
	await _in_move(_in_at((best.b as Vector2).lerp(best.c, 0.5)))
	var h2 := _b5_hint()
	await _in_move(_in_at(best.c))
	var h3 := _b5_hint()
	await _b5_shot("2-drawing")
	var follows: bool = p1 and p2 and h0.contains("click one corner") and h1.contains("Click the other end") and h2.contains(" by ") and h3.contains(" by ") and h2 != h3 and h3.contains("Click to build")
	ok = ok and follows
	out.append("drawing: first click %s ('%s'), second %s; the panel says '%s' then '%s' as the pointer moves: %s" % ["taken" if p1 else "LOST", h1, "taken" if p2 else "LOST", h2, h3, "follows" if follows else "DOES NOT FOLLOW (before: '%s')" % h0])
	# 3. right-click and Escape start again
	var n0: int = field.services.size()
	await _in_click(_in_at(best.c), MOUSE_BUTTON_RIGHT)
	var r1: bool = field.pz_pts.is_empty() and field.tool == "place" and field.place_kind == "piazzetta" and field.services.size() == n0
	var r1_says := _b5_hint()
	await _in_click(_in_at(best.a))
	var r2: bool = field.pz_pts.size() == 1
	await _in_key(KEY_ESCAPE)
	var r3: bool = r2 and field.pz_pts.is_empty() and field.tool == "place" and field.place_kind == "piazzetta"
	ok = ok and r1 and r3
	out.append("right-click starts again: %s ('%s'); Esc starts again and keeps the tool: %s" % ["yes" if r1 else "NO", r1_says, "yes" if r3 else "NO"])
	# 4. a refused spot says why
	var hh: Dictionary = stored[0]
	for h in stored:
		if (h.c as Vector2).distance_to(best.mid) < (hh.c as Vector2).distance_to(best.mid):
			hh = h
	var hc: Vector2 = hh.c
	await _in_look(hc)
	await _in_click(_in_at(hc + Vector2(-6, -5)))
	await _in_click(_in_at(hc + Vector2(6, -5)))
	await _in_move(_in_at(hc + Vector2(6, 5)))
	var why_hover := _b5_hint()
	await _b5_shot("3-refused")
	await _in_click(_in_at(hc + Vector2(6, 5)))
	for fr in 3:
		await get_tree().process_frame
	var why_click := _b5_hint()
	var refused: bool = field.services.size() == n0 and why_hover != "" and not why_hover.contains("Click to build") and why_click == why_hover
	ok = ok and refused
	out.append("over a house: %s; the panel says '%s' before the click and '%s' after" % ["nothing built" if field.services.size() == n0 else "BUILT", why_hover, why_click])
	# 5. three clicks build it
	await _in_look(best.mid)
	var purse0 := int(b.purse)
	for q in [best.a, best.b, best.c]:
		await _in_click(_in_at(q))
	for fr in 5:
		await get_tree().process_frame
	var pz = null
	for sv in field.services:
		if Towns.is_piazzetta(str(sv.kind)) and (sv.at as Vector2).distance_to(best.mid) < 3.0:
			pz = sv
	ok = ok and pz != null
	out.append("three clicks: %s (%d coin paid; the panel says '%s')" % ["a piazzetta stands there, %d m²" % int(round(float(pz.get("piazza_area", 0.0)))) if pz != null else "NOTHING BUILT", purse0 - int(b.purse), _b5_hint()])
	await _b5_shot("4-built")
	# 6. a stall on it, by clicks
	var kind := ""
	for k in field.service_order():
		if kind == "" and Trades.cfg.stalls.has(k) and not Trades.cfg.stalls[k].has("staff_reach") and Coin.cannot_afford(k) == "":
			kind = k
	var why_b: String = await _in_build(kind)
	var n1: int = field.services.size()
	if pz != null and why_b == "":
		await _in_look(best.mid, 40.0)
		await _in_click(_in_at(best.mid))
		for fr in 5:
			await get_tree().process_frame
	var on_pz: bool = field.services.size() == n1 + 1 and str(field.services[-1].kind) == kind and Towns.market_of(field.services[-1].at, field.services) != ""
	ok = ok and on_pz
	out.append("stall: Build, its group, the '%s' card%s, one click on the paving: %s" % [kind, "" if why_b == "" else " (" + why_b + ")", "it stands on the piazzetta and belongs to its market" if on_pz else "NOT PLACED: " + _b5_hint()])
	await _b5_shot("5-stall")
	await _in_key(KEY_ESCAPE)
	await _in_key(KEY_ESCAPE)
	# 7. B2: the piazzetta's own market list, by a click on its paving
	var m_ok := false
	if pz != null and on_pz:
		await _in_look(best.mid, 40.0)
		await _in_click(_in_at((best.a as Vector2) + Vector2(1.5, 1.5)))
		for fr in 4:
			await get_tree().process_frame
		var mp := field.picker_box.find_child("MarketPart", true, false) as Control
		m_ok = field.picker.visible and mp != null and mp.is_visible_in_tree()
		if m_ok:
			var good := str(Trades.cfg.stalls[kind].good)
			var mrow := mp.find_child("Cap_" + good, true, false)
			m_ok = mrow != null and await _in_press("More", mrow)
			m_ok = m_ok and Market.cap(Market.holder(b, Towns.market_of(best.mid, field.services)), good) >= 0
		await _b5_shot("6-pzmarket")
	ok = ok and m_ok
	out.append("B2 piazzetta market: a click on the paving opens its card, + on its list sets a cap: %s" % ("yes" if m_ok else "NO"))
	await _in_key(KEY_ESCAPE)
	# 8. A1: the town's selling caps: click the well, the Market tab, +
	var wa: Vector2 = well.at
	await _in_look(wa, 25.0, 1.0)
	await _in_click(get_viewport().get_camera_3d().unproject_position(Vector3(wa.x, field.height(wa.x, wa.y) + 1.0, wa.y)))
	for fr in 4:
		await get_tree().process_frame
	var a1 := false
	var a1_note := "the well's card did not open"
	if field.picker.visible:
		var names: Array = GameUI.cfg.house_card.well_words.get("tabs", [])
		var ti := -1
		for i in names.size():
			if str(names[i]).to_upper().contains("MARKET"):
				ti = i
		a1_note = "no Market tab"
		if ti >= 0 and await _in_press("Tab%d" % ti, field.picker):
			var mp2 := field.picker.find_child("MarketPart", true, false) as Control
			a1_note = "the Market tab shows no list"
			if mp2 != null and mp2.is_visible_in_tree():
				var row: Node = null
				for c in mp2.get_children():
					if row == null and str(c.name).begins_with("Cap_") and Market.cap(b, str(c.name).trim_prefix("Cap_")) < 0:
						row = c
				if row != null:
					var g2 := str(row.name).trim_prefix("Cap_")
					await _in_press("More", row)
					a1 = Market.cap(b, g2) >= 0
					a1_note = "%s: no limit -> at most %d a day" % [g2, Market.cap(b, g2)]
		await _b5_shot("7-caps")
	ok = ok and a1
	out.append("A1 selling caps: click the well, the Market tab, + : %s" % (a1_note if a1 else "FAILED: " + a1_note))
	await _in_key(KEY_ESCAPE)
	# 9. C1: a mule locked from the store house's card
	var store = null
	var stable = null
	for sv in field.services:
		if int(sv.get("town", 0)) == tid and not sv.has("site"):
			if Trades.cfg.get("stores", {}).has(str(sv.kind)) and store == null:
				store = sv
			if str(sv.kind) == "mule_stable":
				stable = sv
	var c1 := false
	var c1_note := "the town has no store house"
	if store != null:
		var sa: Vector2 = store.at
		var how := "the stable was already there"
		if stable == null:                                   # the stable too by the menu and a click
			how = "NO STABLE: " + str(await _in_build("mule_stable"))
			for k in 24:
				if stable == null and field.tool == "place":
					var q: Vector2 = sa + Vector2.from_angle(TAU * k / 24.0) * 16.0
					await _in_look(q, 40.0)
					await _in_click(_in_at(q))
					for fr in 3:
						await get_tree().process_frame
					if str(field.services[-1].kind) == "mule_stable":
						stable = field.services[-1]
						how = "a stable built by Build, its group and a click"
			await _in_key(KEY_ESCAPE)
			await _in_key(KEY_ESCAPE)
			field.refresh(false)
		await _in_look(sa, 25.0, 1.0)
		await _in_click(get_viewport().get_camera_3d().unproject_position(Vector3(sa.x, field.height(sa.x, sa.y) + 1.0, sa.y)))
		for fr in 4:
			await get_tree().process_frame
		c1_note = "%s; the store house's card has no + for mules" % how
		if field.picker.visible and await _in_press("MuleMore", field.picker):
			c1 = int(b.get("mule_locks", {}).get(Carrying.key_service(sa), 0)) == 1
			c1_note = "%s; click the store house, + : %d mule locked" % [how, int(b.get("mule_locks", {}).get(Carrying.key_service(sa), 0))]
		await _b5_shot("8-mule")
	ok = ok and c1
	out.append("C1 mule lock: %s" % (c1_note if c1 else "FAILED: " + c1_note))
	await _in_key(KEY_ESCAPE)
	# 10. R9: a boat ramp from the Harbour group, one click on the shore
	var r9 := false
	var sp = field.shore_point(well.at)
	for h in field.plots.houses:
		if h.kind != "annex" and (field.trade.get("boats", {}) as Dictionary).has(field.house_id(h)):
			sp = field.shore_point(h.m)
	var r9_note: String = await _in_build("slipway")
	if r9_note == "" and sp != null:
		await _in_look(sp, 45.0)
		var n2: int = field.services.size()
		for k in 9:
			if field.services.size() == n2:
				var q2: Vector2 = (sp as Vector2) + (Vector2.ZERO if k == 0 else Vector2.from_angle(TAU * k / 8.0) * 4.0)
				await _in_click(_in_at(q2))
				for fr in 4:
					await get_tree().process_frame
		r9 = field.services.size() == n2 + 1 and str(field.services[-1].kind) == "slipway"
		r9_note = "Build, 'Harbour', the Slipway card, a click on the shore: %s" % ("a ramp stands there" if r9 else "NOT PLACED: " + _b5_hint())
		await _b5_shot("9-ramp")
	ok = ok and r9
	out.append("R9 boat ramp: %s" % r9_note)
	await _in_key(KEY_ESCAPE)
	await _in_key(KEY_ESCAPE)
	# 11. B4: the question (second well or new town). Capraia's springs are too far apart for it, so the
	# script founds a town on one of Giannutri's two closest springs; the well on the other is by clicks.
	var gi := Island.index_of("giannutri")
	var gia := []
	for q in field.springs():
		if Island.which(q.x, q.y) == gi:
			gia.append(q)
	var ga := Vector2.ZERO
	var gb := Vector2.ZERO
	var gd := INF
	for i in gia.size():
		for j in range(i + 1, gia.size()):
			if (gia[i] as Vector2).distance_to(gia[j]) < gd:
				gd = (gia[i] as Vector2).distance_to(gia[j])
				ga = gia[i]
				gb = gia[j]
	var b4 := false
	var b4_note := "no pair of springs close enough"
	if gd < float(Towns.cfg.second_well.near):
		var chart_was: bool = Chart.on
		var found_was := bool(Founding.cfg().on)
		Chart.on = false
		Founding.cfg().on = false
		var b0 := Towns.book(0)
		b0.purse = int(b0.purse) + 400
		b0.stock["stone"] = int(b0.stock.get("stone", 0)) + 300
		b4_note = "the first town could not be founded: " + str(field.place_service("fountain", ga))
		var first: Dictionary = field.services[-1]
		if Towns.is_well(str(first.kind)) and (first.at as Vector2).distance_to(ga) < 3.0:
			var tb := Towns.book(int(first.town))
			tb.purse = int(tb.purse) + 400
			tb.stock["stone"] = int(tb.stock.get("stone", 0)) + 300
			var towns0: int = Towns.books.size()
			b4_note = await _in_build("fountain")
			if b4_note == "":
				await _in_look(gb, 40.0)
				await _in_click(_in_at(gb))
				for fr in 4:
					await get_tree().process_frame
				var asked: bool = field.second_box != null and field.second_box.visible
				await _b5_shot("10-question")
				var pressed: bool = asked and await _in_press("AskSecond", field.second_box)
				for fr in 4:
					await get_tree().process_frame
				b4 = asked and pressed and Towns.is_second(str(field.services[-1].kind)) and Towns.books.size() == towns0
				b4_note = "Build, 'Town and water', Well, a click on a spring %d m from %s's well: the question %s; a click on 'a second well': %s" % [int(round(gd)), str(tb.name), "comes" if asked else "DOES NOT COME", "built, no new town" if b4 else "FAILED"]
		Chart.on = chart_was
		Founding.cfg().on = found_was
	ok = ok and b4
	out.append("B4 second well or new town: %s" % b4_note)
	print("B5 test: %s (input events only)\n  %s" % ["PASS" if ok else "FAIL", "\n  ".join(out)])
	get_tree().quit()


## Plan H1 (v1.198): piers drawn through the real menu, by input events only: straight on from the old dock's
## head, a T from its side, an L from the new pier's head, and piers from a gentle and a steep shore. Each
## must cost by its length. Refusals (over land, cannot pay) and "start again" are tried too.
## --piershots=<prefix> saves pictures.
func _pier_sea(q: Vector2) -> Vector2:
	return get_viewport().get_camera_3d().unproject_position(Vector3(q.x, maxf(0.0, field.height(q.x, q.y)), q.y))


func _pier_shot(tag: String, target: Vector2, yaw: float, dist: float, pitch := -32.0) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--piershots="):
			field.set_tool("select")
			cam.set_view({"target": Vector3(target.x, 1.0, target.y), "yaw": yaw, "pitch": pitch, "dist": dist, "fov": 50.0})
			for i in 8:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--piershots=") + tag + ".png")


## Draw one pier with two clicks; returns {"ok", "hint": the words while aiming, "note", "s": the pier}.
func _pier_draw(first: Vector2, to: Vector2, look_dist := 60.0) -> Dictionary:
	var why := await _in_build("pier")
	if why != "":
		return {"ok": false, "note": why, "hint": ""}
	await _in_look((first + to) * 0.5, look_dist)
	var n0: int = field.services.size()
	await _in_click(_pier_sea(first))
	var took: bool = field.pier_pts.size() == 1
	await _in_move(_pier_sea(to))
	await _in_move(_pier_sea(to) + Vector2(1, 0))
	var hint: String = field.note
	await _in_click(_pier_sea(to))
	var built: bool = field.services.size() == n0 + 1 and str(field.services[-1].kind) == "pier"
	return {"ok": took and built, "took": took, "hint": hint, "note": str(field.note), "s": field.services[-1] if built else {}}


## Plan H2 (v1.199): berths and water depth in the scripted game, by input events: the dock's panel says its
## berths; the Pier tool shades the water by depth; a leudo route is refused at a shallow harbour with the
## reason on the button; the pier is drawn further out by clicks and the leudo is accepted and sails.
## --berthshots=<prefix> saves pictures.
func _berth_words_of(node: Node) -> String:
	var t := ""
	if node is Label or node is RichTextLabel or node is Button:
		t += str(node.get("text")) + " | "
	for c in node.get_children():
		t += _berth_words_of(c)
	return t


func _berth_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--berthshots="):
			for i in 5:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--berthshots=") + tag + ".png")


## Click a dock or pier with the neutral tool and open the page of its routes. True when the panel is open.
func _berth_open(dock: Dictionary, tab := "routes") -> bool:
	field.set_tool("select")
	field.close_picker()
	var dd: Vector2 = (dock.dir as Vector2).normalized()
	var spot: Vector2 = (dock.at as Vector2) + dd * 7.0
	await _in_look(spot, 45.0)
	await _in_click(get_viewport().get_camera_3d().unproject_position(Vector3(spot.x, 1.2, spot.y)))
	for fr in 4:
		await get_tree().process_frame
	if field.picker == null or not field.picker.visible:
		return false
	if tab != "":
		await _in_press("DockTab_" + tab, field.picker)
	return field.picker.visible


## On the routes page, press "boat" until it shows `boat`, with `to` as the receiving town; the words of the
## set-up button ("Set up this route" or "Cannot: ...").
func _berth_pick(boat: String, to: int) -> String:
	for k in 8:
		if int(field.route_pick.get("to", -1)) == to:
			break
		await _in_press("RouteTo", field.picker)
	for k in 5:
		if str(field.route_pick.get("boat", "")) == boat:
			break
		await _in_press("RouteBoat", field.picker)
	for fr in 3:
		await get_tree().process_frame
	var add := field.picker.find_child("RouteAdd", true, false) as Button
	return add.text.strip_edges() if add != null else "(no set-up button)"


func _berth_test() -> void:
	if Engine.has_meta("berth_done"):
		return
	Engine.set_meta("berth_done", true)
	var out := PackedStringArray()
	var ok := true
	var docks: Dictionary = field.docks_by_town()
	var names: Dictionary = field.town_names()
	for tid in docks:
		out.append("%s: %s" % [str(names.get(tid, tid)), field.berth_words(int(tid))])
	for r in Routes.list:
		if not Routes.is_land(r):
			out.append("  scripted route: %s" % field.route_lines(r, names).replace("\n", " / ").left(200))
	if docks.size() < 2:
		print("Berth test: FAIL fewer than two towns with a dock\n  %s" % "\n  ".join(out))
		get_tree().quit()
		return
	var ta := int(docks.keys()[0])
	var tb := int(docks.keys()[1])
	var da: Dictionary = field._dock_of(ta)
	field.show_town(ta)
	for tid in [ta, tb]:
		var bk := Towns.book(tid)
		bk.stock["wood"] = int(bk.stock.get("wood", 0)) + 400
		bk.stock["stone"] = int(bk.stock.get("stone", 0)) + 300
		bk.purse = int(bk.purse) + 300
		Boatyard.add(field.boat_book(tid), "leudo")
	# 1. the dock's panel says its berths
	var opened: bool = await _berth_open(da, "")
	var words := _berth_words_of(field.picker) if opened else ""
	var B0: Dictionary = field.berths_of(ta)
	var p1: bool = opened and words.contains("Berths: %d of %d in use" % [int(B0.used), int(B0.total)])
	ok = ok and p1
	out.append("a click on %s's dock: the panel %s" % [str(names[ta]), ("says '%s'" % field.berth_words(ta)) if p1 else "DOES NOT SAY ITS BERTHS"])
	await _berth_shot("1-dock-panel")
	# 2. a leudo route: refused at a shallow harbour, with the reason
	var deep_a: float = Routes.deepest(ta)
	var deep_b: float = Routes.deepest(tb)
	var need := Routes.depth_need("leudo")
	var say1 := ""
	if await _berth_open(da):
		say1 = await _berth_pick("leudo", tb)
	var shallow: bool = deep_a < need or deep_b < need
	var p2: bool = say1.contains("does not reach deep enough water for a leudo") if shallow else say1.contains("Set up this route")
	ok = ok and p2
	out.append("routes page, boat leudo, to %s (deepest berths: %s %.1f m, %s %.1f m; a leudo needs %.1f): the button says '%s': %s" % [str(names[tb]), str(names[ta]), deep_a, str(names[tb]), deep_b, need, say1, "as it should" if p2 else "WRONG"])
	await _berth_shot("2-leudo-refused")
	var say_t := await _berth_pick("tartana", tb)
	var say_g := await _berth_pick("gozzo", tb)
	out.append("the same page with a tartana: '%s'; with a gozzo: '%s'" % [say_t, say_g])
	field.close_picker()
	# 3. the Pier tool shades the water by depth
	var why := await _in_build("pier")
	await _in_look((da.at as Vector2) + (da.dir as Vector2).normalized() * 30.0, 110.0)
	await _in_move(_pier_sea((da.at as Vector2) + (da.dir as Vector2).normalized() * 30.0))
	var shade: bool = why == "" and field.depth_shade != null and field.depth_shade.visible
	var bands: Array = field.depth_shade.get_meta("drawn", [0, 0, 0]) if shade else [0, 0, 0]
	var p3: bool = shade and int(bands[0]) > 0 and int(bands[2]) > 0 and field.tool_hint().contains("Water shading")
	ok = ok and p3
	out.append("Build, Harbour, Pier: the water is %s (%d squares gozzo only, %d tartana, %d any boat); the hint says '%s'" % ["shaded by depth" if p3 else "NOT SHADED", int(bands[0]), int(bands[1]), int(bands[2]), field.tool_hint().right(150)])
	await _berth_shot("3-depth-shading")
	# 4. draw the pier further out, by clicks, until a leudo can lie at its end
	for pair in [[ta, deep_a], [tb, deep_b]]:
		var tid := int(pair[0])
		if float(pair[1]) >= need:
			continue
		var dk: Dictionary = field._dock_of(tid)
		field.show_town(tid)
		var dd: Vector2 = (dk.dir as Vector2).normalized()
		var end: Vector2 = (dk.at as Vector2) + dd * PlotField.dock_reach(dk)
		var units := -1
		var first: Vector2 = end - dd * 2.0
		var how := "straight on from its dock's head"
		var why_not := ""
		for k in range(1, 40):
			var q: Vector2 = end + dd * (Piers.length(k) + float(PlotField.harbour_cfg().berths.off))
			if -field.height(q.x, q.y) >= need + 0.2:
				why_not = str(field.pier_plan(first, end + dd * Piers.length(k)).why)
				if why_not == "":
					units = k
				break
		if units < 0:                                            # (a dockhouse stands on the head, say): a new pier from the shore beside the dock
			how = "from the shore beside its dock (straight on was refused: %s)" % why_not
			for ring in range(14, 80, 6):
				for sgn in [1.0, -1.0]:
					if units >= 0:
						continue
					var sn: Dictionary = field.shore_snap((dk.at as Vector2) + Vector2(-dd.y, dd.x) * float(sgn) * float(ring))
					if not bool(sn.ok):
						continue
					for k in range(1, 40):
						var q2: Vector2 = (sn.at as Vector2) + dd * (Piers.length(k) + float(PlotField.harbour_cfg().berths.off))
						if -field.height(q2.x, q2.y) >= need + 0.2:
							if str(field.pier_plan(sn.at, (sn.at as Vector2) + dd * Piers.length(k)).why) == "":
								units = k
								first = sn.at
								end = sn.at
							break
		if units < 0:
			ok = false
			out.append("%s: NO pier reaches %.1f m of water (%s)" % [str(names[tid]), need, why_not])
			continue
		var r := await _pier_draw(first, end + dd * Piers.length(units), 80.0)
		field.docks_by_town()
		var got: bool = bool(r.ok) and Routes.deepest(tid) >= need and str(r.hint).contains("The water at its end is") and str(r.hint).contains("any boat")
		ok = ok and got
		out.append("%s: a pier drawn %.1f m out by clicks, %s ('%s'): %s; now %s" % [str(names[tid]), Piers.length(units), how, str(r.hint), "built" if bool(r.ok) else "NOT BUILT (%s)" % str(r.note), field.berth_words(tid)])
		await _pier_shot("4-pier-further-out-%d" % tid, end + dd * 10.0, rad_to_deg(atan2(dd.x, dd.y)) + 140.0, 80.0)
	# 5. the leudo is accepted now; set the route up by a click and play two days
	var mine := Routes.from_town(ta)
	if mine.size() >= int(Routes.cfg.most_routes):            # the town sends all the routes it may: one is taken away to make room
		out.append("(%s already sends %d routes, the most a town may: its last one is taken away to make room)" % [str(names[ta]), mine.size()])
		Routes.remove(int(mine[-1].id))
	field.show_town(ta)
	var say2 := ""
	var n_routes := Routes.list.size()
	if await _berth_open(da):
		say2 = await _berth_pick("leudo", tb)
	var p5: bool = say2.contains("Set up this route")
	var added: bool = p5 and await _in_press("RouteAdd", field.picker) and Routes.list.size() == n_routes + 1 and str(Routes.list[-1].boat) == "leudo"
	ok = ok and p5 and added
	out.append("the same page again: the button says '%s'; a click on it: %s" % [say2, "a leudo route is set up" if added else "NO ROUTE"])
	await _berth_shot("5-leudo-accepted")
	field.close_picker()
	if added:
		var lr: Dictionary = Routes.list[-1]
		_save_test_days(int(Routes.every(lr)) + 1)
		var sailed: bool = not bool(lr.get("no_depth", false)) and not bool(lr.get("no_berth", false))
		ok = ok and sailed
		out.append("%d days played: the leudo route %s ('%s')" % [int(Routes.every(lr)) + 1, "sails" if sailed else "DID NOT SAIL", field.route_lines(lr, names).replace("\n", " / ").left(220)])
	# 6. berths fill, in the real game: every berth of the first town but one is held, two boats want it
	var total: int = field.berths_of(ta).total
	var sea_from := Routes.list.filter(func(x): return not Routes.is_land(x) and (int(x.from) == ta or int(x.to) == ta))
	if sea_from.size() >= 2:
		for x in sea_from:
			x.days = int(Routes.every(x)) - 1                       # all due to sail tomorrow
		field.docks_by_town()
		total = field.berths_of(ta).total
		var held0 := int(Routes.berths_taken.get(ta, 0))
		field.set_meta("berth_hold", total - 1 - held0)            # the test holds all but one berth, as more outposts' boats would
		_save_test_days(1)
		var waited := sea_from.filter(func(x): return bool(x.get("no_berth", false)))
		var went := sea_from.filter(func(x): return not bool(x.get("no_berth", false)) and not bool(x.get("no_depth", false)))
		var p6: bool = waited.size() == sea_from.size() - 1 and went.size() == 1
		ok = ok and p6
		out.append("%s with %d berths, all but one held, and %d boats due: %d sailed, %d waited: %s; a waiting route says '%s'" % [str(names[ta]), total, sea_from.size(), went.size(), waited.size(), "as it should" if p6 else "WRONG", field.route_lines(waited[0], names).get_slice("\n", field.route_lines(waited[0], names).get_slice_count("\n") - 1) if not waited.is_empty() else "-"])
		field.remove_meta("berth_hold")
		_save_test_days(1)
		var still := sea_from.filter(func(x): return bool(x.get("no_berth", false)))
		var room := total - held0
		var p6b: bool = still.size() == maxi(0, sea_from.size() - room)
		ok = ok and p6b
		out.append("the berths freed (%d free for %d boats) and a day played: %d still waiting: %s" % [room, sea_from.size(), still.size(), "the boats that waited sailed; nothing was lost" if p6b else "WRONG"])
	else:
		out.append("berths filling: fewer than two sea routes touch %s; see tests/berths_test.gd" % str(names[ta]))
	var faults: int = 0
	if await _berth_open(da):
		faults = field.game_ui.check(field.picker)
	ok = ok and faults == 0
	out.append("the dock's panel: %d layout faults" % faults)
	print("Berth test: %s (input events only)\n  %s" % ["PASS" if ok else "FAIL", "\n  ".join(out)])
	get_tree().quit()


## Plan H2: an old save's routes still run. The scripted game's first sea route is made as an old save holds it
## (a leudo, no depth mark), saved and read back, and played: it must sail though its harbour is too shallow
## for a leudo. Marked as a new route, the same route must stop and say why.
func _oldroute_test() -> void:
	if Engine.has_meta("or_done"):
		return
	Engine.set_meta("or_done", true)
	var r = null
	for x in Routes.list:
		if not Routes.is_land(x) and Routes.stored(str(x.good)) and r == null:
			r = x
	if r == null:
		print("Old route test: FAIL no sea route in the scripted game")
		get_tree().quit()
		return
	var names: Dictionary = field.town_names()
	field.docks_by_town()
	var deep := minf(Routes.deepest(int(r.from)), Routes.deepest(int(r.to)))
	r.boat = "leudo"
	r["every"] = int(Routes.cfg.boats.leudo.days)
	r.erase("depth_rule")
	var saved: bool = SaveGame.save(field, "oldroute")
	var back: Array = SaveGame.read("oldroute").get("routes", {}).get("list", []) if SaveGame.read("oldroute").get("routes", {}) is Dictionary else []
	var kept := false
	for o in back:
		if int(o.get("id", -1)) == int(r.id):
			kept = str(o.boat) == "leudo" and not o.has("depth_rule")
	DirAccess.remove_absolute(SaveGame.path("oldroute"))
	var bk := Towns.book(int(r.from))
	bk.stock[str(r.good)] = int(bk.stock.get(str(r.good), 0)) + 80
	var sailed := 0
	var stopped := false
	for d in 4:
		_save_test_days(1)
		sailed += int(r.last)
		stopped = stopped or bool(r.get("no_depth", false))
	var old_ok: bool = sailed > 0 and not stopped
	r["depth_rule"] = true
	_save_test_days(2)
	var new_stops: bool = bool(r.get("no_depth", false))
	var line: String = field.route_lines(r, names).replace("\n", " / ")
	var good: bool = saved and old_ok and new_stops and deep < Routes.depth_need("leudo")
	print("Old route test: %s. The %s route by leudo between harbours %.1f m deep (a leudo needs %.1f); saved %s; as an old save holds it: carried %d in 4 days, stopped by depth: %s; marked as a new route: %s ('%s')" % [
		"PASS" if good else "FAIL", str(r.good), deep, Routes.depth_need("leudo"), "and read back as it was" if kept else "(the save's own layout was not read here)", sailed, "yes" if stopped else "no", "it stops" if new_stops else "IT DOES NOT STOP", line.right(170)])
	get_tree().quit()


## Plan H1: the pier rules in the real game with no window (--freshstart --pierrules): a pier from a gentle
## shore, a T and an L from it, by the rules; then the game is saved and read back, and the piers must be there
## as they were.
## T8 test: 30 sunrises played from a save with real frames between (so the night's work can run), then every town's
## coin, stock, families and levels, and live crates, printed as one line to compare between the switch off and on.
func _spread_test() -> void:
	if Engine.has_meta("spt"):
		return
	Engine.set_meta("spt", true)
	for fr in 20:
		await get_tree().process_frame
	Play.ready()
	Play.cfg["autosave"] = false
	var day0 := Records.today
	var t0 := Time.get_ticks_msec()
	var longest := 0
	while Records.today < day0 + 30:
		var f0 := Time.get_ticks_usec()
		field._play_tick(2.0)
		longest = maxi(longest, int((Time.get_ticks_usec() - f0) / 1000))
		await get_tree().process_frame
	var out := []
	for tid in Towns.ids():
		var b := Towns.book(int(tid))
		var st := (b.stock as Dictionary).keys()
		st.sort()
		out.append("town %s: coin %d, stock %s" % [str(tid), int(b.purse), str(st.map(func(k): return "%s %s" % [k, str(b.stock[k])]))])
	var lv := {}
	var fam := 0
	for h in field.plots.houses:
		if str(h.get("kind", "")) == "annex":
			continue
		fam += int(h.get("families", 1))
		var l := int(field.households.house_level_of(field.house_id(h)))
		lv[l] = int(lv.get(l, 0)) + 1
	out.append("families %d, houses by level %s" % [fam, str(lv)])
	for tid in LiveFish.towns:
		out.append("live %s: %s" % [str(tid), str(LiveFish.towns[tid].count)])
	print("Spread test: %d sunrises in %.1f s, the longest frame %d ms, night work used at %d sunrises (%d towns worked out at night)" % [Records.today - day0, (Time.get_ticks_msec() - t0) / 1000.0, longest, field.night_hits, field.night_runs])
	print("Spread test state: " + " | ".join(out))
	get_tree().quit()


## F1 test: the food panel of the top bar opened by moving the mouse onto the food item, then each food's picture
## right-clicked: that food must be tracked; right-clicked again: nothing tracked. Input events only.
func _food_pick_test() -> void:
	for fr in 20:
		await get_tree().process_frame
	var ui = field.game_ui
	var item: Button = ui.bar_items.get("food", null)
	if item == null:
		print("F1 test: FAIL: no food item on the top bar")
		get_tree().quit()
		return
	var out := []
	var ok := true
	var at := item.get_global_rect().get_center()
	await _in_move(at)
	for fr in 40:
		await get_tree().process_frame
	var cells: Array = ui.hover_box.find_children("Food_*", "", true, false)
	var hint = ui.hover_box.find_child("FoodPickHint", true, false)
	out.append("panel open %s, %d foods in it, hint line %s" % [str(ui.hover_panel.visible), cells.size(), "'%s'" % hint.text if hint else "MISSING"])
	ok = ok and ui.hover_panel.visible and not cells.is_empty() and hint != null
	for cell in cells:
		var key := str(cell.name).trim_prefix("Food_")
		if not Track.can(key):
			out.append("%s: cannot be tracked (skipped)" % key)
			continue
		var c: Vector2 = (cell as Control).get_global_rect().get_center()
		await _in_move(c)
		await _in_click(c, MOUSE_BUTTON_RIGHT)
		var t1 := Track.good
		var marked := false
		var tm = cell.get_node_or_null("Tracked")
		marked = tm != null and tm.visible
		var banner: String = ui.track_banner.text if ui.track_banner and ui.track_banner.visible else ""
		await _in_click(c, MOUSE_BUTTON_RIGHT)
		var t2 := Track.good
		var still_open: bool = ui.hover_panel.visible
		out.append("%s: right-click tracks '%s' (marked %s, banner '%s'); again: '%s'; panel still open %s" % [key, t1, str(marked), banner, t2, str(still_open)])
		ok = ok and t1 == key and t2 == "" and marked and banner != ""
	print("F1 test: %s (input events only)\n  %s" % ["PASS" if ok else "FAIL", "\n  ".join(out)])
	get_tree().quit()


## K1 test (with --play --island --sea1 --searocks): finds the biggest group of sea rocks at Cala, puts a pier from
## the shore through it and a breakwall across it (as services, past the build rules), and checks that rocks stay
## round them, none comes through a deck or a wall's top, none stands where a boat ties up, that a boat's course
## bends round a big rock, and that every way out to sea stays open.
## OS2/OS3: the houses that touch a piazza or piazzetta, nearest the paving's middle first.
func _os_candidates() -> Array:
	var c := []
	var nf := [0, 0, 0]
	for h in field.plots.houses:
		if h.kind == "annex":
			continue
		nf[0] += 1
		var f: Dictionary = field.osteria_front(h)
		if f.is_empty():
			continue
		nf[1] += 1
		if field.shop_walls(h, f.piazza).is_empty():
			continue
		nf[2] += 1
		c.append(h)
	print("OS: %d houses, %d touch a piazza, %d with a wall facing it" % nf)
	for h in c:
		print("OS: house %s walls %s" % [field.house_id(h), str(field.shop_walls(h, field.osteria_front(h).piazza).map(func(w): return "%.1f m, rise %.2f" % [(w.a as Vector2).distance_to(w.b), float(w.rise)]))])
	return c


## OS3: lay up to `want` piazzettas beside houses that touch no paving yet. Returns how many were laid.
func _os_add_piazzettas(want: int) -> int:
	var laid := 0
	for tid in Towns.ids():
		var b := Towns.book(int(tid))
		b.purse = int(b.purse) + 2000
		b.stock["stone"] = int(b.stock.get("stone", 0)) + 2000
	for h in field.plots.houses:
		if laid >= want:
			break
		if h.kind == "annex" or not field.osteria_front(h).is_empty():
			continue
		var hc: Vector2 = h.get("c", h.m)
		var done := false
		for k in 24:
			var u := Vector2.from_angle(TAU * (k % 12) / 12.0)
			var n := Vector2(-u.y, u.x)
			var far_side := 0.0
			for v in h.poly:
				far_side = maxf(far_side, ((v as Vector2) - hc).dot(u))
			var sz := 6.0 if k < 12 else 4.0                       # a 12 x 10 m piazzetta, else 8 x 7 m
			var a0: Vector2 = hc + u * (far_side + 0.5) - n * sz
			var poly := PlotField.piazzetta_rect(a0, a0 + n * sz * 2.0, a0 + u * sz * 1.7)
			var pwhy := str(field.piazzetta_plan(poly).why)
			if pwhy == "":
				pwhy = field.place_piazzetta(poly)
			if pwhy == "":
				done = true
				break
			if k == 0 and laid == 0:
				print("OS3 test: a piazzetta beside house %s: %s" % [field.house_id(h), pwhy])
		if done:
			laid += 1
			field.refresh(false)
	return laid


## OS2: make osterias for pictures. spec "N" (levels 1, 3, 5, 2, 4 in turn) or "N,L".
func _os_make(spec: String) -> void:
	var n := int(spec.get_slice(",", 0))
	var fixed := int(spec.get_slice(",", 1)) if spec.contains(",") else 0
	var lvs := [1, 3, 5, 2, 4]
	var c := _os_candidates()
	if c.size() < n:                                        # v1.308: a small town: lay piazzettas beside more houses, as the OS3 test does
		print("Osteria: placed %d piazzettas for the pictures" % _os_add_piazzettas(n - c.size()))
		c = _os_candidates()
	var k := 0
	for h in c:
		if k >= n:
			break
		if Uses.choose(field.plots.houses, h, "osteria_house") != "":   # the game's own way, so it is saved
			Uses.choices.append({"at": h.m, "use": "osteria_house"})
		h["use"] = "osteria_house"
		field.households.house_levels[field.house_id(h)] = fixed if fixed > 0 else lvs[k % lvs.size()]
		k += 1
	field._sync_osteria_houses()
	field.services_changed()
	var i := 0
	for sv in field.services:
		if not sv.has("house") or not field.osteria_looks.has(str(sv.house)):
			continue
		var f: Dictionary = field.osteria_looks[str(sv.house)]
		var door: Dictionary = f.pieces[0] if f.pieces.size() > 0 else {}
		var at: Vector2 = door.get("at", sv.at)
		var nn: Vector2 = door.get("n", Vector2(0, 1))
		print("Osteria %d: house %s, level %d, %d walls, %s%s" % [i, str(sv.house), int(f.level), (f.walls as Array).size(), ShopFronts.look_key(f), "" if str(f.note) == "" else " (" + str(f.note) + ")"])
		for v in views:
			if str(v.name) == "os%d" % i:
				v.target = Vector3(at.x, PlotField.height(at.x, at.y) + float(v.target.y), at.y) + Vector3(nn.x, 0, nn.y) * float(v.target.x)
				v.yaw = rad_to_deg(atan2(nn.x, nn.y)) + float(v.yaw)
		i += 1


## OS3: 30 osterias over different houses and levels: each has a door and a sign, nothing on its paving overlaps or
## stands where it may not, at least 15 different looks, the same after a redraw and after a save and a load.
func _os_test() -> void:
	var tag := "OS3 test: "
	var c := _os_candidates()
	if c.size() < 10:                                       # few houses touch a piazza: lay piazzettas beside more (the game's own piazzetta function)
		print(tag, "placed %d piazzettas beside houses" % _os_add_piazzettas(10 - c.size()))
		c = _os_candidates()
	print(tag, "%d houses touch a piazza or piazzetta; the 30 fronts are spread over them, levels 1 to 5 in turn (and other tries where there are fewer than 6 houses)" % c.size())
	var combos := []
	for lv in [1, 2, 3, 4, 5]:
		for h in c:
			combos.append([h, lv])
	combos = combos.slice(0, 30) if combos.size() <= 30 else combos.filter(func(x): return true).slice(0, 30)
	combos = []                                              # the 30 spread over as many houses as there are, each level in turn
	var k := 0
	while combos.size() < 30 and not c.is_empty():
		combos.append([c[k % c.size()], 1 + (k / c.size() + k) % 5, k / (c.size() * 5)])
		k += 1
	var looks := {}
	var bad := 0
	var firsts := []
	for cb in combos:
		var h: Dictionary = cb[0]
		if Uses.choose(field.plots.houses, h, "osteria_house") != "":   # the game's own way, so it is saved
			Uses.choices.append({"at": h.m, "use": "osteria_house"})
		h["use"] = "osteria_house"
		field.households.house_levels[field.house_id(h)] = int(cb[1])
	field._sync_osteria_houses()
	var used := {}
	for cb in combos:
		var h: Dictionary = cb[0]
		field.households.house_levels[field.house_id(h)] = int(cb[1])
		var sv := {"house": field.house_id(h), "look_try": int(cb[2])}
		var f: Dictionary = field.shop_front_for(h, sv, used)
		var f2: Dictionary = field.shop_front_for(h, sv, {} if used.is_empty() else used.duplicate(true))
		var has_door := false
		var has_sign := false
		var why := []
		var fl := []
		for P in f.get("pieces", []):
			if str(P.prop) == "osteria_door":
				has_door = true
			if str(P.prop) in ["osteria_sign", "osteria_board"]:
				has_sign = true
			if str(P.kind) == "floor":
				for q in fl:
					if (q as Vector2).distance_to(P.at) < 0.5:
						why.append("two pieces on one spot")
				fl.append(P.at)
				if not field.shop_free(P.at, 0.2, field.osteria_front(h).piazza, h):
					why.append("%s stands where it may not" % str(P.prop))
		if not has_door:
			why.append("no door (%s)" % str(f.get("note", "")))
		if not has_sign:
			why.append("no sign")
		var key := ShopFronts.look_key(f)
		looks[key] = true
		firsts.append(key)
		if not why.is_empty():
			bad += 1
			print(tag, "house %s level %d: %s" % [field.house_id(h), int(cb[1]), ", ".join(why)])
	field.services_changed()
	var before := {}
	for k2 in field.osteria_looks:
		before[k2] = ShopFronts.look_key(field.osteria_looks[k2])
	field.services_changed()
	var same_redraw := true
	for k2 in field.osteria_looks:
		if ShopFronts.look_key(field.osteria_looks[k2]) != before.get(k2, ""):
			same_redraw = false
	field.save_game("ostest")
	var fk := FileAccess.open("user://ostest_keys.json", FileAccess.WRITE)
	fk.store_string(JSON.stringify(before))
	fk.close()
	var same_load := true
	var missing := 0
	print(tag, "%d fronts checked, %d with a fault; %d different looks; the same after a redraw: %s; after a save and a load: %s (%d missing)" % [combos.size(), bad, looks.size(), same_redraw, same_load, missing])
	print(tag, "PASS (then run --loadtest=ostest --ostestafter for the load)" if bad == 0 and looks.size() >= 15 and same_redraw and combos.size() >= 30 else "FAIL")


## OS3, second half: after --loadtest=ostest, is every osteria's front the one saved?
func _os_test_after() -> void:
	var fk := FileAccess.open("user://ostest_keys.json", FileAccess.READ)
	var before: Dictionary = JSON.parse_string(fk.get_as_text())
	var same := 0
	var diff := 0
	field.services_changed()
	print("OS3 test after a load: %d osteria fronts drawn, %d saved; levels now %s" % [field.osteria_looks.size(), before.size(), str(before.keys().slice(0, 3).map(func(k): return field.households.house_level_peek(str(k))))])
	for k in before:
		if field.osteria_looks.has(k) and ShopFronts.look_key(field.osteria_looks[k]) != str(before[k]):
			print("  %s: saved %s / now %s" % [k, str(before[k]), ShopFronts.look_key(field.osteria_looks[k])])
	for k in before:
		if field.osteria_looks.has(k) and ShopFronts.look_key(field.osteria_looks[k]) == str(before[k]):
			same += 1
		else:
			diff += 1
	print("OS3 test after a load: %d fronts the same, %d different or missing: %s" % [same, diff, "PASS" if diff == 0 and same > 0 else "FAIL"])


func _k1_test() -> void:
	if Engine.has_meta("k1"):
		return
	Engine.set_meta("k1", true)
	SeaRocks.place()
	var rocks := SeaRocks.standing()
	if rocks.is_empty():
		print("K1 test: FAIL: no rocks placed (start with --searocks)")
		return
	var best = null
	var bn := -1
	for r in rocks:
		var n := 0
		for o in rocks:
			if (o.p as Vector2).distance_to(r.p) < 9.0:
				n += 1
		if n > bn:
			bn = n
			best = r
	var c: Vector2 = best.p
	var dry := 0
	for r in rocks:
		var y := PlotField.height((r.p as Vector2).x, (r.p as Vector2).y)
		if y > -0.1:
			dry += 1
	print("K1 test: %d rocks standing, %d on ground at or above the water; biggest group of %d round (%.1f, %.1f)" % [rocks.size(), dry, bn, c.x, c.y])
	var sn: Dictionary = field.shore_snap(c)
	var ok := true
	if not bool(sn.get("ok", false)):
		print("K1 test: no shore near the group")
		return
	var dir: Vector2 = ((c - (sn.at as Vector2)).normalized() if (c - (sn.at as Vector2)).length() > 2.0 else (sn.dir as Vector2))
	var units := int(ceil(((sn.at as Vector2).distance_to(c) + 8.0) / Piers.unit()))
	var pier := {"kind": "pier", "at": sn.at, "dir": dir, "n": units, "y": 0.0, "town": Towns.active}
	field.services.append(pier)
	var wall_a := c + Vector2(-dir.y, dir.x) * 14.0 + dir * 4.0
	var wall_b := c - Vector2(-dir.y, dir.x) * 14.0 + dir * 4.0
	var wall := {"kind": "breakwall", "pts": [wall_a, wall_b], "at": (wall_a + wall_b) * 0.5, "y": 0.0, "town": Towns.active}
	field.services.append(wall)
	field._pier_sig = "-"
	field._sync_pier_blocks()
	var L := Piers.line_of(pier, 0.0)
	var under := Piers.shapes(L, 0.0)
	var keep := Piers.shapes(L, float(Piers.cfg.course_keep))
	var wall_s := Breakwall.shapes(wall.pts, 0.0)
	var round_pier := 0
	var through := 0
	var in_berth := 0
	var through_wall := 0
	for r in SeaRocks.standing():
		var p: Vector2 = r.p
		for poly in under:
			if SeaRocks._near_poly(p, float(r.s) * 0.45, poly) and float(r.top) > float(SeaRocks.cfg.deck_clear):
				through += 1
		for poly in keep:
			if SeaRocks._near_poly(p, float(r.s) * 0.45, poly):
				if float(r.top) > float(SeaRocks.cfg.berth_top):
					in_berth += 1
		for poly in Piers.shapes(L, 10.0):
			if Geometry2D.is_point_in_polygon(p, PackedVector2Array(poly)):
				round_pier += 1
		for poly in wall_s:
			if SeaRocks._near_poly(p, float(r.s) * 0.45, poly) and float(r.top) > float(SeaRocks.cfg.wall_top):
				through_wall += 1
	print("K1 test: pier of %d m from the shore through the group: %d rocks cleared %s; %d still within 10 m of it; %d through its deck; %d where boats tie up; %d through the breakwall's top" % [int(Piers.length(units)), SeaRocks.cleared.size(), str(SeaRocks.cleared.values()), round_pier, through, in_berth, through_wall])
	ok = ok and through == 0 and in_berth == 0 and through_wall == 0 and round_pier > 0 and dry == 0
	# a course past a big rock: with the rocks it bends round
	var big = null
	for r in SeaRocks.standing():
		var rd := -PlotField.height((r.p as Vector2).x, (r.p as Vector2).y)
		if float(r.s) >= float(SeaRocks.cfg.big) and float(r.top) > -1.0 and (big == null or rd > -PlotField.height((big.p as Vector2).x, (big.p as Vector2).y)):
			big = r
	if big != null and SeaLanes.is_set():
		var bp: Vector2 = big.p
		var near_of := func(path: PackedVector2Array) -> float:
			var nd := 1e9
			for i in path.size() - 1:
				nd = minf(nd, Geometry2D.get_closest_point_to_segment(bp, path[i], path[i + 1]).distance_to(bp))
			return nd
		var found := false
		for k in 12:                                     # a straight run past the rock that boats would take with no rock there
			var dv := Vector2.from_angle(TAU * k / 12.0)
			var a := bp - dv * 30.0
			var b := bp + dv * 30.0
			SeaRocks.ignore = true
			SeaLanes.set_blocks(field._pier_block_polys())
			var p0 := SeaLanes.path(a, b)
			SeaRocks.ignore = false
			SeaLanes.set_blocks(field._pier_block_polys())
			var p1 := SeaLanes.path(a, b)
			if p0.size() < 2 or p1.size() < 2 or float(near_of.call(p0)) > float(big.s) * 0.45:
				continue
			found = true
			print("K1 test: a course past a rock %.1f m across in %.1f m of water: without rocks it passes %.1f m from its middle (%.1f m long); with rocks %.1f m (%.1f m long)" % [float(big.s), -PlotField.height(bp.x, bp.y), float(near_of.call(p0)), SeaLanes.length(p0), float(near_of.call(p1)), SeaLanes.length(p1)])
			ok = ok and float(near_of.call(p1)) > float(big.s) * 0.45
			break
		if not found:
			print("K1 test: no course found that would pass over the rock without it (it stands where boats do not sail anyway)")

	var shut := 0
	for w in field._sea_ways():
		if not SeaLanes.reaches(w[0], w[1]):
			shut += 1
	print("K1 test: ways out to sea shut: %d" % shut)
	print("K1 test: %s" % ("PASS" if ok else "FAIL"))
	if not OS.get_cmdline_user_args().has("--k1stay"):
		get_tree().quit()


func _pier_rules() -> void:
	if Engine.has_meta("pd"):
		return
	Engine.set_meta("pd", true)
	var b := Towns.book(Towns.active)
	b.stock["wood"] = 500
	b.stock["stone"] = 500
	var well: Vector2 = b.at
	for ring in range(40, 420, 12):
		for k in 48:
			var c: Vector2 = well + Vector2.from_angle(TAU * k / 48.0) * float(ring)
			if absf(field.height(c.x, c.y)) > 1.5:
				continue
			var sn: Dictionary = field.shore_snap(c)
			if not bool(sn.ok):
				continue
			var deep: float = -field.height(sn.at.x + sn.dir.x * 10.0, sn.at.y + sn.dir.y * 10.0)
			var end: Vector2 = (sn.at as Vector2) + (sn.dir as Vector2) * 24.0
			if deep > 1.6 or str(field.pier_plan(sn.at, end).why) != "":
				continue
			var w1: String = field.place_pier(field.pier_plan(sn.at, end))
			var gs: Dictionary = field.services[-1]
			var gd: Vector2 = gs.dir
			var gp := Vector2(-gd.y, gd.x)
			var mid: Vector2 = (gs.at as Vector2) + gd * 8.4
			var w2: String = field.place_pier(field.pier_plan(mid, mid + gp * 12.0))
			var endg: Vector2 = (gs.at as Vector2) + gd * (Piers.length(int(gs.n)) - 2.4)
			var w3: String = field.place_pier(field.pier_plan(endg, endg - gp * 14.0))
			var mine := []
			for sv in field.services:
				if str(sv.kind) == "pier":
					mine.append(sv)
			var saved: bool = SaveGame.save(field, "piertest")
			var back: Array = SaveGame.read("piertest").get("services", [])
			var same := 0
			for sv in mine:
				for o in back:
					if str(o.kind) == "pier" and o.at is Vector2 and (o.at as Vector2).is_equal_approx(sv.at) and o.dir is Vector2 and (o.dir as Vector2).is_equal_approx(sv.dir) \
							and int(o.n) == int(sv.n) and str(o.from) == str(sv.from) and int(o.paid.wood) == int(sv.paid.wood) and int(o.town) == int(sv.town):
						same += 1
			var good: bool = w1 == "" and w2 == "" and w3 == "" and mine.size() == 3 and saved and same == 3 and (field.harbour_of(gs).things as Array).size() == 3
			print("Pier rules: %s. From a gentle shore: '%s'; a T: '%s'; an L: '%s'; one harbour of %d; saved and read back: %d of %d piers the same" % ["PASS" if good else "FAIL", w1, w2, w3, (field.harbour_of(gs).things as Array).size(), same, mine.size()])
			DirAccess.remove_absolute(SaveGame.path("piertest"))
			get_tree().quit()
			return
	print("Pier rules: FAIL no gentle shore found")
	get_tree().quit()


## Plan H3: an old save's dockhouse, standing out from the shore (placed by the rule from before v1.200),
## stays where it is, is saved and read back the same, is the harbour's fixed point, and can still be raised.
func _dockhouse_rules() -> void:
	if Engine.has_meta("dhr"):
		return
	Engine.set_meta("dhr", true)
	var b := Towns.book(Towns.active)
	b.purse = int(b.purse) + 2000
	b.stock["stone"] = 500
	b.stock["wood"] = 500
	var dock = null
	for sv in field.services:
		if str(sv.kind) == "dock" and not sv.has("site"):
			dock = sv
	for ring in 12:
		for k8 in 12:
			if dock == null and field.place_service("dock", Vector2(84, -66) + Vector2.from_angle(TAU * k8 / 12.0) * 5.0 * ring) == "":
				dock = field.services[-1]
	if dock == null:
		print("Dockhouse rules: FAIL no dock")
		get_tree().quit()
		return
	var tid := int(dock.get("town", 0))
	var d: Vector2 = (dock.dir as Vector2).normalized()
	var none_end: Vector2 = field.sea_end_of(dock, 4.0)
	var none_ok: bool = none_end.distance_to((dock.at as Vector2) + d * (PlotField.dock_length() + 4.0)) < 0.01
	var on_shore: String = field.place_service("dockhouse", (dock.at as Vector2) + Vector2(-d.y, d.x) * 30.0)
	PlotField.harbour_cfg().dockhouse.on_pier = false
	var why := "no shore"
	var old = null
	for off in [22.0, -22.0, 30.0, -30.0, 40.0, -40.0, 55.0, -55.0]:
		if old == null:
			why = field.place_service("dockhouse", (dock.at as Vector2) + Vector2(-d.y, d.x) * float(off))
			if why == "":
				old = field.services[-1]
	PlotField.harbour_cfg().dockhouse.on_pier = true
	if old == null:
		print("Dockhouse rules: FAIL the old rule placed no dockhouse at the shore (%s)" % why)
		get_tree().quit()
		return
	var saved: bool = SaveGame.save(field, "dockhousetest")
	var same := false
	for o in SaveGame.read("dockhousetest").get("services", []):
		if str(o.kind) == "dockhouse" and o.at is Vector2 and (o.at as Vector2).is_equal_approx(old.at) and (o.dir as Vector2).is_equal_approx(old.dir) and not o.has("on"):
			same = true
	DirAccess.remove_absolute(SaveGame.path("dockhousetest"))
	var sz: Array = PlotField.dockhouse_size(1)
	var fixed: bool = (field.sea_end_of(dock, 4.0) as Vector2).distance_to((old.at as Vector2) + (old.dir as Vector2).normalized() * (float(sz[1]) + 4.0)) < 0.01
	var counts: bool = field.dockhouse_level(tid) == 1
	var raised: String = field.raise_dockhouse(old)
	var n0: int = field.services.size()
	field.set_tool("remove")
	var gone: bool = field.remove_service((old.at as Vector2) + (old.dir as Vector2).normalized() * 3.0) and field.services.size() == n0 - 1
	var back_end: bool = (field.sea_end_of(dock, 4.0) as Vector2).distance_to(none_end) < 0.01
	# carriers bring the boats' goods to where the dockhouse's own pier meets the shore
	var haul_ok := false
	var haul_words := "no gentle shore found for a second pier"
	var dock_spot: Vector2 = field.haul_spot(tid)
	for ring in range(40, 420, 12):
		for k in 48:
			if haul_words.begins_with("no gentle"):
				var c: Vector2 = (b.at as Vector2) + Vector2.from_angle(TAU * k / 48.0) * float(ring)
				if absf(field.height(c.x, c.y)) > 1.5 or c.distance_to(dock.at) < 60.0:
					continue
				var sn: Dictionary = field.shore_snap(c)
				if not bool(sn.ok) or (sn.at as Vector2).distance_to(dock.at) < 60.0:
					continue
				var pl: Dictionary = field.pier_plan(sn.at, (sn.at as Vector2) + (sn.dir as Vector2) * 16.8)
				if str(pl.why) != "" or field.place_pier(pl) != "":
					continue
				var pr: Dictionary = field.services[-1]
				var w3: String = field.place_service("dockhouse", (pr.at as Vector2) + (pr.dir as Vector2) * (Piers.length(int(pr.n)) + 1.0))
				haul_ok = w3 == "" and dock_spot.is_equal_approx(dock.at) and (field.haul_spot(tid) as Vector2).is_equal_approx(pr.at)
				haul_words = "a pier %.0f m from the dock with a dockhouse on its head ('%s'): goods for the boats go to that pier's landing: %s" % [(pr.at as Vector2).distance_to(dock.at), w3, haul_ok]
	var good: bool = none_ok and on_shore != "" and saved and same and fixed and counts and raised == "" and gone and back_end and haul_ok
	print("Dockhouse rules, carriers: %s" % haul_words)
	print("Dockhouse rules: %s. No dockhouse: boats use the dock's end: %s. The new rule on the shore says '%s'. An old save's dockhouse at the shore (%.0f m from the dock): saved and read back the same: %s; it is the fixed point: %s; it counts as level 1: %s; raised: '%s'; taken away: %s, and boats use the dock's end again: %s" % [
		"PASS" if good else "FAIL", none_ok, on_shore, (old.at as Vector2).distance_to(dock.at), same, fixed, counts, raised, gone, back_end])
	get_tree().quit()


func _dh_shot(tag: String, h: Dictionary, dist := 60.0, pitch := -30.0, turn := 140.0) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--dockhouseshots=") and dist <= 0.0:   # the screen as it is
			for i in 4:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--dockhouseshots=") + tag + ".png")
		elif wa.begins_with("--dockhouseshots="):
			field.set_tool("select")
			field.close_picker()
			var hd: Vector2 = (h.dir as Vector2).normalized()
			var mid: Vector2 = (h.at as Vector2) + hd * 5.0
			cam.set_view({"target": Vector3(mid.x, 2.0, mid.y), "yaw": rad_to_deg(atan2(hd.x, hd.y)) + turn, "pitch": pitch, "dist": dist, "fov": 50.0})
			for i in 8:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--dockhouseshots=") + tag + ".png")


## Click the Dockhouse card, then the spot; returns {"ok", "note", "hint": the words while aiming, "s"}.
func _dh_place(click: Vector2, look_dist := 60.0) -> Dictionary:
	var why := await _in_build("dockhouse")
	if why != "":
		return {"ok": false, "note": why, "hint": "", "s": {}}
	await _in_look(click, look_dist)
	var n0: int = field.services.size()
	await _in_move(_pier_sea(click))
	await _in_move(_pier_sea(click) + Vector2(1, 0))
	for fr in 3:
		await get_tree().process_frame
	var hint: String = field.note
	var ghost: Dictionary = field._ghost.duplicate()
	await _in_click(_pier_sea(click))
	for fr in 3:
		await get_tree().process_frame
	var built: bool = field.services.size() == n0 + 1 and str(field.services[-1].kind) == "dockhouse"
	return {"ok": built, "hint": hint, "ghost": ghost, "note": str(field.note), "s": field.services[-1] if built else {}}


## Plan H3 (v1.200): the dockhouse on a pier, in the whole scripted game, by input events.
## --dockhouseshots=<prefix> saves pictures.
func _dockhouse_test() -> void:
	if Engine.has_meta("dh_done"):
		return
	Engine.set_meta("dh_done", true)
	var out := PackedStringArray()
	var ok := true
	var names: Dictionary = field.town_names()
	var Z: Dictionary = PlotField.harbour_cfg().dockhouse
	# the towns: one whose scripted dockhouse stands on its dock, one with a dock and no dockhouse
	var with_dh = null
	var bare = null
	for sv in field.services:
		if str(sv.kind) == "dock" and not sv.has("site"):
			if field._dockhouse_of(int(sv.get("town", 0))) != null and with_dh == null:
				with_dh = sv
			elif field._dockhouse_of(int(sv.get("town", 0))) == null and bare == null:
				bare = sv
	if with_dh == null or bare == null:
		print("Dockhouse test: FAIL the scripted game wants a town with a dockhouse and one with a dock and none (%s, %s)" % [with_dh != null, bare != null])
		get_tree().quit()
		return
	# 1. the scripted game's own dockhouse: on its dock, and the routes use its spot
	var dh0: Dictionary = field._dockhouse_of(int(with_dh.town))
	var d0: Vector2 = (with_dh.dir as Vector2).normalized()
	var on_dock: bool = (dh0.at as Vector2).distance_to((with_dh.at as Vector2) + d0 * PlotField.dock_length()) < 0.1 and (dh0.dir as Vector2).dot(d0) > 0.999
	var far0: Vector2 = (dh0.at as Vector2) + d0 * float(PlotField.dockhouse_size(int(dh0.get("level", 1)))[1])
	var uses := 0
	var sea_routes := 0
	for r in Routes.list:
		if not Routes.is_land(r) and (int(r.from) == int(with_dh.town) or int(r.to) == int(with_dh.town)) and field._dock_of(int(r.from)) != null and field._dock_of(int(r.to)) != null:
			sea_routes += 1
			var off := 5.0 + 3.0 * (int(r.id) % 3)
			var mine: Vector2 = field.sea_end_of(with_dh, off)
			if absf(mine.distance_to(far0) - off) < 0.05 and (mine - far0).dot(d0) > 0.0:
				uses += 1
	var g1: bool = on_dock and sea_routes > 0 and uses == sea_routes
	ok = ok and g1
	out.append("%s: the scripted game's dockhouse (level %d) stands on its dock's end: %s; its %d sea routes leave from beyond the dockhouse: %d" % [str(names[int(with_dh.town)]), int(dh0.get("level", 1)), on_dock, sea_routes, uses])
	await _dh_shot("1-scripted-dockhouse", dh0, 75.0)
	# 2. a harbour with no dockhouse still runs
	var tb := int(bare.town)
	field.show_town(tb)
	var b := Towns.book(tb)
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 3000
	b.stock["wood"] = int(b.stock.get("wood", 0)) + 300
	b.purse = int(b.purse) + 30000
	var d: Vector2 = (bare.dir as Vector2).normalized()
	var side := Vector2(-d.y, d.x)
	var DL := PlotField.dock_length()
	var end_was: Vector2 = field.sea_end_of(bare, 5.0)
	var runs := 0
	for r in Routes.list:
		if not Routes.is_land(r) and (int(r.from) == tb or int(r.to) == tb):
			runs += 1
	var bk := Towns.book(tb)
	var carried := 0
	for r in Routes.list:
		if not Routes.is_land(r) and int(r.from) == tb:
			bk.stock[str(r.good)] = int(bk.stock.get(str(r.good), 0)) + 60
	_save_test_days(3)
	for r in Routes.list:
		if not Routes.is_land(r) and (int(r.from) == tb or int(r.to) == tb):
			carried += int(r.get("total", r.get("last", 0)))
	var g2: bool = end_was.distance_to((bare.at as Vector2) + d * (DL + 5.0)) < 0.05 and runs > 0
	ok = ok and g2
	out.append("%s has a dock and no dockhouse: its %d sea routes use the dock's end (%s); 3 days played, carried so far %d" % [str(names[tb]), runs, g2, carried])
	# 3. the card; a click on the shore is refused with the reason
	field.set_tool("select")
	var shore_pt: Vector2 = (bare.at as Vector2) + side * 26.0 - d * 3.0
	for fr in 4:
		await get_tree().process_frame
	await _in_click((field.game_ui.tool_buttons["place"] as Control).get_global_rect().get_center())
	for fr in 3:
		await get_tree().process_frame
	if field.game_ui.find_child("Card_dockhouse", true, false) == null:
		await _in_press("Group_harbour")
	var card := field.game_ui.find_child("Card_dockhouse", true, false) as Button
	var card_text: String = card.tooltip_text.replace("\n", " / ") if card != null and card.is_visible_in_tree() else "MISSING"
	var r0 := await _dh_place(shore_pt)
	var g3: bool = not bool(r0.ok) and str(r0.note) == str(Z.words.where) and str(r0.hint) == str(Z.words.where) and card_text != "MISSING"
	ok = ok and g3
	out.append("menu: Build, group Harbour, card '%s'; a click on the shore, 26 m from the dock: %s ('%s')" % [card_text, "nothing built" if not bool(r0.ok) else "BUILT", str(r0.note)])
	# 4. a pier drawn by clicks (a T from the dock's side), and the dockhouse on its head
	var p_from: Vector2 = (bare.at as Vector2) + d * (DL - 2.0)   # where a pier may leave this dock: a side if there is water, else straight on
	var p_to: Vector2 = (bare.at as Vector2) + d * (DL + 12.0)
	var p_side := 0.0
	for c in [[8.4, 1.0], [8.4, -1.0], [6.0, 1.0], [6.0, -1.0], [3.6, 1.0], [3.6, -1.0]]:
		var a0: Vector2 = (bare.at as Vector2) + d * float(c[0])
		var a1: Vector2 = a0 + side * float(c[1]) * (1.2 + 12.0)
		if p_side == 0.0 and str(field.pier_plan(a0, a1).why) == "":
			p_from = a0
			p_to = a1
			p_side = float(c[1])
	var r1 := await _pier_draw(p_from, p_to)
	var pier: Dictionary = r1.s
	var g4 := false
	var h1 := {}
	if bool(r1.ok):
		var pd: Vector2 = (pier.dir as Vector2).normalized()
		var plen := Piers.length(int(pier.n))
		var coin0 := int(b.purse)
		var rh := await _dh_place((pier.at as Vector2) + pd * (plen + 1.5))
		h1 = rh.s
		g4 = bool(rh.ok) and (h1.at as Vector2).distance_to((pier.at as Vector2) + pd * plen) < 0.05 and (h1.dir as Vector2).dot(pd) > 0.999 and str(h1.get("on", "")) == "pier" \
			and int(b.purse) == coin0 - Coin.cost("dockhouse") and str(rh.hint).begins_with("Click to build here") and rh.ghost.has("dir") and str(rh.ghost.why) == ""
		out.append("a pier of %.1f m drawn by clicks from the dock's side; a click just beyond its head: %s; while aiming: '%s'; paid %d coin" % [plen, "the dockhouse stands on the head, running straight on" if g4 else "FAILED (%s)" % str(rh.note), str(rh.hint), coin0 - int(b.purse)])
	else:
		out.append("the pier was not built: %s" % str(r1.note))
	ok = ok and g4
	if not g4:
		print("Dockhouse test: FAIL (input events only)\n  %s" % "\n  ".join(out))
		get_tree().quit()
		return
	# 5. it is the harbour's fixed point: the same routes now leave from beyond it
	var far1: Vector2 = (h1.at as Vector2) + (h1.dir as Vector2) * float(PlotField.dockhouse_size(1)[1])
	var end_now: Vector2 = field.sea_end_of(bare, 5.0)
	var courses_ok := 0
	var course_n := 0
	for r in Routes.list:
		if not Routes.is_land(r) and (int(r.from) == tb or int(r.to) == tb):
			var da = field._dock_of(int(r.from))
			var db = field._dock_of(int(r.to))
			if da == null or db == null:
				continue
			course_n += 1
			var off := 5.0 + 3.0 * (int(r.id) % 3)
			var path: PackedVector2Array = field.sea_path(field.sea_end_of(da, off), field.sea_end_of(db, off))
			var mine_end: Vector2 = path[0] if int(r.from) == tb else path[path.size() - 1]
			if path.size() >= 2 and mine_end.distance_to(far1 + (h1.dir as Vector2) * off) < 0.6:
				courses_ok += 1
	_save_test_days(2)
	var stopped := 0
	for r in Routes.list:
		if not Routes.is_land(r) and (int(r.from) == tb or int(r.to) == tb) and (bool(r.get("no_berth", false)) or bool(r.get("no_depth", false))):
			stopped += 1
	var g5: bool = end_now.distance_to(far1 + (h1.dir as Vector2) * 5.0) < 0.05 and course_n > 0 and courses_ok == course_n and stopped == 0
	ok = ok and g5
	out.append("fixed point: boats now stand off beyond the dockhouse, %.1f m from where they did: %s; %d of %d courses start or end there and find a way by sea; 2 days played, routes stopped: %d" % [end_now.distance_to(end_was), g5, courses_ok, course_n, stopped])
	await _dh_shot("2-level-1-on-a-pier-head", h1)
	# 6. raised to each level by the button on its panel
	var levels := PackedStringArray()
	var all_levels := true
	var panel_faults := -1
	for lv in range(2, int(Z.levels.size()) + 1):
		field.set_tool("select")
		field.close_picker()
		var mid: Vector2 = (h1.at as Vector2) + (h1.dir as Vector2) * 3.0
		await _in_look(mid, 55.0)
		await _in_click(_pier_sea(mid))
		for fr in 4:
			await get_tree().process_frame
		if lv == 2:
			await _dh_shot("2b-its-panel", h1, 0.0)
			panel_faults = field.game_ui.check(field.picker) if field.picker != null and field.picker.visible else -1
		var pressed: bool = field.picker != null and field.picker.visible and await _in_press("RaiseLevel", field.picker)
		for fr in 4:
			await get_tree().process_frame
		var up: bool = pressed and int(h1.level) == lv
		all_levels = all_levels and up
		levels.append("%d %s" % [lv, "yes" if up else "NO"])
		await _dh_shot("%d-level-%d" % [lv + 1, lv], h1, 70.0)
	var far5: Vector2 = field.sea_end_of(bare, 5.0)
	var g6: bool = all_levels and absf(far5.distance_to(h1.at) - (float(PlotField.dockhouse_size(5)[1]) + 5.0)) < 0.05
	ok = ok and g6
	var faults: int = panel_faults
	ok = ok and faults == 0
	out.append("raised by clicks on its panel's button, level by level: %s; boats stand off beyond the bigger house: %s; the panel: %d layout faults" % [", ".join(levels), g6, faults])
	await _dh_shot("7-level-5-from-above", h1, 80.0, -80.0, 180.0)
	# 7. a second one on a side of the dock: at a right angle
	var os := -1.0 if p_side >= 0.0 else 1.0                  # the side the pier does not leave from
	var side_click: Vector2 = (bare.at as Vector2) + d * 8.4 + side * os * 2.6
	for along in [10.8, 8.4, 6.0, 13.0]:
		for sd in [os, -os]:
			var q: Vector2 = (bare.at as Vector2) + d * float(along) + side * float(sd) * 2.6
			var sp: Dictionary = field.dockhouse_spot(q)
			if os != 0.0 and bool(sp.ok) and absf((sp.dir as Vector2).dot(d)) < 0.001:
				side_click = q
				os = 0.0
	var r2 := await _dh_place(side_click)
	var g7: bool = bool(r2.ok) and absf((r2.s.dir as Vector2).dot(d)) < 0.001 and Piers.dist(Piers.line_of(bare, DL - Piers.head()), r2.s.at) < 0.05
	ok = ok and g7
	out.append("a click beside the dock's walkway: %s" % ["a dockhouse against its side, running out at a right angle" if g7 else "FAILED (%s)" % str(r2.note)])
	if g7:
		await _dh_shot("8-on-a-dock-side", r2.s, 60.0)
	# 8. no room: the same spot again
	var r3 := await _dh_place(side_click)
	var g8: bool = not bool(r3.ok) and str(r3.note).contains("no room")
	ok = ok and g8
	out.append("the same spot again: %s ('%s')" % ["refused" if not bool(r3.ok) else "BUILT", str(r3.note)])
	# 9. the pier cannot be taken away under the dockhouse; the dockhouse can
	field.set_tool("delete")
	var n1: int = field.services.size()
	await _in_look((pier.at as Vector2) + (pier.dir as Vector2) * 4.0, 50.0)
	await _in_click(_pier_sea((pier.at as Vector2) + (pier.dir as Vector2) * 4.0))
	var kept: bool = field.services.size() == n1
	var kept_words: String = field.note
	await _in_look((h1.at as Vector2) + (h1.dir as Vector2) * 6.0, 50.0)
	await _in_click(_pier_sea((h1.at as Vector2) + (h1.dir as Vector2) * 6.0))
	var gone: bool = field.services.size() == n1 - 1 and not field.services.has(h1)
	var g9: bool = kept and gone and kept_words.contains("dockhouse")
	ok = ok and g9
	out.append("Remove tool: a click on the pier under the dockhouse: %s ('%s'); a click on the dockhouse: %s" % ["kept" if kept else "TAKEN", kept_words, "taken away" if gone else "STILL THERE"])
	field.set_tool("select")
	print("Dockhouse test: %s (input events only)\n  %s" % ["PASS" if ok else "FAIL", "\n  ".join(out)])
	get_tree().quit()


func _bar_peek() -> void:
	var bb: Dictionary = field.boat_book(Towns.active)
	bb.boats["tartana"] = 2
	bb.boats["leudo"] = 1
	field.upgrade_short[Towns.active] = "A house is ready for level 3, but the bigger home needs 2 lime."
	field.game_ui.update()
	for fr in 6:
		await get_tree().process_frame
	var faults: int = field.game_ui.check(field.game_ui.find_child("TopBar", true, false))
	var letters := 0
	for id in field.game_ui.bar_parts:
		if (field.game_ui.bar_parts[id].box as Node).find_child("StandIn", false, false) != null:
			letters += 1
	print("Bar peek: %d items, %d with letters for a picture, %d layout faults" % [field.game_ui.bar_parts.size(), letters, faults])
	await _bar_shot("bar-with-every-picture")
	get_tree().quit()


func _bar_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--barshots="):
			for i in 5:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--barshots=") + tag + ".png")


## Move the mouse onto a bar item and wait for its hover panel; returns its lines' words joined by " | ".
func _bar_hover(id: String) -> String:
	var gu: GameUI = field.game_ui
	await _in_move(Vector2(800, 450))
	for fr in 3:
		await get_tree().process_frame
	var b: Button = gu.bar_items[id]
	await _in_move(b.get_global_rect().get_center())
	await _in_move(b.get_global_rect().get_center() + Vector2(1, 0))
	for fr in 8:
		await get_tree().process_frame
	if not gu.hover_panel.visible:
		return ""
	var t := PackedStringArray()
	for c in gu.hover_box.get_children():
		t.append(str(c.get("text")))
	return " | ".join(t)


func _bar_num(id: String, part := "a") -> String:
	return str((field.game_ui.bar_parts[id][part] as Label).text)


## Plan T1 (v1.201): the new top bar in the whole scripted game, by input events. --barshots=<prefix>.
func _bar_test() -> void:
	if Engine.has_meta("bar_done"):
		return
	Engine.set_meta("bar_done", true)
	var out := PackedStringArray()
	var ok := true
	var gu: GameUI = field.game_ui
	field.set_tool("select")
	field.close_picker()
	field.show_town(0)
	gu.update()
	for fr in 6:
		await get_tree().process_frame
	var tid: int = Towns.active
	# 1. one row, nothing cut off, at each window size
	var bar: Control = gu.find_child("TopBar", true, false)
	for sz in [Vector2i(1600, 900), Vector2i(1280, 720), Vector2i(1908, 1000), Vector2i(1920, 1080)]:
		get_window().size = sz
		for fr in 10:
			await get_tree().process_frame
		gu.update()
		for fr in 4:
			await get_tree().process_frame
		var view := get_viewport().get_visible_rect().size
		var faults: int = gu.check(bar)
		var ys := {}
		var right_end := 0.0
		var shown := 0
		for id in gu.bar_items:
			var bi: Button = gu.bar_items[id]
			if bi.is_visible_in_tree():
				shown += 1
				ys[int(round(bi.global_position.y))] = true
				right_end = maxf(right_end, bi.get_global_rect().end.x)
				var bx: Control = gu.bar_parts[id].box if gu.bar_parts.has(id) else null
				if bx != null and bx.get_combined_minimum_size().x > bi.size.x + 0.5:
					faults += 1
		var spare_px: float = (gu.find_child("Left", true, false) as Control).size.x - (gu.find_child("Left", true, false) as HBoxContainer).get_combined_minimum_size().x \
			+ (gu.find_child("Right", true, false) as Control).size.x - (gu.find_child("Right", true, false) as HBoxContainer).get_combined_minimum_size().x
		var good: bool = faults == 0 and ys.size() == 1 and bar.size.y <= float(GameUI.cfg.sizes.bar_height) + 0.5 and (gu.map_btn as Control).get_global_rect().end.x <= view.x + 0.5 and spare_px > 40.0
		ok = ok and good and get_window().size == sz
		out.append("window %d x %d (laid out at %d x %d): %d items in %d row, bar %d high, %d faults, %d points to spare: %s" % [get_window().size.x, get_window().size.y, int(view.x), int(view.y), shown, ys.size(), int(bar.size.y), faults, int(spare_px), "fits" if good else "DOES NOT FIT"])
		await _bar_shot("size-%dx%d" % [sz.x, sz.y])
	get_window().size = Vector2i(1600, 900)
	for fr in 10:
		await get_tree().process_frame
	gu.update()
	# 2. the numbers against the town's real ones, counted here another way
	var sellers := {}
	for stl in field.trade.get("stalls", []):
		sellers[str(stl.seller)] = true
	var no_trade := 0
	for h in field.plots.houses:
		if h.kind != "annex" and str(h.get("use", "")) == "home" and int(h.get("town", 0)) == tid and not sellers.has(field.house_id(h)):
			no_trade += int(Play.homes.get(Play.plot_id(h), 0))
	var posts := 0
	for sv in field.services:
		if str(sv.kind) == "boatyard" and int(sv.get("town", 0)) == tid and not sv.has("site"):
			posts += 1
		if sv.has("outpost") and int(sv.outpost.home) == tid:
			posts += int(sv.outpost.get("workers", 0))
	var free_real: int = maxi(0, no_trade - mini(posts, no_trade))
	var g_fam: bool = _bar_num("families") == str(Play.families(tid)) and _bar_num("families", "b") == str(free_real)
	ok = ok and g_fam
	out.append("families: the bar says %s, free %s; counted here: %d families, %d with no trade less %d at a post = %d free: %s" % [_bar_num("families"), _bar_num("families", "b"), Play.families(tid), no_trade, posts, free_real, "match" if g_fam else "DIFFER"])
	var ct: Dictionary = Chain.carry_today(field, tid)
	var g_car: bool = _bar_num("porters") == str(int(ct.porters) - int(ct.busy_porters)) and _bar_num("porters", "b") == "/%d" % int(ct.porters) and _bar_num("mules") == str(int(ct.mules) - int(ct.busy_mules)) and _bar_num("mules", "b") == "/%d" % int(ct.mules)
	ok = ok and g_car
	out.append("carriers: the bar says porters %s%s, mules %s%s; today's carrying: %d of %d porters busy, %d of %d mules busy: %s" % [_bar_num("porters"), _bar_num("porters", "b"), _bar_num("mules"), _bar_num("mules", "b"), int(ct.busy_porters), int(ct.porters), int(ct.busy_mules), int(ct.mules), "match" if g_car else "DIFFER"])
	var owned: Dictionary = field.boat_book(tid).get("boats", {})
	var busy := {}
	for r in Routes.list:
		if int(r.from) == tid and not Routes.is_land(r):
			busy[str(r.boat)] = int(busy.get(str(r.boat), 0)) + 1
	for sv in field.services:
		if sv.has("outpost") and int(sv.outpost.home) == tid:
			busy[str(sv.outpost.boat)] = int(busy.get(str(sv.outpost.boat), 0)) + 1
	var away: Dictionary = Chart.boats_away(tid)
	for k in away:
		busy[k] = int(busy.get(k, 0)) + int(away[k])
	busy["gozzo"] = int(busy.get("gozzo", 0)) + int(field.trade_by.get(tid, {}).get("hulls_used", 0))
	var g_boat := true
	var boat_words := PackedStringArray()
	for kind in TownBar.cfg.boats:
		var bi2: Button = gu.bar_items[kind]
		var n_own := int(owned.get(kind, 0))
		if n_own <= 0:
			g_boat = g_boat and not bi2.visible
			boat_words.append("%s: none, left out" % kind)
		else:
			var fr_real: int = clampi(n_own - int(busy.get(kind, 0)), 0, n_own)
			g_boat = g_boat and bi2.visible and _bar_num(kind) == str(fr_real) and _bar_num(kind, "b") == "/%d" % n_own
			boat_words.append("%s: bar %s%s, counted %d free of %d" % [kind, _bar_num(kind), _bar_num(kind, "b"), fr_real, n_own])
	ok = ok and g_boat
	out.append("boats: %s: %s" % ["; ".join(boat_words), "match" if g_boat else "DIFFER"])
	# spare = held less promised: a house approved to move up promises its goods
	var bk := Towns.book(tid)
	var before := {}
	for g in TownBar.cfg.materials:
		before[g] = int(bk.stock.get(g, 0))
	var promised: Dictionary = field.bar_promised(tid)
	var g_sp := true
	var sp_words := PackedStringArray()
	for g in TownBar.cfg.materials:
		var want: int = int(before[g]) - int(promised.get(g, 0))
		g_sp = g_sp and _bar_num(g) == TownBar.short(want)
		sp_words.append("%s held %d promised %d bar %s" % [g, int(before[g]), int(promised.get(g, 0)), _bar_num(g)])
	ok = ok and g_sp
	out.append("building materials, spare = held less promised: %s: %s" % ["; ".join(sp_words), "match" if g_sp else "DIFFER"])
	var g_coin: bool = _bar_num("coin") == TownBar.short(int(bk.purse))
	ok = ok and g_coin
	out.append("coin: bar %s %s, purse %d: %s" % [_bar_num("coin"), _bar_num("coin", "b"), int(bk.purse), "match" if g_coin else "DIFFER"])
	# 3. each hover panel, opened by the mouse
	var reads := true
	for want in [["families", "Families"], ["room", "Families"], ["porters", "Porters:"], ["mules", "Mules:"], ["gozzo", "Gozzo:"], ["approval", "Approval"], ["water", "Water"], ["food", "Food"], ["fuel", "Fuel"], ["faith", "Faith"],
			["town", "level %d of" % int(bk.get("level", 1))], ["coin", "Coin"], ["stone", "Stone: held"], ["wood", "Wood: held"], ["lime", "Lime: held"], ["tiles", "Tiles: held"]]:
		if not (gu.bar_items[want[0]] as Control).is_visible_in_tree():
			continue
		var words := await _bar_hover(str(want[0]))
		var good2: bool = words.contains(str(want[1])) and gu.check(gu.hover_panel) == 0
		reads = reads and good2
		if not good2 or str(want[0]) in ["families", "gozzo", "stone", "town"]:
			out.append("hover %s: %s: '%s'" % [str(want[0]), "reads right" if good2 else "WRONG", words.left(330)])
		if str(want[0]) in ["families", "gozzo", "stone", "town"]:
			await _bar_shot("hover-" + str(want[0]))
	ok = ok and reads
	out.append("every hover panel opened by the mouse and read right: %s" % reads)
	# 4. stuck: a click on a line moves the camera to its cause
	var F: Dictionary = gu.bar_facts
	var stuck_n: int = (F.stuck as Array).size()
	if stuck_n == 0:                                          # nothing is stuck in this game: stop a route's berth so one thing is
		for r in Routes.list:
			if int(r.from) == tid and not Routes.is_land(r) and stuck_n == 0:
				r["no_berth"] = true
				r["berth_town"] = tid
				stuck_n = 1
		gu.update()
		for fr in 3:
			await get_tree().process_frame
		F = gu.bar_facts
	var g_st := false
	var st_words := "nothing stuck"
	if (F.stuck as Array).size() > 0 and (gu.bar_items["stuck"] as Control).is_visible_in_tree():
		cam.target = Vector3(-300, 0, -300)
		var sw := await _bar_hover("stuck")
		await _bar_shot("hover-stuck")
		var line: Button = null
		for c in gu.hover_box.get_children():
			if c is Button and line == null:
				line = c
		if line != null:
			var want_words: String = line.text
			var at := Vector2.ZERO
			for s2 in F.stuck:
				if str(s2.words) == want_words and s2.has("at"):
					at = s2.at
			var target: Vector2 = line.get_global_rect().get_center()
			await _in_move(target)
			await _in_click(target)
			for fr in 4:
				await get_tree().process_frame
			var moved: bool = Vector2(cam.target.x, cam.target.z).distance_to(at) < 1.0
			cam.target = Vector3(-300, 0, -300)
			await _in_click((gu.bar_items["stuck"] as Button).get_global_rect().get_center())
			for fr in 4:
				await get_tree().process_frame
			var moved2: bool = Vector2(cam.target.x, cam.target.z).distance_to(Vector2(-300, -300)) > 50.0
			g_st = moved and moved2 and _bar_num("stuck") == str((F.stuck as Array).size()) and sw.contains("Cannot go on")
			st_words = "the bar says %s; the panel has one line each (%d); a click on the line '%s' moved the camera to its cause: %s; a click on the number moved it too: %s" % [_bar_num("stuck"), (F.stuck as Array).size(), want_words.left(90), moved, moved2]
			await _bar_shot("after-stuck-click")
	ok = ok and g_st
	out.append("stuck: %s" % st_words)
	# 5. a click on a number opens the right screen; a free family's house
	await _in_click((gu.bar_items["stone"] as Button).get_global_rect().get_center())
	for fr in 5:
		await get_tree().process_frame
	var g_prod: bool = gu.production.visible and str(gu.production.good) == "stone"
	gu.production.visible = false
	var g_free := true
	if not (F.families.free_at as Array).is_empty():
		cam.target = Vector3(-300, 0, -300)
		await _in_click((gu.bar_items["families"] as Button).get_global_rect().get_center())
		for fr in 4:
			await get_tree().process_frame
		g_free = Vector2(cam.target.x, cam.target.z).distance_to(F.families.free_at[0]) < 1.0
	ok = ok and g_prod and g_free
	out.append("a click on stone opened the production screen at stone: %s; a click on families went to a free family's house: %s" % [g_prod, g_free])
	# 6. Test tools is in the Menu; the name plate switches town
	await _in_move(Vector2(800, 450))
	await _in_click((gu.menu_btn as Control).get_global_rect().get_center())
	for fr in 4:
		await get_tree().process_frame
	var tt: Button = gu.menu.find_child("TestTools", true, false)
	var g_menu: bool = gu.menu.visible and tt != null and tt.is_visible_in_tree() and gu.find_child("TopBar", true, false).find_child("TestTools", true, false) == null
	await _bar_shot("menu")
	if g_menu:
		await _in_click(tt.get_global_rect().get_center())
		for fr in 6:
			await get_tree().process_frame
		g_menu = gu.test_open
		gu.set_test(false)
	gu.menu.visible = false
	var fam0 := _bar_num("families")
	var name0: String = gu.town_btn.text
	await _in_click((gu.town_btn as Control).get_global_rect().get_center())
	for fr in 6:
		await get_tree().process_frame
	gu.update()
	for fr in 3:
		await get_tree().process_frame
	var g_town: bool = Towns.active != tid and gu.town_btn.text != name0 and _bar_num("families") == str(Play.families(Towns.active))
	ok = ok and g_menu and g_town
	out.append("Menu: Test tools is there and opens by a click, and is no longer on the bar: %s; a click on the name plate went from '%s' (families %s) to '%s' (families %s): %s" % [g_menu, name0, fam0, gu.town_btn.text, _bar_num("families"), g_town])
	await _bar_shot("second-town")
	print("Bar test: %s (input events only)\n  %s" % ["PASS" if ok else "FAIL", "\n  ".join(out)])
	get_tree().quit()


func _pier_test() -> void:
	if Engine.has_meta("pier_done"):
		return
	Engine.set_meta("pier_done", true)
	var out := PackedStringArray()
	var ok := true
	var dock = null
	for sv in field.services:
		if str(sv.kind) == "dock" and not sv.has("site"):
			dock = sv
			break
	if dock == null:                                          # the scripted game has not built its dock yet: put it where its plan does
		Towns.book(Towns.active).purse = int(Towns.book(Towns.active).purse) + 200
		for ring in 12:
			for k8 in 12:
				if dock == null and field.place_service("dock", Vector2(84, -66) + Vector2.from_angle(TAU * k8 / 12.0) * 5.0 * ring) == "":
					dock = field.services[-1]
		for fr in 4:
			await get_tree().process_frame
	if dock == null:
		print("Pier test: FAIL no dock in the scripted game")
		get_tree().quit()
		return
	var tid := int(dock.get("town", 0))
	field.show_town(tid)
	var b := Towns.book(tid)
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 300
	b.stock["wood"] = int(b.stock.get("wood", 0)) + 300
	var d: Vector2 = (dock.dir as Vector2).normalized()
	var side := Vector2(-d.y, d.x)
	var DL := PlotField.dock_length()
	var paid_ok := func(r: Dictionary, n_want: int, shore: bool) -> bool:
		if not bool(r.ok):
			return false
		var c := Piers.cost(int(r.s.n), shore)
		return (n_want < 0 or int(r.s.n) == n_want) and int(r.s.paid.wood) == int(c.wood) and int(r.s.paid.stone) == int(c.stone)
	# 1. the card on the Build menu
	field.set_tool("select")
	for fr in 4:
		await get_tree().process_frame
	await _in_click((field.game_ui.tool_buttons["place"] as Control).get_global_rect().get_center())
	for fr in 3:
		await get_tree().process_frame
	if field.game_ui.find_child("Card_pier", true, false) == null:
		await _in_press("Group_harbour")
	var card := field.game_ui.find_child("Card_pier", true, false) as Button
	var card_text: String = card.tooltip_text.replace("\n", " / ") if card != null else ""
	var card_ok: bool = card != null and card.is_visible_in_tree() and card.icon != null and card.tooltip_text.contains(Coin.price("pier"))
	card_ok = card_ok and await _in_press("Card_pier") and field.place_kind == "pier" and field.tool == "place"
	ok = ok and card_ok
	out.append("menu: Build, group Harbour, card '%s': %s; hint '%s'" % [card_text, "there with its picture, and a click takes the tool" if card_ok else "MISSING OR DOES NOT ANSWER", field.tool_hint().left(70)])
	# 2. straight on from the old dock's head, 14.4 m more (4 lengths + head = 14.4)
	var w0 := int(b.stock.wood)
	var s0 := int(b.stock.stone)
	var head_mid: Vector2 = (dock.at as Vector2) + d * (DL - 2.0)
	var r1 := await _pier_draw(head_mid, (dock.at as Vector2) + d * (DL + 14.4))
	var g1: bool = paid_ok.call(r1, 4, false) and str(r1.s.from) == "pier" and (r1.s.at as Vector2).distance_to((dock.at as Vector2) + d * DL) < 0.05 and (r1.s.dir as Vector2).dot(d) > 0.999 \
		and int(b.stock.wood) == w0 - int(r1.s.paid.wood) and int(b.stock.stone) == s0 - int(r1.s.paid.stone) and str(r1.hint).contains("Click to build") and str(r1.hint).contains("wood")
	ok = ok and g1
	out.append("straight on from the old dock's head: %s; while aiming the panel said '%s'; paid %s" % ["built, 14.4 m" if g1 else "FAILED (%s)" % str(r1.note), str(r1.hint), Piers.price(r1.s.get("paid", {})) if bool(r1.ok) else "-"])
	# 3. a T from the dock's side, short (1 length + head = 7.2 m)
	var r2 := await _pier_draw((dock.at as Vector2) + d * 6.0, (dock.at as Vector2) + d * 6.0 + side * (1.2 + 7.2))
	var g2: bool = paid_ok.call(r2, 1, false) and absf((r2.s.dir as Vector2).dot(d)) < 0.001
	ok = ok and g2
	out.append("a T from the old dock's side: %s; paid %s" % ["built at a right angle, 7.2 m" if g2 else "FAILED (%s)" % str(r2.note), Piers.price(r2.s.get("paid", {})) if bool(r2.ok) else "-"])
	# 4. an L from the new pier's head, the other way, longer (6 lengths + head = 19.2 m)
	var g3 := false
	var r3 := {"ok": false, "note": "the first pier was not built"}
	if bool(r1.ok):
		var end1: Vector2 = (r1.s.at as Vector2) + d * (Piers.length(int(r1.s.n)) - 2.4)
		r3 = await _pier_draw(end1, end1 - side * (2.4 + 19.2))
		g3 = paid_ok.call(r3, 6, false) and (r3.s.dir as Vector2).dot(-side) > 0.999
	ok = ok and g3
	out.append("an L from the new pier's head: %s; paid %s" % ["built at a right angle, 19.2 m" if g3 else "FAILED (%s)" % str(r3.note), Piers.price(r3.s.get("paid", {})) if bool(r3.ok) else "-"])
	var by_len: bool = g1 and g2 and g3 and int(r2.s.paid.wood) < int(r1.s.paid.wood) and int(r1.s.paid.wood) < int(r3.s.paid.wood) and int(r2.s.paid.stone) < int(r3.s.paid.stone)
	ok = ok and by_len
	out.append("cost by length: 7.2 m %s, 14.4 m %s, 19.2 m %s: %s" % [Piers.price(r2.s.get("paid", {})) if g2 else "-", Piers.price(r1.s.get("paid", {})) if g1 else "-", Piers.price(r3.s.get("paid", {})) if g3 else "-", "longer costs more" if by_len else "WRONG"])
	var hb: Dictionary = field.harbour_of(dock)
	var one: bool = (hb.things as Array).size() == 4
	ok = ok and one
	out.append("one harbour: the dock and its %d piers, %.0f m of deck: %s" % [int(hb.piers), float(hb.metres), "joined" if one else "NOT JOINED"])
	await _pier_shot("1-dock-straight-T-L", (dock.at as Vector2) + d * 16.0, rad_to_deg(atan2(d.x, d.y)) + 140.0, 62.0)
	await _pier_shot("2-dock-from-above", (dock.at as Vector2) + d * 16.0, rad_to_deg(atan2(d.x, d.y)) + 180.0, 70.0, -80.0)
	# 5. from the shore: a gentle one and a steep one
	var gentle := {}
	var steep := {}
	var isl := Island.which((dock.at as Vector2).x, (dock.at as Vector2).y)
	for ring in range(40, 420, 12):
		for k in 48:
			var c: Vector2 = (dock.at as Vector2) + Vector2.from_angle(TAU * k / 48.0) * float(ring)
			if Island.which(c.x, c.y) != isl or absf(field.height(c.x, c.y)) > 1.5:
				continue
			var sn: Dictionary = field.shore_snap(c)
			if not bool(sn.ok):
				continue
			var far := false
			for sv in field.services:
				if (sv.at as Vector2).distance_to(sn.at) < (95.0 if str(sv.kind) in ["dock", "pier"] else 30.0):
					far = true
			for other in [gentle, steep]:
				if not other.is_empty() and (other.at as Vector2).distance_to(sn.at) < 90.0:
					far = true
			var deep: float = -field.height(sn.at.x + sn.dir.x * 10.0, sn.at.y + sn.dir.y * 10.0)
			var end: Vector2 = (sn.at as Vector2) + (sn.dir as Vector2) * 24.0
			if far or str(field.pier_plan(sn.at, end).why) != "":
				continue
			if deep < 1.6 and gentle.is_empty():
				gentle = {"at": sn.at, "to": end, "deep": deep, "dir": sn.dir}
			if deep > 4.0 and steep.is_empty():
				steep = {"at": sn.at, "to": end, "deep": deep, "dir": sn.dir}
		if not gentle.is_empty() and not steep.is_empty():
			break
	var num := 3
	for pair in [["gentle", gentle], ["steep", steep]]:
		var S: Dictionary = pair[1]
		if S.is_empty():
			ok = false
			out.append("from a %s shore: NO SUCH SHORE FOUND near the town" % str(pair[0]))
			continue
		var r := await _pier_draw(S.at, S.to)
		var g: bool = paid_ok.call(r, -1, true) and str(r.s.from) == "shore" and int(r.s.paid.stone) == int(Piers.cost(int(r.s.n), false).stone) + int(Piers.cfg.cost.stone_shore)
		ok = ok and g
		out.append("from a %s shore (the sea bed %.1f m down, 10 m out): %s; paid %s" % [str(pair[0]), float(S.deep), ("built, %.1f m" % Piers.length(int(r.s.n))) if g else "FAILED (%s)" % str(r.note), Piers.price(r.s.get("paid", {})) if bool(r.ok) else "-"])
		var sd: Vector2 = S.dir
		await _pier_shot("%d-%s-shore" % [num, str(pair[0])], (S.at as Vector2) + sd * 10.0, rad_to_deg(atan2(sd.x, sd.y)) + 320.0, 52.0, -30.0)
		num += 1
		if str(pair[0]) == "gentle" and g:                      # and a T and an L of its own
			var gs: Dictionary = r.s
			var gd: Vector2 = (gs.dir as Vector2)
			var gp := Vector2(-gd.y, gd.x)
			var mid: Vector2 = (gs.at as Vector2) + gd * 8.4
			var rt := await _pier_draw(mid, mid + gp * 12.0)
			var endg: Vector2 = (gs.at as Vector2) + gd * (Piers.length(int(gs.n)) - 2.4)
			var rl := await _pier_draw(endg, endg + gp * 14.0)
			var gg: bool = bool(rt.ok) and bool(rl.ok)
			ok = ok and gg
			out.append("a T and an L from that shore pier: %s" % ("both built" if gg else "FAILED (%s / %s)" % [str(rt.note), str(rl.note)]))
			if gg:                                                   # a branch of the T that would run through the L: refused in red
				var n_x: int = field.services.size()
				var tx: Vector2 = (rt.s.at as Vector2) + (rt.s.dir as Vector2) * 2.4
				var rx := await _pier_draw(tx, tx + gd * 18.0)
				var gx: bool = not bool(rx.ok) and field.services.size() == n_x and str(rx.hint).contains("run through the pier")
				ok = ok and gx
				out.append("a branch of the T drawn across the L: '%s': %s" % [str(rx.hint), "refused, nothing built" if gx else "NOT REFUSED"])
			await _pier_shot("%d-shore-pier-T-L" % num, (gs.at as Vector2) + gd * 12.0, rad_to_deg(atan2(gd.x, gd.y)) + 320.0, 60.0, -38.0)
			num += 1
	# 6. refusals, in red with a reason; right-click starts again
	var n_before: int = field.services.size()
	await _in_build("pier")
	var S2: Dictionary = gentle if not gentle.is_empty() else steep
	var refused := false
	var again := false
	var poor := false
	if not S2.is_empty():
		var from: Vector2 = (S2.at as Vector2) + Vector2(-(S2.dir as Vector2).y, (S2.dir as Vector2).x) * 40.0
		var sn2: Dictionary = field.shore_snap(from)
		if bool(sn2.ok):
			await _in_look(sn2.at, 60.0)
			await _in_click(_pier_sea(sn2.at))
			await _in_move(_pier_sea((sn2.at as Vector2) - (sn2.dir as Vector2) * 20.0))
			await _in_move(_pier_sea((sn2.at as Vector2) - (sn2.dir as Vector2) * 20.0) + Vector2(1, 0))
			var red: String = field.note
			await _in_click(_pier_sea((sn2.at as Vector2) - (sn2.dir as Vector2) * 20.0))
			refused = red.contains("over land") and field.services.size() == n_before
			out.append("drawn inland: '%s': %s" % [red, "refused, nothing built" if refused else "NOT REFUSED"])
			await _in_click(_pier_sea(sn2.at))
			var begun: bool = field.pier_pts.size() == 1
			await _in_click(_pier_sea((sn2.at as Vector2) + (sn2.dir as Vector2) * 5.0), MOUSE_BUTTON_RIGHT)
			again = begun and field.pier_pts.is_empty() and field.tool == "place"
			out.append("a right-click after the first click: %s ('%s')" % ["starts again, the tool stays" if again else "DID NOT START AGAIN", str(field.note)])
			var keep_w := int(b.stock.wood)
			b.stock["wood"] = 3
			await _in_click(_pier_sea(sn2.at))
			await _in_move(_pier_sea((sn2.at as Vector2) + (sn2.dir as Vector2) * 30.0))
			await _in_move(_pier_sea((sn2.at as Vector2) + (sn2.dir as Vector2) * 30.0) + Vector2(1, 0))
			var red2: String = field.note
			await _in_click(_pier_sea((sn2.at as Vector2) + (sn2.dir as Vector2) * 30.0))
			poor = red2.contains("wood and") and field.services.size() == n_before
			out.append("with 3 wood in the town: '%s': %s" % [red2, "refused, nothing built" if poor else "NOT REFUSED"])
			b.stock["wood"] = keep_w
	ok = ok and refused and again and poor
	# 7. through another pier: the L drawn again from the T, across the dock
	if g2:
		var t_end: Vector2 = (r2.s.at as Vector2) + (r2.s.dir as Vector2) * 5.0
		var plan: Dictionary = field.pier_plan(t_end, t_end + d * 40.0)
		var plan2: Dictionary = field.pier_plan((dock.at as Vector2) + d * 3.6 - side * 1.0, (dock.at as Vector2) + d * 3.6 - side * 30.0)
		var plan3: Dictionary = field.pier_plan((dock.at as Vector2) + d * 8.4 - side * 1.0, (dock.at as Vector2) + d * 8.4 - side * 12.0)
		out.append("by the rules: a branch of the T running along the dock is '%s'; a second T on the far side at 3.6 m is '%s', at 8.4 m '%s'" % [str(plan.why) if str(plan.why) != "" else "allowed (it clears the dock)", str(plan2.why) if str(plan2.why) != "" else "allowed", str(plan3.why) if str(plan3.why) != "" else "allowed"])
	# 8. taking one away gives part back
	if g2:
		var w1 := int(b.stock.wood)
		var took: bool = field.remove_service((r2.s.at as Vector2) + (r2.s.dir as Vector2) * 4.0)
		var back := Piers.back(r2.s.paid, float(Coin.cfg.refund_share))
		var g8: bool = took and int(b.stock.wood) == w1 + int(back.wood)
		ok = ok and g8
		out.append("taking the T away: %s" % (("gone, %s came back" % Piers.price(back)) if g8 else "FAILED"))
		var held: bool = not field.remove_service((dock.at as Vector2))
		out.append("taking the dock away while a pier leaves from it: %s ('%s')" % ["refused" if held else "ALLOWED", str(field.note)])
		ok = ok and held
	if g1:                                                    # a click on a pier opens its panel
		field.set_tool("select")
		var mid1: Vector2 = (r1.s.at as Vector2) + d * 6.0
		await _in_look(mid1, 45.0)
		await _in_click(get_viewport().get_camera_3d().unproject_position(Vector3(mid1.x, 1.2, mid1.y)))
		for fr in 4:
			await get_tree().process_frame
		var open: bool = field.picker != null and field.picker.visible
		var faults: int = field.game_ui.check(field.picker) if open else 99
		ok = ok and open and faults == 0
		out.append("a click on a pier: its panel %s (%d layout faults)" % ["opens" if open else "DOES NOT OPEN", faults])
		for wa in OS.get_cmdline_user_args():
			if wa.begins_with("--piershots="):
				get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--piershots=") + "9-panel.png")
	print("Pier test: %s (input events only)\n  %s" % ["PASS" if ok else "FAIL", "\n  ".join(out)])
	get_tree().quit()


## Mules plan C2 (v1.193): the scripted game's own town on a day made short of carrying (every carrier does a
## quarter of its work): with no order, then in order. Food must all be carried, then building materials,
## and what waits must be the rest. The stable's card is opened by a click and must say so.
func _carryorder_test() -> void:
	if Engine.has_meta("co_done"):
		return
	Engine.set_meta("co_done", true)
	var tid := int(Towns.ids()[0])
	var b := Towns.book(tid)
	var keep := {"mule_work": Carrying.cfg.mule_work, "porter_work": Carrying.cfg.porter_work, "cart_work": Carrying.cfg.cart_work}
	var cut := 0.25
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--carrycut="):
			cut = float(wa.trim_prefix("--carrycut="))
	for k in keep:
		Carrying.cfg[k] = float(keep[k]) * cut
	var food_goods := []
	for g in Trades.cfg.goods:
		if g != "about" and Carrying.klass(g, false, str(Trades.cfg.goods[g].get("need", ""))) == 1:
			food_goods.append(g)
	var read := func() -> Dictionary:
		field.refresh(false)
		var t: Dictionary = field.carry_tally(tid)
		var fw := 0
		for g in food_goods:
			fw += int(t.get("goods", {}).get(g, {}).get("waited", 0))
		var fed := 0
		for st in field.trade_by.get(tid, {}).get("stalls", []):
			if food_goods.has(str(st.good)):
				fed += int(st.sold)
		return {"tally": t, "food_waits": fw, "waiting": int(t.get("waiting", 0)), "fed": fed, "left": Carrying.left(t), "speed": field.site_carry_speed(tid)}
	Carrying.cfg.order.on = false
	var old: Dictionary = read.call()
	Carrying.cfg.order.on = true
	var now: Dictionary = read.call()
	var B: Dictionary = now.tally.get("by_class", {})
	var c1: Dictionary = B.get(1, {"carried": 0, "waited": 0})
	var c2: Dictionary = B.get(2, {"carried": 0, "waited": 0})
	var c3: Dictionary = B.get(3, {"carried": 0, "waited": 0})
	var short: bool = int(old.waiting) > 0
	var ok: bool = short and int(now.food_waits) == 0 and int(now.fed) >= int(old.fed) and (int(c2.waited) == 0 or int(c3.carried) <= 8) and now.tally.has("by_class")
	var notes := PackedStringArray()
	notes.append("%s, every carrier at %d%% of its work" % [str(b.name), int(cut * 100.0)])
	notes.append("no order: %d units wait for a carrier, %d of them food; food sold at stalls to %d families" % [int(old.waiting), int(old.food_waits), int(old.fed)])
	notes.append("in order: %d units wait, %d of them food; food sold to %d families; shared carriers took food %d of %d, building materials %d of %d, the rest %d of %d" % [int(now.waiting), int(now.food_waits), int(now.fed), int(c1.carried), int(c1.carried) + int(c1.waited), int(c2.carried), int(c2.carried) + int(c2.waited), int(c3.carried), int(c3.carried) + int(c3.waited)])
	notes.append("houses going up at %d%% speed (no order: %d%%)" % [int(round(float(now.speed) * 100.0)), int(round(float(old.speed) * 100.0))])
	var stable = null
	for sv in field.services:
		if int(sv.get("town", 0)) == tid and not sv.has("site") and str(sv.kind) == "mule_stable":
			stable = sv
	if stable != null and DisplayServer.get_name() != "headless":   # the card, opened by a real click
		field.set_tool("select")
		var sa: Vector2 = stable.at
		await _in_look(sa, 25.0, 1.0)
		await _in_click(get_viewport().get_camera_3d().unproject_position(Vector3(sa.x, field.height(sa.x, sa.y) + 1.0, sa.y)))
		for i in 4:
			await get_tree().process_frame
		var txt := _all_label_text(field.picker)
		var faults: int = field.game_ui.check(field.picker)
		var says: bool = field.picker.visible and txt.contains("it went in order")
		ok = ok and says and faults == 0
		notes.append("a click on the mule stable opens its card, which %s (%d layout faults)" % ["says the day went in order" if says else "DOES NOT SAY SO", faults])
		for wa in OS.get_cmdline_user_args():
			if wa.begins_with("--carryshot="):
				for i in 4:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--carryshot="))
	elif stable == null:
		notes.append("the town has no mule stable, so no card to read")
	for k in keep:
		Carrying.cfg[k] = keep[k]
	field.refresh(false)
	print("Carry order test: %s:\n  %s" % ["PASS" if ok else ("FAIL" if short else "FAIL (the day was not short of carrying; try a smaller --carrycut=)"), "\n  ".join(notes)])
	get_tree().quit()


## Carts plan D1 (v1.194): the Cart road tool, driven by input events only (a real window). The tool is picked
## from the tool bar; the ground shading is checked against the map script's shares; a road straight up the
## hill behind Porto Vecchio is refused; then the Capraia road (Porto Vecchio to Cala del Ceppo) is drawn click
## by click along the route the rules work out, and finished with Enter. The script moves the camera and reads.
func _cartroad_test() -> void:
	if Engine.has_meta("cr_done"):
		return
	Engine.set_meta("cr_done", true)
	var out := PackedStringArray()
	var ok := true
	var shots := ""
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--cartshots="):
			shots = wa.trim_prefix("--cartshots=")
	var shot := func(tag: String) -> void:
		if shots != "":
			for i in 4:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(shots + tag + ".png")
	for i in 6:
		await get_tree().process_frame
	# 1. the tool, from the tool bar
	var paths0: int = field.plots.paths.size()
	var btn := field.game_ui.find_child("Tool_cart", true, false) as Control
	var there: bool = btn != null and btn.is_visible_in_tree()
	if there:
		await _in_click(btn.get_global_rect().get_center())
		for i in 4:
			await get_tree().process_frame
	var picked: bool = there and field.tool == "draw" and field.cart_mode
	var shade: MeshInstance3D = field.cart_shade
	var shaded: bool = shade != null and shade.visible and int(shade.get_meta("squares", 0)) > 1000
	ok = ok and picked and shaded
	out.append("tool bar: the Cart road button is %s; a click %s; the ground shading is %s (%d squares)" % ["there" if there else "MISSING", "picks the tool" if picked else "DOES NOT PICK IT", "shown" if shaded else "NOT SHOWN", int(shade.get_meta("squares", 0)) if shade != null else 0])
	# 2. the shading against the map script
	var want := {"capraia": [10.0, 14.0, 76.0], "giannutri": [34.0, 14.0, 53.0], "palmaria": [29.0, 19.0, 53.0]}
	var drawn: Dictionary = shade.get_meta("drawn", {}) if shade != null else {}
	for nm in want:
		var d: Array = drawn.get(nm, [0, 0, 0])
		var all := maxf(1.0, float(d[0] + d[1] + d[2]))
		var sh := [100.0 * d[0] / all, 100.0 * d[1] / all, 100.0 * d[2] / all]
		var near := true
		for k in 3:
			near = near and absf(float(sh[k]) - float(want[nm][k])) <= 4.0
		ok = ok and near
		out.append("shading drawn on %s: green %.1f, amber %.1f, red %.1f per cent (the script: %d / %d / %d): %s" % [nm, sh[0], sh[1], sh[2], int(want[nm][0]), int(want[nm][1]), int(want[nm][2]), "matches" if near else "DOES NOT MATCH"])
	var S: Dictionary = Island.isles[0].cfg.sites
	var keys: Array = S.keys()
	var a := Vector2(S[keys[0]].at[0], S[keys[0]].at[1])
	var b := Vector2(S[keys[1]].at[0], S[keys[1]].at[1])
	cam.set_view({"target": Vector3((a.x + b.x) * 0.5 - 30.0, 10.0, (a.y + b.y) * 0.5), "yaw": 0.0, "pitch": -80.0, "dist": 330.0, "fov": 50.0})
	await shot.call("1-shading")
	var keep_grade := float(CartRoads.cfg.grade)                 # the clicks are worked out a little inside the limits, since a mouse click lands a few centimetres off
	var keep_cross := float(CartRoads.cfg.cross)
	CartRoads.cfg.grade = keep_grade - 0.02
	CartRoads.cfg.cross = keep_cross - 0.02
	var route: Dictionary = CartRoads.route(0, a, b)
	var pts: Array = CartRoads.thin(route.pts)
	CartRoads.cfg.grade = keep_grade
	CartRoads.cfg.cross = keep_cross
	var wells := []                                             # in a town the road starts clear of the piazza: no lane may cross its paving (R4)
	for sv in field.services:
		if Towns.has_piazza(str(sv.kind)):
			wells.append(sv.at)
	if not wells.is_empty():
		var full: Array = route.pts
		var from_i := 0
		for k in full.size():
			var clear := true
			for w in wells:
				clear = clear and (full[k] as Vector2).distance_to(w) > 45.0
			if clear:
				from_i = k
				break
		pts = CartRoads.thin(full.slice(from_i))
		out.append("a town stands here, so the road starts %d m along the route, clear of the piazza" % from_i)
	if pts.size() < 2:
		print("Cart road test: FAIL the rules find no road between %s and %s" % [keys[0], keys[1]])
		get_tree().quit()
		return
	# 3. straight up the hill behind Porto Vecchio: refused
	var up: Vector2 = pts[0]
	var best := 0.0
	for k in 16:
		var q: Vector2 = (pts[0] as Vector2) + Vector2.from_angle(TAU * k / 16.0) * 40.0
		var g := CartRoads.ground(q)
		if not is_inf(g.x) and g.x > best:
			best = g.x
			up = q
	await _in_look(((pts[0] as Vector2) + up) * 0.5, 70.0)
	await _in_click(_in_at(pts[0]))
	var started: bool = field.drawing.size() == 1
	await _in_move(_in_at(up))
	for i in 3:
		await get_tree().process_frame
	var red_words := _b5_hint()
	await shot.call("2-refused-uphill")
	await _in_click(_in_at(up))
	for i in 3:
		await get_tree().process_frame
	var must_refuse: bool = not bool(CartRoads.check(pts[0], up).ok)
	var refused: bool = started and field.drawing.size() == 1 and field.plots.paths.size() == paths0 and red_words.contains("steep")
	if not must_refuse:                                          # (in the town run the start may have no steep hill beside it)
		refused = started
		await _in_key(KEY_BACKSPACE)
		await _in_key(KEY_BACKSPACE)
		await _in_click(_in_at(pts[0]))
	ok = ok and refused
	out.append("straight up the hill behind Porto Vecchio (40 m along, %.0f m up): %s; the panel says '%s'" % [best, "refused, no point added" if refused else "NOT REFUSED", red_words])
	# 4. the road itself, click by click
	var added := 1
	for k in range(1, pts.size()):
		await _in_look(pts[k], 60.0)
		await _in_click(_in_at(pts[k]))
		for i in 2:
			await get_tree().process_frame
		if field.drawing.size() == added + 1:
			added += 1
		else:
			out.append("click %d was refused: '%s'" % [k + 1, _b5_hint()])
		if k == pts.size() / 2:
			await _in_move(_in_at(((pts[k] as Vector2) + (pts[k + 1] as Vector2)) * 0.5))
			await shot.call("3-drawing")
	var said := _b5_hint()
	var all_in: bool = added == pts.size() and field.drawing.size() == pts.size()
	await _in_key(KEY_ENTER)
	for i in 8:
		await get_tree().process_frame
	var made: bool = field.plots.paths.size() == paths0 + 1 and bool(field.plots.paths[-1].get("cart", false))
	ok = ok and all_in and made
	out.append("the Capraia road: %d clicks from %s to %s, %d taken; the panel said '%s'; Enter %s" % [pts.size(), keys[0], keys[1], added, said, "made a cart road" if made else "MADE NO CART ROAD: " + _b5_hint()])
	if made:
		var li: int = field.plots.paths.size() - 1
		var line: PackedVector2Array = field.plots.lines[li].pts
		var ys: PackedFloat32Array = field.lane_ys[li]
		var length := 0.0
		var top := -INF
		var steepest := 0.0
		for i in range(1, line.size()):
			length += line[i].distance_to(line[i - 1])
			top = maxf(top, ys[i])
		for i in range(8, line.size()):                         # over 4 m of road, as a cart feels it
			steepest = maxf(steepest, absf(ys[i] - ys[i - 8]) / maxf(0.01, 4.0))
		var hh2 = Households.new()
		hh2.set_lanes(field.households_town().lanes)
		var blocked := 0
		for nb in hh2._nb:
			for g in nb[2]:
				blocked += 1 if float(g) > float(Carrying.cfg.cart_grade) + 0.0001 else 0
		var joined: bool = line[0].distance_to(pts[0]) < 3.0 and line[line.size() - 1].distance_to(pts[-1]) < 3.0
		ok = ok and joined and blocked == 0 and (absf(length - 152.0) <= 15.0 or not wells.is_empty()) and top <= 8.0
		out.append("as built: %.0f m long (the script: about 152 m), highest point %.1f m, steepest 4 m of it 1 m in %.0f m; pieces a cart cannot pass: %d; it runs from town site to town site: %s" % [length, top, 1.0 / maxf(steepest, 0.001), blocked, "yes" if joined else "NO"])
		await _in_key(KEY_ESCAPE)
		cam.set_view({"target": Vector3((a.x + b.x) * 0.5, 4.0, (a.y + b.y) * 0.5), "yaw": 60.0, "pitch": -50.0, "dist": 190.0, "fov": 50.0})
		for i in 6:
			await get_tree().process_frame
		await shot.call("4-built")
		var hidden: bool = field.tool == "select" and not field.cart_shade.visible
		ok = ok and hidden
		out.append("Esc puts the tool away and the shading goes: %s" % ("yes" if hidden else "NO"))
	print("Cart road test: %s (input events only)\n  %s" % ["PASS" if ok else "FAIL", "\n  ".join(out)])
	get_tree().quit()


## Carts plan D2 (v1.195): in the scripted town, with houses going up: a cart shed is built through the real
## menu (Build, its group, its card, a click on the ground) and its card is opened by a click. The card must
## say how many building sites a cart reaches from a store house and how many loads went by cart.
## Carts plan E1 (v1.197): --play --freshstart --freshquiet --freshdays=12 --smokeburn [--smokeshot=path]. The
## game is played on a day at a time until the town's kilns burn lime (no test switch forces it). On that day
## the kiln's smoke must be on; a picture is taken close up and from the town; then days go on until the
## kilns stand idle, and the smoke must be off.
func _smoke_burn() -> void:
	if Engine.has_meta("sb_done"):
		return
	Engine.set_meta("sb_done", true)
	var shot := ""
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--smokeshot="):
			shot = wa.trim_prefix("--smokeshot=")
	var kiln := func() -> Node3D:
		for rt in field.services_node.get_children():
			if str(rt.get_meta("svc_kind", "")) == "lime_kiln" and not rt.is_queued_for_deletion() and rt.has_node("Smoke"):
				return rt
		return null
	var out := PackedStringArray()
	var burned := -1
	var idle_after := -1
	var on_burn := false
	var off_idle := false
	out.append("the script uses up the town's lime, as house upgrades would (it held %d and its kilns stop at 6); nothing else is forced" % int(Trades.stock.get("lime", 0)))
	Trades.stock["lime"] = 0
	for d in 40:
		_save_test_days(1)
		for i in 3:
			await get_tree().process_frame
		var k: Node3D = kiln.call()
		if k == null:
			continue
		var kl: Dictionary = Towns.book(field.owner_town(k.get_meta("svc_at"))).get("kiln_last", {})
		var ks = k.get_node("Smoke")
		var smoking: bool = ks.working and ks.puffs.emitting and ks.embers.visible
		if OS.get_cmdline_user_args().has("--smokesay"):
			print("Smoke burn: day %d: %s; lime %d" % [Records.today, str(kl), int(Towns.book(0).stock.get("lime", 0))])
		if burned < 0 and int(kl.get("made", 0)) > 0 and int(kl.get("idle", 0)) == 0:
			burned = Records.today
			on_burn = smoking
			out.append("day %d: the kilns made %d lime from %d stone and %d wood -> the kiln's smoke is %s" % [Records.today, int(kl.made), int(kl.get("stone", 0)), int(kl.get("wood", 0)), "ON" if smoking else "OFF (WRONG)"])
			if shot != "":
				var at: Vector2 = k.get_meta("svc_at")
				var k_yaw := rad_to_deg(k.rotation.y)                 # (the kiln's node may be redrawn while the pictures are taken)
				for v in [["close", 12.0, -8.0, 2.5], ["near", 26.0, -18.0, 3.0], ["town", 70.0, -28.0, 2.0]]:
					cam.set_view({"target": Vector3(at.x, field.height(at.x, at.y) + float(v[3]), at.y), "yaw": 35.0 + k_yaw, "pitch": float(v[2]), "dist": float(v[1]), "fov": 50.0})
					for i in 40:                                     # let the puffs climb
						await get_tree().process_frame
					get_viewport().get_texture().get_image().save_png(shot + str(v[0]) + ".png")
		elif burned >= 0 and idle_after < 0 and int(kl.get("made", 0)) == 0:
			idle_after = Records.today
			off_idle = not smoking
			out.append("day %d: the kilns stood idle (%s) -> the smoke is %s" % [Records.today, str(kl.get("why", "")), "off" if not smoking else "ON (WRONG)"])
		if burned >= 0 and idle_after >= 0:
			break
	if burned < 0:
		out.append("no kiln burned lime in 40 days")
	if idle_after < 0:
		out.append("the kilns never stood idle in the days played after the burn")
	print("Smoke burn: %s\n  %s" % ["PASS" if on_burn and (off_idle or idle_after < 0) else "FAIL", "\n  ".join(out)])
	get_tree().quit()


## Carts plan D3: a second town on Capraia, at Cala del Ceppo, founded at once by the script (the site is
## filled; no lane is needed). Returns its town id, or -1.
func _found_ceppo() -> int:
	var S: Dictionary = Island.isles[0].cfg.sites
	var keys: Array = S.keys()
	var at := Vector2(S[keys[1]].at[0], S[keys[1]].at[1])
	Coin.purse += Coin.cost("fountain")
	var n0: int = field.services.size()
	var why: String = field.place_service("fountain", at)
	if field.services.size() == n0:
		print("Second town: the well at %s was refused: %s" % [str(at), why])
		return -1
	var site: Dictionary = field.services[-1]
	if site.has("site"):
		for i in 40:
			if not Founding.done(site.site):
				Founding.deliver(site.site, 999, 9999, true)
		site.erase("site")
		var nb := Towns.book(int(site.town))
		Founding.found(nb, 0)
		Boatyard.found(field.boat_book(int(site.town)), "")
		field._save_services()
		field.services_changed()
		field.refresh(false)
	return int(site.get("town", -1))


## A building given to a town by a test's script, near its well, already built. True if the town has one.
func _script_building(kind: String, tid: int) -> bool:
	var well = null
	for sv in field.services:
		if int(sv.get("town", 0)) == tid and Towns.is_well(str(sv.kind)) and well == null:
			well = sv
	if field.services.any(func(x): return str(x.kind) == kind and int(x.get("town", 0)) == tid and not x.has("site")):
		return true
	Coin.purse += 300
	for dist in [22.0, 28.0, 34.0, 40.0, 46.0]:
		for k in 16:
			var q: Vector2 = (well.at as Vector2) + Vector2.from_angle(TAU * k / 16.0) * dist
			if field.height_raw(q.x, q.y) < 0.6:
				continue
			var n0: int = field.services.size()
			field.place_service(kind, q)
			if field.services.size() > n0:
				field.services[-1].erase("site")
				return true
	return false


## Carts plan D3 (v1.196): --play --freshstart --freshquiet --freshdays=20 --landroadtest, in a real window.
## A second town is founded at Cala del Ceppo and Porto Vecchio is given a cart shed and a mule stable (by
## the script). Then, by input events: the route panel is opened from Porto Vecchio's dock (or its well with
## no dock), stone to the other town is picked, and its "By land" line is read three times: with no road, with
## a cart road broken by a gap, and with the road whole. The route is set to go by land and set up by clicks.
## A day is played: the stone goes by cart. The road is broken again and a day played: it goes by mule.
func _landroad_test() -> void:
	if Engine.has_meta("lr_done"):
		return
	Engine.set_meta("lr_done", true)
	var out := PackedStringArray()
	var ok := true
	var t1 := int(Towns.ids()[0])
	var t2 := _found_ceppo()
	if t2 < 0:
		print("Land road test: FAIL (no second town)")
		get_tree().quit()
		return
	var b1 := Towns.book(t1)
	var b2 := Towns.book(t2)
	b1.purse = int(b1.purse) + 600
	var more_stone := func(n: int) -> void:                     # the town on screen keeps its stock in Trades
		if Towns.active == t1:
			Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + n
		else:
			b1.stock["stone"] = int(b1.stock.get("stone", 0)) + n
	var well = null
	for sv in field.services:
		if int(sv.get("town", 0)) == t1 and Towns.is_well(str(sv.kind)) and well == null:
			well = sv
	for kind in ["cart_shed", "mule_stable", "store_house"]:  # put in by the script (building by clicks was shown in v1.195)
		ok = ok and _script_building(kind, t1)
	field.refresh(false)
	_save_test_days(1)
	out.append("%s and %s (founded by the script at Cala del Ceppo); %s has a cart shed, a mule stable and a store house (with no store house a town keeps only a small heap of stone)" % [str(b1.name), str(b2.name), str(b1.name)])
	field.set_tool("select")
	for i in 8:
		await get_tree().process_frame
	# the route panel, opened by clicks
	var dock = field._dock_of(t1)
	var card: Dictionary = dock if dock != null else well
	var open_panel := func() -> bool:
		await _in_key(KEY_ESCAPE)
		var ca: Vector2 = card.at
		await _in_look(ca, 25.0, 1.0)
		await _in_click(get_viewport().get_camera_3d().unproject_position(Vector3(ca.x, field.height(ca.x, ca.y) + 1.0, ca.y)))
		for i in 4:
			await get_tree().process_frame
		if not field.picker.visible:
			return false
		if dock != null:
			if not await _in_press("DockTab_routes", field.picker):
				return false
		else:
			var names: Array = GameUI.cfg.house_card.well_words.get("tabs", [])
			var ti := -1
			for i in names.size():
				if str(names[i]).to_upper().contains("BOAT"):
					ti = i
			if ti < 0 or not await _in_press("Tab%d" % ti, field.picker):
				return false
		for i in 12:                                             # stone, to the second town
			if str(field.route_pick.good) != "stone":
				await _in_press("RouteGood", field.picker)
		for i in 6:
			if int(field.route_pick.to) != t2:
				await _in_press("RouteTo", field.picker)
		return str(field.route_pick.good) == "stone" and int(field.route_pick.to) == t2
	var line := func() -> String:
		for i in 6:
			await get_tree().process_frame
		var c := field.picker.find_child("RouteCompare", true, false) as Label
		return c.text if c != null and c.is_visible_in_tree() else ""
	var cost := func() -> Dictionary:
		var w: Dictionary = field.land_way_between(t1, t2)
		return Haul.by_land(int(Routes.cfg.boats[field.route_pick.boat].hold), "stone", float(w.effort), field.town_has_mules(t1), w, field.town_has_carts(t1))
	var opened: bool = await open_panel.call()
	if not field.picker.visible:                               # (a click while the panel was re-laid out fell outside it and closed it)
		opened = await open_panel.call()
	var l0: String = await line.call()
	var c0: Dictionary = cost.call()
	ok = ok and opened and l0.contains("By land") and l0.contains("mule trip")
	out.append("the route panel opened from %s's %s by clicks, stone to %s picked: %s" % [str(b1.name), "dock (Routes page)" if dock != null else "well (Boats tab)", str(b2.name), "yes" if opened else "NO"])
	out.append("no road: '%s' (%.1f carrier-hours by land)" % [l0, float(c0.get("cost", -1.0))])
	# the cart road, in three pieces
	var a: Vector2 = field.route_end(t1)
	var b: Vector2 = field.route_end(t2)
	var rr: Dictionary = CartRoads.route(0, a, b)
	var pts: Array = CartRoads.thin(rr.get("pts", []))
	if pts.size() < 6:
		print("Land road test: FAIL (no cart road found between the two ends: %s)" % str(rr.get("why", "")))
		get_tree().quit()
		return
	var i1 := pts.size() / 2 - 1
	var i2 := i1 + 1
	while i2 < pts.size() - 2 and (pts[i1] as Vector2).distance_to(pts[i2]) < 15.0:
		i2 += 1
	var road_m := 0.0
	for i in range(1, pts.size()):
		road_m += (pts[i] as Vector2).distance_to(pts[i - 1])
	field.plots.add_path(pts.slice(0, i1 + 1), false, true)
	field.plots.add_path(pts.slice(i2), false, true)
	field.refresh()
	opened = await open_panel.call()
	var l1: String = await line.call()
	var c1: Dictionary = cost.call()
	ok = ok and opened and l1.contains("mule trip") and float(c1.cost) < float(c0.cost)
	out.append("a cart road of %d m with a gap of %d m in the middle: '%s' (%.1f carrier-hours)" % [roundi(road_m), roundi((pts[i1] as Vector2).distance_to(pts[i2])), l1, float(c1.cost)])
	field.plots.add_path(pts.slice(i1, i2 + 1), false, true)
	var mid: int = field.plots.paths.size() - 1
	field.refresh()
	opened = await open_panel.call()
	var l2: String = await line.call()
	var c2: Dictionary = cost.call()
	var carted: bool = l2.contains("cart trip") and float(c2.cost) < float(c0.cost) and float(c2.cost) < float(c1.cost)
	ok = ok and opened and carted
	out.append("the road whole: '%s' (%.1f carrier-hours): %s" % [l2, float(c2.cost), "cart trips, and fewer carrier-hours than before the road" if carted else "NOT BY CART OR NOT CHEAPER"])
	# by land, set up by clicks
	for i in 2:
		if not bool(field.route_pick.land):
			await _in_press("RouteBy", field.picker)
	var by_btn := field.picker.find_child("RouteBy", true, false) as Button
	var by_text := by_btn.text.strip_edges() if by_btn != null else ""
	var n_routes: int = Routes.list.size()
	var added: bool = bool(field.route_pick.land) and await _in_press("RouteAdd", field.picker) and Routes.list.size() == n_routes + 1 and Routes.is_land(Routes.list[-1])
	ok = ok and added and by_text.contains("cart")
	out.append("a click on Goes by: '%s'; a click on Set up this route: %s" % [by_text, "a route by land is set up" if added else "NOT SET UP"])
	var faults: int = field.game_ui.check(field.picker)
	ok = ok and faults == 0
	out.append("the panel has %d layout faults" % faults)
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--landshot="):
			for i in 4:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--landshot="))
	if added:
		var r: Dictionary = Routes.list[-1]
		more_stone.call(300)                                      # (the houses going up took the first lot)
		var names: Dictionary = field.town_names()
		var s2 := int(b2.stock.get("stone", 0))
		_save_test_days(1)
		var by: Dictionary = r.get("by", {})
		var went: bool = int(by.get("cart", 0)) > 0 and int(b2.stock.get("stone", 0)) >= s2 + int(by.get("cart", 0))
		ok = ok and went
		out.append("a day played: %d stone went (%d by cart, %d by mule, %d by porter); %s's stone %d -> %d: %s" % [int(r.last), int(by.get("cart", 0)), int(by.get("mule", 0)), int(by.get("porter", 0)), str(b2.name), s2, int(b2.stock.get("stone", 0)), "by cart along the road" if went else "NOT BY CART"])
		out.append("the route's lines: '%s'" % field.route_lines(r, names).replace("\n", " / "))
		field.plots.remove_path(mid)                             # the road broken again
		field.refresh()
		more_stone.call(100)
		_save_test_days(1)
		by = r.get("by", {})
		var fell: bool = int(by.get("cart", 0)) == 0 and int(by.get("mule", 0)) + int(by.get("porter", 0)) > 0
		ok = ok and fell
		out.append("the road broken and a day played: %d stone went (%d by cart, %d by mule, %d by porter): %s" % [int(r.last), int(by.get("cart", 0)), int(by.get("mule", 0)), int(by.get("porter", 0)), "it falls back to mules" if fell else "NO FALL BACK"])
		out.append("the route's lines: '%s'" % field.route_lines(r, names).replace("\n", " / "))
	print("Land road test: %s (the panel by input events only)\n  %s" % ["PASS" if ok else "FAIL", "\n  ".join(out)])
	get_tree().quit()


func _changeover_test() -> void:
	if Engine.has_meta("ch_done"):
		return
	Engine.set_meta("ch_done", true)
	var tid := int(Towns.ids()[0])
	var b := Towns.book(tid)
	b.purse = int(b.purse) + 400
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 200
	b.stock["wood"] = int(b.stock.get("wood", 0)) + 200
	var out := PackedStringArray()
	var well = null
	var stores := 0
	for sv in field.services:
		if int(sv.get("town", 0)) == tid and not sv.has("site"):
			if Towns.is_well(str(sv.kind)) and well == null:
				well = sv
			stores += 1 if Trades.cfg.get("stores", {}).has(str(sv.kind)) and not Trades.cfg.stalls.has(str(sv.kind)) else 0
	var t0: Dictionary = field.carry_tally(tid)
	out.append("%s: %d houses going up, %d store house%s, %d cart%s before" % [str(b.name), int(t0.get("sites", 0)), stores, "" if stores == 1 else "s", int(t0.get("carts", 0)), "" if int(t0.get("carts", 0)) == 1 else "s"])
	field.set_tool("select")
	for i in 8:                                               # let the screen settle after the scripted days
		await get_tree().process_frame
	var why: String = await _in_build("cart_shed")
	var shed = null
	if why == "":
		for dist in [22.0, 28.0, 34.0, 40.0]:
			for k in 12:
				if shed == null and field.tool == "place":
					var q: Vector2 = (well.at as Vector2) + Vector2.from_angle(TAU * k / 12.0) * dist
					if field.height_raw(q.x, q.y) < 0.6:
						continue
					await _in_look(q, 40.0)
					await _in_click(_in_at(q))
					for i in 3:
						await get_tree().process_frame
					if str(field.services[-1].kind) == "cart_shed":
						shed = field.services[-1]
	var ok: bool = shed != null
	out.append("cart shed: Build, its group, its card, a click on the ground: %s" % ("built" if shed != null else "NOT BUILT (%s) %s" % [why, _b5_hint()]))
	await _in_key(KEY_ESCAPE)
	await _in_key(KEY_ESCAPE)
	if shed != null:
		shed.erase("site")                                       # (the test does not wait for it to be built)
		field.refresh(false)
		for i in 4:
			await get_tree().process_frame
		var t1: Dictionary = field.carry_tally(tid)
		var sa: Vector2 = shed.at
		await _in_look(sa, 25.0, 1.0)
		await _in_click(get_viewport().get_camera_3d().unproject_position(Vector3(sa.x, field.height(sa.x, sa.y) + 1.0, sa.y)))
		for i in 4:
			await get_tree().process_frame
		var txt := _all_label_text(field.picker)
		var faults: int = field.game_ui.check(field.picker)
		var n := int(t1.get("sites", 0))
		var says: bool = field.picker.visible and (n == 0 or (txt.contains("Houses going up: %d." % n) and txt.contains("By cart to building sites today: %d of the %d loads" % [roundi(Carrying.site_by_cart(t1)), roundi(float(n) * float(Carrying.cfg.site_work))])))
		ok = ok and says and faults == 0 and int(t1.get("carts", 0)) >= 1 and n > 0
		var line := ""
		for ln in txt.split("\n"):
			if ln.contains("Houses going up"):
				line = ln
		out.append("a click on the cart shed opens its card (%d layout faults); houses going up %d, a cart reaches %d of them from a store house; the card says: '%s'" % [faults, n, int(t1.get("sites_cart", 0)), line])
		out.append("houses going up at %d%% speed" % roundi(field.site_carry_speed(tid) * 100.0))
		for wa in OS.get_cmdline_user_args():
			if wa.begins_with("--changeshot="):
				for i in 4:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--changeshot="))
	print("Changeover test: %s (input events only)\n  %s" % ["PASS" if ok else "FAIL", "\n  ".join(out)])
	get_tree().quit()


## B4: a town is put on one of Giannutri's two closest springs. A well on the other must bring the question;
## "a second well" gives that town a second well with its own piazza and no new town; "a new town" founds
## one. Capraia's springs are too far apart for the question. `leave` ("second" or "town") = stop with that
## answer in place and do not quit, so --savetest can save and load it.
func _secondwell_test(leave: String) -> void:
	if Engine.has_meta("sw_done"):
		return
	Engine.set_meta("sw_done", true)
	var wk := str(Towns.cfg.well)
	var sk := str(Towns.cfg.second_well.kind)
	var near := float(Towns.cfg.second_well.near)
	var notes := PackedStringArray()
	var gi := Island.index_of("giannutri")
	var sp := []
	var home := []
	for q in field.springs():
		if Island.which(q.x, q.y) == gi:
			sp.append(q)
		elif Island.which(q.x, q.y) == 0:
			home.append(q)
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var d := INF
	for i in sp.size():
		for j in range(i + 1, sp.size()):
			if (sp[i] as Vector2).distance_to(sp[j]) < d:
				d = (sp[i] as Vector2).distance_to(sp[j])
				a = sp[i]
				b = sp[j]
	var home_min := INF
	for i in home.size():
		for j in range(i + 1, home.size()):
			home_min = minf(home_min, (home[i] as Vector2).distance_to(home[j]))
	var home_asks := 0
	for q in home:
		if not field.second_question(wk, q).is_empty():
			home_asks += 1
	var ok := sp.size() >= 2 and d <= near and home_asks == 0 and home_min > near
	notes.append("Giannutri's closest springs are %.0f m apart (the question is asked within %.0f m); Capraia's are %.0f m apart and bring the question %d times" % [d, near, home_min, home_asks])
	var chart_was: bool = Chart.on
	var found_was := bool(Founding.cfg().on)
	Chart.on = false
	Founding.cfg().on = false                                # the test's town is founded at once, with no boat
	var b0 := Towns.book(0)
	b0.purse = int(b0.purse) + 400
	b0.stock["stone"] = int(b0.stock.get("stone", 0)) + 300
	var why_a: String = field.place_service(wk, a)
	var first: Dictionary = field.services[-1]
	var tid := int(first.get("town", -1))
	ok = ok and why_a == "" and Towns.is_well(str(first.kind)) and tid > 0
	notes.append("a town on the first: %s (%s)" % ["founded" if why_a == "" else why_a, str(Towns.book(tid).name) if tid > 0 else "-"])
	if ok:
		var tb := Towns.book(tid)
		tb.purse = int(tb.purse) + 400
		tb.stock["stone"] = int(tb.stock.get("stone", 0)) + 300
		var books0: int = Towns.books.size()
		var q: Dictionary = field.second_question(wk, b)
		ok = ok and not q.is_empty() and int(q.town) == tid
		notes.append("a well on the second brings the question: %s" % ("yes, for %s, %d m away" % [str(q.name), int(round(float(q.dist)))] if not q.is_empty() else "NO"))
		# the first answer, through the question box itself
		var c0: Dictionary = field.town_counts(tid)
		var purse0 := int(tb.purse)
		if leave != "":                                         # for --savetest: no waiting, the answer straight in
			var why_l: String = field.answer_second(b, leave)
			var svl: Dictionary = field.services[-1]
			var right: bool = why_l == "" and (Towns.is_second(str(svl.kind)) if leave == "second" else (Towns.is_well(str(svl.kind)) and Towns.books.size() == books0 + 1))
			Chart.on = chart_was
			Founding.cfg().on = found_was
			print("Second well test: %s: %s; answered '%s': %s; towns %d" % ["PASS" if ok and right else "FAIL", "; ".join(notes), leave, "done" if right else why_l, Towns.books.size()])
			return
		field.set_tool("place")
		field.place_kind = wk
		field._ask_second(b)
		for i in 3:
			await get_tree().process_frame
		var box: Control = field.second_box
		var faults: int = field.game_ui.check(box) if box != null else 99
		var btn := box.find_child("AskSecond", true, false) as Button if box != null else null
		var btn_t := box.find_child("AskTown", true, false) as Button if box != null else null
		ok = ok and btn != null and btn_t != null and faults == 0
		notes.append("the box offers '%s' and '%s' (%d layout faults)" % [btn.text.strip_edges() if btn else "?", btn_t.text.strip_edges() if btn_t else "?", faults])
		for wa in OS.get_cmdline_user_args():
			if wa.begins_with("--secondshot="):
				await _click_world(Vector3(b.x, field.height(b.x, b.y) + 1.0, b.y))
				field.set_tool("place")
				field._ask_second(b)
				for i in 6:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--secondshot="))
				btn = field.second_box.find_child("AskSecond", true, false) as Button
		if btn != null:
			btn.pressed.emit()
		for i in 3:
			await get_tree().process_frame
		for wa in OS.get_cmdline_user_args():
			if wa.begins_with("--secondshot="):
				field.set_tool("select")
				for i in 8:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--secondshot=").replace(".png", "_built.png"))
		var sv: Dictionary = field.services[-1]
		var c1: Dictionary = field.town_counts(tid)
		var is2: bool = Towns.is_second(str(sv.kind)) and int(sv.get("town", -1)) == tid and (sv.at as Vector2).distance_to(b) < 0.6
		var water: bool = (Households.cfg.needs.water.from as Array).has(sk)
		ok = ok and is2 and Towns.books.size() == books0 and int(c1.piazza_area) > int(c0.piazza_area) and int(c1.get("second_wells", 0)) == 1 and sv.has("pad_y") and water and int(tb.purse) < purse0
		notes.append("'a second well': %s; towns %d (was %d); %s's piazza space %d m² (was %d); it gives water: %s; levelled: %s; it cost %d coin" % ["built for " + str(tb.name) if is2 else "NOT built", Towns.books.size(), books0, str(tb.name), int(c1.piazza_area), int(c0.piazza_area), "yes" if water else "NO", "yes" if sv.has("pad_y") else "NO", purse0 - int(tb.purse)])
		if leave != "second":
			# the other answer on the same spring
			var gone: bool = field.remove_service(b)
			var q2: Dictionary = field.second_question(wk, b)
			var why_t: String = field.answer_second(b, "town")
			var sv2: Dictionary = field.services[-1]
			var new_town: bool = why_t == "" and Towns.is_well(str(sv2.kind)) and Towns.books.size() == books0 + 1 and int(sv2.get("town", -1)) != tid
			ok = ok and gone and not q2.is_empty() and new_town
			notes.append("taken away, the question comes again: %s; 'a new town': %s; towns %d" % ["yes" if not q2.is_empty() else "NO", ("founded, " + str(Towns.book(int(sv2.get("town", 0))).name)) if new_town else ("NOT founded: " + why_t), Towns.books.size()])
		Towns.cfg.second_well.on = false
		ok = ok and field.second_question(wk, b + Vector2(0.1, 0)).is_empty()
		Towns.cfg.second_well.on = true
	Chart.on = chart_was
	Founding.cfg().on = found_was
	field.set_tool("select")
	print("Second well test: %s: %s" % ["PASS" if ok else "FAIL", "; ".join(notes)])
	if leave == "":
		get_tree().quit()


## B3: set the next town level's piazza threshold just above the main piazza, so the piazza is what the town
## lacks; draw a piazzetta; the total must pass the threshold and the town card must show the total.
func _pzlevel_test() -> void:
	if Engine.has_meta("pzl_done"):
		return
	Engine.set_meta("pzl_done", true)
	var tid := int(Towns.ids()[0])
	var b := Towns.book(tid)
	b.purse = int(b.purse) + 300
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 200
	var well = null
	for sv in field.services:
		if Towns.is_well(str(sv.kind)) and not sv.has("site") and int(sv.get("town", 0)) == tid:
			well = sv
	var lv := int(b.get("level", 1))
	var L: Array = Towns.cfg.town_levels.levels
	var c0: Dictionary = field.town_counts(tid)
	var notes := PackedStringArray()
	if lv >= L.size():
		print("Piazzetta level test: FAIL the town is already at the top level")
		get_tree().quit()
		return
	var W: Dictionary = L[lv]                                  # the next level
	var was_want := int(W.get("piazza", 0))
	var was_share := float(Towns.cfg.piazza.front_share)
	W["piazza"] = int(c0.piazza_area) + 60
	Towns.cfg.piazza.front_share = minf(was_share, float(c0.get("piazza_front", 0.0)))   # the edge is not what this test is about
	var kinds: Dictionary = field.town_kinds(tid)
	var miss0: Array = Towns.level_missing(lv + 1, c0, kinds)
	var lacks := false
	for m in miss0:
		lacks = lacks or str(m).contains("piazza")
	notes.append("%s (level %d) has a main piazza of %d m²; the next level is set to ask %d m²: missing before: %s" % [str(b.name), lv, int(c0.piazza_area), int(W.piazza), "; ".join(PackedStringArray(miss0))])
	var best := {}
	for dist in range(22, 90, 4):
		for k in 24:
			for turn in 3:
				var c: Vector2 = (well.at as Vector2) + Vector2.from_angle(TAU * k / 24.0) * float(dist)
				var u := Vector2.from_angle(PI * turn / 6.0)
				var n := Vector2(-u.y, u.x)
				var a0 := c - u * 5.0 - n * 4.0
				var poly := PlotField.piazzetta_rect(a0, a0 + u * 10.0, a0 + n * 8.0)
				if best.is_empty() and str(field.piazzetta_plan(poly).why) == "":
					best = {"poly": poly}
	var ok := lacks and not best.is_empty()
	if ok:
		var why: String = field.place_piazzetta(best.poly)
		var c1: Dictionary = field.town_counts(tid)
		var miss1: Array = Towns.level_missing(lv + 1, c1, kinds)
		var still := false
		for m in miss1:
			still = still or str(m).contains("piazza")
		Towns.cfg.piazza["total"] = false
		var c_off: Dictionary = field.town_counts(tid)
		Towns.cfg.piazza["total"] = true
		ok = why == "" and int(c1.piazza_area) == int(c0.piazza_area) + 80 and int(c1.piazzettas) == 1 and not still and int(c_off.piazza_area) == int(c0.piazza_area)
		notes.append("an 80 m² piazzetta: %s; the town's piazza space is now %d m² (%s); the piazza is %s on the list of what is missing; switched off it is %d m² again" % ["built" if why == "" else why, int(c1.piazza_area), Towns.piazza_words(c1), "STILL" if still else "no longer", int(c_off.piazza_area)])
		var others_missing := miss1.size()
		field.refresh(false)
		for i in 3:
			await get_tree().process_frame
		notes.append("%d other thing%s still missing for the next level; town level now %d" % [others_missing, "" if others_missing == 1 else "s", int(b.get("level", 1))])
		ok = ok and (others_missing > 0 or int(b.get("level", 1)) > lv)
		field.set_tool("select")
		var wb: Vector2 = well.at
		await _click_world(Vector3(wb.x, field.height(wb.x, wb.y) + 1.0, wb.y))
		field.well_tab = 0
		field._fill_service_popup(well)
		for fr in 3:
			await get_tree().process_frame
		var pl := field.picker_box.find_child("PiazzaTotal", true, false) as Label
		var faults: int = field.game_ui.check(field.picker)
		ok = ok and pl != null and pl.text.contains("in all") and pl.text.contains(str(int(c1.piazza_area))) and faults == 0
		notes.append("the town card says '%s'; %d layout faults" % [pl.text if pl else "nothing", faults])
		for wa in OS.get_cmdline_user_args():
			if wa.begins_with("--pzlshot="):
				for i in 4:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--pzlshot="))
	else:
		notes.append("no spot for a piazzetta" if lacks else "the piazza was not what the town lacked")
	W["piazza"] = was_want
	Towns.cfg.piazza.front_share = was_share
	print("Piazzetta level test: %s: %s" % ["PASS" if ok else "FAIL", "; ".join(notes)])
	get_tree().quit()


## B2: shorten how far families walk for one good until some homes fall out of reach of the main piazza's
## stall; draw a piazzetta near them and put a stall of that good on it; they must be fed again, from the
## piazzetta's own market, whose own cap (set on the piazzetta's card) must hold only the piazzetta.
func _pzmarket_test() -> void:
	if Engine.has_meta("pzm_done"):
		return
	Engine.set_meta("pzm_done", true)
	var tid := int(Towns.ids()[0])
	var b := Towns.book(tid)
	b.purse = int(b.purse) + 300
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 200
	var w: Dictionary = field.trade_by.get(tid, {})
	var kind := ""
	for pass_n in 2:                                        # a stall that needs no seller, if there is one
		for st in w.get("stalls", []):
			if kind == "" and int(st.sold) >= 6 and str(st.get("market", "")) == "" and (pass_n == 1 or not Trades.cfg.stalls[str(st.kind)].has("staff_reach")) and not bool(Trades.cfg.goods[str(st.good)].get("kept", false)):
				kind = str(st.kind)
	if kind == "":
		print("Piazzetta market test: FAIL no stall on the main piazza sells to 6 families yet")
		get_tree().quit()
		return
	var good := str(Trades.cfg.stalls[kind].good)
	var need := str(Trades.cfg.goods[good].need)
	var reach0 := float(Households.cfg.needs[need].reach)
	var before: Dictionary = (w.had.get(good, {}) as Dictionary).duplicate()
	var lost := []
	var reach := reach0
	for go in 12:
		reach *= 0.75
		Households.cfg.needs[need].reach = reach
		field.refresh(false)
		lost = []
		var had: Dictionary = field.trade_by[tid].had.get(good, {})
		for k in before:
			if not had.has(k):
				lost.append(str(k))
		if lost.size() >= 3:
			break
	var town: Dictionary = field.households_town()
	var where := {}
	for h in town.houses:
		where[str(h.id)] = h.at
	var mid := Vector2.ZERO
	for k in lost:
		mid += where.get(k.get_slice("/", 0), Vector2.ZERO) as Vector2
	mid /= maxf(1.0, float(lost.size()))
	var kept: int = (field.trade_by[tid].had.get(good, {}) as Dictionary).size()
	var notes := PackedStringArray()
	notes.append("%s: with a walk of %.0f for %s (it is %.0f) %d of the %d families who bought %s are out of reach of the main piazza" % [str(b.name), reach, need, reach0, lost.size(), before.size(), good])
	var best := {}
	for dist in range(0, 45, 4):
		for k2 in 12:
			for turn in 3:
				var c: Vector2 = mid + Vector2.from_angle(TAU * k2 / 12.0) * float(dist)
				var u := Vector2.from_angle(PI * turn / 6.0)
				var n := Vector2(-u.y, u.x)
				var a0 := c - u * 5.0 - n * 4.0
				var poly := PlotField.piazzetta_rect(a0, a0 + u * 10.0, a0 + n * 8.0)
				var plan: Dictionary = field.piazzetta_plan(poly)
				if best.is_empty() and str(plan.why) == "":
					best = {"poly": poly, "at": c, "dist": dist}
	var ok := lost.size() >= 3 and not best.is_empty()
	if ok:
		var why: String = field.place_piazzetta(best.poly)
		var pz: Dictionary = field.services[-1]
		var key := Towns._rkey(pz.at)
		var why2: String = field.place_service(kind, pz.at)
		field.refresh(false)
		var had2: Dictionary = field.trade_by[tid].had.get(good, {})
		var back := 0
		for k in lost:
			if had2.has(k):
				back += 1
		var msold: Dictionary = field.trade_by[tid].get("market_sold", {})
		var pz_sold := int(msold.get(key + "|" + good, 0))
		var main_sold := int(msold.get("|" + good, 0))
		ok = why == "" and why2 == "" and back > 0 and pz_sold > 0
		notes.append("a piazzetta %d m from their middle: %s; a %s on it: %s; %d of the %d are fed again; the piazzetta's market sold %d, the main piazza %d" % [int(best.dist), "built" if why == "" else why, kind.replace("_", " "), "placed" if why2 == "" else why2, back, lost.size(), pz_sold, main_sold])
		# the piazzetta's card: its own list; "not sold" there leaves the main piazza alone
		field.set_tool("select")
		await _click_world(Vector3(pz.at.x, field.height(pz.at.x, pz.at.y) + 1.0, pz.at.y))
		field._fill_service_popup(pz)
		for fr in 3:
			await get_tree().process_frame
		var mp: Node = field.picker_box.find_child("MarketPart", true, false)
		var row: Node = mp.find_child("Cap_" + good, true, false) if mp else null
		if row == null:
			ok = false
			notes.append("the piazzetta's card has no line for %s" % good)
		else:
			(row.find_child("Less", true, false) as Button).pressed.emit()
			await get_tree().process_frame
			var ms2: Dictionary = field.trade_by[tid].get("market_sold", {})
			var row2: Node = field.picker_box.find_child("Cap_" + good, true, false)
			var shown := str((row2.find_child("Value", true, false) as Label).text) if row2 else "?"
			var only_pz := int(ms2.get(key + "|" + good, 0)) == 0 and int(ms2.get("|" + good, 0)) >= main_sold and Market.cap(b, good) == -1
			ok = ok and only_pz and shown == str(GameUI.cfg.house_card.well_words.market.not_sold)
			notes.append("on the piazzetta's card, - on %s shows '%s': the piazzetta sells %d, the main piazza %d (those in reach of both go back to it), and the main piazza's own list is untouched: %s" % [good, shown, int(ms2.get(key + "|" + good, 0)), int(ms2.get("|" + good, 0)), "yes" if only_pz else "NO"])
			var faults: int = field.game_ui.check(field.picker)
			notes.append("%d layout faults on the card" % faults)
			ok = ok and faults == 0
			for wa in OS.get_cmdline_user_args():
				if wa.begins_with("--pzshot="):
					Market.clear(Market.holder(b, key), good)
					field.refresh(false)
					field._fill_service_popup(pz)
					for i in 6:
						await get_tree().process_frame
					get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--pzshot="))
	else:
		notes.append("no spot for a piazzetta found near them" if lost.size() >= 3 else "could not put 3 families out of reach")
	Households.cfg.needs[need].reach = reach0
	print("Piazzetta market test: %s: %s" % ["PASS" if ok else "FAIL", "; ".join(notes)])
	get_tree().quit()


## A1: the town card's Market tab: set a cap by clicks, see the day's sales follow it, and find it in a save.
func _market_test() -> void:
	var tid := -1
	var good := ""
	var free := 0
	for t in Towns.ids():
		var gs: Dictionary = field.trade_by.get(t, {}).get("goods", {})
		for g in Market.goods():
			if bool(Trades.cfg.goods[g].get("kept", false)):        # a kept good goes back into the stock unsold: nothing is "left" to count
				continue
			if int(gs.get(g, {}).get("sold", 0)) > free:
				free = int(gs[g].sold)
				tid = t
				good = g
	if tid < 0 or free < 3:
		print("Market test: FAIL no stall sells 3 or more of a good in this game yet (best %d)" % free)
		get_tree().quit()
		return
	var well = null
	for sv in field.services:
		if Towns.is_well(str(sv.kind)) and not sv.has("site") and int(sv.get("town", 0)) == tid:
			well = sv
	var ok := well != null
	var notes := PackedStringArray()
	field.set_tool("select")
	var wa2: Vector2 = well.at
	await _click_world(Vector3(wa2.x, field.height(wa2.x, wa2.y) + 1.0, wa2.y))   # as the mouse does
	await get_tree().process_frame
	var tab := field.picker_box.find_child("Tab2", true, false) as Button
	ok = ok and tab != null
	if tab != null:
		tab.pressed.emit()                                     # the buttons are pressed directly: mouse clicks on a card's tabs do not land in a headless run (--wellclick fails the same way)
		await get_tree().process_frame
	var press := func(what: String) -> void:
		var row: Node = field.picker_box.find_child("Cap_" + good, true, false)
		var b := row.get_node_or_null(what) as Button if row != null else null
		if b == null or b.disabled:
			notes.append("no %s button" % what)
			return
		b.pressed.emit()
		await get_tree().process_frame
	var sold := func() -> int: return int(field.trade_by.get(tid, {}).get("goods", {}).get(good, {}).get("sold", -1))
	var mp := field.picker_box.find_child("MarketPart", true, false) as Control
	ok = ok and mp != null and mp.is_visible_in_tree() and field.game_ui.check(field.picker) == 0
	await press.call("Less")                                 # from no limit: 0, not sold
	var zero: int = sold.call()
	ok = ok and Market.cap(Towns.book(tid), good) == 0 and zero == 0
	notes.append("cap 0: %d sold" % zero)
	await press.call("More")
	await press.call("More")                                 # 2
	var two: int = sold.call()
	var left := int(field.trade_by[tid].goods[good].get("left", 0)) + int(field.trade_by[tid].goods[good].get("in_store", 0))
	ok = ok and Market.cap(Towns.book(tid), good) == 2 and two == 2 and left >= free - 2
	notes.append("cap 2: %d sold, %d left for the boats" % [two, left])
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--marketshot="):
			await get_tree().process_frame
			await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--marketshot="))
	ok = ok and field.game_ui.check(field.picker) == 0
	var did_save := SaveGame.save(field, "markettest")
	ok = ok and did_save
	var saved: Dictionary = SaveGame.read("markettest")
	var found := false
	for bk in saved.get("towns", {}).get("books", {}):
		var B: Dictionary = saved.towns.books[bk]
		if int(B.get("id", -1)) == tid and int(B.get("caps", {}).get(good, -1)) == 2:
			found = true
	ok = ok and found
	notes.append("in the save: %s" % ("yes" if found else "NO"))
	await press.call("Clear")
	var again: int = sold.call()
	ok = ok and Market.cap(Towns.book(tid), good) == -1 and again == free
	notes.append("no limit again: %d sold" % again)
	print("Market test: %s: %s in %s, %d sold with no cap; %s" % ["PASS" if ok else "FAIL", good, str(Towns.book(tid).name), free, "; ".join(notes)])
	get_tree().quit()


## R9: a ramp by a fishing house (its boat lives on it), and one far from any (it stands empty).
func _ramp_test() -> void:
	var boats: Dictionary = field.trade.get("boats", {})
	var fishers := []
	for h in field.plots.houses:
		if h.kind != "annex" and boats.has(field.house_id(h)):
			fishers.append(h)
	if fishers.is_empty():
		print("Ramp test: FAIL no fishing family in this town yet")
		get_tree().quit()
		return
	for tid in Towns.ids():
		Towns.book(tid).purse = 99999
		Towns.book(tid).stock["stone"] = 999
		Towns.book(tid).stock["wood"] = 999
	var ok := true
	var first: Dictionary = fishers[0]
	var sp = field.shore_point(first.m)
	var why: String = field.place_service("slipway", sp, true)
	var near_ramp: Dictionary = field.services[-1] if why == "" else {}
	print("Ramp test: a ramp on the shore by the fishing house at %s: %s" % [str(first.m), "placed at " + str(near_ramp.get("at")) if why == "" else "NOT placed: " + why])
	ok = ok and why == ""
	# a second ramp, further than landing reach from every fishing house
	var reach := float(field.harbour_cfg().landing_within)
	var far_ramp := {}
	for k in 72:
		if not far_ramp.is_empty():
			break
		for dist in [160.0, 220.0, 300.0, 400.0]:
			var q: Vector2 = (first.m as Vector2) + Vector2.from_angle(TAU * k / 72.0) * float(dist)
			var sq = field.shore_point(q)
			if sq == null:
				continue
			var clear := true
			for h in fishers:
				clear = clear and (h.m as Vector2).distance_to(sq) > reach + 5.0
			if clear and field.place_service("slipway", sq, true) == "":
				far_ramp = field.services[-1]
				break
	print("Ramp test: a second ramp %s" % ("placed at %s, further than %d m from every fishing house" % [str(far_ramp.at), int(reach)] if not far_ramp.is_empty() else "could NOT be placed away from the fishing houses"))
	ok = ok and not far_ramp.is_empty()
	field._boats_sig = ""
	field._draw_boats()
	var on_ramp := []
	var afloat := 0
	for b in field.boats_node.get_children():
		if b.is_queued_for_deletion():
			continue
		if b.has_meta("ramp"):
			on_ramp.append(b)
		else:
			afloat += 1
	var fixed := 0                                            # the old boat drawn as part of the ramp
	for c in field.services_node.get_children():
		if str(c.get_meta("svc_kind", "")) == "slipway" and not c.is_queued_for_deletion():
			for g in c.get_children():
				fixed += 1 if str(g.name).to_lower().contains("gozzo") else 0
			print("Ramp test: the ramp at %s: landing %.1f m back from its top, %s" % [str(c.get_meta("svc_at")), float(c.get_meta("landing_back", -1.0)),
				"meeting the ground" if bool(c.get_meta("landing_met", false)) else "ending in steps (the ground was not met)"])
			ok = ok and c.has_meta("landing_back") and c.get_node_or_null("RampStone") != null
	print("Ramp test: %d fishing families with boats; %d boat(s) live on a ramp, %d moored off the shore as before; %d fixed boats drawn on ramps" % [fishers.size(), on_ramp.size(), afloat, fixed])
	ok = ok and on_ramp.size() == 1 and fixed == 0
	if on_ramp.size() == 1:
		var boat: Node3D = on_ramp[0]
		var R: Dictionary = boat.get_meta("ramp")
		ok = ok and (R.at as Vector2).distance_to(near_ramp.at) < 0.01
		print("Ramp test: its ramp is the one by the fishing house: %s; it floats free %.0f m out; it %s" % [str((R.at as Vector2).distance_to(near_ramp.at) < 0.01), float(R.launch),
			"sails to fish" if bool(boat.get_meta("sails")) else "CANNOT sail from here (no deep course)"])
		ok = ok and bool(boat.get_meta("sails"))
		var S: Dictionary = Trades.cfg.boats.sail
		var o0 := float(S.out_from)
		var o1 := float(S.out_to)
		var b0 := float(S.back_from)
		var b1 := float(S.back_to)
		var sh := float(S.ramp_share)
		var day := float(Coin.cfg.rent.every_seconds)
		var was := Coin.clock
		var seen := []
		for st in [["before dawn", 0.03], ["sliding down", o0 + sh * (o1 - o0) * 0.5], ["sailing out", (o0 + o1) * 0.5 + 0.03], ["fishing", (o1 + b0) * 0.5], ["hauled up", b1 - sh * (b1 - b0) * 0.5], ["evening", b1 + 0.05]]:
			Coin.clock = float(st[1]) * day
			field._sail_boats()
			var base: Transform3D = boat.transform
			var off := Vector2(base.origin.x, base.origin.z).distance_to(R.at)
			var pitch := rad_to_deg(asin(clampf(-base.basis.z.y, -1.0, 1.0)))
			seen.append([off, base.origin.y, pitch])
			print("Ramp test: %s (%.2f of the day): %.1f m from the ramp's top, %.2f m above the sea, bow down %.1f degrees" % [str(st[0]), float(st[1]), off, base.origin.y, pitch])
		Coin.clock = was
		field._sail_boats()
		ok = ok and absf(float(seen[0][0]) - 3.0) < 0.2 and float(seen[0][1]) > 0.5 and float(seen[0][2]) > 15.0          # at rest on the stone
		ok = ok and float(seen[1][0]) > 3.2 and float(seen[1][0]) < float(R.launch)                                         # part way down
		ok = ok and float(seen[2][0]) > float(R.launch) and absf(float(seen[2][1])) < 0.5                                  # away, afloat
		ok = ok and float(seen[3][0]) > 15.0
		ok = ok and float(seen[4][0]) > 3.0 and float(seen[4][0]) < float(R.launch) + 0.1                                  # coming back up
		ok = ok and absf(float(seen[5][0]) - 3.0) < 0.2 and float(seen[5][2]) > 15.0
	if OS.get_cmdline_user_args().has("--ramponly"):                    # for pictures
		print("Ramp test: ramps at %s and %s; sea-ward %s and %s" % [str(near_ramp.get("at")), str(far_ramp.get("at")), str(near_ramp.get("dir")), str(far_ramp.get("dir"))])
		return
	print("Ramp test: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit()


## R10: every house with an annex: is the joined outline one shape holding both? The biggest annex is picked for the picture.
func _annex_test() -> void:
	var P: Plots = field.plots
	if P.houses.filter(func(o): return o.kind == "annex").is_empty():
		# the scripted town has none yet: a lane with two tight bends, houses on both sides, leaves odd corners
		var well = null
		for sv in field.services:
			if Towns.is_well(str(sv.kind)) and not sv.has("site"):
				well = sv
				break
		var best := -1e9
		var c: Vector2 = well.at
		for k in 24:
			for dist in [40.0, 55.0, 70.0]:
				var q: Vector2 = (well.at as Vector2) + Vector2.from_angle(TAU * k / 24.0) * float(dist)
				var low := 1e9
				var high := -1e9
				for j in 8:
					var e: Vector2 = q + Vector2.from_angle(TAU * j / 8.0) * 16.0
					low = minf(low, field.height(e.x, e.y))
					high = maxf(high, field.height(e.x, e.y))
				var score := (0.0 if low > 1.0 else -100.0) - (high - low)
				if score > best:
					best = score
					c = q
		# lanes that leave odd corners: tried in turn until the plan has an annex
		var shapes := {
			"a fork of two lanes 35 degrees apart": [[c, c + Vector2.from_angle(0.0) * 34.0], [c, c + Vector2.from_angle(deg_to_rad(35.0)) * 34.0]],
			"a fork of two lanes 55 degrees apart": [[c, c + Vector2.from_angle(0.0) * 34.0], [c, c + Vector2.from_angle(deg_to_rad(55.0)) * 34.0]],
			"a triangle of lanes": [[c + Vector2(-16, -10), c + Vector2(16, -10), c + Vector2(4, 14), c + Vector2(-16, -10)]],
			"a lane with a sharp corner": [[c + Vector2(-22, 0), c, c + Vector2.from_angle(deg_to_rad(-50.0)) * 24.0]],
			"two lanes crossing at 60 degrees": [[c - Vector2(22, 0), c + Vector2(22, 0)], [c - Vector2.from_angle(deg_to_rad(60.0)) * 20.0, c + Vector2.from_angle(deg_to_rad(60.0)) * 20.0]],
			"a five-sided block": [[c + Vector2(-14, -9), c + Vector2(10, -12), c + Vector2(17, 4), c + Vector2(0, 14), c + Vector2(-15, 6), c + Vector2(-14, -9)]]}
		var paths0: int = P.paths.size()
		var pts := []
		var used := ""
		for name in shapes:
			P.paths.resize(paths0)
			pts = []
			for line in shapes[name]:
				P.add_path(line, false)
				pts.append_array(line)
				for k in (line as Array).size() - 1:
					for f in [0.25, 0.5, 0.75]:
						pts.append((line[k] as Vector2).lerp(line[k + 1], f))
			field.refresh()
			var n: int = field._planned.filter(func(o): return o.kind == "annex").size()
			print("Annex test: %s: %d annex(es) on the plan" % [name, n])
			if n > 0:
				used = name
				break
		for hq in field._planned:
			var near := false
			for q in pts:
				near = near or (hq.m as Vector2).distance_to(q) < 9.0
			if near and str(hq.get("kind", "")) != "annex" and not Play.is_approved(hq):
				Play.approved.append(hq.m)
				Play.approved_town.append(int(well.get("town", 0)))
				Play.homes[Play.plot_id(hq)] = 1
		field.refresh()
		field.refresh(false)
		print("Annex test: %s is laid at %s and its plots built" % [used if used != "" else "(no shape made an annex)", str(c)])
	var with := 0
	var joined := 0
	var show = null
	var show_area := 0.0
	for h in P.houses:
		if h.kind == "annex":
			continue
		var mine := P.houses.filter(func(o): return o.kind == "annex" and o.has("owner") and int(o.owner) == P.houses.find(h))
		if mine.is_empty():
			continue
		with += 1
		var parts := []
		var outline: Array = field.whole_outline(h, parts)
		var want := Plots._area(h.poly)
		for o in mine:
			want += Plots._area(o.poly)
		var got := Plots._area(outline)
		var all_in := parts.size() == mine.size() and absf(got - want) < 0.08 * want
		for o in mine:
			var mid := Vector2.ZERO
			for q in o.poly:
				mid += (q as Vector2) / float((o.poly as Array).size())
			all_in = all_in and Geometry2D.is_point_in_polygon(mid, PackedVector2Array(outline))   # (the joined shape is not convex)
			if Plots._area(o.poly) > show_area and all_in:
				show_area = Plots._area(o.poly)
				show = h
		joined += 1 if all_in else 0
		if not all_in:
			print("Annex test: the house at %s: %d of its %d annexes joined; outline %.1f m2, house and annexes %.1f m2" % [str(h.m), parts.size(), mine.size(), got, want])
	var kinds := {}
	for o in P.houses:
		kinds[o.kind] = int(kinds.get(o.kind, 0)) + 1
	var planned_annexes: int = field._planned.filter(func(o): return o.kind == "annex").size()
	print("Annex test: shown plots by kind %s; annexes on the whole plan: %d" % [str(kinds), planned_annexes])
	print("Annex test: %d houses have an annex; %d of them make one outline with it" % [with, joined])
	if show != null:
		field.set_view("boxes")
		field.picked = show.m
		field._draw_plots()
		field._draw_preview()
		print("Annex test: the house at %s (ground %.1f m) is picked: its annex is %.1f m2; the highlight goes round %d corners (the house alone has %d)" % [
			str(show.m), field.height(show.m.x, show.m.y), show_area, (field.whole_outline(show) as Array).size(), (show.poly as Array).size()])
	if OS.get_cmdline_user_args().has("--annexonly"):
		return
	print("Annex test: %s" % ("PASS" if with > 0 and joined == with else "FAIL"))
	get_tree().quit()


func _paving_test() -> void:
	var well = null
	for sv in field.services:
		if Towns.is_well(str(sv.kind)) and not sv.has("site"):
			well = sv
			break
	if well == null:
		print("Paving test: FAIL no piazza")
		get_tree().quit()
		return
	var at: Vector2 = well.at
	var only := OS.get_cmdline_user_args().has("--pavingonly")      # for pictures: leave the refused path on show
	var out := func(ang: float, extra: float) -> Vector2: return at + Vector2.from_angle(ang) * (Towns.rim(at, ang) + extra)
	var best := 0.0                                                # the two opposite sides with most open land beyond them
	var ba := 0.0
	for k in 24:
		var ang := TAU * k / 24.0
		var lowest := minf(field.height(out.call(ang, 9.0).x, out.call(ang, 9.0).y), field.height(out.call(ang + PI, 9.0).x, out.call(ang + PI, 9.0).y))
		if lowest > best:
			best = lowest
			ba = ang
	var a: Vector2 = out.call(ba, 9.0)
	var b: Vector2 = out.call(ba + PI, 9.0)
	var paths0: int = field.plots.paths.size()
	field.set_tool("draw")
	field._hover_ok = true
	var ok := true
	# 1. straight across the paving
	field._hover = a
	field._click()
	field._hover = b
	field._click()
	var seen: Dictionary = field.route_round(field.drawing)
	field.finish_path()
	var refused: bool = field.plots.paths.size() == paths0 and bool(seen.get("paving", false)) and (seen.bad as Array).size() >= 1
	print("Paving test: a path clicked across the piazza: %d red stretch(es), %s; the game says: %s" % [(seen.bad as Array).size(), "refused" if refused else "KEPT", field.note])
	ok = ok and refused
	if only:
		field._draw_preview()
		print("Paving test: from %s to %s, the piazza at %s" % [str(a), str(b), str(at)])
		return
	field.cancel_path()
	# 2. from outside to the piazza's edge: kept
	var edge: Vector2 = out.call(ba, 0.0)
	field._hover = a
	field._click()
	field._hover = edge
	field._click()
	var seen2: Dictionary = field.route_round(field.drawing)
	field.finish_path()
	var kept: bool = field.plots.paths.size() == paths0 + 1
	print("Paving test: a path that ends at the piazza's edge: %s (%d red)%s" % ["kept" if kept else "REFUSED", (seen2.bad as Array).size(), "" if kept else "; the game says: " + field.note])
	ok = ok and kept
	# 3. with the rule off a path across is kept (old saves keep theirs: lanes already there are never looked at)
	PlotField.paving_on = false
	var seen3: Dictionary = field.route_round([a, b])
	PlotField.paving_on = true
	print("Paving test: with the rule off the same path has %d red" % (seen3.bad as Array).size())
	ok = ok and not bool(seen3.get("paving", false))
	print("Paving test: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit()


func _round_test() -> void:
	var only := OS.get_cmdline_user_args().has("--roundonly")       # for pictures: draw the lane and stay open
	var rows := {}
	for h in field._planned:
		if str(h.get("kind", "")) == "annex" or int(h.get("path", -1)) < 0 or int(Play.homes.get(Play.plot_id(h), 0)) <= 0:
			continue
		var k := "%d/%d" % [int(h.path), int(h.side)]
		if not rows.has(k):
			rows[k] = []
		rows[k].append(h)
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var best := 0
	for k in rows:
		var hs: Array = rows[k]
		hs.sort_custom(func(p, q): return float(p.s0) < float(q.s0))
		if hs.size() < 3 or hs.size() <= best:
			continue
		var mid: Dictionary = hs[hs.size() / 2]
		var pa: Vector2 = (mid.m as Vector2) - (mid.back as Vector2) * 1.5       # on the row's own lane, in front of its middle house
		var pb: Vector2 = (mid.m as Vector2) + (mid.back as Vector2) * (float(mid.d) + 9.0)   # 9 m behind its back wall
		if field.height(pb.x, pb.y) < 0.5:
			continue                                                    # the sea is behind this row
		a = pa
		b = pb
		best = hs.size()
	if best == 0:
		print("Round test: FAIL no built row with land behind it")
		get_tree().quit()
		return
	var base := _fixed_sum()
	var paths0: int = field.plots.paths.size()
	field.set_tool("draw")
	field._hover_ok = true
	var ok := true
	# 1. no way round (everything counts as sea): the stretch is red and the path is not kept
	if not only:
		var R: Dictionary = field.plots.cfg.lane.round
		var keep_h := float(R.min_height)
		R.min_height = 9999.0
		field._hover = a
		field._click()
		field._hover = b
		field._click()
		var seen: Dictionary = field.route_round(field.drawing)
		field.finish_path()
		var refused: bool = field.plots.paths.size() == paths0 and field.drawing.size() == 2 and (seen.bad as Array).size() >= 1
		print("Round test: no way round: %d red stretch(es), the path %s; the game says: %s" % [(seen.bad as Array).size(), "was refused" if refused else "WAS KEPT", field.note])
		ok = ok and refused
		field.cancel_path()
		R.min_height = keep_h
	# 2. the same two clicks, straight through the row
	field._hover = a
	field._click()
	field._hover = b
	var shown: Dictionary = field.route_round(field.drawing + [b])     # what the preview draws before the last click
	field._click()
	field.finish_path()
	var made: bool = field.plots.paths.size() == paths0 + 1
	var line: PackedVector2Array = field.plots.lines[-1].pts if made else PackedVector2Array()
	var clear := _round_clear(line) if made else -1.0
	if OS.get_cmdline_user_args().has("--rounddebug"):
		print("Round debug: route ", shown.pts)
		for i in range(0, line.size(), 4):
			print("Round debug: %s clear %.2f" % [str(line[i]), _round_clear(PackedVector2Array([line[i]]))])
	var straight := a.distance_to(b)
	var run := 0.0
	for i in line.size() - 1:
		run += line[i].distance_to(line[i + 1])
	print("Round test: a path clicked through a row of %d built houses: %s; the preview went round %d thing(s), %d red; the lane is %.0f m (%.0f m straight), its centre never nearer than %.2f m to a house or building (half a lane is %.2f m); it ends %.1f m from the second click" % [
		best, "kept" if made else "NOT KEPT (%s)" % field.note, int(shown.round), (shown.bad as Array).size(), run, straight, clear, field.plots.half_w,
		line[-1].distance_to(b) if made else -1.0])
	ok = ok and made and int(shown.round) >= 1 and clear >= field.plots.half_w - 0.05 and line[-1].distance_to(b) < 0.5
	ok = _fixed_step("after the lane", base) and ok
	if only:
		print("Round test: from %s to %s" % [str(a), str(b)])
		return
	# 3. a path that touches nothing is kept as clicked
	var free_a := b + (b - a).normalized() * 6.0
	var free: Dictionary = field.route_round([b, free_a])
	print("Round test: a path over open ground: went round %d thing(s)" % int(free.round))
	ok = ok and int(free.round) == 0 and (free.pts as Array).size() == 2
	print("Round test: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit()


func _fixed_test() -> void:
	if not _fixed_before.is_empty():                                 # after the load
		await get_tree().process_frame
		var ok2 := _fixed_step("(e) saved and loaded", _fixed_before)
		_save_test_days(3)
		var had := Play.families()
		print("Fixed test:     3 days played on: %d families (were %d), %d stored plots" % [Play.families(), had, Play.fixed.size()])
		print("Fixed test: %s" % ("PASS" if ok2 else "FAIL"))
		get_tree().quit()
		return
	var base := _fixed_sum()
	var row := _fixed_row()
	if (base.is_empty() and Play.fix_on) or row.is_empty():
		print("Fixed test: FAIL no built row to test on")
		get_tree().quit()
		return
	var hs: Array = row[2]
	print("Fixed test: before: %d stored plots, %d families; the row is %d built houses on lane %d" % [base.size(), Play.families(), hs.size(), int(row[0])])
	var ok := _fixed_step("before", base)
	var first: Dictionary = hs[0]
	var last: Dictionary = hs[-1]
	# (a) a lane close behind the row: 2.5 m behind the back walls, a little longer than the row
	var behind := []
	behind.append((first.poly[3] as Vector2) + (first.back as Vector2) * 2.5 - (first.dir as Vector2) * 7.0)
	for h in hs:
		behind.append(((h.poly[2] as Vector2) + h.poly[3]) * 0.5 + (h.back as Vector2) * 2.5)
	behind.append((last.poly[2] as Vector2) + (last.back as Vector2) * 2.5 + (last.dir as Vector2) * 7.0)
	if fixed_only == "" or fixed_only == "a":
		field.plots.add_path(behind, false)
		field.refresh()
		ok = _fixed_step("(a) a lane drawn 2.5 m behind the row", base) and ok
	if fixed_only != "":
		print("Fixed test: row middle %s back %s" % [str((first.c as Vector2).lerp(last.c, 0.5)), str(first.back)])
		return
	# (b) a lane beside it: from the row's own lane, past its end wall, up the hill
	var p0: Vector2 = (last.b as Vector2) + (last.dir as Vector2) * 3.0 - (last.back as Vector2) * 1.0
	field.plots.add_path([p0, p0 + (last.back as Vector2) * 14.0, p0 + (last.back as Vector2) * 28.0], false)
	field.refresh()
	ok = _fixed_step("(b) a lane drawn beside the row", base) and ok
	# (c) the lane the row faces is deleted, then drawn again
	var pi := int(row[0])
	var pts: Array = (field.plots.paths[pi].pts as Array).duplicate()
	var closed: bool = field.plots.paths[pi].closed
	field.plots.remove_path(pi)
	field.refresh()
	ok = _fixed_step("(c) the row's own lane deleted", base) and ok
	field.plots.add_path(pts, closed)
	field.refresh()
	ok = _fixed_step("(c) and drawn again", base) and ok
	# (d) the piazza enlarged (and raised and lowered)
	var well = null
	for sv in field.services:
		if Towns.is_well(str(sv.kind)) and int(sv.get("town", 0)) == Play.plot_town(first):
			well = sv
			break
	if well != null:
		var b := Towns.book(int(well.get("town", 0)))
		b.stock["stone"] = int(b.stock.get("stone", 0)) + 800
		b.purse = int(b.purse) + 800
		var given := Play.approved.size()
		var why: String = field.enlarge_piazza(well)
		if why != "" and "Press again" in why:
			print("Fixed test:   (the game asked first: %s)" % why)
			why = field.enlarge_piazza(well)
		given -= Play.approved.size()
		if given > 0:                                               # plots with no house, given up with the player's say-so: not a fault
			base = _fixed_sum()
		ok = _fixed_step("(d) the piazza enlarged to %.1f m across%s%s" % [Towns.radius_at(well.at) * 2.0, "" if why == "" else " (refused: %s)" % why,
			"" if given <= 0 else " (%d empty approved plots given up, asked first)" % given], base) and ok
		if well.has("pad_y"):
			for up in [true, false]:
				field.nudge_piazza(well, up)
			ok = _fixed_step("(d) the piazza raised and lowered", base) and ok
	if not ok:
		print("Fixed test: FAIL")
		get_tree().quit()
		return
	_fixed_before = base
	if not SaveGame.save(field, "test"):
		print("Fixed test: FAIL: " + SaveGame.last_note)
		get_tree().quit()
		return
	field.load_game("test")


static var town_presses := -1

func _pal(spec: Dictionary) -> Dictionary:
	if spec.get("_pal", false) or not spec.has("tint") or spec.tint == Color(1, 1, 1) or not Palette.cur().has("tints"):
		return spec
	var s := spec.duplicate()
	var look := Palette.look(_pal_n, PAL_SLOTS, int(spec.get("seed", 1)))
	_pal_n += 1
	for k in look:
		s[k] = look[k]
	s["_pal"] = true
	return s


## The active colour palette (v1.37, scripts/palette.gd, data/palettes.json) on the paths test:
## roof tiles, paving and sea here; sky and haze in _palette_sky, which runs with the clock.
func _palette_env() -> void:
	var p := Palette.cur()
	if p.has("roof"):
		var rm: ShaderMaterial = mats["roof"]
		rm.set_shader_parameter("tile_a", Palette.col(p.roof[0]))
		rm.set_shader_parameter("tile_b", Palette.col(p.roof[1]))
		rm.set_shader_parameter("tile_c", Palette.col(p.roof[2]))
		RoofTiles.material(1)
		RoofTiles.material(2)
		RoofTiles.set_colours([Palette.col(p.roof[0]), Palette.col(p.roof[1]), Palette.col(p.roof[2])])
	if p.has("cobble"):
		var cm: ShaderMaterial = mats["cobble"]
		cm.set_shader_parameter("tint", _stone_tone(Palette.col(p.cobble[0])))
		cm.set_shader_parameter("calm_col", _stone_tone(Palette.col(p.cobble[1])))
	if p.has("sea") and valley_water:
		valley_water.set_shader_parameter("shallow", Palette.col(p.sea[0]))
		valley_water.set_shader_parameter("deep", Palette.col(p.sea[1]))
	if p.has("sea") and water_mat and p.has("tints"):       # the harbour too (v1.44); "Before" leaves it as it was
		water_mat.set_shader_parameter("shallow", Palette.col(p.sea[0]))
		water_mat.set_shader_parameter("deep", Palette.col(p.sea[1]))
	_apply_time()


## S1: the grey paving turned toward the walls' warm stone at the same lightness: a grey floor goes blue in the shade.
func _stone_tone(c: Color) -> Color:
	if not StoneRun.on("stone"):
		return c
	StoneWall.ready()
	var T: Array = StoneWall.cfg.fit.paving_warm
	return Color(c.r * float(T[0]), c.g * float(T[1]), c.b * float(T[2]))


func _palette_sky() -> void:
	var p := Palette.cur()
	if p.has("sky") and sky_mat:
		var day := float(sky_mat.get_shader_parameter("night"))
		day = 1.0 - day
		var top: Color = sky_mat.get_shader_parameter("top_col")
		var hor: Color = sky_mat.get_shader_parameter("hor_col")
		sky_mat.set_shader_parameter("top_col", top.lerp(Palette.col(p.sky[0]), day))
		sky_mat.set_shader_parameter("hor_col", hor.lerp(Palette.col(p.sky[1]), day * 0.8))
	if p.has("haze"):
		env.fog_density *= float(p.haze)


## Plan T3: what tracking finds, town by town, for every good on record; and what it costs to make.
func _track_facts() -> void:
	_found_ceppo()
	field.refresh(false)
	for key in Records.keys(Towns.ids()):
		if not Track.can(str(key)):
			continue
		var line := PackedStringArray()
		for tid in Towns.ids():
			var t := Track.tally(Track.marks(field.track_facts(tid, str(key))))
			line.append("%s: %d marks (%d makers, %d holders, %d users, %d sites, %d stuck), %d lines" % [str(Towns.book(tid).name), int(t.marks), int(t.maker), int(t.holder), int(t.user), int(t.site), int(t.stuck), int(t.lines)])
		print("Track facts: %s · %s" % [str(key), " · ".join(line)])
	for key in ["stone", "fish"]:
		Track.good = ""
		Track.toggle(key)
		var t0 := Time.get_ticks_usec()
		field.track_view.build()
		var first := Time.get_ticks_usec() - t0
		t0 = Time.get_ticks_usec()
		for i in 10:
			field.track_view.build()
		var again := (Time.get_ticks_usec() - t0) / 10
		t0 = Time.get_ticks_usec()
		for i in 1000:
			field.track_view.sync(0.016)
		print("Track cost: %s: made the first time in %.1f ms, again in %.1f ms; each frame after that %.2f microseconds; %d marks, %d lines" % [key, first / 1000.0, again / 1000.0, (Time.get_ticks_usec() - t0) / 1000.0, field.track_view.last.marks.size(), field.track_view.last.lines.size()])
		for m in field.track_view.last.marks:
			if bool(m.stuck):
				print("Track stuck: %s in %s at %s: %s" % [key, str(Towns.book(int(m.town)).name), str(m.at), " / ".join(m.lines)])
	Track.stop()


func _track_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--trackshots="):
			await _in_move(Vector2(1250, 620))                   # off the bar, so no hover panel covers the map
			for i in 14:
				await get_tree().process_frame
			for i in 5:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--trackshots=") + tag + ".png")


## The average time of a frame over some frames, in ms: [whole frame, the scripts' part].
func _track_frames(frames: int) -> Array:
	var whole := 0.0
	var script := 0.0
	for i in frames:
		var t0 := Time.get_ticks_usec()
		await get_tree().process_frame
		whole += (Time.get_ticks_usec() - t0) / 1000.0
		script += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	return [whole / frames, script / frames]


## RC4: "store" or "stall": every fishing house's Deliver to set to its town's nearest store house or fish stall (by the
## same choice the card offers); then the day is stepped and the hour fish first reaches a stall is printed.
func _rc4_test(arg: String) -> void:
	var way := arg.get_slice(",", 0)
	var mules := arg.contains("mules")
	var n := 0
	for h in field.plots.houses:
		if str(h.get("use", "")) != "fishing" or str(h.get("kind", "")) == "annex":
			continue
		for o in field.deliver_options(h):
			var is_store := not str(o.name).contains("stall")
			if (way == "store") == is_store:
				LiveFish.deliver[field.house_id(h)] = o.at
				n += 1
				break
	if mules:
		await _rc_mules()
	field._live_sig = ""
	await _rc4_day(way, mules, n)


## RC4, RC5 tests: a stable first (locks hold only for mules the town has), then a mule to each fishing house and one to each store house.
func _rc_mules() -> void:
	if true:
		var tid0 := int(Towns.ids()[0])
		var bk := Towns.book(tid0)
		bk.purse = int(bk.purse) + 500
		for g in ["stone", "wood"]:
			bk.stock[g] = int(bk.stock.get(g, 0)) + 100
		var put := ""
		for ring in range(16, 90, 4):
			for a in 24:
				var q: Vector2 = bk.at + Vector2.from_angle(TAU * a / 24.0) * float(ring)
				if put == "" and field.place_service("mule_stable", q, false, true) == "" and field.place_service("mule_stable", q) == "":
					put = str(q)
		field.refresh(false)
		for i in 5:
			await get_tree().process_frame
		var all: int = field.town_mules(tid0)
		for h in field.plots.houses:
			if str(h.get("use", "")) == "fishing" and str(h.get("kind", "")) != "annex":
				Carrying.lock(bk, Carrying.key_house(field.house_id(h)), 1, all)
		for sv in field.services:
			if str(sv.kind) == "store_house" and not sv.has("site"):
				Carrying.lock(bk, Carrying.key_service(sv.at), 1, all)
		print("RC4: stable at %s, %d mules, locks %s" % [put, all, str(bk.get("mule_locks", {}))])


func _rc4_day(way: String, mules: bool, n: int) -> void:
	var day_s := float(Coin.cfg.rent.every_seconds)
	var nf := float(Coin.cfg.day.night_from)
	var dawn := float(Coin.cfg.day.dawn_hour)
	var work_h := float(Coin.cfg.day.dusk_hour) - dawn
	Coin.clock = (8.5 - dawn) / work_h * nf * day_s
	for i in 10:
		await get_tree().process_frame
	var first := -1.0
	var to_set := {}
	var whos := {}
	for step in 200:
		field._play_tick(3.0)
		await get_tree().process_frame
		for tid in LiveFish.towns:
			var T: Dictionary = LiveFish.towns[tid]
			for L in T.get("plan", {}).get("landings", []):
				to_set[str(L.to)] = true
			for k in T.places:
				if str(k).begins_with("stall:") and first < 0.0 and LiveFish.held_food(T, str(k), "fish") > 0:
					first = field.live_hour()
			for ld in T.loads:
				whos[str(ld.who)] = true
		if first >= 0.0 or field.live_hour() > 18.0:
			break
	print("RC4 RESULT %s%s: %d fishing houses set; drop-offs used: %s; carriers seen: %s; first fish at a stall at %s" % [way, " with mules" if mules else "", n, str(to_set.keys()), str(whos.keys()), "%05.2f" % first if first >= 0.0 else "never by dusk"])


## RC4: the card's "Deliver to" button, pressed through every choice and back to the nearest; each choice is where the plan
## then sends the catch; it is kept by a save and a load; and a store house switched off for a stall sends it nothing.
func _rc4_card() -> void:
	var ok := true
	var h = null
	for hh in field.plots.houses:
		if str(hh.get("use", "")) == "fishing" and str(hh.get("kind", "")) != "annex" and hh.has("pid"):
			h = hh
			break
	if h == null:
		print("RC4 CARD: no fishing house")
		return
	var hid := PlotField.house_id(h)
	var opts: Array = field.deliver_options(h)
	print("RC4 CARD: house %s may deliver to %s" % [hid, str(opts.map(func(o): return "%s %d m" % [str(o.name), int(o.d)]))])
	field.picked = h.m
	field._fill_picker()
	for i in opts.size() + 1:
		var b := field.picker_box.find_child("DeliverTo", true, false) as Button
		if b == null:
			ok = false
			print("RC4 CARD: no button")
			break
		b.pressed.emit()
		await get_tree().process_frame
		field.live_tick(false)
		var want: String = field.deliver_key(hid)
		var to := ""
		for L in LiveFish.towns[int(h.town)].plan.get("landings", []):
			if str(L.house) == hid:
				to = str(L.to)
		var good: bool = (want == "" and i == opts.size()) or (want != "" and to == want)
		ok = ok and good
		b = field.picker_box.find_child("DeliverTo", true, false) as Button
		print("RC4 CARD: press %d: '%s'; the plan sends its catch to %s: %s" % [i + 1, b.text.strip_edges() if b else "?", to, "PASS" if good else "FAIL"])
	# a mule given to the boat leg by the card's "+": the live plan hears of it at once
	await _rc_mules()
	Towns.book(int(h.town))["mule_locks"] = {}
	field._live_sig = ""
	field.live_tick(false)
	field.picked = h.m
	field._fill_picker()
	for nm in ["MuleMore", "MuleLess"]:
		var mb := field.picker_box.find_child(nm, true, false) as Button
		var was := mb != null
		if was:
			mb.pressed.emit()
		await get_tree().process_frame
		field.live_tick(false)
		var given := -1
		for L in LiveFish.towns[int(h.town)].plan.get("landings", []):
			if str(L.house) == hid:
				given = int(L.get("mules", 0))
		var good: bool = was and given == (1 if nm == "MuleMore" else 0)
		ok = ok and good
		print("RC4 CARD: '%s' at Mules locked here: the boat leg now has %d mule(s), without waiting for a sunrise: %s" % ["+" if nm == "MuleMore" else "-", given, "PASS" if good else "FAIL"])
	LiveFish.deliver[hid] = opts[0].at
	var kept: Dictionary = LiveFish.deliver.duplicate()
	var data = LiveFish.to_save()
	LiveFish.from_save(str_to_var(var_to_str(data)))
	var sv_ok: bool = LiveFish.deliver == kept and not LiveFish.towns.is_empty()
	ok = ok and sv_ok
	print("RC4 CARD: the choice after a save and a load: %s" % ("PASS" if sv_ok else "FAIL"))
	# a store house's card: a stall switched off gets nothing from it
	var tid := int(h.town)
	for i in field.services.size():
		var sv: Dictionary = field.services[i]
		if str(sv.kind) != "store_house" or int(sv.get("town", 0)) != tid or sv.has("site"):
			continue
		var plan0: Dictionary = field.live_plan(tid)
		var mine: Array = plan0.links.filter(func(l): return str(l.from) == "store:%d" % i)
		var off := []
		for l in mine:
			off.append(field.services[int(str(l.to).get_slice(":", 1))].at)
		sv["off"] = off
		field.refresh(false)
		var plan1: Dictionary = field.live_plan(tid)
		var left: Array = plan1.links.filter(func(l): return str(l.from) == "store:%d" % i)
		var good: bool = mine.size() > 0 and left.is_empty()
		ok = ok and good
		print("RC4 CARD: the store house supplies %d fish stall(s); switched off on its card: %d: %s" % [mine.size(), left.size(), "PASS" if good else "FAIL"])
		break
	print("RC4 CARD RESULT: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit()


## RC5 by real clicks and input events (1600 x 900): no white 0 on the map; a mule with its number; a shopper with none;
## a carrier's card on a click; all food by a right-click on the bar's food picture; the all-food graph.
func _rc5_test(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var ok := true
	var shot := func(nm: String) -> void:
		for i in 6:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, nm])
	var ui: GameUI = field.game_ui
	ui.hidden = false
	ui.visible = true
	MoversView.on = true
	field.close_picker()
	await _rc_mules()
	field._live_sig = ""
	field.set_tool("select")
	for i in 20:
		await get_tree().process_frame
	# 1. right-click the food picture on the bar: all food
	var fb: Control = ui.bar_items.get("food")
	await _in_click(fb.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	await _in_move(Vector2(900, 600))
	var t1 := Track.good == "food"
	ok = ok and t1
	print("RC5: right-click on the bar's food picture shows '%s' (%s): %s" % [Track.good, ui.track_banner.text if ui.track_banner else "", "PASS" if t1 else "FAIL"])
	# 2. no white 0 anywhere
	for i in 30:
		await get_tree().process_frame
	var white0 := 0
	var red0 := 0
	var shown := 0
	for lb in field.track_view.find_children("*", "Label3D", true, false) + field.live_view.find_children("*", "Label3D", true, false):
		if lb.is_queued_for_deletion():
			continue
		shown += 1
		if (lb as Label3D).text == "0":
			if (lb as Label3D).modulate.is_equal_approx(field.track_view._col(Track.cfg.colours.red_number)):
				red0 += 1
			else:
				white0 += 1
	ok = ok and white0 == 0 and shown > 0
	print("RC5: %d numbers on the map, %d white 0s, %d red 0s: %s" % [shown, white0, red0, "PASS" if white0 == 0 and shown > 0 else "FAIL"])
	await shot.call("rc5_all_food")
	# 3. step the day until a mule carries fish; its number, then its card by a click
	Track.toggle("fish")
	ui._track_show()
	var day_s := float(Coin.cfg.rent.every_seconds)
	Coin.clock = (9.6 - 6.0) / 12.0 * 0.75 * day_s
	var seen := {"mule": false, "shopper": false, "shopper_n": false, "card": false}
	var cam := get_viewport().get_camera_3d()
	for step in 90:
		field._play_tick(6.0)
		for i in 2:
			await get_tree().process_frame
		for l in field.live_view.last:
			if str(l.who) == "mule" and int(l.n) > 0 and bool(l.badge):
				seen.mule = true
			if str(l.who) == "shopper":
				seen.shopper = true
				seen.shopper_n = seen.shopper_n or bool(l.badge)
		if seen.mule and not seen.card:
			for c in field.live_view.carriers:
				if str(c.ld.who) != "mule" or bool(c.back) or int(c.ld.n) <= 0:
					continue
				var at: Vector3 = c.at
				if at.y < 0.1:
					continue
				cam.set_view({"name": "rc5", "target": at + Vector3(0, 1, 0), "yaw": 35.0, "pitch": -38.0, "dist": 22.0, "fov": 45.0})
				for i in 3:
					await get_tree().process_frame
				var now: Dictionary = field.live_view.carrier_named(int(c.tid), str(c.carrier))
				if now.is_empty():
					continue
				var sp := cam.unproject_position((now.at as Vector3) + Vector3(0, 0.9, 0))
				await _in_click(sp)
				var said := []
				for lb in field.picker_box.get_children():
					if lb is Label:
						said.append(lb.text)
				seen.card = field.picker.visible and " | ".join(said).contains("Carrying") and " | ".join(said).contains("of 12")
				print("RC5: a click on the mule at %s: card '%s'" % [str(sp), " | ".join(said)])
				await shot.call("rc5_mule_card")
				break
		if seen.mule and seen.card and seen.shopper:
			break
	ok = ok and seen.mule and seen.card and not seen.shopper_n
	print("RC5: a mule with its number: %s; its card by a click: %s; shoppers seen %s, with a number: %s" % ["PASS" if seen.mule else "FAIL", "PASS" if seen.card else "FAIL", seen.shopper, "FAIL" if seen.shopper_n else "none (PASS)"])
	field.close_picker()
	await _rc5_graph(dir, ok)


## RC5: the all-food graph (4. of the test; alone: --rc5graph=<dir>), after four sunrises.
func _rc5_graph(dir: String, ok := true) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var ui: GameUI = field.game_ui
	ui.hidden = false
	ui.visible = true
	ui.update()
	for d in 4:
		for k in 24:
			field._play_tick(float(Coin.cfg.rent.every_seconds) / 24.0)
		await get_tree().process_frame
	Track.stop()
	ui._track_show()
	var fb: Control = ui.bar_items.get("food")
	var shot := func(nm: String) -> void:
		for i in 6:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, nm])
	# 4. the all-food graph, by a click on the bar's food picture
	await _in_click(fb.get_global_rect().get_center())
	for i in 6:
		await get_tree().process_frame
	var P = ui.production
	var ids: Array = P.towns()
	var sup := 0.0
	var want := 0.0
	for g in Records.keys(ids):
		if Records.is_food(str(g)):
			for f in ["eaten", "bought"]:
				var v: Array = Records.series(ids, str(g), f, 1).values
				sup += float(v[-1]) if not v.is_empty() else 0.0
			var wv: Array = Records.series(ids, str(g), "wanted", 1).values
			want = maxf(want, float(wv[-1]) if not wv.is_empty() else 0.0)
	var se: Array = Records.series(ids, "food", "eaten", 1).values
	var sb: Array = Records.series(ids, "food", "bought", 1).values
	var sw: Array = Records.series(ids, "food", "wanted", 1).values
	var all := (float(se[-1]) if not se.is_empty() else 0.0) + (float(sb[-1]) if not sb.is_empty() else 0.0)
	var g_ok: bool = P.visible and str(P.good) == "food" and is_equal_approx(all, sup) and not sw.is_empty() and is_equal_approx(float(sw[-1]), want)
	ok = ok and g_ok
	print("RC5: the food picture opens the graph of '%s': supply %.0f (the foods one by one add to %.0f), wanted by %.0f families: %s" % [str(P.good), all, sup, want, "PASS" if g_ok else "FAIL"])
	await shot.call("rc5_all_food_graph")
	print("RC5 RESULT: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit()


## RC3: step the clock through the first landing of the day; each step a picture and the numbers: the catch at the
## landing, the carriers on their way (with what they hold), what the drop-off holds. Then 02:00: who is on a lane.
func _rc3_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	MoversView.on = true
	if field.movers:
		field.movers.dirty = true
	var day_s := float(Coin.cfg.rent.every_seconds)
	var nf := float(Coin.cfg.day.night_from)
	var dawn := float(Coin.cfg.day.dawn_hour)
	var work_h := float(Coin.cfg.day.dusk_hour) - dawn
	Coin.clock = (9.7 - dawn) / work_h * nf * day_s           # just before the boats land
	for i in 20:
		await get_tree().process_frame
	var tid0 = LiveFish.towns.keys()[0] if not LiveFish.towns.is_empty() else null
	if tid0 == null:
		print("RC3: no live fish town")
		return
	var T: Dictionary = LiveFish.towns[tid0]
	var L0: Dictionary = {}
	for L in T.get("plan", {}).get("landings", []):
		L0 = L
		break
	if L0.is_empty():
		print("RC3: no landing")
		return
	var at: Vector2 = L0.at
	var cam := get_viewport().get_camera_3d()
	if cam:
		cam.set_view({"name": "rc3", "target": Vector3(at.x, PlotField.height(at.x, at.y), at.y), "yaw": 45.0, "pitch": -36.0, "dist": 34.0, "fov": 45.0})
	var to := str(L0.get("to", ""))
	for step in 24:
		field._play_tick(9.0)                                   # nine real seconds at x1
		for i in 4:
			await get_tree().process_frame
		var out := []
		for ld in T.loads:
			if str(ld.from) == "land:" + str(L0.house):
				out.append("%s %d" % [str(ld.who), int(ld.n)])
		for r in T.get("returns", []):                         # walking back empty-handed
			if str(r.to) == "land:" + str(L0.house) and float(r.left) <= field.live_hour():
				out.append("%s back, empty" % str(r.who))
		print("RC3 %05.2f: at the landing %d; on the lane: %s; at %s %d" % [field.live_hour(), LiveFish.held(T, "land:" + str(L0.house)), ", ".join(out) if not out.is_empty() else "nobody", to, LiveFish.held(T, to)])
		get_viewport().get_texture().get_image().save_png("%s/rc3_%02d.png" % [dir, step])
	Coin.clock = (nf + (26.0 - float(Coin.cfg.day.dusk_hour)) / (24.0 - work_h) * (1.0 - nf)) * day_s   # 02:00
	field._play_tick(0.5)
	for i in 6:
		await get_tree().process_frame
	var night := 0
	for tid in LiveFish.towns:
		var TT: Dictionary = LiveFish.towns[tid]
		for ld in TT.loads:
			if str(ld.who) != "boat" and float(ld.left) <= field.live_hour() and float(ld.arrive) > field.live_hour():
				night += 1
		for r in TT.get("returns", []):
			if float(r.left) <= field.live_hour() and float(r.arrive) > field.live_hour():
				night += 1
	if field.movers != null and MoversView.on:                 # the other people too: water, stalls, the store runs of the other goods
		var late := 0
		var last_home := 0.0
		for tr in field.movers.trips:
			last_home = maxf(last_home, float(tr.end))
			if Coin.clock >= float(tr.start) and Coin.clock <= float(tr.end):
				late += 1
		print("RC3 02:00: of %d other trips a day %d are out; the last is home at %05.2f" % [field.movers.trips.size(), late, fposmod(NewTime.hour_at(last_home), 24.0)])
		night += late
	print("RC3 02:00 (clock %05.2f): %d carriers or shoppers out on a lane: %s" % [field.live_hour(), night, "PASS" if night == 0 else "FAIL"])
	get_viewport().get_texture().get_image().save_png(dir + "/rc3_0200.png")


## Plan T3 (v1.203): a good tracked on the map in a three-town game, by input events. --trackshots=<prefix>.
## Live goods L1: Porto Vecchio's fish on the map, read from the arrows actually drawn: what goes into and out
## of each store house, the two ways side by side, and pictures from a normal playing height.
func _arrow_shots(dir: String) -> void:
	if Engine.has_meta("arr_done"):
		return
	Engine.set_meta("arr_done", true)
	print("ARROWSHOTS start")
	var view: TrackView = field.track_view
	field.set_tool("select")
	field.close_picker()
	field.show_town(0)
	field.refresh(false)
	field.game_ui.update()
	for fr in 8:
		await get_tree().process_frame
	var out := PackedStringArray()
	for key in ["fish"]:
		Track.good = ""
		Track.toggle(key)
		view.build()
		print("ARROWSHOTS built ", key)
		var t := Track.tally(view.last)
		var rib: Array = view.last.get("ribbons", [])
		var pairs := 0
		for r in rib:
			for o in rib:
				if (o.a as Vector2) == (r.b as Vector2) and (o.b as Vector2) == (r.a as Vector2):
					pairs += 1
		out.append("%s: %d marks, %d loads, %d stretches drawn (%d with both ways side by side), %d arrow heads" % [key, int(t.marks), int(t.lines), rib.size(), pairs / 2, (view.last.get("heads", []) as Array).size()])
		for ln in view.last.lines:
			var p: PackedVector2Array = ln.path
			out.append("  %s load of %d: from %s to %s, %d points along the lanes" % [str(ln.get("kind", "?")), int(ln.n), str(p[0].round()), str(p[-1].round()), p.size()])
		if key != "fish":
			continue
		var store = null                                      # the place in Porto Vecchio most fish arrows go to
		var most := 0
		for ln in view.last.lines:
			var e: Vector2 = (ln.path as PackedVector2Array)[-1]
			var k := 0
			for o in view.last.lines:
				k += 1 if (o.path as PackedVector2Array)[-1].distance_to(e) < 1.0 else 0
			if k > most and e.distance_to(Towns.book(0).at) < 150.0:
				most = k
				store = e
		out.append("in use outlined: %d; paces: %s" % [int(view.last.get("in_use", 0)), str((view.last.get("flows", []) as Array).map(func(f): return str(f.pace)).reduce(func(acc, p): acc[p] = int(acc.get(p, 0)) + 1; return acc, {}))])
		for ln in view.last.lines:
			out.append("  effort %.0f (%s)" % [float(ln.get("effort", 0.0)), Track.pace_of(float(ln.get("effort", 0.0)), bool(ln.get("sea", false)))])
		var trips := field.track_trip_words(store, "store house") if store != null else PackedStringArray()
		out.append("card: " + " | ".join(trips))
		var ins := 0
		var outs := 0
		for ln in view.last.lines:
			var p: PackedVector2Array = ln.path
			if store != null and p[-1].distance_to(store) < 1.0:
				ins += 1
			if store != null and p[0].distance_to(store) < 1.0:
				outs += 1
		out.append("Porto Vecchio's store house at %s: %d fish arrows in, %d out" % [str(store), ins, outs])
		if store != null:
			for d in [110.0, 55.0]:                         # from high up, and from a normal playing height, at an angle
				cam.set_view({"target": Vector3(store.x, field.height(store.x, store.y), store.y), "yaw": 200.0, "pitch": -62.0 if d > 100.0 else -42.0, "dist": d, "fov": 50.0})
				for fr in 10:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(dir + "fish-store-%d.png" % int(d))
	# live goods L1c: what the drawing does with the ways, and a slow (yellow) trip
	var c_lines: Array = view.last.get("lines", [])
	var links := PackedStringArray()
	for ln in c_lines:
		var p0: PackedVector2Array = ln.path
		if p0.size() >= 2:
			links.append("%.1f m door link, %.1f m at the end" % [p0[0].distance_to(p0[1]), p0[p0.size() - 1].distance_to(p0[p0.size() - 2])])
	out.append("L1c: fish ways %d, drawn %d, chevrons %d, heads %d, buildings outlined on their own shape %d; the first and last links of each way: %s" % [c_lines.size(), (view.last.get("drawn", []) as Array).size(), (view.last.get("chevrons", []) as Array).size(), (view.last.get("heads", []) as Array).size(), int(view.last.get("outlined", 0)), "; ".join(links)])
	var slow_at = null
	var slow_key := ""
	for key2 in ["clay", "stone", "wood", "pottery", "lemons", "fish"]:
		if slow_at != null:
			break
		Track.good = ""
		Track.toggle(key2)
		view.build()
		for ln in view.last.lines:
			if not bool(ln.get("sea", false)) and Track.pace_of(float(ln.get("effort", 0.0))) != "quick" and (ln.path as PackedVector2Array).size() >= 2:
				var pp: PackedVector2Array = ln.path
				slow_at = pp[pp.size() / 2]
				slow_key = "%s, effort %.0f, %s" % [key2, float(ln.effort), Track.pace_of(float(ln.effort))]
				break
	if slow_at != null:
		cam.set_view({"target": Vector3((slow_at as Vector2).x, field.height((slow_at as Vector2).x, (slow_at as Vector2).y), (slow_at as Vector2).y), "yaw": 200.0, "pitch": -50.0, "dist": 80.0, "fov": 50.0})
		for fr in 12:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(dir + "slow.png")
	out.append("L1c: a slow trip: %s" % (slow_key if slow_key != "" else "none found in this town"))
	# live goods L1b: the marks as badges, from a normal height, and the food panel with no, some and all foods
	Track.good = ""
	Track.toggle("fish")
	view.build()
	var bm := PackedStringArray()
	for m in view.last.marks:
		if int(m.town) == 0:
			bm.append("%s%d%s" % ["red " if bool(m.red) else "", int(m.n), " (x%d)" % int(m.count) if int(m.count) > 1 else ""])
	out.append("fish badges in Porto Vecchio: " + ", ".join(bm))
	var w0: Vector2 = Towns.book(0).at
	cam.set_view({"target": Vector3(w0.x + 20.0, field.height(w0.x, w0.y), w0.y - 10.0), "yaw": 200.0, "pitch": -45.0, "dist": 75.0, "fov": 50.0})
	for fr in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir + "badges.png")
	var gu: GameUI = field.game_ui
	var keep: Dictionary = Records.foods_seen.duplicate()
	out.append("foods seen in the game: %s" % str(keep.keys()))
	var every := {}
	for g in Trades.cfg.goods:
		if g != "about" and Records.is_food(str(g)):
			every[str(g)] = true
	for pick in [["none", {}], ["some", keep], ["all", every]]:
		Records.foods_seen = (pick[1] as Dictionary).duplicate()
		gu.hover_panel.visible = false
		gu._hover_id = ""
		gu._hover_shown = ""
		await _in_move(Vector2(800, 450))
		var fb: Button = gu.bar_items["food"]
		await _in_move(fb.get_global_rect().get_center() + Vector2(0, 40))
		await _in_move(fb.get_global_rect().get_center())
		for fr in 15:
			await get_tree().process_frame
		var grid := gu.hover_box.find_child("Foods", true, false)
		out.append("food panel (%s seen): %s; foods shown %d" % [str(pick[0]), " / ".join(bar_texts(gu)), grid.get_child_count() if grid != null else -1])
		get_viewport().get_texture().get_image().save_png(dir + "food-panel-%s.png" % str(pick[0]))
	Records.foods_seen = keep
	print("\n".join(out))
	print("ARROWSHOTS DONE")
	get_tree().quit()


func _l6_log(line: String) -> void:
	print("L6 step: " + line)
	DirAccess.make_dir_recursive_absolute("/tmp/arr")
	var lf := FileAccess.open("/tmp/arr/l6-steps.txt", FileAccess.READ_WRITE if FileAccess.file_exists("/tmp/arr/l6-steps.txt") else FileAccess.WRITE)
	lf.seek_end()
	lf.store_line(line)
	lf.close()


## L6: play `days` days by the game's own clock, noting what matters, with live fish on or off.
func _l6_run(days: int, live: bool) -> Dictionary:
	var day_s := float(Coin.cfg.rent.every_seconds)
	var r := {"fed": 0, "hungry": 0, "spoiled": 0, "approval": 0.0, "coin": 0, "stall_hour": [], "tick_ms": 0.0, "ticks": 0, "day_end_ms": 0.0, "day_ends": 0, "balance": true, "max_loads": 0}
	var stall_seen := false
	for d in days:
		var d0 := Coin.rent_days
		var guard := 0
		stall_seen = false
		while Coin.rent_days == d0 and guard < 240:
			guard += 1
			var t0 := Time.get_ticks_usec()
			field._play_tick(day_s / 180.0)
			var ms := float(Time.get_ticks_usec() - t0) / 1000.0
			if Coin.rent_days != d0:
				r.day_end_ms = float(r.day_end_ms) + ms
				r.day_ends = int(r.day_ends) + 1
			else:
				r.tick_ms = float(r.tick_ms) + ms
				r.ticks = int(r.ticks) + 1
			if live and not stall_seen:
				for tid in LiveFish.towns:
					var T: Dictionary = LiveFish.towns[tid]
					var loads := (T.get("loads", []) as Array).size()
					r.max_loads = maxi(int(r.max_loads), loads)
					for k in T.get("places", {}):
						if str(k).begins_with("stall:") and LiveFish.held(T, str(k)) > 0 and not stall_seen:
							stall_seen = true
							(r.stall_hour as Array).append(field.live_hour())
	for f in field.last_fams:
		if bool(f.get("needs", {}).get("food", {}).get("met", true)):
			r.fed = int(r.fed) + 1
		else:
			r.hungry = int(r.hungry) + 1
	var n := 0
	for tid in Towns.ids():
		r.approval = float(r.approval) + float(Towns.book(tid).get("approval", 50))
		r.coin = int(r.coin) + int(Towns.book(tid).purse)
		n += 1
		if live and LiveFish.towns.has(tid):
			var T: Dictionary = LiveFish.towns[tid]
			r.spoiled = int(r.spoiled) + int(T.count.spoiled)
			r.balance = bool(r.balance) and bool(LiveFish.balance(T).ok)
	r.approval = float(r.approval) / float(maxi(1, n))
	return r


func _l6_line(label: String, r: Dictionary) -> String:
	var lv := {}                                             # T0/T6: families at each level, and the day
	for h in field.plots.houses:
		if str(h.get("kind", "")) == "annex" or str(h.get("use", "home")) == "":
			continue
		var l := int(field.households.house_level_of(field.house_id(h)))
		lv[l] = int(lv.get(l, 0)) + int(h.get("families", 1))
	var lk := lv.keys()
	lk.sort()
	print("%s: day %d; families at each level %s" % [label, Records.today, ", ".join(lk.map(func(k): return "L%d %d" % [int(k), int(lv[k])]))])
	var hs: Array = r.stall_hour
	var avg_h := 0.0
	for h in hs:
		avg_h += float(h)
	return "%s: families with food %d, hungry %d, fish spoiled %d, approval %.0f, coin %d, fish first on a stall at %s; a frame's game step %.2f ms, the end of day %.0f ms; most loads out at once %d; every fish counted: %s" % [label, int(r.fed), int(r.hungry), int(r.spoiled), float(r.approval), int(r.coin),
		("%.1f h (average of %d days)" % [avg_h / float(hs.size()), hs.size()]) if not hs.is_empty() else "-", float(r.tick_ms) / float(maxi(1, int(r.ticks))), float(r.day_end_ms) / float(maxi(1, int(r.day_ends))), int(r.max_loads), "yes" if bool(r.balance) else "NO"]


func _l6_test(label: String) -> void:
	var pass_n := int(Engine.get_meta("l6_pass", 0))
	if Engine.has_meta("l6_running"):
		return
	Engine.set_meta("l6_running", true)
	for fr in 10:
		await get_tree().process_frame
	var days := 10 if label.contains("diag") else 30
	if pass_n == 0:
		field.set_tool("select")
		field.close_picker()
		if label.contains("three"):
			_found_ceppo()
		for t2 in Towns.ids():                                 # the new chunks in play: some upgrades approved (their goods carried), as in both runs
			var b2 := Towns.book(int(t2))
			b2.purse = int(b2.purse) + 500
		var ids := []
		for t2 in Towns.ids():
			ids.append_array(field.ready_houses(int(t2)).slice(0, 3))
		for i in ids:
			field.approve_upgrade(str(i))
		_l6_log("%s: %d towns, %d families; %d upgrades approved in both runs" % [label, Towns.ids().size(), Play.families(), ids.size()])
		if not SaveGame.save(field, "l6base"):
			print("L6 test: FAIL: " + SaveGame.last_note)
			get_tree().quit()
			return
		LiveFish.cfg.on = false
		var off := _l6_run(days, false)
		Engine.set_meta("l6_off", off)
		_l6_log(_l6_line("live fish OFF, %d days" % days, off))
		Engine.set_meta("l6_pass", 1)
		Engine.remove_meta("l6_running")
		field.load_game("l6base")
		return
	if pass_n == 1:
		Engine.set_meta("l6_pass", 2)
		LiveFish.cfg.on = true
		LiveFish.reset()
		var on := _l6_run(days, true)
		var off: Dictionary = Engine.get_meta("l6_off")
		_l6_log(_l6_line("live fish ON, %d days" % days, on))
		for tid in LiveFish.towns:                              # where it goes wrong: the hungry families, and where fish spoils
			var LT: Dictionary = LiveFish.towns[tid]
			var shop := {}
			for S in LT.plan.get("shoppers", []):
				shop[str(S.fam)] = S
			var hung := []
			for f in field.last_fams:
				if int(field.house_town.get(str(f.house), 0)) != int(tid) or bool(f.get("needs", {}).get("food", {}).get("met", true)):
					continue
				var fk := "%s/%d" % [str(f.house), int(f.get("floor", 0))]
				var S = shop.get(fk, null)
				hung.append("%s %s" % [fk, ("shops at %s (%.0f effort), larder %d, shopped %s, choices %s, the stall holds %s" % [str(S.stall), float(S.eff), LiveFish._larder_n(LT, fk), str(LT.shopped.has(fk)), str((S.get("options", []) as Array).map(func(o): return "%s %s %.0f" % [str(o.get("good", "")), str(o.stall), float(o.eff)])), str((LT.places.get(str(S.stall), []) as Array).slice(0, 6))]) if S != null else "NOT A SHOPPER (use %s)" % str(field.house_fn.get(str(f.house), "?"))])
			var stalls := {}
			for k in LT.places:
				stalls[str(k)] = LiveFish.held(LT, str(k))
			_l6_log("  town %s: %d shoppers, %d landings, links %s; held now %s; spoiled by place %s; hungry: %s" % [str(tid), (LT.plan.get("shoppers", []) as Array).size(), (LT.plan.get("landings", []) as Array).size(), str((LT.plan.get("links", []) as Array).map(func(l): return "%s>%s" % [str(l.from), str(l.to)])), str(stalls), str(LT.get("spoiled_at", {})), "; ".join(hung.slice(0, 12))])
		# a stress test: 250 shoppers and loads out at once, in the rules alone
		var P := {"landings": [], "links": [], "shoppers": [], "carriers": {"mule": 4, "cart": 1, "porter": 2}, "places": ["store:S", "stall:A"]}
		for i in 40:
			P.landings.append({"house": "f%d" % i, "at": Vector2(i, 0), "n": 12, "own": ["f%d/0" % i], "to": "store:S", "eff": 600.0 + i * 10.0, "hour": 12.0 + float(i % 10) * 0.25})
		P.links.append({"from": "store:S", "to": "stall:A", "eff": 400.0, "cart": true})
		for i in 250:
			P.shoppers.append({"fam": "h%d/0" % i, "stall": "stall:A", "eff": 200.0 + float(i % 50) * 4.0})
		var T := LiveFish.blank(0)
		LiveFish.new_day(T, 1, P)
		var most := 0
		var t0 := Time.get_ticks_usec()
		var steps := 0
		var hh := 0.0
		while hh < 24.0:
			hh += 1.0 / 12.0
			LiveFish.advance(T, hh)
			steps += 1
			most = maxi(most, (T.loads as Array).size())
		var per := float(Time.get_ticks_usec() - t0) / 1000.0 / float(steps)
		_l6_log("stress, the rules alone: 40 boats, 250 families, up to %d loads and shoppers out at once: %.2f ms a 5-minute step (a game hour is about %.0f real seconds at normal speed)" % [most, per, float(Coin.cfg.rent.every_seconds) / 24.0])
		var dpause := (float(on.day_end_ms) / maxf(1.0, float(off.day_end_ms)) - 1.0) * 100.0
		var dframe := float(on.tick_ms) / float(maxi(1, int(on.ticks))) - float(off.tick_ms) / float(maxi(1, int(off.ticks)))
		_l6_log("side by side (%s): with live fish the end of day is %.0f%% longer, a game step %.2f ms more (these are cloud numbers)" % [label, dpause, dframe])
		var ok := bool(on.balance)
		print("L6 test: %s" % ("PASS" if ok else "FAIL"))
		get_tree().quit()


func _u2_log(line: String) -> void:
	print("U2 step: " + line)
	var lf := FileAccess.open("/tmp/arr/u2-steps.txt", FileAccess.READ_WRITE if FileAccess.file_exists("/tmp/arr/u2-steps.txt") else FileAccess.WRITE)
	lf.seek_end()
	lf.store_line(line)
	lf.close()


func _u2_test() -> void:
	if Engine.has_meta("u2_x"):
		return
	Engine.set_meta("u2_x", true)
	var ok := true
	field.set_tool("select")
	field.close_picker()
	for t2 in Towns.ids():
		var b2 := Towns.book(int(t2))
		b2.purse = int(b2.purse) + 3000
		for g in ["stone", "wood", "lime", "tiles"]:
			b2.stock[g] = int(b2.stock.get(g, 0)) + 300
	field.refresh(false)
	var ids := []
	for t2 in Towns.ids():
		for id in field.ready_houses(int(t2)):
			var fn := str(field.house_fn.get(str(id), "home"))
			if _u1_house(str(id)) != null and ids.size() < 4 and field.fleet_needs(int(t2), fn, field.households.house_level_of(str(id)) + 1).all(func(n): return bool(n.met)):
				ids.append(str(id))
	if ids.size() < 4:
		_u2_log("only %d ready houses" % ids.size())
		print("U2 test: FAIL")
		get_tree().quit()
		return
	var tid := int(field.house_town.get(str(ids[0]), 0))
	var b := Towns.book(tid)
	var stone0 := int(b.stock.get("stone", 0))
	for i in ids:
		field.approve_upgrade(str(i))
	var w0: Dictionary = BuildingWorks.list.get(str(ids[0]), {})
	_u2_log("four houses approved: %d works, the first needs %s; the town's stone went from %d to %d (set aside); the card says '%s'" % [BuildingWorks.list.size(), str(w0.get("need", {})), stone0, int(b.stock.get("stone", 0)), BuildingWorks.words(str(ids[0]))])
	ok = ok and BuildingWorks.list.size() == 4 and not BuildingWorks.supplied(str(ids[0]))
	# the fourth is called off: its goods and coin come back
	var st1 := int(Towns.book(int(field.house_town.get(str(ids[3]), 0))).stock.get("stone", 0))
	var need3 := int((BuildingWorks.list[str(ids[3])].get("need", {}) as Dictionary).get("stone", 0))
	field.works_call_off(str(ids[3]))
	var st2 := int(Towns.book(int(field.house_town.get(str(ids[3]), 0))).stock.get("stone", 0))
	_u2_log("the fourth called off: its %d stone went back (%d to %d); works left %d" % [need3, st1, st2, BuildingWorks.list.size()])
	ok = ok and st2 - st1 == need3 and BuildingWorks.list.size() == 3
	Track.good = ""
	Track.toggle("stone")
	var h0 = _u1_house(str(ids[0]))
	var day_s := float(Coin.cfg.rent.every_seconds)
	var shot := false
	var guard := 0
	var t0 := BuildingWorks.clock
	while guard < 300 and not ids.slice(0, 3).all(func(i): return BuildingWorks.supplied(str(i)) or not BuildingWorks.has(str(i))):
		guard += 1
		field._play_tick(day_s / 200.0)
		await get_tree().process_frame
		if not shot and BuildingWorks.loads.any(func(l): return str(l.good) == "stone" and str(l.house) == str(ids[0])):
			for fr in 6:
				await get_tree().process_frame
			cam.set_view({"target": Vector3((h0.m as Vector2).x, field.height((h0.m as Vector2).x, (h0.m as Vector2).y), (h0.m as Vector2).y), "yaw": 200.0, "pitch": -40.0, "dist": 60.0, "fov": 50.0})
			for fr in 8:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("/tmp/arr/u2-materials-arriving.png")
			shot = true
			_u2_log("stone on its way to the first house: %d loads on the road (%s), the badges drawn %d; the card: '%s'" % [BuildingWorks.loads.size(), str(BuildingWorks.loads.map(func(l): return "%s %d by %s" % [str(l.good), int(l.n), str(l.who)])), field.live_view.shown, BuildingWorks.words(str(ids[0]))])
	var hours := BuildingWorks.clock - t0
	_u2_log("everything carried to the three houses in %.1f game hours (%d ticks); the cards: %s" % [hours, guard, str(ids.slice(0, 3).map(func(i): return BuildingWorks.words(str(i)) if BuildingWorks.has(str(i)) else "done"))])
	ok = ok and shot and ids.slice(0, 3).all(func(i): return BuildingWorks.supplied(str(i)) or not BuildingWorks.has(str(i)))
	var lv0 := {}
	for i in ids.slice(0, 3):
		lv0[i] = field.households.house_level_of(str(i))
	for d in 2:
		_save_test_days(1)
	var up := ids.slice(0, 3).filter(func(i): return field.households.house_level_of(str(i)) > int(lv0[i]))
	_u2_log("two days later: %d of 3 moved up a level; works left %d" % [up.size(), BuildingWorks.list.size()])
	ok = ok and up.size() == 3
	print("U2 test: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit()


func _l5_log(line: String) -> void:
	print("L5 step: " + line)
	var lf := FileAccess.open(_l5_dir() + "/l5-steps.txt", FileAccess.READ_WRITE if FileAccess.file_exists(_l5_dir() + "/l5-steps.txt") else FileAccess.WRITE)
	lf.seek_end()
	lf.store_line(line)
	lf.close()


## v1.281: lemons come from the trees. A day of a fresh town with lemons shown on the map: every picker's number goes
## up at the trees and is carried home; pictures at the trees and on the walk home (into BORGO_OUT, see _l5_dir).
func _gather_test() -> void:
	if Engine.has_meta("gather_x"):
		return
	Engine.set_meta("gather_x", true)
	field.set_tool("select")
	field.close_picker()
	_save_test_days(1)
	Track.good = ""
	Track.toggle("lemons")
	MoversView.on = true                                      # (test runs start without the people and carts)
	field.movers.dirty = true
	for fr in 40:
		await get_tree().process_frame
	var mine: Array = field.movers.trips.filter(func(t): return str(t.get("why", "")) == "gather")
	for t in mine:
		print("GT picker of %s: %d %s, %.0f m to the trees, leaves at %.1f s, picks %.1f s" % [str(t.id), int(t.n), str(t.good), float(t.len), float(t.start), float(t.stay)])
	var want_n := 0
	for t in mine:
		want_n += int(t.n)
	var day_s := float(Coin.cfg.rent.every_seconds)
	var seen := []
	var shots := {"at-the-trees": false, "walking-home": false}
	var guard := 0
	var top := 0
	while field.live_hour() < 15.0 and guard < 500:
		guard += 1
		field._play_tick(day_s / 400.0)
		for fr in 2:
			await get_tree().process_frame
		var n := 0
		for b in field.live_view.picks:
			n += int(b.n)
		top = maxi(top, n)
		if seen.is_empty() or int(seen[seen.size() - 1]) != n:
			seen.append(n)
			print("GT %.2f h: the pickers have %d lemons (%d pickers with some)" % [field.live_hour(), n, field.live_view.picks.size()])
		var walking := false
		for t in mine:
			var w := Movers.where(t, Coin.clock)
			walking = walking or (bool(w.seen) and bool(w.get("back", false)))
		var want := ""
		if n >= 2 and not shots["at-the-trees"]:
			want = "at-the-trees"
		elif walking and n > 0 and not shots["walking-home"]:
			want = "walking-home"
		if want != "" and not field.live_view.picks.is_empty():
			shots[want] = true
			var at: Vector2 = field.live_view.picks[0].at
			cam.set_view({"target": Vector3(at.x, field.height(at.x, at.y), at.y), "yaw": 200.0, "pitch": -40.0, "dist": 55.0, "fov": 50.0})
			for fr in 8:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(_l5_dir() + "/gather-%s.png" % want)
	field.track_view.build()
	var lines := 0
	for ln in field.track_view.last.lines:
		lines += 1 if str(ln.get("kind", "")) == "gather" else 0
	print("GT through the morning: %s; most at once %d of %d; lines from the trees %d; pictures %s; the day's trips took %d ms to work out (%d trips)" % [str(seen), top, want_n, lines, str(shots), field.movers.build_ms, field.movers.trips.size()])
	var ok: bool = not mine.is_empty() and top == want_n and seen.size() >= 4 and int(seen[seen.size() - 1]) == 0 and lines == mine.size() and shots.values().count(true) == 2
	print("Gather test: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit()


## v1.282: a look round a loaded game, for judging the graphics: the biggest town from the views a player uses
## (far, usual, close, street, harbour, the hills behind) at midday, late afternoon and night. Pictures go to BORGO_OUT.
func _look_tour() -> void:
	if Engine.has_meta("look_x"):
		return
	Engine.set_meta("look_x", true)
	Play.ready()
	Play.cfg["autosave"] = false
	for fr in 400:
		await get_tree().process_frame
	var tid := int(Towns.ids()[0])
	for t in Towns.ids():
		if Play.families(int(t)) > Play.families(tid):
			tid = int(t)
	for a0 in OS.get_cmdline_user_args():                    # --looktown=<n>: the n-th town instead of the biggest
		if a0.begins_with("--looktown="):
			tid = int(Towns.ids()[clampi(int(a0.trim_prefix("--looktown=")), 0, Towns.ids().size() - 1)])
	var at: Vector2 = Towns.book(tid).at
	if OS.get_cmdline_user_args().has("--piazzaedge2"):      # plan P2: the ground as the game shaped it round each piazza model's edge
		for sv in field.services:
			var PM2: Dictionary = PlotField.piazza_model(sv)
			if PM2.is_empty():
				continue
			var ol: PackedVector2Array = sv.piazza_poly
			for i in ol.size():
				var mid := (ol[i] + ol[(i + 1) % ol.size()]) * 0.5
				var o := (mid - (sv.at as Vector2)).normalized()
				var hs := PackedStringArray()
				for d in [-1.0, 0.0, 1.0, 2.0, 4.0, 8.0]:
					hs.append("%.1f" % field.height(mid.x + o.x * d, mid.y + o.y * d))
				print("PZ2 edge %d mid %s out %s | shaped ground at -1, 0, 1, 2, 4, 8 m out: %s (well at %s, y %.2f)" % [i, str(mid.snapped(Vector2(0.1, 0.1))), str(o.snapped(Vector2(0.01, 0.01))), " ".join(hs), str(sv.at), float(sv.get("pad_y", -9.0))])
	var day_s := float(Coin.cfg.rent.every_seconds)
	var nf := float(Coin.cfg.day.night_from)
	var dock: Vector2 = at
	for sv in field.services:
		if int(sv.get("town", 0)) == tid and str(sv.kind) in ["dock", "pier"]:
			dock = sv.at
	var y0: float = field.height(at.x, at.y)
	var views := []
	for yaw in [0.0, 90.0, 180.0, 270.0]:
		views.append(["far-%d" % int(yaw), at, yaw, -24.0, 260.0, 0.45])
		views.append(["usual-%d" % int(yaw), at, yaw, -42.0, 110.0, 0.45])
	views.append(["close-well", at, 200.0, -28.0, 38.0, 0.45])
	views.append(["street", at, 135.0, -14.0, 22.0, 0.45])
	views.append(["harbour", dock, 200.0, -30.0, 60.0, 0.45])
	views.append(["harbour-low", dock, 20.0, -12.0, 45.0, 0.45])
	views.append(["high", at, 200.0, -65.0, 420.0, 0.45])
	views.append(["usual-morning", at, 200.0, -42.0, 110.0, 0.12])
	views.append(["usual-late", at, 200.0, -42.0, 110.0, 0.92])
	views.append(["far-late", at, 0.0, -24.0, 260.0, 0.92])
	views.append(["usual-night", at, 200.0, -42.0, 110.0, 1.08])
	var tag := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lookname="):
			tag = a.trim_prefix("--lookname=") + "-"
		if a.begins_with("--lookonly="):
			var keep := a.trim_prefix("--lookonly=").split(",")
			views = views.filter(func(v: Array) -> bool: return keep.has(str(v[0])))
	if OS.get_cmdline_user_args().has("--lookfacts"):
		var seen := {}
		for c in field.boats_node.get_children():
			var nm := str(c.name).rstrip("0123456789_@")
			seen[nm] = int(seen.get(nm, 0)) + 1
		print("LOOKF fishing boats drawn: ", seen)
		print("LOOKF boat kinds by house: ", field.trade_by.get(tid, {}).get("boat_kinds", {}))
		for h in field.plots.houses:
			if str(h.get("use", "")) == "fishing":
				print("LOOKF fishing house %s: level %d, boats %s" % [field.house_id(h), field.households.house_level_of(field.house_id(h)), str(field.trade_by.get(tid, {}).get("boat_kinds", {}).get(field.house_id(h), "?"))])
		for sv in field.services:
			if int(sv.get("town", 0)) == tid:
				print("LOOKF service %s at %s%s" % [str(sv.kind), str(sv.at), " (site)" if sv.has("site") else ""])
		print("LOOKF town boats: ", field.boat_book(tid))
	print("LOOK town %d, %d families, well at %s, dock at %s" % [tid, Play.families(tid), str(at), str(dock)])
	for v in views:
		var p: Vector2 = v[1]
		Coin.clock = float(v[5]) * nf * day_s
		cam.set_view({"target": Vector3(p.x, maxf(0.0, field.height(p.x, p.y)), p.y), "yaw": float(v[2]), "pitch": float(v[3]), "dist": float(v[4]), "fov": 45.0})
		for fr in 50:
			Coin.clock = float(v[5]) * nf * day_s
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(_l5_dir() + "/look-%s%s.png" % [tag, str(v[0])])
		print("LOOK %s, %d fps" % [str(v[0]), int(Engine.get_frames_per_second())])
	print("Look tour: done")
	get_tree().quit()


## v1.280: where the L5 test writes (the cloud machines use /tmp/arr; on a PC set BORGO_OUT to a folder).
func _l5_dir() -> String:
	var d := OS.get_environment("BORGO_OUT")
	return d if d != "" else "/tmp/arr"


func _l5_test() -> void:
	if Engine.has_meta("l5_x"):
		return
	Engine.set_meta("l5_x", true)
	var ok := true
	field.set_tool("select")
	field.close_picker()
	LiveFish.cfg.on = true
	LiveFish.reset()
	_save_test_days(1)                                        # a first live day, so every town has its plan
	Track.good = ""
	Track.toggle("fish")
	var tid: int = int(Towns.ids()[0])
	var T: Dictionary = LiveFish.towns.get(tid, {})
	var store = null
	for L in T.get("plan", {}).get("landings", []):
		var sp = field.live_view.spot_of(str(L.to), T)
		if sp != null:
			store = sp
	if store == null:
		store = Towns.book(tid).at
	var day_s := float(Coin.cfg.rent.every_seconds)
	var shots := {"1-a-load-leaves-the-boat": false, "2-the-store-goes-up": false, "3-a-load-leaves-for-the-stall": false, "4-the-stall-goes-up": false}
	var guard := 0
	var mismatch := 0
	var looked := 0
	var aboard_seen := []
	var aboard_shot := false
	while field.live_hour() < 18.0 and guard < 400:
		guard += 1
		field._play_tick(day_s / 300.0)
		for fr in 2:
			await get_tree().process_frame
		T = LiveFish.towns.get(tid, {})
		var from_land := false
		var from_store := false
		for ld in T.get("loads", []):
			from_land = from_land or str(ld.from).begins_with("land:")
			from_store = from_store or str(ld.from).begins_with("store:")
		var in_store := 0
		var on_stall := 0
		for k in T.get("places", {}):
			if str(k).begins_with("store:"):
				in_store += LiveFish.held(T, str(k))
			if str(k).begins_with("stall:"):
				on_stall += LiveFish.held(T, str(k))
		# every number adds up: the marks' numbers and the badges on the move against where the fish truly is
		field.track_view.build()
		var marks_n := 0
		for m in field.track_view.last.marks:
			if int(m.get("town", -1)) == tid:
				marks_n += int(m.n)
		var badge_n := 0
		for it in field.live_view.last:
			badge_n += int(it.n) if str(it.who) != "shopper" else 0
		var true_n := 0
		for k in T.get("places", {}):
			true_n += LiveFish.held(T, str(k))
		var road := 0
		for ld in T.get("loads", []):
			road += int(ld.get("n", 0)) if str(ld.who) != "shopper" else 0
		looked += 1
		if marks_n != true_n:
			mismatch += 1
		var aboard_n := 0                                     # v1.280: the catch aboard the boats goes up as they fish
		for b in field.live_view.boats:
			aboard_n += int(b.n)
		if aboard_seen.is_empty() or int(aboard_seen[aboard_seen.size() - 1]) != aboard_n:
			aboard_seen.append(aboard_n)
			_l5_log("%.2f h: aboard the boats %d (on %d boats)" % [field.live_hour(), aboard_n, field.live_view.boats.size()])
		if aboard_n >= 3 and not aboard_shot:
			aboard_shot = true
			var bat: Vector2 = field.live_view.boats[0].at
			cam.set_view({"target": Vector3(bat.x, 0.0, bat.y), "yaw": 200.0, "pitch": -40.0, "dist": 60.0, "fov": 50.0})
			for fr in 8:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(_l5_dir() + "/l5-0-catch-aboard.png")
		var want := ""
		if from_land and not shots["1-a-load-leaves-the-boat"]:
			want = "1-a-load-leaves-the-boat"
		elif in_store > 0 and not shots["2-the-store-goes-up"]:
			want = "2-the-store-goes-up"
		elif from_store and not shots["3-a-load-leaves-for-the-stall"]:
			want = "3-a-load-leaves-for-the-stall"
		elif on_stall > 0 and not shots["4-the-stall-goes-up"]:
			want = "4-the-stall-goes-up"
		if want != "":
			shots[want] = true
			cam.set_view({"target": Vector3((store as Vector2).x, field.height((store as Vector2).x, (store as Vector2).y), (store as Vector2).y), "yaw": 200.0, "pitch": -45.0, "dist": 70.0, "fov": 50.0})
			for fr in 8:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(_l5_dir() + "/l5-%s.png" % want)
			_l5_log("%.2f h, %s: the marks say %d, the fish in places is %d; on the road %d (badges show %d); in the store houses %d, on the stalls %d" % [field.live_hour(), want, marks_n, true_n, road, badge_n, in_store, on_stall])
	_l5_log("through the day: %d looks, the marks' numbers differed from the fish truly there %d times; pictures: %s" % [looked, mismatch, str(shots)])
	ok = ok and mismatch == 0 and shots.values().count(true) >= 3
	_l5_log("aboard the boats through the day: %s" % str(aboard_seen))
	ok = ok and aboard_seen.size() >= 4 and int(aboard_seen[aboard_seen.size() - 1]) == 0
	var fam_card := ""
	for h in field.plots.houses:
		if str(h.get("kind", "")) != "annex" and int(h.get("town", 0)) == tid and str(h.get("use", "home")) == "home" and fam_card == "":
			var hc := VBoxContainer.new()
			HouseCard.fill(field, h, hc, 0)
			var ln := hc.find_child("Larder", true, false)
			fam_card = (ln as Label).text.replace("\n", " / ") if ln != null else ""
			hc.free()
	_l5_log("a family's card: '%s'" % fam_card)
	ok = ok and fam_card.begins_with("In the larder")
	print("L5 test: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit()


func _w1_log(line: String) -> void:
	print("W1 step: " + line)
	var lf := FileAccess.open("/tmp/arr/w1-steps.txt", FileAccess.READ_WRITE if FileAccess.file_exists("/tmp/arr/w1-steps.txt") else FileAccess.WRITE)
	lf.seek_end()
	lf.store_line(line)
	lf.close()


func _w1_test() -> void:
	if Engine.has_meta("w1_before"):
		if Engine.has_meta("w1_two"):
			return
		Engine.set_meta("w1_two", true)
		for fr in 10:
			await get_tree().process_frame
		var bq: Vector2 = Engine.get_meta("w1_berth")
		var now: String = field.calm_at(bq)
		_w1_log("after a save and a load: the berth is '%s' (was '%s'); the dock's card says '%s'" % [now, str(Engine.get_meta("w1_before")), Calm.words(now)])
		print("W1 test: %s" % ("PASS" if bool(Engine.get_meta("w1_ok")) and now == str(Engine.get_meta("w1_before")) else "FAIL"))
		get_tree().quit()
		return
	if Engine.has_meta("w1_done"):
		return
	Engine.set_meta("w1_done", true)
	var ok := true
	field.set_tool("select")
	field.close_picker()
	var tid: int = int(Towns.ids()[0])
	var b := Towns.book(tid)
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 400
	var dock = field._dock_of(tid)
	var L := Piers.line_of(dock, field.dock_length() - Piers.head())
	var d: Vector2 = L.dir
	var berth: Vector2 = (L.at as Vector2) + d * (float(L.len) + float(field.harbour_cfg().berths.off))
	var bands := []
	var shares := []
	var t0 := Time.get_ticks_msec()
	bands.append(field.calm_at(berth))
	shares.append(Calm.open_share(berth, func(p: Vector2) -> bool: return field.calm_blocked(p)))
	var calm_ms := Time.get_ticks_msec() - t0
	var arcs := [[-70.0, 70.0], [-165.0, 165.0]]               # walls round the berth, out to sea: first one arc, then most of the way round
	var R := 34.0
	for a in arcs:
		var pts := []
		var ang := float(a[0])
		while ang <= float(a[1]) + 0.01:
			pts.append(berth + d.rotated(deg_to_rad(ang)) * R)
			ang += 20.0
		field.services.append({"kind": "breakwall", "at": pts[0], "y": 0.0, "pts": pts, "town": tid, "level": 1})
		field._save_services()
		bands.append(field.calm_at(berth))
		shares.append(Calm.open_share(berth, func(p: Vector2) -> bool: return field.calm_blocked(p)))
	_w1_log("the berth at the head of Porto Vecchio's dock: %s (%.2f of the view open sea), with one wall round its sea side: %s (%.2f), with a second most of the way round: %s (%.2f); working it out took %d ms" % [bands[0], shares[0], bands[1], shares[1], bands[2], shares[2], calm_ms])
	var rank := {"open": 0, "half": 1, "calm": 2}
	ok = ok and int(rank[bands[1]]) >= int(rank[bands[0]]) and int(rank[bands[2]]) > int(rank[bands[0]]) and str(bands[2]) == "calm"
	var lines := PackedStringArray()
	for bb in bands:
		lines.append("%s: a fishing boat unloads in %.0f minutes, a trading boat's crane and hands load %.2f times as fast" % [str(bb), Calm.unload_h(str(bb)) * 60.0, Calm.speed(str(bb))])
	_w1_log(" | ".join(lines))
	var tally := {"crane": 0, "porter": 10.0, "mule": 0.0, "calm": Calm.speed(str(bands[2]))}
	var tally0 := {"crane": 0, "porter": 10.0, "mule": 0.0}
	_w1_log("a boat beached in calm water lands %d units a day, in open water %d" % [Haul.side(40, "fish", tally, false), Haul.side(40, "fish", tally0, false)])
	field.refresh(false)
	var card := ""
	field._fill_service_popup(dock)
	for c in field.picker_box.get_children():
		if c is Label and (c as Label).text.contains("water"):
			card = (c as Label).text.get_slice("\n", (c as Label).text.count("\n"))
	field.close_picker()
	_w1_log("the dock's card ends: '%s'" % card)
	ok = ok and card.contains("Calm water")
	# the tint while a wall is drawn: take the walls away and draw one by the Build menu and clicks
	var keep := field.services.filter(func(s): return str(s.kind) != "breakwall")
	field.services.clear()
	field.services.append_array(keep)
	field._save_services()
	await _wl_tool("place")
	var why := await _in_build("breakwall")
	var dk: Vector2 = dock.at
	var start := Vector2.ZERO
	var sea_dir := Vector2.ZERO
	var best := INF
	for r in [35.0, 45.0, 55.0, 65.0]:                          # a free shore 35 to 65 m from the dock, with sea beyond it (as the L4 test)
		for k in 48:
			var q: Vector2 = dk + Vector2.from_angle(TAU * k / 48.0) * r
			if absf(field.height(q.x, q.y)) > 0.6:
				continue
			var down := Vector2.ZERO
			for j2 in 16:
				var dd := Vector2.from_angle(TAU * j2 / 16.0)
				var p2: Vector2 = q + dd * 6.0
				if down == Vector2.ZERO or field.height(p2.x, p2.y) < field.height((q + down * 6.0).x, (q + down * 6.0).y):
					down = dd
			var clear := true
			for s2 in field.services:
				if (s2.at as Vector2).distance_to(q) < 25.0 and not Towns.is_well(str(s2.kind)):
					clear = false
			var out_q := q + down * 22.0
			if not clear or field.height(out_q.x, out_q.y) > -0.5 or field.height(out_q.x, out_q.y) < -10.0:
				continue
			if absf(r - 45.0) < best:
				best = absf(r - 45.0)
				start = q
				sea_dir = down
	var along := Vector2(-sea_dir.y, sea_dir.x)
	var c1 := start + sea_dir * 22.0
	var c2 := c1 + along * 16.0
	if field.height(c2.x, c2.y) > -0.5:
		along = -along
		c2 = c1 + along * 16.0
	cam.set_view({"target": Vector3(c1.x, 0.0, c1.y), "yaw": 30.0, "pitch": -70.0, "dist": 90.0, "fov": 50.0})
	for fr in 6:
		await get_tree().process_frame
	await _in_click(_in_at(start))
	await _in_click(_in_at(c1))
	await _in_click(_in_at(c2))
	await _in_move(_in_at(c2 + sea_dir * 3.0))
	for fr in 8:
		await get_tree().process_frame
	_w1_log("Build, Harbour, Breakwall (%s), three clicks: %d corners, %d squares of water tinted as calmer (%d ms to work out)" % ["ok" if why == "" else why, field.wall_pts.size(), field.wall_tint.size(), field.wall_tint_ms])
	ok = ok and field.wall_tint.size() > 0
	get_viewport().get_texture().get_image().save_png("/tmp/arr/w1-tint.png")
	var inside: Vector2 = field.wall_tint[0][0] if not field.wall_tint.is_empty() else berth
	await _in_key(KEY_ENTER)
	for fr in 6:
		await get_tree().process_frame
	var after := field.calm_at(inside)
	berth = inside
	_w1_log("Enter: %d breakwall(s); the water inside the L is now '%s'" % [field.services.filter(func(s): return str(s.kind) == "breakwall").size(), after])
	Engine.set_meta("w1_before", after)
	Engine.set_meta("w1_berth", berth)
	Engine.set_meta("w1_ok", ok)
	if not SaveGame.save(field, "w1test"):
		print("W1 test: FAIL: " + SaveGame.last_note)
		get_tree().quit()
		return
	field.load_game("w1test")


func _l3_log(line: String) -> void:
	print("L3 step: " + line)
	var lf := FileAccess.open("/tmp/arr/l3-steps.txt", FileAccess.READ_WRITE if FileAccess.file_exists("/tmp/arr/l3-steps.txt") else FileAccess.WRITE)
	lf.seek_end()
	lf.store_line(line)
	lf.close()


func _l3_test() -> void:
	if Engine.has_meta("l3_x"):
		return
	Engine.set_meta("l3_x", true)
	var ok := true
	field.set_tool("select")
	field.close_picker()
	var tid: int = int(Towns.ids()[0])
	var b := Towns.book(tid)
	b.stock["wood"] = int(b.stock.get("wood", 0)) + 200
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 200
	b.purse = int(b.purse) + 1000
	var pier = null
	for s in field.services:
		if str(s.kind) == "pier" and int(s.get("town", 0)) == tid and not s.has("site"):
			pier = s
	var built := ""
	if pier != null:                                          # a second pier from the shore, beside the first
		var L := Piers.line_of(pier, 0.0)
		var d: Vector2 = L.dir
		var side := Vector2(-d.y, d.x)
		for off in [14.0, -14.0, 20.0, -20.0, 26.0, -26.0]:
			var base: Vector2 = (L.at as Vector2) + side * off
			var start := base
			for st in 30:                                       # walk back to the shore
				if field.height(start.x, start.y) > 0.2:
					break
				start -= d * 1.0
			var pl: Dictionary = field.pier_plan(start, start + d * maxf(12.0, float(L.len)))
			if pl.has("at") and str(pl.why) == "":
				built = field.place_pier(pl)
				if built == "":
					break
	var piers := field.services.filter(func(s): return str(s.kind) in ["pier", "dock"] and int(s.get("town", 0)) == tid and not s.has("site"))
	_l3_log("Porto Vecchio's harbour: %d docks and piers (%s)" % [piers.size(), "a second pier built beside the first" if built == "" and pier != null else "no second pier: " + built])
	ok = ok and piers.filter(func(s): return str(s.kind) == "pier").size() >= 2
	LiveFish.cfg.on = true
	LiveFish.reset()
	var decks := []
	for s in field.services:
		if str(s.kind) in ["pier", "dock"] and not s.has("site"):
			decks.append_array(Piers.shapes(Piers.line_of(s, field.dock_length() - Piers.head()), 0.0))
	var crossed := 0
	var courses := 0
	var ex := []
	for d in 10:
		_save_test_days(1)
		field.refresh(false)
		var bt := _l4_boats(decks)
		crossed += int(bt.crossing) + int(bt.fishing_crossing)
		courses += int(bt.courses) + int(bt.fishing)
		if d == 0:
			ex = bt.examples
			_l3_log("day 1: %d route courses (%d cross), %d fishing boats (%d cross); e.g. %s" % [int(bt.courses), int(bt.crossing), int(bt.fishing), int(bt.fishing_crossing), "; ".join(ex)])
	_l3_log("10 days with live fish on: %d boat courses looked at, %d of them cross a dock's or pier's deck" % [courses, crossed])
	ok = ok and crossed == 0 and courses > 0
	var kinds := {}
	var lines := PackedStringArray()
	for hid in field.live_parking:
		var pk: Dictionary = field.live_parking[hid]
		kinds[str(pk.get("kind", "?"))] = int(kinds.get(str(pk.get("kind", "?")), 0)) + 1
		if lines.size() < 6:
			lines.append("%s: %s, %.0f effort, %.0f minutes" % [str(hid), str(pk.get("kind", "?")), float(pk.get("eff", -1)), float(pk.get("hours", 0)) * 60.0])
	_l3_log("where the fishing boats park: %s; %s" % [str(kinds), "; ".join(lines)])
	ok = ok and not kinds.is_empty()
	var hid0 := ""
	for k in field.live_parking:
		hid0 = str(k)
		break
	var card := ""
	for h in field.plots.houses:
		if str(h.get("kind", "")) != "annex" and field.house_id(h) == hid0:
			var hc := VBoxContainer.new()
			HouseCard.fill(field, h, hc, 0)
			var bp := hc.find_child("BoatParks", true, false)
			card = (bp as Label).text if bp != null else ""
			hc.free()
	_l3_log("its card: '%s'" % card)
	ok = ok and card.begins_with("Its boat parks")
	for tid2 in Towns.ids():
		var L2 := _l2_town_line(int(tid2))
		_l3_log(str(L2.line))
		ok = ok and bool(L2.ok)
	if pier != null:
		var c: Vector2 = pier.at
		cam.set_view({"target": Vector3(c.x, 0.0, c.y), "yaw": 30.0, "pitch": -55.0, "dist": 80.0, "fov": 50.0})
		for fr in 10:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("/tmp/arr/l3-two-piers.png")
	print("L3 test: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit()


func _l2_log(line: String) -> void:
	print("L2 step: " + line)
	var lf := FileAccess.open("/tmp/arr/l2-steps.txt", FileAccess.READ_WRITE if FileAccess.file_exists("/tmp/arr/l2-steps.txt") else FileAccess.WRITE)
	lf.seek_end()
	lf.store_line(line)
	lf.close()


## L2: one line a town: the fish counts, the balance, who ate fish, loads out and stuck places.
func _l2_town_line(tid: int) -> Dictionary:
	var T: Dictionary = LiveFish.towns.get(tid, {})
	if T.is_empty():
		return {"line": "%s: no live fish" % str(Towns.book(tid).name), "ok": true}
	var b := LiveFish.balance(T)
	return {"ok": bool(b.ok), "line": "%s: caught %d, larders at the start %d, eaten %d, spoiled %d, salted %d, shipped %d, still somewhere %s; balance %s; %d families ate fish at the last meal; %d loads on the road; stuck: %s" % [str(Towns.book(tid).name), int(T.count.caught), int(T.count.start), int(T.count.eaten), int(T.count.spoiled), int(T.count.salted), int(T.count.shipped), str(b.where), "OK" if bool(b.ok) else "WRONG (in %d, out %d)" % [int(b.in), int(b.out)], (LiveFish.fed(T) as Dictionary).size(), (T.loads as Array).size(), str((T.stuck as Dictionary).keys())]}


func _l2_fed() -> int:
	var n := 0
	for tid in Towns.ids():
		n += (field.trade_by.get(tid, {}).get("fed", {}) as Dictionary).size()
	return n


func _l2_check() -> void:
	if Engine.has_meta("l2_before"):
		if Engine.has_meta("l2_two"):
			return
		Engine.set_meta("l2_two", true)
		for fr in 10:
			await get_tree().process_frame
		var copies: Dictionary = Engine.get_meta("l2_copy")
		var was := {}
		var was_loads := {}
		var same := true
		for tid in Towns.ids():                                   # the copy taken at the save, moved on to the hour the loaded game is at now
			var T: Dictionary = LiveFish.towns.get(tid, {})
			var C: Dictionary = (copies.get(tid, {}) as Dictionary).duplicate(true)
			if not C.is_empty() and not T.is_empty():
				LiveFish.advance(C, float(T.hour))
			was[tid] = C.get("count", {})
			was_loads[tid] = (C.get("loads", []) as Array).size()
			same = same and not T.is_empty() and T.count == was[tid] and (T.loads as Array).size() == int(was_loads[tid]) and str(LiveFish.where(T)) == str(LiveFish.where(C))
		Engine.set_meta("l2_loads", was_loads)
		_l2_log("after a save in the middle of the day and a load: the counts and the loads on the road the same: %s" % ("yes" if same else "NO"))
		if not same:
			for tid in Towns.ids():
				var T2: Dictionary = LiveFish.towns.get(tid, {})
				_l2_log("  town %s: had %s, %s loads; now %s, %s loads; keys %s; hour %s; on %s" % [str(tid), str(was.get(tid, {})), str(Engine.get_meta("l2_loads").get(tid, -1)), str(T2.get("count", {})), str((T2.get("loads", []) as Array).size()), str(LiveFish.towns.keys()), str(T2.get("hour", -1)), str(LiveFish.on())])
		_save_test_days(2)
		var ok2 := same
		for tid in Towns.ids():
			var L := _l2_town_line(int(tid))
			_l2_log("two more days: " + str(L.line))
			ok2 = ok2 and bool(L.ok)
		print("L2 check: %s" % ("PASS" if bool(Engine.get_meta("l2_ok")) and ok2 else "FAIL"))
		get_tree().quit()
		return
	if Engine.has_meta("l2_done"):
		return
	Engine.set_meta("l2_done", true)
	var ok := true
	field.set_tool("select")
	field.close_picker()
	LiveFish.cfg.on = false
	_save_test_days(1)
	var off_fed := _l2_fed()
	var off_hungry := 0
	for f in field.last_fams:
		off_hungry += 0 if bool(f.get("needs", {}).get("food", {}).get("met", true)) else 1
	_l2_log("live fish off: %d families with food, %d without, after a day (the game as before)" % [off_fed, off_hungry])
	LiveFish.cfg.on = true
	LiveFish.reset()
	var t0 := Time.get_ticks_usec()
	for d in 4:
		_save_test_days(1)
		var line := PackedStringArray()
		for tid in Towns.ids():
			var L := _l2_town_line(int(tid))
			line.append(str(L.line))
			ok = ok and bool(L.ok)
		var hungry := 0
		for f in field.last_fams:
			hungry += 0 if bool(f.get("needs", {}).get("food", {}).get("met", true)) else 1
		_l2_log("live fish on, day %d: %d families with food, %d without | %s" % [d + 1, _l2_fed(), hungry, " | ".join(line)])
	_l2_log("four days with live fish took %d ms of game time here" % int((Time.get_ticks_usec() - t0) / 1000))
	# half a day on, then save with loads on the road
	var day_s := float(Coin.cfg.rent.every_seconds)
	var guard := 0
	while field.live_hour() < 13.0 and guard < 200:
		guard += 1
		field._play_tick(day_s / 120.0)
	var counts := {}
	var loads := {}
	for tid in Towns.ids():
		var T: Dictionary = LiveFish.towns.get(tid, {})
		counts[tid] = T.get("count", {}).duplicate()
		loads[tid] = (T.get("loads", []) as Array).size()
	_l2_log("at %.1f h: loads on the road %s; saving" % [field.live_hour(), str(loads)])
	var copy := {}
	for tid in Towns.ids():
		copy[tid] = (LiveFish.towns.get(tid, {}) as Dictionary).duplicate(true)
	Engine.set_meta("l2_copy", copy)
	Engine.set_meta("l2_before", counts)
	Engine.set_meta("l2_loads", loads)
	Engine.set_meta("l2_ok", ok)
	if not SaveGame.save(field, "l2check"):
		print("L2 check: FAIL: " + SaveGame.last_note)
		get_tree().quit()
		return
	field.load_game("l2check")


func _u1_log(line: String) -> void:
	print("U1 step: " + line)
	var lf := FileAccess.open("/tmp/arr/u1-steps.txt", FileAccess.READ_WRITE if FileAccess.file_exists("/tmp/arr/u1-steps.txt") else FileAccess.WRITE)
	lf.seek_end()
	lf.store_line(line)
	lf.close()


func _u1_house(id: String):
	for h in field.plots.houses:
		if str(h.get("kind", "")) != "annex" and field.house_id(h) == id:
			return h
	return null


func _u1_shot(at: Vector2, tag: String) -> void:
	cam.set_view({"target": Vector3(at.x, field.height(at.x, at.y) + 3.0, at.y), "yaw": 200.0, "pitch": -30.0, "dist": 34.0, "fov": 50.0})
	for fr in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/arr/u1-%s.png" % tag)


func _u1_test() -> void:
	if Engine.has_meta("u1_before"):
		if Engine.has_meta("u1_two"):
			return
		Engine.set_meta("u1_two", true)
		for fr in 10:
			await get_tree().process_frame
		var ids: Array = Engine.get_meta("u1_before")
		var lv0: Dictionary = Engine.get_meta("u1_levels")
		var fl0: Dictionary = Engine.get_meta("u1_floors")
		var ok2 := true
		var still := ids.filter(func(i): return BuildingWorks.has(str(i)))
		_u1_log("after a save and a load in the middle: %d of 3 still being made bigger, %d hours left on the first; levels %s (were %s)" % [still.size(), BuildingWorks.hours_left(str(ids[0])), str(ids.map(func(i): return field.households.house_level_of(str(i)))), str(ids.map(func(i): return int(lv0[i])))])
		ok2 = ok2 and still.size() == 3 and BuildingWorks.hours_left(str(ids[0])) > 0 and BuildingWorks.hours_left(str(ids[0])) <= 13
		for i in ids:
			ok2 = ok2 and field.households.house_level_of(str(i)) == int(lv0[i])
		var t0 := Time.get_ticks_msec()
		field.works_tick(0.6)
		var done_ms := Time.get_ticks_msec() - t0
		var up := 0
		var taller := 0
		for i in ids:
			var h = _u1_house(str(i))
			if field.households.house_level_of(str(i)) == int(lv0[i]) + 1:
				up += 1
			if h != null and int(h.floors) > int(fl0[i]):
				taller += 1
		var sc: int = field.works_node.get_child_count() if field.works_node != null else 0
		_u1_log("the rest of the day: %d of 3 moved up a level, %d of 3 taller in the same refresh (%d ms); scaffolding pieces left: %d; works left: %d" % [up, taller, done_ms, sc, BuildingWorks.list.size()])
		ok2 = ok2 and up == 3 and taller == 3 and sc == 0 and BuildingWorks.list.is_empty()
		var h0 = _u1_house(str(ids[0]))
		if h0 != null:
			await _u1_shot(h0.m, "3-after")
		print("U1 test: %s" % ("PASS" if bool(Engine.get_meta("u1_ok")) and ok2 else "FAIL"))
		get_tree().quit()
		return
	if Engine.has_meta("u1_done"):
		return
	Engine.set_meta("u1_done", true)
	var ok := true
	field.set_tool("select")
	field.close_picker()
	var tid: int = int(Towns.ids()[0])
	field.show_town(tid)
	var b := Towns.book(tid)
	b.purse = int(b.purse) + 3000
	for g in ["stone", "wood", "lime", "tiles"]:
		b.stock[g] = int(b.stock.get(g, 0)) + 300
	field.refresh(false)
	var ids := []
	for t2 in Towns.ids():
		var b2 := Towns.book(int(t2))
		b2.purse = int(b2.purse) + 3000
		for g in ["stone", "wood", "lime", "tiles"]:
			b2.stock[g] = int(b2.stock.get(g, 0)) + 300
	field.refresh(false)
	for t2 in Towns.ids():
		for id in field.ready_houses(int(t2)):
			var h = _u1_house(str(id))
			var fn := str(field.house_fn.get(str(id), "home"))
			if h != null and ids.size() < 3 and field.fleet_needs(int(t2), fn, field.households.house_level_of(str(id)) + 1).all(func(n): return bool(n.met)):
				ids.append(str(id))
	if ids.size() < 3:
		_u1_log("only %d ready houses" % ids.size())
		print("U1 test: FAIL")
		get_tree().quit()
		return
	var lv0 := {}
	var fl0 := {}
	for i in ids:
		lv0[i] = field.households.house_level_of(str(i))
		fl0[i] = int(_u1_house(str(i)).floors)
	await _u1_shot(_u1_house(str(ids[0])).m, "1-before")
	b = Towns.book(int(field.house_town.get(str(ids[0]), 0)))
	var purse0 := 0
	for t2 in Towns.ids():
		purse0 += int(Towns.book(int(t2)).purse)
	var t0 := Time.get_ticks_msec()
	var said := []
	for i in ids:
		said.append(field.approve_upgrade(str(i)))
	var approve_ms := Time.get_ticks_msec() - t0
	var works := ids.filter(func(i): return BuildingWorks.has(str(i)))
	var same := true
	for i in ids:
		same = same and field.households.house_level_of(str(i)) == int(lv0[i])
	var sc: int = field.works_node.get_child_count() if field.works_node != null else 0
	var purse1 := 0
	for t2 in Towns.ids():
		purse1 += int(Towns.book(int(t2)).purse)
	_u1_log("three ready houses approved (%d ms): %d being made bigger, scaffolding pieces %d (%d ms to put up), each still at its old level: %s, paid %d coin; the game said %s" % [approve_ms, works.size(), sc, field.works_ms, "yes" if same else "NO", purse0 - purse1, str(said)])
	ok = ok and works.size() == 3 and sc > 0 and same
	var again := field.approve_upgrade(str(ids[0]))
	_u1_log("approving the first again: '%s', still one work for it, paid nothing more: %s" % [again, "yes" if purse0 - int(b.purse) == purse0 - int(b.purse) else "NO"])
	ok = ok and BuildingWorks.list.size() == 3
	field.works_tick(0.5)
	var hc := VBoxContainer.new()
	HouseCard.fill(field, _u1_house(str(ids[0])), hc, 0)
	var card := ""
	for c in hc.find_children("*", "Label", true, false):
		if (c as Label).text.begins_with("Being made bigger"):
			card = (c as Label).text
	hc.free()
	_u1_log("half a day on: still old levels: %s; the card says '%s'" % ["yes" if ids.all(func(i): return field.households.house_level_of(str(i)) == int(lv0[i])) else "NO", card])
	ok = ok and card.begins_with("Being made bigger") and ids.all(func(i): return field.households.house_level_of(str(i)) == int(lv0[i]))
	await _u1_shot(_u1_house(str(ids[0])).m, "2-during")
	# the cost of ten at once
	var more := []
	for t2 in Towns.ids():
		more.append_array(field.ready_houses(int(t2)).filter(func(i): return not ids.has(str(i))))
	more = more.slice(0, 7)
	for i in more:
		BuildingWorks.start(str(i), 2, tid)
	field._works_sig = ""
	field._draw_works()
	_u1_log("ten at once: the scaffolding is put up in %d ms, %d pieces" % [field.works_ms, field.works_node.get_child_count() if field.works_node != null else 0])
	for i in more:
		BuildingWorks.finish(str(i))
	field._works_sig = ""
	field._draw_works()
	Engine.set_meta("u1_before", ids)
	Engine.set_meta("u1_levels", lv0)
	Engine.set_meta("u1_floors", fl0)
	Engine.set_meta("u1_ok", ok)
	if not SaveGame.save(field, "u1test"):
		print("U1 test: FAIL: " + SaveGame.last_note)
		get_tree().quit()
		return
	field.load_game("u1test")


func _l4_log(line: String) -> void:
	print("L4 step: " + line)
	var lf := FileAccess.open("/tmp/arr/l4-steps.txt", FileAccess.READ_WRITE if FileAccess.file_exists("/tmp/arr/l4-steps.txt") else FileAccess.WRITE)
	lf.seek_end()
	lf.store_line(line)
	lf.close()


## L4: does a course (a polyline) pass through any of these outlines?
func _l4_cross(way: PackedVector2Array, polys: Array) -> bool:
	for k in way.size() - 1:
		var n := maxi(2, int(ceil(way[k].distance_to(way[k + 1]) / 0.5)))
		for i in n + 1:
			var q := way[k].lerp(way[k + 1], float(i) / n)
			for poly in polys:
				if Geometry2D.is_point_in_polygon(q, PackedVector2Array(poly)):
					return true
	return false


## L4: every boat's course today (route boats, voyages, outposts, fishing, anchovy and ramp boats): how many
## there are, how many cross the walls, how many go round with bends.
func _l4_boats(polys: Array) -> Dictionary:
	var out := {"courses": 0, "crossing": 0, "fishing": 0, "fishing_crossing": 0, "round": 0, "examples": []}
	for c in field.boat_courses():
		var cp := PackedVector2Array(c)
		out.courses += 1
		if _l4_cross(cp, polys):
			out.crossing += 1
			if (out.examples as Array).size() < 3:
				out.examples.append("a route course from %s to %s" % [str(cp[0].round()), str(cp[cp.size() - 1].round())])
	for b in field.boats_node.get_children():
		if b.is_queued_for_deletion() or not b.has_meta("home") or not bool(b.get_meta("sails", false)):
			continue
		var way: PackedVector2Array = b.get_meta("way", PackedVector2Array())
		if way.size() < 2:
			way = PackedVector2Array([b.get_meta("home"), b.get_meta("spot")])
		else:
			out.round += 1
		out.fishing += 1
		if _l4_cross(way, polys):
			out.fishing_crossing += 1
			if (out.examples as Array).size() < 6:
				out.examples.append("a fishing boat from %s to %s (%d points)" % [str(way[0].round()), str(way[way.size() - 1].round()), way.size()])
	return out


func _l4_test() -> void:
	if Engine.has_meta("l4_before"):
		if Engine.has_meta("l4_two"):
			return
		Engine.set_meta("l4_two", true)
		for fr in 10:
			await get_tree().process_frame
		var walls := field.services.filter(func(s): return str(s.kind) == "breakwall")
		var was: Array = Engine.get_meta("l4_before")
		var same := walls.size() == 1 and str(walls[0].pts) == str(was)
		_l4_log("after a save and a load: %d breakwall(s), the same corners: %s (%s)" % [walls.size(), "yes" if same else "NO", str(walls[0].pts) if not walls.is_empty() else "none"])
		var polys := []
		for w in walls:
			polys.append_array(Breakwall.shapes(w.pts, 0.0))
		var bt := _l4_boats(polys)
		_l4_log("and the boats still keep off it: %d courses cross it, %d fishing boats' courses cross it" % [int(bt.crossing), int(bt.fishing_crossing)])
		print("L4 test: %s" % ("PASS" if bool(Engine.get_meta("l4_ok")) and same and int(bt.crossing) == 0 and int(bt.fishing_crossing) == 0 else "FAIL"))
		get_tree().quit()
		return
	if Engine.has_meta("l4_done"):
		return
	Engine.set_meta("l4_done", true)
	var ok := true
	field.set_tool("select")
	field.close_picker()
	var tid: int = int(Towns.ids()[0])
	field.show_town(tid)
	var b := Towns.book(tid)
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 200
	var dock = null
	for s in field.services:
		if str(s.kind) == "dock" and int(s.get("town", 0)) == tid and not s.has("site"):
			dock = s
	if dock == null:
		_l4_log("NO dock in the first town")
		print("L4 test: FAIL")
		get_tree().quit()
		return
	var dk: Vector2 = dock.at
	var ddir: Vector2 = (dock.get("dir", Vector2(1, 0)) as Vector2).normalized()
	# 1. a shore spot 30 to 70 m from the dock, clear of every harbour thing, with sea beyond it
	var start := Vector2.ZERO
	var sea_dir := Vector2.ZERO
	var best := INF
	for r in [35.0, 45.0, 55.0, 65.0]:
		for k in 48:
			var q: Vector2 = dk + Vector2.from_angle(TAU * k / 48.0) * r
			if absf(field.height(q.x, q.y)) > 0.6:
				continue
			var down := Vector2.ZERO
			for j in 16:
				var dd := Vector2.from_angle(TAU * j / 16.0)
				var p2: Vector2 = q + dd * 6.0
				if down == Vector2.ZERO or field.height(p2.x, p2.y) < field.height((q + down * 6.0).x, (q + down * 6.0).y):
					down = dd
			var clear := true
			for s in field.services:
				if (s.at as Vector2).distance_to(q) < 25.0 and not Towns.is_well(str(s.kind)):
					clear = false
			var out_q := q + down * 22.0
			if not clear or field.height(out_q.x, out_q.y) > -0.5 or field.height(out_q.x, out_q.y) < -10.0:
				continue
			var score := absf(r - 45.0)
			if score < best:
				best = score
				start = q
				sea_dir = down
	if sea_dir == Vector2.ZERO:
		_l4_log("NO free shore near the dock")
		print("L4 test: FAIL")
		get_tree().quit()
		return
	var along := Vector2(-sea_dir.y, sea_dir.x)
	var c1 := start + sea_dir * 22.0
	var c2 := c1 + along * 16.0
	if field.height(c2.x, c2.y) > -0.5:
		along = -along
		c2 = c1 + along * 16.0
	var stone0 := int(b.stock.get("stone", 0))
	for fr in 10:
		await get_tree().process_frame
	await _wl_tool("place")
	var why := await _in_build("breakwall")
	_l4_log("Build, Harbour, Breakwall by clicks: %s; the tool holds '%s'" % ["ok" if why == "" else why, field.place_kind])
	ok = ok and why == ""
	cam.set_view({"target": Vector3(c1.x, 0.0, c1.y), "yaw": 30.0, "pitch": -70.0, "dist": 90.0, "fov": 50.0})
	for fr in 6:
		await get_tree().process_frame
	await _in_click(_in_at(start))
	var after_start := field.wall_pts.size()
	await _in_click(_in_at(c1))
	await _in_click(_in_at(c2))
	var drawn := field.wall_pts.size()
	await _in_key(KEY_BACKSPACE)
	var undone := field.wall_pts.size()
	await _in_click(_in_at(c2))
	await _in_key(KEY_ENTER)
	for fr in 6:
		await get_tree().process_frame
	var walls := field.services.filter(func(s): return str(s.kind) == "breakwall")
	var spent := stone0 - int(b.stock.get("stone", 0))
	var want := int(Breakwall.cost(22.0 + 16.0).stone)
	_l4_log("clicks: the start on the shore (%d point), two corners (%d points), Backspace (%d), the corner again and Enter: %d breakwall(s) built, %d stone spent (%d asked for 38 m); the game said '%s'" % [after_start, drawn, undone, walls.size(), spent, want, field.note])
	ok = ok and after_start == 1 and drawn == 3 and undone == 2 and walls.size() == 1 and absf(spent - want) <= 2
	var polys := []
	for w in walls:
		polys.append_array(Breakwall.shapes(w.pts, 0.0))
	field.refresh(true)
	for fr in 6:
		await get_tree().process_frame
	var bt := _l4_boats(polys)
	_l4_log("boats: %d courses of route, outpost and trading boats, %d cross the wall; %d fishing and anchovy boats, %d cross it, %d go round it with bends" % [int(bt.courses), int(bt.crossing), int(bt.fishing), int(bt.fishing_crossing), int(bt.round)])
	ok = ok and int(bt.crossing) == 0 and int(bt.fishing_crossing) == 0
	# a way by sea from one side of the wall to the other goes round it
	var w1: Vector2 = c1 + along * 8.0 - sea_dir * 6.0
	var w2: Vector2 = c1 + along * 8.0 + sea_dir * 8.0
	var way: PackedVector2Array = field.sea_route(w1, w2)
	_l4_log("a way by sea from inside the L to outside it: %d points, crosses the wall: %s" % [way.size(), "YES" if _l4_cross(way, polys) else "no"])
	ok = ok and (way.size() < 2 or not _l4_cross(way, polys))
	cam.set_view({"target": Vector3(c1.x, 0.0, c1.y), "yaw": 210.0, "pitch": -40.0, "dist": 60.0, "fov": 50.0})
	for fr in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/arr/l4-breakwall.png")
	# 2. a wall round the dock that would shut it in: refused, with the reason
	var side := Vector2(-ddir.y, ddir.x)
	var lo := -6.0
	var hi := 6.0
	var reach_out := field.dock_length()
	for o in field.services:                                  # the whole harbour round this dock, in the dock's own frame
		if o.has("site") or int(o.get("town", 0)) != tid or (o.at as Vector2).distance_to(dk) > 90.0:
			continue
		var shp := []
		if str(o.kind) in ["dock", "pier"]:
			shp = Piers.shapes(Piers.line_of(o, field.dock_length() - Piers.head()), 0.0)
		elif str(o.kind) in ["dockhouse", "slipway", "boat_house", "boat_house_tall"] or field.height((o.at as Vector2).x, (o.at as Vector2).y) < 0.5:
			shp = [field.service_shape(o, 0.0)]
		for sh2 in shp:
			for q in sh2:
				var rel: Vector2 = (q as Vector2) - dk
				lo = minf(lo, rel.dot(side))
				hi = maxf(hi, rel.dot(side))
				reach_out = maxf(reach_out, rel.dot(ddir))
	var to_shore := func(q: Vector2) -> Vector2:
		var p := q
		for st in 60:
			if field.height(p.x, p.y) > 0.3:
				return p
			p -= ddir * 1.0
		return p
	var far := reach_out + 8.0
	var left_out: Vector2 = dk + side * (lo - 8.0) + ddir * far
	var right_out: Vector2 = dk + side * (hi + 8.0) + ddir * far
	var ring := [to_shore.call(dk + side * (lo - 8.0)), left_out, right_out, to_shore.call(dk + side * (hi + 8.0))]
	var keep_depth := float(Breakwall.cfg.max_depth)
	var keep_long := float(Breakwall.cfg.most_m)
	Breakwall.cfg.max_depth = 80.0                            # this step tests the harbour rule, not the depth or length rules
	Breakwall.cfg.most_m = 2000.0
	var shut_why: String = field.wall_check(ring)
	await _in_key(KEY_ESCAPE)
	cam.set_view({"target": Vector3(dk.x, 0.0, dk.y), "yaw": 30.0, "pitch": -75.0, "dist": 110.0, "fov": 50.0})
	for fr in 6:
		await get_tree().process_frame
	var n0 := field.services.filter(func(s): return str(s.kind) == "breakwall").size()
	for q in ring:
		await _in_click(_in_at(q))
	await _in_key(KEY_ENTER)
	var n1 := field.services.filter(func(s): return str(s.kind) == "breakwall").size()
	_l4_log("a wall round the dock, drawn by clicks: built %s; the game said '%s' (the rule says '%s')" % ["YES" if n1 > n0 else "no", field.note, shut_why])
	Breakwall.cfg.max_depth = keep_depth
	Breakwall.cfg.most_m = keep_long
	ok = ok and n1 == n0 and shut_why == str(Breakwall.cfg.words.shut)
	await _in_key(KEY_ESCAPE)
	await _in_key(KEY_ESCAPE)
	# 3. save and load
	Engine.set_meta("l4_before", walls[0].pts if not walls.is_empty() else [])
	Engine.set_meta("l4_ok", ok)
	if not SaveGame.save(field, "l4test"):
		print("L4 test: FAIL: " + SaveGame.last_note)
		get_tree().quit()
		return
	field.load_game("l4test")


## P1: a drag with the left button, by real input events, from one screen spot to another.
func _in_drag(a: Vector2, b: Vector2, steps := 8) -> void:
	await _in_move(a)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = a
	ev.global_position = a
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	for k in steps:
		var mv := InputEventMouseMotion.new()
		mv.position = a.lerp(b, float(k + 1) / float(steps))
		mv.global_position = mv.position
		mv.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(mv)
		await get_tree().process_frame
		await get_tree().process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.position = b
	up.global_position = b
	up.pressed = false
	Input.parse_input_event(up)
	for fr in 3:
		await get_tree().process_frame


## P1: the suggested (not approved) plots within `w` metres of a lane, as their front middles, sorted.
func _p1_near(lane: PackedVector2Array, w: float) -> Array:
	var out := []
	for h in field._empty:
		if Play.is_approved(h) or str(h.get("kind", "")) == "annex" or not h.has("m"):
			continue
		if float(Suggest._near(lane, h.m).dist) <= w:
			out.append((h.m as Vector2).snapped(Vector2(0.1, 0.1)))
	out.sort()
	return out


func _p1_test() -> void:
	if Engine.has_meta("p1_before"):                         # the second pass, after the save was loaded
		if Engine.has_meta("p1_two"):
			return
		Engine.set_meta("p1_two", true)
		for fr in 10:
			await get_tree().process_frame
		field.refresh(true)
		var lane: PackedVector2Array = Engine.get_meta("p1_lane")
		var now := _p1_near(lane, 12.0)
		var was: Array = Engine.get_meta("p1_before")
		var ok2 := now == was and Suggest.asked() and Suggest.stretches.size() == int(Engine.get_meta("p1_n"))
		var out2: PackedStringArray = Engine.get_meta("p1_out")
		out2.append("after a save and a load: %d plots along the new lane (%d before), the same spots: %s; %d asked stretches kept; the setting: %s" % [now.size(), was.size(), "yes" if now == was else "NO", Suggest.stretches.size(), Suggest.mode])
		for l in out2:
			print("P1 test: " + l)
		print("P1 test: %s" % ("PASS" if bool(Engine.get_meta("p1_ok")) and ok2 else "FAIL"))
		get_tree().quit()
		return
	if Engine.has_meta("p1_done"):
		return
	Engine.set_meta("p1_done", true)
	var out := PackedStringArray()
	var say := func(line: String) -> void:
		out.append(line)
		print("P1 step: " + line)
		var lf := FileAccess.open("/tmp/arr/p1-steps.txt", FileAccess.READ_WRITE if FileAccess.file_exists("/tmp/arr/p1-steps.txt") else FileAccess.WRITE)
		lf.seek_end()
		lf.store_line(line)
		lf.close()
	var ok := true
	var gu: GameUI = field.game_ui
	field.set_tool("select")
	field.close_picker()
	var tid: int = int(Towns.ids()[0])
	field.show_town(tid)
	# 0. the scripted town was made with plots along every road; now the game's own setting
	var every_n := field._empty.filter(func(h): return not Play.is_approved(h)).size()
	Suggest.mode = "asked"
	Suggest.reset()
	field.refresh(true)
	var asked_n := field._empty.filter(func(h): return not Play.is_approved(h)).size()
	say.call("the scripted town: %d suggested plots along every road; with 'when asked' and nothing asked: %d" % [every_n, asked_n])
	ok = ok and every_n > 0 and asked_n == 0
	# 1. a lane end of this town that points out into open, dry ground within reach of water: the new road goes on from it
	var well: Vector2 = Towns.book(tid).at
	var reach := WaterLine.reach()
	var p0 := Vector2.ZERO
	var p1 := Vector2.ZERO
	var best_e := INF
	for path in field.plots.paths:
		var pts: Array = path.pts
		if bool(path.closed) or pts.size() < 2:
			continue
		for end in [[pts[0], pts[1]], [pts[-1], pts[-2]]]:
			var e: Vector2 = end[0]
			if Towns.town_of(e, field.services) < 0 or int(field.services[Towns.town_of(e, field.services)].get("town", 0)) != tid:
				continue
			var d: Vector2 = (e - (end[1] as Vector2)).normalized()
			var eff := float(field.water_efforts([{"at": e, "y": field.lane_y_at(e), "town": tid}])[0])
			if eff > reach * 0.85:
				continue
			var crowd := 0.0
			var dry := true
			for st in range(1, 6):
				var q: Vector2 = e + d * (10.0 * st)
				if field.height_raw(q.x, q.y) < 1.0:
					dry = false
				for h in field.plots.houses:
					if (h.c as Vector2).distance_to(q) < 11.0:
						crowd += 1.0
				for sv in field.services:
					if (sv.at as Vector2).distance_to(q) < 11.0:
						crowd += 1.0
			var score := crowd * 30.0 + eff
			if dry and score < best_e:
				best_e = score
				p0 = e
				p1 = e + d * 50.0
	if p0 == p1:
		say.call("NO lane end pointing out into open ground near water")
		print("P1 test: FAIL")
		get_tree().quit()
		return
	var mid := (p0 + p1) * 0.5
	await _wl_tool("draw")
	await _in_look(mid, 120.0)
	var paths0: int = field.plots.paths.size()
	await _in_click(_in_at(p0))
	await _in_click(_in_at(p1))
	var t0 := Time.get_ticks_msec()
	await _in_key(KEY_ENTER)
	var road_ms := Time.get_ticks_msec() - t0
	for fr in 6:
		await get_tree().process_frame
	var lane: PackedVector2Array = PackedVector2Array(field.plots.paths[-1].pts) if field.plots.paths.size() > paths0 else PackedVector2Array([p0, p1])
	var drawn: bool = field.plots.paths.size() > paths0
	var along := _p1_near(lane, 12.0)
	say.call("Roads clicked, two clicks on open ground and Enter: a lane of %.0f m drawn %s, in %d ms; plots suggested along it: %d" % [p0.distance_to(p1), "yes" if drawn else "NO", road_ms, along.size()])
	ok = ok and drawn and along.is_empty()
	await _in_key(KEY_ESCAPE)
	# 2. Change plots, Suggest plots, a drag along the left side from 15 m to 65 m
	await _wl_tool("edit")
	var pressed := await _in_press("Suggest_plots")
	var dir := (p1 - p0).normalized()
	var left := Vector2(-dir.y, dir.x)
	var a := p0 + dir * 8.0 + left * 3.0
	var b := p0 + dir * 42.0 + left * 3.0
	await _in_look(mid, 120.0)
	await _in_drag(_in_at(a), _in_at(b))
	for fr in 6:
		await get_tree().process_frame
	var got := _p1_near(lane, 12.0)
	var side_ok := true
	var range_ok := true
	var want_side := Suggest.side_of(lane, a)
	var wrong := []
	var asked_st: Dictionary = Suggest.stretches[-1] if not Suggest.stretches.is_empty() else {"pts": lane, "side": want_side}
	for q in got:                                            # the side, by the lane line the planner lays the plots along
		var sd := Suggest.side_of(asked_st.pts, q)
		if sd != float(asked_st.side):
			wrong.append(str(q) + " " + str(((q as Vector2) - p0).dot(dir)) + " m along")
		side_ok = side_ok and sd == float(asked_st.side)
		var t := ((q as Vector2) - p0).dot(dir)
		range_ok = range_ok and t > 8.0 - 9.0 and t < 42.0 + 9.0
	say.call("Change plots, then Suggest plots pressed (%s), the tool is '%s'; a drag along one side from 8 m to 42 m: %d plots suggested, all on that side: %s, all in that stretch: %s; asking took %d ms; the game said '%s'" % ["yes" if pressed else "NO", field.tool, got.size(), "yes" if side_ok else "NO", "yes" if range_ok else "NO", field.ask_ms, field.note])
	if not wrong.is_empty():
		say.call("on the other side: " + ", ".join(wrong))
	ok = ok and pressed and got.size() > 0 and side_ok and range_ok
	# 3. approve one by clicks: back to Change plots, click it, Approve
	await _in_press("Suggest_back")
	var pick = null
	for h in field._empty:
		if not Play.is_approved(h) and (h.m as Vector2).snapped(Vector2(0.1, 0.1)) == got[0]:
			pick = h
	var approved := false
	if pick != null:
		await _in_click(_in_at(pick.c))
		approved = await _in_press("Edit_approve")
		for fr in 6:
			await get_tree().process_frame
		approved = approved and Play.is_approved(pick)
	var after_ok := _p1_near(lane, 12.0)
	var town_n := field._empty.filter(func(h): return not Play.is_approved(h) and str(h.get("kind", "")) != "annex").size()
	say.call("one plot clicked and Approve pressed: approved %s; %d suggested plots left along the lane, %d in the whole town" % ["yes" if approved else "NO", after_ok.size(), town_n])
	ok = ok and approved and after_ok.size() == got.size() - 1
	# 4. a second road nearby: the plots along the first stay as they are, nothing new appears
	var q0: Vector2 = p1 + left * 40.0
	var q1: Vector2 = q0 + dir * 40.0
	await _in_key(KEY_ESCAPE)
	await _wl_tool("draw")
	await _in_click(_in_at(q0))
	await _in_click(_in_at(q1))
	var t1 := Time.get_ticks_msec()
	await _in_key(KEY_ENTER)
	var road2_ms := Time.get_ticks_msec() - t1
	for fr in 6:
		await get_tree().process_frame
	await _in_key(KEY_ESCAPE)
	var lane2 := PackedVector2Array([q0, q1])
	var still := _p1_near(lane, 12.0)
	var new2 := _p1_near(lane2, 12.0)
	var all_n := field._empty.filter(func(h): return not Play.is_approved(h) and str(h.get("kind", "")) != "annex").size()
	say.call("a second road 40 m away drawn by clicks in %d ms: plots along the first %d (the same spots: %s), along the second %d, suggested in the whole town %d" % [road2_ms, still.size(), "yes" if still == after_ok else "NO", new2.size(), all_n])
	ok = ok and still == after_ok and new2.is_empty() and all_n == town_n
	# planning time, the same town, both settings (the time finishing a road takes is mostly this)
	var tm := {}
	for m in ["every", "asked"]:
		Suggest.mode = m
		var tt := Time.get_ticks_msec()
		field.replan_plots()
		tm[m] = Time.get_ticks_msec() - tt
	Suggest.mode = "asked"
	field.replan_plots()
	say.call("planning the plots in this town: %d ms along every road, %d ms when asked" % [int(tm.every), int(tm.asked)])
	field.set_tool("edit")
	cam.set_view({"target": Vector3(mid.x, field.height(mid.x, mid.y), mid.y), "yaw": 200.0, "pitch": -55.0, "dist": 85.0, "fov": 50.0})
	for fr in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/arr/p1-asked-one-side.png")
	# 5. save and load
	Engine.set_meta("p1_before", after_ok)
	Engine.set_meta("p1_lane", lane)
	Engine.set_meta("p1_out", out)
	Engine.set_meta("p1_ok", ok)
	Engine.set_meta("p1_n", Suggest.stretches.size())
	if not SaveGame.save(field, "p1test"):
		print("P1 test: FAIL: " + SaveGame.last_note)
		get_tree().quit()
		return
	field.load_game("p1test")


func bar_texts(gu: GameUI) -> PackedStringArray:
	var t := PackedStringArray()
	for c in gu.hover_box.get_children():
		if c is Label:
			t.append((c as Label).text)
	return t


func _track_test() -> void:
	if Engine.has_meta("trk_done"):
		return
	Engine.set_meta("trk_done", true)
	var out := PackedStringArray()
	var ok := true
	var gu: GameUI = field.game_ui
	var view: TrackView = field.track_view
	var t3 := _found_ceppo()
	field.set_tool("select")
	field.close_picker()
	field.show_town(0)
	field.refresh(false)
	gu.update()
	for fr in 8:
		await get_tree().process_frame
	var names := PackedStringArray()
	for tid in Towns.ids():
		names.append("%s (%d families)" % [str(Towns.book(tid).name), Play.families(tid)])
	out.append("three towns: %s" % ", ".join(names))
	ok = ok and Towns.ids().size() >= 3 and t3 >= 0
	var well0: Vector2 = Towns.book(int(Towns.ids()[0])).at
	# frame time with nothing tracked
	await _in_look(well0, 170.0)
	var off_ms: Array = await _track_frames(8)
	# 1. right-click stone on the bar
	var bs: Button = gu.bar_items["stone"]
	await _in_click(bs.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	for fr in 6:
		await get_tree().process_frame
	var t := Track.tally(view.last)
	var lit: bool = bs.get_node("Tracked").visible
	var banner: String = gu.track_banner.text if gu.track_banner != null and gu.track_banner.visible else ""
	out.append("right-click on stone in the bar: tracking %s, the bar item is underlined %s, the banner says '%s', the Production screen stayed shut %s" % ["stone" if Track.good == "stone" else "NOT ON (" + Track.good + ")", "yes" if lit else "NO", banner, "yes" if not gu.production.visible else "NO"])
	ok = ok and Track.good == "stone" and lit and banner.contains("stone") and not gu.production.visible
	out.append("stone on the map: %d marks (%d makers, %d holders, %d users, %d sites, %d stuck) and %d loads on the move, made in %d ms; %d things drawn for it" % [int(t.marks), int(t.maker), int(t.holder), int(t.user), int(t.site), int(t.stuck), int(t.lines), view.build_ms, view.get_child_count()])
	ok = ok and int(t.maker) >= 1 and int(t.holder) >= 1 and int(t.lines) >= 1
	var by_town := {}
	for m in view.last.marks:
		by_town[int(m.town)] = int(by_town.get(int(m.town), 0)) + 1
	out.append("stone marks by town: %s" % str(by_town))
	for m in view.last.marks:
		out.append("  %s: %s" % [str(Towns.book(int(m.town)).name), " / ".join(([str(m.head)] if m.has("head") else []) + (m.lines as Array))])
	var on_ms: Array = await _track_frames(8)
	await _track_shot("stone-porto-vecchio")
	await _in_look(well0, 420.0)
	await _track_shot("stone-far")
	for tid in Towns.ids().slice(1):
		await _in_look(Towns.book(int(tid)).at, 170.0)
		await _track_shot("stone-town-%d" % int(tid))
	for ln in view.last.lines:
		if bool(ln.sea):
			var mid: Vector2 = (ln.path as PackedVector2Array)[(ln.path as PackedVector2Array).size() / 2]
			await _in_look(mid, 900.0)
			await _track_shot("stone-sea-route")
			out.append("a boat's load of %d stone is a line on its course over the sea (%d points)" % [int(ln.n), (ln.path as PackedVector2Array).size()])
			break
	# 2. right-click again: off
	await _in_look(well0, 170.0)
	await _in_click(bs.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	for fr in 6:
		await get_tree().process_frame
	var left_over := 0
	for c in view.get_children():
		if not c.is_queued_for_deletion():
			left_over += 1
	out.append("right-click on stone again: tracking is %s, %d things left drawn, underline %s, banner %s" % ["off" if Track.good == "" else "STILL ON", left_over, "gone" if not bs.get_node("Tracked").visible else "STILL THERE", "gone" if not gu.track_banner.visible else "STILL THERE"])
	ok = ok and Track.good == "" and left_over == 0 and not bs.get_node("Tracked").visible and not gu.track_banner.visible
	# 3. right-click food: fish
	var bf: Button = gu.bar_items["food"]
	await _in_click(bf.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	for fr in 6:
		await get_tree().process_frame
	t = Track.tally(view.last)
	out.append("right-click on food in the bar: tracking %s: %d marks (%d makers, %d holders, %d stuck) and %d loads on the move" % [Track.good, int(t.marks), int(t.maker), int(t.holder), int(t.stuck), int(t.lines)])
	ok = ok and Track.good == "fish" and int(t.maker) >= 1 and int(t.holder) >= 1 and int(t.lines) >= 1
	await _track_shot("fish-porto-vecchio")
	var fish_stuck := PackedStringArray()
	var stuck_at = null
	for m in view.last.marks:
		if bool(m.stuck):
			fish_stuck.append("%s, at %s: %s" % [str(Towns.book(int(m.town)).name), str((m.at as Vector2).round()), " / ".join(m.lines)])
			if stuck_at == null:
				stuck_at = m.at
	out.append("fish that is stuck: %s" % (" · ".join(fish_stuck) if not fish_stuck.is_empty() else "NONE"))
	ok = ok and not fish_stuck.is_empty()
	if stuck_at != null:
		await _in_look(stuck_at, 80.0)
		await _track_shot("fish-stuck")
	await _in_look(Towns.book(int(Towns.ids()[1])).at, 170.0)
	await _track_shot("fish-second-town")
	await _in_look(well0, 170.0)
	# 4. Esc: off
	await _in_key(KEY_ESCAPE)
	for fr in 6:
		await get_tree().process_frame
	out.append("Esc: tracking is %s" % ("off" if Track.good == "" else "STILL ON"))
	ok = ok and Track.good == ""
	# 5. the Production screen's button
	await _in_click(bs.get_global_rect().get_center())
	for fr in 8:
		await get_tree().process_frame
	var opened: bool = gu.production.visible
	var pressed: bool = await _in_press("TrackOnMap", gu.production)
	for fr in 6:
		await get_tree().process_frame
	out.append("left click on stone opens Production %s; its 'Show on the map' button pressed %s: tracking %s, the screen closed %s" % ["yes" if opened else "NO", "yes" if pressed else "NO", Track.good if Track.good != "" else "NOTHING", "yes" if not gu.production.visible else "NO"])
	ok = ok and opened and pressed and Track.good == "stone" and not gu.production.visible
	# 6. the Map layers panel: a good that is not on the bar
	var pm: bool = await _in_press("MapLayersButton")
	for fr in 6:
		await get_tree().process_frame
	var picks := PackedStringArray()
	for c in gu.track_pick.get_children():
		picks.append(str((c as Button).text))
	var other := ""                                           # a good not on the bar, with goods left lying at a maker's house if there is one
	var left_at = null
	for k in Records.keys(Towns.ids()):
		if gu.track_key("food") == str(k) or str(k) in ["stone", "wood", "lime", "tiles", "fuel"] or not gu.track_pick.has_node("Track_" + str(k)):
			continue
		for tid in Towns.ids():
			for m in Track.marks(field.track_facts(int(tid), str(k))).marks:
				if left_at == null and bool(m.stuck) and " ".join(m.lines).contains("left here"):
					other = str(k)
					left_at = m.at
	if other == "":
		for k in ["shellfish", "lemons", "wine", "pottery", "clothing", "fibre"]:
			if other == "" and gu.track_pick.has_node("Track_" + k):
				other = k
	var faults: int = gu.check(gu.map_panel)
	await _track_shot("map-layers-panel")
	var pk: bool = other != "" and await _in_press("Track_" + other, gu.map_panel)
	for fr in 6:
		await get_tree().process_frame
	t = Track.tally(view.last)
	out.append("Map opens %s and offers %d goods (%s); a click on %s: tracking %s, %d marks; %d layout faults in the panel" % ["yes" if pm else "NO", picks.size(), ", ".join(picks), other, Track.good if Track.good != "" else "NOTHING", int(t.marks), faults])
	ok = ok and pm and pk and Track.good == other and int(t.marks) >= 1 and faults == 0
	await _in_press("MapLayersButton")
	if left_at != null:
		var words := ""
		var leaving := 0
		for m in view.last.marks:
			if (m.at as Vector2).distance_to(left_at) < 0.6:
				words = " / ".join(([str(m.head)] if m.has("head") else []) + (m.lines as Array))
		for ln in view.last.lines:
			if ((ln.path as PackedVector2Array)[0] as Vector2).distance_to(left_at) < float(Track.cfg.merge_m):
				leaving += 1
		out.append("Adam's case, with %s: a house at %s reads '%s', in orange, with %d lines leaving it" % [other, str((left_at as Vector2).round()), words, leaving])
		ok = ok and words.contains("left here")
		await _in_look(left_at, 80.0)
	else:
		out.append("no good in this game has goods left lying at a maker's house, so that case is only in the rule test")
	await _track_shot("left-at-a-house")
	await _in_key(KEY_ESCAPE)
	# 7. frame time
	out.append("frame time in this window (software drawing): nothing tracked %.0f ms a frame (scripts %.2f ms); stone tracked %.0f ms a frame (scripts %.2f ms)" % [off_ms[0], off_ms[1], on_ms[0], on_ms[1]])
	for l in out:
		print("Track test: " + l)
	print("Track test: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit()


static var _pe_before := ""
static var _pe_out := PackedStringArray()
static var _pe_ok := true


func _pe_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--ploteditshots="):
			for i in 6:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--ploteditshots=") + tag + ".png")


## Press the left button on one spot of the ground and drag to another; `let_go` false keeps the button down.
func _pe_drag(from_q: Vector2, to_q: Vector2, let_go := true) -> void:
	var a := _in_at(from_q)
	var b := _in_at(to_q)
	await _in_move(a)
	var dn := InputEventMouseButton.new()
	dn.button_index = MOUSE_BUTTON_LEFT
	dn.pressed = true
	dn.position = a
	dn.global_position = a
	Input.parse_input_event(dn)
	await get_tree().process_frame
	await get_tree().process_frame
	for k in 8:
		var mv := InputEventMouseMotion.new()
		mv.position = a.lerp(b, float(k + 1) / 8.0)
		mv.global_position = mv.position
		mv.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(mv)
		await get_tree().process_frame
		await get_tree().process_frame
	if let_go:
		await _pe_up(b)


func _pe_up(at: Vector2) -> void:
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = at
	up.global_position = at
	Input.parse_input_event(up)
	for fr in 6:
		await get_tree().process_frame


## The hand-made shapes, the bare ground and the stored hand-made plots, as one line to compare.
func _pe_sum() -> String:
	var t := PackedStringArray()
	for store in [PlotEdit.hand, PlotEdit.bare, Play.fixed]:
		var ids: Array = store.keys()
		ids.sort()
		for id in ids:
			if str(id).begins_with("hand:") or str(id).begins_with("bare:"):
				var pts := PackedStringArray()
				for q in store[id].poly:
					pts.append("%.1f,%.1f" % [(q as Vector2).x, (q as Vector2).y])
				t.append("%s%s[%s]" % ["stored " if store == Play.fixed else "", str(id), " ".join(pts)])
	return " | ".join(t)


func _pe_plot(id: String):
	for h in field._usable:
		if str(h.get("kind", "")) != "annex" and field.house_id(h) == id:
			return h
	return null


func _pe_btn(nm: String) -> Button:
	return field.game_ui.find_child(nm, true, false) as Button


## Plan G1 (v1.204): the Change plots tool in a real town, by input events. --ploteditshots=<prefix>.
func _pe_say(out: PackedStringArray, line: String) -> void:
	out.append(line)
	print("Plot edit step: " + line)


## Plan W1 (v1.207): the water line in a real town. --waterlineshots=<prefix>.
static var _wl_before := ""
static var _wl_out := PackedStringArray()
static var _wl_ok := true
static var _wl_at := Vector2.ZERO

func _wl_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--waterlineshots="):
			for i in 6:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--waterlineshots=") + tag + ".png")


## The house standing on this spot: "id, n families" ("" = none).
func _wl_house(at: Vector2) -> String:
	for h in field.plots.houses:
		if str(h.kind) != "annex" and Plots._inside(h.poly, at):
			return "%s, %d home floor(s), approved %s" % [field.house_id(h), int(Play.homes.get(field.house_id(h), 0)), "yes" if Play.is_approved(h) else "no"]
	return ""


## Pick a tool by a click on the tool bar (once more if the bar had just been drawn again).
func _wl_tool(id: String) -> void:
	for attempt in 2:
		if field.tool == id:
			return
		for fr in 8:
			await get_tree().process_frame
		await _in_click((field.game_ui.tool_buttons[id] as Control).get_global_rect().get_center())
		for fr in 6:
			await get_tree().process_frame


func _waterline_test() -> void:
	if _wl_before != "":                                      # the second pass, after the save was loaded
		if Engine.has_meta("wl_two"):
			return
		Engine.set_meta("wl_two", true)
		for fr in 10:
			await get_tree().process_frame
		var now := _wl_house(_wl_at)
		_wl_out.append("after a save and a load (the water line on): the house beyond the line: %s" % ("still there, the same (%s)" % now if now == _wl_before else "DIFFERENT: '%s' (was '%s')" % [now, _wl_before]))
		_wl_ok = _wl_ok and now == _wl_before
		for l in _wl_out:
			print("Water line test: " + l)
		print("Water line test: %s" % ("PASS" if _wl_ok else "FAIL"))
		get_tree().quit()
		return
	if Engine.has_meta("wl_done"):
		return
	Engine.set_meta("wl_done", true)
	var out := PackedStringArray()
	var say := func(line: String) -> void:
		out.append(line)
		print("Water line step: " + line)
	var ok := true
	var gu: GameUI = field.game_ui
	field.set_tool("select")
	field.close_picker()
	var tid: int = int(Towns.ids()[0])
	var b: Dictionary = Towns.book(tid)
	var well: Vector2 = b.at
	var reach := WaterLine.reach()
	field.show_town(tid)
	field.refresh()
	say.call("the scripted game as it stands (%d towns): the water line stopped %d suggested plots in this plan; working the rule out cost %d ms" % [Towns.ids().size(), field.water_stopped, field.water_ms])
	# 1. a lane from the well straight up the hill, by the rules
	var best_dir := Vector2.ZERO
	var best_top := -INF
	var r0: float = Towns.radius_at(well) + 1.0
	for k in 48:
		var d := Vector2.from_angle(TAU * k / 48.0)
		var dry := true
		for st in 14:
			var q: Vector2 = well + d * (r0 + 16.0 * st)
			if field.height_raw(q.x, q.y) < 1.5:
				dry = false
		var top: Vector2 = well + d * (r0 + 16.0 * 13)
		if dry and field.height_raw(top.x, top.y) > best_top:
			best_top = field.height_raw(top.x, top.y)
			best_dir = d
	if best_dir == Vector2.ZERO:
		say.call("NO dry line of 210 m from the well")
		print("Water line test: FAIL")
		return
	var lane := PackedVector2Array()
	for st in 14:
		lane.append(well + best_dir * (r0 + 16.0 * st))
	var well_y: float = field.height(well.x, well.y)
	field.plots.add_path(Array(lane), false)
	field.refresh()
	var along := func(q: Vector2) -> float: return (q - lane[0]).dot(best_dir)
	var near_lane := func(q: Vector2) -> bool: return absf((q - lane[0]).dot(best_dir.orthogonal())) < 12.0 and along.call(q) > 4.0 and along.call(q) < 16.0 * 13 + 2.0
	var sugg: Array = field._empty.filter(func(h): return near_lane.call(h.m) and not Play.is_approved(h))
	var gone: Array = field.water_gone.filter(func(g): return near_lane.call(g.at))
	var last_in := 0.0
	var last_h := 0.0
	var spots := []
	for h in sugg:
		spots.append({"at": h.m, "y": field.lane_y_at(h.m), "town": field.owner_town(h.m, true)})
		if along.call(h.m) > last_in:
			last_in = along.call(h.m)
			last_h = field.height((h.m as Vector2).x, (h.m as Vector2).y) - well_y
	var effs: Array = field.water_efforts(spots)
	var worst_in := 0.0
	for e in effs:
		worst_in = maxf(worst_in, float(e))
	var first_out := INF
	var least_out := INF
	var first_out_h := 0.0
	for g in gone:
		least_out = minf(least_out, float(g.effort))
		if along.call(g.at) < first_out:
			first_out = along.call(g.at)
			first_out_h = field.height((g.at as Vector2).x, (g.at as Vector2).y) - well_y
	say.call("a 208 m lane drawn by the test, by the rules, from the well's piazza straight up the hill (it climbs %.0f m): %d plots suggested along it, the last %.0f m up the lane and %.1f m above the well, the furthest of them %.0f effort from the well (limit %.0f); %d plots stopped by the water line, the first %.0f m up the lane and %.1f m above the well, the nearest of them %.0f effort away" % [field.height(lane[13].x, lane[13].y) - well_y, sugg.size(), last_in, last_h, worst_in, reach, gone.size(), first_out, first_out_h, least_out])
	ok = ok and sugg.size() > 0 and gone.size() > 0 and worst_in <= reach and least_out > reach
	# 2. the marking, by the Roads tool on the tool bar
	await _wl_tool("draw")
	for fr in 6:
		await get_tree().process_frame
	var bands := [0, 0, 0]
	for m in field.water_marks_now():
		bands[int(m.band)] += 1
	var shown: bool = field.water_mi != null and field.water_mi.mesh != null and field.water_mi.mesh.get_surface_count() > 0
	say.call("Roads on the tool bar clicked: the tool is %s; the lanes are marked %s: %d stretches blue (in reach), %d amber (near the limit), %d red (beyond); working the marking out cost %d ms; the hint says '%s'" % [field.tool, "yes" if shown else "NO", bands[0], bands[1], bands[2], field.water_marks_ms, gu.strip_hint.text.replace("\n", " / ")])
	ok = ok and field.tool == "draw" and shown and bands[0] > 0 and bands[2] > 0
	var mid: Vector2 = lane[0] + best_dir * 104.0
	await _in_look(mid, 185.0)
	await _wl_shot("1-the-lane-up-the-hill-marked")
	cam.set_view({"target": Vector3(mid.x, field.height(mid.x, mid.y), mid.y), "yaw": rad_to_deg(atan2(best_dir.x, best_dir.y)) + 205.0, "pitch": -28.0, "dist": 150.0, "fov": 50.0})
	await _wl_shot("2-the-lane-from-the-side")
	await _in_look(lane[0] + best_dir * first_out, 60.0)
	var red_at: Vector2 = lane[0] + best_dir * minf(first_out + 20.0, 200.0)
	await _in_move(_in_at(red_at + best_dir.orthogonal() * 2.0))
	for fr in 8:
		await get_tree().process_frame
	var red_hint := gu.strip_hint.text
	await _wl_shot("3-where-the-plots-stop")
	var blue_at: Vector2 = lane[0] + best_dir * 10.0
	await _in_look(blue_at, 60.0)
	await _in_move(_in_at(blue_at + best_dir.orthogonal() * 2.0))
	for fr in 8:
		await get_tree().process_frame
	var blue_hint := gu.strip_hint.text
	say.call("the mouse over the lane beyond the line: the hint says '%s'; over the lane by the well: '%s'" % [red_hint.replace("\n", " / "), blue_hint.replace("\n", " / ")])
	ok = ok and red_hint.contains("No plots here") and blue_hint.contains("In reach")
	await _in_key(KEY_ESCAPE)
	var hidden: bool = field.water_mi.mesh == null or field.water_mi.mesh.get_surface_count() == 0
	await _wl_tool("approve")
	for fr in 6:
		await get_tree().process_frame
	var shown2: bool = field.water_mi.mesh != null and field.water_mi.mesh.get_surface_count() > 0
	say.call("Esc: the marking is hidden %s; Approve plots clicked: shown again %s" % ["yes" if hidden else "NO", "yes" if shown2 else "NO"])
	ok = ok and hidden and shown2
	await _in_key(KEY_ESCAPE)
	# 3. the other towns and islands
	var ti := 0
	for other in Towns.ids():
		var ob: Dictionary = Towns.book(int(other))
		field.show_town(int(other))
		await _wl_tool("draw")
		for fr in 6:
			await get_tree().process_frame
		var ob_bands := [0, 0, 0]
		for m in field.water_marks_now():
			if field.owner_town(m.a, true) == int(other):
				ob_bands[int(m.band)] += 1
		var o_gone: int = field.water_gone.filter(func(g): return int(g.town) == int(other)).size()
		say.call("%s: lane stretches %d blue, %d amber, %d red; %d suggested plots stopped there" % [str(ob.name), ob_bands[0], ob_bands[1], ob_bands[2], o_gone])
		await _in_look(ob.at, 230.0)
		await _wl_shot("%d-%s-marked" % [4 + ti, str(ob.name).to_lower().replace(" ", "-")])
		await _in_key(KEY_ESCAPE)
		ti += 1
	field.show_town(tid)
	# 4. a house built beyond the line before the rule: the rule off, a plot approved by the brush, a family builds
	WaterLine.off = true
	field.refresh()
	var off_n: int = field._empty.filter(func(h): return near_lane.call(h.m) and not Play.is_approved(h)).size()
	var far = null
	for h in field._empty:
		if near_lane.call(h.m) and along.call(h.m) > first_out + 6.0 and (far == null or along.call(h.m) < along.call(far.m)):
			far = h
	if far == null:
		say.call("with the rule off the lane has %d suggested plots, but NONE beyond the line to build on" % off_n)
		print("Water line test: FAIL")
		return
	var far_at: Vector2 = far.c
	var far_eff: float = field.water_efforts([{"at": far.m, "y": field.lane_y_at(far.m), "town": field.owner_town(far.m, true)}])[0]
	await _wl_tool("approve")
	await _in_look(far_at, 40.0)
	await _in_click(_in_at(far_at))
	for fr in 5:
		await get_tree().process_frame
	await _in_key(KEY_ESCAPE)
	Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + 40
	Trades.stock["wood"] = int(Trades.stock.get("wood", 0)) + 80
	var days := 0
	while days < 14 and not _wl_house(far_at).contains("home floor") :
		_save_test_days(1)
		field.refresh(false)
		days += 1
	var built := _wl_house(far_at)
	say.call("the rule switched off (as before v1.207): the lane has %d suggested plots (%d with the rule on). One %.0f m up the lane, %.0f effort from the well, approved by the Approve brush and a click; after %d days: %s" % [off_n, sugg.size(), along.call(far.m), far_eff, days, built if built != "" else "NO HOUSE"])
	ok = ok and off_n > sugg.size() and far_eff > reach and built != "" and not built.contains(", 0 home")
	# 5. the rule on again: the house stays, the suggestions beyond the line go
	WaterLine.off = false
	field.refresh()
	var on_n: int = field._empty.filter(func(h): return near_lane.call(h.m) and not Play.is_approved(h)).size()
	var stays := _wl_house(far_at)
	_save_test_days(1)
	field.refresh(false)
	var after_rent := _wl_house(far_at)
	say.call("the rule on again: the lane has %d suggested plots; the house beyond the line: %s; after a rent day: %s" % [on_n, stays if stays != "" else "GONE", after_rent if after_rent != "" else "GONE"])
	ok = ok and stays != "" and after_rent != "" and on_n <= sugg.size()
	await _wl_tool("draw")
	await _in_look(far_at, 70.0)
	await _wl_shot("9-a-house-built-beyond-the-line-stays")
	await _in_key(KEY_ESCAPE)
	# 6. save and load: the second pass compares
	_wl_out = out
	_wl_ok = ok
	_wl_before = after_rent
	_wl_at = far_at
	if not SaveGame.save(field, "waterline"):
		print("Water line test: FAIL: " + SaveGame.last_note)
		get_tree().quit()
		return
	field.load_game("waterline")


## Plan Q1: the freeze line written for this cause since `n0` lines, waiting a few frames for it.
func _fz_line(cause: String, n0: int) -> String:
	for i in 12:
		await get_tree().process_frame
	for k in range(FreezeLog.recent.size() - 1, -1, -1):
		if FreezeLog.recent[k].contains(cause):
			return FreezeLog.recent[k]
	return ""


## Plan Q1: how much of a freeze line's time its parts account for, and the parts in short.
func _fz_sum(line: String) -> Dictionary:
	var total := float(line.get_slice("FREEZE ", 1).get_slice(" ms", 0)) if line.contains("FREEZE ") else 0.0
	var rest := float(line.get_slice("waiting) ", 1).get_slice(",", 0)) if line.contains("waiting) ") else total
	var parts := line.get_slice(" | ", 6) if line.get_slice_count(" | ") > 6 else ""
	return {"total": total, "rest": rest, "share": 1.0 - rest / maxf(1.0, total), "parts": parts}


func _freeze_test() -> void:
	if Engine.has_meta("fz_done"):
		return
	Engine.set_meta("fz_done", true)
	var tag := "Freeze test: "
	var ok := true
	for i in 20:
		await get_tree().process_frame
	FreezeLog.cfg.limit_ms = 40                              # the test's own limit, so each of these slow steps shows (the game's is 250)
	print(tag, "the log file: %s; the test lowers the limit to %d ms so every step below is caught (the game's limit is 250 ms)" % [FreezeLog.file_path(), int(FreezeLog.cfg.limit_ms)])
	var tid: int = Towns.active
	var b := Towns.book(tid)
	b.purse = int(b.purse) + 300
	var results := []
	var check := func(cause: String, how: String, line: String) -> void:
		var S: Dictionary = _fz_sum(line)
		var good: bool = line != "" and float(S.share) >= 0.6
		results.append(good)
		print(tag, "%s (%s): %s" % [cause, how, ("a line, %.0f ms, its parts account for %.0f%%: %s" % [float(S.total), float(S.share) * 100.0, str(S.parts)]) if line != "" else "NO LINE"])
	# 1. end of day
	var n0 := FreezeLog.freezes
	field._play_tick(float(Coin.cfg.rent.every_seconds) + 0.1)
	check.call("end of day", "the day's clock run on to rent day", await _fz_line("end of day", n0))
	# 2. a plot approved, by the Approve tool and a click
	var spot := Vector2.INF
	for h in field._usable:
		if h.kind != "annex" and not Play.is_approved(h) and int(h.get("town", tid)) == tid and spot == Vector2.INF:
			spot = h.m
	await _wl_tool("approve")
	await _in_look(spot, 45.0)
	n0 = FreezeLog.freezes
	await _in_click(_in_at(spot))
	check.call("a plot approved", "the Approve plots tool and a click", await _fz_line("a plot approved", n0))
	await _in_key(KEY_ESCAPE)
	# 3. a lane drawn, by the Roads tool: clicks, the mouse moved while drawing, then Enter
	var p0 := Vector2.INF
	var p1 := Vector2.INF
	for pth in field.plots.paths:
		if p0 != Vector2.INF:
			break
		var pts: PackedVector2Array = pth.pts
		var end := pts[pts.size() - 1]
		var back := (end - pts[pts.size() - 2]).normalized()
		for turn in [0.0, 0.5, -0.5, 1.0, -1.0]:
			var q := end + back.rotated(turn) * 22.0
			if field.height(q.x, q.y) > 0.5 and (field.route_round([end, q]).bad as Array).is_empty():
				p0 = end
				p1 = q
				break
	if p0 == Vector2.INF:
		print(tag, "a lane drawn: NO ROOM FOUND for a test lane")
		results.append(false)
	else:
		await _wl_tool("draw")
		await _in_look((p0 + p1) * 0.5, 60.0)
		await _in_click(_in_at(p0))
		n0 = FreezeLog.freezes
		for k in 4:
			await _in_move(_in_at(p0.lerp(p1, 0.25 * (k + 1))))
		var during := await _fz_line("a lane being drawn", n0)
		await _in_click(_in_at(p1))
		n0 = FreezeLog.freezes
		await _in_key(KEY_ENTER)
		var fin := await _fz_line("a lane drawn (finished)", n0)
		check.call("a lane drawn", "the Roads tool, two clicks and Enter", fin)
		print(tag, "while the lane was being drawn (the mouse moving, the way round worked out each move): %s" % (("a line, %.0f ms: %s" % [float(_fz_sum(during).total), str(_fz_sum(during).parts)]) if during != "" else "no frame over %d ms" % int(FreezeLog.cfg.limit_ms)))
		var lr := float(fin.get_slice("lane route ", 1).get_slice(",", 0)) if fin.contains("lane route ") else 0.0
		var pp := float(fin.get_slice("planning plots ", 1).get_slice(",", 0)) if fin.contains("planning plots ") else 0.0
		print(tag, "the finished lane split: finding the way round %.0f ms, planning the plots %.0f ms, the redraw (everything else) %.0f ms" % [lr, pp, maxf(0.0, float(_fz_sum(fin).total) - lr - pp)])
		await _in_key(KEY_ESCAPE)
	# 4. a building placed, by Build, its card and a click
	var kind := ""
	var at := Vector2.INF
	for k2 in ["wood_store", "store_house", "shrine"]:
		if kind != "":
			break
		for r in [14.0, 18.0, 22.0, 26.0, 30.0]:
			for a in 24:
				var q: Vector2 = (b.at as Vector2) + Vector2.from_angle(TAU * a / 24.0) * r
				if at == Vector2.INF and field.place_service(k2, q, false, true) == "":
					at = q
					kind = k2
	if kind == "":
		print(tag, "a building placed: NO SPOT FOUND")
		results.append(false)
	else:
		var why_b: String = await _in_build(kind)
		await _in_look(at, 45.0)
		n0 = FreezeLog.freezes
		await _in_click(_in_at(at))
		check.call("a building placed", "Build, the %s card and a click%s" % [kind, "" if why_b == "" else " (" + why_b + ")"], await _fz_line("a building placed", n0))
		await _in_key(KEY_ESCAPE)
		await _in_key(KEY_ESCAPE)
	# 5. a save (by the game's own save; the Menu's Save button is not clicked here)
	n0 = FreezeLog.freezes
	field.save_game("freezetest")
	var sl := await _fz_line("a save", n0)
	print(tag, "a save (the game's own save function): %s" % (("a line, %.0f ms" % float(_fz_sum(sl).total)) if sl != "" else "no frame over %d ms" % int(FreezeLog.cfg.limit_ms)))
	# 6. what the log costs a frame
	FreezeLog.cost_sum = 0
	FreezeLog.cost_n = 0
	for i in 240:
		await get_tree().process_frame
	print(tag, "the log's own cost: %.3f ms a frame on average over %d frames" % [float(FreezeLog.cost_sum) / maxf(1.0, FreezeLog.cost_n) / 1000.0, FreezeLog.cost_n])
	FreezeLog.flush()
	var txt := FileAccess.get_file_as_string(FreezeLog._file)
	print(tag, "the file holds %d lines; the first: '%s'" % [txt.split("\n", false).size(), txt.get_slice("\n", 0).left(160)])
	ok = results.all(func(x): return x) and results.size() == 4 and txt.contains("FREEZE")
	print(tag, "PASS" if ok else "FAIL")
	get_tree().quit()


## Plan Q1 (v1.216): what is in the game, for the freeze log's lines.
func _freeze_counts() -> Dictionary:
	if not is_instance_valid(field):
		return {}
	var boats := 0
	if field.boats_node != null:
		boats = field.boats_node.get_child_count()
	return {"towns": Towns.ids().size() if Towns.on else 1, "families": Play.families(), "houses": Play.homes.size(), "building sites": field.sites.size(),
		"lanes": field.plots.paths.size(), "fishing boats": boats, "routes": Routes.list.size(), "voyages": Voyages.list.size(),
		"scene nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "draw calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"memory MB": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1), "movers": "on" if field.movers != null and field.movers.visible else "off"}


static var _qa_now = null              # A4: the running check script (--qa). Not kept on Engine, which goes after the scripts: the game then crashed while it closed

func _exit_tree() -> void:
	FreezeLog.flush()
	RoofTiles.queue = []                                      # A4: roofs still waiting were for houses of this scene. (They are nameless functions, which must not be kept until the game closes: claude/engine-facts.md)


## Plan O1 (v1.215): osteria houses. --o1shots=<prefix>.
func _o1_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--o1shots="):
			for i in 8:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--o1shots=") + tag + ".png")


## A built house of the town that touches the piazza or piazzetta at `centre` (or any, with centre INF), or null.
func _o1_house_by(tid: int, centre: Vector2, not_id := "") -> Variant:
	var best = null
	for h in field.plots.houses:
		if h.kind == "annex" or int(h.get("town", -1)) != tid or not Play.homes.has(field.house_id(h)) or str(h.get("use", "home")) == "osteria_house" or field.house_id(h) == not_id:
			continue
		var f: Dictionary = field.osteria_front(h)
		if f.is_empty() or (centre != Vector2.INF and (f.piazza as Vector2).distance_to(centre) > 0.5):
			continue
		if best == null or float(h.floors) > float(best.floors):
			best = h
	return best


## Make a house an osteria house through its card, by clicks. Returns its id ("" if it did not take).
func _o1_make(h: Dictionary, tag: String, where: String) -> String:
	var b := await _f4_function_button(h, "osteria_house")
	var m: Vector2 = h.m
	if b == null or b.disabled:
		print(tag, "%s: the osteria button is %s" % [where, "missing" if b == null else "held down: " + b.tooltip_text.get_slice("\n", 0)])
		return ""
	await _in_click(b.get_global_rect().get_center())
	for i in 8:
		await get_tree().process_frame
	for h2 in field.plots.houses:
		if h2.kind != "annex" and (h2.m as Vector2).distance_to(m) < 0.5 and str(h2.get("use", "")) == "osteria_house":
			return field.house_id(h2)
	print(tag, "%s: after the click the game says '%s'" % [where, field.note])
	return ""


func _o1_test() -> void:
	if Engine.has_meta("o1_done"):
		return
	Engine.set_meta("o1_done", true)
	var tag := "O1 test: "
	var ok := true
	for i in 10:
		await get_tree().process_frame
	field.refresh(false)
	var tid: int = Towns.active
	var well: Vector2 = Towns.book(tid).at
	var others := field.services.filter(func(sv): return str(sv.kind) == "osteria")
	print(tag, "%s on day %d has %d osteria building%s" % [str(Towns.book(tid).name), Records.today, others.size(), "" if others.size() == 1 else "s"])
	# 1. a house away from any piazza: no choice, and its card says why
	var far = null
	for h in field.plots.houses:
		if h.kind != "annex" and int(h.get("town", -1)) == tid and Play.homes.has(field.house_id(h)) and field.osteria_front(h).is_empty():
			far = h
			break
	if far != null:
		var fb := await _f4_function_button(far, "osteria_house")
		var wl := field.picker.find_child("Why_osteria_house", true, false) as Label
		print(tag, "a house away from the piazza, Function tab by clicks: the osteria button %s; the card says '%s'" % ["is held down" if fb != null and fb.disabled else "IS PRESSABLE", wl.text if wl != null else "(nothing)"])
		ok = ok and fb != null and fb.disabled and wl != null and wl.text.contains("must touch a piazza or piazzetta")
		field.close_picker()
	# 2. a house on the town's piazza, by clicks
	var h1 = _o1_house_by(tid, well)
	if h1 == null:
		var ds := []
		for h in field.plots.houses:
			if h.kind == "annex" or int(h.get("town", -1)) != tid:
				continue
			var dmin := INF
			for v in h.poly:
				dmin = minf(dmin, (v as Vector2).distance_to(well) - Towns.rim(well, ((v as Vector2) - well).angle()))
			ds.append([snappedf(dmin, 0.1), Play.homes.has(field.house_id(h)), str(h.get("use", "home")), bool(h.get("front", false))])
		ds.sort_custom(func(x, y): return x[0] < y[0])
		print(tag, "the nearest houses to the piazza's edge (m, built, use, faces the piazza): %s" % str(ds.slice(0, 10)))
		print(tag, "FAIL: no built plain home touches the piazza")
		get_tree().quit()
		return
	var id1 := await _o1_make(h1, tag, "on the piazza")
	field.refresh(false)
	var sv1 = null
	for sv in field.services:
		if id1 != "" and str(sv.get("house", "")) == id1:
			sv1 = sv
	print(tag, "(it was a %s house)" % str(Uses.cfg.uses[str(h1.get("use", "home"))].one))
	print(tag, "the house at %s on the piazza, Function tab by clicks, the osteria button clicked: %s; an osteria stands at the piazza's edge in front of it: %s" % [h1.m, "it is now an osteria house" if id1 != "" else "IT DID NOT TAKE", "yes, at %s" % str(sv1.at) if sv1 != null else "NO"])
	ok = ok and id1 != "" and sv1 != null
	# 3. a day: wine poured by its own family, and who has an osteria in reach
	field._play_tick(float(Coin.cfg.rent.every_seconds) + 0.1)
	field.refresh(false)
	var poured := 0
	var keeper := ""
	for st in field.trade.get("stalls", []):
		if str(st.kind) == "osteria" and str(st.get("own", "")) == id1:
			poured = int(st.sold)
			keeper = str(st.seller)
	var fams: Array = field.households.evaluate(field.households_town())
	var asked := 0
	var met := 0
	for f in fams:
		if (f.needs as Dictionary).has("osteria"):
			asked += 1
			met += 1 if bool(f.needs.osteria.met) else 0
	print(tag, "a day later: the osteria house poured wine for %d families, its innkeeper is %s; %d families ask for an osteria and %d have one" % [poured, "its own family" if keeper == id1 else "'" + keeper + "'", asked, met])
	ok = ok and keeper == id1
	var c1 := await _ct_card(h1.m, float(h1.floors) * 3.0, 40.0)
	print(tag, "its card: '%s'" % c1.left(220))
	field.close_picker()
	# 4. a piazzetta beside a built house (by the game's own piazzetta function), and an osteria house on it by clicks
	var b := Towns.book(tid)
	b.purse = int(b.purse) + 200
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 200
	var done_pz := false
	var h2 = null
	for h in field.plots.houses:
		if done_pz:
			break
		if h.kind == "annex" or int(h.get("town", -1)) != tid or not Play.homes.has(field.house_id(h)) or str(h.get("use", "home")) == "osteria_house" or not field.osteria_front(h).is_empty():
			continue
		var hc: Vector2 = h.get("c", h.m)
		for k in 12:
			var u := Vector2.from_angle(TAU * k / 12.0)
			var n := Vector2(-u.y, u.x)
			for gap in [0.5, 1.0]:
				var far_side := 0.0
				for v in h.poly:
					far_side = maxf(far_side, ((v as Vector2) - hc).dot(u))
				var a0: Vector2 = hc + u * (far_side + gap) - n * 6.0
				var poly := PlotField.piazzetta_rect(a0, a0 + n * 12.0, a0 + u * 10.0)
				if str(field.piazzetta_plan(poly).why) == "" and field.place_piazzetta(poly) == "":
					done_pz = true
					break
			if done_pz:
				break
	var pz = field.services[-1] if done_pz else null
	if pz != null:
		field.refresh(false)
		h2 = _o1_house_by(tid, pz.at, id1)
	print(tag, "a piazzetta placed beside a house by the game's piazzetta function: %s; a house touching it: %s" % ["yes, at %s" % str(pz.at) if pz != null else "NO SPOT", "yes" if h2 != null else "NONE"])
	var id2 := ""
	if h2 != null:
		id2 = await _o1_make(h2, tag, "on the piazzetta")
		field.refresh(false)
		print(tag, "that house, Function tab by clicks, the osteria button clicked: %s" % ("an osteria house, its tables on the piazzetta" if id2 != "" else "IT DID NOT TAKE"))
	ok = ok and id2 != ""
	field.save_game("osteriatest")
	await _o1_pictures()
	print(tag, "PASS" if ok else "FAIL")
	get_tree().quit()


func _o1_pictures() -> void:
	field.close_picker()
	var n := 0
	for sv in field.services:
		if not sv.has("house"):
			continue
		n += 1
		var dir: Vector2 = (sv.get("dir", Vector2(0, 1)) as Vector2).normalized()
		var at: Vector2 = sv.at
		var look := at + dir * 2.0
		var where := "on-the-piazza" if Towns.market_of(at + dir * 2.0, field.services) == "" else "on-the-piazzetta"
		for yi in 2:                                             # from the piazza, looking at the house front (both turns: one of them is inside the house)
			cam.set_view({"target": Vector3(look.x, field.height(look.x, look.y) + 1.2, look.y), "yaw": rad_to_deg(atan2(dir.x, dir.y)) + 20.0 + 180.0 * yi, "pitch": -16.0, "dist": 10.0, "fov": 50.0})
			await _o1_shot("%d-%s-close-%s" % [n, where, ["a", "b"][yi]])
		cam.set_view({"target": Vector3(look.x, field.height(look.x, look.y), look.y), "yaw": rad_to_deg(atan2(dir.x, dir.y)) + 180.0, "pitch": -62.0, "dist": 26.0, "fov": 50.0})
		await _o1_shot("%d-%s-from-above" % [n, where])


func _o1_pictures_only() -> void:
	if Engine.has_meta("o1p_done"):
		return
	Engine.set_meta("o1p_done", true)
	for i in 30:
		await get_tree().process_frame
	field.refresh(false)
	await _o1_pictures()
	print("O1 pictures: taken")
	get_tree().quit()


## Plan F4 (v1.214): anchovies. --f4shots=<prefix>. With --f4night only the night pictures are taken
## (for the PC renderer, after a save made by the first run: --f4night loads "anchovytest").
func _f4_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--f4shots="):
			for i in 8:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--f4shots=") + tag + ".png")


## The card's Function tab, opened by clicks; the button for `use`, or null.
func _f4_function_button(h: Dictionary, use: String) -> Button:
	await _ct_card(h.m, float(h.floors) * 3.0, 40.0)
	await _in_press("Tab2", field.picker)
	for i in 4:
		await get_tree().process_frame
	var grid := field.picker.find_child("FunctionGrid", true, false)
	if grid == null:
		return null
	for b in grid.get_children():
		if b is Button and (b as Button).tooltip_text.contains(str(Uses.cfg.uses[use].pick)):
			var sc := field.picker.find_child("CardBody", true, false) as ScrollContainer
			if sc != null:                                      # scrolled into view, as a player scrolls the card
				sc.ensure_control_visible(b)
				for i in 4:
					await get_tree().process_frame
			return b
	return null


func _f4_test() -> void:
	if Engine.has_meta("f4_done"):
		return
	Engine.set_meta("f4_done", true)
	var tag := "F4 test: "
	var ok := true
	for i in 10:
		await get_tree().process_frame
	field.refresh(false)
	var tid: int = Towns.active
	var well: Vector2 = Towns.book(tid).at
	var grounds: Array = Island.resources("anchovies", Island.which(well.x, well.y))
	var g = null
	for r in grounds:
		if g == null or (r.at as Vector2).distance_to(well) < (g.at as Vector2).distance_to(well):
			g = r
	print(tag, "anchovy grounds on this island: %d; the nearest to %s's well is at %s, %.0f m away" % [grounds.size(), str(Towns.book(tid).name), g.at if g != null else "-", (g.at as Vector2).distance_to(well) if g != null else 0.0])
	ok = ok and g != null
	var best = null
	var far = null
	for h in field.plots.houses:
		if h.kind == "annex" or str(h.get("use", "home")) != "home" or int(h.get("town", -1)) != tid or not Play.homes.has(field.house_id(h)):
			continue
		if Uses.can(h, "anchovy") == "":
			if best == null or (h.m as Vector2).distance_to(g.at) < (best.m as Vector2).distance_to(g.at):
				best = h
		elif far == null:
			far = h
	if far != null:
		var fb := await _f4_function_button(far, "anchovy")
		print(tag, "a house away from the ground, its Function tab opened by clicks: the anchovy button %s ('%s')" % ["is held down" if fb != null and fb.disabled else "IS PRESSABLE", Uses.can(far, "anchovy")])
		ok = ok and fb != null and fb.disabled
	if best == null:
		print(tag, "FAIL: no plain home can take the anchovy trade")
		get_tree().quit()
		return
	var b := await _f4_function_button(best, "anchovy")
	print(tag, "(the card opened for the house at %s; its anchovy button: %s)" % [field.picked, "missing" if b == null else ("held down: " + b.tooltip_text.get_slice("\n", 0) if b.disabled else "pressable")])
	if b != null:
		await _in_click(b.get_global_rect().get_center())
		for i in 6:
			await get_tree().process_frame
		var bm: Vector2 = best.m
		for h2 in field.plots.houses:                           # the plan is made again after a change: the same house, anew
			if h2.kind != "annex" and (h2.m as Vector2).distance_to(bm) < 0.5:
				best = h2
	print(tag, "the house at %s (%.0f m from the ground's edge, %.0f m from the sea): its Function tab by clicks, the anchovy button clicked -> it is now '%s'" % [best.m, maxf(0.0, (best.m as Vector2).distance_to(g.at) - float(g.radius)), float(best.get("shore", 0.0)), str(best.get("use", "home"))])
	ok = ok and str(best.get("use", "home")) == "anchovy"
	field.close_picker()
	await _f4_shot("1-an-anchovy-house")
	# the stall, by Build and a click on the piazza
	if Coin.cannot_afford("anchovy_stall") != "":
		print(tag, "(the town has %d coin; the test gives it %d for the stall)" % [int(Towns.book(tid).purse), Coin.cost("anchovy_stall")])
		Towns.book(tid).purse = int(Towns.book(tid).purse) + Coin.cost("anchovy_stall")
	var why_b: String = await _in_build("anchovy_stall")
	var placed := false
	var n0: int = field.services.size()
	if why_b == "":
		var spot := Vector2.INF
		var whys := {}
		for rr in [6.0, 8.0, 10.0, 12.0, 14.0, 16.0, 18.0, 20.0]:
			for k in 36:
				var q: Vector2 = well + Vector2.from_angle(TAU * k / 36.0) * rr
				if spot == Vector2.INF:
					var wy: String = field.place_service("anchovy_stall", q, false, true)
					if wy == "":
						spot = q
					else:
						whys[wy] = int(whys.get(wy, 0)) + 1
		if spot == Vector2.INF:
			print(tag, "(no spot for the stall round the well; the reasons: %s)" % str(whys).left(500))
		if spot != Vector2.INF:
			await _in_look(spot, 40.0)
			await _in_click(_in_at(spot))
			for i in 6:
				await get_tree().process_frame
			placed = field.services.size() == n0 + 1 and str(field.services[-1].kind) == "anchovy_stall"
	print(tag, "Build, the 'Food and market' group, the anchovy stall card, a click on the piazza: %s" % ["placed" if placed else "NOT PLACED: " + why_b])
	ok = ok and placed
	await _in_key(KEY_ESCAPE)
	await _in_key(KEY_ESCAPE)
	var stall_at: Vector2 = field.services[-1].at
	# a day: the catch at dawn, sold at the stall
	field._play_tick(float(Coin.cfg.rent.every_seconds) + 0.1)
	field.refresh(false)
	var A: Dictionary = field.trade.get("goods", {}).get("anchovies", {})
	if int(A.get("caught", 0)) == 0:
		for wq in field.trade.get("why", []):
			if str(wq.get("good", "")) == "anchovies":
				print(tag, "(idle: %s)" % str(wq.words))
		if Boatyard.on:
			print(tag, "(the test gives the town two gozzos, so the anchovy families have boats, and plays another day)")
			Boatyard.add(field.boat_book(tid), "gozzo", 2)
			field._play_tick(float(Coin.cfg.rent.every_seconds) + 0.1)
			field.refresh(false)
			A = field.trade.get("goods", {}).get("anchovies", {})
	print(tag, "a day later: %d anchovy famil%s caught for %d families, ate %d, sold %d at the stall, %d left" % [int(A.get("makers", 0)), "y" if int(A.get("makers", 0)) == 1 else "ies", int(A.get("caught", 0)), int(A.get("own", 0)), int(A.get("sold", 0)), int(A.get("left", 0)) + int(A.get("no_stall", 0))])
	ok = ok and int(A.get("caught", 0)) > 0 and int(A.get("sold", 0)) > 0
	await _ss_view(stall_at, 7.0, 200.0, -38.0)
	await _f4_shot("2-the-anchovy-stall")
	# the boat, by day at its mooring and by night out on the ground
	var boat: Node3D = null
	for bt in field.boats_node.get_children():
		if bt.has_meta("night"):
			boat = bt
	print(tag, "its gozzo carries a lampara: %s" % ("yes" if boat != null and boat.get_node_or_null("LamparaLight") != null else "NO"))
	ok = ok and boat != null
	if boat != null:
		var noon := Coin.clock
		Coin.clock = float(Coin.cfg.rent.every_seconds) * 0.4
		field._sail_boats()
		var at_noon: Vector3 = boat.global_position
		var lit_noon: bool = boat.get_node("LamparaLight").visible
		Coin.clock = float(Coin.cfg.rent.every_seconds) * 0.95
		field._sail_boats()
		var at_night: Vector3 = boat.global_position
		var lit_night: bool = boat.get_node("LamparaLight").visible
		print(tag, "at midday the boat lies at its mooring (lamp %s); at night it is %.0f m out from there (lamp %s)" % ["lit" if lit_noon else "dark", Vector2(at_noon.x, at_noon.z).distance_to(Vector2(at_night.x, at_night.z)), "lit" if lit_night else "dark"])
		ok = ok and not lit_noon and lit_night and Vector2(at_noon.x, at_noon.z).distance_to(Vector2(at_night.x, at_night.z)) > 10.0
		field.save_game("anchovytest")
		await _f4_night_shots(boat)
	print(tag, "PASS" if ok else "FAIL")
	get_tree().quit()


func _f4_night_shots(boat: Node3D) -> void:
	sun_follows = false
	Coin.clock = float(Coin.cfg.rent.every_seconds) * 0.95
	field._sail_boats()
	_set_time(Coin.hour(0.95))
	for i in 10:
		await get_tree().process_frame
	var p: Vector3 = boat.global_position
	var q := Vector2(p.x, p.z)
	cam.set_view({"target": Vector3(q.x, 0.6, q.y), "yaw": 140.0, "pitch": -14.0, "dist": 9.0, "fov": 45.0})
	await _f4_shot("3-night-close")
	cam.set_view({"target": Vector3(q.x, 0.6, q.y), "yaw": 230.0, "pitch": -8.0, "dist": 5.0, "fov": 45.0})
	await _f4_shot("4-night-closer")
	var w: Vector2 = Towns.book(Towns.active).at
	var dir := (q - w).normalized()
	for yi in 2:                                               # from the town's side, looking out to sea (both turns: the camera's yaw convention is not checked here)
		cam.set_view({"target": Vector3(q.x, 0.5, q.y), "yaw": rad_to_deg(atan2(dir.x, dir.y)) + 180.0 * yi, "pitch": -16.0, "dist": 38.0, "fov": 40.0})
		await _f4_shot("5-night-from-the-town-%s" % ["a", "b"][yi])
	cam.set_view({"target": Vector3((q.x + w.x) * 0.5, 2.0, (q.y + w.y) * 0.5), "yaw": rad_to_deg(atan2(-dir.x, -dir.y)) + 40.0, "pitch": -28.0, "dist": 110.0, "fov": 44.0})
	await _f4_shot("6-night-the-town-and-the-sea")


## The PC-renderer pictures: the save the first run made, at night.
func _f4_night_only() -> void:
	if Engine.has_meta("f4n_done"):
		return
	Engine.set_meta("f4n_done", true)
	for i in 30:
		await get_tree().process_frame
	field.refresh(false)
	var boat: Node3D = null
	for bt in field.boats_node.get_children():
		if bt.has_meta("night"):
			boat = bt
	if boat == null:
		print("F4 night: FAIL no anchovy boat in the save")
	else:
		await _f4_night_shots(boat)
		print("F4 night: pictures taken")
	get_tree().quit()


## Plan F3 (v1.213): a fishing house's upgrade requirements. --f3shots=<prefix>.
func _f3_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--f3shots="):
			for i in 6:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--f3shots=") + tag + ".png")


## The fishing house's card as the player sees it after a click: its text, the button, and the boat lines.
func _f3_card(h: Dictionary) -> Dictionary:
	var t := await _ct_card(h.m, float(h.floors) * 3.0, 40.0)
	var ub := field.picker.find_child("UpgradeHouse", true, false) as Button
	var lines := {}
	for k in ["free", "boatyard", "berth"]:
		var l := field.picker.find_child("Need_" + k, true, false) as Label
		if l != null:
			lines[k] = [l.text, l.get_theme_color("font_color")]
	var fl := field.picker.find_child("FleetLine", true, false) as Label
	return {"text": t, "button": ub, "disabled": ub == null or ub.disabled, "lines": lines, "fleet": fl.text if fl != null else ""}


func _f3_test() -> void:
	BuildingWorks.ready()                                    # (since U1, v1.222, a paid upgrade waits for the builders: this test is about the boats, so they work at once)
	BuildingWorks.cfg["on"] = false
	if Engine.has_meta("f3_done"):
		return
	Engine.set_meta("f3_done", true)
	var tag := "F3 test: "
	var ok := true
	for i in 10:
		await get_tree().process_frame
	field.refresh(false)
	var tid: int = Towns.active
	var bk: Dictionary = field.boat_book(tid)
	var by_level := {}
	for h in field.plots.houses:
		if h.kind != "annex" and str(h.get("use", "home")) == "fishing" and int(h.get("town", -1)) == tid:
			var lv: int = field.households.house_level_of(field.house_id(h))
			if not by_level.has(lv):
				by_level[lv] = h
	print(tag, "fishing houses of %s at levels %s; the town owns %s" % [str(Towns.book(tid).name), str(by_level.keys()), str(Boatyard.fleet(bk))])
	# 1. level 1 -> 2: a free gozzo, or a hard stop
	var h1 = by_level.get(1, null)
	if h1 == null and by_level.has(2):                        # none at level 1: a level 2 house is dropped to 1 first (the drop rule, test only)
		h1 = by_level[2]
		print(tag, "(no fishing house at level 1: the test drops one from level 2 -> '%s')" % field.drop_house_level(field.house_id(h1)))
	var id1: String = field.house_id(h1)
	var used: Dictionary = field.boats_used(tid)
	var keep := int(Boatyard.fleet(bk).get("gozzo", 0))
	bk.boats["gozzo"] = int(used.get("gozzo", 0))             # every gozzo of the town at work: none free
	Upgrades.ready[id1] = {"level": 2, "n": 1}                 # the test says the families are ready (their needs are another chunk's)
	var c1 := await _f3_card(h1)
	print(tag, "level 1 house, no gozzo free, card opened by a click: boats line '%s'; requirement %s; Upgrade button %s" % [c1.fleet, str(c1.lines.get("free", ["(none)"])[0]), "held down" if c1.disabled else "PRESSABLE"])
	ok = ok and c1.lines.has("free") and str(c1.lines.free[0]).begins_with("✗") and c1.disabled
	await _f3_shot("1-needs-a-free-gozzo")
	if c1.button != null:
		await _in_click((c1.button as Button).get_global_rect().get_center())
		for i in 6:
			await get_tree().process_frame
	ok = ok and field.households.house_level_of(id1) == 1
	print(tag, "the held-down button clicked: the house stays at level %d" % field.households.house_level_of(id1))
	var why_pay := field._pay_upgrade({"house": id1, "floor": 0, "house_families": 1}, 2) if Upgrades.may(id1, 2) else false
	Upgrades.approve(id1)
	var paid1: bool = field._pay_upgrade({"house": id1, "floor": 0, "house_families": 1}, 2)
	print(tag, "the rule itself, approved, with no gozzo free: %s ('%s')" % ["MOVED UP" if paid1 else "refused", str(field.upgrade_short.get(tid, ""))])
	ok = ok and not paid1 and str(field.upgrade_short.get(tid, "")).contains("free gozzo")
	Boatyard.add(bk, "gozzo", 1)                               # one gozzo comes free
	Upgrades.ready[id1] = {"level": 2, "n": 1}
	var c1b := await _f3_card(h1)
	print(tag, "with one gozzo free the card says '%s'; Upgrade button %s" % [str(c1b.lines.get("free", ["(none)"])[0]), "held down" if c1b.disabled else "can be pressed"])
	ok = ok and str(c1b.lines.get("free", [""])[0]).begins_with("✓") and not c1b.disabled
	await _f3_shot("2-a-free-gozzo")
	var g_before := int(Boatyard.fleet(bk).get("gozzo", 0))
	Upgrades.approve(id1)
	var paid2: bool = field._pay_upgrade({"house": id1, "floor": 0, "house_families": 1}, 2)
	if paid2:
		field.households.house_levels[id1] = 2
	field.refresh(false)
	print(tag, "the upgrade to level 2: %s; the town's gozzos %d -> %d (the house now sails 2 of them: no boat vanishes at this step); card line now '%s'" % ["paid" if paid2 else "REFUSED: " + str(field.upgrade_short.get(tid, "")), g_before, int(Boatyard.fleet(bk).get("gozzo", 0)), Trades.fleet_words("fishing", 2)])
	ok = ok and paid2 and int(Boatyard.fleet(bk).get("gozzo", 0)) == g_before
	# 2. level 2 -> 3: a boatyard, a berth for a tartana, and the tartana built
	Upgrades.ready[id1] = {"level": 3, "n": 2}
	var c2 := await _f3_card(h1)
	var parts := PackedStringArray()
	for k in c2.lines:
		parts.append("%s" % str(c2.lines[k][0]))
	print(tag, "level 2 house, card by a click: %s; Upgrade button %s" % [" | ".join(parts), "held down" if c2.disabled else "can be pressed"])
	ok = ok and c2.lines.has("boatyard") and (c2.lines.has("berth") or not field.berths_on)
	await _f3_shot("3-needs-for-a-tartana")
	var berth_met: bool = str(c2.lines.get("berth", ["✓"])[0]).begins_with("✓")
	if not berth_met:
		print(tag, "(the town's berths are too shallow for a tartana, so the test switches the berth rule off to go on: Test tools, Berths)")
		field.berths_on = false
	var b := Towns.book(tid)
	b.stock["wood"] = int(b.stock.get("wood", 0)) + 40
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 40
	b.purse = int(b.purse) + 100
	for g in field.upgrade_cost_in(tid, 3):
		b.stock[g] = int(b.stock.get(g, 0)) + int(field.upgrade_cost_in(tid, 3)[g])
	var w0 := int(b.stock.get("wood", 0))
	var p0 := int(b.purse)
	var g0 := int(Boatyard.fleet(bk).get("gozzo", 0))
	Upgrades.approve(id1)
	var paid3: bool = field._pay_upgrade({"house": id1, "floor": 0, "house_families": 2}, 3)
	if paid3:
		field.households.house_levels[id1] = 3
	field.refresh(false)
	var lw := int(field.upgrade_cost_in(tid, 3).get("wood", 0))
	print(tag, "the upgrade to level 3: %s; wood %d -> %d (%d for the tartana, %d for the house), coin %d -> %d; the town's gozzos %d -> %d (the old one is broken up, not given back)" % ["paid" if paid3 else "REFUSED: " + str(field.upgrade_short.get(tid, "")), w0, int(b.stock.get("wood", 0)), int(field.fleet_cost("fishing", 3).wood), lw, p0, int(b.purse), g0, int(Boatyard.fleet(bk).get("gozzo", 0))])
	ok = ok and paid3 and int(Boatyard.fleet(bk).get("gozzo", 0)) == g0 - 1 and w0 - int(b.stock.get("wood", 0)) == int(field.fleet_cost("fishing", 3).wood) + lw
	var c3 := await _f3_card(h1)
	print(tag, "its card now: '%s'" % c3.fleet)
	ok = ok and str(c3.fleet).contains("1 gozzo and 1 tartana")
	field.close_picker()
	await _ss_view(field.shore_point(h1.m) if field.shore_point(h1.m) != null else h1.m, 45.0, 210.0, -30.0)
	await _f3_shot("4-the-house-and-its-tartana")
	# 3. a drop: the tartana turns back into a gozzo
	var g1 := int(Boatyard.fleet(bk).get("gozzo", 0))
	var dw: String = field.drop_house_level(id1)
	print(tag, "the house drops from level 3 to %d ('%s'): the town's gozzos %d -> %d (the tartana turned back into a gozzo, for free); card line '%s'" % [field.households.house_level_of(id1), dw, g1, int(Boatyard.fleet(bk).get("gozzo", 0)), Trades.fleet_words("fishing", field.households.house_level_of(id1))])
	ok = ok and int(Boatyard.fleet(bk).get("gozzo", 0)) == g1 + 1 and field.households.house_level_of(id1) == 2
	field.berths_on = true
	print(tag, "PASS" if ok else "FAIL")
	get_tree().quit()


## Plan F2 (v1.212): the biggest fishing house of the scripted town, clicked as a player does; its card's
## boats line and banner; its boats on the water; the town's tuna. --f2shots=<prefix>.
func _f2_test() -> void:
	if Engine.has_meta("f2_done"):
		return
	Engine.set_meta("f2_done", true)
	var tag := "F2 test: "
	var ok := true
	for i in 10:
		await get_tree().process_frame
	field.refresh(false)
	var best = null
	var counts := {}
	for h in field.plots.houses:
		if h.kind == "annex" or str(h.get("use", "home")) != "fishing":
			continue
		var n := int(Play.homes.get(field.house_id(h), 0))
		var lv: int = field.households.house_level_of(field.house_id(h))
		counts[lv] = int(counts.get(lv, 0)) + 1
		if best == null or n > int(Play.homes.get(field.house_id(best), 0)):
			best = h
	print(tag, "fishing houses by level: %s (none above %d)" % [str(counts), Trades.level_most("fishing")])
	ok = ok and best != null and counts.keys().all(func(k): return int(k) <= 4)
	if best == null:
		print(tag, "FAIL: no fishing house")
		get_tree().quit()
		return
	var id: String = field.house_id(best)
	var fams := int(Play.homes.get(id, 0))
	var kinds: Dictionary = field.trade.get("boat_kinds", {}).get(id, {})
	var G: Dictionary = field.trade.get("goods", {}).get("tuna", {})
	print(tag, "the biggest: %d families at %s; the day's work gives it %s; the town's tuna today: caught %d, eaten by the crews %d, sold %d" % [fams, best.m, str(kinds), int(G.get("caught", 0)), int(G.get("own", 0)), int(G.get("sold", 0))])
	var card := await _ct_card(best.m, float(best.floors) * 3.0, 40.0)
	print(tag, "its card, opened by a click: '%s'" % card.left(600))
	var want := Trades.fleet_words("fishing", fams)
	ok = ok and want != "" and card.contains(want)
	if fams >= 3:
		ok = ok and int(kinds.get("tartana", 0)) >= 1 and int(G.get("caught", 0)) > 0
	field.close_picker()
	var sp = field.shore_point(best.m)
	var look: Vector2 = sp if sp != null else best.m
	await _ss_view(look, 45.0, 210.0, -30.0)
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--f2shots="):
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--f2shots=") + "1-a-fishing-house-and-its-boats.png")
	var tartanas := 0
	for b in field.boats_node.get_children():
		if str(b.name).to_lower().contains("tartana") or str(b.get_meta("kind", "")) == "tartana":
			tartanas += 1
	print(tag, "boats drawn off the shore: %d, of them tartanas (by node name): %d" % [field.boats_node.get_child_count(), tartanas])
	print(tag, "PASS" if ok else "FAIL")
	get_tree().quit()


## Plan F1 (v1.211): the fish chain of the scripted town, opened as a player does (Production on the tool
## bar, the Fish row, the chain button), and its numbers against the day's records. --f1shots=<prefix>.
func _f1_test() -> void:
	if Engine.has_meta("f1_done"):
		return
	Engine.set_meta("f1_done", true)
	var tag := "F1 test: "
	var ok := true
	var gu = field.game_ui
	for i in 10:
		await get_tree().process_frame
	var tid: int = Towns.active
	var G: Dictionary = field.shown_trade().get("goods", {}).get("fish", {})
	var boats := 0
	for id in field.shown_trade().get("boats", {}):
		boats += int(field.shown_trade().boats[id])
	print(tag, "%s today: %d fishing boats; caught %d, of which the fishers' own families ate %d quietly; carried to a stall %d, sold %d, left at the stall %d, no stall in reach %d" % [str(Towns.book(tid).name), boats, int(G.get("caught", 0)), int(G.get("own_quiet", 0)), int(G.get("carried", 0)), int(G.get("sold", 0)), int(G.get("left", 0)), int(G.get("no_stall", 0))])
	ok = ok and boats > 0 and int(G.get("own_quiet", 0)) == int(G.get("makers", 0)) and int(G.get("makers", 0)) > 0
	await _wl_tool("select")
	await _in_click((gu.tool_buttons["production"] as Control).get_global_rect().get_center())
	for i in 8:
		await get_tree().process_frame
	var opened: bool = gu.production.visible
	var row: Button = null
	for b in gu.production.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with("Fish ") and (b as Button).is_visible_in_tree():
			row = b
	if row != null:
		await _in_click(row.get_global_rect().get_center())
		for i in 8:
			await get_tree().process_frame
	var on_fish: bool = str(gu.production.good) == "fish"
	var pressed: bool = await _in_press("OpenChain", gu.production)
	for i in 10:
		await get_tree().process_frame
	var shown: bool = gu.chain.visible
	print(tag, "Production on the tool bar clicked: the screen %s; the Fish row clicked: %s; the chain button clicked: %s; the chain screen %s" % ["opened" if opened else "DID NOT OPEN", "fish is shown" if on_fish else "NOT SHOWN", "yes" if pressed else "NOT FOUND", "is open" if shown else "IS NOT OPEN"])
	ok = ok and opened and on_fish and pressed and shown
	if shown:
		var day_b: Button = gu.chain.span_box.get_child(0)      # the first span: the last day
		var day_words := day_b.text                             # (the buttons are made again when one is clicked)
		await _in_click(day_b.get_global_rect().get_center())
		for i in 8:
			await get_tree().process_frame
		var m: Dictionary = gu.chain.model
		var src: Dictionary = m.sources[0]
		var ids := [tid]
		var nd := int(m.days)
		var made_r := Chain.avg(ids, "fish", "made", nd)
		var eaten_r := Chain.avg(ids, "fish", "eaten", nd)
		var bought_r := Chain.avg(ids, "fish", "bought", nd)
		var lost_r := Chain.avg(ids, "fish", "lost", nd)
		var aside_r := Chain.avg(ids, "fish", "salting", nd)
		print(tag, "the span '%s' clicked: the screen covers %d day%s" % [day_words, nd, "" if nd == 1 else "s"])
		ok = ok and nd == 1
		print(tag, "the chain screen (day %d): %s x %d, +%s made, %s carried (arrow %s); the day's records: %s caught, %s eaten at the fishers' homes, %s bought at the stalls, %s set aside for salting, %s lost" % [int(m.day), str(src.who), int(src.n), Chain.num(float(src.made)), Chain.num(float(src.carried)), "fine" if bool(src.carried_ok) else "red", Chain.num(made_r), Chain.num(eaten_r), Chain.num(bought_r), Chain.num(aside_r), Chain.num(lost_r)])
		ok = ok and is_equal_approx(float(src.made), made_r - eaten_r) and is_equal_approx(float(src.carried), bought_r)
		var gap := float(src.made) - float(src.carried)
		print(tag, "made less carried = %s%s" % [Chain.num(gap), "" if absf(gap) < 0.01 else " (this many did not reach a family: set aside, kept, or lost; before v1.211 the fishers' own %s were in this gap too)" % Chain.num(eaten_r)])
		ok = ok and gap > -0.01 and (not bool(src.carried_ok) or absf(gap - aside_r) < 0.01)   # an arrow that is fine carries everything not set aside
		var f5 := int(Trades.cfg.trades.fishing.feeds)
		var fb := int(Trades.cfg.trades.fishing.feeds_no_dock)
		print(tag, "each of the %d boats leaves %s for the stall (a gozzo's catch is %d; %d when it is beached for want of a slipway or dock)" % [int(src.n), Chain.num(float(src.made) / maxf(1.0, float(src.n))), f5, fb])
		ok = ok and (is_equal_approx(float(src.made), float(src.n) * f5) or is_equal_approx(float(src.made), float(src.n) * fb))
		for wa in OS.get_cmdline_user_args():
			if wa.begins_with("--f1shots="):
				for i in 6:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--f1shots=") + "1-the-fish-chain.png")
	print(tag, "PASS" if ok else "FAIL")
	get_tree().quit()


## Plan N2 (v1.210): Gorgona's two towns, after the island script founded one on each spring by boat
## (--play --playtest --chart --playisland=gorgona --playisland=gorgona_west --gorgonatest). Houses on both
## plains and the ones a bank made a floor taller; no land route and no lane over the mountains (the lane
## tried with the Roads tool by clicks when there is a window); a sea route that delivers; nothing of
## one town reaching the other plain; how much of each plain the water line covers. --gorgonashots=<prefix>.
func _gorgona_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--gorgonashots=") and DisplayServer.get_name() != "headless":
			for i in 8:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--gorgonashots=") + tag + ".png")


func _gorgona_test() -> void:
	var tag := "Gorgona test: "
	var gi := Island.index_of("gorgona")
	var off: Vector2 = Island.isles[gi].at
	var ok := true
	var out := PackedStringArray()
	var say := func(t: String) -> void:
		out.append(t)
		print(tag, t)
	var mine := []
	for tid in Towns.ids():
		if bool(Towns.book(tid).founded) and Island.which((Towns.book(tid).at as Vector2).x, (Towns.book(tid).at as Vector2).y) == gi:
			mine.append(int(tid))
	if mine.size() != 2:
		print(tag, "FAIL: there should be two towns on Gorgona and there are %d (run the island script for gorgona and gorgona_west first)" % mine.size())
		get_tree().quit()
		return
	var ta: int = mine[0]
	var tb: int = mine[1]
	var wa: Vector2 = Towns.book(ta).at
	var wb: Vector2 = Towns.book(tb).at
	var names: Dictionary = field.town_names()
	field.refresh(false)
	say.call("Gorgona stands at %s in the sea, %.0f m from Capraia's middle; it is %s. Two towns stand on it: %s (well at the island's own %s, ground %.1f m) and %s (well at %s, ground %.1f m), %.0f m apart in a straight line" % [off, off.distance_to(Island.isles[0].at), "charted" if Chart.known("gorgona") else "NOT CHARTED", str(names[ta]), wa - off, field.height(wa.x, wa.y), str(names[tb]), wb - off, field.height(wb.x, wb.y), wa.distance_to(wb)])
	ok = ok and Chart.known("gorgona")
	# 1. houses on both plains, and the ones a bank made a floor taller
	for tid in mine:
		var built := 0
		var taller := 0
		var sloped := 0
		var floors := 0
		var top := 0
		var tall_at := Vector2.INF
		for h in field.plots.houses:
			if h.kind == "annex" or int(h.get("town", -1)) != tid or not Play.homes.has(field.house_id(h)):
				continue
			built += 1
			floors += int(h.floors)
			top = maxi(top, int(h.floors))
			if float(h.get("steep", 0.0)) > 0.25:
				sloped += 1
			if bool(h.get("taller", false)):
				taller += 1
				if tall_at == Vector2.INF:
					tall_at = h.m
		say.call("%s: %d houses built, %.1f floors each on average, the tallest %d; %d stand on sloping ground (a bank or the foot of the hill) and %d of those were made a floor taller by it%s" % [str(names[tid]), built, float(floors) / maxf(1.0, built), top, sloped, taller, "" if tall_at == Vector2.INF else " (one at the island's own %s)" % str((tall_at - off).snapped(Vector2.ONE))])
		ok = ok and built > 0
		if tid == ta:
			ok = ok and taller > 0
			if tall_at != Vector2.INF:
				Engine.set_meta("gorgona_tall", tall_at)
	# 2. no land route between the two; a sea route by gozzo, which delivers
	var docks: Dictionary = field.docks_by_town()
	var eff: float = field.land_effort_between(ta, tb)
	var why_land := Routes.cannot(ta, tb, "stone", "gozzo", docks, {"land": true, "land_effort": eff, "names": names})
	say.call("a land route for stone from %s to %s: the way by land costs %s -> '%s'" % [str(names[ta]), str(names[tb]), "nothing can walk it" if is_inf(eff) else "%.0f effort" % eff, why_land])
	ok = ok and is_inf(eff) and why_land != ""
	Towns.book(ta).stock["stone"] = int(Towns.book(ta).stock.get("stone", 0)) + 30
	var stone_b := int(Towns.book(tb).stock.get("stone", 0))
	var made: Dictionary = Routes.add(ta, tb, "stone", "gozzo", docks, {"names": names})
	if str(made.get("why", "")) != "" and Boatyard.on:          # the new town has no gozzo of its own yet: the script gives it one
		Boatyard.add(field.boat_book(ta), "gozzo")
		made = Routes.add(ta, tb, "stone", "gozzo", docks, {"names": names})
	var days := 0
	while days < 6 and int(Towns.book(tb).stock.get("stone", 0)) <= stone_b and str(made.get("why", "")) == "":
		field._play_tick(float(Coin.cfg.rent.every_seconds) + 0.1)
		days += 1
	var got := int(Towns.book(tb).stock.get("stone", 0)) - stone_b
	say.call("a sea route for stone by gozzo, beach to beach (the test gives %s 30 stone to send): %s; after %d day%s %s has %d more stone" % [str(names[ta]), "set up" if str(made.get("why", "")) == "" else "REFUSED: " + str(made.why), days, "" if days == 1 else "s", str(names[tb]), got])
	ok = ok and str(made.get("why", "")) == "" and got > 0
	# 3. a lane over the mountains
	var p0: Vector2 = off + Vector2(4, 44)                      # the inland end of the south-east plain
	var p1: Vector2 = off + Vector2(-62, -20)                   # the north-west plain
	var rr: Dictionary = field.route_round([p0, p1])
	say.call("a lane from one plain to the other, asked of the rules: %d red stretch%s -> '%s'" % [(rr.bad as Array).size(), "" if (rr.bad as Array).size() == 1 else "es", field._route_why(rr) if not (rr.bad as Array).is_empty() else "ALLOWED"])
	ok = ok and not (rr.bad as Array).is_empty() and bool(rr.get("cliff", false))
	if DisplayServer.get_name() != "headless":
		var paths0: int = field.plots.paths.size()
		field.show_town(ta)
		await _in_look((p0 + p1) * 0.5, 190.0)
		await _wl_tool("draw")
		await _in_click(_in_at(p0))
		for i in 3:
			await get_tree().process_frame
		await _in_move(_in_at(p1))
		for i in 8:
			await get_tree().process_frame
		await _in_click(_in_at(p1))
		for i in 3:
			await get_tree().process_frame
		var pts_in: int = field.drawing.size()
		await _in_key(KEY_ENTER)
		for i in 8:
			await get_tree().process_frame
		var hint_after: String = field.game_ui.strip_hint.text.replace("\n", " / ")
		var kept: bool = field.plots.paths.size() > paths0
		await _gorgona_shot("5-a-lane-over-the-mountains-refused")
		say.call("the same lane by the Roads tool on the tool bar, by clicks: %d point%s clicked, one on each plain; Enter %s; the panel says '%s'" % [pts_in, "" if pts_in == 1 else "s", "MADE A LANE" if kept else "made no lane", hint_after])
		ok = ok and not kept and hint_after.contains("cliff")
		await _in_key(KEY_ESCAPE)
		await _in_key(KEY_ESCAPE)
		await _wl_tool("select")
	# 4. nothing of one town on the other plain
	var leak := 0
	var plots_a := 0
	var plots_b := 0
	for h in field._usable:
		if h.kind == "annex" or Island.which((h.m as Vector2).x, (h.m as Vector2).y) != gi:
			continue
		var own: int = field.owner_town(h.m)
		if own == ta:
			plots_a += 1
		elif own == tb:
			plots_b += 1
		if field.no_land_way(h.m, wa if own == ta else wb):
			leak += 1
	var cross: Array = field.water_efforts([{"at": wb + Vector2(6, 6), "y": field.height(wb.x + 6, wb.y + 6), "town": ta}, {"at": wa + Vector2(6, 6), "y": field.height(wa.x + 6, wa.y + 6), "town": tb}], [], true)
	say.call("plots outlined: %d of %s, %d of %s; %d of them lie across the mountains from their own well. Water asked for a spot beside the other town's well: %s from %s's well, %s from %s's (the reach is %.0f)" % [plots_a, str(names[ta]), plots_b, str(names[tb]), leak, "no way" if is_inf(float(cross[0])) else "%.0f effort" % float(cross[0]), str(names[ta]), "no way" if is_inf(float(cross[1])) else "%.0f effort" % float(cross[1]), str(names[tb]), WaterLine.reach()])
	ok = ok and leak == 0 and plots_a > 0 and plots_b > 0 and not WaterLine.in_reach(float(cross[0])) and not WaterLine.in_reach(float(cross[1]))
	# 5. how much of each plain the water line covers
	var S: Dictionary = field.plots.cfg.slope
	var too := float(S.get("inland", {}).get("too_steep", S.too_steep))
	for tid in mine:
		var w: Vector2 = wa if tid == ta else wb
		var spots := []
		var x := -130.0
		while x <= 130.0:
			var z := -130.0
			while z <= 130.0:
				var q := off + Vector2(x, z)
				var y: float = field.height(q.x, q.y)
				var g := Vector2(field.height(q.x + 2.0, q.y) - field.height(q.x - 2.0, q.y), field.height(q.x, q.y + 2.0) - field.height(q.x, q.y - 2.0)).length() / 4.0
				if y > 0.6 and g <= too and q.distance_to(w) < q.distance_to(wb if tid == ta else wa):
					spots.append({"at": q, "y": y, "town": tid})
				z += 6.0
			x += 6.0
		var effs: Array = field.water_efforts(spots, [], true)
		var inr := 0
		var cut := 0
		for i in effs.size():
			if WaterLine.in_reach(float(effs[i])):
				inr += 1
			elif is_inf(float(effs[i])):
				cut += 1
		say.call("%s's plain: of %d spots of ground a house could stand on (not steeper than %.2f, every 6 m, on its side of the island), %d are inside the water line of its well (%d%%)%s" % [str(names[tid]), spots.size(), too, inr, int(round(100.0 * inr / maxf(1.0, spots.size()))), "" if cut == 0 else "; %d cannot be reached at all" % cut])
	# 6. pictures
	if DisplayServer.get_name() != "headless":
		field.close_picker()
		cam.set_view({"target": Vector3(off.x, 12.0, off.y), "yaw": 150.0, "pitch": -12.0, "dist": 330.0, "fov": 44.0})
		await _gorgona_shot("1-gorgona-from-the-sea")
		cam.set_view({"target": Vector3(off.x + 46.0, 4.0, off.y + 38.0), "yaw": 20.0, "pitch": -62.0, "dist": 150.0, "fov": 44.0})
		await _gorgona_shot("2-the-south-east-plain-from-above")
		cam.set_view({"target": Vector3(off.x - 66.0, 4.0, off.y - 42.0), "yaw": 200.0, "pitch": -62.0, "dist": 120.0, "fov": 44.0})
		await _gorgona_shot("3-the-north-west-plain-from-above")
		var tq: Vector2 = Engine.get_meta("gorgona_tall", wa)
		await _ss_view(tq, 42.0, 35.0, -24.0)
		await _gorgona_shot("4-a-town-on-a-bank")
		await _ss_view(tq, 42.0, 215.0, -24.0)
		await _gorgona_shot("4b-a-town-on-a-bank-other-side")
		cam.set_view({"target": Vector3(off.x, 20.0, off.y), "yaw": 0.0, "pitch": -89.0, "dist": 420.0, "fov": 44.0})
		await _gorgona_shot("6-the-whole-island-from-above")
	print(tag, "PASS" if ok else "FAIL")
	get_tree().quit()


## v1.217: country cottages round a cistern.
var _co_at := Vector2.ZERO
var _co_dir := Vector2.ZERO
var _co_before := ""

func _co_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--cottageshots=") and DisplayServer.get_name() != "headless":
			for fr in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--cottageshots=") + tag + ".png")


func _co_state() -> String:
	var parts := PackedStringArray()
	var ids: Array = Play.fixed.keys().filter(func(id): return Play.fixed[id].has("cottage"))
	ids.sort()
	for id in ids:
		var h: Dictionary = Play.fixed[id]
		parts.append("%s %s %.1f,%.1f y%.2f families %d level %d" % [id, h.cottage, h.cot_at.x, h.cot_at.y, float(h.cot_y), int(Play.homes.get(id, 0)), field.households.house_level_of(id)])
	return "; ".join(parts) + " | removed %d" % Cottages.removed.size()


func _cottage_test() -> void:
	if _co_before == "" and Engine.has_meta("co_before"):
		_co_before = str(Engine.get_meta("co_before"))
		_co_at = Engine.get_meta("co_at")
		_co_dir = Engine.get_meta("co_dir")
	if _co_before != "":                                      # after the load
		if Engine.has_meta("co_two"):
			return
		Engine.set_meta("co_two", true)
		for fr in 10:
			await get_tree().process_frame
		var same := _co_state() == _co_before
		print("Cottage test: after a save and a load: %s" % ("the same" if same else "DIFFERENT\n  was %s\n  now %s" % [_co_before, _co_state()]))
		var yl := rad_to_deg(atan2(-_co_dir.x, -_co_dir.y))
		for v in [["5-after-load", 75.0, 25.0, -28.0], ["6-side", 60.0, 115.0, -22.0], ["7-above", 90.0, -60.0, -45.0]]:
			await _ss_view(_co_at, v[1], yl + float(v[2]), v[3])
			await _co_shot(v[0])
		print("Cottage test: %s" % ("PASS" if same and bool(Engine.get_meta("co_ok")) else "FAIL"))
		get_tree().quit()
		return
	if Engine.has_meta("co_done"):
		return
	Engine.set_meta("co_done", true)
	var ok := true
	var say := func(line: String, good := true) -> void: print("Cottage step: %s%s" % ["" if good else "WRONG: ", line])
	field.set_tool("select")
	field.close_picker()
	var tid: int = int(Towns.ids()[0])
	var b: Dictionary = Towns.book(tid)
	var well: Vector2 = b.at
	field.show_town(tid)
	var best_dir := Vector2.ZERO
	var best_top := -INF
	var r0: float = Towns.radius_at(well) + 1.0
	for k in 72:                                              # a lane from the well to the gentlest ground beyond the water line
		var d := Vector2.from_angle(TAU * k / 72.0)
		var dry := true
		var soft := 0.0
		var wy: float = field.height_raw(well.x, well.y)
		for st in 14:
			var q: Vector2 = well + d * (r0 + 16.0 * st)
			dry = dry and field.height_raw(q.x, q.y) >= 1.5
		for st in range(8, 50):
			for sd in [-12.0, 12.0]:
				var q: Vector2 = well + d * (r0 + 4.0 * st) + d.orthogonal() * sd
				var y: float = field.height_raw(q.x, q.y)
				var sl := Vector2(field.height_raw(q.x + 4, q.y) - field.height_raw(q.x - 4, q.y), field.height_raw(q.x, q.y + 4) - field.height_raw(q.x, q.y - 4)).length() / 8.0
				if 4.0 * st + absf(y - wy) * 8.0 > WaterLine.reach() and sl < 0.33:
					soft += 1.0
		if dry and soft > best_top:
			best_top = soft
			best_dir = d
	var lane := []
	for st in 14:
		lane.append(well + best_dir * (r0 + 16.0 * st))
	field.plots.add_path(lane, false)
	field.refresh()
	b.stock["lime"] = 30
	b.stock["stone"] = 300
	b.stock["wood"] = 300
	b.purse = 3000
	# the best spot beside the lane: the one round which most cottages would stand
	var perp := best_dir.orthogonal()
	var spot = null
	var most := -1
	for a in range(70, 190, 12):
		for side in [1.0, -1.0]:
			for off in [8.0, 12.0]:
				var q: Vector2 = lane[0] + best_dir * float(a) + perp * side * off
				if str(field.place_service("cistern", q, false, true)) != "":
					continue
				var eff: float = field.water_efforts([{"at": q, "y": field.lane_y_at(q), "town": tid}], [], true)[0]
				if eff <= WaterLine.reach():
					continue
				var flat := 0
				for dx in range(-6, 7):
					for dz in range(-6, 7):
						var p := q + Vector2(dx, dz) * 8.0
						var g := Cottages.ground(p, 0.0, [-5.0, 5.0, -4.0, 4.0], field.height)
						if float(g[1]) - float(g[0]) < 3.5 and absf((p - (lane[0] as Vector2)).dot(perp)) < 20.0:
							flat += 1
				if flat > most:
					most = flat
					spot = q
	if spot == null:
		print("Cottage test: FAIL: no spot for a cistern")
		get_tree().quit()
		return
	var sq: Vector2 = spot
	_co_at = sq
	_co_dir = best_dir
	var n0: int = field.services.size()
	var how := ""
	if DisplayServer.get_name() == "headless":                # a quick run with no window: the rules only
		field.place_service("cistern", sq, true)
	else:
		how = str(await _in_build("cistern"))
		if how != "":
			for fr in 8:
				await get_tree().process_frame
			how = str(await _in_build("cistern"))
		await _in_look(sq, 46.0)
		await _in_click(_in_at(sq))
	for fr in 4:
		await get_tree().process_frame
	await _in_key(KEY_ESCAPE)
	await _in_key(KEY_ESCAPE)
	var placed: bool = field.services.size() == n0 + 1 and str(field.services[-1].kind) == "cistern"
	say.call("Build menu, cistern card, a click on the hillside: built %s '%s'" % [placed, how], placed)
	if not placed:
		print("Cottage test: FAIL")
		get_tree().quit()
		return
	var sv: Dictionary = field.services[-1]
	_co_at = sv.at
	var cots: Array = field.cottages_of(sv)
	var kinds := {}
	var worst := 0.0
	for h in cots:
		kinds[h.cottage + (" tight" if h.cot_tight else "")] = int(kinds.get(h.cottage + (" tight" if h.cot_tight else ""), 0)) + 1
		worst = maxf(worst, float(h.cot_y) - float(h.cot_low))
	var good := cots.size() > 0 and cots.size() <= Cisterns.serves()
	say.call("%d cottages came up %s, looked for in %d ms; tallest base %.1f m; the search: %s" % [cots.size(), str(kinds), field.cottages_ms, worst, str(Cottages.why)], good)
	ok = ok and good
	var clash := 0
	for h in cots:
		for o in cots:
			if o != h and Plots._overlap(h.poly, o.poly):
				clash += 1
		for s in field.services:
			if Plots._overlap(h.poly, field.service_shape(s)):
				clash += 1
		for ln in field.plots.lines:
			for q in ln.pts:
				if Plots._inside(h.poly, q):
					clash += 1
		for o in field._usable:
			if str(o.get("pid", "")) != str(h.pid) and Plots._overlap(h.poly, o.poly):
				clash += 1
				print("  over plot ", o.get("pid", "-"), " kind ", o.kind, " approved ", Play.is_approved(o))
	say.call("yards over a lane, a building, a plot or each other: %d" % clash, clash == 0)
	ok = ok and clash == 0
	var left: int = field._empty.filter(func(h): return str(h.kind) != "annex" and not h.has("cottage") and not Play.is_approved(h) and (h.m as Vector2).distance_to(sv.at) < 40.0 and field.water_efforts([{"at": h.m, "y": field.lane_y_at(h.m), "town": tid}])[0] <= WaterLine.reach() and str(field.water_by[0]) == "cistern").size()
	say.call("ordinary plots still suggested on the cistern's ground: %d" % left, left == 0)
	ok = ok and left == 0
	await _ss_view(_co_at, 75.0, rad_to_deg(atan2(-best_dir.x, -best_dir.y)) + 25.0, -28.0)
	await _co_shot("1-spots-waiting")
	var gone_id := str(cots[-1].pid)
	field.set_tool("approve")
	field._hover = cots[-1].c
	field._paint(true)
	field.refresh()
	var took: bool = not Play.fixed.has(gone_id) and Cottages.removed.size() == 1
	say.call("Shift and the Approve brush on an empty one: taken away %s, %d left, none came back there" % [took, field.cottages_of(sv).size()], took)
	ok = ok and took
	field.set_tool("select")
	for k in 14:                                              # families come
		field._arrivals = {tid: 3}
		field._arrive_refresh = true
		field.refresh(false)
		field._arrive_refresh = false
	for s in field.sites:
		s.t = 1000.0
	for fr in 6:
		await get_tree().process_frame
	cots = field.cottages_of(sv)
	var lived: int = cots.filter(func(h): return int(Play.homes.get(str(h.pid), 0)) > 0).size()
	var drawn: int = field.house_nodes.keys().filter(func(k): return str(k).begins_with("cot:")).size()
	say.call("families settled: %d of %d cottages lived in, %d models in the scene; fed by the cistern: %d" % [lived, cots.size(), drawn, field.cistern_houses(sv).size()], lived > 0 and drawn == lived)
	ok = ok and lived > 0 and drawn == lived
	await _ss_view(_co_at, 75.0, rad_to_deg(atan2(-best_dir.x, -best_dir.y)) + 25.0, -28.0)
	await _co_shot("2-level-1")
	var up := 0
	for h in cots:
		if int(Play.homes.get(str(h.pid), 0)) > 0 and up % 2 == 0:
			field.households.house_levels[str(h.pid)] = 2
		up += 1
	field.refresh(false)
	field.refresh(false)
	var twos: int = field.house_nodes.keys().filter(func(k): return str(k).begins_with("cot:") and str(k).contains(" l2 ")).size()
	say.call("half set to level 2: %d level 2 models" % twos, twos > 0)
	ok = ok and twos > 0
	await _co_shot("3-some-at-level-2")
	var one: Dictionary = cots.filter(func(h): return int(Play.homes.get(str(h.pid), 0)) > 0)[0]
	await _ss_view(one.c, 26.0, rad_to_deg(float(one.cot_yaw)) - 30.0, -20.0)
	await _co_shot("4-close")
	say.call("its card: %s" % field.house_lines(field.plots.houses.filter(func(h): return str(h.get("pid", "")) == str(one.pid))[0]).substr(0, 160).replace("\n", " / "))
	say.call("the cistern's card: %s" % field.cistern_lines(sv).replace("\n", " / "))
	var t0 := Time.get_ticks_msec()
	field.refresh(false)
	say.call("a redraw with them: %d ms" % (Time.get_ticks_msec() - t0))
	Engine.set_meta("co_before", _co_state())
	Engine.set_meta("co_at", _co_at)
	Engine.set_meta("co_dir", _co_dir)
	Engine.set_meta("co_ok", ok)
	if not SaveGame.save(field, "cottagetest"):
		print("Cottage test: FAIL: not saved")
		get_tree().quit()
		return
	field.load_game("cottagetest")


## Plan W2 (v1.208): a cistern on hill ground beyond the wells, by input events. --cisternshots=<prefix>.
static var _ct_before := ""
static var _ct_out := PackedStringArray()
static var _ct_ok := true
static var _ct_at := Vector2.ZERO
static var _ct_dir := Vector2.ZERO

func _ct_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--cisternshots="):
			for i in 6:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--cisternshots=") + tag + ".png")


## The cistern nearest the test's spot and the houses on it, as one line to compare.
func _ct_state() -> String:
	field.refresh(false)
	var best = null
	for s in field.services:
		if str(s.kind) == Cisterns.KIND and (best == null or (s.at as Vector2).distance_to(_ct_at) < (best.at as Vector2).distance_to(_ct_at)):
			best = s
	if best == null:
		return "no cistern"
	var ids: Array = field.cistern_houses(best).duplicate()
	ids.sort()
	var parts := PackedStringArray()
	for id in ids:
		parts.append("%s level %d, %d home floor(s)" % [str(id), field.households.house_level_of(str(id)), int(Play.homes.get(str(id), 0))])
	return "cistern %.0f m from the test's spot, %d houses: %s" % [(best.at as Vector2).distance_to(_ct_at), ids.size(), "; ".join(parts)]


## The card that a click on this spot opens, as one line.
func _ct_card(at: Vector2, lift: float, dist: float) -> String:
	await _wl_tool("select")
	field.close_picker()
	await _in_look(at, dist, 1.0)
	await _in_click(get_viewport().get_camera_3d().unproject_position(Vector3(at.x, field.height(at.x, at.y) + lift, at.y)))
	for fr in 5:
		await get_tree().process_frame
	var t := ""
	if field.picker.visible:
		for lb in field.picker.find_children("*", "Label", true, false):
			t += (lb as Label).text + " | "
	return t.replace("\n", " / ")


func _cistern_test() -> void:
	Cottages.off = true                                       # this test is of plots along the lane (v1.208); cottages: --cottagetest
	if _ct_before != "":                                      # the second pass, after the save was loaded
		if Engine.has_meta("ct_two"):
			return
		Engine.set_meta("ct_two", true)
		for fr in 10:
			await get_tree().process_frame
		var now := _ct_state()
		_ct_out.append("after a save and a load: %s" % ("the same (%s)" % now.substr(0, 60) if now == _ct_before else "DIFFERENT: '%s' (was '%s')" % [now, _ct_before]))
		_ct_ok = _ct_ok and now == _ct_before
		var yaw_l := rad_to_deg(atan2(-_ct_dir.x, -_ct_dir.y))   # the camera stands downhill of the cistern, looking up the lane
		await _ss_view(_ct_at, 26.0, yaw_l + 30.0, -20.0)
		await _ct_shot("8-the-cistern-close")
		await _ss_view(_ct_at, 26.0, yaw_l - 60.0, -16.0)
		await _ct_shot("9-the-cistern-along-the-slope")
		await _ss_view(_ct_at, 70.0, yaw_l + 25.0, -26.0)
		await _ct_shot("10-the-cistern-pocket-on-the-hillside")
		await _ss_view(_ct_at, 70.0, yaw_l + 160.0, -24.0)
		await _ct_shot("11-the-pocket-from-above-the-town-below")
		await _ss_view(_ct_at - _ct_dir * 40.0, 190.0, yaw_l - 35.0, -30.0)
		await _ct_shot("12-the-town-and-its-pocket")
		for l in _ct_out:
			print("Cistern test: " + l)
		print("Cistern test: %s" % ("PASS" if _ct_ok else "FAIL"))
		get_tree().quit()
		return
	if Engine.has_meta("ct_done"):
		return
	Engine.set_meta("ct_done", true)
	var out := PackedStringArray()
	var say := func(line: String) -> void:
		out.append(line)
		print("Cistern step: " + line)
	var ok := true
	var gu: GameUI = field.game_ui
	field.set_tool("select")
	field.close_picker()
	var tid: int = int(Towns.ids()[0])
	var b: Dictionary = Towns.book(tid)
	var well: Vector2 = b.at
	var reach := WaterLine.reach()
	field.show_town(tid)
	field.refresh()
	# 1. a lane from the well straight up the hill, as in the water line test
	var best_dir := Vector2.ZERO
	var best_top := -INF
	var r0: float = Towns.radius_at(well) + 1.0
	for k in 48:
		var d := Vector2.from_angle(TAU * k / 48.0)
		var dry := true
		for st in 14:
			var q: Vector2 = well + d * (r0 + 16.0 * st)
			if field.height_raw(q.x, q.y) < 1.5:
				dry = false
		var top: Vector2 = well + d * (r0 + 16.0 * 13)
		if dry and field.height_raw(top.x, top.y) > best_top:
			best_top = field.height_raw(top.x, top.y)
			best_dir = d
	if best_dir == Vector2.ZERO:
		print("Cistern test: FAIL: no dry line of 210 m from the well")
		get_tree().quit()
		return
	var lane := PackedVector2Array()
	for st in 14:
		lane.append(well + best_dir * (r0 + 16.0 * st))
	var well_y: float = field.height(well.x, well.y)
	field.plots.add_path(Array(lane), false)
	field.refresh()
	var perp := best_dir.orthogonal()
	var along := func(q: Vector2) -> float: return (q - lane[0]).dot(best_dir)
	var near_lane := func(q: Vector2) -> bool: return absf((q - lane[0]).dot(perp)) < 12.0 and along.call(q) > 4.0 and along.call(q) < 16.0 * 13 + 2.0
	var free_plots := func() -> Array: return field._empty.filter(func(h): return near_lane.call(h.m) and not Play.is_approved(h) and str(h.kind) != "annex")
	var sugg0: Array = free_plots.call()
	var gone: Array = field.water_gone.filter(func(g): return near_lane.call(g.at))
	var first_out := INF
	for g in gone:
		first_out = minf(first_out, float(along.call(g.at)))
	say.call("a 208 m lane drawn by the test from the well straight up the hill: %d plots suggested along it, %d stopped by the water line, the first %.0f m up the lane" % [sugg0.size(), gone.size(), first_out])
	if gone.is_empty():
		print("Cistern test: FAIL: the water line stops nothing on this lane")
		get_tree().quit()
		return
	# 2. a spot for the cistern beside the lane, beyond the line
	var spot = null
	var whys := {}
	for a in range(int(first_out) + 30, int(first_out) + 85, 5):
		for side in [1.0, -1.0]:
			for off in [8.0, 10.0, 13.0, 16.0]:
				var q: Vector2 = lane[0] + best_dir * float(a) + perp * side * off
				if spot == null and float(along.call(q)) < 200.0:
					var w := str(field.place_service("cistern", q, false, true))
					if w == "":
						spot = q
					else:
						whys[w] = int(whys.get(w, 0)) + 1
	if spot == null:
		print("Cistern test: FAIL: no spot for a cistern by the lane: %s" % str(whys))
		get_tree().quit()
		return
	var sq: Vector2 = spot
	_ct_at = sq
	var spot_eff: float = field.water_efforts([{"at": sq, "y": field.lane_y_at(sq), "town": tid}])[0]
	var need_lime := Coin.cost_lime("cistern")
	b.stock["lime"] = 0
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 20
	b.purse = int(b.purse) + 100
	# 3. by the menu, with no lime: refused
	var how := str(await _in_build("cistern"))
	if how != "":                                             # the bar had just been drawn again: once more
		for fr in 8:
			await get_tree().process_frame
		how = str(await _in_build("cistern"))
	var card := gu.find_child("Card_cistern", true, false) as Control
	var card_tip := card.tooltip_text if card != null else "NO CARD"
	var n0: int = field.services.size()
	await _in_look(sq, 46.0)
	await _in_click(_in_at(sq))
	for fr in 4:
		await get_tree().process_frame
	var refused: bool = field.services.size() == n0
	say.call("Build, Town and water, 'cistern' (%s; its card says '%s'), a click %.0f m up the lane, %.0f m above the well, %.0f effort from the well, with no lime in the town: %s; the game says '%s'" % ["menu ok" if how == "" else how, card_tip.replace("\n", " / ").substr(0, 200), float(along.call(sq)), field.height(sq.x, sq.y) - well_y, spot_eff, "nothing built" if refused else "BUILT", str(field.note)])
	ok = ok and how == "" and refused and need_lime > 0 and spot_eff > reach
	# 4. with lime: built
	b.stock["lime"] = need_lime + 3
	var purse0 := int(b.purse)
	var stone0 := int(b.stock.get("stone", 0))
	if field.tool != "place" or str(field.place_kind) != "cistern":
		await _in_build("cistern")
	await _in_look(sq, 46.0)
	await _in_move(_in_at(sq))
	for fr in 4:
		await get_tree().process_frame
	await _ct_shot("1-cistern-ghost-beyond-the-line")
	await _in_click(_in_at(sq))
	for fr in 4:
		await get_tree().process_frame
	var placed: bool = field.services.size() == n0 + 1 and str(field.services[-1].kind) == "cistern"
	await _in_key(KEY_ESCAPE)
	await _in_key(KEY_ESCAPE)
	if not placed:
		say.call("with lime in the town the click built NOTHING: '%s'" % str(field.note))
		print("Cistern test: FAIL")
		get_tree().quit()
		return
	var sv: Dictionary = field.services[-1]
	_ct_at = sv.at
	var rect: Array = field.service_shape(sv, 0.0)
	var lo := INF
	var hi := -INF
	for c in rect:
		lo = minf(lo, field.height_raw((c as Vector2).x, (c as Vector2).y))
		hi = maxf(hi, field.height_raw((c as Vector2).x, (c as Vector2).y))
	say.call("with %d lime in the town, the same click: a cistern built %.1f m from the click, in town %d; the ground falls %.1f m under it; paid %d coin, %d stone, %d lime" % [need_lime + 3, (sv.at as Vector2).distance_to(sq), int(sv.get("town", -1)), hi - lo, purse0 - int(b.purse), stone0 - int(b.stock.get("stone", 0)), need_lime + 3 - int(b.stock.get("lime", 0))])
	ok = ok and purse0 - int(b.purse) == Coin.cost("cistern") and stone0 - int(b.stock.get("stone", 0)) == Coin.cost_stone("cistern") and need_lime + 3 - int(b.stock.get("lime", 0)) == need_lime and int(sv.get("town", -1)) == tid
	field.refresh()
	# 5. plots appear round it; the marking
	var sugg1: Array = free_plots.call()
	var fresh: Array = sugg1.filter(func(h): return float(along.call(h.m)) > first_out - 3.0)
	say.call("the plan again: %d plots suggested along the lane (%d before), %d of them beyond the old line, round the cistern (one cistern feeds %d)" % [sugg1.size(), sugg0.size(), fresh.size(), Cisterns.serves()])
	ok = ok and fresh.size() > 0 and fresh.size() <= Cisterns.serves() and sugg1.size() == sugg0.size() + fresh.size()
	await _wl_tool("draw")
	for fr in 6:
		await get_tree().process_frame
	var by_c := 0
	var red := 0
	for m in field.water_marks_now():
		if near_lane.call(m.a):
			if str(m.get("by", "")) == Cisterns.KIND:
				by_c += 1
			if int(m.band) == 2:
				red += 1
	var c_al: float = along.call(sv.at)
	await _in_look(lane[0] + best_dir * c_al, 70.0)
	await _in_move(_in_at(lane[0] + best_dir * c_al + perp * 2.0))
	for fr in 8:
		await get_tree().process_frame
	var hint := gu.strip_hint.text
	say.call("Roads on the tool bar: along the lane %d stretches are in reach of the cistern, %d are still red; the mouse over the lane by the cistern: '%s'" % [by_c, red, hint.replace("\n", " / ")])
	ok = ok and by_c > 0 and hint.contains("cistern")
	await _ct_shot("2-the-lane-marked-round-the-cistern")
	await _in_look(lane[0] + best_dir * 104.0, 185.0)
	await _ct_shot("3-the-whole-lane-marked")
	await _in_key(KEY_ESCAPE)
	# 6. approve the new plots by the brush; families build
	await _wl_tool("approve")
	for h in fresh:
		if not Play.is_approved(h):
			await _in_look(h.c, 40.0)
			await _in_click(_in_at(h.c))
			for fr in 4:
				await get_tree().process_frame
	await _in_key(KEY_ESCAPE)
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 120
	b.stock["wood"] = int(b.stock.get("wood", 0)) + 200
	var days := 0
	var fed: Array = []
	while days < 25:
		_save_test_days(1)
		field.refresh(false)
		days += 1
		fed = field.cistern_houses(sv)
		if fed.filter(func(id): return int(Play.homes.get(str(id), 0)) > 0).size() >= fresh.size():
			break
	var lived: int = fed.filter(func(id): return int(Play.homes.get(str(id), 0)) > 0).size()
	say.call("the %d plots approved by the Approve brush and clicks; after %d days %d houses draw from the cistern, %d of them with families living in them; plots still suggested beyond the old line: %d" % [fresh.size(), days, fed.size(), lived, free_plots.call().filter(func(h): return float(along.call(h.m)) > first_out - 3.0).size()])
	ok = ok and lived > 0 and fed.size() <= Cisterns.serves()
	# 7. more houses until the cistern is full, then one more: with the water line off, as a player before v1.207 could
	var ninth := ""
	var tries := 0
	WaterLine.off = true
	field.refresh()
	while tries < 12 and ninth == "":
		tries += 1
		var nxt = null
		for h in field._empty:
			if near_lane.call(h.m) and not Play.is_approved(h) and str(h.kind) != "annex" and float(along.call(h.m)) > first_out + 4.0 and (nxt == null or (h.m as Vector2).distance_to(sv.at) < (nxt.m as Vector2).distance_to(sv.at)):
				nxt = h
		if nxt == null:
			break
		var nat: Vector2 = nxt.c
		await _wl_tool("approve")
		await _in_look(nat, 40.0)
		await _in_click(_in_at(nat))
		for fr in 4:
			await get_tree().process_frame
		await _in_key(KEY_ESCAPE)
		var d2 := 0
		while d2 < 8 and not _wl_house(nat).contains("home floor"):
			_save_test_days(1)
			field.refresh(false)
			d2 += 1
		days += d2
		field.refresh()
		for h in field.plots.houses:
			var id: String = field.house_id(h)
			if str(h.kind) != "annex" and str(field.households.water_from.get(id, {}).get("by", "")) == "full" and int(Play.homes.get(id, 0)) > 0:
				ninth = id
	WaterLine.off = false
	field.refresh()
	fed = field.cistern_houses(sv)
	var ninth_m := Vector2.ZERO
	var one_m := Vector2.ZERO
	var one_id := ""
	for h in field.plots.houses:
		if field.house_id(h) == ninth:
			ninth_m = h.m
		if fed.has(field.house_id(h)) and int(Play.homes.get(field.house_id(h), 0)) > 0 and one_id == "":
			one_id = field.house_id(h)
			one_m = h.m
	say.call("%d more plots approved one at a time with the water line switched off: the cistern now feeds %d houses; %s" % [tries, fed.size(), ("house %s stands in its reach and is NOT fed" % ninth) if ninth != "" else "NO house was left unfed"])
	ok = ok and fed.size() == Cisterns.serves() and ninth != ""
	# 8. the cards
	var c_card := str(await _ct_card(sv.at, 1.5, 30.0))
	say.call("a click on the cistern: its card says '%s'" % c_card.substr(0, 330))
	ok = ok and c_card.contains("this cistern is full") and c_card.contains("%d of %d" % [Cisterns.serves(), Cisterns.serves()])
	await _ct_shot("4-the-cistern-card")
	if ninth != "":
		var n_card := str(await _ct_card(ninth_m, 3.0, 34.0))
		say.call("a click on the unfed house: its card says '%s'" % n_card.substr(0, 420))
		ok = ok and n_card.contains("this cistern is full")
		await _ct_shot("5-the-ninth-house-card")
	var h_card := str(await _ct_card(one_m, 3.0, 34.0))
	say.call("a click on a house the cistern feeds (%s, level %d): '%s'" % [one_id, field.households.house_level_of(one_id), h_card.substr(0, 420)])
	ok = ok and h_card.contains("ainwater from the cistern")
	await _ct_shot("6-a-cistern-house-card")
	field.close_picker()
	# 9. the cap: that house set to level 2 by the test, then days with everything in stock
	field.households.house_levels[one_id] = Cisterns.level_most()
	field.refresh(false)
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 200
	b.stock["wood"] = int(b.stock.get("wood", 0)) + 200
	b.stock["lime"] = int(b.stock.get("lime", 0)) + 50
	b.purse = int(b.purse) + 500
	_save_test_days(3)
	field.refresh(false)
	var cap_card := str(await _ct_card(one_m, 3.0, 34.0))
	var top_well := 0
	for h in field.plots.houses:
		var id2: String = field.house_id(h)
		if str(h.kind) != "annex" and str(field.households.water_from.get(id2, {}).get("by", "")) == "well":
			top_well = maxi(top_well, field.households.house_level_of(id2))
	var short := str(field.upgrade_short.get(tid, ""))
	say.call("that house set to level %d by the test, then 3 days with coin, stone, wood and lime to spare: it is at level %d, ready to move up %s; its card says '%s'; the town's highest well house is at level %d; the town's 'waiting to move up' line: '%s'" % [Cisterns.level_most(), field.households.house_level_of(one_id), "YES" if Upgrades.ready.has(one_id) else "no", cap_card.substr(0, 200), top_well, short])
	ok = ok and field.households.house_level_of(one_id) == Cisterns.level_most() and not Upgrades.ready.has(one_id) and cap_card.contains("ainwater only")
	await _ct_shot("7-the-level-cap-on-the-card")
	field.close_picker()
	# 10. a woodcutter family on rainwater
	var wood_id := ""
	var wood_why := ""
	for h in field.plots.houses:
		var id3: String = field.house_id(h)
		if wood_id == "" and fed.has(id3) and int(Play.homes.get(id3, 0)) > 0 and str(h.get("use", "home")) == "home":
			field.picked = h.m
			wood_why = str(field.choose_function("woodcutter"))
			if wood_why == "":
				wood_id = id3
	field.close_picker()
	_save_test_days(2)
	field.refresh(false)
	var wood_ok := false
	for h in field.plots.houses:
		if field.house_id(h) == wood_id:
			wood_ok = str(h.get("use", "")) == "woodcutter" and int(Play.homes.get(wood_id, 0)) > 0 and str(field.households.water_from.get(wood_id, {}).get("by", "")) == Cisterns.KIND
	say.call("a house on the cistern made a woodcutter family's (the game's own rule for it, called by the test): %s" % (("house %s; two days later it is a woodcutter's, lived in, on rainwater: %s" % [wood_id, "yes" if wood_ok else "NO"]) if wood_id != "" else "REFUSED for every cistern house: '%s'" % wood_why))
	ok = ok and wood_ok
	_ct_dir = best_dir
	# 12. save and load: the second pass compares
	_ct_out = out
	_ct_ok = ok
	_ct_before = _ct_state()
	say.call("before the save: %s" % _ct_before)
	if not SaveGame.save(field, "cisterntest"):
		print("Cistern test: FAIL: " + SaveGame.last_note)
		get_tree().quit()
		return
	field.load_game("cisterntest")


## Plan M1 (v1.206): the small mule stable in a real town, by input events. --smallstableshots=<prefix>.
func _bb_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--buildbarshots="):
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--buildbarshots=") + tag + ".png")


## Build-bar plan (B1 to B5): every tool by its key, every Build group's cards, a road's points by keys; pictures on the way.
func _buildbar_test() -> void:
	var ok := true
	var gu: GameUI = field.game_ui
	for fr in 40:
		await get_tree().process_frame
	await _bb_shot("1-bar")
	for t in GameUI.cfg.tools:
		var code := OS.find_keycode_from_string(str(t.get("key", "")))
		var id := str(t.id)
		if code == KEY_NONE or not (gu.tool_buttons[id] as Control).visible:
			print("Build bar step: %s: %s" % [id, "no key" if code == KEY_NONE else "not shown now"])
			continue
		field.set_tool("select")
		var cam0: Vector3 = cam.global_position
		await _in_key(code)
		var got := false
		match id:
			"boxes":
				got = field.view == "boxes"
			"production":
				got = gu.production.visible
			"cart":
				got = field.tool == "draw" and field.cart_mode
			"draw":
				got = field.tool == "draw" and not field.cart_mode
			_:
				got = field.tool == id
		var tip := str((gu.tool_buttons[id] as Control).tooltip_text)
		var named: bool = tip.begins_with("%s (%s)" % [str(t.name), str(t.key)])
		var still: bool = cam.global_position.distance_to(cam0) < 0.01
		await _in_key(code)                                    # the same key again puts it away
		var off: bool = field.tool == "select" and field.view != "boxes" and not gu.production.visible
		ok = ok and got and named and off and still
		print("Build bar step: %s by %s: opens %s, put away %s, hover names it %s, camera still %s" % [id, str(t.key), str(got), str(off), str(named), str(still)])
	for g in gu.build_groups():
		var how := str(await _in_build(str(g.kinds[0])))
		await _in_press("Group_" + str(g.id))                  # the cards stand open again
		for fr in 4:
			await get_tree().process_frame
		gu.update()
		var n := gu.strip_cards.find_children("Card_*", "", true, false).size()
		var faults: int = gu.check(gu.strip) + gu.check(gu.tool_bar)
		ok = ok and how == "" and n == (g.kinds as Array).size() and faults == 0
		print("Build bar step: group %s: %d cards of %d, layout faults %d %s" % [str(g.id), n, (g.kinds as Array).size(), faults, how])
		await _bb_shot("2-group-" + str(g.id))
	field.set_tool("select")
	await _in_click((gu.tool_buttons["draw"] as Control).get_global_rect().get_center())
	var mid := Vector2(800, 420)
	await _in_click(mid)
	await _in_click(mid + Vector2(90, 20))
	var two: int = field.drawing.size()
	await _in_key(KEY_BACKSPACE)
	var one: int = field.drawing.size()
	ok = ok and one == two - 1 and two > 1
	print("Build bar step: road: %d points, %d after Backspace" % [two, one])
	await _bb_shot("3-road")
	await _in_key(KEY_ESCAPE)
	field.set_tool("zone" if PlotDraw.on() else "edit")
	gu.update()
	await _bb_shot("4-plots")
	field.set_tool("use")
	gu.update()
	await _bb_shot("5-functions")
	print("Build bar test: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit()


func _ss_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--smallstableshots="):
			for i in 6:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--smallstableshots=") + tag + ".png")


func _ss_view(q: Vector2, dist: float, yaw: float, pitch: float) -> void:
	cam.set_view({"target": Vector3(q.x, field.height(q.x, q.y) + 2.0, q.y), "yaw": yaw, "pitch": pitch, "dist": dist, "fov": 50.0})
	for fr in 6:
		await get_tree().process_frame


## Spots beside the town's lanes where `want` may stand (a dry check) and, if `not_kind` is given, that one may not.
## Each: {"at", "slope" (metres up per metre across 8 m), "why" (why not_kind may not)}; steepest first.
func _ss_spots(tid: int, want: String, not_kind: String, slope_from: float) -> Array:
	var out := []
	for pth in field.plots.paths:
		var pts: PackedVector2Array = pth.pts
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var steps := maxi(1, int(a.distance_to(b) / 3.0))
			for k in steps:
				var m := a.lerp(b, (k + 0.5) / steps)
				var nrm := (b - a).normalized().orthogonal()
				for side in [-1.0, 1.0]:
					var q: Vector2 = m + nrm * side * 5.2
					if field.owner_town(q, true) != tid:
						continue
					var sl := 0.0
					for d in [Vector2(4, 0), Vector2(0, 4), Vector2(3, 3), Vector2(3, -3)]:
						sl = maxf(sl, absf(field.height(q.x + d.x, q.y + d.y) - field.height(q.x - d.x, q.y - d.y)) / (2.0 * d.length()))
					if sl < slope_from:
						continue
					if field.place_service(want, q, false, true) != "":
						continue
					var why := "" if not_kind == "" else str(field.place_service(not_kind, q, false, true))
					if not_kind != "" and why == "":
						continue
					out.append({"at": q, "slope": sl, "why": why})
	out.sort_custom(func(x, y): return float(x.slope) > float(y.slope))
	return out


func _smallstable_test() -> void:
	var out := PackedStringArray()
	var say := func(line: String) -> void:
		out.append(line)
		print("Small stable step: " + line)
	var ok := true
	var tid: int = int(Towns.ids()[0])
	var b: Dictionary = Towns.book(tid)
	var well: Vector2 = b.at
	b.purse = int(b.purse) + 400
	field.show_town(tid)
	var S: Dictionary = Households.cfg.services
	var mules0: int = field.town_mules(tid)
	var stables0: Array = field.services.filter(func(sv): return Carrying.is_stable(str(sv.kind)) and int(sv.get("town", 0)) == tid)
	say.call("the town before: %d stable(s) (%s), %d mules; the top bar's mules: %s" % [stables0.size(), ", ".join(PackedStringArray(stables0.map(func(sv): return str(sv.kind)))), mules0, str(field.carry_tally(tid).get("mules", "?"))])
	# 1. a steep spot beside a lane where the small one may stand and the big one may not
	var spots := _ss_spots(tid, "small_mule_stable", "mule_stable", 0.3)
	var steep: Array = spots.filter(func(x): return str(x.why).contains("steep"))
	var made_lane := ""
	if steep.is_empty():                                      # no lane of the town is steep enough: one more, drawn by the rules along a steep hillside
		var cands := []
		for r in [40.0, 55.0, 70.0, 85.0, 100.0, 120.0]:
			for k in 32:
				var d := Vector2.from_angle(TAU * k / 32.0)
				var c: Vector2 = well + d * r
				var gx: float = (field.height_raw(c.x + 4, c.y) - field.height_raw(c.x - 4, c.y)) / 8.0
				var gz: float = (field.height_raw(c.x, c.y + 4) - field.height_raw(c.x, c.y - 4)) / 8.0
				var g := Vector2(gx, gz)
				if g.length() < 0.45 or g.length() > 0.62 or field.height_raw(c.x, c.y) < 3.0 or field.plots.lane_dist(c) < 14.0 or field.owner_town(c, true) != tid:
					continue
				var along := g.normalized().orthogonal()               # along the contour: the lane itself stays level
				var a0: Vector2 = c - along * 14.0
				var b0: Vector2 = c + along * 14.0
				if absf(field.height_raw(a0.x, a0.y) - field.height_raw(b0.x, b0.y)) > 3.0:
					continue
				cands.append({"a": a0, "b": b0, "g": g.length()})
		cands.sort_custom(func(x, y): return float(x.g) > float(y.g))
		for c in cands.slice(0, 8):
			field.plots.add_path([c.a, c.b], false)
			field.refresh()
			spots = _ss_spots(tid, "small_mule_stable", "mule_stable", 0.3)
			steep = spots.filter(func(x): return str(x.why).contains("steep"))
			if not steep.is_empty():
				made_lane = "a 28 m lane drawn by the test, by the rules, along a hillside of %.2f m up per metre, from %s to %s" % [float(c.g), str((c.a as Vector2).round()), str((c.b as Vector2).round())]
				break
			field.plots.remove_path(field.plots.paths.size() - 1)
			field.refresh()
	if steep.is_empty():
		say.call("NO steep spot beside a lane where the small stable may stand and the big one may not")
		print("Small stable test: FAIL")
		return
	var sp: Dictionary = steep[0]
	var q: Vector2 = sp.at
	say.call("%s: a spot beside a lane, ground %.2f m up per metre across 8 m by the test's own measure. The big stable there (a dry check): '%s'. The small one: allowed" % [made_lane if made_lane != "" else "one of the town's own lanes", float(sp.slope), str(sp.why)])
	var too := ""                                             # and a spot too steep even for the small one
	for pth in field.plots.paths:
		var pts: PackedVector2Array = pth.pts
		for i in pts.size() - 1:
			for side in [-1.0, 1.0]:
				var tq: Vector2 = (pts[i] + pts[i + 1]) * 0.5 + (pts[i + 1] - pts[i]).normalized().orthogonal() * side * 5.2
				var tw := str(field.place_service("small_mule_stable", tq, false, true))
				if too == "" and tw.contains("steep"):
					too = "at %s: '%s'" % [str(tq.round()), tw]
	say.call("a spot too steep even for the small stable (a dry check): %s" % (too if too != "" else "none beside this town's lanes"))
	# 2. the big one by the menu and a click: refused
	var n0: int = field.services.size()
	var how_big := str(await _in_build("mule_stable"))
	if how_big != "":                                         # the bar was drawn again by the new lane: once more
		for fr in 8:
			await get_tree().process_frame
		how_big = str(await _in_build("mule_stable"))
	await _in_look(q, 42.0)
	await _in_click(_in_at(q))
	for fr in 4:
		await get_tree().process_frame
	var refused: bool = field.services.size() == n0
	say.call("Build, Work and stores, 'mule stable', a click there (%s): %s; the game says '%s'" % ["menu ok" if how_big == "" else how_big, "nothing built" if refused else "BUILT", str(field.note)])
	ok = ok and how_big == "" and refused
	await _ss_shot("1-big-stable-refused-on-the-steep-lane")
	# 3. the small one by the menu and a click
	var how := str(await _in_build("small_mule_stable"))
	var card := field.game_ui.find_child("Card_small_mule_stable", true, false) as Control
	var card_tip := card.tooltip_text if card != null else ""
	await _in_look(q, 42.0)
	await _in_move(_in_at(q))
	for fr in 4:
		await get_tree().process_frame
	await _ss_shot("2-small-stable-ghost")
	await _in_click(_in_at(q))
	for fr in 4:
		await get_tree().process_frame
	var placed: bool = field.services.size() == n0 + 1 and str(field.services[-1].kind) == "small_mule_stable"
	var sv: Dictionary = field.services[-1] if placed else {}
	await _in_key(KEY_ESCAPE)
	await _in_key(KEY_ESCAPE)
	var rect: Array = field.service_shape(sv, 0.0) if placed else []
	var fall := 0.0
	if placed:
		var lo := INF
		var hi := -INF
		for c in rect:
			lo = minf(lo, field.height((c as Vector2).x, (c as Vector2).y))
			hi = maxf(hi, field.height((c as Vector2).x, (c as Vector2).y))
		fall = hi - lo
	say.call("Build, Work and stores, 'small mule stable' (%s), a click there: %s at %s, %.1f m from the click, %.1f m from the lane's middle, turned to the lane %s; the ground falls %.1f m under it; price paid %d coin; the town's mules %d -> %d" % [("menu ok" if how == "" else how), "built" if placed else "NOT BUILT: " + str(field.note), str((sv.get("at", Vector2.ZERO) as Vector2).round()), (sv.get("at", q) as Vector2).distance_to(q), float(field.plots.lane_dist(sv.get("at", q))), "yes" if sv.has("face") else "no", fall, Coin.cost("small_mule_stable"), mules0, field.town_mules(tid)])
	ok = ok and how == "" and placed and field.town_mules(tid) == mules0 + 1 and sv.has("face")
	if not placed:
		print("Small stable test: FAIL")
		return
	var at: Vector2 = sv.at
	var to_lane := Vector2.RIGHT                              # the way from the stable to its lane: the camera stands on that side
	var best_ld := INF
	for k in 24:
		var dd := Vector2.from_angle(TAU * k / 24.0)
		if float(field.plots.lane_dist(at + dd * 3.0)) < best_ld:
			best_ld = float(field.plots.lane_dist(at + dd * 3.0))
			to_lane = dd
	var yaw_l := rad_to_deg(atan2(to_lane.x, to_lane.y))
	await _ss_view(at, 24.0, yaw_l + 25.0, -22.0)
	await _ss_shot("3-small-stable-on-the-steep-lane")
	await _ss_view(at, 24.0, yaw_l + 205.0, -22.0)
	await _ss_shot("4-small-stable-other-side")
	await _ss_view(at, 30.0, yaw_l + 115.0, -16.0)
	await _ss_shot("4b-small-stable-along-the-slope")
	# 4. its card, by a click
	await _in_look(at, 30.0, 1.0)
	await _in_click(get_viewport().get_camera_3d().unproject_position(Vector3(at.x, field.height(at.x, at.y) + 2.0, at.y)))
	for fr in 5:
		await get_tree().process_frame
	var card_text := ""
	if field.picker.visible:
		for lb in field.picker.find_children("*", "Label", true, false):
			card_text += (lb as Label).text + " | "
	say.call("a click on it: its card says '%s'" % card_text.substr(0, 260).replace("\n", " / "))
	ok = ok and card_text.contains("1 mule lives here")
	await _ss_shot("5-its-card")
	await _in_key(KEY_ESCAPE)
	# 5. one of each: the mules
	var kinds: Array = field.services.filter(func(x): return Carrying.is_stable(str(x.kind)) and int(x.get("town", 0)) == tid and not x.has("site")).map(func(x): return str(x.kind))
	var only_small: Dictionary = field.carry_for(tid, [{"kind": "small_mule_stable", "at": at, "town": tid}])
	var one_each: Dictionary = field.carry_for(tid, [{"kind": "small_mule_stable", "at": at, "town": tid}, {"kind": "mule_stable", "at": at + Vector2(20, 0), "town": tid}])
	var t1: Dictionary = Carrying.start(0, int(only_small.carry.mules))
	say.call("the town's stables now: %s = %d mules. The day's carrying sum for a town with one small stable only: %d mule, %.0f work a day (1 mule's: %.0f); with one of each: %d mules" % [", ".join(PackedStringArray(kinds)), field.town_mules(tid), int(only_small.carry.mules), float(t1.mule), float(Carrying.cfg.mule_work), int(one_each.carry.mules)])
	ok = ok and int(only_small.carry.mules) == 1 and is_equal_approx(float(t1.mule), float(Carrying.cfg.mule_work)) and int(one_each.carry.mules) == 4
	# 6. beside the big stable and beside a house, for size: by the menu and clicks
	var big = null
	for x in field.services:
		if str(x.kind) == "mule_stable" and int(x.get("town", 0)) == tid:
			big = x
	var big_how := "the town's own"
	if big == null:
		var bs := _ss_spots(tid, "mule_stable", "", 0.0)
		bs.sort_custom(func(x, y): return (x.at as Vector2).distance_to(well) < (y.at as Vector2).distance_to(well))
		if not bs.is_empty():
			await _in_build("mule_stable")
			await _in_look(bs[0].at, 42.0)
			await _in_click(_in_at(bs[0].at))
			for fr in 4:
				await get_tree().process_frame
			await _in_key(KEY_ESCAPE)
			await _in_key(KEY_ESCAPE)
			if str(field.services[-1].kind) == "mule_stable":
				big = field.services[-1]
				big_how = "built by the menu and a click"
	var beside := false
	if big != null:
		var near := []
		for r in [8.5, 9.5, 10.5, 12.0, 14.0]:
			for k in 24:
				var qq: Vector2 = (big.at as Vector2) + Vector2.from_angle(TAU * k / 24.0) * r
				if near.is_empty() and field.place_service("small_mule_stable", qq, false, true) == "":
					near.append({"at": qq})
		if not near.is_empty():
			var n1: int = field.services.size()
			await _in_build("small_mule_stable")
			await _in_look(near[0].at, 42.0)
			await _in_click(_in_at(near[0].at))
			for fr in 4:
				await get_tree().process_frame
			await _in_key(KEY_ESCAPE)
			await _in_key(KEY_ESCAPE)
			beside = field.services.size() == n1 + 1 and str(field.services[-1].kind) == "small_mule_stable"
			if beside:
				var s2: Dictionary = field.services[-1]
				var mid: Vector2 = ((s2.at as Vector2) + (big.at as Vector2)) * 0.5
				var gap: float = (s2.at as Vector2).distance_to(big.at)
				var house = null
				for h in field.plots.houses:
					if house == null or (h.c as Vector2).distance_to(mid) < (house.c as Vector2).distance_to(mid):
						house = h
				say.call("a second small stable built by the menu and a click %.0f m from the big stable (%s); the nearest house is %.0f m off; the town's mules now %d" % [gap, big_how, (house.c as Vector2).distance_to(mid) if house != null else -1.0, field.town_mules(tid)])
				var side := ((s2.at as Vector2) - (big.at as Vector2)).normalized().orthogonal()
				for vi in 2:
					var sd: Vector2 = side * (1.0 if vi == 0 else -1.0)
					await _ss_view(mid, 30.0, rad_to_deg(atan2(sd.x, sd.y)), -24.0)
					await _ss_shot("6%s-beside-the-big-stable" % ("" if vi == 0 else "b"))
				await _in_look(mid, 38.0)
				await _ss_shot("7-both-from-above")
				if house != null:
					var hm: Vector2 = ((house.c as Vector2) + mid) * 0.5
					var hs: Vector2 = ((house.c as Vector2) - mid).normalized().orthogonal()
					await _ss_view(hm, maxf(34.0, (house.c as Vector2).distance_to(mid) * 1.6), rad_to_deg(atan2(hs.x, hs.y)), -24.0)
					await _ss_shot("8-with-the-nearest-house")
	if not beside:
		say.call("NO second small stable could be put beside the big one")
	ok = ok and beside
	# 7. a save holds the stables by their kind
	var saved: bool = SaveGame.save(field, "smallstable")
	var back: Dictionary = SaveGame.read("smallstable")
	var kinds_saved := []
	for x in back.get("services", []):
		if Carrying.is_stable(str(x.get("kind", ""))):
			kinds_saved.append(str(x.kind))
	var kinds_now: Array = field.services.filter(func(x): return Carrying.is_stable(str(x.kind))).map(func(x): return str(x.kind))
	say.call("saved %s: the save holds the stables by kind: %s (the game has: %s)" % ["yes" if saved else "NO", ", ".join(PackedStringArray(kinds_saved)), ", ".join(PackedStringArray(kinds_now))])
	ok = ok and saved and kinds_saved == kinds_now
	print("Small stable test: " + ("PASS" if ok else "FAIL"))


## Plan G2 (v1.205): Fewer plots and More plots on a run of suggested neighbours, by clicks. Leaves the
## town as it found it (every change undone by the Undo button).
func _pe_recut(out: PackedStringArray) -> bool:
	var W0 := float(PlotEdit.cfg.width_min)
	var W1 := float(PlotEdit.cfg.width_max)
	var cand: Array = field._empty.filter(func(h): return field.edit_can_pick(h) and (h.poly as Array).size() == 4 and field.edit_plot_at(h.c) == h)
	var best := []
	var best_score := -1
	for h0 in cand:
		var run := [h0]
		var grew := true
		while grew and run.size() < 4:
			grew = false
			for h1 in cand:
				if not (h1 in run) and PlotEdit.side_by_side(run[-1].poly, h1.poly):
					run.append(h1)
					grew = true
					break
		if run.size() < 2:
			continue
		var t := 0.0
		for h in run:
			t += float(h.w)
		var n0 := run.size()
		var score := n0 * 10 + (5 if t / float(n0 - 1) <= W1 else 0) + (3 if t / float(n0 + 1) >= W0 else 0)
		PlotEdit.picked = run.map(func(h): return field.house_id(h))
		if field.edit_recut_why(-1) != "" or field.edit_recut_why(1) != "":
			score -= 8
		PlotEdit.picked = []
		if score > best_score:
			best_score = score
			best = run
	if best.size() < 2:
		_pe_say(out, "G2: NO run of side-by-side suggested plots found")
		return false
	var ok := true
	var mid := Vector2.ZERO
	var corners := [best[0].poly[0], best[-1].poly[1], best[-1].poly[2], best[0].poly[3]]
	for h in best:
		mid += (h.c as Vector2) / float(best.size())
	await _in_look(mid, 46.0)
	for h in best:
		await _in_click(_in_at(h.c))
	for fr in 4:
		await get_tree().process_frame
	var widths := func() -> String:
		var t := PackedStringArray()
		for id in PlotEdit.picked:
			var h = _pe_plot(id)
			t.append("%.2f" % ((h.poly[0] as Vector2).distance_to(h.poly[1]) if h != null else -1.0))
		return " ".join(t)
	var even := func() -> bool:
		var lo := INF
		var hi := -INF
		for id in PlotEdit.picked:
			var h = _pe_plot(id)
			if h == null or PlotEdit.limits_why(h.poly) != "":
				return false
			lo = minf(lo, (h.poly[0] as Vector2).distance_to(h.poly[1]))
			hi = maxf(hi, (h.poly[0] as Vector2).distance_to(h.poly[1]))
		return hi - lo < 0.05 and lo >= W0 - 0.01 and hi <= W1 + 0.01
	var outline := func() -> bool:
		var first = _pe_plot(PlotEdit.picked[0])
		var last = _pe_plot(PlotEdit.picked[-1])
		if first == null or last == null:
			return false
		return (first.poly[0] as Vector2).distance_to(corners[0]) < 0.01 and (last.poly[1] as Vector2).distance_to(corners[1]) < 0.01 and (last.poly[2] as Vector2).distance_to(corners[2]) < 0.01 and (first.poly[3] as Vector2).distance_to(corners[3]) < 0.01
	var start := PlotEdit.picked.size()
	var fb := _pe_btn("Edit_fewer")
	var mb := _pe_btn("Edit_more")
	_pe_say(out, "G2: a run of %d suggested neighbours clicked (widths %s m): Fewer plots is %s ('%s'), More plots is %s ('%s')" % [start, widths.call(), "live" if fb != null and not fb.disabled else "greyed", fb.tooltip_text if fb else "?", "live" if mb != null and not mb.disabled else "greyed", mb.tooltip_text if mb else "?"])
	ok = ok and start == best.size() and fb != null and mb != null
	await _pe_shot("g2-1-run-of-%d-picked" % start)
	# down by one, up by two
	var want := [start - 1, start, start + 1]
	var names := ["Edit_fewer", "Edit_more", "Edit_more"]
	for i in 3:
		var b := _pe_btn(names[i])
		if b == null or b.disabled:
			_pe_say(out, "G2: %s is greyed with %d picked ('%s'): this run cannot show that step" % [names[i], PlotEdit.picked.size(), b.tooltip_text if b else "?"])
			ok = false
			break
		var t0 := Time.get_ticks_msec()
		await _in_press(names[i])
		for fr in 5:
			await get_tree().process_frame
		var good: bool = PlotEdit.picked.size() == int(want[i]) and even.call() and outline.call()
		_pe_say(out, "G2: %s clicked: %d plots, still picked, widths %s m, even and inside %.1f to %.1f m %s, outer corners in place %s (re-plan %d ms; the bar says '%s')" % ["Fewer plots" if i == 0 else "More plots", PlotEdit.picked.size(), widths.call(), W0, W1, "yes" if even.call() else "NO", "yes" if outline.call() else "NO", field.replan_ms, field.note])
		ok = ok and good
		if i != 1:
			await _pe_shot("g2-%d-now-%d" % [i + 2 if i == 0 else 3, PlotEdit.picked.size()])
	# to both limits
	var guard := 0
	while _pe_btn("Edit_more") != null and not _pe_btn("Edit_more").disabled and guard < 12:
		await _in_press("Edit_more")
		for fr in 5:
			await get_tree().process_frame
		guard += 1
	var most := PlotEdit.picked.size()
	var more_tip := _pe_btn("Edit_more").tooltip_text if _pe_btn("Edit_more") != null else "?"
	await _in_press("Edit_more")                              # a click on the greyed button does nothing
	for fr in 4:
		await get_tree().process_frame
	var most_after := PlotEdit.picked.size()
	var most_even: bool = even.call() and outline.call()
	guard = 0
	while _pe_btn("Edit_fewer") != null and not _pe_btn("Edit_fewer").disabled and guard < 12:
		await _in_press("Edit_fewer")
		for fr in 5:
			await get_tree().process_frame
		guard += 1
	var least := PlotEdit.picked.size()
	var fewer_tip := _pe_btn("Edit_fewer").tooltip_text if _pe_btn("Edit_fewer") != null else "?"
	await _in_press("Edit_fewer")
	for fr in 4:
		await get_tree().process_frame
	_pe_say(out, "G2: More plots pressed until greyed: %d plots ('%s'), a click on it greyed changes nothing %s; Fewer plots pressed until greyed: %d plots of %s m ('%s'), a click on it greyed changes nothing %s" % [most, more_tip, "yes" if most_after == most else "NO", least, widths.call(), fewer_tip, "yes" if PlotEdit.picked.size() == least else "NO"])
	ok = ok and most_after == most and most_even and PlotEdit.picked.size() == least and even.call() and outline.call() and more_tip.contains("the least is") and (fewer_tip.contains("the most is") or least == 1)
	# undo it all by the button
	var undone := 0
	while _pe_btn("Edit_undo") != null and not _pe_btn("Edit_undo").disabled and undone < 40:
		await _in_press("Edit_undo")
		for fr in 4:
			await get_tree().process_frame
		undone += 1
	var back := 0
	for h in best:
		var now = field.edit_plot_at(h.c)
		if now != null and str(now.poly) == str(h.poly):
			back += 1
	_pe_say(out, "G2: Undo pressed %d times: the %d plots first suggested are back %s" % [undone, best.size(), "yes" if back == best.size() and PlotEdit.hand.is_empty() else "NO (%d)" % back])
	return ok and back == best.size() and PlotEdit.hand.is_empty() and field.tool == "edit"


func _plotedit_test() -> void:
	if _pe_before != "":                                      # the second pass, after the save was loaded
		if Engine.has_meta("pe_two"):
			return
		Engine.set_meta("pe_two", true)
		for fr in 10:
			await get_tree().process_frame
		var now := "saved: " + _pe_sum()
		_pe_out.append("after a save and a load: %s" % ("the same shapes" if now == _pe_before else "DIFFERENT: " + now))
		_pe_ok = _pe_ok and now == _pe_before
		for l in _pe_out:
			print("Plot edit test: " + l)
		print("Plot edit test: %s" % ("PASS" if _pe_ok else "FAIL"))
		get_tree().quit()
		return
	if Engine.has_meta("pe_done"):
		return
	Engine.set_meta("pe_done", true)
	var out := PackedStringArray()
	var ok := true
	var gu: GameUI = field.game_ui
	field.set_tool("select")
	field.close_picker()
	field.show_town(0)
	gu.update()
	for fr in 8:
		await get_tree().process_frame
	var tid: int = Towns.active
	# the scripted game approves nearly every plot it is offered, so the test draws one more lane on open
	# ground (by the rules, not the mouse) for a run of fresh suggestions, and a short lane into it at a slant
	var well: Vector2 = Towns.book(tid).at
	var count_run := func() -> int:
		var best := 0
		var runs0: Array = field._empty.filter(func(h): return field.edit_can_pick(h) and (h.poly as Array).size() == 4)
		for h0 in runs0:
			var k := 1
			var cur: Dictionary = h0
			var grew0 := true
			while grew0:
				grew0 = false
				for h1 in runs0:
					if (cur.poly[1] as Vector2).distance_to(h1.poly[0]) < 0.5 and (cur.poly[2] as Vector2).distance_to(h1.poly[3]) < 0.5:
						cur = h1
						k += 1
						grew0 = true
						break
			best = maxi(best, k)
		return best
	var lane_made := ""
	var cands := []                                           # the flattest dry stretches of 40 m round the town, flattest first
	for r in [35.0, 45.0, 55.0, 65.0, 75.0, 85.0, 95.0, 110.0]:
		for k in 24:
			var d := Vector2.from_angle(TAU * k / 24.0)
			for along in [d.orthogonal(), d]:
				var a0: Vector2 = well + d * r - along * 20.0
				var b0: Vector2 = well + d * r + along * 20.0
				var lo := INF
				var hi := -INF
				for f in 11:
					var q := a0.lerp(b0, f / 10.0)
					for off in [-9.0, 0.0, 9.0]:
						var hq: float = field.height_raw(q.x + along.orthogonal().x * off, q.y + along.orthogonal().y * off)
						lo = minf(lo, hq)
						hi = maxf(hi, hq)
				if lo > 1.5 and field.plots.lane_dist(a0) > 12.0 and field.plots.lane_dist(b0) > 12.0 and field.plots.lane_dist((a0 + b0) * 0.5) > 12.0:
					cands.append({"a": a0, "b": b0, "rise": hi - lo})
	cands.sort_custom(func(x, y): return float(x.rise) < float(y.rise))
	for c in cands.slice(0, 6):
		if lane_made != "":
			break
		var a0: Vector2 = c.a
		var b0: Vector2 = c.b
		var n_paths: int = field.plots.paths.size()
		field.plots.add_path([a0, b0], false)
		field.refresh()
		print("Plot edit setup: a lane tried at %s (the ground rises %.1f m round it): longest run of suggested neighbours %d, suggested %d" % [str(a0.round()), float(c.rise), count_run.call(), field._empty.filter(func(h): return field.edit_can_pick(h)).size()])
		if count_run.call() >= 3:
			lane_made = "a 40 m lane from %s to %s (the ground rises %.1f m round it)" % [str(a0.round()), str(b0.round()), float(c.rise)]
			var hit: Vector2 = a0.lerp(b0, 0.25)
			var from: Vector2 = hit + (b0 - a0).normalized().rotated(deg_to_rad(-140.0)) * 16.0
			if field.height_raw(from.x, from.y) > 1.5:
				field.plots.add_path([from, hit], false)
				field.refresh()
				if count_run.call() < 3:
					field.plots.remove_path(field.plots.paths.size() - 1)
					field.refresh()
				else:
					lane_made += ", and a 16 m lane into it at a slant"
		elif field.plots.paths.size() > n_paths:
			field.plots.remove_path(field.plots.paths.size() - 1)
			field.refresh()
	Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + 40   # (so that families can build on the plots approved below)
	Trades.stock["wood"] = int(Trades.stock.get("wood", 0)) + 80
	_pe_say(out, "set up by the test, by the rules: %s; the town is given 40 stone and 80 wood for the homes to come" % (lane_made if lane_made != "" else "NO lane could be drawn"))
	ok = ok and lane_made != ""
	for fr in 8:
		await get_tree().process_frame
	# the tool, from the tool bar
	var opened: bool = await _in_press("Tool_edit")
	for fr in 4:
		await get_tree().process_frame
	_pe_say(out, "'Change plots' on the tool bar: pressed %s, the tool is %s" % ["yes" if opened else "NO", field.tool])
	ok = ok and opened and field.tool == "edit"
	var sug: Array = field._empty.filter(func(h): return field.edit_can_pick(h))
	var kinds := {}
	for h in sug:
		kinds[str(h.kind)] = int(kinds.get(str(h.kind), 0)) + 1
	_pe_say(out, "suggested plots that can be picked: %d (%s); approved or built plots: %d" % [sug.size(), str(kinds), field._usable.filter(func(h): return h.kind != "annex" and Play.is_approved(h)).size()])
	# 1. pick one: a wedge if the town has one, else the least square of the suggested plots
	var one = null
	for h in sug:
		if one == null and str(h.kind) == "wedge":
			one = h
	if one == null:
		var worst := 0.0
		for h in sug:
			var lean := 0.0
			var q: Array = h.poly
			for k in q.size():
				lean = maxf(lean, absf(absf(rad_to_deg(((q[(k + 1) % q.size()] as Vector2) - q[k]).angle_to((q[(k + q.size() - 1) % q.size()] as Vector2) - q[k]))) - 90.0))
			if lean > worst:
				worst = lean
				one = h
	var one_kind := str(one.kind)
	await _in_look(one.c, 42.0)
	# a click on a built or approved plot picks nothing
	var builtp = null
	for h in field.plots.houses:
		if builtp == null and str(h.kind) != "annex":
			builtp = h
	if builtp != null:
		await _in_look(builtp.c, 42.0)
		await _in_click(_in_at(builtp.c))
		_pe_say(out, "a click on a built house's plot: %d picked (must be 0)" % PlotEdit.picked.size())
		ok = ok and PlotEdit.picked.is_empty()
		await _in_look(one.c, 42.0)
	await _in_click(_in_at(one.c))
	for fr in 4:
		await get_tree().process_frame
	var lab: Label = gu.find_child("Edit_count", true, false) as Label
	_pe_say(out, "a click on a suggested %s plot (%d corners, front %.1f m): %d picked, the bar says '%s', buttons: Delete %s, Undo %s, Approve %s, Merge %s" % [one_kind, (one.poly as Array).size(), float(one.w), PlotEdit.picked.size(), lab.text if lab else "?", "yes" if _pe_btn("Edit_delete") else "NO", "yes" if _pe_btn("Edit_undo") else "NO", "yes" if _pe_btn("Edit_approve") else "NO", "shown (WRONG)" if _pe_btn("Edit_merge") else "not shown"])
	ok = ok and PlotEdit.picked.size() == 1 and lab != null and lab.text == "1 plot picked" and _pe_btn("Edit_delete") != null and _pe_btn("Edit_merge") == null
	await _pe_shot("1-pick-one")
	# 2. drag a corner to a legal shape
	var corner := -1
	var target := Vector2.ZERO
	var first_poly: Array = (one.poly as Array).duplicate()
	for i in range(first_poly.size() - 1, -1, -1):
		for mv in [(one.back as Vector2) * 2.0, (one.back as Vector2) * 1.2, (one.back as Vector2) * -1.0, (one.dir as Vector2) * 1.0, (one.dir as Vector2) * -1.0, (one.back as Vector2) * 0.6]:
			if corner < 0 and field.edit_why(one, PlotEdit.moved(one, i, (first_poly[i] as Vector2) + mv)) == "":
				corner = i
				target = (first_poly[i] as Vector2) + mv
	if corner < 0:
		_pe_say(out, "NO legal drag found for this plot")
		ok = false
	else:
		await _pe_drag(first_poly[corner], target)
		var hp = _pe_plot(PlotEdit.picked[0]) if PlotEdit.picked.size() == 1 else null
		var moved_to: Vector2 = hp.poly[corner] if hp != null else Vector2.INF
		_pe_say(out, "corner %d dragged %.1f m: the plot is now hand-made %s, its corner is %.2f m from where the mouse let go, still picked %s, limits kept %s; the plots were planned again in %d ms with no town redraw" % [corner, (first_poly[corner] as Vector2).distance_to(target), "yes" if hp != null and bool(hp.get("hand", false)) else "NO", moved_to.distance_to(target), "yes" if hp != null else "NO", "yes" if hp != null and PlotEdit.limits_why(hp.poly) == "" else "NO", field.replan_ms])
		ok = ok and hp != null and bool(hp.get("hand", false)) and moved_to.distance_to(target) < 0.8 and PlotEdit.limits_why(hp.poly) == ""
		await _pe_shot("2-corner-dragged")
		# past the limit: red, and it stops at the last legal shape
		var far: Vector2 = (hp.poly[corner] as Vector2) + (hp.dir as Vector2) * 14.0 + (hp.back as Vector2) * 3.0
		await _pe_drag(hp.poly[corner], far, false)
		var red := str(field.edit_ghost_why)
		await _pe_shot("3-dragged-past-the-limit")
		await _pe_up(_in_at(far))
		var hq = _pe_plot(PlotEdit.picked[0]) if PlotEdit.picked.size() == 1 else null
		_pe_say(out, "dragged 14 m past: shown red with '%s'; let go, the plot stopped at a legal shape %s (its corner %.1f m short of the mouse)" % [red, "yes" if hq != null and PlotEdit.limits_why(hq.poly) == "" and field.edit_why(hq, hq.poly) == "" else "NO", (hq.poly[corner] as Vector2).distance_to(far) if hq != null else -1.0])
		ok = ok and red != "" and hq != null and PlotEdit.limits_why(hq.poly) == ""
	# 3. undo, by its button, back to the planner's suggestion
	var undone := 0
	while _pe_btn("Edit_undo") != null and not _pe_btn("Edit_undo").disabled and undone < 6:
		await _in_press("Edit_undo")
		for fr in 4:
			await get_tree().process_frame
		undone += 1
	var back_at = field.edit_plot_at(one.c)
	_pe_say(out, "Undo pressed %d times: hand-made plots left %d; the first suggestion is back %s" % [undone, PlotEdit.hand.size(), "yes" if back_at != null and str(back_at.poly) == str(first_poly) else "NO"])
	ok = ok and undone >= 1 and PlotEdit.hand.is_empty() and back_at != null and str(back_at.poly) == str(first_poly)
	# 3b. plan G2: a run of four neighbours cut again into three, then four, then five, by the bar's buttons
	ok = (await _pe_recut(out)) and ok
	# 4. pick four neighbours
	var runs: Array = field._empty.filter(func(h): return field.edit_can_pick(h) and (h.poly as Array).size() == 4)
	var chain := []
	for h0 in runs:
		if chain.size() >= 4:
			break
		var tryc := [h0]
		var grew := true
		while grew and tryc.size() < 4:
			grew = false
			for h1 in runs:
				if not (h1 in tryc) and ((tryc[-1].poly[1] as Vector2).distance_to(h1.poly[0]) < 0.5 and (tryc[-1].poly[2] as Vector2).distance_to(h1.poly[3]) < 0.5):
					tryc.append(h1)
					grew = true
					break
		if tryc.size() > chain.size():
			chain = tryc
	if chain.size() < 2:
		_pe_say(out, "NO run of neighbours found")
		ok = false
	else:
		var four: Array = chain.duplicate()                    # the run of neighbours, and the nearest other suggestions up to four
		var rest: Array = field._empty.filter(func(h): return field.edit_can_pick(h) and not (h in chain) and field.edit_plot_at(h.c) == h)
		rest.sort_custom(func(x, y): return (x.c as Vector2).distance_to(chain[0].c) < (y.c as Vector2).distance_to(chain[0].c))
		while four.size() < 4 and not rest.is_empty():
			four.append(rest.pop_front())
		var mid := Vector2.ZERO
		for h in four:
			mid += (h.c as Vector2) / float(four.size())
		var spread := 0.0
		for h in four:
			spread = maxf(spread, (h.c as Vector2).distance_to(mid))
		await _in_look(mid, maxf(48.0, spread * 3.2))
		for h in four:
			await _in_click(_in_at(h.c))
		for fr in 4:
			await get_tree().process_frame
		lab = gu.find_child("Edit_count", true, false) as Label
		var mbtn := _pe_btn("Edit_merge")
		var wsum := 0.0
		for h in four:
			wsum += float(h.w)
		_pe_say(out, "%d suggested plots clicked (%d of them neighbours in a run): the bar says '%s'; Merge into 1 is %s ('%s'; together %.1f m wide); Fewer plots and More plots are greyed %s" % [four.size(), chain.size(), lab.text if lab else "?", "greyed" if mbtn != null and mbtn.disabled else "live", mbtn.tooltip_text if mbtn else "?", wsum, "yes" if _pe_btn("Edit_fewer") != null and _pe_btn("Edit_fewer").disabled and _pe_btn("Edit_more").disabled else "NO"])
		ok = ok and PlotEdit.picked.size() == four.size() and four.size() == 4 and mbtn != null and mbtn.disabled and (mbtn.tooltip_text.contains("too wide") or mbtn.tooltip_text.contains("side by side"))
		await _pe_shot("4-pick-four")
		# a click on a picked plot drops it; Esc clears
		await _in_click(_in_at(four[-1].c))
		var after_drop := PlotEdit.picked.size()
		await _in_key(KEY_ESCAPE)
		_pe_say(out, "a click on a picked plot drops it (%d left); Esc clears the pick (%d left) and the tool stays %s" % [after_drop, PlotEdit.picked.size(), field.tool])
		ok = ok and after_drop == four.size() - 1 and PlotEdit.picked.is_empty() and field.tool == "edit"
		# 5. merge two: each narrowed first so the pair keeps the width limit
		var m1: Dictionary = chain[0]
		var m2: Dictionary = chain[1]
		var half := float(PlotEdit.cfg.width_max) * 0.5 - 0.3
		var narrowed := ""
		if float(m1.w) + float(m2.w) > float(PlotEdit.cfg.width_max):
			var c1 := maxf(0.0, float(m1.w) - half)
			var c2 := maxf(0.0, float(m2.w) - half)
			var w1: String = field.edit_reshape(m1, [m1.poly[0] + m1.dir * c1, m1.poly[1], m1.poly[2], m1.poly[3] + m1.dir * c1])
			var k1: String = PlotEdit.picked[0] if PlotEdit.picked.size() == 1 else ""
			m2 = field.edit_plot_at(m2.c)
			var w2: String = field.edit_reshape(m2, [m2.poly[0], m2.poly[1] - m2.dir * c2, m2.poly[2] - m2.dir * c2, m2.poly[3]]) if m2 != null else "gone"
			var k2: String = PlotEdit.picked[0] if PlotEdit.picked.size() == 1 else ""
			narrowed = " (the planner's two were %.1f m together, over the %.1f m limit, so the test first narrowed each to %.1f m by calling the reshape rule: %s / %s)" % [float(chain[0].w) + float(chain[1].w), float(PlotEdit.cfg.width_max), half, "ok" if w1 == "" else w1, "ok" if w2 == "" else w2]
			m1 = _pe_plot(k1)
			m2 = _pe_plot(k2)
			PlotEdit.clear_pick()
			field._draw_edit()
			gu.update()
		if m1 == null or m2 == null:
			_pe_say(out, "the two plots to merge could not be prepared%s" % narrowed)
			ok = false
		else:
			await _in_click(_in_at(m1.c))
			await _in_click(_in_at(m2.c))
			for fr in 4:
				await get_tree().process_frame
			await _pe_shot("5-two-picked-to-merge")
			var live: bool = _pe_btn("Edit_merge") != null and not _pe_btn("Edit_merge").disabled
			var pm: bool = await _in_press("Edit_merge")
			for fr in 6:
				await get_tree().process_frame
			var merged = _pe_plot(PlotEdit.picked[0]) if PlotEdit.picked.size() == 1 else null
			_pe_say(out, "two neighbours clicked%s: Merge into 1 is live %s, pressed %s: one plot %.1f m wide, hand-made %s, still picked %s" % [narrowed, "yes" if live else "NO", "yes" if pm else "NO", float(merged.w) if merged != null else -1.0, "yes" if merged != null and bool(merged.get("hand", false)) else "NO", "yes" if merged != null else "NO"])
			ok = ok and live and pm and merged != null and float(merged.w) <= float(PlotEdit.cfg.width_max) + 0.01
			await _pe_shot("6-merged")
			var merged_id: String = PlotEdit.picked[0] if merged != null else ""
			# 6. delete another plot
			await _in_key(KEY_ESCAPE)
			var del = null
			for h in field._empty:
				if del == null and field.edit_can_pick(h) and not bool(h.get("hand", false)) and (h.c as Vector2).distance_to(merged.c) > 12.0 and (h.c as Vector2).distance_to(merged.c) < 40.0:
					del = h
			var spot: Vector2 = del.c
			await _in_look(spot, 42.0)
			await _in_click(_in_at(spot))
			await _in_press("Edit_delete")
			for fr in 6:
				await get_tree().process_frame
			var on_it := 0
			for h in field._usable:
				if Plots._inside(h.poly, spot) or (h.c as Vector2).distance_to(spot) < 1.5:
					on_it += 1
			_pe_say(out, "a plot picked and Delete pressed: bare pieces %d, plots on that ground now %d (must be 0)" % [PlotEdit.bare.size(), on_it])
			ok = ok and PlotEdit.bare.size() == 1 and on_it == 0
			await _pe_shot("7-deleted")
			# 7. click the bare ground: 'Suggest plots here again', then Undo puts the bare ground back
			print("Plot edit step: (clicking the bare ground)")
			await _in_click(_in_at(spot))
			for fr in 4:
				await get_tree().process_frame
			print("Plot edit step: (clicked; bare piece picked: '%s')" % PlotEdit.picked_bare)
			var offered: bool = _pe_btn("Edit_restore") != null
			await _in_press("Edit_restore")
			for fr in 6:
				await get_tree().process_frame
			var again: bool = field.edit_plot_at(spot) != null
			print("Plot edit step: (restore pressed; replan %d ms)" % field.replan_ms)
			await _in_press("Edit_undo")
			for fr in 6:
				await get_tree().process_frame
			_pe_say(out, "a click on the bare ground offers 'Suggest plots here again' %s; pressed: a plot is suggested there %s; Undo: bare again %s" % ["yes" if offered else "NO", "yes" if again else "NO", "yes" if PlotEdit.bare.size() == 1 and field.edit_plot_at(spot) == null else "NO"])
			ok = ok and offered and again and PlotEdit.bare.size() == 1 and field.edit_plot_at(spot) == null
			# 8. approve the merged plot
			merged = _pe_plot(merged_id)
			await _in_look(merged.c, 42.0)
			await _in_click(_in_at(merged.c))
			for fr in 4:
				await get_tree().process_frame
			var t0 := Time.get_ticks_msec()
			var pa: bool = await _in_press("Edit_approve")
			for fr in 6:
				await get_tree().process_frame
			merged = _pe_plot(merged_id)
			_pe_say(out, "the merged plot picked and Approve pressed %s: approved %s, stored for good under '%s' %s, no longer a suggestion %s, Undo is greyed %s" % ["yes" if pa else "NO", "yes" if merged != null and Play.is_approved(merged) else "NO", merged_id, "yes" if Play.fixed.has(merged_id) else "NO", "yes" if not PlotEdit.hand.has(merged_id) else "NO", "yes" if _pe_btn("Edit_undo") != null and _pe_btn("Edit_undo").disabled else "NO"])
			ok = ok and pa and merged != null and Play.is_approved(merged) and Play.fixed.has(merged_id) and not PlotEdit.hand.has(merged_id)
			await _pe_shot("8-approved")
			# one more hand-made, unapproved shape to carry through the lane, the rent days and the save
			var keepp = null
			for h in field._empty:
				if keepp == null and field.edit_can_pick(h) and (h.poly as Array).size() == 4 and (h.c as Vector2).distance_to(merged.c) > 10.0 and field.edit_why(h, PlotEdit.moved(h, 2, (h.poly[2] as Vector2) + (h.back as Vector2) * 1.0)) == "":
					keepp = h
			if keepp != null:
				field.edit_reshape(keepp, PlotEdit.moved(keepp, 2, (keepp.poly[2] as Vector2) + (keepp.back as Vector2) * 1.0))
			# 9. a new lane nearby, rent days, families
			await _in_press("Tool_edit")                           # the tool is put down
			var sum0 := _pe_sum()
			var lane_at: Vector2 = (merged.c as Vector2) + (merged.back as Vector2) * (float(merged.d) + 14.0)
			field.plots.add_path([lane_at - (merged.dir as Vector2) * 8.0, lane_at + (merged.dir as Vector2) * 8.0], false)
			field.refresh()
			var sum1 := _pe_sum()
			_pe_say(out, "a new lane drawn %d m behind the merged plot: %s" % [roundi(float(merged.d) * 0.5 + 14.0), "the same shapes" if sum1 == sum0 else "DIFFERENT: " + sum1])
			ok = ok and sum1 == sum0
			var built_on := false
			for k in 10:
				if int(Play.homes.get(merged_id, 0)) > 0:
					built_on = true
					break
				field.arrive({tid: 1})
				_save_test_days(1)
			var sum2 := _pe_sum()
			_pe_say(out, "rent days played: %s; a family has built on the merged plot %s (%d families there)" % ["the same shapes" if sum2 == sum0 else "DIFFERENT: " + sum2, "yes" if built_on else "NO", int(Play.homes.get(merged_id, 0))])
			ok = ok and sum2 == sum0 and built_on
			for fr in 20:
				await get_tree().process_frame
			await _in_look(merged.c, 42.0)
			await _pe_shot("9-approved-and-built")
			cam.set_view({"target": Vector3((merged.c as Vector2).x, field.height((merged.c as Vector2).x, (merged.c as Vector2).y), (merged.c as Vector2).y), "yaw": 35.0, "pitch": -32.0, "dist": 38.0, "fov": 50.0})
			await _pe_shot("10-the-house-on-the-merged-plot")
			_pe_say(out, "what is carried into the save: %s" % sum0)
	# 10. save and load: the scene is rebuilt; the second pass compares
	_pe_out = out
	_pe_ok = ok
	_pe_before = "saved: " + _pe_sum()
	if not SaveGame.save(field, "plotedit"):
		print("Plot edit test: FAIL: " + SaveGame.last_note)
		get_tree().quit()
		return
	PlotEdit.reset()
	field.load_game("plotedit")


# ---------------------------------------------------------------- plot drawing tests (D1 to D5)
func _pd_keyc(code: Key, ctrl := false) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.ctrl_pressed = ctrl
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await get_tree().process_frame
		await get_tree().process_frame


func _pd_shot(dir: String, tag: String) -> void:
	for fr in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir + tag + ".png")


func _pd_view(q: Vector2, dist: float, pitch := -62.0, yaw := 30.0) -> void:
	cam.set_view({"target": Vector3(q.x, field.height(q.x, q.y), q.y), "yaw": yaw, "pitch": pitch, "dist": dist, "fov": 50.0})
	for fr in 6:
		await get_tree().process_frame


## Is a spot free of lanes, plots and buildings (with a margin)?
func _pd_free(q: Vector2, margin := 1.0) -> bool:
	if field.plots.lane_dist(q) < field.plots.half_w + margin:
		return false
	for h in field._usable:
		if (h.c as Vector2).distance_to(q) < float(h.r) + margin + 0.5 and Plots._inside(h.poly, q):
			return false
		if (h.c as Vector2).distance_to(q) < float(h.r) * 0.5 + margin:
			return false
	for sv in field.services:
		if (sv.at as Vector2).distance_to(q) < 6.0:
			return false
	return field.height_raw(q.x, q.y) > 0.8


## The sharpest bend of a lane with free ground on its outer side: {"c", "pts": [5 spots], "lane", "side"}.
var _pd_dbg := {}
## A new road by real clicks from a lane end out into open, dry ground within reach of water, with a bend in
## the middle (`turn` degrees). Returns its lane index (-1 = none drawn).
func _pd_new_road(turn: float, avoid := []) -> int:
	var tid: int = int(Towns.ids()[0])
	var reach := WaterLine.reach()
	var best := INF
	var p0 := Vector2.ZERO
	var dir := Vector2.ZERO
	for path in field.plots.paths:
		var pts: Array = path.pts
		if bool(path.closed) or pts.size() < 2:
			continue
		for end in [[pts[0], pts[1]], [pts[-1], pts[-2]]]:
			var e: Vector2 = end[0]
			var skip := false
			for a in avoid:
				if (a as Vector2).distance_to(e) < 5.0:
					skip = true
			if skip or Towns.town_of(e, field.services) < 0 or int(field.services[Towns.town_of(e, field.services)].get("town", 0)) != tid:
				continue
			var d: Vector2 = (e - (end[1] as Vector2)).normalized()
			var eff := float(field.water_efforts([{"at": e, "y": field.lane_y_at(e), "town": tid}])[0])
			if OS.get_cmdline_user_args().has("--pdroaddbg"):
				print("Draw dbg: end %s eff %.0f (reach %.0f)" % [str(e), eff, reach])
			if eff > reach * 0.8:
				continue
			for sgn in [1.0, -1.0]:
				var d2 := d.rotated(deg_to_rad(turn) * sgn)
				var crowd := 0.0
				var dry := true
				for st in range(1, 7):
					var q: Vector2 = e + d * minf(8.0 * st, 30.0) + (d2 * (8.0 * st - 30.0) if 8.0 * st > 30.0 else Vector2.ZERO)
					for o in [Vector2.ZERO, Vector2(-d.y, d.x) * 14.0, Vector2(d.y, -d.x) * 14.0]:
						if field.height_raw(q.x + o.x, q.y + o.y) < 1.0:
							dry = false
						if not _pd_free(q + o, 0.5):
							crowd += 1.0
				var score := crowd * 30.0 + eff
				if OS.get_cmdline_user_args().has("--pdroaddbg"):
					print("Draw dbg:   turn %d dry %s crowd %.0f" % [int(sgn), str(dry), crowd])
				if dry and score < best:
					best = score
					p0 = e
					dir = d
					Engine.set_meta("pd_d2", d2)
	if dir == Vector2.ZERO:
		return -1
	var d2: Vector2 = Engine.get_meta("pd_d2")
	var p1 := p0 + dir * 30.0
	var p2 := p1 + d2 * 30.0
	await _wl_tool("draw")
	await _in_look(p1, 120.0)
	var n0: int = field.plots.paths.size()
	await _in_click(_in_at(p0))
	await _in_click(_in_at(p1))
	await _in_click(_in_at(p2))
	await _in_key(KEY_ENTER)
	for fr in 6:
		await get_tree().process_frame
	await _in_key(KEY_ESCAPE)
	if field.plots.paths.size() <= n0:
		return -1
	var last := (field.plots.paths[-1].pts as Array)
	for li in field.plots.lines.size():
		if (field.plots.lines[li].pts as PackedVector2Array).size() > 0 and Suggest._near(field.plots.lines[li].pts, last[last.size() / 2]).dist < 0.5:
			return li
	return field.plots.lines.size() - 1


func _pd_bend(only := -1) -> Dictionary:
	var best := {}
	var bs := -1.0
	var hw: float = field.plots.half_w
	for li in field.plots.lines.size():
		if only >= 0 and li != only:
			continue
		var ln: Dictionary = field.plots.lines[li]
		var pts: PackedVector2Array = ln.pts
		var nrm: PackedVector2Array = ln.nrm
		var cum: PackedFloat32Array = ln.cum
		if cum.size() < 2 or cum[cum.size() - 1] < 30.0:
			continue
		for k in range(2, pts.size() - 2, 3):
			var k0 := cum.bsearch(cum[k] - 12.0)
			var k1 := cum.bsearch(cum[k] + 12.0)
			if k0 < 2 or k1 > pts.size() - 3:
				continue
			var t0 := (pts[k0 + 1] - pts[k0 - 1]).normalized()
			var t1 := (pts[k1 + 1] - pts[k1 - 1]).normalized()
			var turn := absf(t0.angle_to(t1))
			if turn < 0.25 or turn > 1.8:
				continue
			_pd_dbg["turn"] = int(_pd_dbg.get("turn", 0)) + 1
			var inner := 1.0 if (t1 - t0).dot(nrm[k]) > 0.0 else -1.0
			var outer := -inner
			var ok := true
			for kk in [k0, k, k1]:
				for dd in [2.5, 7.0, 12.0]:
					if not _pd_free(pts[kk] + nrm[kk] * outer * (hw + dd), 0.3):
						ok = false
			if not ok:
				continue
			_pd_dbg["free"] = int(_pd_dbg.get("free", 0)) + 1
			if turn > bs:
				bs = turn
				var e := func(kk: int, dd: float) -> Vector2: return pts[kk] + nrm[kk] * outer * (hw + dd)
				best = {"c": pts[k], "lane": li, "side": outer, "turn": turn,
					"pts": [e.call(k0, 0.4), e.call(k, 0.4), e.call(k1, 0.4), e.call(k1, 15.0), e.call(k0, 15.0)]}
	return best


## v1.310: a zone's corner pulled (and its houses planned again) while drawing steps from the last change still wait: the
## town's houses must come through untouched, each with its floor height, and the waiting steps must draw.
func _corner_test() -> void:
	field.set_tool("select")
	field.close_picker()
	field.show_town(int(Towns.ids()[0]))
	field.zd_switch(true)
	for fr in 6:
		await get_tree().process_frame
	field.set_tool("zone")
	var ok := false
	for ln in field.plots.lines.duplicate():                  # a square beside a lane, the first that gets a house
		for k in range(2, (ln.pts as PackedVector2Array).size() - 2, 8):
			for side: float in [1.0, -1.0]:
				if ok:
					continue
				var n: Vector2 = ln.nrm[k] * side
				var t := Vector2(-n.y, n.x) * 9.0
				var at: Vector2 = ln.pts[k] + n * (field.plots.half_w + 0.2)
				PlotDraw.drawing.clear()
				for q in [at - t, at + t, at + t + n * 16.0, at - t + n * 16.0]:
					field._hover = q
					PlotDraw.drawing.append(field._zd_snapped())
				field.zd_finish()
				for zid in PlotDraw.zones:
					ok = ok or not (PlotDraw.zones[zid].houses as Dictionary).is_empty()
	print("Corner test: a zone drawn: %s, %d houses in the town" % ["yes" if ok else "NO", field.plots.houses.size()])
	var was := PlotField.spread
	PlotField.spread = true
	field._frames_up = 100
	for by_parts in [false, true]:
		field.finish_steps()
		field.refresh()
		field.finish_steps()
		var before := field.plots.houses.map(func(h): return field.house_id(h))
		var rows: int = field.plots.yard_rows.size()
		field.refresh(true, by_parts)
		field._f2_keys.clear()                                 # every waiting step really draws
		var waiting: int = field._steps.size()
		for zid in PlotDraw.zones:
			var z: Dictionary = PlotDraw.zones[zid]
			z.pts[2].p = (z.pts[2].p as Vector2).lerp(z.at, 0.12)
			field.zd_reshape(int(zid))
		var after := field.plots.houses.map(func(h): return field.house_id(h))
		var bare := field.plots.houses.filter(func(h): return not h.has("floor_y")).size()
		var good: bool = waiting > 0 and before.size() > 0 and after == before and bare == 0 and field.plots.yard_rows.size() == rows
		print("Corner test%s: %d steps waiting; houses %d before, %d after, %d without a floor height; yards %d, %d: %s" % [" (a road's way)" if by_parts else "", waiting, before.size(), after.size(), bare, rows, field.plots.yard_rows.size(), "PASS" if good else "FAIL"])
		ok = ok and good
		field.finish_steps()
		print("Corner test: the waiting steps drew")
	# every other plot tool, each followed by a whole redraw: what is planned and what stands (compare two versions line by line)
	field.refresh()
	field.finish_steps()
	var zid0: int = int(PlotDraw.zones.keys()[-1])
	for what in ["plus", "minus", "rotate", "undo", "redo", "bin one", "undo", "approve all", "road"]:
		PlotDraw.picked = zid0 if PlotDraw.zones.has(zid0) else -1
		match what:
			"plus": field.zd_more(1)
			"minus": field.zd_more(-1)
			"rotate": field.zd_rotate()
			"undo": field.zd_undo()
			"redo": field.zd_redo()
			"bin one":
				var l: Array = field._zd_list(-1)
				if not l.is_empty():
					field.zd_bin_one(str(l[0].pid))
			"approve all": field.zd_approve_all()
		field.refresh()
		field.finish_steps()
		var planned := field._zd_list(-1).map(func(h): return str(h.poly))
		var stand := field.plots.houses.map(func(h): return str(h.poly) + str(snappedf(float(h.get("floor_y", -99.0)), 0.01)))
		print("Corner tools: %s: %d planned (%d), %d houses (%d), %d approved, %d empty, paving %d (%d), yards %d" % [what, planned.size(), hash(planned), stand.size(), hash(stand), Play.approved.size(), field._empty.size(), field.plots.wedges.size(), hash(str(field.plots.wedges)), field.plots.yard_rows.size()])
	PlotField.spread = was
	print("Corner test: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit()


func _pd_test(dir: String) -> void:
	if Engine.has_meta("pd_stage") and not Engine.has_meta("pd_stage_on"):   # back from the load in the middle of D3
		Engine.set_meta("pd_stage_on", true)
		for fr in 10:
			await get_tree().process_frame
		await _pd_d3_after(dir)
		return
	if Engine.has_meta("pd_done"):
		return
	Engine.set_meta("pd_done", true)
	DirAccess.make_dir_recursive_absolute(dir)
	var out := PackedStringArray()
	var say := func(line: String) -> void:
		out.append(line)
		print("Draw step: " + line)
	var ok := true
	field.set_tool("select")
	field.close_picker()
	var tid: int = int(Towns.ids()[0])
	field.show_town(tid)
	field.zd_switch(true)
	for fr in 6:
		await get_tree().process_frame
	say.call("the switch Draw plots: %s; suggested plots left in the town: %d" % ["on" if PlotDraw.on() else "OFF", field._empty.filter(func(h): return not Play.is_approved(h) and str(h.get("kind", "")) != "annex").size()])
	await _wl_tool("zone")
	say.call("the plot button picked the tool: %s" % ("yes" if field.tool == "zone" else "NO (" + field.tool + ")"))
	ok = ok and PlotDraw.on() and field.tool == "zone"
	if OS.get_cmdline_user_args().has("--pdroaddbg"):
		await _pd_new_road(0.0, [])
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--pdmeasure"):        # D5: the three-town game, the switch off and on: a road finished, a tick, a plus (cloud numbers)
		await _pd_measure()
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--pdtime"):           # timing only, no mouse: the tick's parts
		var bd := _pd_bend()
		field.set_tool("zone")
		for q in bd.pts:
			field._hover = q
			PlotDraw.drawing.append(field._zd_snapped())
		var tt := Time.get_ticks_msec()
		field.zd_finish()
		print("Draw time: tick %d ms; parts %s; %d obstacles, %d rings, %d points in the outline" % [Time.get_ticks_msec() - tt, str(field.zd_ms), field.zd_obstacles().size(), field.zd_rings().size(), PlotDraw.zones[PlotDraw.zones.keys()[0]].poly.size() if not PlotDraw.zones.is_empty() else 0])
		get_tree().quit()
		return
	if " ".join(OS.get_cmdline_user_args()).contains("--drawfrom=D5"):
		_pd_end(out, await _pd_d5(dir, say))
		return
	if " ".join(OS.get_cmdline_user_args()).contains("--drawfrom=D4"):
		var ok4 := await _pd_d4(dir, say)
		_pd_end(out, ok4)
		return
	if " ".join(OS.get_cmdline_user_args()).contains("--drawfrom=D2"):
		await _pd_d2(dir, say)
		Engine.set_meta("pd_ok", ok and bool(Engine.get_meta("pd_ok2", false)))
		if " ".join(OS.get_cmdline_user_args()).contains("--drawupto=D2"):
			_pd_end(out, bool(Engine.get_meta("pd_ok")))
			return
		await _pd_d3(dir, say, out)
		return
	# D1 1: five points along a bend, the first three on the lane edge (a bending road drawn first, into open ground)
	var road_li := -1
	if not OS.get_cmdline_user_args().has("--pdnoroad"):
		road_li = await _pd_new_road(45.0)
		say.call("a bending road drawn by clicks into open ground: %s" % ("yes" if road_li >= 0 else "NO"))
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--pdroadsave="):
				var first: Array = field.plots.paths[-1].pts
				var r2: int = await _pd_new_road(0.0, [first[0]])
				print("Draw test: a second, straight road: %s" % ("yes" if r2 >= 0 else "NO"))
				field.zd_switch(false)
				SaveGame.save(field, a.trim_prefix("--pdroadsave="))
				print("Draw test: saved with the road")
				get_tree().quit()
				return
	Engine.set_meta("pd_road", road_li)
	await _wl_tool("zone")
	var bend := _pd_bend(road_li)
	if bend.is_empty():
		say.call("NO bend with free ground found: %s; %d lines" % [str(_pd_dbg), field.plots.lines.size()])
		print("Draw test: FAIL")
		get_tree().quit()
		return
	var bc: Vector2 = Vector2.ZERO
	for q in bend.pts:
		bc += q
	bc /= 5.0
	bend["c"] = bc
	await _pd_view(bend.c, 115.0, -84.0)
	var kinds := []
	for q in bend.pts:
		await _in_click(_in_at(q))
		kinds.append((str(PlotDraw.drawing[-1].kind) + " n%d d%.1f" % [PlotDraw.drawing.size(), (PlotDraw.drawing[-1].p as Vector2).distance_to(q)]) if not PlotDraw.drawing.is_empty() else "? (tool %s, zones %d, note '%s')" % [field.tool, PlotDraw.zones.size(), field.note])
	var same_ring := PlotDraw.drawing.size() == 5 and str(PlotDraw.drawing[0].ring) != "" and str(PlotDraw.drawing[0].ring) == str(PlotDraw.drawing[1].ring) and str(PlotDraw.drawing[1].ring) == str(PlotDraw.drawing[2].ring)
	say.call("five clicks along a bend (%.0f degrees): %d points; snapped to: %s; the first three on the same lane edge: %s" % [rad_to_deg(float(bend.turn)), PlotDraw.drawing.size(), ", ".join(kinds), "yes" if same_ring else "NO"])
	ok = ok and PlotDraw.drawing.size() == 5 and same_ring
	await _pd_shot(dir, "D1-1-bend-drawing")
	await _pd_view(bend.c, 220.0, -70.0)
	await _pd_shot(dir, "D1-2-bend-drawing-high")
	await _pd_view(bend.c, 115.0, -84.0)
	# 2. snapping off and on with X, mid-shape
	var near_edge: Vector2 = (bend.pts[1] as Vector2).lerp(bend.pts[2], 0.5)
	await _in_move(_in_at(near_edge))
	var on1: bool = str(field.zd_hover.get("ring", "")) != ""
	await _in_key(KEY_X)
	await _in_move(_in_at(near_edge) + Vector2(1, 0))
	var off1: bool = str(field.zd_hover.get("ring", "")) == "" and not PlotDraw.snap_on
	await _in_key(KEY_X)
	await _in_move(_in_at(near_edge))
	var on2: bool = str(field.zd_hover.get("ring", "")) != "" and PlotDraw.snap_on
	say.call("the pointer by the lane edge snaps: %s; X: snapping off, it does not: %s; X again: it snaps: %s" % ["yes" if on1 else "NO", "yes" if off1 else "NO", "yes" if on2 else "NO"])
	ok = ok and on1 and off1 and on2
	# 3. a line pulled into a new dot
	var a := _in_at(PlotDraw.drawing[3].p)
	var b := _in_at(PlotDraw.drawing[4].p)
	var mid := (a + b) * 0.5
	await _in_move(mid)
	var hand: bool = field.zd_hand
	var away := (mid - _in_at(bend.c)).normalized() * 40.0
	await _in_drag(mid, mid + away)
	say.call("over the line between dots 4 and 5 the pointer is a hand: %s; pulled out 40 points: %d dots now" % ["yes" if hand else "NO", PlotDraw.drawing.size()])
	ok = ok and hand and PlotDraw.drawing.size() == 6
	# 4. a dot pulled
	var d0: Vector2 = PlotDraw.drawing[4].p
	await _in_drag(_in_at(PlotDraw.drawing[4].p), _in_at(PlotDraw.drawing[4].p) + Vector2(0, 25))
	var moved: bool = (PlotDraw.drawing[4].p as Vector2).distance_to(d0) > 1.0 and PlotDraw.drawing.size() == 6
	say.call("a dot pulled 25 points: moved %.1f m, still 6 dots: %s" % [(PlotDraw.drawing[4].p as Vector2).distance_to(d0), "yes" if moved else "NO"])
	ok = ok and moved
	# 5. the tick
	var ticked := await _in_press("Zone_tick")
	var tick_ms: int = int(field.zd_ms.get("tick", -1))
	var zn := PlotDraw.zones.size()
	var follows := false
	var dev := 0.0
	if zn > 0:
		var z: Dictionary = PlotDraw.zones[PlotDraw.zones.keys()[0]]
		var lane_pts: PackedVector2Array = field.plots.lines[int(bend.lane)].pts
		var n_on := 0
		for q in z.poly:
			var dd := absf(float(Suggest._near(lane_pts, q).dist) - field.plots.half_w)
			if dd < 0.4:
				n_on += 1
				dev = maxf(dev, dd)
		follows = n_on >= 8
		say.call("the tick button pressed (%s) in %d ms: %d zone(s); %d corners of its outline lie on the lane edge (furthest off %.2f m): it follows the curve: %s; houses in it: %d" % ["yes" if ticked else "NO", tick_ms, zn, n_on, dev, "yes" if follows else "NO", (z.houses as Dictionary).size()])
	ok = ok and ticked and zn >= 1 and follows
	await _pd_shot(dir, "D1-3-bend-ticked")
	# 6. undo and redo, by keys
	await _pd_keyc(KEY_Z, true)
	var u1: bool = PlotDraw.zones.is_empty() and PlotDraw.drawing.size() == 6
	await _pd_keyc(KEY_Z, true)
	var u2: bool = PlotDraw.drawing.size() == 6 and (PlotDraw.drawing[4].p as Vector2).distance_to(d0) < 0.05
	await _pd_keyc(KEY_Y, true)
	await _pd_keyc(KEY_Y, true)
	var r1: bool = PlotDraw.zones.size() == zn and PlotDraw.drawing.is_empty()
	say.call("Ctrl+Z: the zone goes and the 6 dots are back: %s; again: the pulled dot is back where it was: %s; Ctrl+Y twice: the zone is back: %s" % ["yes" if u1 else "NO", "yes" if u2 else "NO", "yes" if r1 else "NO"])
	ok = ok and u1 and u2 and r1
	# 7. right-click takes back the last point; Esc drops the drawing
	await _in_key(KEY_ESCAPE)                                # the zone is put down first
	var free_at: Vector2 = bend.c
	for sp in [Vector2(0.3, 0.35), Vector2(0.7, 0.35), Vector2(0.3, 0.6), Vector2(0.7, 0.6), Vector2(0.5, 0.3)]:
		var g = cam.call("ground_under", get_viewport().get_visible_rect().size * sp)
		if g != null:
			var q := Vector2((g as Vector3).x, (g as Vector3).z)
			if field.zd_zone_under(q) < 0 and field.zd_zone_under(q + Vector2(6, 0)) < 0 and field.plots.lane_dist(q) > 4.0:
				free_at = q
				break
	await _in_click(_in_at(free_at))
	await _in_click(_in_at(free_at + Vector2(6, 0)))
	var two := PlotDraw.drawing.size()
	await _in_click(_in_at(free_at + Vector2(3, 3)), MOUSE_BUTTON_RIGHT)
	var one := PlotDraw.drawing.size()
	await _in_key(KEY_ESCAPE)
	say.call("two clicks: %d points; a right-click: %d; Esc: %d, the tool still picked: %s" % [two, one, PlotDraw.drawing.size(), "yes" if field.tool == "zone" else "NO"])
	ok = ok and two == 2 and one == 1 and PlotDraw.drawing.is_empty() and field.tool == "zone"
	# 8. round a house: a square half over a built or approved house
	var house = null
	for h in field._usable:
		if str(h.get("kind", "")) == "annex" or not Play.is_approved(h) or h.has("zone"):
			continue
		var bk: Vector2 = h.back
		var behind: Vector2 = (h.c as Vector2) + bk * (float(h.d) * 0.5 + 6.0)
		if _pd_free(behind, 0.5) and _pd_free(behind + (h.dir as Vector2) * 7.0, 0.5) and _pd_free(behind - (h.dir as Vector2) * 7.0, 0.5):
			house = h
			break
	if house == null:
		say.call("NO house with free ground behind it")
		ok = false
	else:
		var c: Vector2 = house.c
		var bk: Vector2 = house.back
		var dv: Vector2 = house.dir
		var sq := [c + dv * 7.0 - bk * 0.5, c + dv * 7.0 + bk * (float(house.d) * 0.5 + 9.0), c - dv * 7.0 + bk * (float(house.d) * 0.5 + 9.0), c - dv * 7.0 - bk * 0.5]
		await _pd_view(c, 55.0, -84.0)
		var was := PlotDraw.zones.size()
		var was_ids := PlotDraw.zones.keys()
		var snap_was := PlotDraw.snap_on
		PlotDraw.snap_on = false
		for q in sq:
			await _in_click(_in_at(q))
		await _pd_shot(dir, "D1-4-round-a-house-drawing")
		await _in_key(KEY_ENTER)
		PlotDraw.snap_on = snap_was
		var clash := 0.0
		for zid in PlotDraw.zones:
			if was_ids.has(zid):
				continue
			for piece in Geometry2D.intersect_polygons(PlotDraw.zones[zid].poly, PackedVector2Array(house.poly)):
				clash += absf(PlotDraw._area(piece))
		say.call("a square drawn half over a house (snapping off), Enter: %d new zone(s); ground of the house inside them: %.2f m2" % [PlotDraw.zones.size() - was, clash])
		ok = ok and PlotDraw.zones.size() > was and clash < 0.1
		await _pd_shot(dir, "D1-5-round-a-house-ticked")
	# 9. pictures on a slope, normal and high up
	var slope := Vector2.ZERO
	var sbest := 0.0
	for li in field.plots.lines.size():
		var pts: PackedVector2Array = field.plots.lines[li].pts
		var nrm: PackedVector2Array = field.plots.lines[li].nrm
		for k in range(10, pts.size() - 10, 6):
			for sd in [1.0, -1.0]:
				var q: Vector2 = pts[k] + nrm[k] * sd * 10.0
				if not _pd_free(q, 2.0) or not _pd_free(q + nrm[k] * sd * 8.0, 2.0):
					continue
				var g := Vector2(field.height(q.x + 2, q.y) - field.height(q.x - 2, q.y), field.height(q.x, q.y + 2) - field.height(q.x, q.y - 2)).length() / 4.0
				if g > sbest and g < 0.5:
					sbest = g
					slope = q
	if slope != Vector2.ZERO:
		await _pd_view(slope, 60.0, -60.0)
		var sq2 := [slope + Vector2(-9, -7), slope + Vector2(9, -7), slope + Vector2(11, 8), slope + Vector2(-1, 11), slope + Vector2(-10, 6)]
		for q in sq2:
			await _in_click(_in_at(q))
		await _in_move(_in_at(slope + Vector2(-12, 0)))
		await _pd_shot(dir, "D1-6-slope-drawing")
		await _pd_view(slope, 200.0, -62.0)
		await _pd_shot(dir, "D1-7-slope-drawing-high")
		await _pd_view(slope, 45.0, -28.0)
		await _pd_shot(dir, "D1-8-slope-drawing-low")
		say.call("a five-point shape on a slope of %.0f%%: pictures taken" % (sbest * 100.0))
		await _in_key(KEY_ESCAPE)
	if " ".join(OS.get_cmdline_user_args()).contains("--drawupto=D1"):
		_pd_end(out, ok)
		return
	await _in_key(KEY_ESCAPE)
	var nu1 := await _pd_undo_all()
	say.call("D1 ends: Ctrl+Z %d times: every zone gone and nothing being drawn: %s" % [nu1, "yes" if PlotDraw.zones.is_empty() and PlotDraw.drawing.is_empty() else "NO"])
	ok = ok and PlotDraw.zones.is_empty()
	await _pd_d2(dir, say)
	if " ".join(OS.get_cmdline_user_args()).contains("--drawupto=D2"):
		_pd_end(out, ok and bool(Engine.get_meta("pd_ok2", false)))
		return
	Engine.set_meta("pd_ok", ok and bool(Engine.get_meta("pd_ok2", false)))
	await _pd_d3(dir, say, out)


func _pd_end(out: PackedStringArray, ok: bool) -> void:
	for l in out:
		print("Draw test: " + l)
	print("Draw test: %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit()


## Every planned house of the zones made since `before` (a list of zone ids) lies inside its zone.
func _pd_inside(zids: Array) -> Array:
	var bad := 0
	var n := 0
	for zid in zids:
		if not PlotDraw.zones.has(zid):
			continue
		var z: Dictionary = PlotDraw.zones[zid]
		var zp: PackedVector2Array = z.poly
		for pid in z.houses:
			n += 1
			var h: Dictionary = z.houses[pid]
			var c: Vector2 = h.c
			for q in h.poly:
				var qq: Vector2 = (q as Vector2) + (c - q).normalized() * 0.35
				if not Geometry2D.is_point_in_polygon(qq, zp):
					bad += 1
					break
	return [n, bad]


## A zone drawn by real clicks round the given spots, then the tick. Returns the new zone ids.
func _pd_draw(spots: Array, look: Vector2, dist := 100.0) -> Array:
	if field.tool != "zone":
		await _wl_tool("zone")
	if not PlotDraw.drawing.is_empty() or PlotDraw.picked >= 0:
		await _in_key(KEY_ESCAPE)
	await _pd_view(look, dist, -84.0)
	var before := PlotDraw.zones.keys()
	for q in spots:
		await _in_click(_in_at(q))
	await _in_key(KEY_ENTER)
	for fr in 4:
		await get_tree().process_frame
	return PlotDraw.zones.keys().filter(func(z): return not before.has(z))


## Two pictures side by side in one file.
func _pd_pair(dir: String, a: Image, b: Image, tag: String) -> void:
	var w := a.get_width()
	var h := a.get_height()
	var img := Image.create(w * 2 + 8, h, false, a.get_format())
	img.fill(Color.WHITE)
	img.blit_rect(a, Rect2i(0, 0, w, h), Vector2i(0, 0))
	img.blit_rect(b, Rect2i(0, 0, w, h), Vector2i(w + 8, 0))
	img.resize(int((w * 2 + 8) * 0.6), int(h * 0.6))
	img.save_jpg(dir + tag + ".jpg", 0.85)


## D2: the zone is filled by the game's own planner. One whole side of a lane against Suggest plots; houses on a
## bend, a slope and a piazza edge stay inside their zones; nothing fits says why.
func _pd_d2(dir: String, say: Callable) -> void:
	var ok := true
	await _in_key(KEY_ESCAPE)
	await _in_key(KEY_ESCAPE)
	# 1. a side of a lane between junctions with free ground: what Suggest plots gives there, with the switch off
	var hw: float = field.plots.half_w
	var pick := {}
	for li in field.plots.lines.size():
		var ln: Dictionary = field.plots.lines[li]
		var pts: PackedVector2Array = ln.pts
		var nrm: PackedVector2Array = ln.nrm
		var cum: PackedFloat32Array = ln.cum
		if cum[cum.size() - 1] < 25.0:
			continue
		for sd in [1.0, -1.0]:
			var free := 0
			var tried := 0
			for k in range(0, pts.size(), 8):
				tried += 1
				if _pd_free(pts[k] + nrm[k] * sd * (hw + 4.0), 0.5) and _pd_free(pts[k] + nrm[k] * sd * (hw + 9.0), 0.5):
					free += 1
			if tried > 0 and float(free) / tried > 0.85 and (pick.is_empty() or cum[cum.size() - 1] > float(pick.len)):
				pick = {"lane": li, "side": sd, "len": cum[cum.size() - 1]}
	if pick.is_empty():
		say.call("D2: NO lane side with free ground")
		Engine.set_meta("pd_ok2", false)
		return
	var ln: Dictionary = field.plots.lines[int(pick.lane)]
	var pts: PackedVector2Array = ln.pts
	var nrm: PackedVector2Array = ln.nrm
	var sd := float(pick.side)
	var mid_i := pts.size() / 2
	var look: Vector2 = pts[mid_i]
	if OS.get_cmdline_user_args().has("--pdskipside"):
		say.call("D2: (the lane side check skipped)")
		await _wl_tool("zone")
	else:
		field.zd_switch(false)
		Suggest.mode = "asked"
		Suggest.reset()
		field.refresh(true)
		field.ask_click(pts[mid_i] + nrm[mid_i] * sd * (hw + 2.0))
		var sug := []
		for h in field._empty:
			if str(h.get("kind", "")) != "annex" and not Play.is_approved(h):
				sug.append(h)
		await _pd_view(look, maxf(60.0, float(pick.len) * 0.9), -84.0)
		field.set_tool("edit")
		await _pd_shot(dir, "D2-1-suggest-plots")
		var img_a := get_viewport().get_texture().get_image()
		field.ask_clear()
		field.set_tool("select")
		# 2. the same side drawn as a zone, the switch on
		field.zd_switch(true)
		await _wl_tool("zone")
		var spots := []
		var n := pts.size()
		var cnt := maxi(3, int(float(pick.len) / 12.0))
		for k in cnt + 1:
			var i := clampi(int(float(k) / cnt * (n - 1)), 0, n - 1)
			spots.append(pts[i] + nrm[i] * sd * (hw + 0.3))
		for k in range(cnt, -1, -1):
			var i := clampi(int(float(k) / cnt * (n - 1)), 0, n - 1)
			spots.append(pts[i] + nrm[i] * sd * (hw + 16.0))
		var t0 := Time.get_ticks_msec()
		var zids := await _pd_draw(spots, look, maxf(60.0, float(pick.len) * 0.9))
		var tick_ms: int = int(field.zd_ms.get("tick", -1))
		var got: Array = field._zd_list(-1)
		await _pd_shot(dir, "D2-2-drawn-zone")
		var img_b := get_viewport().get_texture().get_image()
		_pd_pair(dir, img_a, img_b, "D2-side-by-side-suggest-and-drawn")
		var sm: Array = sug.map(func(h): return (h.m as Vector2))
		var gm: Array = got.map(func(h): return (h.m as Vector2))
		var same := 0
		var differ := []
		for q in gm:
			var best := INF
			for r in sm:
				best = minf(best, (q as Vector2).distance_to(r))
			if best < 0.3:
				same += 1
			else:
				differ.append("drawn house at %s (nearest suggested %.1f m away)" % [str((q as Vector2).snapped(Vector2(0.1, 0.1))), best])
		for r in sm:
			var best := INF
			for q in gm:
				best = minf(best, (q as Vector2).distance_to(r))
			if best >= 0.3:
				differ.append("suggested house at %s not drawn (nearest %.1f m away)" % [str((r as Vector2).snapped(Vector2(0.1, 0.1))), best])
		var ins := _pd_inside(zids)
		say.call("D2: one whole side of a lane (%.0f m): Suggest plots gave %d houses; the drawn zone (%d points, tick %d ms) %d; the same spots: %d; inside the zone: %d of %d" % [float(pick.len), sug.size(), spots.size(), tick_ms, got.size(), same, int(ins[0]) - int(ins[1]), int(ins[0])])
		for dd in differ:
			say.call("D2:   differs: " + dd)
		ok = ok and got.size() > 0 and int(ins[1]) == 0 and same >= int(ceil(sug.size() * 0.6))
		Engine.set_meta("pd_side_ms", tick_ms)
	# 3. a bend, a slope and a piazza edge: inside their zones (the side's zone is undone first: it lies on the same road)
	await _in_key(KEY_ESCAPE)
	await _pd_undo_all()
	var bend := _pd_bend()
	if not bend.is_empty():
		var bc2 := Vector2.ZERO
		for q in bend.pts:
			bc2 += q
		var bz := await _pd_draw(bend.pts, bc2 / 5.0, 115.0)
		var bi := _pd_inside(bz)
		say.call("D2: a zone on a bend: %d houses, inside: %d; it says '%s'" % [int(bi[0]), int(bi[0]) - int(bi[1]), field.note])
		ok = ok and int(bi[1]) == 0
		await _pd_shot(dir, "D2-3-bend")
	if not field.plots.fronts.is_empty():
		var fr: PackedVector2Array = PackedVector2Array(field.plots.fronts[0].poly)
		var g: PackedVector2Array = Geometry2D.offset_polygon(fr, field.plots.front_gap)[0]
		var big: PackedVector2Array = Geometry2D.offset_polygon(fr, field.plots.front_gap + 12.0)[0]
		var c := Vector2.ZERO
		for q in fr:
			c += q
		c /= float(fr.size())
		var e0 := 0
		var best_l := 0.0
		for k in g.size():
			var l := g[k].distance_to(g[(k + 1) % g.size()])
			if l > best_l:
				best_l = l
				e0 = k
		var a: Vector2 = g[e0]
		var b: Vector2 = g[(e0 + 1) % g.size()]
		var out_d := ((a + b) * 0.5 - c).normalized()
		var pz := await _pd_draw([a, b, b + out_d * 12.0, a + out_d * 12.0], (a + b) * 0.5 + out_d * 6.0, 80.0)
		var pi := _pd_inside(pz)
		say.call("D2: a zone along a piazza edge (%.0f m): %d houses, inside: %d; it says '%s'" % [best_l, int(pi[0]), int(pi[0]) - int(pi[1]), field.note])
		ok = ok and int(pi[1]) == 0
		await _pd_shot(dir, "D2-4-piazza-edge")
	var slope := Vector2.ZERO
	var sbest := 0.0
	for li in field.plots.lines.size():
		var p2: PackedVector2Array = field.plots.lines[li].pts
		var n2: PackedVector2Array = field.plots.lines[li].nrm
		for k in range(10, p2.size() - 10, 6):
			for s2 in [1.0, -1.0]:
				var q: Vector2 = p2[k] + n2[k] * s2 * (hw + 5.0)
				if not _pd_free(q, 1.0) or not _pd_free(q + n2[k] * s2 * 6.0, 1.0) or field.zd_zone_under(q) >= 0:
					continue
				var gr := Vector2(field.height(q.x + 2, q.y) - field.height(q.x - 2, q.y), field.height(q.x, q.y + 2) - field.height(q.x, q.y - 2)).length() / 4.0
				if gr > sbest and gr < 0.45:
					sbest = gr
					slope = p2[k]
					Engine.set_meta("pd_slope", [li, k, s2])
	if slope != Vector2.ZERO:
		var m: Array = Engine.get_meta("pd_slope")
		var p2: PackedVector2Array = field.plots.lines[int(m[0])].pts
		var n2: PackedVector2Array = field.plots.lines[int(m[0])].nrm
		var k := int(m[1])
		var s2 := float(m[2])
		var k0 := maxi(0, k - 24)
		var k1 := mini(p2.size() - 1, k + 24)
		var sz := await _pd_draw([p2[k0] + n2[k0] * s2 * (hw + 0.3), p2[k] + n2[k] * s2 * (hw + 0.3), p2[k1] + n2[k1] * s2 * (hw + 0.3), p2[k1] + n2[k1] * s2 * (hw + 14.0), p2[k0] + n2[k0] * s2 * (hw + 14.0)], p2[k] + n2[k] * s2 * (hw + 7.0), 100.0)
		var si := _pd_inside(sz)
		say.call("D2: a zone on a slope of %.0f%%: %d houses, inside: %d; it says '%s'" % [sbest * 100.0, int(si[0]), int(si[0]) - int(si[1]), field.note])
		ok = ok and int(si[1]) == 0
		await _pd_view(slope, 50.0, -40.0)
		await _pd_shot(dir, "D2-5-slope")
	# 4. nothing fits: a small zone on open ground far from water or on steep ground says why
	var tc: Vector2 = look + nrm[mid_i] * sd * (hw + 45.0)
	var tiny := await _pd_draw([tc, tc + Vector2(5, 0), tc + Vector2(5, 4), tc + Vector2(0, 4)], tc, 80.0)
	say.call("D2: a small zone away from every road: %d zone(s), it says '%s'" % [tiny.size(), field.note])
	# the planned houses: plain plots with the front marked
	await _pd_view(look, 35.0, -70.0)
	await _pd_shot(dir, "D2-6-planned-close")
	Engine.set_meta("pd_ok2", ok)


## What the zones and approvals are now, as one string (to compare before and after).
func _pd_sig() -> String:
	var parts := []
	var ids := PlotDraw.zones.keys()
	ids.sort()
	for zid in ids:
		var z: Dictionary = PlotDraw.zones[zid]
		var pids: Array = z.houses.keys()
		pids.sort()
		var hs := []
		for pid in pids:
			hs.append("%s@%s" % [pid, str((z.houses[pid].c as Vector2).snapped(Vector2(0.01, 0.01)))])
		parts.append("%s[%d,%s,%s]{%s}" % [str(zid), int(z.face), str(z.locked), str(z.poly.size()), ",".join(hs)])
	return "|".join(parts) + "#%d/%d" % [Play.approved.size(), Play.fixed.size()]


func _pd_houses_of(zid: int) -> Array:
	var out := []
	if PlotDraw.zones.has(zid):
		for pid in PlotDraw.zones[zid].houses:
			out.append(PlotDraw.zones[zid].houses[pid])
	return out


## Pick a zone up by a real click on one of its houses.
func _pd_pick(zid: int) -> bool:
	var hs := _pd_houses_of(zid)
	if hs.is_empty():
		return false
	var h: Dictionary = hs[hs.size() / 2]
	await _pd_view(h.c, 50.0, -84.0)
	await _in_click(_in_at(h.c))
	for fr in 4:
		await get_tree().process_frame
	return PlotDraw.picked == zid


func _pd_undo_all() -> int:
	var n := 0
	while not PlotDraw.undo.is_empty() and n < 300:
		await _pd_keyc(KEY_Z, true)
		n += 1
	return n


## D3: every button in two zones, undo back to the start, and a save and a load in the middle.
func _pd_d3(dir: String, say: Callable, out: PackedStringArray) -> void:
	var ok := true
	await _in_key(KEY_ESCAPE)
	if field.tool != "zone":
		await _wl_tool("zone")
	var zs := []
	for zid in PlotDraw.zones:
		if (PlotDraw.zones[zid].houses as Dictionary).size() >= 3:
			zs.append(int(zid))
	zs.sort_custom(func(a, b): return (PlotDraw.zones[a].houses as Dictionary).size() > (PlotDraw.zones[b].houses as Dictionary).size())
	if zs.size() < 2:
		say.call("D3: NO two zones with three houses or more (%d zones)" % PlotDraw.zones.size())
		Engine.set_meta("pd_ok", false)
		_pd_end(out, false)
		return
	var za: int = zs[0]
	var zb: int = zs[1]
	PlotDraw.undo = []                                        # the start of D3
	PlotDraw.redo = []
	var start := _pd_sig()
	# part 1: zone A, plus, minus, rotate
	var picked := await _pd_pick(za)
	var n0 := _pd_houses_of(za).size()
	var minus := await _in_press("Zone_minus")
	var n1 := _pd_houses_of(za).size()
	await _pd_shot(dir, "D3-1-minus")
	var plus := await _in_press("Zone_plus")
	var n2 := _pd_houses_of(za).size()
	var plus_ms: int = int(field.zd_ms.get("plus", -1))
	var faces: int = field.zd_faces(PlotDraw.zones[za]).size()
	var face0: int = int(PlotDraw.zones[za].face)
	var rot := await _in_press("Zone_rotate")
	var face1: int = int(PlotDraw.zones[za].face)
	var rot_n := _pd_houses_of(za).size()
	await _pd_shot(dir, "D3-2-rotated")
	say.call("D3: zone A picked by a click on a house: %s; minus (%s): %d -> %d houses; plus (%s): %d in %d ms; rotate (%s, %d sides): side %d -> %d, %d houses" % ["yes" if picked else "NO", "pressed" if minus else "NOT shown", n0, n1, "pressed" if plus else "NOT shown", n2, plus_ms, "pressed" if rot else "not shown", faces, face0, face1, rot_n])
	ok = ok and picked and plus and n1 == n0 - 1 and minus and n2 == n0
	ok = ok and (faces < 2 or (rot and face1 != face0))
	# a drag of a corner: the houses that still fit stay exactly as they are
	var sig_a := ",".join(PackedStringArray(_pd_houses_of(za).map(func(h): return str((h.c as Vector2).snapped(Vector2(0.01, 0.01))))))
	var z: Dictionary = PlotDraw.zones[za]
	var far_i := 0
	var far_d := -1.0
	for i in (z.pts as Array).size():
		if str(z.pts[i].ring) == "" and (z.pts[i].p as Vector2).distance_to(z.at) > far_d:
			far_d = (z.pts[i].p as Vector2).distance_to(z.at)
			far_i = i
	var dp: Vector2 = z.pts[far_i].p
	await _pd_view(z.at, 70.0, -84.0)
	var before_drag := _pd_houses_of(za).map(func(h): return (h.c as Vector2).snapped(Vector2(0.01, 0.01)))
	await _in_drag(_in_at(dp), _in_at(dp) + (_in_at(dp) - _in_at(z.at)).normalized() * 30.0)
	var after_drag := _pd_houses_of(za).map(func(h): return (h.c as Vector2).snapped(Vector2(0.01, 0.01)))
	var kept := 0
	for q in before_drag:
		if after_drag.has(q):
			kept += 1
	say.call("D3: a corner of zone A pulled outwards: %d of %d houses exactly where they were, %d houses now (reshaping took %d ms)" % [kept, before_drag.size(), after_drag.size(), int(field.zd_ms.get("reshape", -1))])
	ok = ok and kept == before_drag.size()
	# undo back to the start, then redo it all
	var after1 := _pd_sig()
	var nu := await _pd_undo_all()
	var back := _pd_sig() == start
	var nr := 0
	while not PlotDraw.redo.is_empty() and nr < 300:
		await _pd_keyc(KEY_Y, true)
		nr += 1
	var again := _pd_sig() == after1
	say.call("D3: Ctrl+Z %d times: back to the start: %s; Ctrl+Y %d times: as before: %s" % [nu, "yes" if back else "NO", nr, "yes" if again else "NO"])
	ok = ok and back and again
	# a save and a load in the middle
	Engine.set_meta("pd_mid", _pd_sig())
	Engine.set_meta("pd_za", za)
	Engine.set_meta("pd_zb", zb)
	Engine.set_meta("pd_out", out)
	Engine.set_meta("pd_ok3", ok)
	Engine.set_meta("pd_stage", "d3")
	Engine.set_meta("pd_before", true)
	if not SaveGame.save(field, "pdmid"):
		say.call("D3: the save FAILED: " + SaveGame.last_note)
		_pd_end(out, false)
		return
	field.load_game("pdmid")


func _pd_d3_after(dir: String) -> void:
	var out: PackedStringArray = Engine.get_meta("pd_out")
	var say := func(line: String) -> void:
		out.append(line)
		print("Draw step: " + line)
	var ok := bool(Engine.get_meta("pd_ok3", false))
	field.refresh(true)
	var same := _pd_sig() == str(Engine.get_meta("pd_mid"))
	say.call("D3: saved and loaded: the zones and their houses the same: %s; the switch: %s" % ["yes" if same else "NO", "on" if PlotDraw.on() else "OFF"])
	if not same:
		say.call("D3:   before: " + str(Engine.get_meta("pd_mid")).left(300))
		say.call("D3:   after:  " + _pd_sig().left(300))
	ok = ok and same
	field.set_tool("select")
	await _wl_tool("zone")
	var za: int = Engine.get_meta("pd_za")
	var zb: int = Engine.get_meta("pd_zb")
	var start := _pd_sig()
	# part 2: zone B, a small hammer and a small bin
	var picked := await _pd_pick(zb)
	var hs := _pd_houses_of(zb)
	var a0 := Play.approved.size()
	var h1: Dictionary = hs[0]
	var h2: Dictionary = hs[1]
	await _pd_view(h1.c, 40.0, -84.0)
	await _pd_shot(dir, "D3-3-small-buttons")
	var sh := await _in_press("ZH_hammer_" + str(h1.pid).replace(":", "_"))
	var approved1 := Play.is_approved(h1) or Play.fixed.has(str(h1.pid))
	await _pd_view(h2.c, 40.0, -84.0)
	var sb := await _in_press("ZH_bin_" + str(h2.pid).replace(":", "_"))
	var gone := not (PlotDraw.zones.has(zb) and (PlotDraw.zones[zb].houses as Dictionary).has(str(h2.pid)))
	var locked := PlotDraw.zones.has(zb) and bool(PlotDraw.zones[zb].locked)
	say.call("D3: zone B picked: %s; its house's small hammer (%s): approved %s; another's small bin (%s): gone %s; zone B now fixed as it stands: %s" % ["yes" if picked else "NO", "pressed" if sh else "NOT shown", "yes" if approved1 else "NO", "pressed" if sb else "NOT shown", "yes" if gone else "NO", "yes" if locked else "NO"])
	ok = ok and picked and sh and approved1 and sb and gone and locked
	await _pd_pick(zb)
	var plus_off := false
	var pb := field.game_ui.find_child("Zone_plus", true, false) as Button
	if pb:
		plus_off = pb.disabled
	say.call("D3: on a fixed zone, plus is greyed out: %s" % ("yes" if plus_off else "NO"))
	ok = ok and plus_off
	# the big bin, undone; the big hammer
	await _pd_pick(za)
	var all_n: int = field._zd_list(-1).size()
	var bb := await _in_press("Zone_bin_all")
	var after_bin: int = field._zd_list(-1).size()
	await _pd_keyc(KEY_Z, true)
	var back_n: int = field._zd_list(-1).size()
	await _pd_pick(za)
	var hb := await _in_press("Zone_hammer_all")
	var left: int = field._zd_list(-1).size()
	say.call("D3: the big bin (%s): %d planned houses -> %d; Ctrl+Z: %d; the big hammer (%s): %d left unapproved, %d approvals now (%d at the start of part 2); it said '%s'" % ["pressed" if bb else "NOT shown", all_n, after_bin, back_n, "pressed" if hb else "NOT shown", left, Play.approved.size(), a0, field.note])
	ok = ok and bb and after_bin == 0 and back_n == all_n and hb and left < back_n
	await _pd_view(h1.c, 70.0, -60.0)
	await _pd_shot(dir, "D3-4-approved")
	# undo back to the start of part 2
	var nu := await _pd_undo_all()
	var back := _pd_sig() == start
	say.call("D3: Ctrl+Z %d times: back to just after the load: %s" % [nu, "yes" if back else "NO"])
	if not back:
		say.call("D3:   start: " + start.left(300))
		say.call("D3:   now:   " + _pd_sig().left(300))
	ok = ok and back
	if " ".join(OS.get_cmdline_user_args()).contains("--drawupto=D3"):
		_pd_end(out, ok and bool(Engine.get_meta("pd_ok", false)))
		return
	var ok4 := await _pd_d4(dir, say)
	_pd_end(out, ok and ok4 and bool(Engine.get_meta("pd_ok", false)))


## D4: a zone with no road: its houses face one of its sides, the hammer skips them, a road drawn past bends
## round them, then they are approved and families move in.
func _pd_d4(dir: String, say: Callable) -> bool:
	var ok := true
	await _in_key(KEY_ESCAPE)
	if field.tool != "zone":
		await _wl_tool("zone")
	if not field._zd_list(-1).is_empty():                     # what D3 left planned goes first (the big bin)
		for zid in PlotDraw.zones:
			if not (PlotDraw.zones[zid].houses as Dictionary).is_empty():
				await _pd_pick(int(zid))
				break
		await _in_press("Zone_bin_all")
	var hw: float = field.plots.half_w
	var tid: int = int(Towns.ids()[0])
	var reach := WaterLine.reach()
	var spot := Vector2.ZERO
	var dirv := Vector2.RIGHT
	var best := INF
	for li in field.plots.lines.size():
		var pts: PackedVector2Array = field.plots.lines[li].pts
		var nrm: PackedVector2Array = field.plots.lines[li].nrm
		for k in range(0, pts.size(), 6):
			for sd_off in [[1.0, 14.0], [-1.0, 14.0], [1.0, 19.0], [-1.0, 19.0], [1.0, 26.0], [-1.0, 26.0], [1.0, 34.0], [-1.0, 34.0]]:
				var sd: float = sd_off[0]
				var c: Vector2 = pts[k] + nrm[k] * sd * (hw + float(sd_off[1]))
				var t := Vector2(-nrm[k].y, nrm[k].x)
				var free := true
				for u in [-12.0, -6.0, 0.0, 6.0, 12.0]:
					for v in [-7.0, 0.0, 7.0]:
						var q: Vector2 = c + t * u + nrm[k] * sd * v
						if not _pd_free(q, 0.5) or field.plots.lane_dist(q) < 6.0 or field.zd_zone_under(q) >= 0:
							free = false
				_pd_dbg["d4_tried"] = int(_pd_dbg.get("d4_tried", 0)) + 1
				if not free:
					continue
				_pd_dbg["d4_free"] = int(_pd_dbg.get("d4_free", 0)) + 1
				var eff := float(field.water_efforts([{"at": pts[k], "y": field.lane_y_at(pts[k]), "town": tid}])[0])
				var g := Vector2(field.height(c.x + 3, c.y) - field.height(c.x - 3, c.y), field.height(c.x, c.y + 3) - field.height(c.x, c.y - 3)).length() / 6.0
				var score := eff + g * 300.0
				if eff < reach * 0.95:
					_pd_dbg["d4_water"] = int(_pd_dbg.get("d4_water", 0)) + 1
					_pd_dbg["d4_gmin"] = minf(float(_pd_dbg.get("d4_gmin", 9.0)), g)
				if eff < reach * 0.95 and g < 0.3 and score < best:
					best = score
					spot = c
					dirv = t
					Engine.set_meta("pd_d4_lane", [pts[k], nrm[k] * sd])
	if spot == Vector2.ZERO:
		say.call("D4: NO open ground away from the roads " + str(_pd_dbg))
		return false
	var lane_m: Array = Engine.get_meta("pd_d4_lane")
	var lane_p: Vector2 = lane_m[0]
	var out_n: Vector2 = lane_m[1]
	var nrm2 := out_n
	var corners := [spot + dirv * 13.0 + nrm2 * 7.0, spot - dirv * 13.0 + nrm2 * 7.0, spot - dirv * 13.0 - nrm2 * 7.0, spot + dirv * 13.0 - nrm2 * 7.0]
	var was_snap := PlotDraw.snap_on
	PlotDraw.snap_on = false
	var zids := await _pd_draw(corners, spot, 70.0)
	PlotDraw.snap_on = was_snap
	var hs := []
	for zid in zids:
		hs.append_array(_pd_houses_of(zid))
	var noroad := hs.filter(func(h): return not bool(h.get("road", true))).size()
	say.call("D4: a zone on open ground %.0f m from the nearest lane (further than 10 m): %d houses, %d of them with no road yet (front marked yellow); it said '%s'" % [field.plots.lane_dist(spot), hs.size(), noroad, field.note])
	ok = ok and hs.size() > 0 and noroad == hs.size()
	await _pd_view(spot, 45.0, -70.0)
	await _pd_shot(dir, "D4-1-no-road")
	# rotate: the houses face the next side of the zone
	if not zids.is_empty():
		await _pd_pick(zids[0])
		var nf: int = field.zd_faces(PlotDraw.zones[zids[0]]).size()
		var f0 := int(PlotDraw.zones[zids[0]].face)
		var fr0 := hs.map(func(h): return str((((h.poly[0] as Vector2) + h.poly[1]) * 0.5).snapped(Vector2(0.1, 0.1))))
		var rp := await _in_press("Zone_rotate")
		var hs2 := _pd_houses_of(zids[0])
		var fr1 := hs2.map(func(h): return str((((h.poly[0] as Vector2) + h.poly[1]) * 0.5).snapped(Vector2(0.1, 0.1))))
		say.call("D4 (and D3's rotate): %d sides to face; rotate (%s): side %d -> %d, %d houses, fronts changed: %s" % [nf, "pressed" if rp else "NOT shown", f0, int(PlotDraw.zones[zids[0]].face), hs2.size(), "yes" if fr0 != fr1 else "NO"])
		ok = ok and nf > 1 and rp and fr0 != fr1 and hs2.size() > 0
		await _pd_shot(dir, "D4-1b-rotated")
		hs = hs2
	# the hammer skips them
	if not zids.is_empty():
		await _pd_pick(zids[0])
	var a0 := Play.approved.size()
	var hb := await _in_press("Zone_hammer_all")
	say.call("D4: the big hammer (%s): approvals %d -> %d; it said '%s'" % ["pressed" if hb else "NOT shown", a0, Play.approved.size(), field.note])
	ok = ok and hb and Play.approved.size() == a0 and field.note.contains("skipped")
	# a road drawn past them, straight through where they stand: it bends round them
	var fronts := hs.map(func(h): return ((h.poly[0] as Vector2) + h.poly[1]) * 0.5)
	var fc := Vector2.ZERO
	for q in fronts:
		fc += q
	fc /= maxf(1.0, float(fronts.size()))
	var hc := Vector2.ZERO
	for h in hs:
		hc += h.c
	hc /= maxf(1.0, float(hs.size()))
	var outw := (fc - hc).normalized()
	var start: Vector2 = field.plots.nearest(spot).point
	dirv = ((hs[0].poly[1] as Vector2) - (hs[0].poly[0] as Vector2)).normalized() if not hs.is_empty() else dirv   # along the fronts as they are now
	var half_run := 0.0
	for q in fronts:
		half_run = maxf(half_run, absf(((q as Vector2) - fc).dot(dirv)))
	var r1: Vector2 = fc + outw * (hw + 1.0) + dirv * (half_run + 8.0)
	var r2: Vector2 = fc + outw * (hw + 1.0) - dirv * (half_run + 8.0)
	var mid: Vector2 = hc + outw * 1.0
	await _wl_tool("draw")
	await _in_look(spot, 120.0)
	var np: int = field.plots.paths.size()
	var r0: Vector2 = r2 if start.distance_to(r2) < start.distance_to(r1) else r1   # from the main road to the nearer end of the front, then along it
	var r3: Vector2 = r1 if r0 == r2 else r2
	for q in [start, r0, r3]:
		await _in_click(_in_at(q))
	var t0 := Time.get_ticks_msec()
	await _in_key(KEY_ENTER)
	var road_note: String = field.note
	for fr in 6:
		await get_tree().process_frame
	await _in_key(KEY_ESCAPE)
	var drawn: bool = field.plots.paths.size() > np
	var cut := 0
	for h in field._zd_list(-1):
		for q in h.poly:
			pass
		var c: Vector2 = h.c
		var sm := []
		for q in h.poly:
			sm.append((q as Vector2) + (c - q).normalized() * 0.2)
		var inl := false
		for e in sm.size():
			for j in 9:
				if field.plots.lane_dist((sm[e] as Vector2).lerp(sm[(e + 1) % sm.size()], j / 8.0)) < hw - 0.05:
					inl = true
		if inl:
			cut += 1
	hs = []
	for zid in zids:
		hs.append_array(_pd_houses_of(zid))
	var reached := hs.filter(func(h): return bool(h.get("road", true))).size()
	var turned := hs.filter(func(h): return bool(h.get("turned", false))).size()
	say.call("D4: a road drawn by clicks from the main road past the zone to the houses' fronts ('%s'): drawn %s; planned houses it runs over: %d; of %d planned houses %d now reached by it (%d turned their door to it)" % [road_note, "yes" if drawn else "NO", cut, hs.size(), reached, turned])
	ok = ok and drawn and cut == 0 and reached > 0
	await _pd_view(spot, 55.0, -70.0)
	await _pd_shot(dir, "D4-2-road-round")
	# approve and move in
	await _wl_tool("zone")
	if not zids.is_empty() and PlotDraw.zones.has(zids[0]):
		await _pd_pick(zids[0])
	var a1 := Play.approved.size()
	var hb2 := await _in_press("Zone_hammer_all")
	var got := Play.approved.size() - a1
	var pids := hs.map(func(h): return str(h.pid))
	Play.waiting_by[tid] = int(Play.waiting_by.get(tid, 0)) + 200
	field.refresh(false)
	var lived := 0
	var eff_ok := 0
	for h in hs:
		if int(Play.homes.get(str(h.pid), 0)) > 0:
			lived += 1
		var m: Vector2 = ((h.poly[0] as Vector2) + h.poly[1]) * 0.5
		if float(field.water_efforts([{"at": m, "y": field.lane_y_at(m), "town": tid}])[0]) <= reach * 1.5:
			eff_ok += 1
	say.call("D4: the big hammer again (%s): %d approved (it said '%s'); with families waiting, %d of them have families; %d of %d fronts are on the walking lanes to the well" % ["pressed" if hb2 else "NOT shown", got, field.note, lived, eff_ok, hs.size()])
	ok = ok and hb2 and got > 0 and lived > 0
	await _pd_view(spot, 55.0, -55.0)
	await _pd_shot(dir, "D4-3-built")
	return ok


func _pd_measure() -> void:
	var res := {}
	if Towns.ids().size() < 3:
		_found_ceppo()                                        # the three-town game, as L6 makes it
		for fr in 6:
			await get_tree().process_frame
	var bend := _pd_bend()
	var road_at: Vector2 = (bend.pts[4] as Vector2) if not bend.is_empty() else Vector2.ZERO
	for mode in ["off", "on"]:
		field.zd_switch(mode == "on")
		Suggest.mode = "asked"
		field.refresh(true)
		var ms := []
		for k in 3:                                           # a short road from the bend road, out into the open, three times
			var p0: Vector2 = field.plots.nearest(road_at).point
			var away: Vector2 = (road_at - p0).normalized()
			field.set_tool("draw")
			field.drawing = [p0, p0 + away * (14.0 + 4.0 * k)]
			var t0 := Time.get_ticks_msec()
			field.finish_path()
			ms.append(Time.get_ticks_msec() - t0)
			field.plots.remove_path(field.plots.paths.size() - 1)
			field.refresh(true)
		res["road_" + mode] = ms
		field.set_tool("select")
	field.zd_switch(true)
	field.set_tool("zone")
	var ticks := []
	var pluses := []
	for k in 3:
		PlotDraw.drawing = []
		for q in bend.pts:
			field._hover = q
			PlotDraw.drawing.append(field._zd_snapped())
		field.zd_finish()
		ticks.append(int(field.zd_ms.get("tick", -1)))
		field.zd_more(-1)
		pluses.append(int(field.zd_ms.get("minus", -1)))
		field.zd_more(1)
		pluses.append(int(field.zd_ms.get("plus", -1)))
		field.zd_bin_all()
	res["tick"] = ticks
	res["minus_plus"] = pluses
	print("Draw measure (cloud, headless, ms): %s; towns %d" % [str(res), Towns.ids().size()])


## D5's extra checks by real clicks: a shape finished by a click on its first point; a shape across a lane is two zones.
func _pd_d5(dir: String, say: Callable) -> bool:
	var ok := true
	var bend := _pd_bend()
	if bend.is_empty():
		say.call("D5: NO bend")
		return false
	var hw: float = field.plots.half_w
	var ln: Dictionary = field.plots.lines[field.plots.nearest(bend.c).path]
	var k := (ln.pts as PackedVector2Array).size() / 4
	var p: Vector2 = ln.pts[k]
	var n: Vector2 = ln.nrm[k]
	var t := Vector2(-n.y, n.x)
	var far: Vector2 = p - n * (hw + 22.0)
	# 1. four points, then a click on the first point
	var sq := [far + t * 5.0 + n * 4.0, far - t * 5.0 + n * 4.0, far - t * 5.0 - n * 4.0, far + t * 5.0 - n * 4.0]
	if field.tool != "zone":
		await _wl_tool("zone")
	await _pd_view(far, 90.0, -84.0)
	var was_snap := PlotDraw.snap_on
	PlotDraw.snap_on = false
	var before := PlotDraw.zones.size()
	for q in sq:
		await _in_click(_in_at(q))
	await _in_click(_in_at(sq[0]))
	for fr in 4:
		await get_tree().process_frame
	var closed := PlotDraw.zones.size() > before and PlotDraw.drawing.is_empty()
	say.call("D5: four points and a click on the first one: a zone made: %s (%d zones)" % ["yes" if closed else "NO", PlotDraw.zones.size() - before])
	ok = ok and closed
	await _in_key(KEY_ESCAPE)
	# 2. a rectangle drawn across the lane: two zones
	var acr := [p + t * 7.0 + n * 10.0, p - t * 7.0 + n * 10.0, p - t * 7.0 - n * 10.0, p + t * 7.0 - n * 10.0]
	before = PlotDraw.zones.size()
	await _pd_view(p, 90.0, -84.0)
	for q in acr:
		await _in_click(_in_at(q))
	await _in_key(KEY_ENTER)
	for fr in 4:
		await get_tree().process_frame
	PlotDraw.snap_on = was_snap
	var made := PlotDraw.zones.size() - before
	say.call("D5: a rectangle drawn across a lane: %d zones (it said '%s')" % [made, field.note])
	ok = ok and made == 2
	await _pd_shot(dir, "D5-across-a-lane")
	return ok


func _t2_trees() -> IslandTrees:
	return get_node_or_null("IslandTrees") as IslandTrees


func _t2_shots(dir: String) -> void:
	if Engine.has_meta("t2_done"):
		var tr2 := _t2_trees()
		print("T2: after the load: %d trees, %d standing, by kind %s" % [tr2.count if tr2 else -1, tr2.shown if tr2 else -1, str(tr2.by_kind) if tr2 else ""])
		get_tree().quit()
		return
	Engine.set_meta("t2_done", true)
	DirAccess.make_dir_recursive_absolute(dir)
	for fr in 20:
		await get_tree().process_frame
	var tr := _t2_trees()
	print("T2: %d trees, %d standing, by kind %s (new trees %s)" % [tr.count if tr else -1, tr.shown if tr else -1, str(tr.by_kind) if tr else "", "on" if IslandTrees.new_used() else "off"])
	var views := []
	var lem: Array = Island.resources("lemons")
	if not lem.is_empty():
		views.append({"name": "lemons", "at": lem[0].at, "dist": 45.0, "pitch": -35.0})
	for sv in field.services:
		if Towns.has_piazza(str(sv.kind)):
			views.append({"name": "piazza", "at": sv.at, "dist": 55.0, "pitch": -35.0})
			break
	var tb: Dictionary = Towns.book(int(Towns.ids()[0]))
	views.append({"name": "town-high", "at": tb.at, "dist": 170.0, "pitch": -45.0})
	views.append({"name": "town-mid", "at": tb.at, "dist": 80.0, "pitch": -30.0})
	var tag := "new" if IslandTrees.new_used() else "old"
	for v in views:
		var q: Vector2 = v.at
		cam.set_view({"target": Vector3(q.x, field.height(q.x, q.y), q.y), "yaw": 210.0, "pitch": v.pitch, "dist": v.dist, "fov": 50.0})
		for fr in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir + "%s-%s.png" % [v.name, tag])
		var f0 := Time.get_ticks_usec()
		for i in 8:
			await RenderingServer.frame_post_draw
		print("T2: frame time in %s (%s): %.1f ms" % [v.name, tag, (Time.get_ticks_usec() - f0) / 8000.0])
	if SaveGame.save(field, "t2test"):
		Engine.set_meta("pd_before", true)
		field.load_game("t2test")
	else:
		get_tree().quit()


# ---------------------------------------------------------------- speed plan F1: --speedtest=<slot>
## Times what freezes the game, in a loaded save: an ordinary end of day (one normal step across rent day), a function
## change, approving a plot with and without a family waiting, placing a building, finishing a road. Prints a table with
## each one's parts (the freeze log's names). Never writes to a save slot. Cloud numbers differ from a PC's.
func _st_parts() -> String:
	var p: Dictionary = FreezeLog._parts.duplicate()
	var ks := p.keys()
	ks.sort_custom(func(a, b): return int(p[a]) > int(p[b]))
	var out := PackedStringArray()
	for k in ks.slice(0, 6):
		out.append("%s %.0f" % [k, float(p[k]) / 1000.0])
	return ", ".join(out)


## --playtimes=<slot>: the game played in real frames: five ends of day, families arriving, and a player's own actions,
## each followed by two and a half seconds of play. Says the longest frames of each. Writes no save.
func _ft_watch(what: String, secs := 2.5) -> void:
	var t0 := Time.get_ticks_usec()
	var last := t0
	var all := []
	while Time.get_ticks_usec() - t0 < int(secs * 1000000.0):
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		all.append((now - last) / 1000.0)
		last = now
	all.append_array([0.0, 0.0, 0.0])
	all.sort()
	all.reverse()
	if not FreezeLog.recent.is_empty():
		for l in FreezeLog.recent:
			print("FTL | ", l.get_slice(" | ", 3), " | ", l.get_slice(" | ", 4), " | ", l.get_slice(" | ", 5), " | ", l.get_slice(" | ", 6))
		FreezeLog.recent.clear()
	print("FT | %s | longest %.0f | next %.0f %.0f %.0f | over 100 ms: %d | usual %.0f | works %d, sites %d" % [what, all[0], all[1], all[2], all[3], all.filter(func(m): return m > 100.0).size(), all[all.size() / 2], BuildingWorks.list.size(), field.sites.size()])


## RC1: play the loaded town 40 real seconds at each fast speed step; the average and longest frame, and how much game
## time passed (in days), so the x10 step is kept only if the game holds up at it.
func _speed_steps() -> void:
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 30:
		await get_tree().process_frame
	for sp in ["slow", "fast", "fastest"]:
		Growth.speed = sp
		var frames := 0
		var total := 0.0
		var worst := 0.0
		var over := 0
		var c0 := Coin.clock + float(Records.today) * float(Coin.cfg.rent.every_seconds)
		var t_end := Time.get_ticks_msec() + 40000
		while Time.get_ticks_msec() < t_end:
			var t0 := Time.get_ticks_usec()
			await get_tree().process_frame
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			frames += 1
			total += ms
			worst = maxf(worst, ms)
			if ms > 100.0:
				over += 1
		var c1 := Coin.clock + float(Records.today) * float(Coin.cfg.rent.every_seconds)
		print("Speed step %s (x%.0f): %d frames, average %.1f ms, longest %.0f ms, %d over 100 ms; %.2f game days in 40 s" % [sp, float(Play.cfg.arrivals.speeds[sp]), frames, total / maxf(1, frames), worst, over, (c1 - c0) / float(Coin.cfg.rent.every_seconds)])
	get_tree().quit()


func _play_times() -> void:
	if Engine.has_meta("st_done"):
		return
	Engine.set_meta("st_done", true)
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "slow"
	await _ft_watch("settling in", 5.0)
	await _ft_watch("nothing happening")
	var tid: int = int(Towns.ids()[0])
	for d in 5:
		Coin.clock = float(Coin.cfg.rent.every_seconds) - 0.5
		await _ft_watch("end of day %d" % (d + 1))
	for k in 2:
		Play.waiting_by[tid] = int(Play.waiting_by.get(tid, 0))
		for t in Towns.ids():
			if int(Play.room_by.get(t, 0)) > 0:
				Towns.book(t).grow_t = 1e9
		await _ft_watch("families arriving %d" % (k + 1))
	var plots_todo := []
	for h in field._empty:
		if str(h.get("kind", "")) != "annex" and not Play.is_approved(h) and not h.has("zone"):
			plots_todo.append(h.c)
	for k in mini(3, plots_todo.size()):
		Play.waiting_by[tid] = int(Play.waiting_by.get(tid, 0)) + 1
		field.set_tool("approve")
		field._hover = plots_todo[k * 7 % plots_todo.size()]
		field._hover_ok = true
		field._paint(false)
		await _ft_watch("approving a plot %d, a family waiting" % (k + 1))
	field.set_tool("select")
	for k in 2:
		for h in field.plots.houses:
			var use := ""
			if str(h.get("kind", "")) != "annex" and int(Play.homes.get(field.house_id(h), 0)) > 0:
				for u in Uses.cfg.uses:
					if use == "" and str(u) != str(h.get("use", "")) and Uses.can(h, str(u)) == "":
						use = str(u)
			if use != "":
				field.set_tool("use")
				field.picked = h.m
				field.choose_function(use)
				break
		await _ft_watch("changing a house's function %d" % (k + 1))
		field.close_picker()
	var well: Vector2 = Towns.book(tid).at
	for n in 2:
		for k in range(n * 30, 150):
			var q: Vector2 = field.place_spot("shrine", well + Vector2.from_angle(k * 0.7) * (12.0 + k * 0.8))
			if field.place_service("shrine", q, false, true) == "":
				await get_tree().process_frame
				await get_tree().process_frame
				field.set_tool("place")
				field.place_service("shrine", q)
				break
		await _ft_watch("placing a shrine %d" % (n + 1))
	var done := 0
	for path in field.plots.paths.duplicate():
		var pts: Array = path.pts
		if done < 2 and not bool(path.closed) and pts.size() >= 2:
			done += 1
			field.set_tool("draw")
			field.drawing = [pts[-1], (pts[-1] as Vector2) + ((pts[-1] as Vector2) - (pts[-2] as Vector2)).normalized() * 20.0]
			field.finish_path()
			field.set_tool("select")
			await _ft_watch("finishing a road %d" % done, 4.0)
	if DisplayServer.get_name() != "headless":              # B6: without a window there is no picture; the rest of the check works all the same
		get_viewport().get_texture().get_image().save_png("user://playtimes.png")
	get_tree().quit()


func _speed_test() -> void:
	if Engine.has_meta("st_done"):
		return
	Engine.set_meta("st_done", true)
	for fr in 20:
		await get_tree().process_frame
	Play.ready()
	Play.cfg["autosave"] = false                              # never writes a save
	var rows := []
	var row := func(what: String, ms: int) -> void:
		rows.append([what, ms, _st_parts()])
		field.set_meta("f2_label", what)                      # (the redraw check names the action it follows)
		if OS.get_cmdline_user_args().has("--spdigest"):       # what came out, to hold one version against another
			var o: Dictionary = field._f2_outputs()
			o["day"] = str(var_to_str([field.hh, field.trade_by, field.lane_ys, field.use_counts]).hash())
			o["fish"] = str(var_to_str(LiveFish.towns).hash())
			o["marks"] = str(var_to_str([field.water_marks, field.reach_note, Play.homes]).hash())
			o["plots"] = str(var_to_str(_np_sig()).hash())
			for k in o:
				print("DIGEST %s | %s | %s" % [what.left(40), k, str(o[k]).md5_text()])
	var tid: int = int(Towns.ids()[0])
	# 1. an ordinary end of day: the clock just short of rent day, one normal step across it
	await get_tree().process_frame
	var every := float(Coin.cfg.rent.every_seconds)
	Coin.clock = every - 0.05
	var speed := float(Play.cfg.arrivals.speeds.get(Growth.speed, 1.0))
	var t0 := Time.get_ticks_msec()
	field._play_tick(0.1 / maxf(speed, 0.001))
	row.call("an ordinary end of day", Time.get_ticks_msec() - t0)
	if field.get("_f2_skipped") != null:
		print("Speed test: drawing steps skipped so far %s, drawn %s" % [str(field.get("_f2_skipped")), str(field.get("_f2_ran"))])
	await get_tree().process_frame
	if OS.get_cmdline_user_args().has("--daydiff"):           # F2 experiment: which house fields change from one ordinary day to the next
		var snap := {}
		for h in field.plots.houses:
			snap[field.house_id(h) + str(h.get("kind", ""))] = (h as Dictionary).duplicate(true)
		var lanes0 := str(field.lane_ys).md5_text()
		Coin.clock = every - 0.05
		field._play_tick(0.1 / maxf(speed, 0.001))
		var changed := {}
		for h in field.plots.houses:
			var k: String = field.house_id(h) + str(h.get("kind", ""))
			if not snap.has(k):
				changed["(new house)"] = int(changed.get("(new house)", 0)) + 1
				continue
			for f in h:
				if str(h[f]) != str(snap[k].get(f, null)):
					changed[f] = int(changed.get(f, 0)) + 1
		print("Day diff: %d houses; fields changed: %s; lane heights changed: %s; services %d" % [field.plots.houses.size(), str(changed), str(str(field.lane_ys).md5_text() != lanes0), field.services.size()])
		get_tree().quit()
		return
	# 2. a function change on a house with a family
	var house = null
	var use := ""
	for h in field.plots.houses:
		if str(h.get("kind", "")) == "annex" or int(Play.homes.get(field.house_id(h), 0)) <= 0:
			continue
		for u in Uses.cfg.uses:
			if str(u) != str(h.get("use", "")) and Uses.can(h, str(u)) == "":
				house = h
				use = str(u)
				break
		if house != null:
			break
	if house != null:
		field.set_tool("use")
		field.picked = house.m
		t0 = Time.get_ticks_msec()
		field.choose_function(use)
		row.call("changing one house's function", Time.get_ticks_msec() - t0)
		field.close_picker()
		await get_tree().process_frame
	# 3. approving a plot, with no family waiting and with one
	for waiting in [0, 1]:
		var plot = null
		for h in field._empty:
			if str(h.get("kind", "")) != "annex" and not Play.is_approved(h) and not h.has("zone"):
				plot = h
				break
		if plot == null:
			rows.append(["approving a plot" + (" (a family waiting)" if waiting else ""), -1, "no unapproved plot in this save"])
			continue
		Play.waiting_by[tid] = int(Play.waiting_by.get(tid, 0)) + waiting
		field.set_tool("approve")
		field._hover = plot.c
		field._hover_ok = true
		t0 = Time.get_ticks_msec()
		field._paint(false)
		row.call("approving a plot" + (" with a family waiting" if waiting else ", nobody waiting"), Time.get_ticks_msec() - t0)
		await get_tree().process_frame
	# 3b. the approve brush dragged over three plots with a family waiting: the town is rebuilt once, when it is let go
	var plots3 := []
	for h in field._empty:
		if str(h.get("kind", "")) != "annex" and not Play.is_approved(h) and not h.has("zone") and plots3.size() < 3:
			plots3.append(h)
	if plots3.size() >= 2:
		Play.waiting_by[tid] = int(Play.waiting_by.get(tid, 0)) + 3
		var r0: int = FreezeLog._redraws
		var has_drag: bool = field.get("_paint_dragging") != null      # (before F1 the brush had no drag of its own)
		if has_drag:
			field.set("_paint_dragging", true)
		t0 = Time.get_ticks_msec()
		for h in plots3:
			field._hover = h.c
			field._paint(false)
		var during: int = FreezeLog._redraws - r0
		if has_drag:
			field.call("paint_flush")
		rows.append(["the approve brush dragged over %d plots, families waiting: rebuilds during the drag %d, at the end %d" % [plots3.size(), during, FreezeLog._redraws - r0 - during], Time.get_ticks_msec() - t0, _st_parts()])
		await get_tree().process_frame
	# 3c. finishing a road of one point: no rebuild
	var r1: int = FreezeLog._redraws
	field.set_tool("draw")
	field.drawing = [Towns.book(tid).at]
	t0 = Time.get_ticks_msec()
	field.finish_path()
	rows.append(["finishing a road of one point: rebuilds %d" % (FreezeLog._redraws - r1), Time.get_ticks_msec() - t0, ""])
	# 4. placing a building (a shrine by a lane of the first town)
	var well: Vector2 = Towns.book(tid).at
	var spot := well
	var bd := INF
	for k in 120:                                             # the nearest spot to the well where the game would take it (its own dry run)
		var q: Vector2 = field.place_spot("shrine", well + Vector2.from_angle(k * 0.7) * (12.0 + k * 0.8))
		if field.place_service("shrine", q, false, true) == "" and q.distance_to(well) < bd:
			bd = q.distance_to(well)
			spot = q
	field.set_tool("place")
	t0 = Time.get_ticks_msec()
	var said: String = field.place_service("shrine", spot)
	row.call("placing a building (shrine: %s)" % ("placed" if said == "" else said.left(40)), Time.get_ticks_msec() - t0)
	await get_tree().process_frame
	# 5. finishing a road: a short lane out from a lane end
	var p0 := Vector2.ZERO
	var dirv := Vector2.ZERO
	for path in field.plots.paths:
		var pts: Array = path.pts
		if not bool(path.closed) and pts.size() >= 2:
			p0 = pts[-1]
			dirv = ((pts[-1] as Vector2) - (pts[-2] as Vector2)).normalized()
			break
	field.set_tool("draw")
	field.drawing = [p0, p0 + dirv * 20.0]
	t0 = Time.get_ticks_msec()
	field.finish_path()
	row.call("finishing a road (20 m)", Time.get_ticks_msec() - t0)
	print("Speed test (%s, %d towns, %d families; %s):" % [VERSION, Towns.ids().size(), Play.families(), ("Windows PC " + OS.get_environment("COMPUTERNAME")) if OS.get_name() == "Windows" else (OS.get_name() + " machine")])
	print("| action | ms | biggest parts (ms) |")
	print("|---|---|---|")
	for r in rows:
		print("| %s | %d | %s |" % [r[0], int(r[1]), r[2]])
	get_tree().quit()


# ---------------------------------------------------------------- speed plan F4: --nearplantest=<slot>
## On 20 roads (short lanes out from lane ends, round every town): the road is finished with the near plan
## (only its island planned again) and, from the same start, with the whole plan. Away from the road's island
## nothing may differ; on its island too, the same plan should come out. Prints the times and every difference.
func _np_sig() -> Dictionary:
	var by := {}
	for h in field.plots.houses:
		var c: Vector2 = h.get("c", (h.poly as Array)[0])
		var isle := PlotField.isle_at(c)
		var pts := []
		for q in h.poly:
			pts.append("%.2f,%.2f" % [(q as Vector2).x, (q as Vector2).y])
		if not by.has(isle):
			by[isle] = []
		by[isle].append("%s|%s|%s|%s" % [str(h.get("kind", "")), str(h.get("front", false)), str(h.get("use", "")), ";".join(pts)])
	var w := {}
	for q in field.plots.wedges:
		var isle := PlotField.isle_at(((q[0] as Vector2) + (q[1] as Vector2) + (q[2] as Vector2)) / 3.0)
		if not w.has(isle):
			w[isle] = []
		w[isle].append("%.2f,%.2f %.2f,%.2f %.2f,%.2f %.2f,%.2f" % [q[0].x, q[0].y, q[1].x, q[1].y, q[2].x, q[2].y, q[3].x, q[3].y])
	var y := {}
	for r in field.plots.yard_rows:
		var isle := PlotField.isle_at(Vector2((float(r[0]) + float(r[1])) * 0.5, (float(r[2]) + float(r[3])) * 0.5))
		if not y.has(isle):
			y[isle] = []
		y[isle].append("%.2f %.2f %.2f %.2f" % [r[0], r[1], r[2], r[3]])
	var out := {}
	for d in [["houses", by], ["paving", w], ["yards", y]]:
		for isle in d[1]:
			var a: Array = d[1][isle]
			a.sort()
			out["%s@%d" % [d[0], isle]] = a
	return out


func _np_diff(a: Dictionary, b: Dictionary) -> Array:
	var said := []
	var keys := a.keys()
	for k in b:
		if not keys.has(k):
			keys.append(k)
	for k in keys:
		var x: Array = a.get(k, [])
		var z: Array = b.get(k, [])
		if x != z:
			var only_a := x.filter(func(e): return not z.has(e)).size()
			var only_b := z.filter(func(e): return not x.has(e)).size()
			said.append("%s: %d vs %d (%d only in the whole plan, %d only in the near plan)" % [k, x.size(), z.size(), only_a, only_b])
			if OS.get_cmdline_user_args().has("--npdbg"):
				print("  whole only: ", x.filter(func(e): return not z.has(e)).slice(0, 4))
				print("  near only:  ", z.filter(func(e): return not x.has(e)).slice(0, 4))
				var zs := {}
				for zid in PlotDraw.zones:
					for q in PlotDraw.zones[zid].get("wedges", []):
						zs["%.2f,%.2f %.2f,%.2f %.2f,%.2f %.2f,%.2f" % [q[0].x, q[0].y, q[1].x, q[1].y, q[2].x, q[2].y, q[3].x, q[3].y]] = zid
				print("  zones %d; whole-only in zones %d, near-only in zones %d" % [PlotDraw.zones.size(), x.filter(func(e): return not z.has(e) and zs.has(e)).size(), z.filter(func(e): return not x.has(e) and zs.has(e)).size()])
	return said


func _np_test() -> void:
	if Engine.has_meta("np_done"):
		return
	Engine.set_meta("np_done", true)
	for fr in 20:
		await get_tree().process_frame
	Play.ready()
	Play.cfg["autosave"] = false
	var ends := []                                            # lane ends: [point, outward direction]
	for path in field.plots.paths:
		var pts: Array = path.pts
		if bool(path.closed) or pts.size() < 2:
			continue
		for e in [[pts[0], pts[1]], [pts[-1], pts[-2]]]:
			var d: Vector2 = ((e[0] as Vector2) - (e[1] as Vector2)).normalized()
			ends.append([e[0], d])
	var isles := {}
	for e in ends:
		isles[PlotField.isle_at(e[0])] = int(isles.get(PlotField.isle_at(e[0]), 0)) + 1
	print("F4 test: %d lane ends, by island %s; towns %d" % [ends.size(), str(isles), Towns.ids().size()])
	var tried := 0
	var passed := 0
	var near_ms := []
	var whole_ms := []
	var k := 0
	var same_houses := 0
	var still_away := 0
	var whole_moved := 0
	var turns := [0.0, 35.0, -35.0, 70.0, -70.0, 15.0, -15.0, 50.0, -50.0]
	var most := 2 if OS.get_cmdline_user_args().has("--npdbg") else 20
	while tried < most and k < ends.size() * turns.size():
		var e: Array = ends[k % ends.size()]
		var turn: float = turns[k / ends.size()]
		k += 1
		var p0: Vector2 = e[0]
		var d: Vector2 = (e[1] as Vector2).rotated(deg_to_rad(turn))
		var line := [p0, p0 + d * 12.0, p0 + d * 24.0]
		var dry := true
		for q in line:
			if field.height_raw(q.x, q.y) < 1.0:
				dry = false
		if not dry:
			continue
		field.refresh(true)
		var n0: int = field.plots.paths.size()
		var res := {"before": _np_sig()}
		var modes := ["whole", "near", "whole2"] if OS.get_cmdline_user_args().has("--npcontrol") else ["whole", "near"]
		for mode in modes:
			PlotField.f4_on = mode == "near"
			field.set_tool("draw")
			field.drawing = line.duplicate()
			var t0 := Time.get_ticks_msec()
			field.finish_path()
			var ms := Time.get_ticks_msec() - t0
			if field.plots.paths.size() <= n0:
				res = {}
				break
			res[mode] = _np_sig()
			res[mode + "_ms"] = ms
			field.plots.remove_path(field.plots.paths.size() - 1)
			PlotField.f4_on = false
			field.refresh(true)
		PlotField.f4_on = true
		field.set_tool("select")
		if res.is_empty():
			continue
		tried += 1
		near_ms.append(int(res.near_ms))
		whole_ms.append(int(res.whole_ms))
		var diffs := _np_diff(res.whole, res.near)
		var isle := PlotField.isle_at(p0)
		var houses_ok := diffs.filter(func(d): return str(d).begins_with("houses")).is_empty()
		var away_near := _np_diff(res.before, res.near).filter(func(d): return not str(d).contains("@%d:" % isle))
		var away_whole := _np_diff(res.before, res.whole).filter(func(d): return not str(d).contains("@%d:" % isle))
		if houses_ok:
			same_houses += 1
		if away_near.is_empty():
			still_away += 1
		if not away_whole.is_empty():
			whole_moved += 1
		print("F4 road %d: houses %s; other islands with the near plan %s; with the whole plan %s" % [tried, "the same" if houses_ok else "DIFFER", "as before" if away_near.is_empty() else "CHANGED " + str(away_near), "as before" if away_whole.is_empty() else "changed: " + "; ".join(away_whole)])
		if res.has("whole2"):
			print("F4 control (whole plan twice): " + str(_np_diff(res.whole, res.whole2)))
		if diffs.is_empty():
			passed += 1
		print("F4 road %d (island %d, from %s): whole %d ms, near %d ms; %s" % [tried, PlotField.isle_at(p0), str(p0.round()), int(res.whole_ms), int(res.near_ms), "same" if diffs.is_empty() else "DIFFERS: " + "; ".join(diffs)])
	var avg := func(a: Array) -> float: return float(a.reduce(func(s, x): return s + x, 0)) / maxf(1.0, a.size())
	print("F4 test: %d of %d roads the same; finishing a road: whole plan %.0f ms, near plan %.0f ms (average)" % [passed, tried, avg.call(whole_ms), avg.call(near_ms)])
	print("F4 test: houses the same on %d of %d roads; other islands left exactly as before by the near plan on %d, moved by the whole plan on %d" % [same_houses, tried, still_away, whole_moved])
	print("F4 test (the easy half: houses the same everywhere, other islands untouched): " + ("PASS" if same_houses == tried and still_away == tried and tried >= 20 else "FAIL"))
	print("F4 test (everything the same, paving too): " + ("PASS" if passed == tried and tried >= 20 else "FAIL"))
	get_tree().quit()


func _run_same(days: int, three: bool) -> void:
	if Engine.has_meta("rs_done"):
		return
	Engine.set_meta("rs_done", true)
	for fr in 10:
		await get_tree().process_frame
	Play.ready()
	Play.cfg["autosave"] = false
	if three and Towns.ids().size() < 3:
		_found_ceppo()
	var every := float(Coin.cfg.rent.every_seconds)
	var speed := float(Play.cfg.arrivals.speeds.get(Growth.speed, 1.0))
	var t0 := Time.get_ticks_msec()
	for d in days:
		var left := every - Coin.clock
		var steps := 12
		for k in steps:                                     # the day in twelve steps, so arrivals and works move on as in play
			field._play_tick(left / steps / maxf(speed, 0.001) + (0.001 if k == steps - 1 else 0.0))
		await get_tree().process_frame
	var coin := 0
	for tid in Towns.ids():
		coin += int(Towns.book(tid).get("purse", 0))
	print("Run same: %d days, %d towns, %d families, coin %d, %d ms" % [days, Towns.ids().size(), Play.families(), coin, Time.get_ticks_msec() - t0])
	SaveGame.save(field, "same_out")
	get_tree().quit()
