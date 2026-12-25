AT='/home/user/wt/plants'
DATA='/tmp/claude-0/s/327723596098/scratchpad/xdg-plants'
LIMIT=3000
ROOTS='/tmp/claude-0/s/327723596098/scratchpad'
CMD=('bash' '/tmp/claude-0/s/327723596098/scratchpad/g.sh' '3000' '/tmp/claude-0/s/327723596098/scratchpad/x3/out/t5.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/hill_plants.gd' '--time=4' '--view=12m,62,35,-10,-14,12' '--view=40m,68,8,-8,-22,40' '--view=120m,85,-25,30,-32,120' '--view=60m,68,8,-8,-22,60')
export QUIET='900'
