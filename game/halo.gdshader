shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,depth_test_disabled,cull_disabled,fog_disabled;
uniform vec3 level_light=vec3(1.);
uniform bool heartbeat=false;
uniform vec3 entrance_bulb;
varying float steady;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
varying float lamp_z;
varying float dist;
varying float sweep;
uniform float time;
uniform float buzz=1.;
uniform vec2 lens_blur;
void vertex(){
 vec3 center=(VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
 steady=distance(VERTEX,entrance_bulb)<.01?1.:0.;
 lamp_z=-center.z;
 dist=length(center);
 sweep=1.;
 if(COLOR.a<.75 && !heartbeat){
  vec2 axis=vec2(sin(time*4.86-.116),cos(time*4.86-.116));
  float facing=dot(axis,normalize(CAMERA_POSITION_WORLD.xz-VERTEX.xz));
  sweep=.15+1.23*pow(max(0.,facing),9.);
 }
 // The glow is drawn after the opaque focus pass. A strongly blurred
 // light must not leave the hard shadow of its grille in this layer.
 float radius=abs(lens_blur.x/max(.1,-center.z)-lens_blur.y);
 sweep*=1.-.948*smoothstep(.84,6.,radius);
 center.xy+=(UV-.5)*UV2.x;
 center.z+=.22;
 POSITION=PROJECTION_MATRIX*vec4(center,1.);
}
void fragment(){
 vec2 q=UV*2.-1.;
 float r=length(q);
 float value=.115*exp(-r*r*5.)+.36*exp(-r*4.8)+.22*exp(-r*13.)+.37*exp(-abs(q.y)*95.-abs(q.x)*5.);
 // Integrate the glow up to the nearest opaque surface. A hard depth
 // test cuts a rectangular hole at the tram coupler and a stripe across
 // the road when the camera looks down through a headlamp's beam.
 float depth=textureLod(depth_map,SCREEN_UV,0.).x;
 float visible_z=PROJECTION_MATRIX[3][2]/(2.*depth-1.+PROJECTION_MATRIX[2][2]);
 float thickness=clamp(.19*UV2.x,.27,1.22);
 float visibility=smoothstep(-thickness,.02,visible_z-lamp_z+.064);
 vec3 glow=heartbeat?vec3(dot(COLOR.rgb,vec3(.3,.55,.15))):COLOR.rgb;
 ALBEDO=steady>.5?COLOR.rgb:glow*level_light;
 ALPHA=visibility*sweep*value*(1.-smoothstep(.55,1.,r))*smoothstep(.0,1.3,dist)*exp(-dist*.021)*abs(UV2.y)*(UV2.y<0.?buzz:1.);
}
