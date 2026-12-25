AT='/home/user/wt/plants'
DATA='/tmp/claude-0/s/327723596098/scratchpad/xdg-plants'
LIMIT=3000
ROOTS='/tmp/claude-0/s/327723596098/scratchpad'
CMD=('bash' '/tmp/claude-0/s/327723596098/scratchpad/g.sh' '3000' '/tmp/claude-0/s/327723596098/scratchpad/x3/judge2/time.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/hill_plants.gd' '--time=3' '--view=d110,68,8,-8,-30,110' '--view=e130,85,-25,30,-32,130' '--view=f100,42,-100,60,-35,100' '--view=g125,42,-100,60,-35,125' '--view=h40,42,-126,0,-30,40')
export QUIET='900'
