#!/bin/bash
# ready.sh NAME : merge what is out into wt/NAME; says CLEAN only when there is no clash and nothing uncommitted
cd /home/user/wt/$1 || exit 1; [ -z "$(git status -s)" ] || { echo "NOT CLEAN before"; git status -s | head; exit 1; }
git merge --no-edit godot-v1 2>&1 | grep "CONFLICT\|rror"; [ -z "$(git status -s)" ] || { git status -s | grep "^UU\|^AA"; git diff | head -${2:-80} | cut -c1-240; exit 1; }
echo CLEAN $(git log -1 --format=%h)
