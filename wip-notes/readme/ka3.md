Everything you walk on joins up, and the earth beside steps lies like earth (plan, KA3 with KA8, N8 and N29; Adam's marked-up pictures of 26 and 27 December 2026). Judged beside his pictures in his own town; the picture here shows a test town: `docs/progress/adam-feedback-2026-12-27/ka3-joins.jpg`.
- **One record of every meeting place** (`meets.gd`, `data/meets.json`): lanes, piazzas, quays, piers, ramps and steps used to lay their own edge stones, each with its own list of where to leave them out. Now one place finds where two of them meet, before a stone is laid.
  At the same height nothing stands across and the slabs run out among the cobbles. A small difference becomes a slope. A drop gets one wall with a block at each end, or one flight with a wall on each side.
- **Lanes' heights** (`lane_heights.gd`): a lane comes to the height of what it meets, without the small steps that nobody asked for. A house that stands keeps its floor.
- **Pier and quay:** the pale slabs at a pier's landing are gone; the quay's own stone runs up to the boards.
- **Two flights that looked like one are one**, so the Logistics button can turn them into a ramp.
- **Beside the steps** (`steps_bank.gd`, `data/steps_bank.json`): the hill no longer lies over the ends of steps. It is cut back and a bank of the ground's own earth fills up to it, with an uneven edge, gravel and a few tufts. Every cut is closed with earth (`cut_face.gd`), so that nowhere one looks in under the ground.
- **The road tool** catches on the edges of piazzas and quays, and shows the opening and the steps before the click ("Joins the quay, 7 steps down").
- **KA8:** the odd bright square was a side lane's end that stood higher than the lane it met. It lies flush.
- **N8:** the walls of a back yard stop at the paving. **N29:** the narrow gap by the quay that was open to the sea at one end is paved, with a wall at its open end.
- **Counted in Adam's town** (`tests/qa/joins_count.gd`, stricter than the eye): faulty meeting places went from 60 to 44 before the last mends. New checks: `meets_test`, `tests/qa/joins_undo`, `road_edges`, `steps_bank`, `see_under` (looks from all sides for places where one sees in under the ground).
- **Dearer:** the redraw after a lane was changed takes about a tenth longer (his town 1.66 to 1.86 s, a late save 0.76 to 0.87 s; cloud machine, few runs). The longest frame is no longer than before.
- **Not perfect:** a road that comes down at a slant to a quay often ends in two flights turned a little against each other. The outer wall of the road round Spalmatoio's piazza had a hole of 1 to 2 m. The slope beside the steps has fewer tufts and flat stones than Adam's target. In the late save one house has a window
  where its wide door was, because the lane before it lies lower now. A road along the shore keeps its low wall.
- The scripted game's words are new.
