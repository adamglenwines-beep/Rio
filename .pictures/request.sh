AT='/home/user/wt/light1'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-light1'
LIMIT=900
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '900' '/tmp/claude-0/s/694582732614/scratchpad/light1/tt.log' 'bash' '-c' 'for d in beside/godot godot; do godot --headless --path $d --audio-driver Dummy -- --play --qa=res://tests/qa/test_tools.gd 2>&1 | grep -a "^Test tools:" | grep -i "fault\|pressed,"; done')
