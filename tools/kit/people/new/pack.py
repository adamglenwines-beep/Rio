import numpy as np,cv2,sys,os
OUT='/home/claude/t/kit/people/';os.makedirs(OUT,exist_ok=True)
def g(v): return np.stack([v[...,0],v[...,2],-v[...,1]],-1)
for k in(sys.argv[1:] or ('man','woman')):
    D=np.load(k+'_frames.npz');sh=float(D['shift']) if 'shift' in D else(-.2 if k=='mule' else 0.);sq=(lambda a:a) if 'closed' in D else(lambda a:np.concatenate([a[:-1],a[:1],a[-1:]]));X=g(sq(D['X'])-[0,sh,0]);n=len(X);o=open(f'{OUT}{k}.bin','wb')
    np.array([n,2],np.int32).tofile(o);np.array([D['stride']],np.float32).tofile(o)
    FN_=sq(D['FN']);NN_=sq(D['N'])
    for T,TU,TP,N in((D['T'],D['TU'],D['TP'],NN_),(D['FT'],D['FU'],D['FP'],FN_)):
        N=g(N);c=np.c_[T.reshape(-1),np.round(TU.reshape(-1,2)*8192),np.repeat(TP,3)].astype(np.int64)
        u,first,inv=np.unique(c,axis=0,return_index=True,return_inverse=True);inv=inv.reshape(-1,3)[:,::-1]   # Godot's front is clockwise
        vid=u[:,0];uv=TU.reshape(-1,2)[first].copy();uv[:,1]=1-uv[:,1];part=u[:,3]
        np.array([len(u),inv.size],np.int32).tofile(o);uv.astype(np.float32).tofile(o);part.astype(np.float32).tofile(o);inv.astype(np.int32).tofile(o)
        for f in range(n): X[f][vid].astype(np.float32).tofile(o);N[f][vid].astype(np.float32).tofile(o)
        print(k,len(u),inv.size//3)
    a=cv2.imread(k+'_albedo.png')[:,:,:3];r=cv2.imread(k+'_rough.png')[:,:,1];nm=cv2.imread(k+'_normal.png')[:,:,:3]
    # fill the empty sheet with nearby colour so that small sizes stay clean
    m=(a.sum(2)==0).astype(np.uint8);s=a.copy();
    for _ in range(4):
        b=cv2.blur((s*(1-m)[...,None]).astype(np.float32),(25,25));w=cv2.blur((1-m).astype(np.float32),(25,25));q=(w>1e-4)&(m>0);s[q]=(b[q]/w[q][:,None]).clip(0,255);m[q]=0
    r[r==0]=220
    cv2.imwrite(OUT+k+'_c.webp',np.dstack([s,r]),[cv2.IMWRITE_WEBP_QUALITY,97]);cv2.imwrite(OUT+k+'_n.webp',nm,[cv2.IMWRITE_WEBP_QUALITY,97])
