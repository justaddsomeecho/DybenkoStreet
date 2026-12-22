shader_type canvas_item;
uniform sampler2D scene : hint_screen_texture,filter_linear_mipmap,repeat_disable;
uniform float exposure=1.;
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
 rgb+=max(bleed-.39,vec3(0.))*.26+max(wide-.18,vec3(0.))*.32;
 float luma=dot(rgb,vec3(.26,.64,.10));
 vec3 grade=mix(vec3(.79,1.005,.92),vec3(1.075,1.01,.935),smoothstep(.10,.62,luma));
 rgb=mix(vec3(luma),rgb,.86)*grade;
 rgb=pow(max(rgb,vec3(0.)),vec3(1.105))+.008;
 rgb*=1.04-.33*pow(dot(q,q)*.61,1.29);

 rgb+=.022*(grain(FRAGCOORD.xy+floor(TIME*24.)*17.)-.5);
 COLOR=vec4(rgb*exposure,1.);
}
