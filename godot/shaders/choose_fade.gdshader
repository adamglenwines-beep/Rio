shader_type canvas_item;
// O12: the map while the player chooses where a house's goods go: all of it loses most of its colour, only the places he can choose (and the house itself) keep theirs, with a line round each in the
// colour of the trip. `mask` tells which place is seen at each pixel (drawn by scripts/deliver_view.gd): red = which line colour, in eighths; green = 1 seen, 0 hidden behind a roof; blue = which place, in 64ths.
render_mode unshaded;
uniform sampler2D picture : hint_screen_texture, filter_nearest;
uniform sampler2D mask : filter_nearest;
uniform float on : hint_range(0.0, 1.0) = 0.0;
uniform float colour = 0.2;
uniform float bright = 0.66;
uniform float veil = 0.12;
uniform vec3 veil_colour = vec3(0.42);
uniform float kept = 1.08;
uniform float line = 3.0;                                     // pixels
uniform vec2 dash = vec2(7.0, 5.0);                           // pixels: long, open
uniform vec4 lines[6];                                        // by the red of the mask

void fragment() {
	vec3 c = textureLod(picture, SCREEN_UV, 0.0).rgb;
	vec4 m = textureLod(mask, SCREEN_UV, 0.0);
	int me = int(m.b * 64.0 + 0.5);
	bool seen = me > 0 && m.g > 0.5;
	vec3 grey = mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, colour) * bright;
	grey = mix(grey, veil_colour, veil);
	vec3 col = seen ? min(c * kept, vec3(1.0)) : grey;
	float solid = 0.0;
	float dashed = 0.0;
	int which = 0;
	int which_hidden = 0;
	for (int r = 0; r < 2; r++) {
		for (int i = 0; i < 12; i++) {
			float a = float(i) * TAU / 12.0;
			vec4 q = textureLod(mask, SCREEN_UV + vec2(cos(a), sin(a)) * SCREEN_PIXEL_SIZE * line * (r == 0 ? 0.5 : 1.0), 0.0);
			int it = int(q.b * 64.0 + 0.5);
			if (it == 0 || (it == me && (seen || q.g < 0.5))) {
				continue;
			}
			if (q.g > 0.5) {
				solid += 1.0;
				which = int(q.r * 8.0 + 0.5);
			} else if (it != me) {
				dashed += 1.0;
				which_hidden = int(q.r * 8.0 + 0.5);
			}
		}
	}
	vec2 px = SCREEN_UV / SCREEN_PIXEL_SIZE;
	if (dashed > 0.0 && solid == 0.0 && !seen && mod(px.x + px.y, dash.x + dash.y) < dash.x) {
		col = mix(col, lines[which_hidden].rgb, clamp(dashed / 3.0, 0.0, 1.0) * 0.9);
	}
	if (solid > 0.0 && !seen) {
		col = mix(col, lines[which].rgb, clamp(solid / 3.0, 0.0, 1.0));
	}
	COLOR = vec4(mix(c, col, on), 1.0);
}
