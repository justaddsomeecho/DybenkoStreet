shader_type canvas_item;
uniform sampler2D scene : hint_screen_texture,filter_linear_mipmap,repeat_disable;
uniform sampler2D sanitar : source_color,filter_linear,repeat_disable;
uniform sampler2D sanitar_mask : filter_linear_mipmap,repeat_disable;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform vec2 vision=vec2(0.); // Opacity and screen heights per 1000 portrait pixels.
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
 if(vision.x>0.){
  // Only the portrait and its mask advance towards the camera.
  vec2 centered=(uv-.5)*vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.);
  vec2 pixel=centered/vision.y*1000.+vec2(455.,420.);
  vec2 st=pixel/vec2(930.,1024.);
  // A soft edge and a trace of scattered light on the hair and shoulders.
  float mask=mix(textureLod(sanitar_mask,st,1.35).a,textureLod(sanitar_mask,st,4.).a,.14);
  vec3 portrait=texture(sanitar,pixel/vec2(853.,1280.)).rgb;
  vec3 shadow=vec3(.002,.009,.009)+portrait*vec3(.018,.051,.041);

  // Hold the glow, haze and lower fade at their original mid-shot size.
  vec2 backdrop=centered/.8;
  vec2 light=backdrop-vec2(-.024,.008);
  float fog=texture(field,backdrop*1.35+vec2(.31,.562)).r;
  float rays=textureLod(field,vec2(atan(light.y,light.x)/6.283185,length(light)*.18),3.).b;
  float haze=.27+1.02*fog+.45*rays;
  float halo=exp(-dot(light,light)*5.5)*haze;
  float core=exp(-dot(light,light)*14.)*haze;
  vec3 glow=vec3(.018,.64,.41)*halo+vec3(.22,.91,.58)*core;
  // Let the lower coat disappear into darkness above the printed caption.
  vec3 apparition=mix(glow,shadow,mask)*(1.-smoothstep(.21,.59,backdrop.y));
  apparition+=.035*(grain(FRAGCOORD.xy+floor(time*24.)*17.)-.5);
  rgb=mix(rgb,apparition,vision.x);
 }
 COLOR=vec4(rgb*exposure,1.);
}
