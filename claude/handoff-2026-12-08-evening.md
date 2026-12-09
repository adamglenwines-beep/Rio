# Borgo handoff — 8 Dec 2026, evening

Read this at the start of the next Rio chat. It replaces `claude/handoff-2026-12-08.md` and `claude/update-2026-12-08-v1.6.md` wherever they differ. Also read `claude/later-ideas.md`.

## Where things stand
- **Live browser build:** https://adamglenwines-beep.github.io/Rio/godot-web/ — label "Borgo · Godot test v1.9 · Afternoon light, sky and haze".
- **Repo:** `main` and dev branch `godot-v1` both at commit `5f53b87`. Project in `godot/` (Godot 4.7.2), browser export in `godot-web/`.
- **Adam's PC:** he has Godot desktop and runs the scene by downloading https://github.com/adamglenwines-beep/Rio/archive/refs/heads/godot-v1.zip, importing `godot/project.godot`, F5. The repo's default branch on GitHub is still the old `ccr-a64c58df-ktverl` (no `godot/` folder), so always point him at `godot-v1` or `main`.
- **Adam has not yet given a verdict on v1.6–v1.9.** Ask before building on them.

## What was added on 8 Dec (evening)
| Version | What |
|---|---|
| v1.6 | PC-only lighting (`_apply_lighting()`): SDFGI, tuned SSAO, SSIL, SSR on water, ACES. New `ground.gdshader`; pale slabs became sett forecourts (`_apron()`). "Lighting: new / old" button. |
| v1.7 | Parallax on cobbles and Bricks078 rubble stone (`ground.gdshader`, `plaster_tex.gdshader`), height maps `cobble_h.jpg`, `Bricks078_h.jpg`. "Parallax: off / simple / deep". Views 24–26 are close-ups. |
| v1.8 | Day and night: `_apply_time()` drives sun path, sky, fog, moon, lamp glow, lit windows, a real light per lamp (`Props.lamp_points`). Bottom bar: Play day, slider, presets. |
| v1.9 | Opens at 15:25 (`START_TIME`), low warm sun from the west. `sky.gdshader`: sun glow, clouds, stars, distant hills. PC-only aerial perspective and thin volumetric fog. Colour grade toggle; "Tone: ACES / AgX / Filmic". |

The browser build keeps the basic lighting (Compatibility renderer) but gets the ground, simple parallax, day/night, sky and grade.

## How Claude builds and checks (corrected)
- Install Godot 4.7.2 Linux from the `godotengine/godot` release `4.7.2-stable`; web templates `web_nothreads_*` into `~/.local/share/godot/export_templates/4.7.2.stable/`.
- **Forward+ does run in the cloud:** `apt-get update && apt-get install -y mesa-vulkan-drivers`, then
  `VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 -- --shots=/tmp/shots --views=piazza,pier-from-sea`
  About one to two minutes per view; run long batches in the background and poll.
- Screenshot flags: `--views=a,b`, `--time=18.2`, `--parallax=0|1|2`, `--tone=0|1|2`, `--nograde`, `--basic`, `--ui`.
- Browser-renderer check: same command with `--rendering-driver opengl3 --rendering-method gl_compatibility`.
- Publish: `godot --headless --path godot --export-release Web`, commit on `godot-v1`, push, push `godot-v1:main`, wait for "pages build and deployment".
- Frame rate cannot be measured in the cloud. Adam's PC is the only test.

## The target and the plan
Adam's reference frame is from Pixar's Luca (Portorosso harbour). Honest ceiling: code-built Godot might reach about half of that feel. Gaps in order of impact:
1. Build a place, not a display (hillside, density, backdrop). Not started.
2. Design the light. Largely done in v1.9; golden hour and night still weak.
3. Break the straight lines (lean, wobble, sagging roofs, soft corners). Not started; about half achievable in code.
4. Paint the walls and roofs (gradients, stains, muted palette, darker varied roofs). Not started; most confident.
5. Water and air. Air done in v1.9. Water not started: darker teal, cleaner reflections, foam at quay and boats, gentle movement. Borrow from the Sea of Thieves talk (peak glow, foam where objects meet water, soft blurred clouds, shader ropes).

Adam asked whether 3, 4 and 5 can be done and was told yes, suggested order 4, 5, 3, one per round with before/after. **He has not yet said go.**

## Known weak spots
- Golden hour (17:00) is flat and bluish; night sky has stars but no visible moon; every window lights identically.
- Hills are painted in the sky, not real land; haze slightly washes the harbour view.
- Water flecks are blotchy; walls flat, roofs one orange, plants lumpy.
- Parallax leaves silhouettes straight.

## Things Adam has said he wants later
- **Open sea and storms: definitely wanted later** (GodotOceanWaves is the lead; it needs compute shaders, so PC only).
- Pleased that the Sea of Thieves techniques fit the water work.
- Rule-based scattering, distance bands, tree impostors, screen-space displacement: see `claude/later-ideas.md`.

## How Adam works (unchanged)
- A question is a question: answer it and check before acting. Clear direction means go. Drafting a prompt, document or plan counts as acting.
- Honest appraisal of what is realistic, every time.
- Tick-box questions for decisions.
- Check facts before stating them; inline links for sources.
- Suggest a new chat when one gets long, with a handoff note first.
