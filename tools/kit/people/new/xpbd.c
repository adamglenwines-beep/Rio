// cloth: XPBD small steps. gcc -O3 -march=native -ffast-math -shared -fPIC
#include <stdlib.h>
#include <math.h>
#include <string.h>
typedef struct{int*head,*next;int n;float cell;}Grid;
#define HS 262144
static inline unsigned hs(int x,int y,int z){return ((unsigned)(x*73856093)^(unsigned)(y*19349663)^(unsigned)(z*83492791))&(HS-1);}
static void gbuild(Grid*g,const float*P,int n,float cell){g->cell=cell;memset(g->head,-1,HS*sizeof(int));for(int i=0;i<n;i++){unsigned h=hs((int)floorf(P[3*i]/cell),(int)floorf(P[3*i+1]/cell),(int)floorf(P[3*i+2]/cell));g->next[i]=g->head[h];g->head[h]=i;}}
// X n*3 in/out, V vel, w inverse mass (0 pinned -> follows T), pin strength soft: ps
void sim(int n,float*X,float*Vel,const float*T0,const float*T1,const float*ps,
 int ne,const int*E,const float*L,const float*C,   // edges, rest length, compliance (bends included)
 int nb,const float*B0,const float*B1,const float*BN0, // body points start/end and normals(end)
 int sub,float dt,float grav,float thick,float fric,float damp,float selfd,int nadj,const int*adjs,const int*adjl,float strainmax){
 Grid g,s;g.head=malloc(HS*4);g.next=malloc((nb+1)*4);s.head=malloc(HS*4);s.next=malloc(n*4);
 float*B=malloc(nb*12+12),*P=malloc(n*12);float h=dt/sub;int*near_=malloc(n*4);
 for(int q=0;q<sub;q++){
  float u=(q+1.f)/sub;for(int i=0;i<nb*3;i++)B[i]=B0[i]+(B1[i]-B0[i])*u;
  if(q%4==0&&nb)gbuild(&g,B,nb,.03f);
  memcpy(P,X,n*12);
  for(int i=0;i<n;i++){Vel[3*i+2]-=grav*h;for(int k=0;k<3;k++){Vel[3*i+k]*=1-damp*h;X[3*i+k]+=Vel[3*i+k]*h;}}
  for(int i=0;i<n;i++)if(ps[i]>0){float a=ps[i]>=1?1:1-powf(1-ps[i],h*60);for(int k=0;k<3;k++){float t=T0[3*i+k]+(T1[3*i+k]-T0[3*i+k])*u;X[3*i+k]+=(t-X[3*i+k])*a;}}
  for(int pass=0;pass<2;pass++)
  for(int e0=0;e0<ne;e0++){int e=(pass&1)?ne-1-e0:e0;int a=E[2*e],b=E[2*e+1];float wa=ps[a]>=1?0:1,wb=ps[b]>=1?0:1;if(wa+wb==0)continue;
   float d[3]={X[3*a]-X[3*b],X[3*a+1]-X[3*b+1],X[3*a+2]-X[3*b+2]};float l=sqrtf(d[0]*d[0]+d[1]*d[1]+d[2]*d[2])+1e-9f;
   float c=l-L[e];float al=C[e]/(h*h);if(C[e]>=0&&al<1e-3f&&c<0)al=.6f; // cloth buckles rather than resists squeeze
   float lam=-c/(wa+wb+al)/l;for(int k=0;k<3;k++){X[3*a+k]+=lam*wa*d[k];X[3*b+k]-=lam*wb*d[k];}}
  if(selfd>0&&q%3==0){gbuild(&s,X,n,selfd);
   for(int i=0;i<n;i++){int cx=floorf(X[3*i]/selfd),cy=floorf(X[3*i+1]/selfd),cz=floorf(X[3*i+2]/selfd);
    for(int x=-1;x<2;x++)for(int y=-1;y<2;y++)for(int z=-1;z<2;z++)for(int j=s.head[hs(cx+x,cy+y,cz+z)];j>=0;j=s.next[j]){if(j<=i)continue;
     float d[3]={X[3*i]-X[3*j],X[3*i+1]-X[3*j+1],X[3*i+2]-X[3*j+2]};float r=d[0]*d[0]+d[1]*d[1]+d[2]*d[2];if(r>selfd*selfd||r<1e-12f)continue;
     int skip=0;for(int k=adjs[i];k<adjs[i+1];k++)if(adjl[k]==j){skip=1;break;}if(skip)continue;
     r=sqrtf(r);float m=(selfd-r)/r*.5f;float wa=ps[i]>=1?0:1,wb=ps[j]>=1?0:1;for(int k=0;k<3;k++){X[3*i+k]+=d[k]*m*wa;X[3*j+k]-=d[k]*m*wb;}}}}
  if(nb)for(int i=0;i<n;i++){if(ps[i]>=1)continue;
   if(q%4==0){int cx=floorf(X[3*i]/.03f),cy=floorf(X[3*i+1]/.03f),cz=floorf(X[3*i+2]/.03f);float bd=.05f*.05f;int bi=-1;
    for(int x=-1;x<2;x++)for(int y=-1;y<2;y++)for(int z=-1;z<2;z++)for(int j=g.head[hs(cx+x,cy+y,cz+z)];j>=0;j=g.next[j]){float a=X[3*i]-B[3*j],b=X[3*i+1]-B[3*j+1],c=X[3*i+2]-B[3*j+2],r=a*a+b*b+c*c;if(r<bd){bd=r;bi=j;}}near_[i]=bi;}
   int j=near_[i];if(j<0)continue;const float*N=BN0+3*j;float dd=(X[3*i]-B[3*j])*N[0]+(X[3*i+1]-B[3*j+1])*N[1]+(X[3*i+2]-B[3*j+2])*N[2];
   if(dd<thick){float pu=thick-dd;for(int k=0;k<3;k++)X[3*i+k]+=N[k]*pu;
    float m[3];float md=0;for(int k=0;k<3;k++){m[k]=X[3*i+k]-P[3*i+k]-(B1[3*j+k]-B0[3*j+k])/sub;md+=m[k]*N[k];}
    for(int k=0;k<3;k++)X[3*i+k]-=(m[k]-md*N[k])*fric;}}
  for(int i=0;i<n*3;i++){Vel[i]=(X[i]-P[i])/h;}
  for(int i=0;i<n;i++){float v=sqrtf(Vel[3*i]*Vel[3*i]+Vel[3*i+1]*Vel[3*i+1]+Vel[3*i+2]*Vel[3*i+2]);if(v>4){for(int k=0;k<3;k++)Vel[3*i+k]*=4/v;}}
 }
 free(g.head);free(g.next);free(s.head);free(s.next);free(B);free(P);free(near_);
}
