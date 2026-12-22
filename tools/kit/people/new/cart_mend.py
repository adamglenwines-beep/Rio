"""one hem of the baked cover missed its paint in places: mend it from the other hem, and fill the small holes"""
import pickle,numpy as np,cv2
L=pickle.load(open('cart_low.pkl','rb'))['L'];g=[q for q in L if q['name']=='cover'][0];uv=np.asarray(g['uv'])
I={c:cv2.imread(f'cart_{c}0.png') for c in('albedo','normal','rough')};R=I['albedo'].shape[0];x0,x1=max(0,int(uv[:,0].min()*R)-8),int(uv[:,0].max()*R)+9;y0,y1=int((1-uv[:,1].max())*R)-8,int((1-uv[:,1].min())*R)+9;h=int((y1-y0)*.062)
hole=None
for c,i in I.items():
    s=i[y0:y1,x0:x1].copy();b=s[-h:][::-1].copy()
    if c=='normal': b[...,1]=255-b[...,1]
    f=10;s[:h-f]=b[:h-f];a=np.linspace(1,0,f)[:,None,None];s[h-f:h]=(b[h-f:h]*a+s[h-f:h]*(1-a)).astype(np.uint8)
    if hole is None: hole=cv2.dilate((s.sum(2)==0).astype(np.uint8),np.ones((5,5)))
    s=cv2.inpaint(s,hole,5,cv2.INPAINT_TELEA) if c!='normal' else s;i[y0:y1,x0:x1]=s;cv2.imwrite(f'cart_{c}.png',i)
print('mended',int(hole.sum()))
