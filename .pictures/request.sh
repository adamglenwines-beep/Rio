AT='/home/user/wt/stairs'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-stairs'
LIMIT=1500
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '1500' '/tmp/claude-0/s/694582732614/scratchpad/stairs/p3.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/own_stairs_shots.gd' '--stairshots=/tmp/claude-0/s/694582732614/scratchpad/stairs/p3' '--loose' '--kinds=quay,lane,terrace')
