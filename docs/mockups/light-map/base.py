import numpy as np, cv2
W,H=1280,720
L=lambda n:np.fromfile('/home/claude/light/'+n+'.f32',np.float32).reshape(H,W,3).astype(np.float32)
N=dict(sun=1.83770000934601,fill=0.0796400010585785,bounce=0.119000002741814,amb=0.363319993019104,ambc=np.array([.7,.68,.71],np.float32),sat=1.12,con=1.04,bri=1.0,white=5.0)
def srgb2lin(c): c=np.asarray(c,np.float32); return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def lin2srgb(c): c=np.clip(c,0,None); return np.where(c<=.0031308,c*12.92,1.055*np.power(np.maximum(c,1e-8),1/2.4)-.055)
def filmic(c,w):
    A,B,C,D,E,F=.22*4,.30*2,.10,.20,.01,.30
    f=lambda x:((x*(A*x+C*B)+D*E)/(x*(A*x+B)+D*F))-E/F
    return f(c)/f(w)
g_off=[0,.25,.75,1]; g_col=np.array([[0,.004,.022],[.236,.250,.272],[.772,.750,.722],[1,.990,.955]])
def finish(lin,sat=N['sat'],con=N['con'],bri=N['bri'],white=N['white']):
    c=lin2srgb(np.clip(filmic(np.clip(lin,0,None),white),0,1))
    c=c*bri; c=.5+(c-.5)*con; m=c.mean(-1,keepdims=True); c=m+(c-m)*sat
    c=np.clip(c,0,1)
    return np.stack([np.interp(c[...,k],g_off,g_col[:,k]) for k in range(3)],-1).astype(np.float32)
def save(n,c): cv2.imwrite('/home/claude/light/'+n,(np.clip(c,0,1)*255+.5).astype(np.uint8)[...,::-1])
