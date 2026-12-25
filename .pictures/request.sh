AT='/home/user/wt/plants'
DATA='/tmp/claude-0/s/327723596098/scratchpad/xdg-plants'
LIMIT=1800
ROOTS='/tmp/claude-0/s/327723596098/scratchpad'
CMD=('bash' '/tmp/claude-0/s/327723596098/scratchpad/g.sh' '1800' '/tmp/claude-0/s/327723596098/scratchpad/t3-hoist/judge2/out/dayo.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '960x540' '--fixed-fps' '12' '--' '--play' '--qa=res://tests/qa/hoist.gd' '--out=/tmp/claude-0/s/327723596098/scratchpad/t3-hoist/judge2/out/dayo' '--plan=low:2:5:12,40m:2:5:12,150m:2:5:12,close:2:5:12' '--goods=wood:20,wine:20' '--nohoist')
