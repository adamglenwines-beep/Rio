shader_type spatial;
// Cliff rock pieces (v1.50, tools/kit/rocks.py, main.gd -> _valley_crags). Paints rock exactly as
// shaders/field.gdshader paints steep ground: light and dark beds by height, then the cliff
// texture laid from three sides in world space at two sizes. So a piece set into a cliff has
// the same beds and the same stone running through it. Numbers: data/ground.json -> rock.
#include "res://shaders/picture_means.gdshaderinc"
#include "res://shaders/shore_waves.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D rock_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float rock_amount = 1.0;
uniform float rock_tile = 6.0;
uniform float rock_tile_far = 31.0;
uniform float rock_hue = 0.3;
uniform float rock_contrast = 1.0;
uniform float far_from = 20.0;
uniform float far_to = 90.0;
uniform float wet_height = 0.0;
uniform float wet_dark = 0.66;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float far = smoothstep(far_from, far_to, length(CAMERA_POSITION_WORLD - wp));
	vec3 an = abs(normalize(wn));
	float sidex = an.x / (an.x + an.z + 0.0001);
	float beds = mix(texture(noise_tex, wp.xy * vec2(0.035, 0.19)).r, texture(noise_tex, wp.zy * vec2(0.035, 0.19)).r, sidex);
	float grain = mix(texture(noise_tex, wp.xy * 0.45).r, texture(noise_tex, wp.zy * 0.45).r, sidex);
	vec3 rock = mix(vec3(0.57, 0.51, 0.43), vec3(0.37, 0.33, 0.30), smoothstep(0.35, 0.65, beds));
	rock *= mix(0.78 + 0.44 * grain, 0.92 + 0.16 * grain, rock_amount);
	if (rock_amount > 0.0) {
		vec4 rp_mean = MEAN_ROCK_PEBBLE;
		vec3 tw = an * an * an * an;
		tw /= tw.x + tw.y + tw.z;
		vec3 rn = texture(rock_tex, wp.zy / rock_tile).rgb * tw.x + texture(rock_tex, wp.xz / rock_tile).rgb * tw.y + texture(rock_tex, wp.xy / rock_tile).rgb * tw.z;
		vec3 rf = texture(rock_tex, wp.zy / rock_tile_far + vec2(0.37, 0.61)).rgb * tw.x + texture(rock_tex, wp.xz / rock_tile_far + vec2(0.37, 0.61)).rgb * tw.y + texture(rock_tex, wp.xy / rock_tile_far + vec2(0.37, 0.61)).rgb * tw.z;
		vec3 rrel = mix(rn * mix(vec3(1.0), rf / rp_mean.rgb, 0.5), rf, far * 0.85) / rp_mean.rgb;
		float lum_r = dot(rock, vec3(0.3, 0.55, 0.15));
		vec3 rvar = mix(vec3(dot(rrel, vec3(0.3, 0.55, 0.15))), rrel, rock_hue * 2.0);
		vec3 tr = mix(rock * mix(vec3(1.0), rvar, rock_contrast), rp_mean.rgb * rrel * (lum_r / dot(rp_mean.rgb, vec3(0.3, 0.55, 0.15))), rock_hue);
		rock = mix(rock, tr, rock_amount);
	}
	// darker at and below the waterline, like the ground
	rock = mix(rock, rock * 0.55, smoothstep(0.25, -0.3, wp.y));
	if (wet_height > 0.0) {
		rock = mix(rock, rock * vec3(wet_dark * 0.96, wet_dark, wet_dark * 1.04), smoothstep(wet_height, wet_height * 0.35, wp.y) * (shore_beat.z > 0.5 ? shore_damp : 1.0));
	}
	if (shore_beat.z > 0.5 && wp.y < 1.6) {              // V14: the wet band climbs with each wave
		vec3 ss = shore_spot(wp.xz);
		if (ss.z > 0.5) {
			rock = shore_on_rock(rock, wp.y, textureLod(shore_waves, ss.xy, 0.0).rg, texture(noise_tex, wp.xz * 0.017 + vec2(0.13, 0.57)).rgb, texture(noise_tex, wp.xz * 0.23).rgb);
		}
	}
	ALBEDO = rock * COLOR.rgb;
	ROUGHNESS = 0.96;
}
