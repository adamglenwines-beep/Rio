shader_type spatial;
// Made by tools/neighbour/shaders.py from kit/props/plants/plants.gdshader: do not change it here. CUSTOM0 = the colour of the house this pot or flower belongs to.
render_mode cull_disabled, diffuse_burley;
// AS1 (28 Dec 2026): all potted plants, window boxes and balcony flowers. One picture, one material, one surface for each piece: pots, soil, leaves and flowers together.
// The see-through value of the vertex colour says what a part is (tools/kit/props/plants.py SLOTS): 0 leaf or flower in its own colour, 1 and 2 flowers in the colours of the house,
// 3 solid (soil, bark, iron, cactus), 4 and 5 clay, 6 to 9 glazed pots. Cut out, not see-through (no blending): the light is worked out once for each dot.
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float cut = 0.46;
uniform float bright = 1.12;
uniform vec3 through = vec3(0.045, 0.075, 0.018);          // a little sun comes through the leaves
// The colours (linear light) of one house: PropKit gives them to each piece. As they stand here: a plant that belongs to no house.
varying flat vec3 paint;
varying flat float part;

void vertex() {
	part = round(COLOR.a * 15.0);
	paint = CUSTOM0.rgb;
}

void fragment() {
	vec4 t = texture(tex, UV);
	vec3 c = t.rgb;
	if (part < 2.5) {
		vec2 px = UV * vec2(textureSize(tex, 0));
		float mip = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
		if (t.a * (1.0 + 0.13 * mip) < cut) {              // (small on the screen the thin parts would melt away)
			discard;
		}
		if (part > 0.5) {                                  // petals take the colour, the yellow middle stays
			c *= mix(paint, vec3(1.0), smoothstep(0.35, 0.75, 1.0 - t.b / max(t.r, 0.01)));
		}
		BACKLIGHT = through;
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	} else {
		c *= paint;
		float old = part > 3.5 && part < 5.5 ? (1.0 - t.a) * 1.55 : 0.0;
		c = mix(c, vec3(0.62, 0.53, 0.44) * (0.55 + 0.45 * t.g), old * 0.62);   // the chalk that comes out of old clay
		ROUGHNESS = part > 5.5 ? 0.35 : 0.95;
		SPECULAR = part > 5.5 ? 0.45 : 0.15;
	}
	ALBEDO = c * COLOR.rgb * COLOR.rgb * bright;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;                                  // a card is lit the same from both sides
	}
}
