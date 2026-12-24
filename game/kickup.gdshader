shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,fog_disabled;
uniform vec3 level_light=vec3(1.);
uniform float time;
varying float opacity;
varying vec3 tint;

// Each step ejects a small fan from the sides of the boot. Snow falls
// close to the print while water glints in a shorter, narrower spray.
void vertex(){
 float t=time-INSTANCE_CUSTOM.x;
 float pace=INSTANCE_CUSTOM.y;
 float powder=INSTANCE_CUSTOM.z;
 float seed=INSTANCE_CUSTOM.w;
 vec3 r=fract(vec3(.75487767,.56984029,.43844718)*seed);
 vec2 s=fract(vec2(.381966,.21361)*seed);
 float side=sign(r.x-.5);
 float speed=mix(.48,1.,pace)*mix(.77,1.,powder);
 float lift=(.68+.98*r.y)*speed;
 float across=side*(.29+.58*r.z)*speed;
 float along=(r.x-.48)*.82;
 float age=t-.037*s.x;
 float y=.006+age*(lift-4.9*age);
 vec3 delta=vec3(.055*side+across*age,y,.063-.185*s.x+along*age);
 vec3 p=(MODELVIEW_MATRIX*vec4(delta,1.)).xyz;
 float fade=smoothstep(-.003,.009,y)*(1.-smoothstep(.24,.369,age));
 float size=(.006+.012*s.y)*(.74+.26*powder);
 if(age<0. || age>.374 || y<-.003)fade=0.;
 vec3 velocity=mat3(MODELVIEW_MATRIX)*vec3(across,lift-9.8*age,along);
 vec2 streak=velocity.xy*(UV.y-.5)*mix(.008,.002,powder);
 p.xy+=((UV-.5)*size+streak)*fade;
 POSITION=PROJECTION_MATRIX*vec4(p,1.);
 opacity=fade*(.45+.32*pace);
 float glint=pow(.5+.5*cos(seed+age*38.),4.);
 tint=mix(vec3(.38,.46,.54)+vec3(.7,.61,.49)*glint,
          vec3(.51,.6,.71)*(.73+.4*s.x),powder);
}
void fragment(){
 ALBEDO=tint*level_light;
 ALPHA=opacity*(1.-smoothstep(.17,.5,length(UV-.5)));
}
