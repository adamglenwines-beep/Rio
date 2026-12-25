"""Does the net, a thread at a time, go through the seat he works behind; does his leg; and through the crate's walls and the child. Seconds and how many."""
import shop,sys,pickle,numpy as np
Z=np.load(shop.S+'net.npz');X=Z['X'].astype(float);NR,NS,NL=int(Z['NR']),int(Z['NS']),int(Z['NL']);N=NR*NS
P=pickle.load(open(shop.S+'poses.pkl','rb'));M=P['X'].astype(float)
import os
if 'dressed' in sys.argv: M=np.load(shop.S+'dressed.npz')['X'].astype(float)
nd=lambda i,j:i*NS+j%NS
E=np.array([(nd(i,j),nd(i+1,j)) for i in range(NR-1) for j in range(NS)]+[(nd(i,j),nd(i,j+1)) for i in range(NR) for j in range(NS)]+[(N+k,N+k+1) for k in range(NL-1)])
lo,hi=np.array([-1.05,-.07,.37]),np.array([1.05,.20,.41])
def box(a,b,lo,hi):                                  # which pieces a-b pass through the box
    d=b-a;d=np.where(abs(d)<1e-9,1e-9,d);t0=(lo-a)/d;t1=(hi-a)/d;n=np.minimum(t0,t1).max(1);f=np.maximum(t0,t1).min(1);return (n<f)&(f>0)&(n<1)
def runs(L,nm):
    L=np.array(L);b=np.where(L>0)[0]
    print(nm,'most',L.max(),'frames',len(b),['%.2f-%.2f:%d'%(r[0]/24,r[-1]/24,L[r].max()) for r in np.split(b,np.where(np.diff(b)>2)[0]+1) if len(r)])
s=.003
runs([box(x[E[:,0]],x[E[:,1]],lo+s,hi-s).sum() for x in X],'threads through the seat')
def mid(x):                                          # clean through the board, not only round its edge
    a,b=x[E[:,0]],x[E[:,1]];u=(.39-a[:,2])/np.where(abs(b[:,2]-a[:,2])<1e-9,1e-9,b[:,2]-a[:,2]);q=a+(b-a)*u[:,None];return ((u>0)&(u<1)&(q[:,1]>-.04)&(q[:,1]<.17)&(abs(q[:,0])<1.05)).sum()
runs([mid(x) for x in X],'threads clean through the seat')
runs([((m>lo+.004)&(m<hi-.004)).all(1).sum() for m in M],'his points in the seat')
for f in []:
    m=M[f];q=m[(m[:,2]>.35)&(m[:,2]<.43)]
    if f/24>1.5 and f/24<34: print('%.1f: legs at the height of the seat from y %.3f'%(f/24,q[:,1].min()),end=' | ')
print()
