AT='/home/runner/borgo'
DATA=''
LIMIT=1800
ROOTS=''
CMD=('bash' '-c' '
# what comes back: notes on the run'\''s page (each at most 4096 signs, ten of a kind)
fin() { rc=$1; T=$(cat $O/say.txt | tail -c 3500 | sed '\''s/%/%25/g'\'' | sed '\'':a;N;$!ba;s/\n/%0A/g'\''); 
 if ls $O/pics/*.webp >/dev/null 2>&1; then :; fi
 echo "::notice title=RESULT rc=$rc::rc=$rc %0A$T"
 cat $O/pic_lines.txt 2>/dev/null | head -14
 exit $rc; }
O=/tmp/o; mkdir -p $O/pics $O/logs; : > $O/say.txt; export LOGS=$O/logs J=4
PCR="--rendering-method forward_plus --rendering-driver vulkan"; GLR="--rendering-method gl_compatibility --rendering-driver opengl3"
game() { r=$1; shift; timeout ${T:-1500} xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot $r --resolution 1600x900 --audio-driver Dummy -- --play --plotdraw --askplots "$@"; }
fresh() { bash tools/run/fresh_start.sh --pdsave=late $O/fresh.log > $O/fresh.txt 2>&1; echo "FRESH rc $?: $(grep -aE '\''Fresh start: (PASS|FAIL|STUCK)'\'' $O/fresh.txt | tail -2)" >> $O/say.txt; }
# up to $1 pictures named after it, all in 14 notes of 4000 signs: webp, as good as fits
pack() { sudo apt-get install -y -qq webp >/dev/null 2>&1; n=$#; each=$((14/n)); i=0; 
 for p in "$@"; do [ -f "$p" ] || { echo "no picture $p" >> $O/say.txt; continue; }
  for q in 70 60 50 40 30 20 12 5; do cwebp -quiet -q $q -m 6 -resize ${WIDE:-960} 0 "$p" -o $O/x.webp; [ $(stat -c %s $O/x.webp) -le $((each*2950)) ] && break; done
  base64 -w 3950 $O/x.webp | awk -v b=$(basename $p) '\''{printf "::%s title=PIC %s %d::%s\n", "@K@", b, NR, $0} END{}'\'' >> $O/pl.txt; done
 awk '\''NR<=9{sub("@K@","notice")} NR>9{sub("@K@","warning")} {print}'\'' $O/pl.txt > $O/pic_lines.txt; }
godot --headless --path godot -- --play --qa=res://tests/qa/approve_icon.gd > $O/a.log 2>&1; rc=$?; grep -av "^ok" $O/a.log | tail -15 | cut -c1-220 >> $O/say.txt; timeout 900 xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot $PCR --resolution 1600x900 --audio-driver Dummy -- --play --plotdraw --askplots --qa=res://tests/qa/approve_icon.gd > $O/b.log 2>&1; echo "WITH FLAGS rc $?" >> $O/say.txt; grep -aiE "approve|fail|bad|wrong|no " $O/b.log | tail -20 | cut -c1-250 >> $O/say.txt; fin $rc')
