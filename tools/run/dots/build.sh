#!/bin/bash
# V2 (25 Dec 2026): makes the dot counter (count.c) in the folder given, and prints the words that switch it on for one run of the game in the PC renderer.
#   tools/run/dots/build.sh /some/folder      then:  <the printed words> godot --rendering-driver vulkan ... ; the file $DOTS holds the counts
# tests/qa/less_painting.gd reads them itself; table.py makes a table of its log, diff.py lays pictures over one another.
H=$(cd "$(dirname "$0")" && pwd); O=${1:?folder}; mkdir -p "$O/inc/vulkan" "$O/inc/vk_video"; O=$(cd "$O" && pwd); cd "$O/inc" || exit 1
B=https://raw.githubusercontent.com/KhronosGroup/Vulkan-Headers/v1.3.290/include
for f in vulkan/vulkan.h vulkan/vulkan_core.h vulkan/vk_platform.h vulkan/vk_layer.h; do [ -s $f ] || curl -sfL -o $f $B/$f || exit 1; done
for f in $(grep -o 'vk_video/[a-z0-9_]*.h' vulkan/vulkan_core.h | sort -u) vk_video/vulkan_video_codecs_common.h; do [ -s $f ] || curl -sfL -o $f $B/$f || exit 1; done
gcc -shared -fPIC -O2 -I. -o "$O/libdots.so" "$H/count.c" || exit 1
cat > "$O/dots.json" <<J
{"file_format_version":"1.1.0","layer":{"name":"VK_LAYER_dots","type":"GLOBAL","library_path":"$O/libdots.so","api_version":"1.3.290","implementation_version":"1","description":"dots painted",
"functions":{"vkGetInstanceProcAddr":"dots_gipa","vkGetDeviceProcAddr":"dots_gdpa"}}}
J
echo "VK_ADD_LAYER_PATH=$O VK_LAYER_PATH=$O VK_INSTANCE_LAYERS=VK_LAYER_dots DOTS=$O/dots.csv"
