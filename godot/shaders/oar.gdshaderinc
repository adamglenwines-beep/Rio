// H1: the oars in the man's hands, in the boat's own metres. onward: how far he is from this moment of the stroke to the next. dip: how
// much higher (or lower) the water is under each blade than under the boat (x: the oar towards +x, y: the other). The oar turns on its pin
// at the rail: nothing inside the boat moves (GozzoNew.dip).
instance uniform float onward : instance_index(0) = 0.0;
instance uniform vec2 dip : instance_index(4) = vec2(0.0);
instance uniform vec2 held : instance_index(5) = vec2(0.0);    // N35: how far each blade is kept back or ahead of where the stroke has it (metres at its tip): it holds water
const float PIN = 1.08;
const float TIP = 3.72;

float dipped(vec3 at) {
	return (at.x > 0.0 ? dip.x : dip.y) * max(abs(at.x) - PIN, 0.0) / (TIP - PIN);
}

float kept(vec3 at) {
	return (at.x > 0.0 ? held.x : held.y) * max(abs(at.x) - PIN, 0.0) / (TIP - PIN);
}
