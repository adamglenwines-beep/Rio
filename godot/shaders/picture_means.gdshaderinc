// V1 (24 Dec 2026): the average colour (in linear light) of the pictures that a shader divides by, so that a picture only adds light and dark and the
// surface keeps the brightness it had. Until V1 the shaders read these from each picture's smallest copy (textureLod(tex, uv, 20.0)). Packed for the
// graphics card that one-dot copy is up to 14% off (its blue most), so the numbers read until then are written down here and nothing changes colour.
// tests/pictures_test.gd compares them with the pictures. A new picture for one of these needs its new number here.
#ifndef PICTURE_MEANS
#define PICTURE_MEANS
const vec3 MEAN_SCRUB = vec3(0.2789, 0.2159, 0.0976);          // textures/Ground063_c.jpg (data/ground.json scrub)
const vec3 MEAN_DRY = vec3(0.3005, 0.2542, 0.1170);            // textures/Ground081_c.jpg (dry)
const vec3 MEAN_SOIL = vec3(0.1746, 0.1022, 0.0595);           // textures/Ground053_c.jpg (soil)
const vec4 MEAN_ROCK_PEBBLE = vec4(0.2086, 0.0865, 0.0319, 0.471);   // textures/rock_pebble.png (rock, and the grey of pebbles in the alpha)
const vec3 MEAN_ROCK_FACE = vec3(0.2232, 0.1441, 0.0844);      // textures/rock_face_03_c.jpg
const vec3 MEAN_STONE_A = vec3(0.3613, 0.2918, 0.2051);        // textures/stone_wall_c.jpg    (W2's three stones, data/look.json w2 stones)
const vec3 MEAN_STONE_B = vec3(0.3564, 0.2874, 0.2016);        // textures/wall_stone_c.jpg
const vec3 MEAN_STONE_C = vec3(0.1746, 0.1356, 0.1119);        // textures/stone_wall_04_c.jpg
const vec3 MEAN_ROCK_BLOCK = vec3(0.5089, 0.4452, 0.3763);     // textures/cliff_smooth_c.webp (the broken blocks by the cliffs, cliff_stone.gdshader)
#endif
