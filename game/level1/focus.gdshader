shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform float focus;
uniform float iris;
void vertex(){
 POSITION=vec4(VERTEX.xy,1.,1.);
}
// Resolve only reflections from wet horizontal surfaces. Reproject a
// view-space ray, find the first depth crossing, then bracket the hit.
// Reject discontinuities at silhouettes and fade to the sky at the border.
float view_depth(vec2 uv,vec2 clip){
 float sample_z=textureLod(depth_map,uv,0.).x;
 return clip.y/(2.*sample_z-1.+clip.x);
}
vec4 wet_reflection(vec3 point,vec3 ray,vec2 focal,vec2 clip,float roughness,vec2 pixel){
 float start=.035;
 float step_length=.127;
 vec2 uv=vec2(0.);
 for(int j=0;j<20;j++){
  float end=start+step_length;
  vec3 hit=point+ray*end;
  if(hit.z>-.08)break;
  uv=.5-focal*hit.xy/hit.z;
  if(min(uv.x,uv.y)<.002 || max(uv.x,uv.y)>.998)break;
  float dz=-hit.z-view_depth(uv,clip);
  if(dz>0.){
   if(dz>step_length+1.6)break;
   // Refine from the far side. A hit on a foreground silhouette will
   // remain behind the surface and fail the thickness test below.
   float a=start,b=end;
   for(int i=0;i<5;i++){
    float mid=.5*(a+b);
    vec3 candidate=point+ray*mid;
    vec2 pos=.5-focal*candidate.xy/candidate.z;
    float gap=-candidate.z-view_depth(pos,clip);
    if(gap>0.){b=mid;uv=pos;dz=gap;}else a=mid;
   }
   vec2 edge=min(uv,1.-uv);
   float weight=smoothstep(.006,.085,min(edge.x,edge.y))*(1.-smoothstep(.064,.42,dz));
   float mip=clamp(.24+roughness*2.35+.46*log2(1.+b),.54,4.);
   // Some compatibility drivers only expose the base screen level.
   // Widen the footprint along the road for rough patches and long rays.
   vec2 spread=vec2(.73,.38)*pixel*clamp(mip-.48,0.,3.2);
   vec2 side=vec2(-spread.y,spread.x)*vec2(.86,1.56);
   vec3 tint=textureLod(screen,uv,mip).rgb*.32;
   tint+=.17*(textureLod(screen,uv+spread,mip).rgb+textureLod(screen,uv-spread,mip).rgb);
   tint+=.17*(textureLod(screen,uv+side,mip).rgb+textureLod(screen,uv-side,mip).rgb);
   return vec4(tint,weight*smoothstep(.04,.28,b)*(1.-smoothstep(19.,34.,b)));
  }
  start=end;
  step_length*=1.22;
 }
 return vec4(0.);
}

float contact_shade(vec2 uv,vec2 px,float depth,float distance_to_eye,vec2 clip){
 // Opposed samples cancel the slope of a flat wall or road. Restrict
 // darkening to the near side of a crease, within a few cm of the surface.
 float shade=0.;
 vec2 axis=vec2(.707,.707);
 float scale=clamp(3.2/distance_to_eye,.46,1.77);
 for(int j=0;j<7;j++){
  axis=mat2(vec2(-.73737,.67549),vec2(-.67549,-.73737))*axis;
  float radius=1.38+scale*(1.+float(j)*1.86);
  vec2 stepv=axis*px*radius;
  float x=depth-textureLod(depth_map,uv+stepv,0.).x;
  float y=depth-textureLod(depth_map,uv-stepv,0.).x;
  float sum=-(x+y)*2.*distance_to_eye/clip.y;
  float delta=max(abs(x),abs(y))*2.*distance_to_eye/clip.y;
  shade+=smoothstep(.00068*radius,.0033*radius,sum)*(1.-smoothstep(.04*radius,.078*radius,delta));
 }
 return 1.-.058*shade*(1.-smoothstep(7.,16.,distance_to_eye));
}

void fragment(){
 vec2 uv=SCREEN_UV;
 float depth=textureLod(depth_map,uv,0.).x;
 // Reversed Z. The compatibility renderer uses the OpenGL clip range.
 vec4 view=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,depth*2.-1.,1.);
 float aperture=iris*VIEWPORT_SIZE.x/1920.;
 float defocus=aperture*(view.w/(-view.z)-1./max(.01,focus));
 float radius=min(10.*VIEWPORT_SIZE.x/1920.,abs(defocus));
 vec3 rgb=textureLod(screen,uv,0.).rgb;
 vec3 p=view.xyz/view.w;
 vec3 world=(INV_VIEW_MATRIX*vec4(p,1.)).xyz;
 vec2 clip=vec2(PROJECTION_MATRIX[2][2],PROJECTION_MATRIX[3][2]);
 vec2 focal=.5*vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]);
 if(-p.z<16. && radius<2.8){
  float occlusion=contact_shade(uv,1./VIEWPORT_SIZE,depth,-p.z,clip);
  rgb*=mix(occlusion,1.,smoothstep(.71,2.8,radius));
 }
 // At grazing angles a subpixel change in depth spans several mm of
 // floor height. Let the tolerance grow with distance to the eye.
 float plane_error=.004+.0014*abs(p.z);
 bool road=abs(world.y)<plane_error && abs(world.x)<5.65;
 bool shop=abs(world.y-.023)<plane_error && world.x>14.1 && world.x<24.75 && ((world.z>27.64 && world.z<48.28) || abs(world.z+3.56)<10.93);
 if((road || shop) && -p.z<25. && radius<2.9){
  float mip=clamp(log2(max(.01,-p.z*.51)),.84,4.4);
  vec4 a=textureLod(field,world.xz*.198,mip);
  vec4 b=textureLod(field,world.xz*.759+.43,mip+1.);
  float wet=smoothstep(.349,.595,a.r*.6+b.r*.35);
  float x=abs(world.x);
  float tire=abs(abs(x-3.72+.049*sin(world.z*.69)+.15*(a.b-.5))-.71);
  float curb=1.-smoothstep(3.87,5.67,x+.68*(a.r-.5));
  wet=mix(wet,.98,(1.-smoothstep(.078,.186,tire))*.74)*curb;
  float roughness=shop?.72:1.-wet;
  float amount=shop?.219:(.14+.673*wet)*curb;
  vec2 ripple=(b.gb-.5)*(.031+.093*roughness)+(a.gb-.5)*.026;
  if(shop)ripple*=.185;
  vec3 n=mat3(VIEW_MATRIX)*normalize(vec3(ripple.x,1.,ripple.y));
  vec3 toward=normalize(p);
  float fresnel=pow(1.-clamp(-dot(toward,n),0.,1.),2.);
  vec4 reflected=wet_reflection(p,reflect(toward,n),focal,clip,roughness,1./VIEWPORT_SIZE);
  float blend=amount*reflected.a*(.32+.68*fresnel)*(1.-smoothstep(16.,25.,-p.z));
  vec3 over=max(reflected.rgb-.48,vec3(0.));
  rgb=mix(rgb,reflected.rgb+over*.83+rgb*.24,blend);
 }
 if(radius>.65){
  // A prefiltered disc softens far light strips without repeating their
  // edges. Keep sharp objects out of a blurred background's footprint.
  float lod=max(0.,log2(radius)-.82);
  vec2 stepv=vec2(radius*.87)/VIEWPORT_SIZE;
  float wt=mix(1.,.11,smoothstep(.86,3.8,radius));
  vec3 accum=rgb*wt;
  // Interleave the sampling discs across the pixel grid to soften
  // thin neon lights even when the driver supplies only a base level.
  float phi=2.2*fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
  vec2 dir=vec2(cos(phi),sin(phi));
  for(int i=1;i<=23;i++){
   dir=mat2(vec2(-.73737,.67549),vec2(-.67549,-.73737))*dir;
   vec2 tap=uv+dir*stepv*sqrt((float(i)-.6)/23.);
   float z=textureLod(depth_map,tap,0.).x;
   float sample_blur=defocus+(z-depth)*2.*aperture/clip.y;
   float mask=defocus<0.?smoothstep(.12,.78,-sample_blur/radius):1.;
   vec3 col=textureLod(screen,tap,lod).rgb;
   float w=(1.-.40*float(i)/23.)*mask*(1.+.58*dot(col,col));
   accum+=col*w;
   wt+=w;
  }
  rgb=mix(rgb,accum/wt,smoothstep(.65,1.9,radius));
 }
 ALBEDO=rgb;
 ALPHA=1.;
}
