AT='/home/user/wt/sea'
DATA='/tmp/claude-0/s/327723596098/scratchpad/xdg-sea'
LIMIT=540
ROOTS='/tmp/claude-0/s/327723596098/scratchpad'
CMD=('bash' '/tmp/claude-0/s/327723596098/scratchpad/g.sh' '500' '/tmp/claude-0/s/327723596098/scratchpad/v12b/bench/b3/run.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' 'res://tests/qa/sea_bench.tscn' '--' '--out=/tmp/claude-0/s/327723596098/scratchpad/v12b/bench/b3' '--noblock' '--only=calalow8,calalow12,calalow' '--takes=a:net_tile=4.4|s:net_tile=4.4,mend_sky=1.2,mend_sky_most=0.35')
export QUIET='300'
