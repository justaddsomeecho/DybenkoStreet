shader_type sky;
uniform vec3 level_light=vec3(1.);
uniform float time;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
void sky(){
 vec3 dir=EYEDIR;
 vec2 cloud=dir.xz/max(.09,dir.y+.08);
 float a=texture(field,cloud*.18+time*.00043).r;
 float b=texture(field,cloud*.47+time*.00081).r;
 vec3 haze=mix(vec3(.166,.217,.254),vec3(.036,.054,.096),smoothstep(-.05,.56,dir.y));
 COLOR=haze+vec3(.105,.114,.118)*(a*.7+b*.3-.5)*smoothstep(.0,.25,dir.y);
 COLOR*=level_light;
}
