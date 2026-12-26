shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
uniform vec3 level_light=vec3(1.);
uniform bool heartbeat=false;
uniform bool shop_closed=false;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform vec2 lens_blur;
uniform vec3 torch_origin;
uniform vec3 torch_beam;
varying vec3 world;
varying vec3 n;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 // -1 is the door glass, 0 is display-case glass. Exterior panes carry a band of frozen
 // condensation at the gasket and narrow runs of melt water.
 vec3 v=normalize(CAMERA_POSITION_WORLD-world);
 vec3 normal=normalize(n);
 vec2 st=vec2(dot(world.xz,vec2(normal.z,-normal.x)),-world.y);
 if(abs(normal.y)>.71)st=world.xz;
 vec4 run=texture(field,st*vec2(1.34,.134));
 vec4 dust=texture(field,st*1.63);
 vec2 side=min(UV,1.-UV);
 float inset=min(side.x,side.y);
 bool frosted=shop_closed && UV2.x<-.5;
 float clear=UV2.x<.5 && !frosted?1.:0.;
 float cold=UV2.x>1.5?.6:1.;
 float ice=(1.-smoothstep(.005,.086,inset+.057*(dust.g-.5)+.086*(dust.a-.5)))*cold*(1.-clear);
 float drops=smoothstep(.57,.848,run.g+.31*(dust.g-.5));
 float grazing=pow(1.-clamp(abs(dot(normal,v)),0.,1.),3.);
 vec3 sky=reflect(-v,normal);
 float direction=atan(sky.x,sky.z);
 vec2 windows=vec2(6.6*direction+.17*run.b,5.2*sky.y+.23+.14*dust.b);
 vec2 gap=abs(fract(windows)-.5);
 float w=fract(sin(dot(floor(windows),vec2(23.1,74.))) * 1817.);
 float lit=(1.-smoothstep(.172,.26,max(gap.x,gap.y)))*step(.761,w)*smoothstep(.021,.187,sky.y);
 vec3 glass=vec3(.039,.071,.089)+vec3(.154,.19,.243)*smoothstep(.065,.48,sky.y);
 glass+=vec3(.64,.421,.234)*lit*(1.-clear);
 glass+=vec3(.13,.185,.21)*drops*(1.-clear);
 glass=mix(glass,vec3(.443,.51,.51)*(.37+.96*dust.r),ice);
 float opacity=.154+.406*grazing+.109*drops+.51*ice;
 if(frosted){
  float frost=smoothstep(.25,.85,dust.r+.18*run.b-.08);
  glass=mix(glass,vec3(.17,.24,.25),.38*frost);
  opacity+=.23+.24*frost;
 }
 if(clear>.5){
   glass=vec3(.254,.388,.411)+.246*smoothstep(.978,1.,abs(sin(sky.x*8.15+sky.y*5.8)));
   opacity=.085+.25*grazing+.047*drops;
 }
 if(!heartbeat)glass*=level_light;
 if(length(torch_beam)>.1){
  vec3 ray=world-torch_origin;
  float alignment=dot(normalize(ray),normalize(torch_beam));
  float cone=smoothstep(.967,.997,alignment)*min(1.,length(torch_beam)*.17);
  float glare=pow(max(0.,dot(sky,-normalize(ray))),19.);
  glass+=cone*(.26+.26*ice+.47*glare)*vec3(.943,.938,.91);
  opacity+=.24*glare*cone;
 }
 if(heartbeat)glass=vec3(dot(glass,vec3(.3,.55,.15)))*level_light;
 ALBEDO=glass;
 // Frost from the transparent pass should not appear in sharp focus
 // when the camera is resolving a nearby face.
 float blur=abs(lens_blur.x/max(.1,length(CAMERA_POSITION_WORLD-world))-lens_blur.y);
 ALPHA=clamp(opacity,0.,.86)*(1.-.93*smoothstep(1.,7.,blur));
}
