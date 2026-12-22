// Tileable noise fields for snow, chipped plaster, wool and running water
#include <stdio.h>
#include <math.h>
#include <stdint.h>
static float rnd(int x,int y){
 uint32_t v=0x51633e2dU*x+0x9e3779b9U*y+0x528ab193U;
 v=(v^(v>>16))*0x7feb352dU;
 v=(v^(v>>15))*0x846ca68bU;
 return (v^(v>>16))*(1./4294967296.);
}
float mix(float a,float b,float t){return a+(b-a)*t;}
float n(float x,float y,int w,int h){
 x*=w;y*=h;int i=floor(x),j=floor(y);
 x-=i;y-=j;x*=x*(3-2*x);y*=y*(3-2*y);
 i=(i+w)%w;j=(j+h)%h;int ii=(i+1)%w,jj=(j+1)%h;
 return mix(mix(rnd(i,j),rnd(ii,j),x),mix(rnd(i,jj),rnd(ii,jj),x),y);
}
float f(float x,float y,int w,int h,float persistence){
 float a=1,t=0,m=0;
 for(;w<=1024;w*=2,h*=2){t+=n(x,y,w,h)*a;m+=a;a*=persistence;}
 return (t/m-.5)*1.6+.5;
}
void put(float v){putchar((int)(255*fmin(1,fmax(v,0))));}
int main(){
 for(int j=0;j<1024;j++)for(int i=0;i<1024;i++){
 float x=i/1024.,y=j/1024.;
 float v=f(x,y,4,4,.72),r=rnd(i,j);
 put(v);put(f(x,y,64,64,.85)*.65+r*.35);
 put(f(x,y,128,8,.74)*.67+n(x,y,29,2)*.33);put(r);
 }}
