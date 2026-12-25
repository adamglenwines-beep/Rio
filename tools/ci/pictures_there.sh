#!/bin/bash
# tools/ci/pictures_there.sh : what GitHub's machine does with one request of tools/ci/pictures.py (see .github/workflows/pictures.yml).
# The request lies in .pictures/: request.sh (AT = the folder the game had at home, DATA = its XDG_DATA_HOME, LIMIT in seconds, CMD) and files.tar
# (files from outside the repo, each at the same place as at home). What the run writes outside the repo, and new files in it, go into back/.
set -u
HERE=$PWD; BACK=$RUNNER_TEMP/back; mkdir -p "$BACK/new"
. .pictures/request.sh
sudo mkdir -p "$(dirname "$AT")"; sudo chown "$USER" "$(dirname "$AT")"
[ -e "$AT" ] || ln -s "$HERE" "$AT"
for d in $ROOTS; do sudo mkdir -p "$d"; sudo chown "$USER" "$d"; done
tar -xf .pictures/files.tar -C / --no-same-owner 2> "$BACK/tar.txt" || sudo tar -xf .pictures/files.tar -C /
export VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1)
[ -n "$DATA" ] && { mkdir -p "$DATA"; export XDG_DATA_HOME=$DATA; }
cd "$AT" || exit 1
touch "$RUNNER_TEMP/began"; sleep 1.1; t1=$(date +%s)
# the most memory used: the whole machine's, and the largest single program's
( most=0; big=0
  while sleep 2; do
    u=$(awk '/MemTotal/{t=$2}/MemAvailable/{a=$2}END{print int((t-a)/1024)}' /proc/meminfo); [ "$u" -gt "$most" ] && most=$u
    g=$(ps -eo rss= --sort=-rss | head -1); g=$((g/1024)); [ "$g" -gt "$big" ] && big=$g
    echo "MOST_MB=$most"$'\n'"LARGEST_MB=$big" > "$RUNNER_TEMP/memory.new"; mv "$RUNNER_TEMP/memory.new" "$RUNNER_TEMP/memory"
  done ) & W=$!
timeout --kill-after=30 "$LIMIT" "${CMD[@]}" > "$BACK/run.log" 2>&1; rc=$?
kill $W 2>/dev/null
t2=$(date +%s); tail -15 "$BACK/run.log"
# everything newer than the start: under the folders of the request, and in the repo's own folder (not what Godot keeps for itself)
for d in $ROOTS; do find "$d" -type f -newer "$RUNNER_TEMP/began" -not -path '*/shader_cache/*' -not -path '*/vulkan/*' -not -path '*/logs/godot*' -print0 2>/dev/null; done |
  while IFS= read -r -d '' f; do mkdir -p "$BACK/new$(dirname "$f")"; cp "$f" "$BACK/new$f"; done
( cd "$HERE" && find . -type f -newer "$RUNNER_TEMP/began" -not -path './.git/*' -not -path './godot/.godot/*' -not -path './beside/*' -not -path './.pictures/*' -print0 ) |
  while IFS= read -r -d '' f; do mkdir -p "$BACK/repo/$(dirname "$f")"; cp "$HERE/$f" "$BACK/repo/$f"; done
{ echo "RC=$rc"; echo "SET_UP_S=$((T_IMPORT-T0))"; echo "PROGRAMS_S=$((T_PROGRAMS-T0))"; echo "RAN_S=$((t2-t1))"; echo "BEGAN=$t1"; echo "ENDED=$t2"; cat "$RUNNER_TEMP/memory" 2>/dev/null
  echo "CARDLESS=\"$(dpkg-query -W -f '${Version}' mesa-vulkan-drivers)\""; echo "PROCESSOR=\"$(awk -F: '/model name/{print $2; exit}' /proc/cpuinfo | xargs) x $(nproc)\""; } | tee "$BACK/measures.txt" >> "$GITHUB_STEP_SUMMARY"
exit 0     # (a run that failed is told by RC; its log and pictures come back all the same)
