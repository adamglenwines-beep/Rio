# V12 notes
- 14:45 QA script godot/tests/qa/sea_repairs.gd; v12/pic.sh NAME args (runs on GitHub's machine). out/base = before.
- dark blobs = rock by relief>0.25..0.8 m and steep>.55 (floor_map.py -> floor_map.png)
- plan: shader kept in one file, blocks #ifndef OLD_SEA; old look = same code with OLD_SEA defined (Shader made at run time), so that neither pays for the other
