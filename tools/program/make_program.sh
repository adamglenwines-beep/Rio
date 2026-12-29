#!/bin/bash
# EXE1: makes Borgo as a program of its own, from the version in this checkout. Run from the repo root, with Godot 4.8 on the path (GODOT=...).
#   tools/program/make_program.sh             the Windows program, in program/Borgo/
#   tools/program/make_program.sh linux       the same for Linux, in program/Borgo-linux/
#   tools/program/make_program.sh tests       for Linux with the tests in it, to try the exported game (then: program/Borgo-tests/Borgo.x86_64 -- --play --qa=...)
#   ZIP=1 ...                                 and packed into one file, program/Borgo-<version>-windows.zip
# On Adam's own PC make-borgo.cmd does the same (tools/program/make_program.ps1). On GitHub: .github/workflows/program.yml.
# The program is never kept in the repo (.gitignore). It uses the very same saves as the run from the editor: the folder is called after
# config/name in godot/project.godot, so that name must stay as it is. The scripts go in as they are (script_export_mode=0): the marks of
# kept_ways.gd are taken from their words.
set -e
what=${1:-windows}
GODOT=${GODOT:-godot}
case $what in
  windows) preset=Windows; dir=Borgo; exe=Borgo.exe; tpl=windows;;
  linux) preset=Linux; dir=Borgo-linux; exe=Borgo.x86_64; tpl=linux;;
  tests) preset="Linux with the tests"; dir=Borgo-tests; exe=Borgo.x86_64; tpl=linux;;
  *) echo "make_program.sh: windows, linux or tests?"; exit 2;;
esac
[ -f godot/project.godot ] || { echo "make_program.sh: run it from the root of the repo"; exit 2; }
version=$(sed -n 's/^const VERSION := "\(v[0-9.]*\).*/\1/p' godot/scripts/main.gd)
[ -n "$version" ] || { echo "make_program.sh: no VERSION in godot/scripts/main.gd"; exit 2; }
python3 tools/program/template.py $tpl "${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.8.stable"
if [ -z "$NO_IMPORT" ]; then echo "Godot prepares its pictures and models"; "$GODOT" --headless --path godot --import > /dev/null 2>&1; fi
out=program/$dir
rm -rf "$out"; mkdir -p "$out"
log=$(mktemp)
if ! "$GODOT" --headless --path godot --export-release "$preset" "../$out/$exe" > "$log" 2>&1 || grep -q "^ERROR\|^SCRIPT ERROR" "$log" || [ ! -s "$out/$exe" ]; then
  grep -A2 "ERROR" "$log" | head -20; echo "make_program.sh: the export did not work"; exit 1
fi
rm -f "$log"
python3 tools/program/check_pack.py "$out/Borgo.pck" godot
# what goes along: the read-me, and the licences and credits
sed "s/VERSION/$version/" tools/program/read-me.txt | sed 's/\r$//; s/$/\r/' > "$out/READ ME.txt"
mkdir -p "$out/licences"
cp tools/program/licences/* godot/licences/*.txt "$out/licences/"
cp CREDITS.md "$out/licences/Borgo-credits.txt"; cp ASSETS.md "$out/licences/Borgo-pictures-and-models.txt"; cp godot/sounds/licences.txt "$out/licences/Borgo-sounds.txt"
cat godot/music/*.licence.txt > "$out/licences/Borgo-music.txt"
du -sm "$out" | awk -v v="$version" '{print v ": " $1 " MB in " $2}'
if [ -n "$ZIP" ]; then
  z=Borgo-$version-$tpl.zip
  rm -f "program/$z"
  (cd program && python3 -c "
import shutil, sys, os, zipfile
with zipfile.ZipFile(sys.argv[1], 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for r, _, fs in os.walk(sys.argv[2]):
        for f in sorted(fs):
            z.write(os.path.join(r, f))
" "$z" "$dir")
  ls -l "program/$z" | awk '{printf "%s: %d MB\n", $NF, $5 / 1048576}'
fi
