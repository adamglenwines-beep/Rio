AT='/home/user/wt/groundfast'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-groundfast'
LIMIT=2400
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '2400' '/tmp/claude-0/s/694582732614/scratchpad/groundfast/p1.log' 'xvfb-run' '-a' '-s' '-screen 0 1920x1080x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1280x720' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=/tmp/claude-0/s/694582732614/scratchpad/groundfast/bench.gd' '--old=/tmp/claude-0/s/694582732614/scratchpad/groundfast/old' '--looks=sq12:12:36:auto:10,sq22:22:36:auto:10,lane22:22:36:75:10:95:-28,usual:60:36:75:10,late60:60:30:75:17.5,night22:22:36:auto:22' '--sets=old,new,old' '--pix=/tmp/claude-0/s/694582732614/scratchpad/groundfast/shots/p1' '--rounds=2')
export QUIET='1500'
