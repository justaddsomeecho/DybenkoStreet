shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D depths : filter_nearest, repeat_disable;
uniform sampler2D field : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D coat_map : repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D tailoring : repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D relief : repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D shell_cracks : repeat_enable,filter_linear_mipmap;
uniform vec3 level_light=vec3(1.);
uniform bool heartbeat=false;
uniform float blink;
uniform float time;
uniform sampler2D eyes : source_color,repeat_disable,filter_linear_mipmap;
uniform vec2 gaze;
uniform vec3 expression;
uniform vec3 face_up;
uniform vec3 face_right;
uniform sampler2D collar : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D district_print : source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D pharmacy_print : source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D grocery_print : source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform bool officer = false;
uniform float pocket_load=0.;
uniform vec4 dye : source_color = vec4(1.);
uniform sampler2D portrait : source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D atlas : source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform vec4 lamps[32];
uniform vec4 energy[32];
uniform int count;
uniform float buzz = 1.0;
uniform bool shop_closed=false;
uniform int entrance_lamp=-1;
uniform vec3 walker;
uniform vec3 soles[4];
uniform vec3 limbs[14];
uniform vec3 cot;
uniform vec4 clearing;
uniform vec4 paths[12];
uniform sampler2D cards : source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform vec3 key_position;
uniform vec3 key_tint;
uniform vec3 torch_origin;
uniform vec3 torch_beam;
uniform sampler2D torch_depth : filter_nearest, repeat_disable;
uniform vec3 torch_right;
uniform vec3 torch_down;
uniform float torch_projection=0.;
varying vec3 world;
varying vec3 normal_world;
varying vec3 local;
varying vec3 local_n;
void vertex(){
 if(pocket_load>0. && VERTEX.x<-.105 && VERTEX.y<1.04 && VERTEX.z>0.){
  float weight=pocket_load*(1.-smoothstep(.82,1.04,VERTEX.y));
  VERTEX+=vec3(-.042,-.109,.059)*weight;
 }
 if(UV2.x>9.5 && UV2.x<10.5){
  // The portrait mapping on the v03 face has about one millimetre per
  // texel. Follow those landmarks in the final head frame. Keep the
  // eyelid rims, bridge, nostrils, neck and outline fixed.
  vec2 tex=UV*vec2(1536.,1024.);
  float side=1297.9-tex.x;
  float x=abs(side);
  float brow=smoothstep(3.,21.,x)*(1.-smoothstep(41.,68.,x));
  float cheek=brow*smoothstep(207.,216.,tex.y)*(1.-smoothstep(216.,232.,tex.y));
  float arch=185.7-.077*x;
  brow*=1.-smoothstep(2.4,tex.y>arch?13.4:21.,abs(tex.y-arch));
  float lift=mix(expression.x,expression.y,smoothstep(-7.,7.,side));
  float vertical=brow*(2.43*lift-.34*blink);
  float lateral=side*brow*min(0.,lift)*.041;
  float lip_y=tex.y-(279.1+.024*side);
  float lips=(1.-smoothstep(19.,35.,x))*(1.-smoothstep(7.,23.,abs(lip_y)));
  vertical+=lips*clamp(.171*lip_y,-.81,1.42)*expression.z;
  lateral-=lips*side*.03*expression.z;
  vertical+=.62*blink*cheek;
  VERTEX+=transpose(mat3(MODEL_MATRIX))*(face_up*vertical+face_right*lateral)*.001;
 }
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 local=VERTEX;
 local_n=NORMAL;
}
vec3 fog_tint(vec3 dir){
 return mix(vec3(.166,.217,.254),vec3(.036,.054,.096),smoothstep(-.05,.56,dir.y));
}
float lamp_shadow(int i,vec3 ray,float nl){
 vec3 r=abs(ray);
 float d=max(r.x,max(r.y,r.z));
 vec2 q;
 int face;
 if(d==r.x){face=ray.x>0.?0:1; q=ray.zy;}
 else if(d==r.y){face=ray.y>0.?2:3; q=ray.xz;}
 else {face=ray.z>0.?4:5;q=ray.xy;}
 int id=i*6+face;
 vec2 px=(q/max(.001,d)+1.)*192.-.5;
 ivec2 tile=ivec2(id%12,id/12)*384;
 float bias=.008+d*(.004+.014*(1.-nl));
 float lit=0.;
 for(int y=0;y<2;y++){
  for(int x=0;x<2;x++){
   ivec2 ip=clamp(ivec2(floor(px))+ivec2(x,y),ivec2(0),ivec2(383));
   float dep=dot(texelFetch(depths,tile+ip,0).rg,vec2(.06375,16.32));
   vec2 wt=1.-abs(fract(px)-vec2(float(x),float(y)));
   lit+=wt.x*wt.y*smoothstep(d-1.6*bias,d-bias,dep);
  }
 }
 return .11+.89*lit;
}
vec2 torch_uv(vec3 ray,float z){
 return .5+vec2(dot(ray,torch_right),dot(ray,torch_down))*(torch_projection/z);
}
float blocker(vec2 uv){
 vec3 digits=floor(textureLod(torch_depth,uv,0.).rgb*255.+.5)-192.;
 return dot(digits,vec3(.5,.0078125,.0001220703125));
}
float beam_shadow(vec3 ray,float z,float nl){
 if(torch_projection<.1 || z<.043 || z>31.8)return 1.;
 vec2 size=vec2(textureSize(torch_depth,0));
 vec2 uv=torch_uv(ray,z);
 vec2 center=uv*size-.5;
 float bias=.0028+z*(.00085+.0046*(1.-nl));
 float light=0.;
 // A moving tent keeps the penumbra from snapping between texels.
 vec2 mid=floor(center+.5);
 for(int j=-1;j<=1;j++){
  for(int i=-1;i<=1;i++){
   vec2 px=mid+vec2(float(i),float(j));
   vec2 weight=max(vec2(0.),1.5-abs(px-center));
   float depth=blocker((px+.5)/size);
   light+=weight.x*weight.y*smoothstep(z-1.6*bias,z-.72*bias,depth);
  }
 }
 vec2 sum=2.5-abs(mid-center);
 return .034+.966*light/(sum.x*sum.y);
}
// Measure a tapered segment in the plane normal to a light ray. Fade the
// projection as the receiver separates from the caster. A light behind the
// limb must never shadow the opposite side of the street.
float project_limb(vec3 p,vec3 axis,float span,vec3 a,vec3 b,float ra,float rb,float blur){
 vec3 start=a-p;
 vec3 line=b-a;
 vec3 ab=line-axis*dot(line,axis);
 float u=clamp(-dot(start,ab)/max(.000001,dot(ab,ab)),0.,1.);
 vec3 delta=start+line*u;
 float along=clamp(dot(axis,delta),0.,span);
 float dist=length(delta-axis*along)-mix(ra,rb,u);
 float penumbra=.021+blur*along;
 return 1.-smoothstep(-penumbra,penumbra,dist);
}
float body_shadow(vec3 p,vec3 ray,float blur){
 vec2 offset=walker.xz-p.xz;
 float r2=dot(offset,offset);
 if(r2>36.)return 1.;
 float t=clamp(dot(offset,ray.xz)/max(.00001,dot(ray.xz,ray.xz)),0.,1.);
 vec2 gap=offset-ray.xz*t;
 if(dot(gap,gap)>1.21)return 1.;
 float span=max(.001,length(ray));
 vec3 axis=ray/span;
 float shade=project_limb(p,axis,span,limbs[0],limbs[1],.215,.182,blur);
 shade=max(shade,project_limb(p,axis,span,limbs[1],limbs[2],.173,.206,blur));
 shade=max(shade,project_limb(p,axis,span,limbs[2],limbs[3],.159,.127,blur));
 for(int i=0;i<2;i++){
  int j=4+5*i;
  shade=max(shade,project_limb(p,axis,span,limbs[0],limbs[j],.196,.094,blur));
  shade=max(shade,project_limb(p,axis,span,limbs[j],limbs[j+1],.092,.063,blur));
  shade=max(shade,project_limb(p,axis,span,limbs[j+1],soles[i*2+1],.069,.06,blur));
  shade=max(shade,project_limb(p,axis,span,limbs[j+2],limbs[j+3],.112,.084,blur));
  shade=max(shade,project_limb(p,axis,span,limbs[j+3],limbs[j+4],.083,.054,blur));
 }
 return 1.-.84*shade*(1.-smoothstep(8.,36.,r2));
}
// Project the heel and toe as a capsule. The end that is lifting loses
// contact first, softening into the broader ambient shadow of the coat.
float sole_shadow(vec3 p,vec3 heel,vec3 toe){
 vec2 axis=toe.xz-heel.xz;
 float u=clamp(dot(p.xz-heel.xz,axis)/max(.0001,dot(axis,axis)),0.,1.);
 vec3 delta=p-mix(heel,toe,u);
 float h=max(0.,-delta.y);
 float width=.072+.55*h;
 float fade=1.-smoothstep(.0,.145,h);
 return .74*fade*exp(-dot(delta.xz,delta.xz)/(width*width));
}
float snow_border(vec2 p){
 vec2 delta=abs(p-clearing.xy)-clearing.zw;
 float border=max(delta.x,delta.y);
 for(int i=0;i<12;i++){
  vec4 path=paths[i];
  vec2 edge=abs(p-path.xy)-path.zw;
  border=min(border,max(edge.x,edge.y));
 }
 return border;
}
// Wrapped tiles have a 16 px gutter. Derivatives use the continuous UV
// to keep the seam from selecting the coarsest mip level.
vec4 surface_tile(sampler2D source,vec2 coord,vec2 tile){
 vec2 uv=tile*.5+vec2(.0078125)+fract(coord)*.484375;
 return textureGrad(source,uv,dFdx(coord)*.484375,dFdy(coord)*.484375);
}
// A moving tangent frame reconstructed from the deformed triangle.
// Project out the smoothed normal to keep specular light continuous.
vec3 relief_normal(vec3 n,vec3 p,vec2 uv,vec2 slope){
 vec3 dx=dFdx(p),dy=dFdy(p);
 vec2 du=dFdx(uv),dv=dFdy(uv);
 float side=sign(du.x*dv.y-du.y*dv.x);
 vec3 u=(dx*dv.y-dy*du.y)*side;
 vec3 v=(dy*du.x-dx*dv.x)*side;
 u/=max(.00000001,length(u));
 v/=max(.00000001,length(v));
 vec3 bump=u*slope.x+v*slope.y;
 return normalize(n+bump-n*dot(n,bump));
}
void fragment(){
 vec3 n=normalize(normal_world);
 vec3 v=normalize(CAMERA_POSITION_WORLD-world);
 vec3 p=world;
 float d=distance(CAMERA_POSITION_WORLD,p);
 int k=officer?150:int(UV2.x+.5);
 bool reflector=k==144;
 if(reflector)k=7;
 vec3 base=COLOR.rgb;
 float ao=COLOR.a;
 float emission=UV2.y;
 if(k==145){
  // The two fluorescent fittings under the grocery canopy.
  k=0;
  if(shop_closed)emission=0.;
 }
 bool entrance_bulb=k==146;
 if(entrance_bulb)k=0;
 float shine=.035;
 float power=18.;
 vec3 an=abs(local_n);
 vec2 st=(an.y>.66)?local.xz:((an.x>an.z)?vec2(local.z,-local.y):vec2(local.x,-local.y));
 bool panel=k>=104 && k<=106;
 bool uniform_cloth=officer || panel || k==138 || (k>=53 && k<=57);
 if(k==138){
  // Fibres from the original groom run around the entire neck. Larger
  // locks break the highlight while individual curls catch the rim.
  vec4 tuft=texture(collar,UV);
  st=UV*vec2(.702,.342);
  vec4 pile=surface_tile(tailoring,st*3.,vec2(1.,0.));
  n=relief_normal(n,p,st,(tuft.rg-.5)*1.69+(pile.rg-.5)*1.14);
  base*=.86+1.63*(tuft.b-.5)+.78*(pile.b-.48);
  ao*=.52+.63*tuft.a+.12*pile.a;
  k=11;
 }
 if(panel){
  vec2 size=k==104?vec2(1.,.65625):vec2(.5,.34375);
  vec2 start=k==104?vec2(0.):vec2(k==105?0.:.5,.65625);
  vec4 detail=textureGrad(coat_map,start+fract(UV)*size,dFdx(UV)*size,dFdy(UV)*size);
  st=UV*(k==104?vec2(1.46,1.118):vec2(.53,.546));
  n=relief_normal(n,p,st,(detail.rg-.5)*1.48);
  ao*=detail.b;
  base*=1.02+1.11*(detail.a-.5);
  k=6;
 }
 // Ment's packed atlas supplies the portrait, insignia and wool samples.
 // UV stays attached to the garment when the skeleton bends.
 if(!panel && k>=53 && k<=57){
  vec4 tile=vec4(187.,737.,42.,99.);
  float scale=1.3;
  if(k==54){tile=vec4(1328.,467.,52.,40.);scale=4.;}
  if(k==55){tile=vec4(185.,888.,20.,50.);scale=1.35;}
  if(k==56){tile=vec4(1242.,47.,38.,28.);scale=4.;}
  if(k==57){tile=vec4(1390.,347.,49.,71.);scale=4.6;}
  st=UV*.004;
  vec2 jitter=texture(field,st*.92).gb*7.;
  vec2 folded=abs(mod((UV+jitter)*scale,tile.zw*2.)-tile.zw);
  vec2 coord=(tile.xy+folded)/vec2(1536.,1024.);
  base=mix(base,texture(portrait,coord).rgb,.57);
  k=(k==57)?11:6;
 }else if(k==58 || k==59){
  base=texture(portrait,UV).rgb;
  k=(k==59)?11:7; // Cloth at the neckline, metal on the badges.
 }else if(k==103){
  // The two cap cords twist in opposite directions. Fade the fine relief
  // into a single gold strand when the winding falls below a pixel.
  float phase=UV.x+UV.y;
  float winding=cos(phase)*(1.-smoothstep(1.,5.,fwidth(phase)));
  base*=.91+.33*winding;
  k=7;
 }
 vec4 a=texture(field,st*.198);
 vec4 b=texture(field,st*.759+.43);
 vec4 g=texture(field,st*3.35);
 float grit=b.g*.5+a.g*.28+g.a*.22-.5;
 float stain=a.r*.54+b.r*.23+a.b*.23;
 float rust=smoothstep(.72,.86,stain+grit*.65);
 float snow=0.;
 bool pharmacy=abs(p.z+3.56)<10.93;
 if(k==8){
   // A soaked patch in the cloth, bounded by the trouser mesh.
   float u=length((local.xz-vec2(.085,.028))*vec2(4.45,7.8));
   float wet=1.-smoothstep(.71,1.29,u+.27*(g.r-.5)+.39*(b.b-.5)+.106*sin(local.x*33.)+.16*grit);
   base*=mix(vec3(1.),vec3(.469,.328,.239),wet);
   base*=.84+.23*g.g+.23*(b.r-.5);
   shine=.045+.115*wet;
   power=48.;
 }else if(k>=13 && k<=19) {
   vec2 tc=(vec2(float((k-13)%2),float((k-13)/2))+clamp(UV,.001,.999))/vec2(2.,4.);
   base*=texture(cards,tc).rgb;
   base*=.91+.14*a.g+.065*g.g;
   shine=.045;
 }else if(k==52){
  // Ambulance transfer lettering, monochrome mask in the last atlas tile.
  float ink=texture(cards,vec2(.5,.75)+UV*vec2(.5,.25)).r;
  base*=.69+.45*stain+.41*grit;
  base=mix(base,vec3(.28,.155,.095),rust*.9);
  base=mix(base,vec3(.966,.943,.853)*(.91+.17*grit),ink);
  emission+=ink*.068;
  shine=.36;
  power=40.;
 }else if(k==134 || k==135){
  vec3 refl=reflect(-v,n);
  float skyline=smoothstep(.15,.24,refl.y+.075*a.g);
  base*=.85+.22*a.r+.12*grit;
  if(k==135){
   // The windscreen uses cab coordinates in metres. Shift the recessed
   // seat backs and steering wheel with the angle of view.
   vec2 parallax=vec2(v.x,-v.y)/max(.55,-v.z);
   vec2 seat=UV+.46*parallax;
   vec2 seat_edge=abs(vec2(abs(seat.x)-.425,seat.y-1.29))-vec2(.17,.165);
   float fabric=1.-smoothstep(.057,.066,length(max(seat_edge,vec2(0.))));
   vec2 wheel=UV+.22*parallax-vec2(.43,1.225);
   float rim=1.-smoothstep(.013,.022,abs(length(wheel*vec2(1.,1.24))-.195));
   vec2 mirror=abs(UV+.055*parallax-vec2(.0,1.782))-vec2(.096,.022);
   float rearview=1.-smoothstep(.009,.015,length(max(mirror,vec2(0.))));
   float stem=(1.-smoothstep(.007,.012,abs(UV.x+.055*parallax.x)))*step(1.78,UV.y);
   base+=vec3(.061,.083,.086)*smoothstep(1.21,1.32,UV.y);
   base=mix(base,vec3(.066,.045,.038),fabric);
   base=mix(base,vec3(.018,.021,.022),max(max(stem,rearview),rim));
   float frost=smoothstep(.70,.824,abs(UV.x)+.075*grit);
   base+=vec3(.17,.19,.2)*frost*(.52+grit);
   skyline*=.47+.19*a.r;
  }
  base+=vec3(.07,.1,.132)*skyline+.103*pow(1.-abs(dot(v,n)),2.);
  shine=.94;
  power=114.;
 }else if(k==102){
  // Sample the original 117 x 31 paintings independently. The lid
  // follows the sculpted outline while the iris moves underneath it.
  float side=step(.5,UV2.y);
  vec2 scale=mix(vec2(1.09,1.08),vec2(.92,.9),side);
  // The mesh conversion maps Blender +X to Godot -X.
  vec2 iris_uv=UV-scale*vec2(-gaze.x,gaze.y);
  iris_uv.x=mix(UV.x,iris_uv.x,smoothstep(.0,.21,min(UV.x,1.-UV.x)));
  vec2 coord=(vec2(5.5,16.5+64.*side)+iris_uv*vec2(116.,30.))/128.;
  vec3 iris=texture(eyes,coord).rgb;
  float arch=sin(3.14159*UV.x);
  float margin=blink*(.854+.043*arch);
  float lid=1.-smoothstep(margin-.061,margin+.014,UV.y);
  float lower=smoothstep(1.026-.162*blink,1.065-.143*blink,UV.y);
  float closed=smoothstep(.0,.26,blink)*max(lid,lower);
  float lash=1.-smoothstep(.031,.158,abs(UV.y-margin));
  vec3 skin=texture(portrait,(vec2(1240.,192.)+UV*vec2(31.,8.))/vec2(1536.,1024.)).rgb;
  skin=mix(vec3(.542,.338,.248),skin,.37)*(.47+.254*arch+.102*sin(UV.y*3.14159));
  skin*=1.-.265*exp(-abs(UV.y-.096-.148*arch)*12.);
  skin*=.98+.11*(texture(field,UV*vec2(.15,.024)).a-.5);
  iris*=.9+.141*smoothstep(.01,.29,UV.y-margin);
  base=mix(iris,skin*(1.-.81*lash),closed);
  emission=mix(.184,.038,closed);
  shine=mix(.234,.041,closed);
  power=mix(117.,32.,closed);
 }else if(k==100 || k==101){
  // Terrazzo floor and glazed green dado, with narrow mortar joints.
  vec2 plane=k==100?p.xz:st;
  vec2 tile=plane/(k==100?.49:.173);
  vec2 gap=abs(fract(tile)-.5);
  float inset=.5-max(gap.x,gap.y);
  float grout=smoothstep(.002,.016+fwidth(inset),inset);
  vec2 index=floor(tile);
  float tone=fract(sin(dot(index,vec2(36.2,75.4)))*374.35);
  vec4 ceramic=surface_tile(relief,plane*.68,vec2(0.,1.));
  base*=.9+.15*tone+.17*grit+.29*(ceramic.b-.5);
  vec2 bevel=(smoothstep(vec2(.479),vec2(.5),gap))*sign(fract(tile)-.5);
  n=relief_normal(n,p,plane,(ceramic.rg-.5)*.24+bevel*.16);
  if(k==100){
   base*=.84+.24*texture(field,plane*3.1).b;
   if(mod(index.x+index.y,2.)<.5)base*=vec3(.68,.75,.73);
   // Salt and meltwater thin out along the entrance and stop before
   // the dairy cases, leaving the polished tiles visible beneath them.
   vec2 stepv=p.xz-vec2(14.20,pharmacy?-.46:41.54);
   float trail=1.-smoothstep(.72,4.84,length(stepv*vec2(.82,1.4)));
   float moisture=trail*smoothstep(.35,.754,.74*a.r+.47*b.b+.44*grit);
   base*=1.-.231*moisture;
   base+=vec3(.11,.092,.063)*trail*smoothstep(.523,.736,stain+.54*grit);
   // Speckled perimeter border.
   if(abs(p.x-15.)<.22 || abs(p.x-23.)<.22)base*=vec3(.46,.61,.57);
  }
  base=mix(base*.44,base,grout);
  shine=(.13+.14*stain)*grout;
  power=42.;
 }else if(k>=160 && k<176){
  int id=k-160;
  vec2 tex=(vec2(float(id%4),float(id/4))+clamp(UV,.008,.992))*.25;
  base*=texture(pharmacy_print,tex).rgb*(.95+.12*a.r);
  shine=.035;
 }else if(k>=60 && k<100){
  int id=k-60;
  if(shop_closed && id==11)emission=0.; // ВХОД
  vec2 pos=clamp(UV,.008,.992);
  vec2 tex;
  if(id<32)tex=(vec2(float(id%4),float(id/4))+pos)/vec2(4.,9.);
  else tex=(vec2(float(id-32),16.)+pos)/vec2(8.,18.);
  base*=texture(grocery_print,tex).rgb*(.95+.12*a.r);
  shine=.023;
 }else if(k==108 || k==109){
  // Rough tree bark runs vertically. Planed slats run along the shelf.
  vec2 fibre=k==108?st.yx:st;
  vec4 timber=surface_tile(tailoring,fibre*vec2(1.7,.96),vec2(1.));
  n=relief_normal(n,p,fibre,(timber.rg-.5)*(k==108?.62:1.75));
  base*=.98+1.43*(timber.b-.5)+.46*grit;
  if(k==109){
   vec4 bark=texture(field,st*vec2(7.35,1.31));
   base*=.39+1.18*bark.r+.67*(bark.b-.5);
   base=mix(base,vec3(.62,.68,.73),smoothstep(.59,.79,n.y+.29*grit));
  }
  shine=k==108?.088:.031;
  power=33.;
 }else if(k>=110 && k<134){
  int poster=k-110;
  vec2 tile=vec2(float(poster%4),float(poster/4));
  vec2 coord=(tile+.015625+clamp(UV,0.,1.)*.96875)/vec2(4.,6.);
  vec3 ink=texture(district_print,coord).rgb;
  vec2 margins=min(UV,1.-UV);
  float edge=min(margins.x,margins.y);
  base*=ink*(.97+.19*grit);
  bool plate=poster<2 || poster==4 || poster==6 || poster==20 || poster==23;
  if(plate){
   vec4 enamel=surface_tile(relief,st*1.31,vec2(1.));
   float chips=smoothstep(.55,.925,enamel.a+.21*(1.-smoothstep(.0,.063,edge)));
   base=mix(base,vec3(.29,.156,.085),chips*.64);
   n=relief_normal(n,p,st,enamel.rg-.5);
   shine=.24;
   power=49.;
  }else{
   vec2 crease=min(abs(UV-.5),abs(UV-vec2(.26,.712)));
   base*=1.-.085*exp(-min(crease.x,crease.y)*138.)-.085*exp(-edge*38.);
   shine=.023;
  }
 }else if(k==139){
  // Pressed-glass headlamps. Resolve the prisms at close range and
  // average their highlights as the lamp shrinks in screen space.
  vec2 q=UV*2.-1.;
  float r=length(q);
  vec2 prism=vec2(23.,7.)*UV;
  float sharp=1.-smoothstep(.31,.98,fwidth(prism.x));
  vec2 ridge=(fract(prism)-.5)*sharp;
  n=relief_normal(n,p,UV,ridge*vec2(.52,.20));
  vec3 reflected=reflect(-v,n);
  float near_edge=smoothstep(.72,.958,r);
  float glass=.48+.19*smoothstep(-.4,.31,reflected.y)+.08*cos(94.*r)*sharp;
  float prismatic=.47+.79*exp(-r*r*4.)+.26*ridge.x+.26*ridge.y;
  base*=glass+.21*near_edge;
  if(emission>.0){
   base=mix(base,vec3(1.,.945,.84),.76*(1.-near_edge));
   emission*=prismatic*(1.-.49*near_edge);
  }else{
   base+=vec3(.12,.17,.23)*pow(max(0.,reflected.y),.46);
  }
  shine=.83;
  power=104.;
 }else if(k==140){
  vec2 direction=vec2(sin(time*4.86-.116),cos(time*4.86-.116));
  float outward=max(0.,dot(direction,normalize(n.xz)));
  float facing=max(0.,dot(direction,normalize(v.xz)));
  float flute=sin(301.593*UV.x)*(1.-smoothstep(.39,1.,48.*fwidth(UV.x)));
  float center=1.-smoothstep(.104,.21,UV.y);
  float spot=heartbeat?.32*center:pow(outward,5.)*pow(facing,4.)*center;
  base*=.77+.22*flute;
  base=mix(base,vec3(1.,.895,.58),.91*spot);
  emission=.34+.22*center+2.17*spot;
  shine=.67;
  power=116.;
 }else if(k==141){
  // Brushed trim reflects a dark road, lit windows and the sky.
  vec3 r=reflect(-v,n);
  float winter_sky=smoothstep(-.16,.41,r.y);
  vec2 w=vec2(9.*atan(r.x,r.z),5.6*r.y);
  float gap=length((fract(w)-.5)*vec2(.78,1.3));
  float window=(1.-smoothstep(.15,.23,gap))*step(.69,fract(sin(dot(floor(w),vec2(3.21,17.41)))*543.));
  window*=1.-smoothstep(.17,.65,length(fwidth(w)));
  base=mix(vec3(.167,.165,.161),vec3(.662,.728,.812),winter_sky)*(.84+.23*stain);
  base+=vec3(.69,.46,.24)*window;
  emission=.137+.14*window;
  shine=.76;
  power=123.;
 }else if(k==143){
  base=mix(base,vec3(.17,.145,.07),texture(shell_cracks,UV).r);
 }else if(k==142){
  float r=UV2.y;
  emission=0.;
  float tread=smoothstep(.285,.31,r);
  float around=UV.x*58.;
  float fade=1.-smoothstep(.2,.8,fwidth(around));
  float rib=abs(fract(around+abs(UV.y+.084)*6.7)-.5);
  float groove=1.-smoothstep(.064,.12,rib);
  float strip=1.-smoothstep(.006,.011,abs(abs(UV.y+.084)-.04));
  float mask=max(groove*fade,strip)*tread;
  vec2 slope=vec2(.09*sin(around*6.283),.18*sign(UV.y+.084))*mask;
  n=relief_normal(n,p,UV,slope);
  float raised=1.-smoothstep(.001,.003,min(abs(r-.262),abs(r-.226)));
  base*=.91-.58*mask+.21*raised+.18*stain;
  base+=vec3(.11,.097,.083)*smoothstep(.43,.88,b.r+grit*.41);
  base+=vec3(.21,.233,.251)*tread*smoothstep(.61,.89,g.b+.19*grit);
  ao*=.52+.48*smoothstep(.0,.137,p.y);
  shine=.065+.05*tread;
  power=29.;
 }else if(k==137){
  vec4 crust=surface_tile(relief,st*3.756,vec2(0.,1.));
  n=relief_normal(n,p,st,(crust.rg-.5)*1.44);
  base*=.98+.78*(crust.b-.5)+.57*grit;
  base+=vec3(.144,.112,.089)*smoothstep(.42,.76,g.r+.23*grit)*max(.0,n.y);
  shine=.042;
 }else if(k>=20 && k!=136){
  // The grocery display windows share the apartment curtain tiles.
  if(shop_closed && k>=44 && k<=51 && p.x>13.2 && p.x<13.45 && p.y<3. && p.z>27.5 && p.z<49.4){
   emission=0.;
   base=vec3(.14,.20,.22);
  }
  float tile=float(k-20);
  vec2 tex=(vec2(mod(tile,4.),floor(tile*.25))+clamp(UV,.008,.992))/vec2(4.,8.);
  base*=texture(atlas,tex).rgb;
  base*=.91+.14*a.g;
 }else if(k==1){
  // Roughcast panels with dark expansion joints, water streaks and salt.
  vec2 edge=min(UV,1.-UV);
  float inset=min(edge.x,edge.y);
  float seam=smoothstep(.001,.009,inset);
  base*=mix(.32,1.,seam)*(.56+.46*stain+.32*a.b+grit*.93);
  vec4 wall=surface_tile(relief,st*.565,vec2(0.,1.));
  vec4 streak=texture(field,st*vec2(1.43,.123));
  n=relief_normal(n,p,st,(wall.rg-.5)*1.98);
  base*=1.-.33*exp(-edge.y*15.)*(.46+a.b);
  base*=1.+1.06*(wall.b-.5)-.33*wall.a*(streak.b+.21);
  float salt=1.-smoothstep(.07,.53,p.y+.13*(streak.g-.5));
  base=mix(base,vec3(.236,.229,.194)*(.65+.53*b.r),salt*.63);
  shine=.031+.056*wall.a;
  base=mix(base,vec3(.215,.192,.157),rust*.53);
 }else if(k==2){
  // Road. Two pairs of rails and packed slush at the kerb.
  vec2 xz=p.xz;
  float x=abs(p.x);
  float track=abs(abs(x-1.6)-.762);
  float grooves=texture(field,p.xz*vec2(4.5,.27)).b;
  float drift=.049*sin(p.z*.69)+.15*(a.b-.5)+.046*(grooves-.5);
  float rut=abs(abs(x-3.72+drift)-.71);
  float slush=smoothstep(3.9,5.9,x+1.25*(a.r-.5)+.57*(b.r-.5));
  float ridge=smoothstep(.12,.34,track+.19*(a.b-.5))*.46;
  snow=clamp(slush+ridge*(.15+.85*smoothstep(.29,.72,stain+grit*.59)),0.,1.);
  snow*=.071+.929*smoothstep(.064,.239,rut+.124*grit+.07*(grooves-.5));
  if(x>4.25) snow*=smoothstep(-.32,.19,snow_border(xz)+.41*(b.r-.5)+.28*grit);
  vec4 pitch=surface_tile(relief,p.xz*.323,vec2(0.));
  vec4 ice=surface_tile(relief,p.xz*.52,vec2(1.,0.));
  float water=smoothstep(.354,.573,a.r*.6+b.r*.35+grit*.12-.135*(pitch.a-.5));
  base=mix(vec3(.185,.185,.19),vec3(.092,.112,.12),water);
  // Wheel-polished strips and salt crust between the wet tracks.
  float rubber=1.-smoothstep(.069,.175,rut+.09*grit);
  water=clamp(water+rubber*(.28+.28*grooves),0.,1.);
  base*=.82+1.24*grit+.28*b.r+rubber*(.19*grooves-.13);
  base+=vec3(.087,.078,.06)*smoothstep(.18,.32,rut)*smoothstep(.48,.78,stain);
  // Partly melted tire tracks hold water between the blocks of tread.
  float rib=abs(fract(p.z*7.9+abs(rut)*4.37+grooves*.17)-.5);
  float tread=(1.-smoothstep(.065,.14+fwidth(rib),rib))*rubber;
  base*=1.-.195*tread;
  base*=.98+1.32*(pitch.b-.48);
  float salt=smoothstep(.58,.85,ice.a+.56*(pitch.b-.48)+.17*grit);
  snow=clamp(snow*(.61+.84*ice.a)+salt*(.34-.18*water),0.,1.);
  base=mix(base,vec3(.74,.798,.845)*(.84+grit*.41+.14*a.r+ice.b-.5),snow);
  shine=mix(.19+water*1.04,.082,snow);
  power=mix(18.,142.,water);
  vec2 slope=mix((pitch.rg-.5)*(1.13-1.02*water),ice.rg-.5,snow);
  n=relief_normal(n,p,xz,slope+vec2(b.g-.5,g.g-.5)*(.19-.12*water));
  ao*=.97-.28*smoothstep(5.,5.63,x);
 }else if(k==3){
  snow=1.;
  float crust=texture(field,st*vec2(1.23,3.8)).b;
  base*=.62+.23*a.r+.13*b.r+.59*grit+.18*crust;
  base*=mix(vec3(1.),vec3(.56,.51,.42),smoothstep(.52,.81,stain+.24*crust)*.65);
  shine=.115;
  power=12.;
  vec4 ice=surface_tile(relief,st*.55,vec2(1.,0.));
  base*=.96+.96*(ice.b-.5)+.095*ice.a;
  n=relief_normal(n,p,st,(ice.rg-.5)*1.08+vec2(a.g-.5,b.g-.5)*.17);
  // Shovel cuts expose a continuous grid of slabs, with meltwater and
  // granular snow caught against the edges of the path.
  float border=p.y<.02?snow_border(p.xz):1.;
  if(border<.45){
   float wet=smoothstep(.35,.68,stain+.2*grit);
   vec2 slabs=(p.xz-clearing.xy)/.82+.5;
   vec2 joint=abs(fract(slabs+.003*(g.r-.5))-.5);
   float seam=smoothstep(.002,.014,min(joint.x,joint.y));
   vec3 paving=mix(vec3(.413,.411,.379),vec3(.223,.237,.241),wet);
   paving*=mix(.53,1.,seam)*(.88+.56*grit+.18*g.r);
   float cut=border+.29*(a.b-.5)+.22*(b.r-.5)+.22*grit;
   float bare=1.-smoothstep(-.105,.13,cut);
   paving*=1.-.19*smoothstep(-.34,-.03,cut);
   base*=1.-.19*(1.-smoothstep(.02,.24,abs(cut)));
   vec4 paving_stone=surface_tile(relief,p.xz*.411,vec2(0.));
   paving*=1.02+1.14*(paving_stone.b-.5);
   base=mix(base,paving,bare);
   n=relief_normal(n,p,p.xz,(paving_stone.rg-.5)*.75*bare-(ice.rg-.5)*bare);
   shine=mix(shine,.105+.57*wet,bare);
   power=mix(power,45.,bare);
  }
 }else if(k==4 || k==136){
  // Etched paint, exposed iron and brown oxidation use separate masks.
  vec2 coating=st*.864+.072*(a.rb-.5)+.086*(b.gg-.5);
  vec4 paint=surface_tile(relief,coating,vec2(1.));
  float scale=smoothstep(.42,.96,paint.a+.49*(stain-.52));
  rust=clamp(.46*rust+.76*scale,0.,1.);
  if(p.x>14.1 && (pharmacy || (p.z>27.65 && p.z<48.3)) && p.y<3.)rust*=.18;
  if(k==136)rust*=.51;
  base*=.7+.51*stain+.41*grit+.86*(paint.b-.5);
  base=mix(base,vec3(.35,.163,.083)*(.74+.45*paint.b),rust);
  n=relief_normal(n,p,st,(paint.rg-.5)*1.49);
  shine=.39-.281*rust;
  power=56.-32.*rust;
  if(k==136){
   float grime=1.-smoothstep(.21,.842,p.y+.13*(g.b-.5)+.19*grit);
   base=mix(base,vec3(.225,.207,.19)*(.65+.36*b.g),grime*.72);
   vec3 refl=reflect(-v,n);
   float rim=pow(1.-clamp(abs(dot(n,v)),0.,1.),2.);
   base+=vec3(.157,.193,.228)*(.11+rim)*smoothstep(.03,.31,refl.y);
   shine=.49-.23*grime-.27*rust;
   power=74.-38.*rust;
  }
 }else if(k==5){
  // A cool sky band and condensation on the outside of the panes.
  vec3 reflected=reflect(-v,n);
  float skyline=smoothstep(.114,.27,reflected.y+.046*b.g);
  vec4 streak=texture(field,st*vec2(2.2,.22));
  base*=.51+.21*a.b+.26*b.r+.17*grit+.25*(streak.b-.5);
  base+=vec3(.077,.101,.144)*skyline;
  base+=vec3(.067,.093,.115)*pow(1.-abs(dot(v,n)),2.);
  shine=.65;
  power=90.;
 }else if(k==10){
  vec3 skin=texture(portrait,UV).rgb;
  // The secondary portrait follows the mesh, independent of the camera.
  vec2 profile_uv=(vec2(1184.,608.)+COLOR.rg*vec2(128.,288.))/vec2(1536.,1024.);
  skin=mix(skin,texture(portrait,profile_uv).rgb,COLOR.b);
  base=skin*vec3(1.12,1.08,1.06);
  // Keep the baked nostril and cheek shading, with fine skin relief
  // attached to the front projection. Soften specular on the jaw.
  vec4 pores=texture(field,UV*4.15);
  n=relief_normal(n,p,UV,(pores.gb-.5)*.136);
  shine=.044+.033*pores.a;
  power=41.;
 }else if(k==11){
  if(int(UV2.x+.5)==57){
   vec4 pile=surface_tile(tailoring,st*3.1,vec2(1.,0.));
   n=relief_normal(n,p,st,(pile.rg-.5)*2.12);
   base*=.26+1.95*pile.b+.21*(b.g-.5);
   ao*=.71+.52*pile.a;
   shine=.09;
  }else if(int(UV2.x+.5)==138){
   float edge=pow(1.-clamp(abs(dot(n,v)),0.,1.),2.);
   base+=vec3(.048,.051,.056)*edge;
   shine=.094;
  }else{
   vec4 strands=texture(field,st*vec2(2.2,.51));
   base*=.59+.66*strands.b+.65*(strands.g-.5);
   shine=.055;
  }
  power=23.;
 }else if(k==6){
  // Tangled nap over diagonal yarn. A few grains catch in the shoulder
  // fibres. Pattern and wetness stay on the sleeve through the elbow bend.
  vec4 wool=surface_tile(tailoring,st*2.35,vec2(0.));
  vec4 fleck=texture(field,st*1.52);
  n=relief_normal(n,p,st,(wool.rg-.5)*1.62);
  base*=1.+1.16*(wool.b-.5)+.39*(b.r-.5)+.23*(g.a-.5);
  base*=.97+.19*(a.b-.5);
  float edge=pow(1.-clamp(abs(dot(n,v)),0.,1.),3.);
  base+=vec3(.065,.067,.078)*edge;
  float frost=smoothstep(.683,.886,fleck.g+.42*(wool.b-.5)+.16*(g.r-.5))*smoothstep(.45,.87,n.y);
  base=mix(base,vec3(.75,.78,.8),frost*.68);
  shine=.053+.064*(1.-wool.a);
  power=12.+wool.a*9.;
 }else if(k==12){
  if(abs(UV.y)>2. || abs(UV.x)>2.)st=UV*.004;
  vec4 leather=surface_tile(tailoring,st*4.6,vec2(0.,1.));
  n=relief_normal(n,p,st,(leather.rg-.5)*1.28);
  base*=.93+1.1*(leather.b-.5)+.29*(texture(field,st*1.18).r-.5);
  shine=.146+.24*leather.a;
  power=32.+37.*leather.a;
 }else if(k==7){
  base*=.86+grit*.35;
  shine=.52;
  power=68.;
 }else if(k==9){
  base*=.43+.69*a.b+.3*b.b+.7*grit;
 }else{
  base*=.72+.48*stain+.62*grit;
 }
 if(officer){
  base=textureGrad(portrait,fract(UV),dFdx(UV),dFdy(UV)).rgb*dye.rgb;
  ao=1.;
  emission=0.;
  shine=.072;
 }
 vec3 l=normalize(vec3(-.5,.82,.22));
 float sky=max(0.,dot(n,l));
 vec3 ambient=vec3(.107,.137,.183)*(.86+.38*n.y)+vec3(.109,.145,.186)*sky;
 vec3 light=ambient;
 vec3 steady=vec3(0.);
 vec3 scatter=vec3(0.);
 vec3 spec=vec3(.115,.157,.194)*shine*pow(max(0.,dot(n,normalize(l+v))),power);
 // The shop is lit by a regular grid of paired fluorescent tubes. Use
 // the four adjacent fittings instead of extending the street shadow atlas.
 bool receiver=p.y<2.1 && (k==1 || k==2 || k==3 || k==4 || k==100 || k==101 || k==108 || k==136 || (k==7 && p.y<.14));
 bool interior=p.x>13.45 && p.x<24.75 && (pharmacy || (p.z>27.64 && p.z<48.28)) && p.y<3.02;
 // Feather the two lighting environments through the open doorway.
 // A hard plane cuts a bright horizontal seam across the coat mid-step.
 float shop=interior?1.:0.;
 float door_z=pharmacy?-.46:41.54;
 if((pharmacy || !shop_closed) && p.y<2.52 && abs(p.z-door_z)<1.23 && abs(p.x-13.6)<1.72){
  float aperture=1.-smoothstep(1.02,1.23,abs(p.z-door_z));
  shop=mix(shop,smoothstep(12.05,15.23,p.x),aperture);
 }
 if(shop_closed && interior && !pharmacy){
  light=ambient*.12;
  spec*=.12;
  emission=0.;
 }else if(shop>0.){
  vec2 origin=vec2(15.88,pharmacy?-11.56:29.94);
  vec2 grid=(p.xz-origin)/vec2(3.3,4.);
  vec2 cell=clamp(floor(grid),vec2(0.),vec2(1.,3.));
  light=mix(ambient,vec3(.127,.163,.162)*(.84+.29*n.y),shop);
  float dado=min(min(p.x-14.16,24.26-p.x),pharmacy?10.73-abs(p.z+3.56):min(p.z-27.87,48.11-p.z));
  ao*=1.-.23*shop*(1.-smoothstep(.0,.526,dado));
  if(k==1)base=mix(base,vec3(.678,.635,.517),.38*shop);
  for(int j=0;j<4;j++){
   vec2 id=cell+vec2(float(j%2),float(j/2));
   vec2 lamp=origin+id*vec2(3.3,4.);
   vec3 ray=vec3(lamp.x,2.718,lamp.y)-p;
   ray.z-=clamp(ray.z,-.57,.57);
   float att=1./(1.+.62*dot(ray,ray));
   vec3 ld=normalize(ray);
   vec3 color=mix(vec3(.787,.988,.914),vec3(1.,.872,.69),step(1.5,id.x));
   color*=shop*(.917+.146*sin(id.x*2.7+id.y*4.));
   if(pharmacy)color*=vec3(1.13,1.02,.92);
   else if(id==vec2(1.,2.))color*=.576;
   float visibility=receiver?body_shadow(p,ray,.148):1.;
   light+=color*att*(.139+1.195*max(0.,dot(n,ld)))*visibility;
   spec+=color*att*visibility*shine*.76*pow(max(0.,dot(n,normalize(ld+v))),power);
  }
 }
 if(shop<1.)for(int i=0;i<32;i++){
  if(i>=count) break;
  vec3 ray=lamps[i].xyz-p;
  float r2=dot(ray,ray);
  float att=max(0.,1.-r2*lamps[i].w);
  if(att>0.){
   vec3 ld=normalize(ray);
   vec3 col=energy[i].rgb*(1.-shop)*(energy[i].w==1.?buzz:1.);
   // The patrol car and tram point along +Z. Their lamps throw light
   // onto the road with only a small bounce back toward their own paint.
   if(energy[i].w==3. && !heartbeat){
    vec2 sweep=vec2(sin(time*4.86-.116),cos(time*4.86-.116));
    float cone=pow(max(0.,dot(sweep,-ray.xz/max(.01,length(ray.xz)))),8.);
    float vertical=1.-smoothstep(.37,.95,abs(ld.y));
    // Reduce spill off the bonnet at very close range. The rotating
    // reflector still lights the road without clipping the portrait.
    col*=.116+mix(.79,2.21,smoothstep(2.4,4.6,sqrt(r2)))*cone*vertical;
   }
   if(energy[i].w==2.){
    float z=-ray.z;
    float side=abs(ray.x)/(.738+.438*max(.0,z));
    float cone=(1.-smoothstep(.61,1.29,side))*(1.-smoothstep(.042,.86,-ray.y));
    col*=.112+smoothstep(-.77,.38,z)*(.123+cone*1.27);
   }
   // Dipped beams facing down the negative Z lane. Restrict spill above
   // lamp height and let the existing depth atlas cast the beam shadows.
   if(energy[i].w<0.){
    float reach=max(.0,ray.z);
    float side=abs(ray.x)/(.26+.43*reach);
    float height=abs(ray.y-.115*reach)/(.21+.177*reach);
    float beam=(1.-smoothstep(.42,1.14,side))*(1.-smoothstep(.55,1.19,height));
    col*=.045+beam*(1.+.26*reach)*smoothstep(.0,.63,reach);
   }
   // Pool light beneath the lamps, preserving the vehicle beam cutoff.
   float lum=att*att/(1.+r2*.079);
   if(energy[i].w>=0.)lum*=.94-.43*smoothstep(.15,.83,r2*lamps[i].w);
   float nl=max(0.,dot(n,ld));
   float visibility=lamp_shadow(i,-ray,nl);
   if(receiver && visibility>.115)visibility*=body_shadow(p,ray,.04);
   // Project the canvas onto the pavement beneath the entrance light.
   // The existing baked atlas predates the stretcher.
   if(k==3 && p.y<cot.y && lamps[i].y>cot.y && distance(lamps[i].xz,cot.xz)<1.5){
    float slope=(cot.y-p.y)/ray.y;
    vec2 gap=abs(p.xz+ray.xz*slope-cot.xz)-vec2(.31,.98);
    float penumbra=.024+.19*slope;
    visibility*=mix(.24,1.,smoothstep(-penumbra,penumbra,max(gap.x,gap.y)));
   }
   col*=visibility;
   vec3 diffuse=col*lum*(nl*.88+.12);
   float hl=pow(max(0.,dot(n,normalize(ld+v))),power);
   vec3 highlight=col*att*att*shine*hl*(.3+.7*nl);
   // Keep the doorway pool and its reflections outside the green pulse.
   if(i==entrance_lamp)steady=(base*diffuse+highlight)*ao;
   else{
    light+=diffuse;
    spec+=highlight;
   }
  }
 }
 // The lamps inside the tram add a dim, warm ceiling bounce.
 if(abs(p.x-1.6)<1.213 && abs(p.z+2.5)<6.924 && p.y>1.735 && p.y<2.968){
  float cabin=smoothstep(1.735,2.38,p.y)*.45+.19;
  light+=vec3(.885,.703,.426)*cabin*(.84+.56*n.y);
 }
 if((k==2 || k==3 || k==100 || k==4 || k==7 || k==1) && p.y<.76){
  vec2 diff=p.xz-walker.xz;
  float r2=dot(diff,diff);
  if(r2<1.6){
   ao*=1.-.53*exp(-r2*3.85);
   float dark=max(sole_shadow(p,soles[0],soles[1]),sole_shadow(p,soles[2],soles[3]));
   ao*=1.-dark;
   spec*=1.-.85*dark;
  }
 }
 // Contact at the lips of the pocket and beneath the evidence.
 if(k==6 && abs(p.z-39.56)<.125 && abs(p.x+12.6)<.12 && p.y>1.){
   vec3 shell=vec3(-12.605,1.109,39.562);
   vec3 r=(p-shell)*vec3(1.,.72,.88);
   ao*=.38+.62*smoothstep(.012,.049,length(r));
 }
 // Keep the inspection beam separate for the grocery vision.
 vec3 torch_rgb=vec3(0.);
 if(length(torch_beam)>.01){
   vec3 path=p-torch_origin;
   float len=length(path);
   vec3 axis=normalize(torch_beam);
   float along=dot(path,axis);
   float strength=length(torch_beam);
   float search=smoothstep(.5,2.,strength);
   float narrow=smoothstep(4.6,8.4,strength);
   if(along>.018 && along>.89*len){
    vec3 incoming=-path/max(.001,len);
    float nl=max(0.,dot(n,incoming));
    float radial=length(path-axis*along)/(.024+along);
    float r=radial*mix(1.,1.24,narrow);
    float falloff=1.-smoothstep(.19,.317,r);
    float ring=exp(-abs(r-.255)*68.)*.062+exp(-abs(r-.199)*87.)*.028;
    float cone=.15*(1.-smoothstep(.246,.459,r))+.44*falloff+.41*exp(-r*r*39.)+ring;
    float lum=strength*cone/mix(.31+len*len,5.25+.038*len*len,search);
    float visible=beam_shadow(path,along,nl);
    vec3 bulb=mix(vec3(1.,.948,.804),vec3(.731,.851,1.),smoothstep(.06,.262,r))*lum*visible;
    torch_rgb=bulb*(base*(.13+.87*nl)+shine*pow(max(0.,dot(n,normalize(v+incoming))),power))*ao;
   }
   // Integrate snow and mist only on unobstructed parts of the beam.
   vec3 start=CAMERA_POSITION_WORLD-torch_origin;
   float span=min(11.,d);
   float haze=0.;
   for(int j=0;j<6;j++){
     vec3 q=start-v*(span*(float(j)+.5)/6.);
     float z=dot(q,axis);
     float radius=.07+max(0.,z)*.27;
     vec3 lateral=q-axis*z;
     float density=1.-smoothstep(.04,1.,dot(lateral,lateral)/(radius*radius));
     if(z>.11 && density>0.){
      if(torch_projection>.1)density*=smoothstep(z-.08,z+.04,blocker(torch_uv(q,z)));
      haze+=smoothstep(.0,.32,z)*density/(1.+z*z*.44);
     }
   }
   scatter=vec3(.045,.048,.053)*haze*span/6.*min(3.,strength);
 }
 vec3 toward=key_position-p;
 float length2=dot(toward,toward);
 vec3 keydir=normalize(toward);
 vec3 bounce=key_tint/(1.+length2*1.6);
 light+=bounce*(.22+.78*max(0.,dot(n,keydir)));
 spec+=bounce*shine*.38*pow(max(0.,dot(n,normalize(keydir+v))),power);
 // Directional skylight on shoulders, brim, collar and back. Light along
 // the contour is strongest on upward-facing fibres and falls off in folds.
 if(uniform_cloth || k==10 || k==12 || k==102 || UV2.x==103.){
  float top=max(0.,dot(n,normalize(vec3(.48,.79,-.56))));
  float catch_light=pow(1.-clamp(abs(dot(n,v)),0.,1.),2.);
  light+=mix(vec3(.126,.171,.218),vec3(.052,.073,.071),shop)*(.67+top+.46*catch_light);
  if(k==10 || k==102)light+=vec3(.062,.042,.033)*(1.-.59*shop);
 }
 vec3 rgb=base*light*ao+spec*ao+base*abs(emission)*(emission<0.?buzz:1.);
 if(k==10)rgb+=base*vec3(.073,.057,.043)*ao;
 if(k==6 || k==11){
  float rim=pow(1.-clamp(abs(dot(n,v)),0.,1.),2.);
  rgb+=vec3(.098,.143,.18)*rim*(.7+.3*n.y)*ao;
  rgb+=vec3(.049,.061,.082)*base*ao;
 }
 if(heartbeat){
  // The beacon, signs and flashlight all follow the same green double beat.
  rgb=vec3(dot(rgb+torch_rgb,vec3(.3,.55,.15)))*level_light;
  scatter*=level_light;
 }else{
  if(level_light.g<1. && !(reflector && length(torch_beam)>.01)){
   // Let even red and blue lamps contribute to the green illumination.
   rgb=mix(rgb,vec3(dot(rgb,vec3(.3,.55,.15))),.45)*level_light;
  }
  rgb+=torch_rgb;
 }
 rgb+=steady;
 if(entrance_bulb)rgb=base*emission;
 float fog=1.-exp(-.013*d-.00049*d*d);
 vec3 excess=max(rgb-.56,vec3(0.));
 rgb=min(rgb,vec3(.56))+.33*(1.-exp(-excess*3.03));
 rgb=mix(rgb,fog_tint(-v)*level_light,fog*(1.-.76*shop))+scatter;
 ALBEDO=rgb;
}
