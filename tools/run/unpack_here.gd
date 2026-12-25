extends SceneTree
## For machines without a graphics card (the cloud) only. Pictures packed for the card in the finest way (BPTC) are read there dot by dot by program,
## which makes every picture taken about a quarter slower (measured 24 Dec 2026). This writes the imported copies in .godot/imported again without the
## packing. Nothing in the repo changes; the picture is the same to the last level. An import does not undo it, unless the picture itself changes.
##   godot --headless --path godot -s res://../tools/run/unpack_here.gd      (undo: delete godot/.godot/imported/*.bptc.* and import)


func _init() -> void:
	var done := 0
	var left := 0
	for imp in _imports("res://"):
		var c := ConfigFile.new()
		if c.load(imp) != OK:
			continue
		var f := str(c.get_value("remap", "path.bptc", ""))
		if f == "" or not FileAccess.file_exists(f):
			continue
		var b := FileAccess.get_file_as_bytes(f)
		if b.size() < 52 or b.slice(0, 4).get_string_from_ascii() != "GST2" or b.decode_u32(36) != 0:
			continue
		if b.decode_u32(48) != Image.FORMAT_BPTC_RGBA:
			left += 1
			continue
		var img: Image = (load(f) as Texture2D).get_image()
		if img == null or img.decompress() != OK:
			print("not unpacked: ", f)
			continue
		var head := b.slice(0, 52)
		head.encode_u32(44, img.get_mipmap_count())
		head.encode_u32(48, img.get_format())
		head.append_array(img.get_data())
		var g := ProjectSettings.globalize_path(f)
		var o := FileAccess.open(g + ".new", FileAccess.WRITE)
		o.store_buffer(head)
		o.close()
		DirAccess.rename_absolute(g + ".new", g)
		var m := g.substr(0, g.find(".bptc.ctex")) + ".md5"
		if FileAccess.file_exists(m):
			var t := FileAccess.get_file_as_string(m)
			var i := t.find("dest_md5=\"")
			var w := FileAccess.open(m, FileAccess.WRITE)
			w.store_string(t.substr(0, i + 10) + FileAccess.get_md5(g) + t.substr(i + 42))
			w.close()
		done += 1
	print("Unpacked for this machine: %d pictures (%d were already)" % [done, left])
	quit()


func _imports(d: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(d):
		if f.ends_with(".import"):
			out.append(d.path_join(f))
	for s in DirAccess.get_directories_at(d):
		if not s.begins_with(".") and not FileAccess.file_exists(d.path_join(s).path_join(".gdignore")):
			out.append_array(_imports(d.path_join(s)))
	return out
