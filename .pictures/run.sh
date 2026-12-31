#!/bin/bash
# TERR1 checks, one part ($1); results are said as notices
L=/tmp/ph; mkdir -p $L; N=()
note() { local t; t=$(echo "$2" | cut -c1-900 | tail -${3:-40} | sed 's/%/%25/g' | awk '{printf "%s%%0A",$0}'); N+=("::notice title=$1::$t"); }
GL=(--rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 --audio-driver Dummy)
PC=(--rendering-driver vulkan --rendering-method forward_plus --resolution 1600x900 --audio-driver Dummy)
X=(xvfb-run -a -s "-screen 0 1600x900x24")
P=(--play --plotdraw --askplots)
errs() { echo "script errors: $(grep -ac 'SCRIPT ERROR\|Parse Error' $1)"; grep -a -A2 'SCRIPT ERROR\|Parse Error' $1 | head -9; }
sheet() { # name, bytes at most, size of one, files...
  python3 -c 'import PIL' 2>/dev/null || pip3 install -q --break-system-packages pillow > /dev/null 2>&1
  python3 - "$@" > $L/$1.b64 <<'Q'
import sys,io,os,base64
from PIL import Image
n,most,size,*fs=sys.argv[1:]; W,H=map(int,size.split('x')); fs=[f for f in fs if os.path.exists(f)]
cols=1 if len(fs)==1 else 2; S=Image.new('RGB',(W*cols,H*((len(fs)+cols-1)//cols)))
for i,f in enumerate(fs):
    im=Image.open(f).convert('RGB'); w,h=im.size; w2=int(w*.6); h2=int(w2*H/W); x=(w-w2)//2; y=(h-h2)//2
    S.paste(im.crop((x,y,x+w2,y+h2)).resize((W,H),Image.LANCZOS),(i%cols*W,i//cols*H))
q=88
while True:
    b=io.BytesIO(); S.save(b,'JPEG',quality=q)
    if len(b.getvalue())<int(most) or q<12: break
    q-=4
print(base64.b64encode(b.getvalue()).decode())
Q
  local k=0; for c in $(fold -w 3900 $L/$1.b64); do N+=("::notice title=PIC $1.$k::$c"); k=$((k+1)); done; }
qa() { # title, script, args...
  local t=$1 s=$2; shift 2; timeout 1500 godot --headless --path godot -- "${P[@]}" --qa=res://tests/qa/$s.gd "$@" > $L/q.log 2>&1; local c=$?
  note "$t" "exit $c, right: $(grep -ac 'right: ' $L/q.log)
$(grep -a 'WRONG\|NOT\|no room\|no path\|heights:\|^Tool done' $L/q.log | head -30)
$(errs $L/q.log)"; }
. .pictures/parts.sh
echo; printf '%s\n' "${N[@]}"
