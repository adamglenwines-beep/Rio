AT='/home/user/wt/spread-old'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-spread'
LIMIT=2400
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '2400' '/tmp/claude-0/s/694582732614/scratchpad/spread/w0.log' 'env' 'XDG_DATA_HOME=/tmp/claude-0/s/694582732614/scratchpad/xdg-spread' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--rendering-driver' 'opengl3' '--rendering-method' 'gl_compatibility' '--resolution' '1600x900' '--' '--play' '--plotdraw' '--askplots' '--qa=res://tests/qa/stairs_stop.gd' '--qasave=late' '--words' '--rounds=1' '--only=pad,lane,ramp')
