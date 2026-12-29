AT='/home/user/wt/seafast'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-seafast'
LIMIT=2400
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '2400' '/tmp/claude-0/s/694582732614/scratchpad/seafast/p1.log' 'xvfb-run' '-a' '-s' '-screen 0 1920x1080x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1280x720' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=/tmp/claude-0/s/694582732614/scratchpad/seafast/bench.gd' '--old=/tmp/claude-0/s/694582732614/scratchpad/seafast/old_water.txt' '--views=usual:60:36:75:10,close:22:36:75:10,high:120:36:75:10,out:1500:36:75:10' '--sets=old,new,new-GRID,new-FIRST,new-FLOOR,new-CAPS,new-BOATS+ORDER' '--shots=/tmp/claude-0/s/694582732614/scratchpad/seafast/shots/p1')
export QUIET='1500'
