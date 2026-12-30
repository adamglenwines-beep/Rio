AT='/home/claude/rio'
DATA='/tmp/S/data'
LIMIT=2700
ROOTS='/tmp/S'
CMD=('xvfb-run' '-a' '-s' '-screen 0 1600x900x24' 'godot' '--path' 'godot' '--rendering-method' 'forward_plus' '--rendering-driver' 'vulkan' '--resolution' '1600x900' '--audio-driver' 'Dummy' '--' '--play' '--plotdraw' '--askplots' '--qasave=town250' '--qa=res://tests/qa/place_help.gd' '--parts=LOOKS' '--seen' '--out=/tmp/S/pics')
