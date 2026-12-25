/* T3-net (25 Dec 2026): the tartana's net worked out thread by thread, in the boat's own frame (metres, x to port, y up, z to the bow, the water at 0).
   A grid of NU x NV knots: along it from the after wing's end (i = 0) over the bag in the middle to the fore wing's end; across it from the corks (j = 0)
   down to the leads. What is inside the rail follows the men's hands (path()); what is outside is free: weight, water, lines, the hull.
   cc.sh builds it; tarsim.py says what happens when and keeps the result. */
#include <math.h>
#include <string.h>
#define FAST 3.7   /* metres a second */
#define OPENS .0012   /* how hard the net in the water keeps from folding up */
#define ROUND .9   /* and how far it opens at least */
#define NU 73
#define NV 13
#define N (NU*NV)
typedef double D;
static D X[N][3],V[N][3],Pp[N][3],W[N];
static D LEN,RAIL[3],DECK,HANDZ[2];                     /* half the length; the rail where the net goes over; the deck; where the two men stand (after, fore) */
static D cl(D x,D a,D b){return x<a?a:x>b?b:x;}
static D ss(D a,D b,D x){x=cl((x-a)/(b-a),0,1);return x*x*(3-2*x);}
static D arc(int i){return fabs(i-(NU-1)/2.)/((NU-1)/2.)*LEN;}          /* metres from the middle of the bag */
static D wide(D s){return 1.9+2.3*exp(-s*s/1.6);}                        /* how deep the net is there: wings 1.9 m, the bag 4.2 */
static D half(D y,D z){D q=1-pow(fabs(z)/5.3,2.6);if(q<=0)return -1;D h=1.60*pow(q,.62);return y<0?h*(1-.45*cl(y*y/1.1,0,1)):h;}
/* where the net is at d metres inside the rail (less than nothing: still hanging outside), k: which man, all: how much of it lies inside */
static void path(D d,int k,int i,int j,D s,D all,D bag,D*o){
  D v=j/(D)(NV-1)-.5,a=v*9+s*5.,r=.026+.17*bag*exp(-s*s/.35),z=HANDZ[k]+(-1.55-HANDZ[k])*exp(-s*s/.5),y,x,b=ss(.95,1.9,d);
  if(d<0){D e=-d;D q=cl(e/.18,0,1);x=RAIL[0]+.20*q+.06*cl(e-.2,0,1);y=RAIL[1]+.03*sin(q*3.14)-cl(e-.10,0,9)*.98;r=.03+.10*cl(e,0,1.5)+.17*bag*exp(-s*s/.35);}
  else{D e=d<.75?d:.75;x=RAIL[0]-.797*e;y=RAIL[1]+.604*e;if(d>.75){D f=d-.75;x-=.30*(1-exp(-f*3));y-=f*1.05;}}
  D c1=cos(a)*r,s1=sin(a)*r;o[0]=x+c1*.6;o[1]=y+s1*.8+(d>0?r*.5:0);o[2]=z+s1*.6+c1*.5;
  if(b>0){                                               /* the heap: each piece keeps its place, what came last lies on top */
    D g=s*4.1+k*1.7,hx=.62+.30*sin(g*1.3)*(1-.25*sin(s*2.1))+v*.42*cos(g*2.3+j*.4),hz=-1.55+(k?.34:-.34)+.42*cos(g)+v*.40*sin(g*1.9+1.);
    D up=(all-d)/(LEN+1.),e=pow((hx-.62)/.62,2)+pow((hz+1.55)/1.05,2);
    D hy=DECK+.03+.36*cl(1-.75*e,0.05,1)*pow(cl(up,0,1),.7)+.03*sin(s*13+j*1.9);
    o[0]+=(hx-o[0])*b;o[1]+=(hy-o[1])*b;o[2]+=(hz-o[2])*b;}
}
static void hold(int a,int b,D rest,D k,int only){D d[3],l=0,w=W[a]+W[b];if(w<=0)return;for(int c=0;c<3;c++){d[c]=X[a][c]-X[b][c];l+=d[c]*d[c];}l=sqrt(l)+1e-9;if(only&&l<rest)return;
  D q=k*(l-rest)/l/w;for(int c=0;c<3;c++){X[a][c]-=q*W[a]*d[c];X[b][c]+=q*W[b]*d[c];}}
/* try 2 (26 Dec): the middle of the net while the two men have the bag by its neck: nk = where the after and the fore man's hands are, on = 0 .. 1 how much it follows them.
   From the hands it hangs down to its place in the heap */
#define HANGS 1.5
static const D*NK,*ON;
static void held(int i,int j,D s,int k,D*o){
  D w=ON[k];if(w<=0||s>=HANGS)return;D m=cl((i-(NU-1)/2)/4.+.5,0,1),e=ss(.36,HANGS,s),a=j*2.4+i,r=.03+.03*e;
  for(int c=0;c<3;c++){D n=NK[c]*(1-m)+NK[3+c]*m,t=n+(o[c]-n)*e+r*(c==0?cos(a):c==1?.6*sin(a*1.7)-(s>.36?0:.05)-.5*e*(1-e):sin(a));if(c==1&&t<DECK+.05)t=DECK+.05;o[c]+=(t-o[c])*w;}
}
void setup(D len,const D*rail,D deck,D z0,D z1){LEN=len;memcpy(RAIL,rail,24);DECK=deck;HANDZ[0]=z0;HANDZ[1]=z1;memset(V,0,sizeof V);
  for(int i=0;i<NU;i++)for(int j=0;j<NV;j++){D s=arc(i);int k=i>(NU-1)/2;path(s+.9,k,i,j,s,LEN+.9,0,X[i*NV+j]);}}
/* one step of dt seconds. h[2]: metres of each half that are out (less than nothing: all is in and the bag comes on). tip[2][3], line: the poles' ends and the
   length of the lines tied to the wings; flow: how fast the water goes by to port (the boat drifts away from its net); bag: how much fish is in it (0 to 1);
   let: 1 = the men have let go of the wings' ends, which hang on the lines alone */
void step(D dt,D t,const D*h,const D*tip,D line,D flow,D bag,D let,const D*nk,const D*on){NK=nk;ON=on;
  for(int i=0;i<NU;i++){D s=arc(i);int k=i>(NU-1)/2;for(int j=0;j<NV;j++){int n=i*NV+j;D*x=X[n],*v=V[n];memcpy(Pp[n],x,24);D d=s-h[k];
    if(i==(NU-1)/2)d=s-.5*(h[0]+h[1]);
    if((d>=0||(on[k]>0&&s<HANGS))&&!(let>.02&&s>LEN-.5)){D o[3];W[n]=0;path(d>=0?d:0,k,i,j,s,LEN-h[k],bag,o);held(i,j,s,k,o);D m=2.6*dt,l=0;for(int c=0;c<3;c++)l+=(o[c]-x[c])*(o[c]-x[c]);l=sqrt(l)+1e-9;D q=l>m?m/l:1;   /* never faster than so many metres a second */
      for(int c=0;c<3;c++)x[c]+=(o[c]-x[c])*q;continue;}
    W[n]=j==NV-1?.5:1;D wet=ss(.04,-.04,x[1]);
    D fl[3]={flow*(1-.35*cl(-x[1]/2.5,0,1))+.03*sin(x[2]*1.1+t*.5),0,.04*sin(x[0]*.9-t*.4+x[2]*.5)};
    D sink=j==0?.0:(j==NV-1?-.75:-.30-.16*sin(i*.37)*sin(j*.9));          /* how fast it goes down by itself */
    D g=wet>0?3.0:1.1;                                             /* the water holds it, the air hardly */
    if(wet>.5){for(int c=0;c<3;c++){D to=c==1?sink:fl[c];v[c]+=(to-v[c])*(1-exp(-g*dt*(c==1?1.6:1.)));}
      if(j==0)v[1]+=(-x[1]*14)*dt*4;}
    else{v[1]-=9.8*dt;D q=exp(-g*dt);v[0]*=q;v[1]*=q;v[2]*=q;if(j==0&&x[1]<.03)v[1]+=9.8*dt;}
    for(int c=0;c<3;c++)x[c]+=v[c]*dt;
    D near=(1-let)*(1-cl(-d/1.1,0,1));if(near>0){D o[3];path(d,k,i,j,s,LEN-h[k],bag,o);D q=1-exp(-14*near*near*near*dt),l=0;for(int c=0;c<3;c++)l+=(o[c]-x[c])*(o[c]-x[c]);l=sqrt(l)*q;if(l>2.2*dt)q*=2.2*dt/l;for(int c=0;c<3;c++)x[c]+=(o[c]-x[c])*q;}
  }}
  D du=2*LEN/(NU-1),open_=.006;
  for(int it=0;it<10;it++){
    for(int p=0;p<2;p++)for(int i=p;i+1<NU;i+=2)for(int j=0;j<NV;j++){int a=i*NV+j,b=a+NV;hold(a,b,du,.95,1);
      if(X[a][1]<0&&X[b][1]<0&&W[a]>0&&W[b]>0){D q=0;for(int c=0;c<3;c++)q+=(X[a][c]-X[b][c])*(X[a][c]-X[b][c]);if(q<.64*du*du)hold(a,b,.8*du,open_,0);}}   /* in the water it opens by itself, slowly */
    for(int g=6;g<=18;g+=6)for(int i=0;i+g<NU;i++)for(int j=0;j<NV;j++){int a=i*NV+j,b=a+g*NV;if(X[a][1]<.05&&X[b][1]<.05&&W[a]>0&&W[b]>0){       /* and it does not fold up: a round belly, no point */
      D q=0;for(int c=0;c<3;c+=2)q+=(X[a][c]-X[b][c])*(X[a][c]-X[b][c]);D want=ROUND*g*du;if(q<want*want)hold(a,b,want,OPENS,0);}}
    for(int i=0;i<NU;i++){D r=wide(arc(i))/(NV-1);for(int j=0;j+1<NV;j++)hold(i*NV+j,i*NV+j+1,r,.9,1);}
    for(int k=0;k<2;k++)for(int j=0;j<NV;j+=NV-1){int n=(k?NU-1:0)*NV+j;if(W[n]<=0)continue;D d[3],l=0;for(int c=0;c<3;c++){d[c]=X[n][c]-tip[k*3+c];l+=d[c]*d[c];}l=sqrt(l);D L=line+(j?1.1:0);if(l>L)for(int c=0;c<3;c++)X[n][c]-=d[c]*(1-L/l);}
    for(int n=0;n<N;n++)if(W[n]>0){D*x=X[n];if(x[1]<RAIL[1]+.02&&x[1]>-1.3){D q=half(x[1],x[2]);if(q>0&&x[0]<q+.05)x[0]=q+.05;}}
  }
  for(int n=0;n<N;n++){D l=0;for(int c=0;c<3;c++)l+=(X[n][c]-Pp[n][c])*(X[n][c]-Pp[n][c]);l=sqrt(l);if(l>FAST*dt)for(int c=0;c<3;c++)X[n][c]=Pp[n][c]+(X[n][c]-Pp[n][c])*FAST*dt/l;}   /* no knot faster than this */
  for(int n=0;n<N;n++)for(int c=0;c<3;c++)V[n][c]=cl((X[n][c]-Pp[n][c])/dt,-3,3);
}
void get(D*o){memcpy(o,X,sizeof X);}
