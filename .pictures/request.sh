AT='/home/user/wt/plants'
DATA='/tmp/claude-0/s/327723596098/scratchpad/xdg-k-quay'
LIMIT=1500
ROOTS='/tmp/claude-0/s/327723596098/scratchpad'
CMD=('bash' '/tmp/claude-0/s/327723596098/scratchpad/g.sh' '1500' '/tmp/claude-0/s/327723596098/scratchpad/k-quay/old2.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' '--' '--play' '--plotdraw' '--askplots' '--qasave=kq-curve' '--qa=res://tests/qa/quay_stones.gd' '--out=/tmp/claude-0/s/327723596098/scratchpad/k-quay/old2' '--old' '--at=0.1,0.3,0.5,0.75,1' '--views=low')
