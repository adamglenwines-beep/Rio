// The round net and its line: small-step position solver. gcc -O3 -march=native -ffast-math -shared -fPIC net.c -o net.so -lm
#include <stdlib.h>
#include <math.h>
#include <string.h>
#define HS 131072
static inline unsigned hs(int x,int y,int z){return ((unsigned)(x*73856093)^(unsigned)(y*19349663)^(unsigned)(z*83492791))&(HS-1);}
typedef struct{int*head,*next;float cell;}Grid;
static void gb(Grid*g,const float*P,int n,float c){g->cell=c;memset(g->head,-1,HS*4);for(int i=0;i<n;i++){unsigned h=hs((int)floorf(P[3*i]/c),(int)floorf(P[3*i+1]/c),(int)floorf(P[3*i+2]/c));g->next[i]=g->head[h];g->head[h]=i;}}
// the side of the boat he works over (+x): what is outside comes in over the rail only, and the other way round. out: 1 = that knot is outside
static float hx(float z){static const float Z[]={-.55f,-.45f,-.35f,-.2f,-.1f,0,.2f,.4f,.53f},H[]={0,.28f,.52f,.73f,.86f,.95f,1.04f,1.09f,1.105f};if(z<=Z[0])return -9;for(int i=1;i<9;i++)if(z<Z[i]){float u=(z-Z[i-1])/(Z[i]-Z[i-1]);return H[i-1]+u*(H[i]-H[i-1]);}return H[8];}
#define RAIL .535f
static void side(float*x,int*out){if(fabsf(x[1])>2.f)return;float h=hx(x[2]);
 if(x[2]>RAIL-.03f){if(x[0]>1.10f)*out=1;else if(x[0]<1.02f)*out=0;}
 if(*out){float a=h+.012f-x[0],b=RAIL+.012f-x[2];if(a>0&&b>0){if(b<a)x[2]+=b;else x[0]+=a;}}
 else{float a=x[0]-(h-.075f),b=RAIL+.012f-x[2];if(a>0&&b>0&&x[2]>-.3f){if(b<a)x[2]+=b;else x[0]-=a;}}}
// the seat he works behind: a plank, thin enough to be passed in a jerk, so it is kept as a box; what comes from above stays above
static int plank_(float*x,const float*p,const float m){if(fabsf(x[0])>1.05f)return 0;float a=x[1]-(-.07f-m),b=(.20f+m)-x[1],c=x[2]-(.37f-m),d=(.41f+m)-x[2];if(a<=0||b<=0||c<=0||d<=0)return 0;
 if(p[2]>=.41f+m-1e-4f)x[2]+=d;else if(p[1]<=-.07f-m+1e-4f)x[1]-=a;else if(p[1]>=.20f+m-1e-4f)x[1]+=b;else if(p[2]<=.37f-m+1e-4f)x[2]-=c;else if(d<a&&d<b)x[2]+=d;else if(a<b)x[1]-=a;else x[1]+=b;return 1;}
static int plank(float*x,const float*p){return plank_(x,p,.020f);}
// a contact stops what comes, it does not throw it back: nearly all of the push is taken into the old place too
#define KEEP .92f
static float railY=.40f;void set_rail(float y){railY=y;}
// what crosses the rail lies on it: no thread or piece of line goes through the wood. a, b: its two ends
static void over_rail(float*a,float*b,float*pa,float*pb,float wa,float wb,int line){
 if(fabsf(a[1])>2.f||fabsf(b[1])>2.f)return;float lo=a[0]<b[0]?a[0]:b[0],hi=a[0]<b[0]?b[0]:a[0];if(lo>1.12f||hi<.90f||(a[2]>RAIL+.03f&&b[2]>RAIL+.03f)||(a[2]<.0f&&b[2]<.0f))return;
 for(int k=0;k<6;k++){float u=.0833f+.1667f*k,x=a[0]*(1-u)+b[0]*u,z=a[2]*(1-u)+b[2]*u,h=hx(z),d=RAIL+.016f-z,o=h+.010f-x;if(d<=0||o<=0||x<h-.070f)continue;       // in the wood
  float w=(1-u)*(1-u)+u*u;if(o<.022f&&o<d){float s=o/w*.7f;a[0]+=s*(1-u)*wa;b[0]+=s*u*wb;pa[0]+=s*(1-u)*wa*KEEP;pb[0]+=s*u*wb*KEEP;continue;}                          // just under its skin: out again
  float s=d/w*.6f;a[2]+=s*(1-u)*wa;b[2]+=s*u*wb;pa[2]+=s*(1-u)*wa*KEEP;pb[2]+=s*u*wb*KEEP;
  if(line){float g=(railY-(a[1]*(1-u)+b[1]*u))*.10f;a[1]+=g*wa;b[1]+=g*wb;pa[1]+=g*wa*KEEP;pb[1]+=g*wb*KEEP;}}}
// his oars lie along the boat, one on each side (the other is the mirror): H0..2 the handle's end, H3..5 which way it runs. No thread goes through one: it is draped over it, or lies beside it
static float OR[6],ORR=0;void set_oar(const float*o,float r){memcpy(OR,o,24);ORR=r;}
static void over_oar(float*a,float*b,float*pa,float*pb,float wa,float wb){if(ORR<=0||wa+wb==0)return;float s=(a[0]+b[0])<0?-1.f:1.f;
 if((a[2]>.62f&&b[2]>.62f)||(a[2]<.2f&&b[2]<.2f)||(s*a[0]<.40f&&s*b[0]<.40f)||(s*a[0]>.78f&&s*b[0]>.78f)||(a[1]>OR[1]+.02f&&b[1]>OR[1]+.02f))return;
 for(int k=0;k<5;k++){float u=.1f+.2f*k,q[3];for(int c=0;c<3;c++)q[c]=a[c]*(1-u)+b[c]*u;float t=(q[1]-OR[1])/OR[4];if(t<-.01f||t>3.8f)continue;
  float dx=q[0]-s*(OR[0]+OR[3]*t),dz=q[2]-(OR[2]+OR[5]*t),r=sqrtf(dx*dx+dz*dz)+1e-6f;if(r>=ORR)continue;float w=(1-u)*(1-u)*wa+u*u*wb+1e-6f,g=(ORR-r)/r*.8f/w;if(g>.05f/r)g=.05f/r;
  a[0]+=dx*g*(1-u)*wa;a[2]+=dz*g*(1-u)*wa;b[0]+=dx*g*u*wb;b[2]+=dz*g*u*wb;pa[0]+=dx*g*(1-u)*wa*KEEP;pa[2]+=dz*g*(1-u)*wa*KEEP;pb[0]+=dx*g*u*wb*KEEP;pb[2]+=dz*g*u*wb*KEEP;}}
static const float*SD;static int sx,sy,sz;static float ox,oy,oz,sc;
static float sdf(const float*p,float*g){float x=(p[0]-ox)/sc,y=(p[1]-oy)/sc,z=(p[2]-oz)/sc;int i=floorf(x),j=floorf(y),k=floorf(z);if(i<0||j<0||k<0||i>=sx-1||j>=sy-1||k>=sz-1)return 9;x-=i;y-=j;z-=k;
#define A(a,b,c) SD[((i+a)*sy+(j+b))*sz+(k+c)]
 float a00=A(0,0,0)*(1-z)+A(0,0,1)*z,a01=A(0,1,0)*(1-z)+A(0,1,1)*z,a10=A(1,0,0)*(1-z)+A(1,0,1)*z,a11=A(1,1,0)*(1-z)+A(1,1,1)*z;
 float b0=a00*(1-y)+a01*y,b1=a10*(1-y)+a11*y;g[0]=(b1-b0)/sc;g[1]=((a01-a00)*(1-x)+(a11-a10)*x)/sc;
 float z0=(A(0,0,0)*(1-y)+A(0,1,0)*y)*(1-x)+(A(1,0,0)*(1-y)+A(1,1,0)*y)*x,z1=(A(0,0,1)*(1-y)+A(0,1,1)*y)*(1-x)+(A(1,0,1)*(1-y)+A(1,1,1)*y)*x;g[2]=(z1-z0)/sc;
 float l=sqrtf(g[0]*g[0]+g[1]*g[1]+g[2]*g[2])+1e-6f;g[0]/=l;g[1]/=l;g[2]/=l;return b0*(1-x)+b1*x;}
void sim(int n,float*X,float*Vel,const float*w,const float*T0,const float*T1,const float*ps,
 int ne,const int*E,const float*L,const float*C,const int*kind,        // kind 0 = keeps its length, 1 = only never longer
 int nb,const float*B0,const float*B1,const float*BN,float bthick,
 const float*sd,const int*dim,const float*org,float cell,float sthick,
  int nr,int ns,const float*bag,const float*cap,                                        // rows of the net: how far from the row's middle a knot may be
 int sub,float dt,const float*air,float selfd,const int*tag,float fric,const float*sinkv,float waterdrag,int*out){
 Grid g,s;g.head=malloc(HS*4);g.next=malloc((nb+1)*4);s.head=malloc(HS*4);s.next=malloc(n*4);SD=sd;sx=dim[0];sy=dim[1];sz=dim[2];ox=org[0];oy=org[1];oz=org[2];sc=cell;
 float*B=malloc(nb*12+12),*P=malloc(n*12);int*near_=malloc(n*4);float h=dt/sub;
 for(int i=0;i<n;i++)near_[i]=-1;
 for(int q=0;q<sub;q++){float u=(q+1.f)/sub;
  for(int i=0;i<nb*3;i++)B[i]=B0[i]+(B1[i]-B0[i])*u;
  if(nb&&q%4==0)gb(&g,B,nb,.04f);
  memcpy(P,X,n*12);
  for(int i=0;i<n;i++){float*v=Vel+3*i;float sp=sqrtf(v[0]*v[0]+v[1]*v[1]+v[2]*v[2]);
   if(X[3*i+2]<0&&X[3*i]>.9f){float k=1-expf(-waterdrag*h);v[0]-=v[0]*k;v[1]-=v[1]*k;v[2]+=(-sinkv[i]-v[2])*k;}
   else{v[2]-=9.8f*h;float k=1/(1+air[i]*sp*h);for(int c=0;c<3;c++)v[c]*=k*(1-(tag[i]>=0&&X[3*i]<1.12f&&X[3*i+2]<1.5f?2.2f:.25f)*h);}
   sp=sqrtf(v[0]*v[0]+v[1]*v[1]+v[2]*v[2]);if(sp>14)for(int c=0;c<3;c++)v[c]*=14/sp;
   for(int c=0;c<3;c++)X[3*i+c]+=v[c]*h;}
  for(int i=0;i<n;i++)if(ps[i]>0){float a=ps[i]>=1?1:1-powf(1-ps[i],h*60);for(int k=0;k<3;k++){float t=T0[3*i+k]+(T1[3*i+k]-T0[3*i+k])*u;X[3*i+k]+=(t-X[3*i+k])*a;}}
  for(int pass=0;pass<3;pass++)for(int e0=0;e0<ne;e0++){int e=(pass&1)?ne-1-e0:e0,a=E[2*e],b=E[2*e+1];float wa=ps[a]>=1?0:w[a],wb=ps[b]>=1?0:w[b];if(wa+wb==0)continue;
   float d[3]={X[3*a]-X[3*b],X[3*a+1]-X[3*b+1],X[3*a+2]-X[3*b+2]};float l=sqrtf(d[0]*d[0]+d[1]*d[1]+d[2]*d[2])+1e-9f,c=l-L[e];if(kind[e]==1&&c<0)continue;if(kind[e]==2&&c>0)continue;
   float lam=-c/(wa+wb+C[e]/(h*h))/l;for(int k=0;k<3;k++){X[3*a+k]+=lam*wa*d[k];X[3*b+k]-=lam*wb*d[k];}}
  for(int r=0;r<nr;r++)if(cap[r]>0&&cap[r]<9){float m[3]={0,0,0};for(int j=0;j<ns;j++)for(int k=0;k<3;k++)m[k]+=X[3*(r*ns+j)+k];for(int k=0;k<3;k++)m[k]/=ns;
   for(int j=0;j<ns;j++){int i=r*ns+j;if(ps[i]>=1)continue;float d[3]={X[3*i]-m[0],X[3*i+1]-m[1],X[3*i+2]-m[2]};float l=sqrtf(d[0]*d[0]+d[1]*d[1]+d[2]*d[2])+1e-9f;float lo=bag[r]*(.62f+.38f*sinf(j*.7854f+r*.35f)*sinf(j*.2356f+1.f));if(l<lo){float f=(lo-l)/l*.05f;X[3*i]+=d[0]*f;X[3*i+1]+=d[1]*f;}
    if(l>cap[r]){float f=(l-cap[r])/l*.08f;for(int k=0;k<3;k++)X[3*i+k]-=d[k]*f;}}}
  if(selfd>0&&q%3==0){gb(&s,X,n,selfd);for(int i=0;i<n;i++){int cx=floorf(X[3*i]/selfd),cy=floorf(X[3*i+1]/selfd),cz=floorf(X[3*i+2]/selfd);int nn=0;
    for(int x=-1;x<2;x++)for(int y=-1;y<2;y++)for(int z=-1;z<2;z++)for(int j=s.head[hs(cx+x,cy+y,cz+z)];j>=0&&nn<40;j=s.next[j]){if(j<=i)continue;
     float d[3]={X[3*i]-X[3*j],X[3*i+1]-X[3*j+1],X[3*i+2]-X[3*j+2]},r=d[0]*d[0]+d[1]*d[1]+d[2]*d[2];if(r>selfd*selfd||r<1e-12f)continue;nn++;
     if(tag[i]>=0&&tag[j]>=0){int ri=i/ns,rj=j/ns,ci=i%ns,cj=j%ns,dc=abs(ci-cj);dc=dc>ns/2?ns-dc:dc;if(abs(ri-rj)<2&&dc<3)continue;}else if(abs(i-j)<3)continue;
     r=sqrtf(r);float m=(selfd-r)/r*.18f;float wa=ps[i]>=1?0:1,wb=ps[j]>=1?0:1;for(int k=0;k<3;k++){X[3*i+k]+=d[k]*m*wa;X[3*j+k]-=d[k]*m*wb;}}}}
  for(int i=0;i<n;i++){if(ps[i]>=1)continue;
   if(nb&&q%4==0){int cx=floorf(X[3*i]/.04f),cy=floorf(X[3*i+1]/.04f),cz=floorf(X[3*i+2]/.04f);float bd=.06f*.06f;int bi=-1;
    for(int x=-1;x<2;x++)for(int y=-1;y<2;y++)for(int z=-1;z<2;z++)for(int j=g.head[hs(cx+x,cy+y,cz+z)];j>=0;j=g.next[j]){float a=X[3*i]-B[3*j],b=X[3*i+1]-B[3*j+1],c=X[3*i+2]-B[3*j+2],r=a*a+b*b+c*c;if(r<bd){bd=r;bi=j;}}near_[i]=bi;}
   int j=near_[i];if(nb&&j>=0){const float*N=BN+3*j;float dd=(X[3*i]-B[3*j])*N[0]+(X[3*i+1]-B[3*j+1])*N[1]+(X[3*i+2]-B[3*j+2])*N[2];
    if(dd<bthick&&dd>-.07f){float pu=bthick-dd;for(int k=0;k<3;k++)X[3*i+k]+=N[k]*pu;float m[3],md=0;for(int k=0;k<3;k++){m[k]=X[3*i+k]-P[3*i+k]-(B1[3*j+k]-B0[3*j+k])/sub;md+=m[k]*N[k];}for(int k=0;k<3;k++)X[3*i+k]-=(m[k]-md*N[k])*fric;}}
   float N[3],d=sdf(X+3*i,N);if(d<sthick){float pu=sthick-d;for(int k=0;k<3;k++){X[3*i+k]+=N[k]*pu;P[3*i+k]+=N[k]*pu*KEEP;}float m[3],md=0;for(int k=0;k<3;k++){m[k]=X[3*i+k]-P[3*i+k];md+=m[k]*N[k];}for(int k=0;k<3;k++)X[3*i+k]-=(m[k]-md*N[k])*fric;}
   {float o[3]={X[3*i],X[3*i+1],X[3*i+2]};if(plank(X+3*i,P+3*i)){for(int k=0;k<3;k++)P[3*i+k]+=(X[3*i+k]-o[k])*KEEP;for(int k=0;k<2;k++)X[3*i+k]-=(X[3*i+k]-P[3*i+k])*.35f;}}
   if(X[3*i]>.3f&&X[3*i]<1.4f){float z0=X[3*i+2],x0=X[3*i];side(X+3*i,out+i);if(X[3*i+2]>z0)P[3*i+2]+=(X[3*i+2]-z0)*KEEP;P[3*i]+=(X[3*i]-x0)*KEEP;if(X[3*i+2]>z0)X[3*i+1]-=(X[3*i+1]-P[3*i+1])*.85f;}else if(X[3*i]>=1.4f)out[i]=1;}
  // the threads between the knots go round the edges of the seat too
  for(int e=0;e<ne;e++)if(kind[e]==1){int a=E[2*e],b=E[2*e+1];float za=X[3*a+2],zb=X[3*b+2];if((za>.47f&&zb>.47f)||(za<.31f&&zb<.31f)||fabsf(X[3*a])>1.2f)continue;float ya=X[3*a+1],yb=X[3*b+1];if((ya>.24f&&yb>.24f)||(ya<-.11f&&yb<-.11f))continue;
   for(int k=1;k<4;k++){float u=k*.25f,q[3],r[3],o[3];for(int c=0;c<3;c++){o[c]=q[c]=X[3*a+c]*(1-u)+X[3*b+c]*u;r[c]=P[3*a+c]*(1-u)+P[3*b+c]*u;}
    if(plank_(q,r,.012f)){float s=1/((1-u)*(1-u)+u*u);float wa=ps[a]>=1?0:1,wb=ps[b]>=1?0:1;for(int c=0;c<3;c++){float g=(q[c]-o[c])*s*.8f;X[3*a+c]+=g*(1-u)*wa;X[3*b+c]+=g*u*wb;P[3*a+c]+=g*(1-u)*wa*KEEP;P[3*b+c]+=g*u*wb*KEEP;}}}}
  for(int i=0;i<n;i++)if(tag[i]>=0&&sinkv[i]<.05f&&X[3*i]>1.2f&&X[3*i+2]<-.012f){float g=(-.012f-X[3*i+2])*.25f;X[3*i+2]+=g;P[3*i+2]+=g*KEEP;}          // lies on the water
  for(int e=0;e<ne;e++)if(kind[e]<2){int a=E[2*e],b=E[2*e+1];over_rail(X+3*a,X+3*b,P+3*a,P+3*b,ps[a]>=1?0:1,ps[b]>=1?0:1,tag[a]<0&&tag[b]<0);over_oar(X+3*a,X+3*b,P+3*a,P+3*b,ps[a]>=1?0:1,ps[b]>=1?0:1);}
  for(int i=0;i<3*n;i++)Vel[i]=(X[i]-P[i])/h;
 }
 free(g.head);free(g.next);free(s.head);free(s.next);free(B);free(P);free(near_);
}
