AT='/home/user/wt/sea'
DATA='/tmp/claude-0/s/327723596098/scratchpad/xdg-sea'
LIMIT=540
ROOTS='/tmp/claude-0/s/327723596098/scratchpad'
CMD=('bash' '/tmp/claude-0/s/327723596098/scratchpad/g.sh' '500' '/tmp/claude-0/s/327723596098/scratchpad/v13/bench/i2/run.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' 'res://tests/qa/sea_bench.tscn' '--' '--out=/tmp/claude-0/s/327723596098/scratchpad/v13/bench/i2' '--noblock' '--only=porto100,gian40,palm40,gorg40,gian100,palm100,gorg66' '--takes=new:' '--view=gian40,527,177,48,-42,45,12' '--view=palm40,429,-245,270,-42,45,12' '--view=gorg40,46,-503,45,-42,45,12' '--view=gian100,527,177,48,-48,100,12' '--view=gorg66,46,-503,45,-52,66,12' '--view=palm100,429,-245,270,-48,100,12')
export QUIET='300'
