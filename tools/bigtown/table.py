# table.py LOG... : what the logs of measure.gd say, side by side (tag -> numbers); several runs of one save: all values
import re,sys,collections
D=collections.defaultdict(lambda: collections.defaultdict(list))
for f in sys.argv[1:]:
    for l in open(f,errors='replace'):
        m=re.match(r'MS (\S+?)(?:\.\d)? (.*)',l)
        if not m or m[1]=='.': continue
        t,r=m[1],m[2]
        if x:=re.match(r'loaded: (\d+) ms.*; (\d+) MB',r): D[t]['load s'].append(int(x[1])//1000); D[t]['MB'].append(int(x[2]))
        if x:=re.match(r'town: (.*)',r): D[t]['families'].append(sum(int(n) for n in re.findall(r'\d+ (\d+) fam',x[1])))
        if x:=re.match(r'houses (\d+), nodes (\d+)',r): D[t]['houses'].append(int(x[1])); D[t]['nodes'].append(int(x[2]))
        if x:=re.match(r'(1x first|10x|1x after 10x): (\d+) pictures in (\d+) s, computing ([\d.]+) s; a usual one ([\d.]+) ms, 1 in 10 over ([\d.]+), 1 in 100 over ([\d.]+), longest (\d+)',r):
            for k,v in zip(('usual','1in10','1in100','longest'),(x[5],x[6],x[7],x[8])): D[t][x[1]+' '+k].append(float(v))
        if x:=re.match(r'(1x first|10x|1x after 10x):\s+over 250 ms: (\d+)',r): D[t][x[1]+' over250'].append(int(x[2]))
        if x:=re.match(r'(1x first|10x|1x after 10x):\s+part (.*?)\s{2,}(\d+) ms\s+[\d.]+%\s+([\d.]+) ms a picture',r):
            D[t][x[1]+' | '+x[2]].append(float(x[4])); 
            if x[1]=='10x': D[t]['day s | '+x[2]].append(int(x[3])/1000)
        if x:=re.match(r'1x after 10x: a usual picture in each 5 seconds: (.*)',r): D[t]['1x settled (last 15 s)'].append(sorted(float(v) for v in x[1].split()[-3:])[1])
        if x:=re.match(r'saving: gathering (\d+) ms, writing down (\d+) ms, (\d+) kB',r): D[t]['save ms'].append(int(x[1])+int(x[2])); D[t]['save kB'].append(int(x[3]))
ts=list(D); ks=[]
for t in ts:
    for k in D[t]:
        if k not in ks: ks.append(k)
print('%-44s'%''+''.join('%-22s'%t for t in ts))
for k in ks: print('%-44s'%k+''.join('%-22s'%' '.join('%g'%v for v in D[t].get(k,[])) for t in ts))
