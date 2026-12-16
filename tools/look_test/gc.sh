# name CALA LIGHT time extra
cd /home/claude/work
export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
go(){ o=/home/claude/work/$1; rm -rf $o; mkdir -p $o; ROOFS=$5 ASSET=1 CALA=$2 LIGHT=$3 xvfb-run -a -s "-screen 0 1600x900x24" /home/claude/gd/Godot_v4.7.2-stable_linux.x86_64 --path scratch --rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 -- --play --island --playtest=arrived --sitesdone --alllevels=2 --views=far,road,near --cam=far,66,2,64,40,-36,92,42 --cam=road,70,2,52,80,-38,48,45 --cam=near,60,1,60,48,-24,32,45 --time=$4 --shots=$o >$o/log 2>&1 &
for i in $(seq 130); do sleep 4; [ -f $o/near.png ] && break; grep -q "Parse error" $o/log && break; done; sleep 4; pkill -f "Godot_v4.7.2.*shots="; sleep 2; }
for j in "$@"; do eval "go $j"; done
echo d > gc.done
