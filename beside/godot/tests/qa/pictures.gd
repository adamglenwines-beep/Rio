extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## V1 (24 Dec 2026): the same town, the same places, with the pictures (textures) of two or more checkouts, one after the other in ONE run: the
## finished pictures of another checkout (its .godot/imported) are put into the very same textures. So nothing else can differ, and one start is enough.
##   --qasave=<slot>  --out=<dir>  --places=<json file>  --sets=now,old=/path/to/other/godot,...      (now = this checkout)
##   --shaders: that checkout's shaders too, where they differ
##   places: [{"name","x","z","up","yaw","pitch","dist","hour","step","time"}]; step: a second picture with the camera a hand's breadth (5 cm) aside,
##   to see how much a dot changes (flicker); time: whole frames are timed there, the sets taking turns (--rounds=3 --frames=6).
## Prints what the pictures take on the card, by set and by kind. tools/textures/compare_sets.py makes the numbers from what this writes.

func run(m) -> void:
	var out := QA.arg("out", "/tmp/pictures")
	var places: Array = JSON.parse_string(FileAccess.get_file_as_string(QA.arg("places")))
	var sets := []
	for s in QA.arg("sets", "now").split(","):
		sets.append([s.get_slice("=", 0), s.get_slice("=", 1) if "=" in s else ""])
	QA.prep(m, float(places[0].hour))
	for i in 10:
		await m.get_tree().process_frame
	for p in places:                                              # one lap first: the grass near the camera and the foam are laid bit by bit, and must be there for
		_go(m, p)                                                 # the first set as well (without this the first set stood on bare ground, 24 Dec 2026)
		m.get_viewport().disable_3d = true
		for i in 60:
			await m.get_tree().process_frame
	m.get_viewport().disable_3d = false
	Engine.time_scale = 0.0
	var hg = m.get_tree().root.find_child("HillGrass", true, false)
	if hg and QA.has("shaders"):                                  # (until V1 the grass read the ground's pictures itself)
		for k in ["scrub_tex", "dry_tex"]:
			hg.mat.set_shader_parameter(k, hg.ground_mat.get_shader_parameter(k))
	var now := ""
	for s in sets:
		if s[0] != now:
			swap(s[1])
			now = s[0]
		for p in places:
			if p.has("only") and not s[0] in p.only:
				continue
			_go(m, p)
			await _settle(m)
			await QA.snap(m, "%s/%s-%s.png" % [out, p.name, s[0]], 2)
			if bool(p.get("step", false)):
				_go(m, p, 0.05)
				await QA.snap(m, "%s/%s-%s-step.png" % [out, p.name, s[0]], 2)
			print("QA %s %s: textures %.0f MB, card %.0f MB, the run at its most %s" % [s[0], p.name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, most()])
		weigh(s[0])
	var rounds := int(QA.arg("rounds", "0"))
	for r in rounds:
		if most().to_int() > int(QA.arg("mostmb", "11000")) * 1024:
			print("QA: no more rounds, the run has taken %s" % most())
			break
		for s in sets:
			if s[0] != now:
				swap(s[1])
				now = s[0]
			for p in places:
				if not bool(p.get("time", false)):
					continue
				_go(m, p)
				await _settle(m)
				await QA.snap(m, "", 2)
				var t := []
				for i in int(QA.arg("frames", "6")):
					var t0 := Time.get_ticks_usec()
					await m.get_tree().process_frame
					await RenderingServer.frame_post_draw
					t.append((Time.get_ticks_usec() - t0) / 1000.0)
				t.sort()
				print("QA time round %d %s %s: middle %.0f ms, quickest %.0f" % [r, s[0], p.name, t[t.size() / 2], t[0]])
	print("QA pictures: done")
	m.get_tree().quit()


## Grass, roofs and foam near the camera are made while nothing is painted; after a change of hour the sky's light needs some frames, small ones.
## (QA.snap only does so when the 3D picture is drawn at full size, which the game's own setting is not: it then took sixty whole frames a place.)
var _hour := -1.0
func _settle(m) -> void:
	var vp: Viewport = m.get_viewport()
	vp.disable_3d = true
	for i in 60:
		await m.get_tree().process_frame
	RoofTiles.pump(-1.0)
	vp.disable_3d = false
	if not is_equal_approx(_hour, float(m.time_h)):
		var was := vp.scaling_3d_scale
		vp.scaling_3d_scale = 0.25
		for i in 10:
			await m.get_tree().process_frame
		vp.scaling_3d_scale = was
		_hour = float(m.time_h)


func _go(m, p: Dictionary, aside := 0.0) -> void:
	if not is_equal_approx(float(m.time_h), float(p.hour)):
		m._set_time(float(p.hour))
	var at := Vector3(p.x, maxf(PlotField.height(p.x, p.z), 0.0) + float(p.get("up", 0.0)), p.z)
	var yaw := float(p.yaw)
	at += Vector3(cos(deg_to_rad(yaw)), 0, -sin(deg_to_rad(yaw))) * aside
	QA.look(m, at, yaw, float(p.pitch), float(p.dist))


static func most() -> String:
	var o := []
	OS.execute("grep", ["VmHWM", "/proc/%d/status" % OS.get_process_id()], o)      # (Linux only)
	return str(o[0]).trim_prefix("VmHWM:").strip_edges() if o and str(o[0]) != "" else "?"


## Every picture in use (outside ui/) is filled again from the other checkout; "" = this one.
static func swap(root: String) -> void:
	var n := 0
	for p in list("res://"):
		if not ResourceLoader.has_cached(p):
			continue
		var f := made(p, root)
		if root != "" and not FileAccess.file_exists(f):          # (that checkout has only the pictures that differ)
			f = made(p, "")
		if f == "" or (load(p) as CompressedTexture2D).load(f) != OK:
			print("QA: no finished picture of %s in %s" % [p, root])
			continue
		n += 1
	print("QA: %d pictures from %s" % [n, root if root != "" else "this checkout"])
	if QA.has("shaders"):
		shaders(root)


## --shaders: the drawing rules (shaders) of the other checkout as well, so that a set is the whole of what was seen there. Only those that differ; each
## is built once more, which takes memory in the cloud, so --rounds stop when the run has taken more than --mostmb. A checkout without shaders/ keeps this one's.
static var _own := {}                                          # path -> its text here, with everything it includes
static func shaders(root: String) -> void:
	var n := []
	for f in DirAccess.get_files_at("res://shaders"):
		var p := "res://shaders/" + f
		if not f.ends_with(".gdshader") or not ResourceLoader.has_cached(p):
			continue
		if not _own.has(p):
			_own[p] = whole(p, "res://")
		var t: String = _own[p] if root == "" or not FileAccess.file_exists(root + "/shaders/" + f) else whole(p, root + "/")
		var sh := load(p) as Shader
		if t != str(sh.get_meta("text", _own[p])):
			sh.code = t
			sh.set_meta("text", t)
			n.append(f)
	print("QA: other shaders: %s" % ", ".join(n))


## A shader's text with what it includes written out, all from one checkout.
static func whole(p: String, base: String) -> String:
	var out := []
	for l in FileAccess.get_file_as_string(p.replace("res://", base)).split("\n"):
		if l.strip_edges().begins_with("#include"):
			out.append(whole(l.get_slice("\"", 1), base))
		else:
			out.append(l)
	return "\n".join(out)


static func made(p: String, root: String) -> String:
	var c := ConfigFile.new()
	var base := "res://" if root == "" else root + "/"
	if c.load(p.replace("res://", base) + ".import") != OK:
		return ""
	for k in ["path", "path.bptc", "path.s3tc"]:
		if c.has_section_key("remap", k):
			return str(c.get_value("remap", k)).replace("res://", base)
	return ""


static func list(d: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(d):
		if f.ends_with(".import") and f.get_basename().get_extension() in ["jpg", "png", "webp"]:
			out.append(d.path_join(f.get_basename()))
	for s in DirAccess.get_directories_at(d):
		if not s.begins_with(".") and s != "ui" and not FileAccess.file_exists(d.path_join(s).path_join(".gdignore")):
			out.append_array(list(d.path_join(s)))
	return out


## What the pictures in use take on the card. (Without packing a dot takes 4 bytes there, whether or not the file has an alpha.)
static func weigh(who: String) -> void:
	var by := {}
	var sum := 0.0
	var n := 0
	var top := []
	for p in list("res://"):
		if not ResourceLoader.has_cached(p):
			continue
		var img := (load(p) as Texture2D).get_image()
		var b := float(img.get_data_size())
		if img.get_format() == Image.FORMAT_RGB8:
			b *= 4.0 / 3.0
		b /= 1048576.0
		var k: String = {Image.FORMAT_RGB8: "unpacked", Image.FORMAT_RGBA8: "unpacked", Image.FORMAT_DXT1: "BC1", Image.FORMAT_DXT5: "BC3", Image.FORMAT_RGTC_RG: "BC5", Image.FORMAT_BPTC_RGBA: "BC7"}.get(img.get_format(), "other %d" % img.get_format())
		by[k] = float(by.get(k, 0.0)) + b
		sum += b
		n += 1
		top.append([b, p.trim_prefix("res://"), k])
	top.sort_custom(func(a, b): return a[0] > b[0])
	print("QA weigh %s: %d pictures in use, %.0f MB: %s" % [who, n, sum, str(by)])
	print("QA biggest %s: %s" % [who, "; ".join(top.slice(0, 14).map(func(a): return "%s %.1f %s" % [a[1], a[0], a[2]]))])
