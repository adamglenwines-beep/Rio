"""Both boats and the approved gozzo side by side from 40 m and from the height Adam plays at (about 150 m), as the game's camera sees them (45 degrees high):  run.sh group.py raw|baked"""
import math
import sys
import cv2
import numpy as np
import view
from view import WORK, start, raw, baked, gozzo, sea, shot
how = sys.argv[1]; start(1200, 675, 12); f = raw if how == 'raw' else baked; a = f('tartana', -5.5); b = f('leudo', 5.); g = gozzo(12.5); sea([])
b.rotation_euler[2] = .35; a.rotation_euler[2] = -.25; out = []
for d, t in ((40, 3), (150, 3)): e = math.radians(35); p = WORK+'v/group_%d.png' % d; shot(p, (t+d*math.cos(e)*.6, -d*math.cos(e)*.8, d*math.sin(e)), (t, 0, 1), 43); out.append(cv2.imread(p))
c = out[1][337-110:337+110, 600-196:600+196]; out.append(cv2.resize(c, (1200, 675), interpolation=cv2.INTER_NEAREST)); cv2.imwrite(WORK+'group.jpg', np.vstack(out), [1, 88])
