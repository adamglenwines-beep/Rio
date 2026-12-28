#!/bin/bash
# build.sh GODOT_CPP [linux] [windows]: the library for the game, into godot/bin (which git does not keep). GODOT_CPP = a copy of
# github.com/godotengine/godot-cpp; each platform's half of it is built there first (about a minute, once). Windows is made here too, with mingw-w64.
set -e
here=$(cd "$(dirname "$0")" && pwd); cpp=$(cd "$1" && pwd); shift; out=$here/../../godot/bin; mkdir -p "$out"
for p in ${@:-linux}; do
  ( cd "$cpp"; ls bin/libgodot-cpp.$p.template_release.x86_64.a > /dev/null 2>&1 || scons platform=$p target=template_release api_version=4.7 build_profile="$here/profile.json" use_mingw=yes -j3 )
  flags="-std=c++17 -O2 -ffp-contract=off -fno-fast-math -fPIC -shared -fvisibility=hidden -DNDEBUG -I$cpp/include -I$cpp/gen/include -I$cpp/gdextension"
  if [ $p = windows ]; then x86_64-w64-mingw32-g++-posix $flags "$here"/*.cpp "$cpp/bin/libgodot-cpp.$p.template_release.x86_64.a" -static -s -o "$out/rio_ways.windows.dll"
  else g++ $flags "$here"/*.cpp "$cpp/bin/libgodot-cpp.$p.template_release.x86_64.a" -s -o "$out/librio_ways.linux.so"; fi
done
cp "$here/rio_ways.gdextension" "$out/"; ls -la "$out"
