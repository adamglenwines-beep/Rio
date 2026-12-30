#!/bin/bash
# push.sh : godot-v1 and main, fast-forward only; says what others pushed meanwhile
cd /home/user/Rio && git fetch -q origin godot-v1 main || exit 1
if [ -n "$(git log --oneline godot-v1..origin/godot-v1)" ]; then echo "SOMEBODY PUSHED:"; git log --oneline godot-v1..origin/godot-v1; exit 2; fi
git push origin godot-v1 2>&1 | tail -1 && git push origin godot-v1:main 2>&1 | tail -1
