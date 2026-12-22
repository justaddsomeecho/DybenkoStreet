shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,fog_disabled;
varying float dist;
uniform float buzz=1.;
void vertex(){
 vec3 center=(VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
 dist=length(center);
 center.xy+=(UV-.5)*UV2.x;
 center.z+=.22;
 POSITION=PROJECTION_MATRIX*vec4(center,1.);
}
void fragment(){
 vec2 q=UV*2.-1.;
 float r=length(q);
 float value=.115*exp(-r*r*5.)+.36*exp(-r*4.8)+.22*exp(-r*13.)+.37*exp(-abs(q.y)*95.-abs(q.x)*5.);
 ALBEDO=COLOR.rgb;
 ALPHA=value*(1.-smoothstep(.55,1.,r))*smoothstep(.0,1.3,dist)*exp(-dist*.021)*abs(UV2.y)*(UV2.y<0.?buzz:1.);
}
