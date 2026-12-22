"""which parts of the two baked pictures shine at night: panes, curtains, fanlights, shop glass, lamp panes"""
import sys,os;sys.path.insert(0,'/home/claude/w');os.chdir('/home/claude/w')
import bpy,cv2,numpy as np
def run(blend,name,objs):
    c=cv2.imread('tex/%s_c.jpg'%name).astype(np.float32)/255;H=c.shape[0];b,g,r=c[...,0],c[...,1],c[...,2];lum=c.mean(-1);E=np.zeros((H,H),np.float32)
    with bpy.data.libraries.load(os.path.abspath(blend)) as (x,z):z.objects=list(objs)
    for o in z.objects:
        kind=objs[o.name.split('.')[0]];u=o.data.uv_layers[0].data;M=np.zeros((H,H),np.uint8);ys=[p.center.y for p in o.data.polygons]
        for p in o.data.polygons:
            if kind=='win' and not(p.normal.y<-.9 and p.center.y>max(ys)-.01):continue      # only the sunk panes
            cv2.fillPoly(M,[np.array([[u[l].uv[0]*H,(1-u[l].uv[1])*H] for l in p.loop_indices],np.int32)],255)
        M=M>0;blue=(b>r*1.12)&(lum<.62)
        if kind=='win':E[M&blue]=.55;E[M&~blue]=(.40*lum)[M&~blue]
        if kind=='fan':E[M&blue&(b-r>.03)]=.45
        if kind=='shop':q=M&(r>b*1.55)&(r-b>.05);E[q]=np.clip(.25+1.1*lum,0,.85)[q]
        if kind=='lamp':q=M&(r>.55)&(r>b*1.25);E[q]=1.
    E=cv2.GaussianBlur(E,(0,0),.8);cv2.imwrite('tex/%s_e.jpg'%name,(E**(1/2.2)*255).astype(np.uint8),[1,88]);print(name,(E>.1).mean())
run('hk/house.blend','HouseParts',dict(Win='win',WinTall='win',Door='fan'))
run('hk/house2.blend','HouseParts2',dict(SmallWin='win',ArchDoor='fan',PlankDoor='fan',Shop='shop',Lamp='lamp'))
