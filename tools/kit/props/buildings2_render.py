"""Preview renders of buildings pack 2, made from the exported .glb files. The same tool as
buildings_render.py, pointed at godot/data/kit_buildings2.json.

  python3 tools/kit/props/buildings2_render.py OUT_DIR [--quick] [--only osteria] [--views hero,back,top,low,side,front,close] [--tight]
  python3 tools/kit/props/buildings2_render.py OUT_DIR --lineup
The grey box beside each piece is 1.8 m tall (a person).
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buildings_render as R  # noqa: E402
import common as C  # noqa: E402

R.MAN = json.load(open(os.path.join(C.GODOT, "data", "kit_buildings2.json")))["groups"]["buildings2"]
R.NAMES = list(R.MAN.keys())
R.LINEUPS = {"lineup2": ["osteria", "trade_post", "cellar_door", "display_shellfish"]}
R.VIEWS["front"] = (0.0, -1.0, 0.16)
R.VIEWS["close"] = (0.45, -1.0, 0.75)

if "--tight" in sys.argv:          # small props: frame the piece, not the person box beside it
    _shot = R.shot
    R.shot = lambda cam, objs, direction, path, lens=50, margin=0.03: _shot(cam, objs[:-1], direction, path, lens, 0.12)

if __name__ == "__main__":
    R.main()
