// D2 (plots, checks and cliffs run): the light on a terrace wall and on its steps: the sun, what the sunny ground throws back on to a
// face, and a little from all round while the sun is low. Numbers: data/cliff_look.json wall.
uniform vec3 dusk = vec3(0.07, 0.065, 0.055);           // light from all round while the sun stands low, as a share of the sun's: a wall in evening shade stays warm and paler than the soil
uniform float bounce = 0.3;          // light the sunny ground throws back on to the face, as a share of what the ground gets
uniform float dusk_face = 0.7;       // the face gets only this share of it: the top row and the edges stay the palest
uniform float in_shade = 0.4;        // share of the ground's light that still reaches a face in a cast shadow, from the sunny ground round about
varying vec3 v_up;                   // straight up, in the camera's space
varying float v_side;                // 1 where a face stands upright, 0 where it lies flat

void light() {
	float straight = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	vec3 back = vec3(0.0);
	if (LIGHT_IS_DIRECTIONAL) {
		float up = max(0.0, dot(normalize(v_up), LIGHT));
		back = bounce * up * v_side * mix(in_shade, 1.0, ATTENUATION) * LIGHT_COLOR;
		back += dusk * mix(1.0, dusk_face, v_side) * (1.0 - smoothstep(0.1, 0.6, up)) * dot(LIGHT_COLOR, vec3(0.2126, 0.7152, 0.0722));
	}
	DIFFUSE_LIGHT += (straight * LIGHT_COLOR + back) / PI;
}
