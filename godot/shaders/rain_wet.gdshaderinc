// RAIN2: a surface goes darker and richer in the wet. Numbers: data/rain.json "wet"; set by scripts/rain.gd. Dry: the colour as it was.
global uniform float rain_wet;         // 0 dry to 1 wet
global uniform vec2 rain_wet_look;     // how much darker, how much richer

// up: the world direction's height, 1 looks up, 0 a wall, below 0 it looks down and stays dry
vec3 rained_on(vec3 c, float up) {
	float k = rain_wet * (up < 0.0 ? 0.7 * smoothstep(-0.4, -0.1, up) : mix(0.7, 1.0, up));
	return k > 0.0 ? max(mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, 1.0 + rain_wet_look.y * k), vec3(0.0)) * (1.0 - rain_wet_look.x * k) : c;
}
