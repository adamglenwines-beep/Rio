AT='/home/user/wt/sea'
DATA='/tmp/claude-0/s/327723596098/scratchpad/xdg-sea'
LIMIT=900
ROOTS='/tmp/claude-0/s/327723596098/scratchpad'
CMD=('bash' '/tmp/claude-0/s/327723596098/scratchpad/g.sh' '900' '/tmp/claude-0/s/327723596098/scratchpad/v13/out/p3/run.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/sea_repairs.gd' '--out=/tmp/claude-0/s/327723596098/scratchpad/v13/out/p3' '--only=capw,capw100,capsw,caps' '--takes=new:|oldisles:' '--view=capw,-101,32,0,-58,66,12' '--view=capw100,-101,32,0,-58,120,12' '--view=capsw,-101,116,0,-58,80,12' '--view=caps,4,-175,0,-58,80,12')
export QUIET='900'
