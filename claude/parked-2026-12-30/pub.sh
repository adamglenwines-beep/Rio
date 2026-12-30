#!/bin/bash
# pub.sh NAME V : publish from $S/NAME/pub.env (TITLE CHUNK LINE NEXT PIC JOB TRIES MODEL LESSON), handover lines from $S/NAME/hand.py
S=/tmp/claude-0/s/694582732614/scratchpad; N=$1; set -a; . $S/$N/pub.env; set +a
# no version is finished until its usage is counted: pub.env needs USAGE="agent id[,agent id]"
for a in ${USAGE//,/ }; do [ $a = main ] || [ $a = elsewhere ] || [ -f "$a" ] || [ -f /root/.claude/projects/-home-user/8009d6b6-0823-5798-a97a-e33f3283a411/subagents/agent-$a.jsonl ] || { echo "NO RECORD $a"; exit 1; }; done
[ -n "$USAGE" ] || { echo "NOTHING DONE: USAGE is missing in pub.env"; exit 1; }
$S/out2.sh wt-$N $2 "$TITLE" "$CHUNK" "$LINE" $S/readme/$N.md "$NEXT" "$PIC" "$JOB" "$TRIES" "$MODEL" "$LESSON"
cd /home/user/Rio; [ "$(git log -1 --format=%s | cut -d: -f1)" = "$2" ] || { echo NOTOUT; exit 1; }
python3 - "$S/$N" "$2" "$RUNROW" <<'P'
import sys,re
d,v,row=sys.argv[1:4]; p='claude/handover-2026-12-29-for-adam.md'; t=open(p,encoding='utf-8').read()
def part(n):
    try: return open(d+'/hand.'+n,encoding='utf-8').read().strip()+'\n'
    except FileNotFoundError: return ''
def end(t,head,s):
    return t.replace("\n"+head,s+"\n"+head,1) if s else t
t=end(t,"## 2.",part('1')); t=end(t,"## 3. Not finished",part('2')); t=end(t,"## 4.",part('3')); t=end(t,"## 6.",part('5')) if "## 6." in t else t
t=re.sub(r"so far: v[\d.]+\)","so far: "+v+")",t); open(p,'w',encoding='utf-8').write(t)
r='docs/job-log/running.md'; L=open(r,encoding='utf-8').read().split('\n'); L=[l for l in L if not (row and l.startswith('| '+row+' '))]; open(r,'w',encoding='utf-8').write('\n'.join(L))
P
python3 $S/usage.py "$2" "$CHUNK" "$MODEL" "$TRIES" "$USAGE" || { echo "USAGE NOT COUNTED"; exit 1; }
[ "$OPEN" = 1 ] && sed -i "s/^- \[x\] $2 \*\*/- [ ] **/" claude/plots-checks-and-cliffs-plan.md      # a job in several versions: its box stays open
python3 tools/run/code_index.py >/dev/null      # S1b
git commit -qam "Handover: $2

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01YJo2sjxsqjzC311DGxXPsD"; bash $S/push.sh | tail -1
for t in 1 2 3; do      # (somebody else may push in the same minute: take theirs in and push again; "done" only when GitHub has it)
  git fetch -q origin godot-v1 main; git show origin/main:godot/scripts/main.gd | grep -m1 "const VERSION" | grep -q "\"$2 " && [ -z "$(git log --oneline origin/main..godot-v1)" ] && break
  git pull -q --no-rebase --no-edit || { echo "NOTOUT: a clash"; exit 1; }; bash $S/push.sh | tail -1
done
git fetch -q origin main; git show origin/main:godot/scripts/main.gd | grep -m1 "const VERSION" | grep -q "\"$2 " || { echo "NOTOUT: not on GitHub"; exit 1; }
git worktree remove --force /home/user/wt/$N; echo PUBDONE
