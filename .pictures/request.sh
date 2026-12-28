AT='/home/user/wt/onquay'
DATA=''
LIMIT=2700
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '2700' '/tmp/claude-0/s/694582732614/scratchpad/onquay/p-straight.log' 'xvfb-run' '-a' '-s' '-screen 0 1280x720x24' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1280x720' '--' '--play' '--plotdraw' '--askplots' '--qa=res://tests/qa/on_quay.gd' '--shapes=straight' '--out=/tmp/claude-0/s/694582732614/scratchpad/onquay/pics')
