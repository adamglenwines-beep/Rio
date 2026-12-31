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
bash tools/run/tests.sh anchovy_test berths_test boat_routes_test breakwall_curve_test build_live_test carrying_test chain_test cloud_shadows_test cottages_test docks_test feast_test fleet_test fresh_start_test gardens_test gorgona_test half_drawn_test haul_test hoist_test keeping_test lane_route_test light_set_test live_goods_test marks_needed_test neighbour_test on_quay_test origins_test pace_test piazzetta_market_test place_sound_test porto_vecchio_ground_test quay_walk_test ramp_out_test records_test rough_sea_test sailing_test sea_beds_test sea_isles_test sea_ride_test separate_towns_test sign_font_test small_stable_test spring_shapes_test step_works_test suggest_test terrace_crops_test toss_bones_test town_window_test trades_test upgrades_test water_line_test works_live_test > $O/t.txt 2>&1; rc=$?; grep -aiE "fail|water_line|less_frozen|cottages|tests" $O/t.txt | tail -25 >> $O/say.txt; fin $rc')
