#!/bin/bash
# the whole check of PHOTO1, one part ($1); results are said as notices, 15 lines at most at the end
L=/tmp/ph; mkdir -p $L; exec 3>&1; N=()
note() { local t; t=$(echo "$2" | cut -c1-900 | tail -25 | sed 's/%/%25/g' | awk '{printf "%s%%0A",$0}'); N+=("::notice title=$1::$t"); }
X=(xvfb-run -a -s "-screen 0 1600x900x24")
GL=(--rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 --audio-driver Dummy)
PC=(--rendering-driver vulkan --rendering-method forward_plus --resolution 1600x900 --audio-driver Dummy)
P=(--play --plotdraw --askplots)
errs() { echo "script errors: $(grep -ac 'SCRIPT ERROR\|Parse Error' $1)"; grep -a -A2 'SCRIPT ERROR\|Parse Error' $1 | head -9; }
town() { T=2400 bash tools/run/fresh_start.sh $L/fresh.log --pdsave=late > $L/fresh.out 2>&1; grep -aq 'Fresh start: PASS' $L/fresh.log || note "scripted game, its report" "$(grep -a 'Fresh start: ' $L/fresh.log | sed -n '/---- report ----/,$p' | cut -c1-170 | tail -24)"
note "scripted game" "$(grep -a 'Fresh start: PASS\|Fresh start: FAIL\|STUCK\|to compare two runs\|saved the town' $L/fresh.log)
$(errs $L/fresh.log)"; }
photo() { timeout ${3:-1200} "${X[@]}" godot --path godot "${R[@]}" -- "${P[@]}" --seachart --qasave=late --qa=res://tests/qa/photo.gd --parts=$1 $2 > $L/$1.log 2>&1; local c=$?; note "photo $1" "exit $c
$(grep -a '^PHOTO' $L/$1.log)
$(errs $L/$1.log)"; }
sheet() { # name, bytes at most, size of one, files...: one picture, in pieces a notice can hold
  python3 -c 'import PIL' 2>/dev/null || pip3 install -q --break-system-packages pillow > /dev/null 2>&1
  python3 - "$@" > $L/$1.b64 <<'P'
import sys,io,os,base64
from PIL import Image
n,most,size,*fs=sys.argv[1:]; W,H=map(int,size.split('x')); fs=[f for f in fs if os.path.exists(f)]
cols=1 if len(fs)==1 else 2; S=Image.new('RGB',(W*cols,H*((len(fs)+cols-1)//cols)))
for i,f in enumerate(fs):
    im=Image.open(f).convert('RGB'); r=W/H; w,h=im.size
    if n=='buttons': w2=int(w*.74); h2=int(w2/r); x=(w-w2)//2; y=(h-h2)//2; im=im.crop((x,y,x+w2,y+h2))
    S.paste(im.resize((W,H),Image.LANCZOS),(i%cols*W,i//cols*H))
q=88
while True:
    b=io.BytesIO(); S.save(b,'JPEG',quality=q)
    if len(b.getvalue())<int(most) or q<12: break
    q-=4
print(base64.b64encode(b.getvalue()).decode())
P
  local k=0; for c in $(fold -w 3900 $L/$1.b64); do N+=("::notice title=PIC $1.$k::$c"); k=$((k+1)); done; }

case $1 in cl[1-9]) SEAN=--seanumber=${1#cl};; esac
case $1 in
rules) LOGS=$L/rules J=4 bash tools/run/tests.sh > $L/rules.txt 2>&1; note "rule tests" "$(grep -av '^ok ' $L/rules.txt)";;
stories) LOG=$L/s.log T=1500 bash tools/run/stories.sh "" > $L/s.txt 2>&1; note stories "$(cat $L/s.txt)"
  timeout 1500 godot --headless --path godot -- "${P[@]}" --qa=res://tests/qa/new_game.gd > $L/n.log 2>&1; note "clean start" "$(grep -a 'New game:\|left over:' $L/n.log | tail -9 | cut -c1-600)
$(errs $L/n.log)";;
photo) town; R=("${GL[@]}"); for p in back back2 back3 back4 back5 shoot; do photo $p; done;;
late) town; LOG=$L/r.log bash tools/run/redraw_check.sh late > $L/r.txt 2>&1; note "picture check" "$(tail -8 $L/r.txt)"
  timeout 1500 godot --headless --path godot -- "${P[@]}" --playtimes=late > $L/p.log 2>&1; note "late save in real frames" "exit $?
$(errs $L/p.log)
$(tail -4 $L/p.log)";;
show) town; R=("${PC[@]}"); photo shoot "" 2400; mkdir -p shots; photo show "--samples=4 --out=$PWD/shots --hour=11 --hours=17.6 --book" 3000; note pictures "$(ls -la shots)";;
shore|buttons) town; mkdir -p shots; timeout 4200 "${X[@]}" godot --path godot "${PC[@]}" -- "${P[@]}" --qasave=late --qa=res://tests/qa/shore_fill.gd --out=$PWD/shots > $L/sh.log 2>&1; c=$?
 if [ $1 = shore ]; then note "shore" "exit $c
$(grep -a '^Gaps' $L/sh.log | grep -a 'WRONG\|by the sea\|store\|built there')
$(errs $L/sh.log)"; sheet shore 20000 400x225 shots/{nets-1,seats-1,seats-2,nets-3,gear-2,store}.png
 else sheet buttons 21000 272x204 shots/close-{nets-1,nets-2,seats-1,seats-2,perch-1,perch-2}.png; fi;;
neigh) mkdir -p shots; timeout 3000 "${X[@]}" godot --path godot "${PC[@]}" -- "${P[@]}" --qa=res://tests/qa/neighbour_switch.gd --out=$PWD/shots > $L/ne.log 2>&1; note "neighbour" "exit $?
$(grep -a '^NEIGH' $L/ne.log)
$(errs $L/ne.log)"; sheet neigh 20000 480x270 shots/neigh_{on,off,close}.png;;
townm|townr) W=manarola; [ $1 = townr ] && W=riomaggiore; T=2400 bash tools/run/fresh_start.sh $L/f.log --land=$W --pdsave=late > $L/f.out 2>&1; note "scripted game on $W" "$(grep -a 'Fresh start: PASS\|Fresh start: FAIL\|STUCK\|to compare two runs\|saved the town\|The game was not' $L/f.log)
$(grep -a 'Fresh start: ' $L/f.log | tail -14 | cut -c1-150)
$(errs $L/f.log)"
  mkdir -p shots; V=harbour,street,sea; timeout 2400 "${X[@]}" godot --path godot "${PC[@]}" -- "${P[@]}" --land=$W --qasave=late --qa=res://tests/qa/vernazza_look.gd --out=$PWD/shots --only=$V > $L/v.log 2>&1; note "pictures $W" "exit $?
$(errs $L/v.log)"; sheet $W 30000 480x270 shots/{harbour,street,sea}_105.jpg;;
look*) mkdir -p shots; k=${1#look}; timeout 3000 "${X[@]}" godot --path godot "${PC[@]}" -- "${P[@]}" --qasave=late --qa=res://tests/qa/brush_switch.gd --place=$k --dist=$([ $k = 2 ] && echo 6 || echo 9) --hour=$([ $k = 1 ] && echo 16 || echo 10.5) --out=$PWD/shots > $L/b.log 2>&1; note "brush switch $k" "exit $?
$(grep -a '^BRUSHSWITCH\|SHADER ERROR' $L/b.log | cut -c1-260)
$(errs $L/b.log)"; mkdir -p $RUNNER_TEMP/back/shots; cp shots/* $RUNNER_TEMP/back/shots/;;
lands) seq=0; for a in "lands_menu --to=manarola" "lands_menu --to=riomaggiore" "fog_lands --land=manarola" "fog_lands --land=riomaggiore"; do set -- $a; F=$L/x$((seq=seq+1)).txt; rm -f $F; (setsid timeout 900 godot --headless --path godot -- "${P[@]}" $2 --qa=res://tests/qa/$1.gd --out=$F > $L/y.log 2>&1 &)
  for i in $(seq 90); do sleep 6; grep -qa '^PASS\|^FAIL' $F 2>/dev/null && break; done; sleep 4; note "$a" "$(tail -30 $F | cut -c1-150)
$(errs $L/y.log)"; done;;
calm|hard) T=2600 bash tools/run/fresh_start.sh $L/f.log --begin=$1 > $L/f.out 2>&1; note "scripted game, $1" "$(grep -a 'Fresh start: PASS\|Fresh start: FAIL\|STUCK\|to compare two runs' $L/f.log)
$(grep -a 'Fresh start: .*coin' $L/f.log | tail -8 | cut -c1-260)
$(grep -a 'REACHED\|not reached' $L/f.log | cut -c1-90 | tail -8)
$(errs $L/f.log)";;
start) mkdir -p shots; timeout 2400 "${X[@]}" godot --path godot "${GL[@]}" -- "${P[@]}" --startscreen --qa=res://tests/qa/start_screen.gd --out=$PWD/shots > $L/st.log 2>&1; note "start screen, real clicks" "exit $?
$(grep -a 'FAILED\|PASS\|FAIL' $L/st.log | tail -12)
$(grep -ac '^  ok:' $L/st.log) ok
$(errs $L/st.log)"; for w in capraia manarola; do timeout 1200 godot --headless --path godot -- "${P[@]}" --land=$w --begin=supplies:normal,wells:any --qa=res://tests/qa/wells_anywhere.gd > $L/we.log 2>&1; note "wells anywhere $w" "exit $?
$(grep -a '^Wells' $L/we.log | tail -9 | cut -c1-200)
$(errs $L/we.log)"; done; ls shots > $L/ls; note shots "$(cat $L/ls)"; sheet start 30000 480x270 $(ls shots/*.{jpg,png} 2>/dev/null | head -6);;
rp*) r=${1#rp}; i=0; L3=(); for f in godot/tests/*_test.gd; do [ $((i%6)) = $r ] && L3+=("$(basename $f .gd)"); i=$((i+1)); done
  LOGS=$L/rules J=4 bash tools/run/tests.sh "${L3[@]}" > $L/rules.txt 2>&1; note "rule tests, part $r, ${#L3[@]} of $i" "$(grep -av '^ok ' $L/rules.txt)";;
sp1|sp2) W=1,2,3,4,5,6,7; [ $1 = sp2 ] && W=8,9,10,11,12,13,14; LOG=$L/s.log T=1500 bash tools/run/stories.sh $W > $L/s.txt 2>&1; note "stories $W" "$(cat $L/s.txt)";;
rules[abc]) case $1 in rulesa) r=0;; rulesb) r=1;; *) r=2;; esac; i=0; L3=(); for f in godot/tests/*_test.gd; do [ $((i%3)) = $r ] && L3+=("$(basename $f .gd)"); i=$((i+1)); done
  LOGS=$L/rules J=4 bash tools/run/tests.sh "${L3[@]}" > $L/rules.txt 2>&1; note "rule tests, part $1, ${#L3[@]} of $i" "$(grep -av '^ok ' $L/rules.txt)";;
latea) town; LOG=$L/r.log bash tools/run/redraw_check.sh late > $L/r.txt 2>&1; note "picture check" "$(tail -8 $L/r.txt)";;
lateb) town; timeout 1500 godot --headless --path godot -- "${P[@]}" --playtimes=late > $L/p.log 2>&1; note "late save in real frames" "exit $?
$(errs $L/p.log)
$(tail -4 $L/p.log)";;
clean|cl[1-9]) K="1 2 3"; [ $1 = clean ] || K=1; for k in $K; do timeout 1500 godot --headless --path godot -- "${P[@]}" --qa=res://tests/qa/new_game.gd ${SEAN} > $L/n.log 2>&1; note "clean start $k ${SEAN}" "exit $?
$(grep -a 'left over' $L/n.log | tail -9 | cut -c1-300)
$(errs $L/n.log)"; done;;
gardens) town; mkdir -p shots; timeout 2400 "${X[@]}" godot --path godot "${GL[@]}" -- "${P[@]}" --qasave=late --qa=res://tests/qa/gardens.gd --days=6 --stall --bycot --out=$PWD/shots > $L/g.log 2>&1; note "gardens" "exit $?
$(grep -a '^Veg' $L/g.log | cut -c1-230 | tail -22)
$(errs $L/g.log)"; ls -la shots | cut -c20-90 > $L/ls; note shots "$(cat $L/ls)"; sheet gardens 26000 480x270 $(ls shots/*.{jpg,png} 2>/dev/null | head -4);;
night) town; for k in on off; do O=; [ $k = off ] && O=--off; timeout 1500 godot --headless --path godot -- "${P[@]}" --qasave=late --qa=res://tests/qa/gardens.gd --days=6 --spreadwhy $O > $L/g.log 2>&1; note "gardens $k" "exit $?; night work not used: $(grep -ac '^T8: night work not' $L/g.log)
$(grep -a '^T8: night' $L/g.log | sort | uniq -c | head -5)
$(grep -a '^Veg' $L/g.log | cut -c1-230 | tail -14)
$(errs $L/g.log)"; done;;
place) town; timeout 1500 godot --headless --path godot -- "${P[@]}" --qasave=late --qa=res://tests/qa/place_stop.gd > $L/pl.log 2>&1; note "place stop" "exit $?
$(grep -a "^Place stop: [0-9]" $L/pl.log)
$(errs $L/pl.log)";;
light) town; timeout 3000 "${X[@]}" godot --path godot "${PC[@]}" --resolution 480x270 -- "${P[@]}" --qasave=late --qa=res://tests/qa/shade_map_ways.gd > $L/w.log 2>&1; note "map of light, its ways" "exit $?
$(grep -a '^Shade map ways\|SHADER ERROR' $L/w.log)
$(errs $L/w.log)";;
lightfirst) town; timeout 3000 "${X[@]}" godot --path godot "${PC[@]}" -- "${P[@]}" --qasave=late --qa=res://tests/qa/shade_map_first.gd --bare > $L/f.log 2>&1; note "map of light, first time" "exit $?
$(grep -a 'first:\|SHADER ERROR' $L/f.log | tail -18 | cut -c1-260)
$(errs $L/f.log)";;
mirror) town; mkdir -p shots; timeout 4200 "${X[@]}" godot --path godot "${PC[@]}" -- "${P[@]}" --qasave=late --qa=res://tests/qa/mirror.gd --out=$PWD/shots --v=quay,8,78,-80,149,-10,60,2,off+on --v=across,8,190,-193,30,-14,85,4,off+on --v=night,21,78,-80,149,-10,60,2,off+on --v=usual,11,108,-104,14,-38,140,2,on > $L/mi.log 2>&1; note mirror "exit $?
$(grep -a '^MIR\|ALLDONE\|SHADER ERROR' $L/mi.log)
$(errs $L/mi.log)"; sheet mirror 30000 480x270 shots/{quay,across,night}-{off,on}.jpg shots/usual-on.jpg;;
deco) mkdir -p shots; timeout 3000 "${X[@]}" godot --path godot "${PC[@]}" -- "${P[@]}" --qasave=late --qa=res://tests/qa/decor_new.gd --show=washing,bench_wood,oars_leaning,town --out=$PWD/shots > $L/d.log 2>&1; note "new decorations in a town" "exit $?
$(grep -a '^Decor' $L/d.log | grep -av 'a look found' | cut -c1-400)
$(errs $L/d.log)"; mkdir -p $RUNNER_TEMP/back/shots; cp shots/* $RUNNER_TEMP/back/shots/; sheet deco 25500 600x338 shots/{washing,bench_wood,oars_leaning,town}.jpg;;
gfx) mkdir -p shots; timeout 3600 "${X[@]}" godot --path godot "${PC[@]}" -- "${P[@]}" --qa=res://tests/qa/graphics.gd --parts=menu,clicks --out=$PWD/shots > $L/g.log 2>&1; note "graphics page" "exit $?
$(grep -a 'GS FAILED\|GS: \|GS brush\|GS rain\|SHADER ERROR' $L/g.log | cut -c1-260)
$(errs $L/g.log)"; sheet gfx 26000 800x450 $(ls shots/menu*.{png,jpg} 2>/dev/null | head -1);;
rough) mkdir -p shots; timeout 4200 "${X[@]}" godot --path godot "${PC[@]}" -- "${P[@]}" --qa=res://tests/qa/rough_look.gd --out=$PWD/shots > $L/r.log 2>&1; note "rough sea" "exit $?
$(grep -a '^ROUGHLOOK .*: storm\|SHADER ERROR' $L/r.log)
$(errs $L/r.log)"; sheet rough 26000 480x270 shots/{open,dock,wall}-{common,rough}.jpg;;
rain) mkdir -p shots; timeout 1800 "${X[@]}" godot --path godot "${PC[@]}" -- "${P[@]}" --qa=res://tests/qa/rain.gd --out=$PWD/shots > $L/n.log 2>&1; note "rain" "exit $?
$(grep -a 'RAINQA\|SHADER ERROR' $L/n.log)
$(errs $L/n.log)"; sheet rain 24000 480x270 shots/rain-{false,true}.jpg;;
hints) timeout 3000 "${X[@]}" godot --path godot "${GL[@]}" -- "${P[@]}" --hints --qa=res://tests/qa/hints.gd > $L/h.log 2>&1; note "hints" "exit $?
$(grep -a '^Hints\|WRONG\|FAIL' $L/h.log | cut -c1-240 | tail -22)
$(errs $L/h.log)"
timeout 900 godot --headless --path godot -- "${P[@]}" --qa=res://tests/qa/four_clicks.gd > $L/f.log 2>&1; note "four clicks" "exit $?
$(grep -a 'WRONG\|DONE' $L/f.log)";;
esac
echo; printf '%s\n' "${N[@]}"
