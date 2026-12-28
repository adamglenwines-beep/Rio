shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_burley;
// TREE1 (28 Dec 2026): the needles of the stone pine. Each card is stored once and drawn from both sides. The see-through value of the vertex colour is the number of the clump a card
// belongs to; here the clump goes to its place in one of the three crowns. Which crown: the number of the tree in its group, so that trees side by side have different ones.
const int CLUMPS = 67;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 home[67];                                         // where the model has each clump
uniform vec4 place[201];                                       // where it stands in crown 0, 1, 2, and its size (0: left out)
uniform vec4 more[201];                                        // its turn, light and warmth there
uniform float cut = 0.42;
uniform float gain = 0.06;                                     // small on the screen more of each needle is kept
uniform float bright = 0.75;
uniform vec3 tone = vec3(1.0);
uniform vec3 through = vec3(0.05, 0.065, 0.02);

void vertex() {
	int c = clamp(int(round(COLOR.a * 255.0)), 0, CLUMPS - 1);
	int k = (INSTANCE_ID % 3) * CLUMPS + c;
	float sn = sin(more[k].x);
	float cs = cos(more[k].x);
	vec3 p = VERTEX - home[c].xyz;
	VERTEX = vec3(cs * p.x + sn * p.z, p.y, cs * p.z - sn * p.x) * place[k].w + place[k].xyz;
	NORMAL = vec3(cs * NORMAL.x + sn * NORMAL.z, NORMAL.y, cs * NORMAL.z - sn * NORMAL.x);
	COLOR.rgb *= tone * more[k].y * vec3(1.0 + more[k].z, 1.0, 1.0 - more[k].z) * bright;
}

void fragment() {
	vec4 t = texture(tex, UV, -0.4);
	vec2 px = UV * vec2(textureSize(tex, 0));
	float mip = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	vec3 g = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float edge = smoothstep(0.04, 0.24, abs(dot(g, VIEW)));    // a card seen edge-on fades out: no thin streaks
	if (t.a * (1.0 + gain * mip) * edge < cut) {               // (small on the screen the needles would melt away)
		discard;
	}
	ALBEDO = t.rgb * COLOR.rgb;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;                                      // the light follows the crown, whichever side is seen
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	BACKLIGHT = through;
}
