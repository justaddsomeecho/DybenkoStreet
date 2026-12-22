shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D depths : filter_nearest, repeat_disable;
uniform sampler2D field : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grocery_print : source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D portrait : source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D atlas : source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform vec4 lamps[32];
uniform vec4 energy[32];
uniform int count;
uniform float buzz = 1.0;
uniform vec3 walker;
uniform vec3 cot;
uniform vec4 clearing;
uniform vec4 paths[12];
uniform sampler2D cards : source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform vec3 key_position;
uniform vec3 key_tint;
uniform vec3 torch_origin;
uniform vec3 torch_beam;
varying vec3 world;
varying vec3 normal_world;
varying vec3 local;
varying vec3 local_n;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 local=VERTEX;
 local_n=NORMAL;
}
vec3 fog_tint(vec3 dir){
 return mix(vec3(.132,.178,.161),vec3(.024,.047,.055),smoothstep(-.05,.56,dir.y));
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
float body_shadow(vec3 p,vec3 ray){
 vec2 offset=walker.xz-p.xz;
 float t=clamp(dot(offset,ray.xz)/max(.001,dot(ray.xz,ray.xz)),0.,1.);
 float h=p.y+t*ray.y;
 float dist=length(offset-ray.xz*t);
 float width=mix(.205,.277,smoothstep(.15,.55,h))-.15*smoothstep(1.43,1.56,h);
 float penumbra=.04+.075*length(offset);
 return 1.-.86*(1.-smoothstep(width-penumbra,width+penumbra,dist))*(1.-smoothstep(1.68,1.84,h));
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
void fragment(){
 vec3 n=normalize(normal_world);
 vec3 v=normalize(CAMERA_POSITION_WORLD-world);
 vec3 p=world;
 float d=distance(CAMERA_POSITION_WORLD,p);
 int k=int(UV2.x+.5);
 vec3 base=COLOR.rgb;
 float ao=COLOR.a;
 float emission=UV2.y;
 float shine=.035;
 float power=18.;
 vec3 an=abs(local_n);
 vec2 st=(an.y>.66)?local.xz:((an.x>an.z)?vec2(local.z,-local.y):vec2(local.x,-local.y));
 // Ment's packed atlas supplies the portrait, insignia and wool samples.
 // UV stays attached to the garment when the skeleton bends.
 if(k>=53 && k<=57){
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
 }
 vec4 a=texture(field,st*.198);
 vec4 b=texture(field,st*.759+.43);
 vec4 g=texture(field,st*3.35);
 float grit=b.g*.5+a.g*.28+g.a*.22-.5;
 float stain=a.r*.54+b.r*.23+a.b*.23;
 float rust=smoothstep(.72,.86,stain+grit*.65);
 float snow=0.;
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
 }else if(k==53 || k==54){
  vec3 refl=reflect(-v,n);
  float skyline=smoothstep(.15,.24,refl.y+.075*a.g);
  base*=.85+.22*a.r+.12*grit;
  if(k==54){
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
 }else if(k==100 || k==101){
  // Terrazzo floor and glazed green dado, with narrow mortar joints.
  vec2 plane=k==100?p.xz:st;
  vec2 tile=plane/(k==100?.49:.173);
  vec2 gap=abs(fract(tile)-.5);
  float inset=.5-max(gap.x,gap.y);
  float grout=smoothstep(.002,.016+fwidth(inset),inset);
  vec2 index=floor(tile);
  float tone=fract(sin(dot(index,vec2(36.2,75.4)))*374.35);
  base*=.91+.13*tone+.21*grit;
  if(k==100){
   base*=.84+.24*texture(field,plane*3.1).b;
   if(mod(index.x+index.y,2.)<.5)base*=vec3(.68,.75,.73);
   // Speckled perimeter border.
   if(abs(p.x-15.)<.22 || abs(p.x-23.)<.22)base*=vec3(.46,.61,.57);
  }
  base=mix(base*.44,base,grout);
  shine=(.13+.14*stain)*grout;
  power=42.;
 }else if(k>=60 && k<100){
  int id=k-60;
  vec2 pos=clamp(UV,.008,.992);
  vec2 tex;
  if(id<32)tex=(vec2(float(id%4),float(id/4))+pos)/vec2(4.,9.);
  else tex=(vec2(float(id-32),16.)+pos)/vec2(8.,18.);
  base*=texture(grocery_print,tex).rgb*(.95+.12*a.r);
  shine=.023;
 }else if(k>=20){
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
  base*=1.-.33*exp(-edge.y*15.)*(.46+a.b);
  base=mix(base,vec3(.215,.192,.157),rust*.53);
 }else if(k==2){
  // Road. Two pairs of rails and packed slush at the kerb.
  vec2 xz=p.xz;
  float x=abs(p.x);
  float track=abs(abs(x-1.6)-.762);
  float rut=abs(abs(x-3.72)-.71);
  float slush=smoothstep(3.9,5.9,x+1.25*(a.r-.5)+.57*(b.r-.5));
  float ridge=smoothstep(.12,.34,track+.19*(a.b-.5))*.46;
  snow=clamp(slush+ridge*(.15+.85*smoothstep(.29,.72,stain+grit*.59)),0.,1.);
  snow*=smoothstep(.085,.29,rut+.08*grit+.035*(a.b-.5));
  if(x>4.25) snow*=smoothstep(-.32,.19,snow_border(xz)+.41*(b.r-.5)+.28*grit);
  float water=smoothstep(.42,.57,a.r*.6+b.r*.35+grit*.12);
  base=mix(vec3(.185,.185,.19),vec3(.092,.112,.12),water);
  // Wheel-polished strips and salt crust between the wet tracks.
  float rubber=1.-smoothstep(.11,.21,rut+.044*grit);
  float grooves=texture(field,p.xz*vec2(4.5,.27)).b;
  water=clamp(water+rubber*(.28+.28*grooves),0.,1.);
  base*=.73+1.29*grit+.28*b.r+rubber*(.22*grooves-.26);
  base+=vec3(.087,.078,.06)*smoothstep(.18,.32,rut)*smoothstep(.48,.78,stain);
  base=mix(base,vec3(.77,.83,.85)*(.83+grit*.61+.18*a.r),snow);
  shine=mix(.21+water*.98,.065,snow);
  power=mix(24.,115.,water);
  n=normalize(n+vec3(b.g-.5,0.,g.g-.5)*(.21-.12*water));
  ao*=.97-.28*smoothstep(5.,5.63,x);
 }else if(k==3){
  snow=1.;
  float crust=texture(field,st*vec2(1.23,3.8)).b;
  base*=.62+.23*a.r+.13*b.r+.59*grit+.18*crust;
  base*=mix(vec3(1.),vec3(.56,.51,.42),smoothstep(.52,.81,stain+.24*crust)*.65);
  shine=.115;
  power=12.;
  n=normalize(n+vec3(a.g-.5,b.r-.5,b.g-.5)*.24);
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
   base=mix(base,paving,bare);
   shine=mix(shine,.105+.57*wet,bare);
   power=mix(power,45.,bare);
  }
 }else if(k==4){
  // Painted iron
  base*=.69+.45*stain+.41*grit;
  base=mix(base,vec3(.28,.155,.095),rust*.9);
  shine=.36;
  power=40.;
 }else if(k==5){
  // Cold glass
  base*=.43+.42*a.b+.26*b.r+.32*grit;
  base+=vec3(.067,.093,.115)*pow(1.-abs(dot(v,n)),2.);
  shine=.65;
  power=90.;
 }else if(k==10){
  vec3 skin=texture(portrait,UV).rgb;
  // The secondary portrait follows the mesh, independent of the camera.
  vec2 profile_uv=(vec2(1184.,608.)+COLOR.rg*vec2(128.,288.))/vec2(1536.,1024.);
  skin=mix(skin,texture(portrait,profile_uv).rgb,COLOR.b);
  base=skin*vec3(1.12,1.08,1.06);
  // Break up the portrait highlights without moving the painted features.
  float pore=texture(field,UV*47.).g-.5;
  n=normalize(n+vec3(pore,g.g-.5,b.b-.5)*.064);
  shine=.042;
  power=36.;
  power=30.;
 }else if(k==11){
  vec4 strands=texture(field,st*vec2(2.2,.51));
  base*=.59+.66*strands.b+.65*(strands.g-.5);
  shine=.057;
  power=27.;
 }else if(k==6){
  // Felt, wool and seams, mapped in the limb's own space.
  base*=.82+.21*b.r+.56*(g.g-.5)+.24*(g.a-.5);
  base+=vec3(.045,.054,.06)*pow(1.-abs(dot(n,v)),3.);
  vec4 weave=texture(field,st*4.12);
  float crease=sin(local.y*49.+local.x*21.+5.5*b.r);
  vec2 bias=vec2(st.x+st.y,st.y-st.x);
  vec4 nap=texture(field,bias*vec2(.48,2.4));
  float twill=texture(field,bias*vec2(2.6,.59)).b;
  float wear=smoothstep(.57,.84,nap.r*.56+twill*.44+grit*.28);
  base=mix(base,base*vec3(1.33,1.26,1.19),wear);
  base*=.86+.25*twill+.31*(nap.g-.5);
  n=normalize(n+vec3(nap.g-.5,weave.g-.5,nap.b-.5)*.23);
  base*=.96+.095*crease+.36*(weave.g-.5);
  // Fine diagonal yarn and damp nap on the officer's wool, fixed in UV space.
  if(UV2.x>52.5){
    float thread=(UV.x+UV.y*.68)*3.1;
    float yarn=sin(thread)*exp(-1.6*fwidth(thread));
    base*=.96+.115*yarn+.18*(nap.r-.5);
  }
  float frost=smoothstep(.635,.89,nap.g+.27*(g.r-.5)+.19*(twill-.5))*smoothstep(.41,.86,n.y);
  base=mix(base,vec3(.75,.78,.8),frost*.81);
  shine=.068;
 }else if(k==12){
  base*=.74+.34*g.r+.41*(g.g-.5)+.2*b.b;
  vec4 grain=texture(field,st*1.18);
  base*=.69+.51*grain.r+.17*grain.b;
  n=normalize(n+vec3(grain.g-.5,grain.b-.5,g.g-.5)*.22);
  shine=.083+.21*grain.r;power=33.;
 }else if(k==7){
  base*=.86+grit*.35;
  shine=.52;
  power=68.;
 }else if(k==9){
  base*=.43+.69*a.b+.3*b.b+.7*grit;
 }else{
  base*=.72+.48*stain+.62*grit;
 }
 vec3 l=normalize(vec3(-.5,.82,.22));
 float sky=max(0.,dot(n,l));
 vec3 ambient=vec3(.079,.111,.114)*(.78+.36*n.y)+vec3(.082,.109,.106)*sky;
 vec3 light=ambient;
 vec3 scatter=vec3(0.);
 vec3 spec=vec3(.115,.157,.194)*shine*pow(max(0.,dot(n,normalize(l+v))),power);
 // The shop is lit by a regular grid of paired fluorescent tubes. Use
 // the four adjacent fittings instead of extending the street shadow atlas.
 bool interior=p.x>13.45 && p.x<24.75 && p.z>27.64 && p.z<48.28 && p.y<3.02;
 if(interior){
  vec2 grid=(p.xz-vec2(15.88,29.94))/vec2(3.3,4.);
  vec2 cell=clamp(floor(grid),vec2(0.),vec2(1.,3.));
  light=vec3(.185,.222,.185)*(.86+.31*n.y);
  for(int j=0;j<4;j++){
   vec2 id=cell+vec2(float(j%2),float(j/2));
   vec2 lamp=vec2(15.88,29.94)+id*vec2(3.3,4.);
   vec3 ray=vec3(lamp.x,2.718,lamp.y)-p;
   ray.z-=clamp(ray.z,-.57,.57);
   float att=1./(1.+.62*dot(ray,ray));
   vec3 ld=normalize(ray);
   vec3 color=mix(vec3(.81,1.,.89),vec3(1.,.87,.66),step(1.5,id.x));
   float visibility=p.y<.09?body_shadow(p,ray):1.;
   light+=color*att*(.21+1.48*max(0.,dot(n,ld)))*visibility;
   spec+=color*att*shine*pow(max(0.,dot(n,normalize(ld+v))),power);
  }
 }else for(int i=0;i<32;i++){
  if(i>=count) break;
  vec3 ray=lamps[i].xyz-p;
  float r2=dot(ray,ray);
  float att=max(0.,1.-r2*lamps[i].w);
  if(att>0.){
   vec3 ld=normalize(ray);
   vec3 col=energy[i].rgb*mix(1.,buzz,max(energy[i].w,0.));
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
   if(p.y<.09 && (k==2 || k==3))visibility*=body_shadow(p,ray);
   // Project the canvas onto the pavement beneath the entrance light.
   // The existing baked atlas predates the stretcher.
   if(k==3 && p.y<cot.y && lamps[i].y>cot.y && distance(lamps[i].xz,cot.xz)<1.5){
    float slope=(cot.y-p.y)/ray.y;
    vec2 gap=abs(p.xz+ray.xz*slope-cot.xz)-vec2(.31,.98);
    float penumbra=.024+.19*slope;
    visibility*=mix(.24,1.,smoothstep(-penumbra,penumbra,max(gap.x,gap.y)));
   }
   col*=visibility;
   light+=col*lum*(nl*.88+.12);
   float hl=pow(max(0.,dot(n,normalize(ld+v))),power);
   spec+=col*att*att*shine*hl*(.3+.7*nl);
  }
 }
 if(k==2 || k==3 || k==100){
  vec2 diff=p.xz-walker.xz;
  ao*=1.-.79*exp(-dot(diff,diff)*4.)*step(p.y,.24);
 }
 // Contact at the lips of the pocket and beneath the evidence.
 if(k==6 && abs(p.z-39.56)<.125 && abs(p.x+12.6)<.12 && p.y>1.){
   vec3 shell=vec3(-12.605,1.109,39.562);
   vec3 r=(p-shell)*vec3(1.,.72,.88);
   ao*=.38+.62*smoothstep(.012,.049,length(r));
 }
 if(length(torch_beam)>.01){
   vec3 path=p-torch_origin;
   float len=length(path);
   float alignment=dot(normalize(path),normalize(torch_beam));
   float cone=smoothstep(.91,.995,alignment)*.17+smoothstep(.974,.992,alignment)*.64+smoothstep(.992,.999,alignment)*.19;
   // Integrate light in the blowing snow only between the eye and the surface.
   vec3 axis=normalize(torch_beam);
   vec3 start=CAMERA_POSITION_WORLD-torch_origin;
   float span=min(11.,d);
   float haze=0.;
   for(int j=0;j<6;j++){
     vec3 q=start-v*(span*(float(j)+.5)/6.);
     float along=dot(q,axis);
     float radius=.07+max(0.,along)*.24;
     vec3 radial=q-axis*along;
     float density=1.-smoothstep(.04,1.,dot(radial,radial)/(radius*radius));
     haze+=smoothstep(.0,.32,along)*density/(1.+along*along*.44);
   }
   scatter=vec3(.036,.048,.045)*haze*span/6.*min(3.,length(torch_beam));
   float strength=length(torch_beam);
   float search=smoothstep(.5,2.,strength);
   float narrow=smoothstep(4.6,8.4,strength);
   cone=mix(cone,cone*.17+.83*smoothstep(.986,.998,alignment),narrow);
   float lum=strength*cone/mix(.31+len*len,5.6+.053*len*len,search);
   vec3 bulb=vec3(.94,1.,.91)*lum;
   light+=bulb*(.19+.81*max(0.,dot(n,-normalize(path))));
   spec+=bulb*shine*pow(max(0.,dot(n,normalize(v-normalize(path)))),power);
 }
 vec3 toward=key_position-p;
 float length2=dot(toward,toward);
 vec3 keydir=normalize(toward);
 vec3 bounce=key_tint/(1.+length2*1.6);
 light+=bounce*(.22+.78*max(0.,dot(n,keydir)));
 spec+=bounce*shine*.38*pow(max(0.,dot(n,normalize(keydir+v))),power);
 vec3 rgb=base*light*ao+spec*ao+base*abs(emission)*(emission<0.?buzz:1.);
 if(k==10)rgb+=base*vec3(.073,.057,.043);
 if(k==6 || k==11){
  float rim=pow(1.-clamp(abs(dot(n,v)),0.,1.),2.);
  rgb+=vec3(.069,.101,.091)*rim*(.7+.3*n.y);
  rgb+=vec3(.047,.054,.049)*base;
 }
 float fog=1.-exp(-.018*d-.00048*d*d);
 vec3 excess=max(rgb-.56,vec3(0.));
 rgb=min(rgb,vec3(.56))+.33*(1.-exp(-excess*3.03));
 rgb=mix(rgb,fog_tint(-v),interior?fog*.24:fog)+scatter;
 ALBEDO=rgb;
}
