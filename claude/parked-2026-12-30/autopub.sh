#!/bin/bash
# autopub.sh NAME V CHECKFILE : wait until the whole check is done; publish only when every part of it is green
S=/tmp/claude-0/s/694582732614/scratchpad; f=$S/$1/$3
until grep -q "^ALL DONE" $f; do sleep 10; done
ok=1; grep -q "14 of 14 passed" $f || ok=0; grep -q "scripted game: Fresh start: PASS" $f || ok=0; grep -q "clean start: script errors 0, New game: 0 left over: PASS" $f || ok=0; grep -q "0 faults.*PASS" $f || ok=0; grep -Eq "rule tests: .* passed, 0 failed" $f || ok=0; grep -q "playtimes: script errors 0" $f || ok=0
[ $ok = 1 ] || { echo "$1 NOT GREEN"; cut -c1-200 $f; exit 1; }
bash $S/chain.sh $1 $2
