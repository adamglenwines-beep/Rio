"""Borgo building kit: window bays only (kept for the old command line).

The kit is now built by make_kit.py; shared numbers are in kit_common.py and shapes in parts.py.
Run:  python3 tools/kit/make_bay.py      (same as: make_kit.py --only window)
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_kit

if __name__ == "__main__":
    sys.argv += ["--only", "window"]
    make_kit.main()
