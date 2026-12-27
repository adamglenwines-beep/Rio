AT='/home/user/wt/rod'
DATA=''
LIMIT=1740
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '1700' '/tmp/claude-0/s/694582732614/scratchpad/rod/bench5.log' 'xvfb-run' '-a' '-s' '-screen 0 640x360x24' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '640x360' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/rod.gd' '--bench')
