AT='/home/user/wt/rod'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-rod'
LIMIT=2400
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '2400' '/tmp/claude-0/s/694582732614/scratchpad/rod/bench6.log' 'env' 'QUIET=1200' 'bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '2300' '/tmp/claude-0/s/694582732614/scratchpad/rod/bench6in.log' 'xvfb-run' '-a' '-s' '-screen 0 640x360x24' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '640x360' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/rod.gd' '--bench')
