#!/usr/bin/env python3
"""NEIGH1: the window glass and the potted plants of the neighbour town look as in the player's own towns, but lie welded together in one mesh. So what the
game's own shaders are told piece by piece ("instance uniform") stands here with each point. This writes the two shaders anew from the game's own ones: run it
again when shaders/window_rooms.gdshader or kit/props/plants/plants.gdshader has changed.   python3 tools/neighbour/shaders.py"""
import os, re
G = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot")


def swap(s, old, new):
    assert old in s, "the game's shader has changed: '%s' is not there any more" % old[:60]
    return s.replace(old, new, 1)


s = open(G + "/shaders/window_rooms.gdshader", encoding="utf-8").read()
s = re.sub(r"instance uniform vec4 evening = [^;]*;", "varying flat vec4 evening;", s)
s = re.sub(r"instance uniform vec4 inside = [^;]*;", "varying flat vec4 inside;", s)
s = swap(s, "shader_type spatial;\n", "shader_type spatial;\n// Made by tools/neighbour/shaders.py from shaders/window_rooms.gdshader: do not change it here. UV = the place on the pane, CUSTOM0 and CUSTOM1 = its hours and its room.\n")
s = swap(s, """	vec3 bx = MODEL_MATRIX[0].xyz;
	float sx = length(bx);
	at = vec2(VERTEX.x * sx, VERTEX.y);
""", """	evening = CUSTOM0;
	inside = CUSTOM1;
	at = UV;
	vec3 out_ = normalize((MODEL_MATRIX * vec4(TANGENT, 0.0)).xyz);
	vec3 bx = normalize(cross(vec3(0.0, 1.0, 0.0), out_));
""")
s = swap(s, "look = vec3(dot(v, bx / sx), dot(v, normalize(MODEL_MATRIX[1].xyz)), -dot(v, normalize(MODEL_MATRIX[2].xyz)));", "look = vec3(dot(v, bx), v.y, -dot(v, out_));")
open(G + "/shaders/neighbour_glass.gdshader", "w", encoding="utf-8", newline="\n").write(s)

p = open(G + "/kit/props/plants/plants.gdshader", encoding="utf-8").read()
p = re.sub(r"instance uniform [^\n]*\n", "", p)
p = swap(p, "shader_type spatial;\n", "shader_type spatial;\n// Made by tools/neighbour/shaders.py from kit/props/plants/plants.gdshader: do not change it here. CUSTOM0 = the colour of the house this pot or flower belongs to.\n")
p = re.sub(r"	paint = part[^\n]*\n", "	paint = CUSTOM0.rgb;\n", p)
open(G + "/shaders/neighbour_plants.gdshader", "w", encoding="utf-8", newline="\n").write(p)
print("two shaders written")
