#version 430 core
in vec2 coord;
out vec4 result;
uniform sampler2D scene;
uniform mat4 VIEW_MATRIX, PROJECTION_MATRIX;
uniform vec3 CAMERA_POSITION_WORLD, torch_origin, torch_beam;
uniform sampler2D depth_map;
uniform float TIME, focus, iris, exposure;
float grain(vec2 p){
 vec3 p3=fract(p.xyx*.1031);
 p3+=dot(p3,p3.yzx+33.33);
 return fract((p3.x+p3.y)*p3.z);
}
void main(){
 vec2 q=coord*2.-1.;
 vec2 px=1./vec2(textureSize(scene,0));
 float depth=texture(depth_map,coord).r;
 float inv_dist=(1.-depth)/.016+depth/180.;
 float scale=1./(1920.*px.x);
 float defocus=scale*iris*(inv_dist-1./max(.01,focus));
 float blur=min(10.*scale,abs(defocus));
 vec3 rgb=textureLod(scene,coord,0.).rgb;
 if(blur>.65){
  // Same aperture and near-edge exclusion as the game's focus pass.
  // This renderer has a conventional (non-reversed) depth buffer.
  float lod=max(0.,log2(blur)-.82);
  vec2 stepv=px*blur*.87;
  float wt=mix(1.,.11,smoothstep(.86,3.8,blur));
  vec3 accum=rgb*wt;
  float phi=2.2*fract(52.982*fract(dot(floor(gl_FragCoord.xy),vec2(.06711056,.00583715))));
  vec2 dir=vec2(cos(phi),sin(phi));
  for(int i=1;i<=23;i++){
   dir=mat2(-.73737,.67549,-.67549,-.73737)*dir;
   vec2 uv=coord+dir*stepv*sqrt((float(i)-.6)/23.);
   float z=textureLod(depth_map,uv,0.).x;
   float sample_blur=defocus+(depth-z)*(1./.016-1./180.)*iris*scale;
   float mask=defocus<0.?smoothstep(.12,.78,-sample_blur/blur):1.;
   vec3 col=textureLod(scene,uv,lod).rgb;
   float w=(1.-.40*float(i)/23.)*mask*(1.+.58*dot(col,col));
   accum+=col*w;
   wt+=w;
  }
  rgb=mix(rgb,accum/wt,smoothstep(.65,1.9,blur));
 }
 // Small-scale crease shading. Opposed samples cancel the slope of a flat plane.
 if(inv_dist>.16 && blur<2.8){
  vec2 axis=vec2(1.,0.);
  float dark=0.;
  float r=2.2;
  for(int j=0;j<7;j++){
   axis=mat2(-.73737,.67549,-.67549,-.73737)*axis;
   vec2 stepv=axis*px*scale*r;
   float x=(depth-texture(depth_map,coord-stepv).r)/(.016*inv_dist);
   float y=(depth-texture(depth_map,coord+stepv).r)/(.016*inv_dist);
   dark+=smoothstep(.00045*r,.0028*r,x+y)*(1.-smoothstep(.014*r,.04*r,max(x,y)));
   r+=1.55;
  }
  rgb*=1.-.048*dark*(1.-smoothstep(1.,2.8,blur));
 }
 vec3 bleed=textureLod(scene,coord,3.).rgb;
 vec3 wide=textureLod(scene,coord,5.).rgb;
 rgb+=max(bleed-.39,vec3(0.))*.29+max(wide-.23,vec3(0.))*.21;
 rgb*=1.08-.23*pow(dot(q,q)*.61,1.29);
 rgb=mix(vec3(dot(rgb,vec3(.29,.57,.14))),rgb,1.055);
 // Glare only as the reflector turns into the lens.
 if(length(torch_beam)>.1){
   vec4 lamp=PROJECTION_MATRIX*VIEW_MATRIX*vec4(torch_origin,1.);
   float facing=dot(normalize(CAMERA_POSITION_WORLD-torch_origin),normalize(torch_beam));
   vec2 dist=(coord-.5-.5*lamp.xy/lamp.w)*vec2(px.y/px.x,1.);
   float strength=smoothstep(.86,.99,facing)*smoothstep(.1,.45,lamp.w);
   float flare=.178*exp(-8.*length(dist))+.094*exp(-85.*abs(dist.y)-4.*abs(dist.x));
   rgb+=strength*vec3(.85,.935,1.)*flare;
 }
 rgb*=exposure;
 vec3 excess=max(rgb-.78,vec3(0.));
 rgb=min(rgb,vec3(.78))+.22*(1.-exp(-excess*4.55));
 rgb+=vec3(.009,.014,.021)*(1.-smoothstep(.0,.28,rgb.g));
 rgb+=.025*(grain(gl_FragCoord.xy+floor(TIME*24.+.5)*17.)-.5);
 result=vec4(rgb,1.);
}
