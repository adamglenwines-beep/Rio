AT='/home/user/wt/prod'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-prod'
LIMIT=2400
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '2400' '/tmp/claude-0/s/694582732614/scratchpad/prod/far-pics.log' 'env' 'VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json' 'xvfb-run' '-a' '-s' '-screen 0 1920x1080x24' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1920x1080' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/production_card.gd' '--look' '--parts=PICTURES' '--out=/tmp/claude-0/s/694582732614/scratchpad/prod/pics')
export QUIET='1500'
