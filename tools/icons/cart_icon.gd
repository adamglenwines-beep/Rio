extends SceneTree
## O12: the cart's icon (godot/ui/icons/cart.png): the kit's own hand cart with its crates, seen a little from above, the sun from the upper left as on the other icons. make_cart_icon.py starts this and puts it on the plate.
##   -- OUT.png YAW PITCH SIZE
func _init() -> void:
	var vp := SubViewport.new(); vp.size = Vector2i(768, 768); vp.transparent_bg = true; vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	var c: Node3D = load("res://kit/props/street/handcart.glb").instantiate(); vp.add_child(c)
	var box := AABB(); var first := true
	for n in c.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = n.transform * n.get_aabb(); box = b if first else box.merge(b); first = false
	var a := OS.get_cmdline_user_args()
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = float(a[3]) if a.size() > 3 else maxf(box.size.x, box.size.z) * 1.15
	var yaw := deg_to_rad(float(a[1])); var pit := deg_to_rad(float(a[2]))
	var d := Vector3(sin(yaw) * cos(pit), sin(pit), cos(yaw) * cos(pit)); var mid := box.get_center()
	vp.add_child(cam); cam.look_at_from_position(mid + d * 20.0, mid)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0, 0, 0, 0); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(1, 0.97, 0.92); env.ambient_light_energy = 0.95; cam.environment = env
	var sun := DirectionalLight3D.new(); vp.add_child(sun); sun.light_energy = 1.7; sun.light_color = Color(1, 0.95, 0.86); sun.shadow_enabled = true
	sun.look_at_from_position(cam.global_transform.basis * Vector3(-2.0, 2.6, 2.2), Vector3.ZERO)
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(a[0]); quit()
