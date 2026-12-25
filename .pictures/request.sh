AT='/home/user/wt/sea'
DATA='/tmp/claude-0/s/327723596098/scratchpad/xdg-sea'
LIMIT=2400
ROOTS='/tmp/claude-0/s/327723596098/scratchpad'
CMD=('bash' '/tmp/claude-0/s/327723596098/scratchpad/g.sh' '2400' '/tmp/claude-0/s/327723596098/scratchpad/v12/out/r4b/run.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/sea_repairs.gd' '--out=/tmp/claude-0/s/327723596098/scratchpad/v12/out/r4b' '--only=shade,portolow,calalow,calaeve,portonight,calanight,po60,ea,caopp' '--takes=new:|old:' '--view=po60,92,-74,150,-10,60,17' '--view=ea,92,-74,90,-12,50,7' '--view=caopp,78,78,280,-30,80,17')
export QUIET='900'
