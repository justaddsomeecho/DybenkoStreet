shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform float focus;
uniform float iris;
void vertex(){
 POSITION=vec4(VERTEX.xy,1.,1.);
}
void fragment(){
 vec2 uv=SCREEN_UV;
 float depth=textureLod(depth_map,uv,0.).x;
 // Reversed Z. The compatibility renderer uses the OpenGL clip range.
 vec4 view=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,depth*2.-1.,1.);
 float radius=min(13.,iris*abs(view.w/(-view.z)-1./max(.01,focus)))*VIEWPORT_SIZE.x/1920.;
 vec3 rgb=textureLod(screen,uv,0.).rgb;
 if(radius>.65){
  float lod=max(0.,log2(radius)-1.4);
  vec2 stepv=vec2(radius)/VIEWPORT_SIZE;
  vec3 accum=rgb;
  float wt=1.;
  vec2 dir=vec2(1.,0.);
  for(int i=1;i<=9;i++){
   dir=mat2(vec2(-.73737,.67549),vec2(-.67549,-.73737))*dir;
   vec3 col=textureLod(screen,uv+dir*stepv*sqrt(float(i)/9.),lod).rgb;
   float w=1.+2.*dot(col,col);
   accum+=col*w;
   wt+=w;
  }
  rgb=mix(rgb,accum/wt,smoothstep(.65,1.9,radius));
 }
 ALBEDO=rgb;
 ALPHA=1.;
}
