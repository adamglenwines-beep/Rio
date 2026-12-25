AT='/home/user/wt/sea'
DATA='/tmp/claude-0/s/327723596098/scratchpad/xdg-sea'
LIMIT=2400
ROOTS='/tmp/claude-0/s/327723596098/scratchpad'
CMD=('bash' '/tmp/claude-0/s/327723596098/scratchpad/g.sh' '2400' '/tmp/claude-0/s/327723596098/scratchpad/v12/out/h3/run.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/sea_repairs.gd' '--out=/tmp/claude-0/s/327723596098/scratchpad/v12/out/h3' '--only=porto100,open' '--takes=old:|oldg0:gloss=0|new:|newg0:mend_gloss=0|r8:mend_rough=0.8/0.7|r8g0:mend_rough=0.8/0.7,mend_gloss=0|r8g45:mend_rough=0.8/0.7,mend_gloss=0.45|t8c:mend_true=1,mend_clear_sky=0,mend_rough=0.8/0.7|t8cg0:mend_true=1,mend_clear_sky=0,mend_rough=0.8/0.7,mend_gloss=0')
export QUIET='900'
