# Borgo handoff — 8 Dec 2026, night

Read this at the start of the next Rio chat, together with `claude/handoff-2026-12-08-evening.md` (still current for lighting, sky, water and the Luca target) and `claude/later-ideas.md`. This note adds the building kit.

## Where things stand
- **Live browser build:** https://adamglenwines-beep.github.io/Rio/godot-web/ — label "Borgo · Godot test v1.10 · Building kit: first window bay".
- **Repo:** `main` and `godot-v1` both at commit `8671a26`. On his PC Adam downloads the `godot-v1` branch zip (the GitHub default branch is still the old `ccr-a64c58df-ktverl`).
- **Adam has not yet given a verdict on v1.6–v1.10.**
- An overnight Claude Code run for the full kit is set up in `claude/prompt-kit-overnight.md` (decided 8 Dec, 22:11). Painting walls/roofs and the water work are **not** in it; they wait for another night.

## How buildings will work (discussed 8 Dec)
Buildings are not whole models. The game works out each building's shape (footprint, floors, roof) from the plot the player's roads and zones leave, fills the walls with kit pieces made in Blender, and dresses them with props by rule. Manor Lords' flexible burgage plots are the same idea.

## Kit rules (decided 8 Dec, recorded in Rio `DESIGN.md` under "Building kit")
- **Bays:** 2.4 m and 1.8 m. Adam asked for both widths combined with stretching (not either alone). With both widths, the stretch never needs to exceed about 7% on walls from about 4 m up.
- **Floor heights:** ground 3.3 m, upper 2.95 m (unchanged from `house.gd`).
- **Corners:** made corner pieces at a fixed set of angles, plots rounded to the nearest one. Adam's reason: houses must look liveable, no silly shapes. The leftover wedges take their cue from what they touch (piazza paving by a piazza, wider lane or steps by a lane, quay stone on the harbour, tiny yard or pots between houses, terrace wall against the hill); wealth can change the dressing. These rules belong to the town generator; the kit only supplies filler pieces.
- **Depths** (Adam asked Claude to decide from the photos; judged from the Riomaggiore shutter, Via Colombo and red-house photos in Rio-reference): shutters almost flush with the wall, frame and glass 0.25 m back, ground-floor doors and arches 0.4–0.5 m.
- **Pivot:** bottom-centre of the wall's outer face; piece faces +Z in Godot (−Y in Blender).
- **Material slots:** Plaster, Trim, Sill, Frame, Glass, Interior, Shutter, Iron (filled per house in `main.gd` `_kit_mats()`).

## What v1.10 added
- `tools/kit/make_bay.py`: builds the 2.4 m window bay with Blender's Python package (`pip install --break-system-packages bpy`, Blender 5.3; blender.org itself is blocked from the cloud workspace). Writes `godot/kit/bay_2400_ground.glb` and `bay_2400_upper.glb`, each with nodes `Bay`, `ShuttersOpen`, `ShuttersClosed`. `--render DIR` renders Cycles previews (about 40 s per image on CPU).
- Three comparison houses left of the yellow house (views 28–31): drawn in code, kit, kit stretched 7% (7.7 m wide). The stretch is not noticeable; kit front and code-built side walls join without a seam; works in both renderers.
- `House.build()` accepts `"kit_sides": ["front"]` (side keeps plinth, string course, cornice, quoins from code).
- Claude's honest read: kit shutters clearly beat the code ones up close, little difference from overview height; kit windows a little small and plain (no window boxes); surround is a clean band.

## Setup notes for the cloud workspace (corrected)
- `apt-get update` must run before `apt-get install -y mesa-vulkan-drivers xvfb`.
- Godot 4.7.2 and export templates download fine from the GitHub release.
- Material Maker's GitHub repo needs adding to the session before it can be downloaded; not tried. Blender can bake textures instead.

## How Adam works (unchanged)
- A question is a question: answer it and check before acting. Clear direction means go. Drafting a prompt, document or plan counts as acting.
- Honest appraisal of what is realistic, every time.
- Tick-box questions for decisions.
- Check facts before stating them; inline links for sources.
- Suggest a new chat when one gets long, with a handoff note first.
