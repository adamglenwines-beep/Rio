AT='/home/user/wt/plants'
DATA='/tmp/claude-0/s/327723596098/scratchpad/xdg-plants'
LIMIT=1800
ROOTS='/tmp/claude-0/s/327723596098/scratchpad'
CMD=('bash' '/tmp/claude-0/s/327723596098/scratchpad/g.sh' '1800' '/tmp/claude-0/s/327723596098/scratchpad/t3-hoist/out/g1.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '960x540' '--fixed-fps' '12' '--' '--play' '--qa=res://tests/qa/hoist.gd' '--out=/tmp/claude-0/s/327723596098/scratchpad/t3-hoist/out/g1' '--plan=walk:-4:9:9,close:9:21:16,40m:12:14:12,150m:12:13:12,low:12:13:12,walk:208:220:12' '--stay=216')
