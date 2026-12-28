AT='/home/user/wt/hours'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-hours'
LIMIT=3000
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '3000' '/tmp/claude-0/s/694582732614/scratchpad/hours/pics.log' 'xvfb-run' '-a' '-s' '-screen 0 1280x720x24' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1280x720' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/light_sliders.gd' '--out=/tmp/claude-0/s/694582732614/scratchpad/hours/pics' '--examples=high:-100/high:100/contrast:-100/contrast:100/bright:-100/bright:100/corner:-100/corner:100/morning.high:-20,morning.warm:40,morning.contrast:30,noon.high:-60,noon.warm:20,noon.contrast:40,late.high:-60,late.warm:60,late.contrast:40,late.bright:20' '--hours=7.33334,12,16.66666' '--dists=55,120' '--samples=4')
