shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform float clock;
void fragment(){
 vec2 p=(UV-.5)*vec2(3.,2.);
 float r=length(p);
 vec2 q=p*(8.+.8*(16.65-clock));
 q+=vec2(.24*sin(q.y*1.42+clock),.25*cos(q.x*1.02+clock*.74));
 q+=texture(field,p*.5+clock*.007).rg*.044;
 vec3 color=vec3(.11,.35,.19)*(.65+.4*texture(field,p*.8).a);
 for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){
  vec2 id=floor(q)+vec2(float(i),float(j));
  vec3 seed=textureLod(field,(id+.5)/128.,0.).rgb;
  vec2 c=q-id-.5-.47*sin(seed.rg*19.+clock*.47);
  float a=atan(c.y,c.x);
  float scale=.11+seed.z*.31;
  float d=length(c)/scale+.085*sin(7.*a+clock*2.+seed.x*27.);
  float membrane=exp(-abs(d-1.)*11.);
  float inner=exp(-abs(d-.68)*9.);
  color+=vec3(.26,.66,.46)*(membrane+.37*inner)*(.45+seed.y);
  color*=1.-.6*(1.-smoothstep(.1,.45,d));
 }
 color*=.81+.24*texture(field,q*.42).g;
 color+=vec3(.18,.37,.22)*exp(-abs(r-.41)*173.);
 ALBEDO=color*(1.-smoothstep(.41,.421,r));
}
