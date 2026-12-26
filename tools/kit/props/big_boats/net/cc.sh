#!/bin/bash
# T3-net: cc.sh WORKSHOP : net.c -> WORKSHOP/tarnet.so (never into the repo)
gcc -O3 -march=native -ffast-math -shared -fPIC -o "$1/tarnet.so" "$(dirname "$0")/net.c" -lm
