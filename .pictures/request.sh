AT='/home/user/wt/house'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-house'
LIMIT=2400
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '2400' '/tmp/claude-0/s/694582732614/scratchpad/house/far-pics.log' 'env' 'VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json' 'xvfb-run' '-a' '-s' '-screen 0 1920x1080x24' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1920x1080' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/house_card.gd' '--look' '--parts=PICTURES' '--out=/tmp/claude-0/s/694582732614/scratchpad/house/pics')
export QUIET='1500'
