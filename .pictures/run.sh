#!/bin/bash
# the whole check of PHOTO1, one part ($1); results are said as notices, 15 lines at most at the end
L=/tmp/ph; mkdir -p $L; exec 3>&1; N=()
note() { local t; t=$(echo "$2" | cut -c1-420 | tail -25 | sed 's/%/%25/g' | awk '{printf "%s%%0A",$0}'); N+=("::notice title=$1::$t"); }
X=(xvfb-run -a -s "-screen 0 1600x900x24")
GL=(--rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 --audio-driver Dummy)
PC=(--rendering-driver vulkan --rendering-method forward_plus --resolution 1600x900 --audio-driver Dummy)
WIDE=(--rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1920x1061 --audio-driver Dummy)
P=(--play --plotdraw --askplots)
errs() { echo "script errors: $(grep -ac 'SCRIPT ERROR\|Parse Error' $1)"; grep -a -A2 'SCRIPT ERROR\|Parse Error' $1 | head -9; }
town() { T=2400 bash tools/run/fresh_start.sh $L/fresh.log --pdsave=late > $L/fresh.out 2>&1; note "scripted game" "$(grep -a 'Fresh start: PASS\|Fresh start: FAIL\|STUCK\|to compare two runs\|saved the town' $L/fresh.log)
$(errs $L/fresh.log)"; }
photo() { timeout ${3:-1200} "${X[@]}" godot --path godot "${R[@]}" -- "${P[@]}" --seachart --qasave=late --qa=res://tests/qa/photo.gd --parts=$1 $2 > $L/$1.log 2>&1; local c=$?; note "photo $1" "exit $c
$(grep -a '^PHOTO' $L/$1.log)
$(errs $L/$1.log)"; }
case $1 in
rules) LOGS=$L/rules J=4 bash tools/run/tests.sh > $L/rules.txt 2>&1; note "rule tests" "$(grep -av '^ok ' $L/rules.txt)";;
stories) LOG=$L/s.log T=1500 bash tools/run/stories.sh "" > $L/s.txt 2>&1; note stories "$(cat $L/s.txt)"
  timeout 1500 godot --headless --path godot -- "${P[@]}" --qa=res://tests/qa/new_game.gd > $L/n.log 2>&1; note "clean start" "$(grep -a 'New game:' $L/n.log | tail -3)
$(errs $L/n.log)";;
photo) town; R=("${GL[@]}"); for p in back back2 back3 back4 back5 shoot; do photo $p; done;;
late) town; LOG=$L/r.log bash tools/run/redraw_check.sh late > $L/r.txt 2>&1; note "picture check" "$(tail -8 $L/r.txt)"
  timeout 1500 godot --headless --path godot -- "${P[@]}" --playtimes=late > $L/p.log 2>&1; note "late save in real frames" "exit $?
$(errs $L/p.log)
$(tail -4 $L/p.log)";;
show) town; R=("${PC[@]}"); photo shoot "" 2400; mkdir -p shots; photo show "--samples=4 --out=$PWD/shots --hour=11 --hours=17.6 --book" 3000; note pictures "$(ls -la shots)";;
shore) town; mkdir -p shots; timeout 3000 "${X[@]}" godot --path godot "${PC[@]}" -- "${P[@]}" --qasave=late --qa=res://tests/qa/shore_fill.gd --out=$PWD/shots > $L/sh.log 2>&1; note "shore" "exit $?
$(grep -a '^Gaps' $L/sh.log | grep -av ' ms ' | tail -24)
$(errs $L/sh.log)"
  python3 -c 'import PIL' 2>/dev/null || pip3 install -q --break-system-packages pillow > /dev/null 2>&1
  for i in nets-1 seats-1 gear-1 perch-1 store; do [ -e shots/$i.png ] && python3 - $i > $L/$i.b64 <<'P' && N+=("::notice title=PIC $i::$(cat $L/$i.b64)")
import sys,io,base64
from PIL import Image
im=Image.open('shots/%s.png'%sys.argv[1]).convert('RGB'); im=im.resize((800,round(im.height*800/im.width)),Image.LANCZOS); q=80
while True:
    b=io.BytesIO(); im.save(b,'JPEG',quality=q)
    if len(b.getvalue())<44000: break
    q-=6
print(base64.b64encode(b.getvalue()).decode())
P
  done;;
gapsqa) town; timeout 1800 godot --headless --path godot -- "${P[@]}" --qasave=late --qa=res://tests/qa/gaps.gd > $L/g.log 2>&1; note "played gaps" "exit $?
$(grep -a '^Gaps' $L/g.log | grep -a 'WRONG\|PASS\|FAIL\|found' | tail -14)
$(errs $L/g.log)";;
neigh) mkdir -p shots; timeout 3000 "${X[@]}" godot --path godot "${PC[@]}" -- "${P[@]}" --qa=res://tests/qa/neighbour_switch.gd --out=$PWD/shots > $L/ne.log 2>&1; note "neighbour" "exit $?
$(grep -a '^NEIGH' $L/ne.log)
$(errs $L/ne.log)"
  python3 -c 'import PIL' 2>/dev/null || pip3 install -q --break-system-packages pillow > /dev/null 2>&1
  for i in neigh_on neigh_off neigh_close; do [ -e shots/$i.png ] && python3 - $i > $L/$i.b64 <<'P' && N+=("::notice title=PIC $i::$(cat $L/$i.b64)")
import sys,io,base64
from PIL import Image
im=Image.open('shots/%s.png'%sys.argv[1]).convert('RGB'); im=im.resize((800,round(im.height*800/im.width)),Image.LANCZOS); q=80
while True:
    b=io.BytesIO(); im.save(b,'JPEG',quality=q)
    if len(b.getvalue())<44000: break
    q-=6
print(base64.b64encode(b.getvalue()).decode())
P
  done;;
coming) town; timeout 1800 xvfb-run -a -s "-screen 0 1920x1061x24" godot --path godot "${WIDE[@]}" -- "${P[@]}" --qasave=late --qa=res://tests/qa/coming.gd --out=/tmp/coming > $L/co.log 2>&1; note "coming" "exit $?
$(grep -aiv '^godot\|^opengl\|^$\|^ ' $L/co.log | tail -20)
$(errs $L/co.log)";;
rings) town; timeout 1800 "${X[@]}" godot --path godot "${GL[@]}" -- "${P[@]}" --qasave=late --qa=res://tests/qa/rings_shots.gd --out=/tmp/rings > $L/ri.log 2>&1; note "rings" "exit $?
$(grep -aiv '^godot\|^opengl\|^$\|^ ' $L/ri.log | tail -24)
$(errs $L/ri.log)";;
esac
echo; printf '%s\n' "${N[@]}"
