#!/bin/bash
# T3-net: go.sh WORKSHOP PYTHON : the net worked out again and brought into the game (10 seconds)
cd "$(dirname "$0")"; export TARNET=$1; bash cc.sh $1 && $2 tarsim.py && $2 pack.py && cd ../../../../../godot && timeout 200 godot --headless --path . -s res://tools/bake_tar_net.gd -- --from=$1 2>&1 | tail -1
