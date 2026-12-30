AT='/home/user/wt/fog1'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-fog1'
LIMIT=1740
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '1700' '/tmp/claude-0/s/694582732614/scratchpad/fog1/s1.log' 'xvfb-run' '-a' '-s' '-screen 0 1280x720x24' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1280x720' '--' '--play' '--plotdraw' '--askplots' '--qa=res://tests/qa/fog_speed.gd' '--rounds=4' '--frames=3' '--qasave=late')
export QUIET='600'
