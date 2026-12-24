import cv2,numpy as np
F=cv2.FONT_HERSHEY_DUPLEX
def lab(a,t):
    a=a.copy();(w,h),_=cv2.getTextSize(t,F,.85,1);cv2.rectangle(a,(0,a.shape[0]-h-26),(w+28,a.shape[0]),(18,18,18),-1);cv2.putText(a,t,(14,a.shape[0]-13),F,.85,(255,255,255),1,cv2.LINE_AA);return a
R=lambda d,n:cv2.imread(f'/tmp/{d}/{n}.png');g=8
def rows(L):
    H=[np.hstack([r[0],np.full((r[0].shape[0],g,3),18,np.uint8),r[1]]) for r in L];o=[]
    for i,h in enumerate(H): o+=[h]+([np.full((g,h.shape[1],3),18,np.uint8)] if i<len(H)-1 else [])
    return np.vstack(o)
c=lambda a,x,y,w,h:cv2.resize(a[y:y+h,x:x+w],(1280,int(1280*h/w)),interpolation=cv2.INTER_CUBIC)
cv2.imwrite('/home/claude/gozzo-mockup-before-and-after.jpg',rows([[lab(R('old',n),'Now'),lab(R('new',n),'New')] for n in('1-close','2-stern','7-above')]),[1,90])
cv2.imwrite('/home/claude/gozzo-mockup-crew.jpg',c(R('new','5-crew'),90,200,1060,560),[1,92])
Z=(330,60,640,380)
cv2.imwrite('/home/claude/gozzo-mockup-game-height.jpg',rows([[lab(R('old','3-middle'),'Now, 24 m away'),lab(R('new','3-middle'),'New, 24 m away')],[lab(R('old','4-usual'),'Now, 60 m away'),lab(R('new','4-usual'),'New, 60 m away')],[lab(R('old','6-far'),'Now, 140 m away'),lab(R('new','6-far'),'New, 140 m away')]]),[1,90])
