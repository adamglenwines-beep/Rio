AT='/home/user/wt/seafast'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-seafast'
LIMIT=2400
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '2400' '/tmp/claude-0/s/694582732614/scratchpad/seafast/c1.log' 'xvfb-run' '-a' '-s' '-screen 0 1920x1080x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '960x540' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=/tmp/claude-0/s/694582732614/scratchpad/seafast/bench.gd' '--old=/tmp/claude-0/s/694582732614/scratchpad/seafast/old_water.txt' '--looks=shallow:60:50:75:10:75:78' '--sets=new,new-allfloor,new-net,new-stones,new-march,new-shorefoam,new-shorewave,new-chop,old,plain' '--rounds=5' '--frames=1' '--pix=/tmp/claude-0/s/694582732614/scratchpad/seafast/shots/c1')
export QUIET='1500'
