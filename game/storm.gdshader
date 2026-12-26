shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,fog_disabled;
uniform vec3 level_light=vec3(1.);
uniform bool heartbeat=false;
uniform int entrance_lamp=-1;
uniform vec4 clearing;
uniform float time;
uniform vec3 torch_origin;
uniform vec3 torch_beam;
uniform vec4 lamps[32];
uniform vec4 energy[32];
uniform int count;
uniform float buzz=1.;
varying float opacity;
varying vec3 tint;
void vertex(){
 vec3 p=VERTEX;
 float t=time;
 float seed=VERTEX.z*13.+VERTEX.x*.71;
 // Gusts travel down the road. Slow clusters separate from fine blowing
 // powder, with individual flakes catching the light as they tumble.
 float gust=t*.79+VERTEX.z*.23;
 p.y-=t*(.53+UV2.x*1.14)-.093*cos(t*1.78+seed);
 p.x+=t*.49+.45*sin(gust)+.217*sin(t*1.86+seed);
 p.z+=.36*cos(VERTEX.x+t*.62);
 p=mod(p-CAMERA_POSITION_WORLD+vec3(12.,7.,12.),vec3(24.,14.,24.))-vec3(12.,7.,12.);
 float d=length(p);
 vec3 world=p+CAMERA_POSITION_WORLD;
 opacity=(1.-smoothstep(5.,11.8,d))*smoothstep(.48,1.81,d)*UV2.y;
 opacity*=.61+.28*cos(t*(3.74+UV2.x)+seed)+.11*sin(t*1.9+seed);
 // Fade flakes as they approach the sheltered entrance.
 if(world.x>13.35 && world.x<25. && ((world.z>27.5 && world.z<48.4) || abs(world.z+3.56)<10.93) && world.y<3.12)opacity=0.;
 vec2 edge=abs(world.xz-clearing.xy)-clearing.zw;
 opacity*=smoothstep(0.,.65,max(max(edge.x,edge.y),world.y-2.55));
 vec3 steady=vec3(0.);
 tint=vec3(.56,.679,.84);
 if(opacity>.002){
  for(int i=0;i<32;i++){
   if(i>=count)break;
   vec3 path=world-lamps[i].xyz;
   float r=dot(path,path);
   float lum=1.-r*lamps[i].w*2.35;
   if(lum>0.){
    float scale=energy[i].w==1.?buzz:1.;
    if(energy[i].w<0.)scale*=smoothstep(-.1,1.1,-path.z);
    if(energy[i].w==2.)scale*=smoothstep(-.1,1.1,path.z);
    if(energy[i].w==3. && !heartbeat){
     vec2 axis=vec2(sin(t*4.86-.116),cos(t*4.86-.116));
     scale*=.14+2.6*pow(max(0.,dot(axis,normalize(path.xz))),8.);
    }
    vec3 contribution=energy[i].rgb*scale*lum/(1.6+.23*r);
    if(i==entrance_lamp)steady=contribution;
    else tint+=contribution;
   }
  }
  if(!heartbeat)tint*=level_light;
  float strength=length(torch_beam);
  if(strength>.01){
   vec3 ray=world-torch_origin;
   vec3 axis=torch_beam/strength;
   float z=dot(ray,axis);
   if(z>.11){
    float cone=length(ray-axis*z)/(.01+z);
    float power=(1.-smoothstep(.09,.32,cone))*strength/(2.14+.24*z*z);
    tint+=vec3(.948,.975,1.)*power;
   }
  }
 }
 if(heartbeat)tint=vec3(dot(tint,vec3(.3,.55,.15)))*level_light;
 tint+=steady;
 vec3 q=mat3(VIEW_MATRIX)*p;
 vec2 drift=(mat3(VIEW_MATRIX)*vec3(.49+.355*cos(gust)+.403*cos(t*1.86+seed),-.53-UV2.x*1.14,0.)).xy;
 q.xy+=((UV-.5)-drift*(UV.y-.5)*.49)*(.008+.019*UV2.x);
 POSITION=PROJECTION_MATRIX*vec4(q,1.);
}
void fragment(){
 ALBEDO=tint;
 ALPHA=opacity*(1.-smoothstep(.057,.51,length(UV-.5)));
}
