AT='/home/user/wt/light-house'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-light-house'
LIMIT=3000
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '3000' '/tmp/claude-0/s/694582732614/scratchpad/light-house/shots3.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' '--' '--play' '--plotdraw' '--askplots' '--qa=res://tests/qa/lighthouse_shots.gd' '--out=/tmp/claude-0/s/694582732614/scratchpad/light-house/out/s3' '--qasave=late' '--only=lit_near,lit_sea,lit_far,sign,card_light')
export QUIET='1500'
