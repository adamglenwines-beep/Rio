R1="terraces terrace_blend terrace_crops terrace_ground terrace_height terrace_work own_stairs stair_dress stair_shape"
rt() { J=4 bash tools/run/tests.sh $2 > $L/r.txt 2>&1; note "rule tests $1" "$(grep -av '^ok ' $L/r.txt)"; }
case $1 in
j0) qa "joins" terraces1 --do=joins --nopics;;
lv) qa "levels" terraces1 --do=levels --nopics;;
p0?) qa "paths $1" terraces1 --do=paths --nopics --at=0 --part=${1#p0};;
p2?) qa "paths $1" terraces1 --do=paths --nopics --at=20.5 --part=${1#p2};;
look|lookold) mkdir -p shots; timeout 3000 "${X[@]}" godot --path godot "${PC[@]}" -- "${P[@]}" --qa=res://tests/qa/terraces1.gd --do=look --out=$PWD/shots > $L/k.log 2>&1; note "$1" "exit $?
$(grep -a '^Tool' $L/k.log | tail -12)
$(errs $L/k.log)"; sheet $1 24000 560x350 shots/look_{straight,right}_{front,top}.jpg;;
al?) qa "along $1" terraces1 --do=along --nopics --high=${1#al};;
ct?) qa "count $1" terraces1 --do=count --nopics --high=${1#ct};;
st1) qa "stairs_terrace shapes" stairs_terrace --do=shapes --nopics;;
st2) qa "stairs_terrace works" stairs_terrace --do=works,plans,ramp --nopics;;
st3) qa "stairs_terrace save" stairs_terrace --do=save --nopics;;
th) qa "terrace_height" terrace_height --nopics;;
os) qa "own_stairs" own_stairs --nopics;;
hw) mkdir -p shots; timeout 3000 "${X[@]}" godot --path godot "${PC[@]}" -- "${P[@]}" --qa=res://tests/qa/terraces1.gd --do=high --out=$PWD/shots > $L/k.log 2>&1; note "$1" "exit $?
$(grep -a '^Tool' $L/k.log | tail -12)
$(errs $L/k.log)"; sheet $1 24000 560x350 shots/high_{wall,plan,front,side}.jpg;;
sk) qa "sunk" terraces1 --do=sunk --nopics;;
gp) qa "gaps" gaps --nopics;;
rules*) L2=(); i=0; for f in godot/tests/*_test.gd; do b=$(basename $f _test.gd); if grep -qiE "terrace|stair|lane|road|path|ramp|meet|plots?\b|house_floor|gap|quay|walk|floor" <<< "$b $(grep -oE 'preload\("[^"]*|[A-Z][A-Za-z]+\.new' $f | tr '\n' ' ')"; then [ $((i%4)) = ${1#rules} ] && L2+=("$b"); i=$((i+1)); fi; done; rt "$1, ${#L2[@]} of $i" "${L2[*]}";;
sp1|sp2) W=1,2,3,4,5,6,7; [ $1 = sp2 ] && W=8,9,10,11,12,13,14; LOG=$L/s.log T=1500 bash tools/run/stories.sh $W > $L/s.txt 2>&1; note "stories $W" "$(cat $L/s.txt)";;
esac
