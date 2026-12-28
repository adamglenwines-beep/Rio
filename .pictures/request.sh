AT='/home/user/wt/onquay'
DATA=''
LIMIT=3000
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '3000' '/tmp/claude-0/s/694582732614/scratchpad/onquay/p-cornered.log' 'xvfb-run' '-a' '-s' '-screen 0 1280x720x24' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1280x720' '--' '--play' '--plotdraw' '--askplots' '--qa=res://tests/qa/on_quay.gd' '--shapes=cornered' '--out=/tmp/claude-0/s/694582732614/scratchpad/onquay/pics')
