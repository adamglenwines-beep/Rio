AT='/home/user/wt/tall'
DATA=''
LIMIT=3000
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '3000' '/tmp/claude-0/s/694582732614/scratchpad/tall/pic_beside.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--rendering-driver' 'vulkan' '--rendering-method' 'forward_plus' '--resolution' '1600x900' '--' '--play' '--plotdraw' '--askplots' '--qa=res://tests/qa/terrace_height.gd' '--do=vines,stairs,beside' '--out=/tmp/claude-0/s/694582732614/scratchpad/tall/pics')
