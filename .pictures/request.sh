AT='/home/user/wt/sea'
DATA='/tmp/claude-0/s/327723596098/scratchpad/xdg-sea'
LIMIT=540
ROOTS='/tmp/claude-0/s/327723596098/scratchpad'
CMD=('bash' '/tmp/claude-0/s/327723596098/scratchpad/g.sh' '500' '/tmp/claude-0/s/327723596098/scratchpad/v12b/bench/f1/run.log' 'xvfb-run' '-a' '-s' '-screen 0 960x540x24' 'godot' '--path' 'godot' '--fixed-fps' '12' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '960x540' 'res://tests/qa/sea_bench.tscn' '--' '--out=/tmp/claude-0/s/327723596098/scratchpad/v12b/bench/f1' '--noblock' '--only=cala100,calaeast' '--takes=a:' '--row=72')
export QUIET='300'
