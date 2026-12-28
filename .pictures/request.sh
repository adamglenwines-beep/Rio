AT='/home/user/wt/prod'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-prod'
LIMIT=1500
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '1500' '/tmp/claude-0/s/694582732614/scratchpad/prod/far-clicks.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--rendering-driver' 'opengl3' '--rendering-method' 'gl_compatibility' '--resolution' '1600x900' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/production_card.gd' '--out=/tmp/claude-0/s/694582732614/scratchpad/prod/clicks')
