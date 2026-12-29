AT='/home/user/wt/spiral'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-spiral'
LIMIT=2400
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '2400' '/tmp/claude-0/s/694582732614/scratchpad/spiral/p1.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'env' 'XDG_DATA_HOME=/tmp/claude-0/s/694582732614/scratchpad/xdg-spiral' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' '--' '--play' '--plotdraw' '--askplots' '--qa=res://tests/qa/stair_shapes_shots.gd' '--qasave=late' '--stairshots=/tmp/claude-0/s/694582732614/scratchpad/spiral/p1' '--set=terrace:spiral_left:normal:wall,terrace:spiral_right:normal:open,pad:spiral_right:normal:rail,quay:spiral_left:normal:wall,lane:spiral_right:normal:open:steep' '--high')
