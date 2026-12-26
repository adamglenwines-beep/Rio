AT='/home/user/wt/haul'
DATA='/tmp/claude-0/s/327723596098/scratchpad/xdg-k-legs'
LIMIT=3000
ROOTS='/tmp/claude-0/s/327723596098/scratchpad'
CMD=('bash' '/tmp/claude-0/s/327723596098/scratchpad/g.sh' '3000' '/tmp/claude-0/s/327723596098/scratchpad/k-legs/speed.log' 'bash' '/tmp/claude-0/s/327723596098/scratchpad/turns.sh' '5' 'Bones speed: bones' 'env' 'VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json' 'xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'HERE' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '960x540' '-s' 'res://tests/qa/bones_speed.gd' '--' '--men=40' '--rounds=4')
