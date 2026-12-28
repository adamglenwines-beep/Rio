AT='/home/user/wt/house'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-house'
LIMIT=1500
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '1500' '/tmp/claude-0/s/694582732614/scratchpad/house/far-clicks.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--rendering-driver' 'opengl3' '--rendering-method' 'gl_compatibility' '--resolution' '1600x900' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/house_card.gd' '--out=/tmp/claude-0/s/694582732614/scratchpad/house/clicks')
