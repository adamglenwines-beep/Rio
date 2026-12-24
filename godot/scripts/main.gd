extends Node3D
## Borgo Godot test, V1: a small flat Ligurian scene (piazza, one lane, six houses).
## Everything is built here in code at start-up; there is no generator and no gameplay.
## To change a house, edit its entry in HOUSES below.

const QUAY_Z := 14.0   # the paving ends here and the sea begins
const VERSION := "v1.371 · The field in pieces: the daily rules"
const WONK_LEVELS := [["off", 0.0], ["gentle", 0.5], ["normal", 1.0], ["storybook", 1.6]]
static var keep_view := {}
static var plot_mode := false    # true: the empty field for drawing paths (v1.18) instead of the town
var field: PlotField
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
	var his_way := FreshStart.his_way(p1_args)                # C1 (v1.354): --freshstart plays the way Adam does: nothing is switched, so plots are drawn and none come by themselves, as in a game he opens
	var draw_test := p1_args.any(func(a): return str(a).get_slice("=", 0) == "--drawtest")   # C1: that starts the stories (tests/qa/stories.gd), which play that way too
	if not p1_args.is_empty() and not his_way and not draw_test and not p1_args.has("--askplots") and not Engine.has_meta("p1_mode_set"):   # P1: scripted games and tests keep plots along every road unless they ask (once: a load keeps the save's setting)
		Engine.set_meta("p1_mode_set", true)
		Suggest.ready()
		Suggest.mode = "every"
	if not p1_args.is_empty() and not his_way and not draw_test and not p1_args.has("--plotdraw") and not Engine.has_meta("pd_mode_set"):   # plot drawing: scripted games and tests keep the old plots unless they ask (once: a load keeps the save's setting)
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
	if not OS.get_cmdline_user_args().is_empty():
		await play("flags").run()                             # F2: every other start flag, the tests and the picture-taking (tests/play/)


## F2: a file of tests/play/ (the tests and picture-taking that a start flag asks for; `game` in them is this node). Kept, so that what it
## remembers outlives a scene that is built again.
static var _play_scripts := {}
var _plays := {}
func play(file: String) -> Object:
	if not _plays.has(file):
		if not _play_scripts.has(file):
			_play_scripts[file] = load("res://tests/play/%s.gd" % file)
		_plays[file] = _play_scripts[file].new()
		_plays[file].game = self
	return _plays[file]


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
	sea.process_priority = 1 if GozzoNew.on() else 0          # H1: after the boats have moved, else they are drawn flat at sea level and the swell goes over them (--oldgozzo: as it was)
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
	var rock := Cliffs.rock_map(str(Island.isles[0].name), n)    # D1
	DrawnGround.know(0, hf, rock)                                # D4: what stands on the ground asks there how high it is drawn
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
			var am := _island_tile(hf, parts, n, half, Vector2.ZERO, tx, tz, x1, z1, depth, mat, wall_mat, rock)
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
				f.mesh = _island_coarse(hf, n, half, Vector2.ZERO, tx, tz, x1, z1, cc, float(G.coarse_drop), mat, rock)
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
	sea.after = func() -> void: field.moorings().ride(sea)    # H1: buoys, ropes and oar blades
	sea.process_priority = 1 if GozzoNew.on() else 0          # H1: after the boats have moved, else they are drawn flat at sea level and the swell goes over them (--oldgozzo: as it was)
	add_child(sea)
	if OS.get_cmdline_user_args().has("--timing"):
		print("Island ground: ", near.get_child_count(), " tiles, ", tris, " triangles, ", t1 - t0, " ms")
		if Island.isles.size() > 1:
			print("Other islands: ", Island.isles.size() - 1, " islands, ", other_tris, " triangles in full detail, ", other_far_tris, " from far off, ", Time.get_ticks_msec() - t1, " ms")


## One square tile of an island's ground in full detail: the open ground as a grid, and the
## terraced ground cut into level strips and walls. `at` is the island's middle in the sea.
## Returns null where the whole tile is open sea.
func _island_tile(hf: PackedFloat32Array, parts: PackedVector3Array, n: int, half: float, at: Vector2, tx: int, tz: int, x1: int, z1: int, depth: float, mat: Material, wall_mat: Material, rock := PackedByteArray()) -> ArrayMesh:
	var tst: float = PlotField.V.terrace_step
	var w := x1 - tx + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()                          # D1: 1 less blue = how much of this spot is under the cliffs' rock, 1 less alpha = how far the ground gives way to it (Cliffs.rock_map)
	var round_it := PackedByteArray()                       # D4: how far it gives way a metre to the left, right, up and down, so that the shader can work out which way the ground faces there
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
			if not rock.is_empty():
				cols.append(Color(1.0, 1.0, 1.0 - rock[k] / 255.0, 1.0 - rock[n * n + k] / 255.0))
				var g := n * n + k
				for by in [rock[g - 1] if ix > 0 else 0, rock[g + 1] if ix < n - 1 else 0, rock[g - n] if iz > 0 else 0, rock[g + n] if iz < n - 1 else 0]:
					round_it.append(by)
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
		if not cols.is_empty():
			arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_INDEX] = idx
		var with := 0
		if round_it.count(0) < round_it.size():
			arr[Mesh.ARRAY_CUSTOM0] = round_it
			with = Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, with)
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
func _island_coarse(hf: PackedFloat32Array, n: int, half: float, at: Vector2, tx: int, tz: int, x1: int, z1: int, cc: int, drop: float, mat: Material, rock := PackedByteArray()) -> ArrayMesh:
	var cv := PackedVector3Array()
	var cn := PackedVector3Array()
	var cl := PackedColorArray()                              # D1: as in _island_tile
	var ci := PackedInt32Array()
	var cw := (x1 - tx) / cc + 1
	var ch := (z1 - tz) / cc + 1
	for jz in ch:
		for jx in cw:
			var k := mini(tz + jz * cc, n - 1) * n + mini(tx + jx * cc, n - 1)
			cv.append(Vector3(-half + (k % n) + at.x, hf[k] - drop, -half + (k / n) + at.y))
			if not rock.is_empty():
				cl.append(Color(1.0, 1.0, 1.0 - rock[k] / 255.0, 1.0 - rock[n * n + k] / 255.0))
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
	if not cl.is_empty():
		arr2[Mesh.ARRAY_COLOR] = cl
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
	var rock := Cliffs.rock_map(str(s.name), n)                  # D1
	DrawnGround.know(i, hf, rock)                                # D4
	var tile := int(Island.cfg.ground.tile)
	var tz := 0
	while tz < n - 1:
		var tx := 0
		while tx < n - 1:
			var am := _island_tile(hf, parts, n, half, s.at, tx, tz, mini(tx + tile, n - 1), mini(tz + tile, n - 1), depth, mat, wall_mat, rock)
			if am != null and am.get_surface_count() > 0:
				var g := MeshInstance3D.new()
				g.mesh = am
				near.add_child(g)
				for si in am.get_surface_count():
					other_tris += am.surface_get_array_len(si) / 3 if am.surface_get_array_index_len(si) == 0 else am.surface_get_array_index_len(si) / 3
			tx += tile
		tz += tile
	var f := MeshInstance3D.new()
	f.mesh = _island_coarse(hf, n, half, s.at, 0, 0, n - 1, n - 1, int(F.cell), float(F.drop), mat, rock)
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
		var c: Array = Cliffs.S().stones.sea if Cliffs.solid() and TerraceLook.on() else SeaRocks.cfg.get("colour", [0.58, 0.53, 0.47])   # D1: of the cliffs' stone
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
	var aside := MeshBuilder.new()                           # D1: never shown (the other rocks stay as they were)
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
			var hangs := Cliffs.solid() and y > 2.0          # D1: it would stick to a sheer wall of rock
			(aside if hangs else mb).rock("boulder", Vector3(p.x, y + r * 0.2, p.y), Vector3(r, r * rng.randf_range(0.5, 0.8), r * rng.randf_range(0.7, 1.1)),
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
	if what == "gozzo" and field:                              # H1: the fishing boats are drawn again
		if valley_sea:
			valley_sea.process_priority = 1 if GozzoNew.on() else 0
		field._boats_sig = ""
		field._draw_boats()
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
			(_crag_args[1] as GroundCover).replant()             # D4: without the rock the ground stands, and the plants on it
			if field.trees != null:
				field.trees.rehide()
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
		if Cliffs.solid() and TerraceLook.on() and rock_on:           # D1: the fallen rocks are of the cliffs' stone
			var fc: Array = Cliffs.S().stones.fallen
			boulder_mat.albedo_color = Color(fc[0], fc[1], fc[2])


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
	if field != null and not cliffs.is_empty():                # D1
		Cliffs.keep_clear(field.services)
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
	Cliffs.daylight(day, low)                            # D1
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
			crag_holder.visible = crags_on and not (Cliffs.on() and not cliffs.is_empty())      # D1: never on top of the new rock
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


## A town-scene house in the active palette's colours (v1.44). The paths test gives each house
## a colour slot by its layout rules; here the houses are hand-placed, so they take slots in the
## order they are built, which keeps neighbours apart. Houses with a photo wall (tint white)
## and palettes without house colours ("Before") are left as they are.
const PAL_SLOTS := 12
var _pal_n := 0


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
		if nd.has_meta("not_hull"):                            # H1: oars and crew
			continue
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


static var _level_before := ""


static var _fixed_before := []
static var fixed_only := ""          # --fixedonly=a: do just that step and stay open (for pictures)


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


static var _pe_before := ""


## Plan W1 (v1.207): the water line in a real town. --waterlineshots=<prefix>.
static var _wl_before := ""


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


## Plan W2 (v1.208): a cistern on hill ground beyond the wells, by input events. --cisternshots=<prefix>.
static var _ct_before := ""
