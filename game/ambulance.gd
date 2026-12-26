extends RefCounted
# RAF forwarding cab, in metres. The local nose is +Z. Position the hatch
# just beyond the end of the railing, opposite the shovelled landing.
const PARK=Vector3(-4.33,0,35.04)
const PIPE=Vector3(.66,.216,-2.505)
const IDLE=Vector3(0,.68,1.24)
const ENAMEL=Color("#eeeada")
const RED=Color("#bd1b17")
const GLASS=Color("#18262c")
const FROST=Color("#b7c8c8")
const RUBBER=Color("#171a1c")
const TRIM=Color("#575b59")
const CHROME=Color("#c1c6be")
const LAMP=Color("#ffe3a7")
const CROSS=Color("#bc201c")
const TYRE_Y=.348
const AXLES=[-1.30,1.33]
var b
var world

static func street(p:Vector3)->Vector3:
 return PARK+Vector3(-p.x,p.y,-p.z)

func build(district):
 b=district.b
 world=district.w
 b.push(PARK,Vector3(0,PI,0))
 district.solid(Vector3(0,1.015,0),Vector3(1.954,2.03,4.92))
 district.occlusion(Vector3(0,.014,0),3.94,8.48,.99)
 b.box(Vector3(0,.52,0),Vector3(1.406,.57,4.62),RUBBER)
 # The shoulder line, nose, windscreen and roof use separate slopes.
 district.shell([[.35,.706,2.354,-2.345,.07],[.788,.707,2.37,-2.37,.07]],ENAMEL)
 district.shell([[.778,.975,2.37,-2.37,.109],[.89,.975,2.37,-2.37,.109],
  [1.15,.975,2.215,-2.37,.114],[1.934,.895,1.656,-2.155,.10],
  [1.99,.875,1.621,-2.131,.137],[2.028,.821,1.555,-2.077,.163],
  [2.057,.659,1.471,-1.993,.183]],ENAMEL)
 district.shell([[1.928,.917,1.67,-2.17,.104],[1.95,.918,1.66,-2.164,.106]],CHROME,7)
 for s in [-1,1]:
  skirt(s)
  for z in AXLES:
   wheel(s,z)
   district.occlusion(Vector3(s*.82,.011,z),.75,1.17,.95)
  windows(s)
  fittings(s)
 nose()
 roof()
 rear()
 b.pop()

# Rounded gasket outlines follow the slope of each individual panel.
func pane(corners,radius,c,kind=4,emit=0.):
 var mid=Vector3.ZERO
 for p in corners:mid+=p*.25
 var n=(corners[1]-corners[0]).cross(corners[3]-corners[0]).normalized()
 var start=b.vertices.size()
 b.vertex(mid,n,c,Vector2(mid.x,mid.y),Vector2(kind,emit))
 for j in 4:
  var p=corners[j]
  var a=p+p.direction_to(corners[(j+3)%4])*radius
  var d=p+p.direction_to(corners[(j+1)%4])*radius
  for i in 5:
   var t=i*.25
   var q=a.lerp(p,t).lerp(p.lerp(d,t),t)
   b.vertex(q,n,c,Vector2(q.x,q.y),Vector2(kind,emit))
 for i in 20:
  b.indices.append_array(PackedInt32Array([start,start+1+(i+1)%20,start+1+i]))

func panel(p,u,v,r,c,kind=4,emit=0.):
 pane([p-u-v,p+u-v,p+u+v,p-u+v],r,c,kind,emit)

# White letters on paint, or dark type on the enamel registration plates.
func marking(p,u,v,y,h,c):
 var n=u.cross(v).normalized()
 var start=b.vertices.size()
 for xy in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.RIGHT]:
  var uv=Vector2(.01+.98*xy.x,(y+2+(h-4)*xy.y)/1024.)
  b.vertex(p+u*(2*xy.x-1)+v*(1-2*xy.y),n,c,uv,Vector2(52,0))
 b.face(start,start+1,start+2,start+3)

func emblem(p,u,v,r):
 var n=u.cross(v).normalized()
 for i in 36:
  var a=i*TAU/36.
  var d=(i+1)*TAU/36.
  b.rod(p+r*(u*cos(a)+v*sin(a)),p+r*(u*cos(d)+v*sin(d)),.006,CROSS,-1,6)
 b.quad(p+n*.002,u*r*.72,v*r*.235,CROSS,4)
 b.quad(p+n*.003,u*r*.235,v*r*.72,CROSS,4)

func skirt(s):
 # Recessed, open wheel housings cut directly into the lower side walls.
 var bottom=[Vector2(-2.268,.344)]
 for z in AXLES:
  for i in 25:
   var a=PI*(1.-i/24.)
   bottom.append(Vector2(z+.428*cos(a),TYRE_Y+.432*sin(a)))
 bottom.append(Vector2(2.268,.344))
 for i in range(1,bottom.size()):
  var a=bottom[i-1]
  var d=bottom[i]
  var start=b.vertices.size()
  for pt in [a,Vector2(a.x,.793),Vector2(d.x,.793),d]:
   b.vertex(Vector3(s*.975,pt.y,pt.x),Vector3.RIGHT*s,ENAMEL,Vector2.ZERO,Vector2(4,0),.78+.22*pt.y)
  b.face(start,start+1,start+2,start+3)
  var p=Vector3(s*.976,a.y,a.x)
  var q=Vector3(s*.976,d.y,d.x)
  b.rod(p,q,.017,ENAMEL,-1,8,4)
  if a.y>.35 or d.y>.35:
   b.quad((p+q)*.5-Vector3(s*.126,0,0),Vector3(s*.126,0,0),(q-p)*.5,RUBBER)
 for end in [-1,1]:
  var center=Vector3(s*.84,.566,end*2.174)
  b.box(center,Vector3(.254,.448,.18),ENAMEL,4)
  b.push(Vector3(s*.916,.565,end*2.313),Vector3(0,s*end*PI*.25,0))
  b.box(Vector3.ZERO,Vector3(.04,.446,.16),ENAMEL,4)
  b.pop()
  b.box(Vector3(s*.791,.563,end*2.31),Vector3(.18,.445,.11),ENAMEL,4)
  b.box(Vector3(s*.803,.563,end*2.11),Vector3(.17,.451,.298),ENAMEL,4)
 b.box(Vector3(s*.977,.432,0),Vector3(.018,.026,1.736),CHROME,7)
 # Red cab door extending forward of the leading arch.
 for i in 12:
  var a=i*PI/24.
  var d=(i+1)*PI/24.
  var start=b.vertices.size()
  for t in [a,d]:
   var z=1.33+.47*cos(t)
   b.vertex(Vector3(s*.979,TYRE_Y+.47*sin(t),z),Vector3.RIGHT*s,RED,Vector2.ZERO,Vector2(4,0))
   b.vertex(Vector3(s*.979,.859,z),Vector3.RIGHT*s,RED,Vector2.ZERO,Vector2(4,0))
  b.face(start,start+1,start+3,start+2)
 b.box(Vector3(s*.978,.603,1.929),Vector3(.007,.51,.26),RED,4)
 b.box(Vector3(s*.978,.825,1.045),Vector3(.007,.068,.59),RED,4)

func wheel(s,z):
 var hub=Vector3(s*.836,TYRE_Y,z)
 var axis=Vector3.RIGHT*s
 # Rolled sidewall, steel rim, mounting holes and dished chrome cap.
 for part in [[-.102,-.079,.311,.348,RUBBER],[-.079,.073,.348,.348,RUBBER],
  [.073,.107,.348,.312,RUBBER],[.107,.11,.312,.234,RUBBER],
  [.11,.115,.237,.217,ENAMEL],[.115,.096,.217,.207,TRIM],
  [.096,.109,.207,.143,ENAMEL],[.109,.131,.151,.139,CHROME]]:
  b.rod(hub+axis*part[0],hub+axis*part[1],part[2],part[4],part[3],40,7)
 b.rod(hub-axis*.081,hub+axis*.095,.221,TRIM,-1,36,7,0,true)
 for i in 12:
  var a=TAU*i/12.
  var p=hub+axis*.101+Vector3(0,.176*cos(a),.176*sin(a))
  b.rod(p,p+axis*.016,.013,RUBBER,-1,10,4,0,true)
 b.oval(hub+axis*.127,Vector3(.036,.14,.14),CHROME,7,32,14)
 b.box(Vector3(.843*s,.246,z-.385),Vector3(.222,.259,.023),RUBBER)

func flank(s,y,z,offset=.0):
 return Vector3(s*(.975-maxf(y-1.15,0.)*.08/.784+offset),y,z)

func windows(s):
 var u=Vector3(0,0,-s)
 var up=Vector3(-s*.08/.784,1,0).normalized()
 b.box(Vector3(s*.978,.985,-.098),Vector3(.009,.289,4.318),RED,4)
 marking(flank(s,.985,-.923,.011),u*1.117,Vector3.UP*.096,0,104,RED)
 marking(flank(s,.987,1.302,.012),u*.175,Vector3.UP*.149,108,328,RED)
 marking(flank(s,.91,1.857,.012),u*.144,Vector3.UP*.048,628,128,RED)
 # A red A-pillar around the trapezoidal cab side glass.
 var cab=[.751,1.127,2.084,1.897,1.546]
 for window in [[-2.153,1.201,-.43,1.866,-.43],[-.356,1.201,.668,1.866,.668],cab]:
  var front=window==cab
  for layer in ([-1,0,1] if front else [0,1]):
   var inset=layer*.022+(.058 if front else 0.)
   var low=window[1]+inset
   var high=window[3]-inset
   var x0=window[0]+inset
   var x1=window[2]-inset-(.05 if front and layer>=0 else 0.)
   var x2=window[4]-inset
   var x3=x0+(.178 if window[0]<-2. else .0)
   var c=RED if layer<0 else (RUBBER if layer==0 else (GLASS if front else FROST))
   var push=.012+.005*layer
   var corners=[flank(s,low,x1,push),flank(s,low,x0,push),flank(s,high,x3,push),flank(s,high,x2,push)]
   if s<0:corners.reverse()
   pane(corners,.052,c,134 if layer==1 else 4)
 b.rod(flank(s,1.225,-1.385,.021),flank(s,1.851,-1.385,.021),.012,CHROME)
 b.rod(flank(s,1.218,1.42,.022),flank(s,1.814,1.42,.022),.013,TRIM)
 emblem(flank(s,1.53,-.913,.026),u,up,.146)
 for z in [-2.114,-.394,.72]:
  b.rod(flank(s,.458,z,.01),flank(s,1.15,z,.01),.005,TRIM)
  if z>-.5:b.rod(flank(s,1.15,z,.01),flank(s,1.911,z,.01),.005,TRIM)
 for z in ([.862,.536] if s<0 else [.862]):
  b.box(flank(s,1.053,z,.029),Vector3(.054,.032,.157),RUBBER)
  b.box(flank(s,1.06,z,.045),Vector3(.031,.024,.15),CHROME,7)

func fittings(s):
 b.rod(Vector3(s*.969,1.19,1.89),Vector3(s*1.102,1.28,1.91),.018,TRIM)
 b.box(Vector3(1.106*s,1.347,1.892),Vector3(.164,.236,.065),RUBBER,4)
 b.box(Vector3(1.106*s,1.347,1.855),Vector3(.143,.21,.012),CHROME,134)
 b.rod(Vector3(.919*s,1.71,-2.07),Vector3(.939*s,1.846,-2.231),.018,TRIM)
 b.oval(Vector3(.937*s,1.864,-2.246),Vector3(.088,.09,.081),ENAMEL,7)
 b.rod(Vector3(.937*s,1.864,-2.302),Vector3(.937*s,1.864,-2.322),.066,CHROME,-1,18,7,0,true)

func nose():
 var up=Vector3.UP
 var right=Vector3.RIGHT
 var slope=Vector3(0,1,-.559/.784)
 var normal=right.cross(slope).normalized()
 for layer in 3:
  var corners=[]
  for t in [Vector2(-1,0),Vector2(1,0),Vector2(1,1),Vector2(-1,1)]:
   var y=lerpf(1.183+.014*layer,1.888-.014*layer,t.y)
   var x=t.x*(lerpf(.852,.795,t.y)-.016*layer)
   corners.append(Vector3(x,1.15,2.215)+slope*(y-1.15)+normal*(.006+.004*layer))
  pane(corners,.089,[CHROME,RUBBER,GLASS][layer],135 if layer==2 else 4)
 for x in [-.42,.39]:
  var pivot=Vector3(x-.103,1.154,2.249)
  var joint=Vector3(x+.14,1.158,2.242)+slope*.106
  b.rod(pivot,joint,.011,TRIM)
  b.rod(joint-right*.292-slope*.039,joint+right*.255+slope*.034,.013,RUBBER)
 var hood=Vector3(0,1.02,2.299)
 for s in [-1,1]:
  b.quad(hood+right*.238*s,right*.068,Vector3(0,.13,-.0775),RED,4)
 # Inset grille, louvers, badge and two rectangular tungsten headlamps.
 panel(Vector3(0,.738,2.376),right*.866,up*.163,.079,CHROME,7)
 panel(Vector3(0,.738,2.386),right*.853,up*.151,.069,RUBBER)
 for i in 8:
  b.box(Vector3(0,.62+i*.033,2.402),Vector3(1.061,.012,.024),TRIM,7)
 for x in [-.52,-.30,-.066,.066,.30,.52]:
  b.box(Vector3(x,.738,2.411),Vector3(.012,.28,.018),TRIM,7)
 b.box(Vector3(0,.737,2.431),Vector3(.11,.077,.022),Color("#bb873c"),7)
 for s in [-1,1]:
  var center=Vector3(.69*s,.74,2.402)
  panel(center,right*.146,up*.123,.065,TRIM)
  panel(center+Vector3.BACK*.008,right*.122,up*.089,.045,CHROME,7)
  panel(center+Vector3.BACK*.014,right*.105,up*.073,.034,LAMP,7,2.65)
  for i in range(-4,5):
   b.box(center+Vector3(i*.019,0,.017),Vector3(.003,.128,.004),LAMP,7,1.2)
  var light=b.transform*(center+Vector3.BACK*.072)
  world.glow(light,LAMP,2.85,1.34)
  world.lamp(light,LAMP,1.52,12.,false,true)
  b.box(Vector3(.787*s,.511,2.376),Vector3(.129,.106,.045),Color("#ff8817"),7,.46)
  b.box(Vector3(.345*s,.511,2.372),Vector3(.611,.098,.03),RUBBER)
  b.rod(Vector3(.503*s,.536,2.397),Vector3(.503*s,.536,2.504),.094,TRIM,-1,24,7,0,true)
  b.rod(Vector3(.503*s,.536,2.505),Vector3(.503*s,.536,2.521),.078,CHROME,-1,24,7,.13,true)
 bumper(1)

func bumper(s):
 b.push(Vector3.ZERO,Vector3(0,PI if s<0 else 0.,0))
 b.box(Vector3(0,.374,2.413),Vector3(1.912,.112,.128),TRIM,7)
 b.box(Vector3(0,.43,2.41),Vector3(1.871,.013,.124),CHROME,7)
 for x in [-.923,.923]:b.box(Vector3(x,.375,2.34),Vector3(.137,.139,.31),RUBBER)
 var p=Vector3(0,.383,2.489) if s>0 else Vector3(0,.554,2.39)
 b.box(p,Vector3(.566,.148,.029),RUBBER)
 marking(p+Vector3.BACK*.017,Vector3.RIGHT*.269,Vector3.UP*.065,440,184,RUBBER)
 b.pop()

func roof():
 # Unlit blue rotating beacon and a forward-facing loudspeaker.
 b.box(Vector3(0,2.08,1.26),Vector3(.572,.099,.49),ENAMEL,4)
 b.loft(Vector3(0,2.123,1.22),[[0.,.11,.11],[.067,.096,.096],[.073,.089,.089]],CHROME,7)
 b.loft(Vector3(0,2.19,1.22),[[0.,.093,.093],[.125,.089,.089],[.164,.068,.068],[.178,.002,.002]],Color("#154996"),7,24,0,.21)
 b.rod(Vector3(0,2.156,1.38),Vector3(0,2.156,1.605),.059,ENAMEL,.119,28,4)
 b.rod(Vector3(0,2.156,1.577),Vector3(0,2.156,1.61),.086,RUBBER,.1,28,4,0,true)
 b.rod(Vector3(0,2.156,1.602),Vector3(0,2.156,1.635),.036,CHROME,-1,18,7,0,true)
 for s in [-1,1]:
  var p=Vector3(s*.619,2.138,1.363)
  b.rod(p-Vector3.UP*.122,p,.027,TRIM)
  b.rod(p,p+Vector3.BACK*.087,.072,ENAMEL,.094,22,4,0,true)
  emblem(p+Vector3.BACK*.094,Vector3.RIGHT,Vector3.UP,.071)
 for z in [-1.76,-1.37,-.98,-.59,-.2,.19,.58]:
  b.box(Vector3(0,2.059,z),Vector3(1.189,.016,.028),ENAMEL,4)

func rear():
 var right=Vector3.LEFT
 var up=Vector3(0,1,.215/.784)
 var hatch=Vector3(0,1.15,-2.381)
 for s in [-1,1]:
  # Continue the stripe across the bevel of the rear doors.
  b.quad(Vector3(.924*s,.985,-2.318),Vector3(-s*.061,0,-.061),Vector3.UP*(.1445*s),RED,4)
  b.box(Vector3(s*.8,.985,-2.374),Vector3(.156,.292,.022),RED,4)
  b.box(Vector3(s*.252,.957,-2.384),Vector3(.132,.398,.018),RED,4)
  b.box(Vector3(s*.719,.798,-2.383),Vector3(.009,.715,.018),TRIM)
  b.rod(hatch+right*.719*s,hatch+right*.692*s+up*.742,.006,TRIM)
  b.box(Vector3(s*.816,.639,-2.383),Vector3(.138,.422,.048),RUBBER)
  for i in 4:
   var c=[RED,CHROME,Color("#831510"),Color("#e79d36")][i]
   b.box(Vector3(s*.816,.491+i*.098,-2.411),Vector3(.119,.093,.025),c,7,1.73 if i==0 else .03)
  var pos=b.transform*Vector3(.816*s,.492,-2.47)
  world.glow(pos,Color("#ff2210"),1.03,1.12)
  world.lamp(pos,Color("#ff2410"),.41,2.09)
 var window=hatch+.38*up
 panel(window,right*.653,up*.31,.069,RUBBER)
 panel(window+Vector3.FORWARD*.007,right*.629,up*.286,.053,FROST,134)
 emblem(window+Vector3.FORWARD*.02,right,up.normalized(),.148)
 b.box(Vector3(0,.692,-2.397),Vector3(.198,.037,.063),CHROME,7)
 b.box(Vector3(0,.451,-2.387),Vector3(1.44,.012,.015),TRIM)
 bumper(-1)
 b.rod(PIPE+Vector3.BACK*.655,PIPE,.036,TRIM,-1,16,7)
 b.rod(PIPE+Vector3.BACK*.014,PIPE-Vector3.BACK*.001,.028,RUBBER,-1,16,4,0,true)
