AT='/home/user/wt/groundfast'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-groundfast'
LIMIT=2400
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '2400' '/tmp/claude-0/s/694582732614/scratchpad/groundfast/g2.log' 'xvfb-run' '-a' '-s' '-screen 0 1920x1080x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1280x720' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=/tmp/claude-0/s/694582732614/scratchpad/groundfast/bench.gd' '--old=/tmp/claude-0/s/694582732614/scratchpad/groundfast/old' '--looks=hill22:22:36:75:10:45:-45,late60:60:45:75:17.5,night22:22:36:75:22,high:120:50:75:12,far:400:50:75:12' '--sets=old,new' '--rounds=1' '--pix=/tmp/claude-0/s/694582732614/scratchpad/groundfast/shots/g2')
export QUIET='1500'
