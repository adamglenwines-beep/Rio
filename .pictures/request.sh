AT='/home/user/wt/plants'
DATA='/tmp/claude-0/s/327723596098/scratchpad/xdg-plants'
LIMIT=1500
ROOTS='/tmp/claude-0/s/327723596098/scratchpad'
CMD=('bash' '/tmp/claude-0/s/327723596098/scratchpad/g.sh' '1500' '/tmp/claude-0/s/327723596098/scratchpad/x3/out/n5.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' '--' '--play' '--plotdraw' '--askplots' '--timing' '--qasave=late' '--qa=res://tests/qa/hill_plants.gd' '--out=/tmp/claude-0/s/327723596098/scratchpad/x3/out/n5' '--isles' '--only=n12,n40,n120,giannutri,palmaria,gorgona,morning')
export QUIET='600'
