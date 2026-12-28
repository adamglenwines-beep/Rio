AT='/home/user/wt/place'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-place'
LIMIT=2400
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '2400' '/tmp/claude-0/s/694582732614/scratchpad/place/seen.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/place_help.gd' '--seen' '--out=/tmp/claude-0/s/694582732614/scratchpad/place/seen' '--parts=PRICE,ROOM,POOR,OTHERS_LEVELS,VISIT,ARROWS')
