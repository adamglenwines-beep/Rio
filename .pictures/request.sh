AT='/home/user/wt/plants'
DATA='/tmp/claude-0/s/327723596098/scratchpad/xdg-plants'
LIMIT=1800
ROOTS='/tmp/claude-0/s/327723596098/scratchpad'
CMD=('bash' '/tmp/claude-0/s/327723596098/scratchpad/g.sh' '1800' '/tmp/claude-0/s/327723596098/scratchpad/t3-hoist/out/m3.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '960x540' '--fixed-fps' '12' '--' '--play' '--qa=res://tests/qa/hoist.gd' '--out=/tmp/claude-0/s/327723596098/scratchpad/t3-hoist/out/m3' '--plan=close:3:20:18,40m:9:10:12,150m:9:10:12' '--place=dock' '--goods=wine:20,salt:20')
