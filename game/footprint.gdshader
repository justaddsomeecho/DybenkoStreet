shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,fog_disabled;
uniform vec3 level_light=vec3(1.);
uniform sampler2D field : repeat_enable,filter_linear;
varying float distance_to_camera;
void vertex(){
 distance_to_camera=length((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz);
}
void fragment(){
 vec2 q=UV*2.-1.;
 float grit=texture(field,UV*.18).g;
 float toe=length((q-vec2(.0,-.31))*vec2(1.36,1.91));
 float heel=length((q-vec2(.0,.49))*vec2(1.63,3.23));
 float contour=min(toe,heel)+.48*(grit-.5);
 float tread=smoothstep(.03,.41,abs(fract(q.y*8.+abs(q.x)*.71)-.5));
 ALBEDO=(vec3(.035,.064,.076)+vec3(.15,.16,.17)*tread)*level_light;
 ALPHA=(1.-smoothstep(.72,1.1,contour))*.57*exp(-.027*distance_to_camera);
}
