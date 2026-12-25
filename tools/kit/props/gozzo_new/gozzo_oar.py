"""T4: one of the gozzo's oars (gozzo.py oar(): same shape, same wood) laid down between two places. Both oars share one piece of the sheet."""
import numpy as np
from timber import Pt, tube
unit = lambda v: v/np.linalg.norm(v)
W = (([0, .11, .125, 1.0], [.017, .019, .030, .034], [.017, .019, .030, .034]), ([-.96, -.74, -.42, -.05, 0], [.030, .052, .074, .076, .062], [.030, .018, .012, .010, .009]))


def laid(name, handle, tip, key):
    d = tip-handle; ln = np.linalg.norm(d); d = d/ln; x = W[0][0]+[ln+v for v in W[1][0]]; w = W[0][1]+W[1][1]; t = W[0][2]+W[1][2]; q = Pt(name, 'oar', .85)
    tube(q, [handle+d*a for a in x], np.c_[w, t], key, 6, (0, 0, 1.), (1, 1)); return q
