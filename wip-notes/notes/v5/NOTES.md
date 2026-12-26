# V5 cloud shadows: notes (26 Dec 2026)
Way chosen: (c) one full-screen sheet, blend_mul, reads the depth picture, finds each dot's place on the map, darkens by a cloud picture (two copies). No other shader touched.
Files: godot/scripts/cloud_shadows.gd, shaders/cloud_shadow.gdshader, textures/cloud_shadow.png (tools/clouds/make_cloud_shadow.py), data/look.json v5, data/stone_run.json clouds
(--noclouds), a few lines in main.gd (_environment, _apply_time, _stone_switched; sky's clouds now run with the wind), tests/cloud_shadows_test.gd, tests/qa/clouds.gd.
Runs: $S/v5/go.sh NAME args (late save, GitHub); sheets: sheet.py OUT COLS WIDTH pics.
- p1 (first picture, dark 0.25): works on land, roofs, boats and sea; edges too ragged -> smoother picture, wider edges; far patches fade sooner.
- p2: smoother, dark 0.29, 130/250/900 m, six moments. p3: 6:30, 7, 17, 17:36, 22 o'clock. t1: time without/with in turns.
