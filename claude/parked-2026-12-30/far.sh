#!/bin/bash
# far.sh LIMIT LOG command... : one run on a machine of GitHub's instead of here (C3, 25 Dec 05:35 UTC). Same words as pl.sh, same folders: whatever the run writes under the scratch folder or into the checkout
# comes back to the same place, and so does the log. No seat and no waiting in line. NAME= names it on GitHub's page. BESIDE=<commit or checkout> puts that version there too, as beside/godot. Start it from the root of the checkout. (98: GitHub could not be used.)
S=/tmp/claude-0/s/694582732614/scratchpad; L=$1; LOG=$2; shift 2
export PICTURES_SCRATCH=$S
python3 $S/c3/pictures.py --minutes $(( (L + 59) / 60 )) --log "$LOG.g" --name "${NAME:-$(basename "$(dirname "$LOG")") $(basename "$LOG" .log)}" ${ENVS:+$(for e in $ENVS; do printf -- '--env %s ' $e; done)} $(for e in $EXTRA; do printf -- "--take %s " $e; done) ${BESIDE:+--beside "$BESIDE"} -- bash $S/g.sh "$L" "$LOG" "$@"; rc=$?
cat "$LOG.g" 2>/dev/null | cut -c1-300 | tail -12; rm -f "$LOG.g"; exit $rc
