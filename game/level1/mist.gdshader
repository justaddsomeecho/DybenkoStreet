shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,fog_disabled;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform float age;
varying float seed;
varying float t;
void vertex(){
 seed=UV2.y;
 t=max(0.,age-seed*.26);
 vec3 center=VERTEX*(1.-exp(-4.2*t))+vec3(.17*sin(t*3.+seed*21.),.44,-.06)*t;
 vec3 p=(MODELVIEW_MATRIX*vec4(center,1.)).xyz;
 p.xy+=(UV-.5)*(.95+seed*.78)*(1.-exp(-4.*t))*(.79+.33*t);
 POSITION=PROJECTION_MATRIX*vec4(p,1.);
}
void fragment(){
 vec2 u=UV-.5;
 float r=length(u)*2.;
 vec2 st=u*.58+vec2(seed,seed+.12*t);
 vec4 a=texture(field,st);
 float fog=a.r*.54+texture(field,st*2.7+.05*t).g*.37+.15*a.b;
 float density=1.-smoothstep(.05,.94,r+.48-.87*fog);
 ALBEDO=mix(vec3(.032,.128,.071),vec3(.35,.98,.44),fog)*(.7+.32*seed);
 ALPHA=density*.48*smoothstep(0.,.16,t)*(1.-smoothstep(.41,3.07,t));
}
