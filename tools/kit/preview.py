"""Borgo building kit: preview renders. Builds test walls out of the pieces in Blender and
renders them with Cycles, so each piece can be looked at before it goes into the game.

Used through make_kit.py:  python3 tools/kit/make_kit.py --only none --render /tmp/out --sheet bays
"""
import os

from kit_common import *  # noqa: F401,F403
import make_kit

_reg = None


def _entry(pid):
    global _reg
    if _reg is None:
        _reg = {e["id"]: e for e in make_kit.registry()}
    return _reg[pid]


def place(pid, x, z, show=None, rot_z=0.0, y=0.0, sx=1.0):
    """Build a piece at (x, y, z); keep only the nodes named in show (None = all)."""
    objs, out = make_kit.build_piece(_entry(pid))
    kept = []
    for o in objs:
        if show is not None and o.name.split('.')[0] not in show:
            bpy.data.objects.remove(o)
            continue
        o.location = (x, y, z)
        o.rotation_euler = (0, 0, rot_z)
        o.scale = (sx, 1, 1)
        kept.append(o)
    return out


def bay(pid, x, z, wealth="middle", shut="OO", box=False, plinth=True, sx=1.0):
    """A bay with its surround for a wealth level, shutters (O open, C closed, - none per
    leaf) and optional window box."""
    e = _entry(pid)
    objs, meta = e["fn"](*e["args"])
    for o in objs:
        bpy.data.objects.remove(o)
    show = list(meta["base"])
    show += meta.get("wealth", {}).get(wealth, [])
    if plinth and "plinth" in meta.get("options", {}):
        show.append("Plinth")
    place(pid, x, z, show, sx=sx)
    att = meta.get("attach", {})
    if "shutter" in att and shut != "--":
        suffix = "_Poor" if wealth == "poor" else ""
        names = []
        for side, st in zip("LR", shut):
            if st != "-":
                names.append(f"Shut{side}_{'Open' if st == 'O' else 'Closed'}{suffix}")
        a = att["shutter"]
        place(a["piece"], x + a["at"][0] * sx, z + a["at"][1], names, sx=sx)
    if box and "window_box" in att:
        a = att["window_box"]
        place(a["piece"], x + a["at"][0], z + a["at"][1], [a["node"]])
    return e["width"] * sx


def wall(rows, cornice="Cornice", string=True, x0=0.0):
    """rows: bottom to top, each a list of (piece id, {options})."""
    z = 0.0
    width = 0.0
    for r, row in enumerate(rows):
        x = x0
        level_h = 0.0
        for pid, opts in row:
            e = _entry(pid)
            w = e["width"] * opts.get("sx", 1.0)
            bay(pid, x + w / 2, z, **opts)
            trim = f"trim_{int(round(e['width'] * 1000))}"
            if string and r == 0 and len(rows) > 1:
                place(trim, x + w / 2, HEIGHTS["ground"], ["String"], sx=opts.get("sx", 1.0))
            if r == len(rows) - 1 and cornice:
                place(trim, x + w / 2, z + HEIGHTS[e["level"]], [cornice], sx=opts.get("sx", 1.0))
            x += w
            level_h = HEIGHTS[e["level"]]
        width = max(width, x - x0)
        z += level_h
    return width, z


def _shoot(out_dir, name, width, height, res=(1600, 1000), views=("front", "angle"), x0=0.0, lens=50, samples=40):
    cam = render_setup(res=res, samples=samples)
    cx = x0 + width / 2
    aspect = res[0] / res[1]
    # distance so the wall fills the frame (sensor 36 mm wide)
    dist = max(width / (36.0 / lens) * 1.08, height * aspect / (36.0 / lens) * 1.08)
    os.makedirs(out_dir, exist_ok=True)
    if "front" in views:
        render_shot(cam, (cx + width * 0.06, -dist, height * 0.5), (cx, 0, height * 0.5),
                    os.path.join(out_dir, name + "-front.jpg"), lens)
    if "angle" in views:
        render_shot(cam, (cx - dist * 0.62, -dist * 0.72, height * 0.42), (cx - width * 0.05, 0, height * 0.48),
                    os.path.join(out_dir, name + "-angle.jpg"), lens)


def sheet_bays(out_dir):
    clear_scene()
    O = dict
    rows = [
        [("window_2400_ground", O()), ("door_2400_ground", O()), ("archdoor_2400_ground", O()),
         ("shop_2400_ground", O()), ("boat_2400_ground", O()), ("window_1800_ground", O(shut="OC")),
         ("door_1800_ground", O()), ("archdoor_1800_ground", O()), ("plain_2400_ground", O())],
        [("window_2400_upper", O(box=True)), ("balcony_2400_upper", O()), ("window_2400_upper", O(shut="CC")),
         ("plain_2400_upper", O()), ("window_2400_upper", O(shut="CO")), ("window_1800_upper", O(box=True)),
         ("balcony_1800_upper", O(shut="OC")), ("window_1800_upper", O(shut="CC")), ("plain_2400_upper", O())],
        [("windowsmall_2400_upper", O()), ("windowsmall_2400_upper", O(shut="CC")), ("window_2400_upper", O()),
         ("balcony_2400_upper", O(shut="CC")), ("windowsmall_2400_upper", O(shut="OC")),
         ("windowsmall_1800_upper", O()), ("plain_1800_upper", O()), ("windowsmall_1800_upper", O(shut="CC")),
         ("window_2400_upper", O(box=True, shut="OC"))],
    ]
    w, h = wall(rows)
    _shoot(out_dir, "bays", w, h, res=(1800, 900))


def sheet_close(out_dir):
    """Close-ups: a window with box, a balcony, the doors."""
    clear_scene()
    O = dict
    rows = [
        [("door_2400_ground", O()), ("archdoor_2400_ground", O()), ("shop_2400_ground", O()), ("boat_2400_ground", O())],
        [("window_2400_upper", O(box=True)), ("balcony_2400_upper", O()), ("window_2400_upper", O(shut="CC")),
         ("windowsmall_2400_upper", O(shut="OC"))],
    ]
    w, h = wall(rows)
    cam = render_setup(res=(1600, 1000), samples=48)
    os.makedirs(out_dir, exist_ok=True)
    render_shot(cam, (1.0, -7.5, 1.7), (4.4, 0, 1.6), os.path.join(out_dir, "close-ground-left.jpg"), 40)
    render_shot(cam, (9.2, -7.0, 1.7), (6.6, 0, 1.5), os.path.join(out_dir, "close-ground-right.jpg"), 40)
    render_shot(cam, (1.2, -6.5, 4.3), (3.4, 0, 4.6), os.path.join(out_dir, "close-upper-left.jpg"), 45)
    render_shot(cam, (8.6, -6.0, 4.6), (7.0, 0, 4.7), os.path.join(out_dir, "close-upper-right.jpg"), 45)


def sheet_wealth(out_dir):
    """The same small house front three times: poor, middle, rich."""
    clear_scene()
    O = dict
    x = 0.0
    for wealth, corn in (("poor", "CornicePoor"), ("middle", "Cornice"), ("rich", "CorniceRich")):
        rows = [
            [("window_2400_ground", O(wealth=wealth, shut="OC" if wealth == "poor" else "OO")),
             ("door_1800_ground", O(wealth=wealth)), ("window_2400_ground", O(wealth=wealth, shut="CC"))],
            [("window_2400_upper", O(wealth=wealth, box=wealth != "poor")),
             ("balcony_1800_upper" if wealth != "poor" else "window_1800_upper", O(wealth=wealth)),
             ("window_2400_upper", O(wealth=wealth, shut="CO"))],
            [("windowsmall_2400_upper", O(wealth=wealth)), ("windowsmall_1800_upper", O(wealth=wealth, shut="CC")),
             ("windowsmall_2400_upper", O(wealth=wealth, shut="OO"))],
        ]
        w, h = wall(rows, cornice=corn, string=wealth != "poor", x0=x)
        x += w + 0.8
    _shoot(out_dir, "wealth", x - 0.8, h, res=(1800, 900))
    cam = bpy.context.scene.camera
    render_shot(cam, (2.0, -5.5, 4.6), (3.3, 0, 4.9), os.path.join(out_dir, "wealth-poor-close.jpg"), 45)
    render_shot(cam, (16.2, -5.5, 4.6), (17.5, 0, 4.9), os.path.join(out_dir, "wealth-rich-close.jpg"), 45)


SHEETS = {"bays": sheet_bays, "close": sheet_close, "wealth": sheet_wealth}


def render_all(out_dir, only=""):
    try:
        import corners
        SHEETS.update(corners.SHEETS)
    except (ImportError, AttributeError):
        pass
    try:
        import fixings
        SHEETS.update(fixings.SHEETS)
    except (ImportError, AttributeError):
        pass
    for name, fn in SHEETS.items():
        if only and name not in only.split(","):
            continue
        fn(out_dir)
        print("rendered sheet", name)
