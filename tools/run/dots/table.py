#!/usr/bin/env python3
# table.py LOG : from the LP lines of less_painting.gd: per place and way the dots (thousands) of the first pass, the shadows and the colours, and the times (middle of the rounds)
import sys,re,statistics as st,collections
R=collections.OrderedDict()
for l in open(sys.argv[1],errors='replace'):
    m=re.match(r'LP (\S+) (\S+) (\d+): picture (\S+) ms, processor (\S+) ms, whole frame (\S+) ms \| (.*?) \| (.*)',l)
    if not m: continue
    p,w,r,g,c,f,d,t=m.groups()
    pre=sha=col=0; tp=ts=tc=0
    for x in d.split('; '):
        q=re.match(r'(\d+)x(\d+) c(\d+) f(\d+): (\d+)k dots (\d+)k tri (\d+) ms',x)
        if not q: continue
        W,H,cc,fm,n,tr,ms=map(int,q.groups())
        if fm in(124,126,129) and W==H: sha+=n; ts+=ms
        elif fm==130 or (fm==125): pre+=n; tp+=ms
        elif cc==3 and not col: col=n; tc=ms
    o=re.search(r'Process SSAO (\S+?),',t); s=re.search(r'Sky mean (\S+)',t) or re.search(r'Setup Sky (\S+?),',t); k=re.search(r'Painters (\d+)',t); x=re.search(r'Others (\d+)',t)
    R.setdefault((p,w),[]).append((float(g),float(c),pre,sha,col,tp,ts,tc,float(o[1]) if o else 0,float(s[1]) if s else 0,float(k[1]) if k else 0,float(x[1]) if x else 0))
print('%-10s %-8s %8s %6s | %7s %7s %7s | %6s %6s %6s %6s %6s | %8s %6s'%('place','way','pict ms','cpu','firstK','shadK','colourK','first','shad','colour','ssao','sky','painters','others'))
for (p,w),v in R.items():
    a=[st.median(x) for x in zip(*v)]
    print('%-10s %-8s %8.0f %6.1f | %7.0f %7.0f %7.0f | %6.0f %6.0f %6.0f %6.0f %6.0f | %8.0f %6.0f'%(p,w,*a))
