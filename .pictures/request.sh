AT='/home/user/wt/plants'
DATA='/tmp/claude-0/s/327723596098/scratchpad/xdg-plants'
LIMIT=1800
ROOTS='/tmp/claude-0/s/327723596098/scratchpad'
CMD=('bash' '/tmp/claude-0/s/327723596098/scratchpad/g.sh' '1800' '/tmp/claude-0/s/327723596098/scratchpad/t3-hoist/out/g2.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '960x540' '--fixed-fps' '12' '--' '--play' '--qa=res://tests/qa/hoist.gd' '--out=/tmp/claude-0/s/327723596098/scratchpad/t3-hoist/out/g2' '--plan=walk:-3:9:12,close:20:24:12,walk:212:223:12,40m:6:7:12' '--stay=216' '--goods=wine:10,tiles:10,wood:10,pottery:10')
