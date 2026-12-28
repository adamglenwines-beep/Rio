
import json,sys
from PIL import Image,ImageDraw
o=json.load(open('plan_%s.json'%sys.argv[1])); K=5
box={'capraia':(20,-175,110,100),'palmaria':(-60,-96,80,0),'gorgona':(-10,-20,120,90),'giannutri':(-70,-100,70,-20)}
ims=[]
for n,ox,oz in o['isles']:
    if n not in box: continue
    if len(sys.argv)>2 and n not in sys.argv[2:]: continue
    x0,z0,x1,z1=box[n]; b=Image.open('map_%s.png'%n).convert('RGB'); hw={'capraia':192,'palmaria':96,'gorgona':132,'giannutri':120}[n]
    im=b.crop([int((v+hw)*2.6) for v in (x0,z0,x1,z1)]).resize(((x1-x0)*K,(z1-z0)*K)); d=ImageDraw.Draw(im)
    f=lambda q:((q[0]-ox-x0)*K,(q[1]-oz-z0)*K)
    for l in o['lanes']: d.line([f(q) for q in l],fill=(90,60,40),width=int(2.6*K))
    for p,k in o['services']:
        if len(p)>2: d.polygon([f(q) for q in p],fill=(120,150,255) if k not in('fountain','piazzetta') else (240,240,240),outline=(0,0,120)); d.text(f(p[0]),k[:7],fill=(0,0,90))
    for p,l,u in o['houses']: d.polygon([f(q) for q in p],fill=[0,(255,230,180),(255,200,120),(255,150,80),(240,90,60),(200,30,60)][l],outline=(60,0,0))
    for x,z,w in o.get('free',[]):
        c=(0,255,0) if w=='' else (255,0,255) if 'X' in w else (0,0,0) if 'W' in w else (255,255,0) if 'L' in w else (0,0,255) if 'S' in w else None
        if c: q=f((x,z)); d.rectangle([q[0]-2,q[1]-2,q[0]+2,q[1]+2],fill=c)
    ims.append(im)
W=sum(i.size[0] for i in ims); H=max(i.size[1] for i in ims); r=Image.new('RGB',(W,H)); x=0
for i in ims: r.paste(i,(x,0)); x+=i.size[0]
r.save('planpic.png'); print(r.size)
