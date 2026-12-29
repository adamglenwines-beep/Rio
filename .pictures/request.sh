AT='/tmp/claude-0/s/694582732614/scratchpad/pair/old'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-pair'
LIMIT=2400
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '2400' '/tmp/claude-0/s/694582732614/scratchpad/pair/pics-old.log' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' '--fixed-fps' '20' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/pair_pics.gd' '--out=/tmp/claude-0/s/694582732614/scratchpad/pair/pics/old' '--set=late')
export QUIET='900'
