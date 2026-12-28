shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// D1 (plots, checks and cliffs run): the broken blocks at the foot and at the edge of the sea cliffs (scripts/cliff_stone.gd), in the
// colours and the light of the rock they fell from (cliff_solid.gdshader; numbers: data/cliff_look.json solid.look and solid.block).
#include "res://shaders/picture_means.gdshaderinc"
#include "res://shaders/shore_waves.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D rock_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 pale = vec3(0.42, 0.417, 0.402);
uniform vec3 dark = vec3(0.14, 0.141, 0.14);
uniform vec3 band = vec3(1.1, 0.95, 0.68);
uniform vec3 band_at = vec3(0.6, 2.2, 0.65);
uniform vec2 greys = vec2(0.3, 0.9);           // between which two shares of pale and dark the blocks lie
uniform float faces = 0.35;                    // how much one side of a block differs from the next
uniform float grain = 0.7;
uniform float grain_bump = 0.9;
uniform float picture_m = 2.6;                 // metres the stone picture covers
uniform float foot_dark = 0.5;                 // how dark a block is low down, where it meets the ground
uniform vec3 own_light = vec3(0.0);
uniform vec3 evening = vec3(1.0);                      // times the sun's light
uniform vec3 tint = vec3(1.0);                         // what the rock's own pictures add to its grey
uniform float sky_share = 0.32;
uniform float sky_less = 0.65;
uniform float soft = 0.16;
uniform float wet_height = 0.0;
uniform float wet_dark = 0.66;
varying vec3 wp;
varying float lot;
varying float rise;                            // how far above its middle (in its lengths)

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	UV *= size;                                            // in metres, however big the block is
	lot = fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 43758.5453);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	rise = (wp.y - o.y) / size;
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n) + vec3(1e-4, 0.0, 0.0));
	TANGENT = t;
	BINORMAL = cross(n, t);
}

void fragment() {
	vec2 uv = UV / picture_m + vec2(lot, lot * 7.0) + COLOR.r * 3.7;
	vec3 lum = vec3(0.3, 0.55, 0.15);
	float g = dot(texture(rock_tex, uv).rgb, lum) / dot(MEAN_ROCK_BLOCK, lum);
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 c = mix(dark, pale, clamp(mix(greys.x, greys.y, lot) + (COLOR.r - 0.5) * faces, 0.0, 1.0));
	c *= mix(1.0, clamp(g, 0.3, 1.7), grain);
	c *= 1.0 - foot_dark * smoothstep(0.3, -0.25, rise);
	c = mix(c, c * 0.55, smoothstep(0.25, -0.3, wp.y));
	float swash = wp.y + (texture(noise_tex, wp.xz * 0.13).r - 0.5) * 1.2;
	c = mix(c, c * band, band_at.z * smoothstep(band_at.y, mix(band_at.x, band_at.y, 0.4), swash));
	if (wet_height > 0.0) {
		c = mix(c, c * vec3(wet_dark * 0.96, wet_dark, wet_dark * 1.04), smoothstep(wet_height, wet_height * 0.35, swash) * (shore_beat.z > 0.5 ? shore_damp : 1.0));
	}
	if (shore_beat.z > 0.5 && wp.y < 1.6) {              // V14: the wet band climbs with each wave
		vec3 ss = shore_spot(wp.xz);
		if (ss.z > 0.5) {
			c = shore_on_rock(c, wp.y, textureLod(shore_waves, ss.xy, 0.0).rg, texture(noise_tex, wp.xz * 0.017 + vec2(0.13, 0.57)).rgb, texture(noise_tex, wp.xz * 0.23).rgb);
		}
	}
	NORMAL_MAP = vec3(texture(rock_nrm, uv).rg, 1.0);
	NORMAL_MAP_DEPTH = grain_bump;
	c *= tint;
	ALBEDO = c;
	float to_sky = smoothstep(-0.6, 0.9, up.y);            // in shade too its sides are not all alike
	AO = sky_share * (1.0 - sky_less * smoothstep(-0.15, 0.6, up.y)) * mix(0.45, 1.1, to_sky);
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = soft;
	SPECULAR = 0.0;
	EMISSION = c * own_light * mix(0.5, 1.3, to_sky);
}

// as Godot's own wrapped light (ROUGHNESS: how far it reaches round a corner), but the sun's light is tinted: by day it is warm and in the
// evening orange, and grey stone would look like sand or brick. What lies in the shade is not touched by that.
void light() {
	float d = max(0.0, (dot(NORMAL, LIGHT) + ROUGHNESS) / ((1.0 + ROUGHNESS) * (1.0 + ROUGHNESS)));
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * evening;
}
