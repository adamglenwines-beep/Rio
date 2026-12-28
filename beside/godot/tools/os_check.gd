extends SceneTree
## OS2: the shop-front rule on made-up walls, no game needed. godot --headless --path godot --script tools/os_check.gd
func _init() -> void:
	var looks := {}
	var bad := 0
	for L in [2.8, 4.2, 6.0, 9.0]:
		for lv in [1, 2, 3, 4, 5]:
			for t in 3:
				var walls := [{"a": Vector2(-L / 2, 0), "b": Vector2(L / 2, 0), "n": Vector2(0, 1), "rise": 0.3 * t}]
				var f := ShopFronts.pick("osteria", "h%.1f" % L, walls, func(at: Vector2, r: float) -> bool: return r < 0 or (at.y > r * 0.5 and at.y < 7.0), lv, {}, t)
				var k := ShopFronts.look_key(f)
				looks[k] = true
				var sign := k.contains("sign") or k.contains("board")
				if not sign or f.wall < 0:
					bad += 1
				if t == 0:
					print("wall %.1f m, level %d: %s %s" % [L, lv, k, f.note])
	print("%d different looks, %d without a door or a sign" % [looks.size(), bad])
	quit()
