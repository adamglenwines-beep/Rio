class_name PickerView
extends Node3D
## DEMO-TERRPICK (3 Jan 2027, Adam: "Terrace food should be picked at the terrace."): somebody who stands picking at a terrace or field, near the camera, reaches
## out in a loop instead of standing still. Drawing only (MoversView asks it, frame by frame, for each picker it would draw standing). Numbers: data/gather.json
## picking. STAND-IN: the figure is the test villager (kit/people/test/villager.glb), whose skeleton plays the movement; the game's own man and woman are baked
## moments of a walk and cannot play a new movement here. Adam will film the real movements himself (claude/jobs/DEMO-TERRPICK.md).

var _pool: Array = []                    # [{node, player, clip}]
var _used := 0
var _scene: PackedScene = null
var _cfg := {}
var shown := 0                           # how many moved in the last picture (for the tests)


func _ready() -> void:
	Gather.ready()
	_cfg = Gather.cfg.get("picking", {})
	if not _cfg.is_empty() and ResourceLoader.exists(str(_cfg.model)):
		_scene = load(str(_cfg.model))


## Which movement a good's picker makes ("" = none: he stands).
static func move_of(good: String) -> String:
	Gather.ready()
	return str((Gather.cfg.get("picking", {}).get("by_good", {}) as Dictionary).get(good, ""))


static func near_sq() -> float:
	Gather.ready()
	return pow(float(Gather.cfg.get("picking", {}).get("near_m", 0.0)), 2.0)


func begin() -> void:
	_used = 0


## One picker at `where` (as the standing figure would be), picking `good`; `beat` (0 to 1) puts each at its own moment. False: no room (he is drawn standing).
func put(where: Transform3D, good: String, beat: float) -> bool:
	var kind := move_of(good)
	if _scene == null or kind == "" or _used >= int(_cfg.get("most", 0)):
		return false
	var M: Dictionary = _cfg.moves[kind]
	if _used >= _pool.size():
		var node := _scene.instantiate() as Node3D
		node.name = "Picker%d" % _pool.size()
		add_child(node)
		var ap := node.find_children("*", "AnimationPlayer", true, false)
		if ap.is_empty():
			node.queue_free()
			_scene = null
			return false
		_pool.append({"node": node, "player": ap[0], "clip": ""})
	var P: Dictionary = _pool[_used]
	var player: AnimationPlayer = P.player
	var clip := str(M.clip)
	if str(P.clip) != clip or not player.is_playing():
		if not player.has_animation(clip):
			return false
		player.get_animation(clip).loop_mode = Animation.LOOP_PINGPONG      # (a reach out, and back the same way)
		player.play(clip, 0.2, float(M.speed))
		player.seek(beat * player.get_animation(clip).length, true)
		P.clip = clip
	(P.node as Node3D).transform = where
	(P.node as Node3D).visible = true
	_used += 1
	return true


## After the last one of a picture: the others are put away.
func done() -> void:
	shown = _used
	for i in range(_used, _pool.size()):
		var P: Dictionary = _pool[i]
		if (P.node as Node3D).visible:
			(P.node as Node3D).visible = false
			(P.player as AnimationPlayer).stop()
			P.clip = ""
