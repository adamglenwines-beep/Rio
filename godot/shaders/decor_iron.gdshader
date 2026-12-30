shader_type spatial;
render_mode cull_back, diffuse_burley;
// DECO2 (30 Dec 2026): lamps and the wooden post of the Decorations (tools/kit/props/decor.py makes them, scripts/decor_view.gd gives the numbers). All of a piece is one surface: one draw call.
// COLOR of the mesh: r = how open it lies, g = an edge that wears bright, a = 0 iron, 0.5 the other stuff (the plinth's stone, the post's wood), 1 glass.
// The glass is not see-through (that would cost a second pass and sorting): what lies behind it is worked out here from the way one looks in, the panes on the other side, their bars, the socket and the bulb.
uniform sampler2D iron_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D iron_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D other_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D other_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 other_tint = vec3(1.0);
uniform vec2 other_scale = vec2(1.0);
uniform vec3 iron_tint = vec3(1.0);
uniform float rust = 0.35;
uniform vec3 mid = vec3(0.0);          // the middle of the foot of the glass, in the piece's own metres
uniform vec3 pane = vec3(0.1, 0.14, 0.3);   // its half-width below, above, and its height
uniform vec3 flame : source_color = vec3(1.0, 0.66, 0.32);
uniform vec3 amber : source_color = vec3(0.93, 0.76, 0.55);
uniform float strength = 5.0;
uniform float lit = 0.0;
varying vec3 at;
varying vec3 way;                      // from the eye to here, in the piece's own directions

void vertex() {
	at = VERTEX - mid;
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	way = VERTEX - eye;
}

void fragment() {
	vec4 mesh = COLOR;
	vec3 n_iron = texture(iron_n, UV).rgb;
	vec3 c = texture(iron_c, UV).rgb;
	if (mesh.a > 0.75) {
		vec3 d = normalize(way);
		float grow = (pane.y - pane.x) / pane.z;
		// the far side: of the four slanted panes, the foot and the head, which does this look meet first?
		float t = 9.0;
		float w = 0.0;                 // how near to a bar between two panes
		float foot = 0.0;
		vec4 off = vec4(d.x, -d.x, d.z, -d.z) - grow * d.y;
		vec4 gap = vec4(pane.x + grow * at.y) - vec4(at.x, -at.x, at.z, -at.z);
		for (int i = 0; i < 4; i++) {
			if (off[i] > 0.0001 && gap[i] > pane.x * 0.02) {
				t = min(t, gap[i] / off[i]);
			}
		}
		if (d.y < -0.0001 && -at.y / d.y < t) {
			t = -at.y / d.y;
			foot = 1.0;
		} else if (d.y > 0.0001 && (pane.z - at.y) / d.y < t) {
			t = (pane.z - at.y) / d.y;
			foot = 2.0;
		}
		vec3 p = at + d * t;
		float half_ = pane.x + grow * p.y;
		w = min(abs(p.x), abs(p.z)) / half_;
		vec3 back = amber * mix(0.80, 1.0, smoothstep(0.0, 0.5, p.y / pane.z));
		back *= 1.0 - 0.72 * smoothstep(0.86, 0.93, w) * step(foot, 0.5);                       // the bars on the other side, through dusty glass
		back = foot > 1.5 ? vec3(0.16, 0.12, 0.08) : foot > 0.5 ? amber * vec3(0.52, 0.44, 0.34) : back;
		// the bulb: how near to it does this look pass?
		vec3 b = vec3(0.0, pane.z * 0.50, 0.0) - at;
		vec3 round_ = vec3(1.0, 0.72, 1.0);
		vec3 e = d * round_;
		float s = clamp(dot(b * round_, e) / dot(e, e), 0.0, t);
		float near = length((d * s - b) * round_) / (pane.y * 0.30);
		float inside = 1.0 - smoothstep(0.92, 1.0, near);
		float rim = inside * smoothstep(0.55, 1.0, near);
		float wire = 1.0 - smoothstep(0.10, 0.34, near);
		// the socket over it, a short upright round
		vec2 q = vec2(length((at + d * s).xz) / (pane.y * 0.17), (at.y + d.y * s) / pane.z);
		float cap = (1.0 - smoothstep(0.85, 1.0, q.x)) * smoothstep(0.70, 0.73, q.y);
		vec3 seen = mix(back, vec3(0.17, 0.12, 0.07), cap);
		seen = mix(seen, amber * vec3(1.05, 1.0, 0.92), inside * 0.45 * (1.0 - cap));
		seen = mix(seen, amber * 0.62, rim * 0.5 * (1.0 - cap));
		seen = mix(seen, vec3(1.0, 0.90, 0.66), wire * 0.8 * (1.0 - cap));
		// the pane itself: dust in its corners, thicker at the foot
		vec2 g = abs(UV - vec2(0.5, 0.5)) * 2.0;
		float dirt = clamp(0.55 * pow(g.x, 6.0) + 0.7 * pow(max(0.0, 1.0 - UV.y * 1.6), 3.0), 0.0, 1.0) * (0.6 + 1.6 * texture(iron_c, UV * 0.9 + 0.3).g);
		float slant = clamp(1.0 - abs(dot(NORMAL, VIEW)), 0.0, 1.0);
		vec3 film = amber * vec3(0.86, 0.82, 0.76);
		ALBEDO = mix(seen, film, clamp(0.30 + 0.35 * slant + 0.5 * dirt, 0.0, 0.92)) * mix(1.0, 0.80, dirt);
		ROUGHNESS = 0.16 + 0.4 * dirt;
		SPECULAR = 0.45;
		// at night: the wire, the glow round it, and all the panes warm from it
		float halo = exp(-near * near * 0.38);
		EMISSION = lit * strength * (flame * (0.20 + 0.62 * halo) * (1.0 - 0.35 * dirt) * mix(vec3(1.0), seen / amber, 0.55) + vec3(1.0, 0.86, 0.62) * (inside * 0.8 + wire * 1.6) * (1.0 - cap));
	} else {
		float other = step(0.25, mesh.a);
		vec3 o = texture(other_c, UV * other_scale).rgb * other_tint;
		float grain = c.g * 4.5;                                                               // (the picture of the iron is dark: about 1 here)
		vec3 iron = mix(c, vec3(dot(c, vec3(0.333))) * vec3(0.72, 0.655, 0.575), 0.9) * iron_tint;                       // (the picture is a little green; and in the shade the sky makes a grey iron bright blue: a warm black instead)
		iron = mix(iron, vec3(0.105, 0.052, 0.026), rust * smoothstep(0.75, 0.30, mesh.r) * smoothstep(0.75, 1.15, grain));      // rust sits where the rain stands
		iron = mix(iron, vec3(0.145, 0.134, 0.12), mesh.g * 0.55 * clamp(grain - 0.45, 0.0, 1.0));                              // and hands and wind keep the edges bright
		ALBEDO = mix(iron, o, other) * mesh.r;
		NORMAL_MAP = mix(n_iron, texture(other_n, UV * other_scale).rgb, other);
		NORMAL_MAP_DEPTH = mix(0.45, 0.9, other);
		ROUGHNESS = mix(0.52 - 0.12 * mesh.g, 0.92, other);
		SPECULAR = mix(0.30, 0.25, other);
		AO = mix(1.0, mesh.r, 0.6);
	}
}
