AT='/home/user/wt/prod'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-prod'
LIMIT=1500
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '1500' '/tmp/claude-0/s/694582732614/scratchpad/prod/far-small.log' 'xvfb-run' '-a' '-s' '-screen 0 1280x720x24' 'godot' '--path' 'godot' '--rendering-driver' 'opengl3' '--rendering-method' 'gl_compatibility' '--resolution' '1280x720' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/production_card.gd' '--out=/tmp/claude-0/s/694582732614/scratchpad/prod/small')
