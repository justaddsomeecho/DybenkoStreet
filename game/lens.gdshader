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
 rgb+=max(bleed-.39,vec3(0.))*.29+max(wide-.23,vec3(0.))*.21;
 rgb*=1.08-.23*pow(dot(q,q)*.61,1.29);
 rgb=mix(vec3(dot(rgb,vec3(.29,.57,.14))),rgb,1.06);
 rgb+=.028*(grain(FRAGCOORD.xy+floor(TIME*24.)*17.)-.5);
 COLOR=vec4(rgb*exposure,1.);
}
