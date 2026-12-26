AT='/home/user/wt/sea'
DATA='/tmp/claude-0/s/327723596098/scratchpad/xdg-sea'
LIMIT=2400
ROOTS='/tmp/claude-0/s/327723596098/scratchpad'
CMD=('bash' '/tmp/claude-0/s/327723596098/scratchpad/g.sh' '2400' '/tmp/claude-0/s/327723596098/scratchpad/v13/out/f-porto40-oldwaves/run.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '960x540' '--fixed-fps' '12' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/sea_repairs.gd' '--out=/tmp/claude-0/s/327723596098/scratchpad/v13/out/f-porto40-oldwaves' '--row=96' '--only=porto40' '--view=openhi,170,60,250,-40,110,12' '--takes=oldwaves:')
export QUIET='900'
