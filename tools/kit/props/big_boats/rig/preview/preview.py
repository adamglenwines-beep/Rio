#!/usr/bin/env python3
"""T1: draws a rig from its real shader without a graphics card and without Godot's renderer, in a second or two: shaders/big_rig.gdshader is
turned into C++ (glm: apt-get install libglm-dev) and run over the mesh that dump.gd wrote. For shapes, movement and films; light is only roughly the game's.
   preview.py OUT.jpg boat:open,side,full,flutter,yard,sheet,jib,clock,yaw,pitch,dist[,height looked at[,level]] ...    (a sheet of all of them)
   DUMP=dir (dump.gd's --out)   SIZE=900x700   COLS=3   AT=x,z: what is looked at, off the mid-ship line and towards the bow  MOTION=1: every shot is a frame, OUT is an .mp4 at 24 a second"""
import os, re, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); GAME = os.path.join(HERE, '../../../../../../godot'); DUMP = os.environ.get('DUMP', '/tmp/bigrig')


def build():
    src = open(os.path.join(GAME, 'shaders/big_rig.gdshader')).read().split('void light()')[0]; exe = os.path.join(DUMP, 'preview'); main = open(os.path.join(HERE, 'main.cpp')).read()
    sets = []
    s = re.sub(r'//[^\n]*', '', src); s = re.sub(r'shader_type[^;]*;|render_mode[^;]*;', '', s)
    s = re.sub(r'uniform sampler2D (\w+)[^;]*;', r'static Tex \1;', s)

    def uni(m):
        t, n = m.group(1), m.group(2); d = m.group(4) or ''
        sets.append((n, t)); return f'static {t} {n}{d};'
    s = re.sub(r'(?:instance )?uniform (\w+) (\w+)\s*(:[^=;]*)?(=[^;]*)?;', uni, s)
    s = re.sub(r'varying (?:flat )?(\w+) (\w+);', r'static thread_local \1 \2;', s)
    s = s.replace('clock', 'clock_'); s = re.sub(r'\bout (vec\d) ', r'\1 &', s); s = s.replace('void vertex()', 'static void vertex()').replace('void fragment()', 'static void fragment()')
    s = re.sub(r'\b(vec3 h, along, down, side);', r'\1;', s)
    s = re.sub(r'\.(xyz|xy|yz|rgb|rg)\b', r'.\1()', s)
    code = main.replace('//SHADER', s).replace('//SETS', '\n'.join(f'if (n == "{n}") {{ memcpy(&{n.replace('clock', 'clock_')}, v, sizeof({t})); return; }}' for n, t in sets))
    cpp = os.path.join(DUMP, 'preview.cpp')
    if not os.path.exists(exe) or not os.path.exists(cpp) or open(cpp).read() != code:
        open(cpp, 'w').write(code)
        r = subprocess.run(['g++', '-O2', '-std=c++17', '-fms-extensions', '-fsingle-precision-constant', '-w', '-o', exe, cpp], capture_output=True, text=True)
        if r.returncode: print(r.stderr[:3000]); sys.exit(1)
    return exe


def raw(name, size):
    p = os.path.join(DUMP, os.path.basename(name) + '.raw')
    im = np.asarray(Image.open(os.path.join(GAME, 'kit/props/bigboats', name)).convert('RGBA').resize((size, size), Image.LANCZOS)); im.tofile(p); return p


out, shots = sys.argv[1], sys.argv[2:]; W, H = map(int, os.environ.get('SIZE', '900x700').split('x')); exe = build()
for n, sz in [('sail_c.webp', 1024), ('sail_n.webp', 1024)] + [(f'{b}_{k}.webp', 1024) for b in ('tartana', 'leudo') for k in 'cm']:
    if os.path.exists(os.path.join(GAME, 'kit/props/bigboats', n)): raw(n, sz)
ims = []
for i, s in enumerate(shots):
    b, q = s.split(':'); f = os.path.join(DUMP, f'shot{i % 4}.ppm')
    subprocess.run([exe, DUMP, b, str(W), str(H), f] + q.split(','), check=True); ims.append(Image.open(f).copy()); ImageDraw.Draw(ims[-1]).text((6, 6), s, fill=(255, 255, 120))
if os.environ.get('MOTION'):
    p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', '24', '-i', '-', '-pix_fmt', 'yuv420p', '-crf', '20', out], stdin=subprocess.PIPE)
    for m in ims: p.stdin.write(m.tobytes())
    p.stdin.close(); p.wait()
else:
    c = min(int(os.environ.get('COLS', 3)), len(ims)); S = Image.new('RGB', (W * c, H * ((len(ims) + c - 1) // c)))
    for i, m in enumerate(ims): S.paste(m, ((i % c) * W, (i // c) * H))
    S.save(out, quality=90)
