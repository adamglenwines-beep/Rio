AT='/home/user/wt/steps'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-steps'
LIMIT=2400
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '2400' '/tmp/claude-0/s/694582732614/scratchpad/steps/p3.log' 'xvfb-run' '-a' '-s' '-screen 0 1280x720x24' 'env' 'XDG_DATA_HOME=/tmp/claude-0/s/694582732614/scratchpad/xdg-steps' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1280x720' '--' '--play' '--plotdraw' '--askplots' '--qa=res://tests/qa/step_works_shots.gd' '--qasave=late' '--stairshots=/tmp/claude-0/s/694582732614/scratchpad/steps/p3' '--dist=8' '--kinds=pad,terrace,lane,ramp')
