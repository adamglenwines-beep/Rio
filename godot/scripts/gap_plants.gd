extends RefCounted
## N15 (28 Dec 2026), AS1: the plants of the vegetable plot that fills a gap: chard, tomatoes, cabbages, beans, lettuce and basil, three of each. Made by tools/kit/props/plants.py
## (leaves cut out of pictures, three levels of detail in one mesh); they wear PropKit.PLANTS, one material for all plants. Drawing only. Used by preload.
const FILE := "res://kit/props/plants/vegetables.glb"

static var plants := {}                                          # "cabbage0" -> its mesh


static func _plant(kind: String, seed_: int) -> Mesh:
	if plants.is_empty():
		var all: Node = (load(FILE) as PackedScene).instantiate()
		for v in all.get_children():
			plants[String(v.name)] = (v.get_child(0) as MeshInstance3D).mesh
		all.free()
	return plants[kind + str(seed_)]
