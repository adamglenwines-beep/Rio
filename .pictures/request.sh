AT='/home/user/wt/rod'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-rod'
LIMIT=1500
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '1500' '/tmp/claude-0/s/694582732614/scratchpad/rod/bench2.log' 'xvfb-run' '-a' '-s' '-screen 0 1280x720x24' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1280x720' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/rod.gd' '--bench')
