AT='/home/user/wt/rod'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-rod'
LIMIT=1800
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '1800' '/tmp/claude-0/s/694582732614/scratchpad/rod/shots.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/rod.gd' '--shots' '--men=9' '--out=/tmp/claude-0/s/694582732614/scratchpad/rod/shots')
