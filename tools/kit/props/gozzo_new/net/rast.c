// a very small triangle painter for looking at the movement fast: flat light, depth buffer. gcc -O3 -march=native -ffast-math -shared -fPIC
#include <math.h>
#include <stdlib.h>
// P: points in camera space (x right, y down, z depth; already scaled to pixels, z>0), T: triangles, C: colour per triangle, shade per triangle
void tris(int W,int H,float*Z,unsigned char*I,int nt,const int*T,const float*P,const float*C){
 for(int t=0;t<nt;t++){const float*a=P+3*T[3*t],*b=P+3*T[3*t+1],*c=P+3*T[3*t+2];if(a[2]<.05f||b[2]<.05f||c[2]<.05f)continue;
  float A=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);if(fabsf(A)<1e-6f)continue;float iA=1/A;
  int x0=floorf(fminf(a[0],fminf(b[0],c[0]))),x1=ceilf(fmaxf(a[0],fmaxf(b[0],c[0]))),y0=floorf(fminf(a[1],fminf(b[1],c[1]))),y1=ceilf(fmaxf(a[1],fmaxf(b[1],c[1])));
  if(x0<0)x0=0;if(y0<0)y0=0;if(x1>W-1)x1=W-1;if(y1>H-1)y1=H-1;float al=C[4*t+3];
  for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float px=x+.5f,py=y+.5f;
   float w0=((b[0]-px)*(c[1]-py)-(b[1]-py)*(c[0]-px))*iA,w1=((c[0]-px)*(a[1]-py)-(c[1]-py)*(a[0]-px))*iA,w2=1-w0-w1;if(w0<0||w1<0||w2<0)continue;
   float z=1/(w0/a[2]+w1/b[2]+w2/c[2]);int i=y*W+x;if(z>=Z[i])continue;if(al>=1)Z[i]=z;for(int k=0;k<3;k++)I[3*i+k]=I[3*i+k]*(1-al)+C[4*t+k]*al;}}
}
// thick lines
void lines(int W,int H,float*Z,unsigned char*I,int nl,const int*L,const float*P,const float*C,float r){
 for(int t=0;t<nl;t++){const float*a=P+3*L[2*t],*b=P+3*L[2*t+1];if(a[2]<.05f||b[2]<.05f)continue;float d=hypotf(b[0]-a[0],b[1]-a[1]);int n=d+1;if(n>4000)continue;
  for(int i=0;i<=n;i++){float u=(float)i/n,x=a[0]+(b[0]-a[0])*u,y=a[1]+(b[1]-a[1])*u,z=a[2]+(b[2]-a[2])*u-.004f;
   for(int yy=floorf(y-r+.5f);yy<=y+r-.5f;yy++)for(int xx=floorf(x-r+.5f);xx<=x+r-.5f;xx++){if(xx<0||yy<0||xx>=W||yy>=H)continue;int j=yy*W+xx;if(z<Z[j]){Z[j]=z;for(int k=0;k<3;k++)I[3*j+k]=C[3*t+k];}}}}
}
