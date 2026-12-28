#!/bin/bash
# Stands in for the command `godot` where two versions are kept (K6, 28 Dec 2026): each project is run by the engine it was made for.
# project.godot says "4.7" -> Godot 4.7.2 (v1.532 and older: old against new, before pictures); anything else -> Godot 4.8.
# GODOT_USE=4.7.2 or GODOT_USE=4.8 before a command overrules that. GODOT_DIR: where the programs lie, under the names they have when downloaded.
# This is the one place to change at the next move.
NOW=4.8; WAS=4.7.2; WAS_MARK='config/features=PackedStringArray("4\.7"'
D=${GODOT_DIR:-/opt/godot}
use=$GODOT_USE
if [ -z "$use" ]; then
	use=$NOW; dir=.; prev=
	for a in "$@"; do [ "$a" = "--" ] && break; [ "$prev" = "--path" ] && dir=$a; prev=$a; done
	grep -qs "^$WAS_MARK" "$dir/project.godot" && use=$WAS
fi
exe=$D/Godot_v$use-stable_linux.x86_64
[ -x "$exe" ] || { echo "godot: there is no $exe" >&2; exit 127; }
exec "$exe" "$@"
