#!/usr/bin/env python3
# diff.py FOLDER wayA wayB : how far the pictures of two ways lie apart, in levels of 255 (mean, share of dots more than 1, 2, 4, 8 levels, the 99.9th of a hundred..., the most)
import sys,glob,os,numpy as np
from PIL import Image
d,a,b=sys.argv[1:4]
for f in sorted(glob.glob(f'{d}/*-{a}.png'),key=lambda f:(f.split('p')[-1],len(f),f)):
    g=f[:-len(a)-4]+b+'.png'
    if not os.path.exists(g): continue
    x=np.asarray(Image.open(f).convert('RGB')).astype(int); y=np.asarray(Image.open(g).convert('RGB')).astype(int)
    e=np.abs(x-y).max(2)
    print('%-12s mean %.3f  over1 %.2f%% over2 %.2f%% over4 %.2f%% over8 %.3f%%  p99 %d p99.9 %d most %d  brightness %+.3f'%(os.path.basename(f)[:-len(a)-5],np.abs(x-y).mean(),*(100*(e>k).mean() for k in (1,2,4,8)),np.percentile(e,99),np.percentile(e,99.9),e.max(),(y-x).mean()))
