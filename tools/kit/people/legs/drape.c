// drape.c: lets the trousers settle round the legs at one moment (drape.py). Lengths of cloth are held, folds are let be; nothing goes into the leg or far from where the bones have it.
// cc -O3 -march=native -shared -fPIC drape.c -o drape.so -lm
#include <math.h>
void settle(int n,float*X,int m,const int*E,const float*L,const float*pull,const float*push,const float*cp,const float*cn,const float*off,const float*goal,const float*far_,const float*down,int it){
	for(int k=0;k<it;k++){
		for(int q=0;q<m;q++){
			int e=(k&1)?m-1-q:q;float*a=X+3*E[2*e],*b=X+3*E[2*e+1];float d[3]={b[0]-a[0],b[1]-a[1],b[2]-a[2]},l=sqrtf(d[0]*d[0]+d[1]*d[1]+d[2]*d[2])+1e-9f,s=(l-L[e]);
			s*=.5f*(s>0?pull[e]:push[e])/l;for(int i=0;i<3;i++){a[i]+=d[i]*s;b[i]-=d[i]*s;}
		}
		for(int v=0;v<n;v++){
			float*x=X+3*v;for(int i=0;i<3;i++)x[i]+=down[i]*(far_[v]>.002f);
			float h=0;for(int i=0;i<3;i++)h+=(x[i]-cp[3*v+i])*cn[3*v+i];
			if(h<off[v])for(int i=0;i<3;i++)x[i]+=(off[v]-h)*cn[3*v+i];
			float d[3],l=0;for(int i=0;i<3;i++){d[i]=x[i]-goal[3*v+i];l+=d[i]*d[i];}l=sqrtf(l);
			if(l>far_[v]){float s=far_[v]/l;for(int i=0;i<3;i++)x[i]=goal[3*v+i]+d[i]*s;}
		}
	}
}
