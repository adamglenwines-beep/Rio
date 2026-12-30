# MIRROR1 notes
Design (30 Dec, first hour): NOT in water.gdshader. The sea stays opaque and only gets `stencil_mode write, 64`. A second thin sheet (scripts/sea_mirror.gd, shaders/sea_mirror.gdshader, data/sea_mirror.json) of 64 m squares near land, see-through pass, first of all see-through things, reads picture + depth, marches 20 steps + 5 closer, blends premul over the sea. Hidden when camera looks down > 36 degrees -> no copy, no cost. So nets, smoke, glass, foam order untouched; hulls' insides are not marked.
Quality row "mirror" (off at low). main_land._mirror_begin after set_shore.
Own QA: godot/tests/qa/mirror.gd
