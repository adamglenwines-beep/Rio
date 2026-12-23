#!/bin/bash
# copies the gozzo work into the branch's folder and commits: save.sh "message"
set -e
R=/home/claude/rio-peek; D=$R/tools/kit/props/gozzo_new; W=/home/claude/w; G=/home/claude/g
mkdir -p $D/people $D/data $D/pictures
cp $G/{gozzo,gmats,bake,crew,view,export,sheets,v2,row,export_row,hands}.py $D/; cp $G/save.sh $D/
cp $W/{pose,body,scene,low,boy_build,src_anim}.py $D/people/
cp $G/gozzo_low.pkl $G/crew.pkl $D/data/; cp $W/man_low.pkl $W/boy_low.pkl $D/data/; [ -f $G/row.npz ] && cp $G/row.npz $D/data/
cp /home/claude/gd/new_gozzo.gd $D/new_gozzo.gd.txt; cp /home/claude/gd/game.patch $D/game_test.patch 2>/dev/null || true
python3 - <<'P'
import cv2,os
D='/home/claude/rio-peek/tools/kit/props/gozzo_new/data/';N='/home/claude/gd/new/'
for f in('boat_c','boat_n','boat_m','boy_c','boy_n','boy_m'): cv2.imwrite(D+f+'.webp',cv2.imread(N+f+'.png'),[cv2.IMWRITE_WEBP_QUALITY,97])
P
cp /home/claude/gozzo-mockup-*.jpg /home/claude/gozzo-rowing-clip.mp4 $D/pictures/
cd $R; git sparse-checkout add /tools/kit/props/gozzo_new/ 2>/dev/null || true; git add -A tools/kit/props/gozzo_new; git commit -q -m "$1"; du -sh $D
