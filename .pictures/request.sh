AT='/home/user/wt/book3'
DATA='/tmp/claude-0/s/694582732614/scratchpad/xdg-book3'
LIMIT=3000
ROOTS='/tmp/claude-0/s/694582732614/scratchpad'
CMD=('bash' '/tmp/claude-0/s/694582732614/scratchpad/g.sh' '3000' '/tmp/claude-0/s/694582732614/scratchpad/book3/qd.log' 'xvfb-run' '-a' '-s' '-screen 0 1920x1080x24' 'godot' '--path' 'godot' '--audio-driver' 'Dummy' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '960x540' '--fixed-fps' '20' '--' '--play' '--plotdraw' '--askplots' '--qasave=late' '--qa=res://tests/qa/book_drawings.gd' '--parts=draw,page,print,keep,closing' '--out=/tmp/claude-0/s/694582732614/scratchpad/book3/pageq')
export QUIET='900'
