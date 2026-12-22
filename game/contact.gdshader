shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,fog_disabled;
varying float dist;
void vertex(){dist=length((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz);}
void fragment(){
 float r=length(UV*2.-1.);
 ALBEDO=vec3(.012,.017,.024);
 ALPHA=(1.-smoothstep(.09,1.,r))*UV2.y*exp(-.017*dist-.0003*dist*dist);
}
