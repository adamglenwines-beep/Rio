AT='/home/user/wt/seachart'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-seachart'
LIMIT=2400
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '2400' '/tmp/claude-0/s/694582732614/scratchpad/seachart/gc.log' 'xvfb-run' '-a' '-s' '-screen 0 1920x1080x24' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1920x1080' '--' '--play' '--plotdraw' '--askplots' '--seachart' '--qasave=late' '--qa=res://tests/qa/sea_chart.gd' '--parts=count' '--out=/tmp/claude-0/s/694582732614/scratchpad/seachart/pics')
