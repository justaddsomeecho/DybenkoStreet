shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,fog_disabled;
uniform vec3 level_light=vec3(1.);
uniform sampler2D field : repeat_enable,filter_linear;
uniform vec3 mouth;
uniform vec3 direction;
uniform float time;
varying float strength;
varying float offset;
void vertex(){
 float breath=step(.5,UV2.y);
 float period=mix(4.4,3.8,breath);
 float age=fract(time/(UV2.y>1.5?2.45:period)+UV2.x);
 float seed=UV2.x*73.42;
 vec3 origin=VERTEX;
 float size=.36+age*2.48;
 vec3 p=origin+vec3(age*1.04+sin(age*4.6+seed)*age*.46,age*2.24,cos(seed)*age*.32);
 strength=.19*smoothstep(.0,.13,age)*(1.-smoothstep(.21,1.,age));
 if(UV2.y>1.5){
  // The tailpipe points out of the loading end of the van, toward +Z.
  float pulse=.5+.5*sin(6.283185*UV2.x*7.);
  float rise=age*age;
  p=origin+vec3(.58*rise+.16*sin(seed+5.*age)*age,
    .08*age+.79*rise+.075*age*sin(seed*2.7),
    .04+1.24*age-.38*rise+.2*age*cos(seed));
  size=.115+age*(.94+.34*pulse);
  strength=(.12+.09*pulse)*smoothstep(0.,.079,age)*(1.-smoothstep(.15,.94,age));
 }else if(breath>.5){
  float t=clamp(age*2.87,0.,1.);
  p=mouth+direction*(.07+.45*t)+vec3(.18*t*t,.14*t+sin(t*3.+seed)*t*.052,.0);
  size=.069+.37*t;
  strength=.14*smoothstep(.0,.1,t)*(1.-smoothstep(.09,1.,t));
 }
 if(breath>.5 && mouth.x>13.4 && ((mouth.z>27.6 && mouth.z<48.3) || abs(mouth.z+3.56)<10.93))strength=0.;
 vec3 center=(VIEW_MATRIX*vec4(p,1.)).xyz;
 strength*=exp(-length(center)*.039)*smoothstep(.22,.91,length(center));
 center.xy+=(UV-.5)*size;
 offset=seed+age*.25;
 POSITION=PROJECTION_MATRIX*vec4(center,1.);
}
void fragment(){
 vec2 uv=UV-.5;
 float n=texture(field,uv*.32+vec2(offset*.064,-offset)).r;
 float a=1.-smoothstep(.07,.49,length(uv)+.22*(n-.5));
 ALBEDO=vec3(.56,.64,.68)*level_light;
 ALPHA=a*strength*smoothstep(.05,.79,n);
}
