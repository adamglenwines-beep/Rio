AT='/tmp/claude-0/s/327723596098/scratchpad/y10/tree_high'
DATA='/tmp/claude-0/s/327723596098/scratchpad/xdg-sea'
LIMIT=2400
ROOTS='/tmp/claude-0/s/327723596098/scratchpad'
CMD=('bash' '/tmp/claude-0/s/327723596098/scratchpad/g.sh' '2400' '/tmp/claude-0/s/327723596098/scratchpad/logs/y10/high.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' '--' '--play' '--plotdraw' '--askplots' '--qasave=fresh' '--qa=res://tests/qa/gorgona_look.gd' '--out=/tmp/claude-0/s/327723596098/scratchpad/y10/high' '--hours=10.5' '--only=adam,sea_n,slant')
