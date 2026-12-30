extends RefCounted
## Two trials of 30 December 2026, for docs/research/README.md, part 2. NOT A GO: Adam has pictures and decides. Nothing in the game uses this file.
## 1 (--c): the harbour's water mirrors what stands beside it, not only the sky. 2 (--w): painted walls with brush marks. Both change the text of a shader while
## the game runs, take "today" and "try" of each view, and put it back. Made for v1.568, for still pictures in the cloud; the mirror is far too dear as it is.
## Run: copy it to godot/tests/qa/, then -- --play --qasave=<slot> --qa=res://tests/qa/trials.gd --out=<folder> --c=name,hour,x,z,yaw,pitch,dist,height
const QA := preload("res://tests/qa/qa.gd")

const HEAD := """
uniform sampler2D mir_scr : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D mir_dep : hint_depth_texture, repeat_disable, filter_nearest;
float mir_z(vec2 s, mat4 inv) {
	vec4 v = inv * vec4(s * 2.0 - 1.0, textureLod(mir_dep, s, 0.0).r, 1.0);
	return v.z / v.w;
}
"""
const BODY := """
	vec3 mirror_col = sky_clear;
	float mirror_hit = 0.0;
	{
		vec3 mn = normalize(vec3(rip.x * 0.38 - slope.x * 0.08, 1.0, rip.y * 0.38 - slope.y * 0.08));
		vec3 rw = reflect(-to_eye, mn);
		rw.y = max(rw.y, 0.015);
		vec3 rv = (VIEW_MATRIX * vec4(normalize(rw), 0.0)).xyz;
		float st = max(0.30, -VERTEX.z * 0.008);
		float was = 0.0;
		float now = 0.0;
		for (int i = 0; i < 64; i++) {
			was = now;
			now += st;
			st *= 1.06;
			vec3 q = VERTEX + rv * now;
			if (q.z > -0.1) { break; }
			vec4 c4 = PROJECTION_MATRIX * vec4(q, 1.0);
			vec2 s = c4.xy / c4.w * 0.5 + 0.5;
			if (s.x < 0.002 || s.x > 0.998 || s.y < 0.002 || s.y > 0.998) { break; }
			float z = mir_z(s, INV_PROJECTION_MATRIX);
			float near_by = z - q.z;
			if (near_by > 0.0 && near_by < st * 2.0 + 0.6) {
				float a = was;
				float b = now;
				for (int k = 0; k < 5; k++) {
					float c = (a + b) * 0.5;
					vec3 qq = VERTEX + rv * c;
					vec4 cc = PROJECTION_MATRIX * vec4(qq, 1.0);
					vec2 ss = cc.xy / cc.w * 0.5 + 0.5;
					if (mir_z(ss, INV_PROJECTION_MATRIX) - qq.z > 0.0) { b = c; s = ss; } else { a = c; }
				}
				vec2 edge = smoothstep(vec2(0.0), vec2(0.06), s) * smoothstep(vec2(0.0), vec2(0.06), 1.0 - s);
				mirror_hit = edge.x * edge.y;
				mirror_col = textureLod(mir_scr, s, clamp(log2(1.0 + now * 0.12), 0.0, 3.0)).rgb;
				break;
			}
		}
	}
	// as much as calm water really mirrors from this side (Fresnel), and so much less of its own colour
	float real = 0.02 + 0.98 * pow(1.0 - clamp(to_eye.y, 0.0, 1.0), 5.0);
	SPECULAR *= 1.0 - mirror_hit;
	ALBEDO *= 1.0 - real * mirror_hit;
	EMISSION = haze_colour * haze_glow * hz + (sky_clear * share * (1.0 - mirror_hit) + mirror_col * real * mirror_hit) * (1.0 - foam) * (1.0 - 0.5 * hz);
"""
const EMIT := "	EMISSION = haze_colour * haze_glow * hz + sky_clear * (share * (1.0 - foam) * (1.0 - 0.5 * hz));"

const WALL_HEAD := """
// how thick the lime lies, in metres: strokes of a broad brush laid criss-cross, and a wall that is not quite flat
float brushed(vec2 p) {
	vec2 a = vec2(0.82 * p.x + 0.57 * p.y, -0.57 * p.x + 0.82 * p.y);
	vec2 b = vec2(0.77 * p.x - 0.64 * p.y, 0.64 * p.x + 0.77 * p.y);
	float which = smoothstep(0.42, 0.58, texture(noise_tex, p * 0.13 + 0.21).b);
	float s = mix(texture(noise_tex, a * vec2(0.22, 1.5)).r, texture(noise_tex, b * vec2(0.24, 1.7) + 0.37).g, which);
	return s * 0.0075 + texture(noise_tex, p * 0.35 + 0.11).r * 0.022 + texture(noise_tex, p * 0.07 + 0.53).g * 0.07;
}

void fragment() {"""
const WALL_END := "	ALBEDO = col * COLOR.rgb;\n	ROUGHNESS = 0.95;\n	SPECULAR = 0.15;"
const WALL_BODY := """
	if (an.y < 0.5) {
		float dm = max(length(dFdx(uv)), length(dFdy(uv)));
		float e = max(0.012, dm);
		float h0 = brushed(uv);
		vec3 g = ((brushed(uv + vec2(e, 0.0)) - h0) * vec3(an.z, 0.0, an.x) + (brushed(uv + vec2(0.0, e)) - h0) * vec3(0.0, 1.0, 0.0)) / e;
		g -= wnrm * dot(g, wnrm);
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wnrm - g * (1.0 - patch_mask)), 0.0)).xyz);
		col *= 1.0 + 5.0 * (fract(h0 * 0.0) + (texture(noise_tex, vec2(0.82 * uv.x + 0.57 * uv.y, -0.57 * uv.x + 0.82 * uv.y) * vec2(0.22, 1.5)).r - 0.5) * 0.025);
	}
"""

func _find(n: Node, out: Array) -> void:
	if n is GeometryInstance3D:
		var ms := [n.material_override]
		if n is MeshInstance3D and n.mesh:
			for i in n.mesh.get_surface_count():
				ms.append(n.mesh.surface_get_material(i))
				ms.append(n.get_surface_override_material(i))
		for x in ms:
			if x is ShaderMaterial and x.shader and str(x.shader.resource_path).find("water") >= 0 and not out.has(x):
				out.append(x)
	for c in n.get_children():
		_find(c, out)

func run(m) -> void:
	var f = m.field
	Growth.speed = "paused"
	QA.prep(m, 11.0)
	f.set_tool("select")
	for i in 4:
		await m.get_tree().process_frame
	var mats := []
	_find(m, mats)
	var sea: Shader = mats[0].shader
	var plain: String = sea.code
	var mir: String = plain.replace("shader_type spatial;", "shader_type spatial;\n" + HEAD).replace(EMIT, BODY)
	var plaster: Shader = load("res://shaders/plaster.gdshader")
	var smooth: String = plaster.code
	var rough: String = smooth.replace("void fragment() {", WALL_HEAD).replace(WALL_END, WALL_BODY + WALL_END)
	print("TRY water changed ", mir.length() - plain.length(), " walls changed ", rough.length() - smooth.length(), " places ", plain.count(EMIT), " ", smooth.count(WALL_END))
	for v in OS.get_cmdline_user_args():
		if not (v.begins_with("--c=") or v.begins_with("--w=")):
			continue
		var wall: bool = v.begins_with("--w=")
		var c: PackedStringArray = v.substr(4).split(",")
		m._set_time(float(c[1]))
		QA.look(m, Vector3(float(c[2]), float(c[7]), float(c[3])), float(c[4]), float(c[5]), float(c[6]), 45.0)
		for way in ["today", "try"]:
			if wall:
				plaster.code = rough if way == "try" else smooth
			else:
				sea.code = mir if way == "try" else plain
			for i in 3:
				await m.get_tree().process_frame
			await QA.snap(m, "%s/%s-%s.png" % [QA.arg("out"), c[0], way], 8)
			print("TRY ", c[0], " ", way)
		sea.code = plain
		plaster.code = smooth
	print("PICS ALLDONE")
	m.get_tree().quit()
