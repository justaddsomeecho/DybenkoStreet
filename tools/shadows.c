// Orthogonal cube faces in a 12 x 16 tile atlas. Forward distance is
// interpolated using its reciprocal, quantized in quarter millimetres.
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <math.h>
#define N 384
#define W (12*N)
#define H (16*N)
typedef struct {float x,y,z;} V;
typedef struct {V p;float invrange;} Lamp;
static Lamp light[32];
static uint16_t zbuf[H][W];
static V sub(V a,V b){return (V){a.x-b.x,a.y-b.y,a.z-b.z};}
static V interp(V a,V b,float t){return(V){a.x+t*(b.x-a.x),a.y+t*(b.y-a.y),a.z+t*(b.z-a.z)};}
static V rotate(V a,int face){
 switch(face/2){
 case 0:return(V){a.z,a.y,face%2?-a.x:a.x};
 case 1:return(V){a.x,a.z,face%2?-a.y:a.y};
 default:return(V){a.x,a.y,face%2?-a.z:a.z};
 }
}
static V proj(V a){return (V){(.5f+.5f*a.x/a.z)*N,(.5f+.5f*a.y/a.z)*N,1.f/a.z};}
static void triangle(int tile,V a,V b,V c){
 a=proj(a);b=proj(b);c=proj(c);
 int left=fmaxf(0,floorf(fminf(a.x,fminf(b.x,c.x)))),right=fminf(N-1,ceilf(fmaxf(a.x,fmaxf(b.x,c.x))));
 int top=fmaxf(0,floorf(fminf(a.y,fminf(b.y,c.y)))),bottom=fminf(N-1,ceilf(fmaxf(a.y,fmaxf(b.y,c.y))));
 V u=sub(b,a),v=sub(c,a);
 float denom=u.x*v.y-v.x*u.y;
 if(fabsf(denom)<.00001f)return;
 float inv=1.f/denom;
 int ox=(tile%12)*N,oy=(tile/12)*N;
 for(int y=top;y<=bottom;y++)for(int x=left;x<=right;x++){
  float s=x+.5f-a.x,t=y+.5f-a.y;
  float l=(s*v.y-t*v.x)*inv,m=(t*u.x-s*u.y)*inv;
  if(l<0||m<0||l+m>1.00001f)continue;
  float d=4000.f/(a.z+u.z*l+v.z*m);
  if(d<zbuf[oy+y][ox+x])zbuf[oy+y][ox+x]=d;
 }
}
static void face(int tile,V a,V b,V c){
 if(a.z<.07f && b.z<.07f && c.z<.07f)return;
 if((a.x>a.z&&b.x>b.z&&c.x>c.z)||(a.x<-a.z&&b.x<-b.z&&c.x<-c.z)||
 (a.y>a.z&&b.y>b.z&&c.y>c.z)||(a.y<-a.z&&b.y<-b.z&&c.y<-c.z))return;
 V in[3]={a,b,c},out[6];int k=0;
 for(int i=0;i<3;i++){
  V p=in[i],q=in[(i+1)%3];
  if(p.z>=.07f)out[k++]=p;
  if((p.z>=.07f)!=(q.z>=.07f))out[k++]=interp(p,q,(.07f-p.z)/(q.z-p.z));
 }
 for(int i=2;i<k;i++)triangle(tile,out[0],out[i-1],out[i]);
}
static float axis(float a,float b,float c){
 float d=fmaxf(0,fmaxf(fminf(a,fminf(b,c)),-fmaxf(a,fmaxf(b,c))));
 return d*d;
}
int main(){
 FILE *f=fopen("tools/scene.bin","rb");
 if(!f)return 1;
 if(fread(light,sizeof(Lamp),32,f)!=32)return 2;
 for(int y=0;y<H;y++)for(int x=0;x<W;x++)zbuf[y][x]=65535;
 int nv,ni;
 while(fread(&nv,4,1,f)&&nv){
  if(!fread(&ni,4,1,f))return 3;
  V *v=malloc(nv*sizeof(V));int *idx=malloc(ni*4);
  if(fread(v,sizeof(V),nv,f)!=nv||fread(idx,4,ni,f)!=ni)return 4;
  for(int j=0;j<32&&light[j].invrange>0;j++){
   float rad=1.f/light[j].invrange;
   V o=light[j].p;
   for(int i=0;i<ni;i+=3){
    V a=sub(v[idx[i]],o),b=sub(v[idx[i+1]],o),c=sub(v[idx[i+2]],o);
    if(axis(a.x,b.x,c.x)+axis(a.y,b.y,c.y)+axis(a.z,b.z,c.z)>rad)continue;
    for(int k=0;k<6;k++)face(j*6+k,rotate(a,k),rotate(b,k),rotate(c,k));
   }
  }
  free(v);free(idx);
 }
 fclose(f);
 f=fopen("tools/depth.bin","wb");
 fwrite(zbuf,sizeof(zbuf),1,f);
 fclose(f);
}
