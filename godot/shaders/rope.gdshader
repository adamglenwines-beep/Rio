shader_type spatial;
// H1: a mooring rope. It hangs on the boat and goes up, down and over with it; its far end stays where it is tied, on the deck, a bollard or
// a buoy. CUSTOM0: that end in the boat's own frame, as the rope was made, and in w how far along the rope this corner is (1 = tied);
// CUSTOM1: where it is tied in the world. lift: how much higher the swell has the buoy now.

uniform vec3 colour : source_color = vec3(0.5, 0.42, 0.28);
instance uniform float lift = 0.0;

void vertex() {
	vec3 off = CUSTOM1.xyz + vec3(0.0, lift, 0.0) - (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * off * CUSTOM0.w;
}

void fragment() {
	ALBEDO = colour;
	ROUGHNESS = 1.0;
}
