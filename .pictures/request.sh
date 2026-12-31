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
bash tools/run/tests.sh abreast_test berthing_test boat_ramp_test book_drawings_test brush_test carry_now_test carts_test closing_test coming_test dockhouse_test fault_report_test fixed_plots_test founding_test gaps_test goods_destination_test gulls_test harbour_time_test hoist_fade_test islands_test lands_test lie_off_test live_fish_test market_test named_buildings_test olive_press_test open_sea_test own_stairs_test piazza_stones_test place_rules_test plot_recut_test quay_test ramp_join_test reach_test rope_man_test sail_pace_test save_safe_test sea_floor_test sea_pause_test sea_waves_test side_by_side_test site_ground_test spread_boxes_test step_ashore_test store_test terrace_blend_test terraces_test town_levels_test trade_test unknown_sea_test water_build_test window_lights_test > $O/t.txt 2>&1; rc=$?; grep -aiE "fail|water_line|less_frozen|cottages|tests" $O/t.txt | tail -25 >> $O/say.txt; fin $rc')
