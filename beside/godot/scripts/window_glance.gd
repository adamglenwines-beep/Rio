extends CompositorEffect
## WINDOW1 (30 Dec 2026): hears when the window's own view is painted (window_eye.gd). It is painted before the player's, so the lights can be given back here what the player's picture needs.

var want := false                          # told before each picture, taken back here
var was := []
var after := Callable()                    # func(was)


func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT


func _render_callback(_type: int, _data: RenderData) -> void:
	if want:
		want = false
		if after.is_valid():
			after.call(was)
