#!/bin/bash
# chain.sh NAME V [NAME V ...] : one after the other: merge what is out, publish, stop at the first trouble
S=/tmp/claude-0/s/694582732614/scratchpad
while [ $# -gt 0 ]; do cd /home/user/Rio; git pull -q --no-rebase --no-edit; bash $S/push.sh >/dev/null 2>&1
 r=$($S/ready.sh $1 30); echo "$1 $2: $r" | cut -c1-600; echo "$r" | tail -1 | grep -q ^CLEAN || exit 1
 cd /home/user/Rio; $S/pub.sh $1 $2 > $S/$1/pub.log 2>&1; echo "$1 $2: $(tail -1 $S/$1/pub.log)"; tail -1 $S/$1/pub.log | grep -q PUBDONE || exit 1; shift 2; done; echo CHAIN DONE
