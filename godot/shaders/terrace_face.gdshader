shader_type spatial;
// KA7: the flat face of the island's old terraces. As plaster_tex, but gone where the hill is cut away for a house, a yard or a piazza, like the ground
// round it (field.gdshader): it stayed standing in the doorways of houses built into a terrace.
#include "res://shaders/isles.gdshaderinc"
uniform sampler2D cut_tex : filter_linear, repeat_disable, hint_default_black;
uniform vec4 cut_rect = vec4(-140.0, -140.0, 0.0035714286, 0.0035714286);
#define BY_THE_CUT
#include "res://shaders/plaster_tex.gdshaderinc"
