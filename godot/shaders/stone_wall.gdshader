shader_type spatial;
#include "res://shaders/rain_wet.gdshaderinc"
#include "res://shaders/first_pass.gdshaderinc"
// PL1 (piazza look run): one stone of a wall. Every stone is a copy of a small rounded block (a MultiMesh
// instance, scripts/stone_wall.gd). The surface picture is laid from three sides in the stone's own
// world-sized space, shifted by a number each stone carries (INSTANCE_CUSTOM), so no two stones show the
// same patch and the picture does not run on across a joint. The stone's colour comes from its instance
// colour; the mesh's own vertex colour darkens the rounded edges, which draws the joints.

uniform sampler2D col_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm_tex : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float tex_scale = 0.75;
uniform vec3 tex_mean : source_color = vec3(0.5, 0.42, 0.32);
uniform float detail = 0.85;
uniform float bump = 0.9;
uniform float rough = 0.93;

varying vec3 tp;
varying vec3 wn;

void vertex() {
	tp = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz * tex_scale + INSTANCE_CUSTOM.xyz * 9.0;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	if (!FIRST_PASS) {                        // HI1: in the first of the two paintings the plain direction of the shape is enough
	vec3 n = normalize(wn);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 c = texture(col_tex, tp.zy).rgb * w.x + texture(col_tex, tp.xz).rgb * w.y + texture(col_tex, tp.xy).rgb * w.z;
	// only the picture's light and dark is used (a little of its own colour is kept): dividing each colour
	// channel by its own average turned the bright patches blue
	const vec3 LUM = vec3(0.2126, 0.7152, 0.0722);
	float l = dot(c, LUM) / max(0.001, dot(tex_mean, LUM));
	vec3 hue = c / max(0.001, dot(c, LUM)) / (tex_mean / max(0.001, dot(tex_mean, LUM)));
	ALBEDO = rained_on(COLOR.rgb * mix(vec3(1.0), l * mix(vec3(1.0), hue, 0.25), detail), n.y);
	vec3 tx = texture(nrm_tex, tp.zy).xyz * 2.0 - 1.0;
	vec3 ty = texture(nrm_tex, tp.xz).xyz * 2.0 - 1.0;
	vec3 tz = texture(nrm_tex, tp.xy).xyz * 2.0 - 1.0;
	tx = vec3(tx.xy * bump + n.zy, n.x);
	ty = vec3(ty.xy * bump + n.xz, n.y);
	tz = vec3(tz.xy * bump + n.xy, n.z);
	vec3 nn = normalize(tx.zyx * w.x + ty.xzy * w.y + tz.xyz * w.z);
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ROUGHNESS = rough;
	SPECULAR = 0.25;
	}
}
