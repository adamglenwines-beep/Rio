AT='/home/user/wt/sea'
DATA='/tmp/claude-0/s/327723596098/scratchpad/xdg-sea'
LIMIT=540
ROOTS='/tmp/claude-0/s/327723596098/scratchpad'
CMD=('bash' '/tmp/claude-0/s/327723596098/scratchpad/g.sh' '500' '/tmp/claude-0/s/327723596098/scratchpad/v13/bench/i3/run.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' 'res://tests/qa/sea_bench.tscn' '--' '--out=/tmp/claude-0/s/327723596098/scratchpad/v13/bench/i3' '--noblock' '--only=gian40,palm40,palm100,gianlow' '--takes=new:|gent:isle_steep=1.2/2.4|low:isle_steep=0.4/1.1,isle_gone=4.5/9' '--view=gian40,527,177,48,-42,45,12' '--view=palm40,429,-245,270,-42,45,12' '--view=palm100,429,-245,270,-48,100,12' '--view=gianlow,527,177,48,-14,40,12')
export QUIET='300'
