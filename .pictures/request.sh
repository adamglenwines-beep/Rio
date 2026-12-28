AT='/home/user/wt/spread'
DATA=''
LIMIT=1500
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '1500' '/tmp/claude-0/s/694582732614/scratchpad/spread/shot.log' 'env' 'XDG_DATA_HOME=/tmp/claude-0/s/694582732614/scratchpad/xdg-spread' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' '--' '--play' '--plotdraw' '--askplots' '--qa=/tmp/claude-0/s/694582732614/scratchpad/spread/shot.gd' '--qasave=late')
export QUIET='900'
