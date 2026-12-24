shader_type canvas_item;
uniform sampler2D scene : hint_screen_texture,filter_linear_mipmap,repeat_disable;
uniform sampler2D sanitar : source_color,filter_linear,repeat_disable;
uniform vec2 face_blinks=vec2(0.);
uniform float exposure=1.;
uniform float time;
float grain(vec2 p){
 vec3 p3=fract(p.xyx*.1031);
 p3+=dot(p3,p3.yzx+33.33);
 return fract((p3.x+p3.y)*p3.z);
}
void fragment(){
 vec2 uv=SCREEN_UV;
 vec2 q=(uv-.5)*2.;
 vec3 rgb=textureLod(scene,uv,0.).rgb;
 vec3 bleed=textureLod(scene,uv,3.).rgb;
 vec3 wide=textureLod(scene,uv,5.).rgb;
 // Diffuse the brightest practical lights and retain shadow separation.
 vec3 local=textureLod(scene,uv,1.12).rgb;
 rgb+=clamp((rgb-local)*.265,vec3(-.029),vec3(.029));
 rgb+=max(bleed-.49,vec3(0.))*.229+max(wide-.24,vec3(0.))*.17;
 float luma=dot(rgb,vec3(.26,.64,.10));
 vec3 grade=mix(vec3(.92,.995,1.05),vec3(1.045,1.007,.951),smoothstep(.08,.6,luma));
 rgb=mix(vec3(luma),rgb,.91)*grade;
 rgb=pow(max(rgb,vec3(0.)),vec3(1.016))+.006;
 rgb*=1.045-.243*pow(dot(q,q)*.61,1.39);
 vec3 over=max(rgb-.78,vec3(0.));
 rgb=min(rgb,vec3(.78))+.22*(1.-exp(-over*4.55));
 rgb+=.012*(grain(FRAGCOORD.xy+floor(time*24.)*17.)-.5);
 float blink=max(face_blinks.x,face_blinks.y);
 if(blink>0.){
  // Use one scale for both axes so the portrait keeps its proportions.
  float aspect=SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x;
  float height=max(264.,260./aspect);
  vec2 p=(uv-.5)*vec2(aspect,1.)*height;
  p.y+=clamp(220.-.5*height,0.,55.);
  float side=exp(-5.*(1.-abs(q.x)))*(1.-.55*q.y*q.y);
  vec3 vision=vec3(.035,.46,.165)*side;
  // Original portrait pixels. Round the crown and taper the longer jaw,
  // fading inside the outline so the coat and backdrop stay hidden.
  float y=min(p.y+80.,0.)/136.+max(p.y+20.,0.)/235.;
  float mask=1.-smoothstep(.65,1.,length(vec2(p.x/129.,y)));
  if(mask>0.){
   vec2 st=(p+vec2(455.,320.))/vec2(853.,1280.);
   vec3 face=texture(sanitar,st).rgb*vec3(.84,.98,.85);
   vision=mix(vision,face*.91,mask);
  }
  rgb=mix(rgb,vision,blink);
 }
 COLOR=vec4(rgb*exposure,1.);
}
