shader_type sky;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
void sky(){
 vec3 dir=EYEDIR;
 vec2 cloud=dir.xz/max(.09,dir.y+.08);
 float a=texture(field,cloud*.18+TIME*.00043).r;
 float b=texture(field,cloud*.47+TIME*.00081).r;
 vec3 haze=mix(vec3(.245,.297,.326),vec3(.058,.093,.149),smoothstep(-.05,.56,dir.y));
 COLOR=haze+vec3(.105,.114,.118)*(a*.7+b*.3-.5)*smoothstep(.0,.25,dir.y);
}
