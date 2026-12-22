// PBD sack: tube grid N around, R rows; row 0 = sewn end, neck at row K, frill to R-1
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#define N 128
#define R 105
#define K 88
typedef struct{float x,y,z;}V;
static V p[R][N],q[R][N],f[R][N];
static float C=1.22f,L=1.05f;
static float rnd(){return rand()/(float)RAND_MAX-0.5f;}
static inline void dc(V*a,V*b,float r,float k){float dx=b->x-a->x,dy=b->y-a->y,dz=b->z-a->z;float d=sqrtf(dx*dx+dy*dy+dz*dz)+1e-9f;float s=0.5f*k*(d-r)/d;a->x+=dx*s;a->y+=dy*s;a->z+=dz*s;b->x-=dx*s;b->y-=dy*s;b->z-=dz*s;}
static inline void push(V*a,V*b,float r,float k){float dx=b->x-a->x,dy=b->y-a->y,dz=b->z-a->z;float d=sqrtf(dx*dx+dy*dy+dz*dz)+1e-9f;if(d<r){float s=0.5f*k*(d-r)/d;a->x+=dx*s;a->y+=dy*s;a->z+=dz*s;b->x-=dx*s;b->y-=dy*s;b->z-=dz*s;}}
int main(int c,char**v){
 srand(atoi(v[1]));float V0=atof(v[2]);float GR=atof(v[4]),NX=atof(v[5]);
 float du=C/N,dv=L/(R-1);float amp[32],ph[32];for(int i=0;i<32;i++){amp[i]=1+0.5f*rnd();}
 float neckx=K*dv*0.80f;
 #define STAR(j,s) ({float t=(j)*16.0f/N;int m=((int)t)%16;float w=0.5f-0.5f*cosf(2*M_PI*(t-(int)t));(0.017f+0.026f*amp[m]*w)*(s);})
 for(int i=0;i<R;i++)for(int j=0;j<N;j++){
  float a=2*M_PI*j/N;float u=(float)j/N; // a=0 at +y edge
  float flat=(u<0.5f)?(1-4*u):(4*u-3); // y in -1..1 on flat panel
  float y=flat*C/4,z=(u<0.5f?1:-1)*0.09f*sqrtf(fmaxf(0,1-flat*flat))*fminf(1,i/10.0f);
  float t=(float)i/K;float g=i<K?powf(fmaxf(0,(t-0.62f)/0.38f),1.3f):1; if(g>1)g=1;
  float r=STAR(j,1+(i>K?(i-K)*0.05f:0));
  V w;w.x=i*dv*(1-0.2f*g*0.9f);w.y=y*(1-g)+r*cosf(a)*g;w.z=0.16f+z*(1-g)+r*sinf(a)*g;
  if(i>K)w.x=neckx+(i-K)*dv*0.9f;
  w.x+=rnd()*0.002f;w.y+=rnd()*0.002f;if(i)w.z+=rnd()*0.002f;p[i][j]=q[i][j]=w;}
 int T=480;float dt=0.008f;
 for(int s=0;s<T;s++){
  float damp=s<330?0.985f:0.93f;
  // volume, normals (body only)
  float vol=0,zt=0;for(int i=0;i<R;i++)for(int j=0;j<N;j++)f[i][j]=(V){0,0,0};
  for(int i=0;i<K;i++)for(int j=0;j<N;j++){int k=(j+1)%N;V*a=&p[i][j],*b=&p[i][k],*d=&p[i+1][j],*e=&p[i+1][k];
   V m={e->x-a->x,e->y-a->y,e->z-a->z},n={d->x-b->x,d->y-b->y,d->z-b->z};
   V nn={0.5f*(m.y*n.z-m.z*n.y),0.5f*(m.z*n.x-m.x*n.z),0.5f*(m.x*n.y-m.y*n.x)};
   V ce={(a->x+e->x)/2,(a->y+e->y)/2,(a->z+e->z)/2};vol+=(ce.x*nn.x+ce.y*nn.y+(ce.z)*nn.z)/3;
   if(ce.z>zt)zt=ce.z;
   V*ff[4]={&f[i][j],&f[i][k],&f[i+1][j],&f[i+1][k]};for(int h=0;h<4;h++){ff[h]->x+=nn.x/4;ff[h]->y+=nn.y/4;ff[h]->z+=nn.z/4;}}
  float sg=vol<0?-1:1;vol=fabsf(vol);float ramp=fminf(1,s/200.0f);
  float pr=6000*(V0*ramp-vol)/V0;if(pr<0)pr=0;if(pr>1500)pr=1500;
  if(s%100==0||s==T-1)fprintf(stderr,"%d vol %.4f pr %.0f zt %.3f\n",s,vol,pr,zt);
  #pragma omp parallel for
  for(int i=0;i<R;i++)for(int j=0;j<N;j++){
   float P=(pr+GR*(zt-p[i][j].z)*ramp*(vol>0.8f*V0))*sg; // granular weight on the cloth
   float im=1/(0.9f*du*dv*2.0f);V fo={f[i][j].x*P*im,f[i][j].y*P*im,f[i][j].z*P*im-9.8f};
   V o=p[i][j];float vx=(o.x-q[i][j].x)*damp,vy=(o.y-q[i][j].y)*damp,vz=(o.z-q[i][j].z)*damp;
   float mx=0.006f;V n={vx+fo.x*dt*dt,vy+fo.y*dt*dt,vz+fo.z*dt*dt};float l=sqrtf(n.x*n.x+n.y*n.y+n.z*n.z);if(l>mx){n.x*=mx/l;n.y*=mx/l;n.z*=mx/l;}
   p[i][j]=(V){o.x+n.x,o.y+n.y,o.z+n.z};q[i][j]=o;}
  float dg=sqrtf(du*du+dv*dv);
  // neck centre: free to drop
  for(int it=0;it<48;it++){
   for(int ii=0;ii<R;ii++){int i=(it&1)?R-1-ii:ii;for(int jj=0;jj<N;jj++){int j=(it&2)?N-1-jj:jj;int k=(j+1)%N;if(i)dc(&p[i][j],&p[i][k],du,0.9f);else push(&p[i][j],&p[i][k],du*0.5f,0.3f),dc(&p[i][j],&p[i][k],du*0.97f,0.5f);
     if(i<R-1){dc(&p[i][j],&p[i+1][j],dv,0.9f);dc(&p[i][j],&p[i+1][k],dg,0.22f);dc(&p[i][k],&p[i+1][j],dg,0.22f);}
     push(&p[i][j],&p[i][(j+4)%N],3.5f*du,0.10f);if(i<R-4)push(&p[i][j],&p[i+4][j],3.5f*dv,0.10f);}}
   // sewn end: top & bottom panel share the seam
   for(int j=1;j<N/2;j++){V*a=&p[0][j],*b=&p[0][N-j];V m={(a->x+b->x)/2,(a->y+b->y)/2,(a->z+b->z)/2};*a=*b=m;}
   // neck tie
   V ce={0,0,0};for(int j=0;j<N;j++){ce.x+=p[K][j].x/N;ce.y+=p[K][j].y/N;ce.z+=p[K][j].z/N;}
   float sx=0,sy=0;for(int j=0;j<=N/2;j++){sx+=p[0][j].x/(N/2+1);sy+=p[0][j].y/(N/2+1);}
   for(int j=0;j<N;j++){p[0][j].y-=0.5f*sy;}
   {int h=N/2;for(int j=0;j<=h/2;j++){int o=h-j;float mx=(p[0][j].x+p[0][o].x)/2;p[0][j].x+=(mx-p[0][j].x)*.2f;p[0][o].x+=(mx-p[0][o].x)*.2f;}for(int j=h+1;j<N;j++)p[0][j]=p[0][N-j];}
   ce.y*=0.8f;ce.x+=(sx+NX-ce.x)*0.3f;if(ce.z<0.075f)ce.z=0.075f;
   for(int d=-1;d<=1;d++)for(int j=0;j<N;j++){float a=2*M_PI*j/N,r=STAR(j,1+0.12f*abs(d));V*w=&p[K+d][j];float k=d?0.5f:1;
     w->y+=(ce.y+r*cosf(a)-w->y)*k;w->z+=(ce.z+r*sinf(a)-w->z)*k;w->x+=(ce.x+d*dv*0.9f-w->x)*k;}
   for(int i=0;i<R;i++)for(int j=0;j<N;j++)if(p[i][j].z<0.0f){p[i][j].z=0;float mu=0.3f;p[i][j].x+=(q[i][j].x-p[i][j].x)*mu;p[i][j].y+=(q[i][j].y-p[i][j].y)*mu;}
  }}
 FILE*o=fopen(v[3],"wb");fwrite(p,sizeof p,1,o);fclose(o);
 float lo[3]={9,9,9},hi[3]={-9,-9,-9};for(int i=0;i<R;i++)for(int j=0;j<N;j++){float*w=(float*)&p[i][j];for(int k=0;k<3;k++){if(w[k]<lo[k])lo[k]=w[k];if(w[k]>hi[k])hi[k]=w[k];}}
 printf("size %.3f %.3f %.3f\n",hi[0]-lo[0],hi[1]-lo[1],hi[2]-lo[2]);}
