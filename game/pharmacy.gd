extends RefCounted
# In the storefront frame +Z faces the street.
const Batch=preload("res://batch.gd")
const CENTRE=-3.56
const HALF_WIDTH=10.93
const DOOR_Z=CENTRE+3.1
const GREEN=Color("#16504a")
const MINT=Color("#94b5a2")
const CREAM=Color("#e4d7b6")
const PAPER=Color("#fff2cf")
const WALNUT=Color("#693927")
const OAK=Color("#a56a46")
const DARK=Color("#302621")
const CHROME=Color("#a9aaa0")
const BRASS=Color("#cb9c54")
var world
var storefront:Transform3D
var doors=[]
var opened=false
var b
var glass
var shade
var rng=RandomNumberGenerator.new()
var shelves=PackedVector3Array()
var dispensing_window:Vector3

static func in_frontage(z):
 return absf(z-CENTRE)<HALF_WIDTH

static func inside(p):
 return p.x>13.4 and p.x<24.75 and in_frontage(p.z)

static func entered(previous,current):
 return previous.x<=14.36 and current.x>14.36 and absf(current.z-DOOR_Z)<1.22

func build(w,frame):
 world=w
 storefront=frame
 rng.seed=471988
 b=Batch.new(w.winter)
 b.transform=frame
 glass=Batch.new(w.glazing)
 shade=Batch.new(w.contact)
 facade()
 room()
 finish("АПТЕКА • storefront and hall",false)
 for i in 12:
  cabinet(Vector3((i-5.5)*1.62,0,-9.6),0.,i)
  if i%4==3:finish("АПТЕКА • dispensary "+str(i/4+1))
 for side in [-1,1]:
  for i in 4: cabinet(Vector3(side*10.36,0,-7.95+i*1.62),-side*PI/2,i+side+2)
  finish("АПТЕКА • side cabinets "+str(side))
 # Leave the ends open so the player can walk behind the counters.
 for i in 9:
  counter(Vector3((i-4)*1.68,0,-7.02),0.,i)
 for i in 3:counter(Vector3(-7.17,0,-5.76+i*1.68),PI/2,9+i)
 finish("АПТЕКА • prescription counters")
 waiting_area()
 finish("АПТЕКА • waiting area")
 glass.finish(w,"АПТЕКА • glass")
 shade.finish(w,"АПТЕКА • contact shadows")
 b=null
 glass=null
 shade=null

func open_doors():
 for i in doors.size():
  var side=2*i-1
  doors[i].transform=storefront*Transform3D(Basis(Vector3.UP,side*(PI-1.376)),Vector3(3.1+side*1.335,0,1.483))

func open():
 if opened:return
 opened=true
 open_doors()
 var vrach=preload("res://vrach.gd").new()
 vrach.name="Vrach"
 vrach.transform=storefront
 world.add_child(vrach)
 vrach.prepare(shelves,dispensing_window)
 world.vrach=vrach

func finish(title,details=true):
 var mesh=b.finish(world,title)
 if details:
  mesh.visibility_range_end=49.
  mesh.visibility_range_end_margin=3.
 var frame=b.transform
 b=Batch.new(world.winter)
 b.transform=frame

func solid(p,size,camera_only=false):
 world.solid(b.transform*p,size,b.transform.basis.get_euler().y,camera_only)

func contact(p,width,depth):
 shade.transform=b.transform
 shade.shadow(Vector3(p.x,.027,p.z),width,depth,.81)

func pane(p,u,v,kind=0):
 glass.transform=b.transform
 glass.quad(p,u,v,Color.WHITE,kind)

func print_card(p,width,height,tile,emit=.06):
 b.quad(p,Vector3.RIGHT*width*.5,Vector3.UP*height*.5,PAPER,160+tile,emit)

func notice(p,width,height,tile):
 b.box(p,Vector3(width+.049,height+.049,.039),WALNUT,108)
 print_card(p+Vector3.BACK*.021,width,height,tile,.13)

func facade():
 # Fluted enamel fascia with raised milk-glass lettering.
 b.box(Vector3(0,3.81,2.61),Vector3(9.9,.97,.18),GREEN,4)
 for i in range(-18,19):
  b.box(Vector3(i*.268,3.81,2.709),Vector3(.019,.94,.024),Color("#367064"),4)
 for y in [3.36,4.264]:b.box(Vector3(0,y,2.723),Vector3(9.9,.034,.058),CHROME,7)
 for i in 6:
  b.push(Vector3((i-2.5)*1.36,3.81,2.81))
  letter("АПТЕКА"[i])
  b.pop()
 for x in [-4.43,4.43]:
  for size in [Vector3(.51,.15,.11),Vector3(.15,.51,.11)]:
   b.box(Vector3(x,3.81,2.804),size,Color("#78ffb4"),0,1.35)
 for ends in [[-HALF_WIDTH,1.88],[4.32,HALF_WIDTH]]:
  var width=ends[1]-ends[0]
  var x=(ends[0]+ends[1])*.5
  solid(Vector3(x,1.5,.87),Vector3(width,3.,.24))
  b.box(Vector3(x,.3,.69),Vector3(width,.61,.29),GREEN,101)
  b.box(Vector3(x,2.85,.79),Vector3(width,.32,.28),GREEN,4)
  b.box(Vector3(x,.59,.56),Vector3(width,.071,.73),CREAM)
 for side in [-1,1]:
  b.box(Vector3(side*10.825,1.5,.43),Vector3(.21,3.,1.02),GREEN,4)
  b.box(Vector3(3.1+side*1.378,1.48,.88),Vector3(.335,2.96,.14),GREEN,4)
  door(side)
 b.box(Vector3(3.1,2.735,.84),Vector3(2.46,.47,.21),GREEN,4)
 solid(Vector3(3.1,2.735,.84),Vector3(2.46,.47,.21))
 b.box(Vector3(3.1,.022,.39),Vector3(2.44,.012,1.08),CHROME,4)
 for j in 17:b.box(Vector3(3.1,.032,.87-j*.059),Vector3(2.36,.01,.036),DARK)
 for i in range(-3,4):
  if i==1:continue
  var x=i*3.1
  for dx in [-1.527,1.527]:b.box(Vector3(x+dx,1.65,.91),Vector3(.118,2.1,.15),GREEN,4)
  for y in [.66,2.29,2.7]:b.box(Vector3(x,y,.94),Vector3(3.,.067,.086),CHROME,7)
  for dx in [-.737,.737]:pane(Vector3(x+dx,1.69,.932),Vector3.RIGHT*.732,Vector3.UP*1.024,2)
 notice(Vector3(5.43,1.67,.972),.52,.62,6)

func stroke(x,y,width,height,angle=0.):
 b.push(Vector3(x,y,0),Vector3(0,0,angle))
 b.box(Vector3.ZERO,Vector3(width,height,.115),CREAM,0,.32)
 b.box(Vector3(0,0,.064),Vector3(width,height,.024),PAPER,0,1.36)
 b.pop()

func letter(c):
 match c:
  "А":
   for s in [-1,1]:stroke(.115*s,0,.094,.741,.345*s)
   stroke(0,-.116,.36,.086)
  "П":
   for s in [-1,1]:stroke(.228*s,0,.099,.718)
   stroke(0,.31,.41,.098)
  "Т":
   stroke(0,-.04,.102,.64)
   stroke(0,.31,.615,.098)
  "Е":
   stroke(-.205,0,.10,.718)
   for y in [-.313,0.,.313]:stroke(.038,y,.41 if y else .34,.092)
  "К":
   stroke(-.213,0,.10,.718)
   stroke(.031,.153,.102,.544,-.86)
   stroke(.066,-.15,.102,.486,.756)

func door(side):
 b.box(Vector3(3.1+side*1.22,1.25,.905),Vector3(.103,2.5,.23),CHROME,7)
 # Move the frame, glass, handles and collision together, as at the grocery.
 var door_body=StaticBody3D.new()
 door_body.name="Аптека • door "+str(side)
 door_body.transform=storefront*Transform3D(Basis.IDENTITY,Vector3(3.1+side*.59,0,.905))
 world.add_child(door_body)
 doors.append(door_body)
 var shape=CollisionShape3D.new()
 shape.shape=BoxShape3D.new()
 shape.shape.size=Vector3(1.18,2.46,.15)
 shape.position.y=1.25
 door_body.add_child(shape)
 var leaf=Batch.new(world.winter)
 for x in [-.546,.546]:leaf.box(Vector3(x,1.25,0),Vector3(.09,2.46,.088),GREEN,4)
 for y in [.185,1.04,2.43]:
  leaf.box(Vector3(0,y,0),Vector3(1.02,.33 if y<.5 else .088,.085),GREEN,4)
 for x in [-.49,.49]:leaf.box(Vector3(x,1.37,0),Vector3(.021,2.04,.045),CHROME,7)
 var pane_glass=Batch.new(world.glazing)
 pane_glass.quad(Vector3(0,1.37,0),Vector3.RIGHT*.49,Vector3.UP*1.02,Color.WHITE)
 pane_glass.finish(door_body,"Glass")
 for z in [-.111,.111]:
  for y in [1.01,1.43]:leaf.rod(Vector3(-side*.375,y,0),Vector3(-side*.375,y,z),.024,CHROME)
  leaf.rod(Vector3(-side*.375,.99,z),Vector3(-side*.375,1.45,z),.025,BRASS,-1,9,7,0.,true)
 leaf.finish(door_body,"Frame")

func room():
 b.quad(Vector3(0,.023,-4.53),Vector3.RIGHT*10.83,Vector3.FORWARD*5.48,Color("#cab095"),100)
 b.box(Vector3(0,3.028,-4.53),Vector3(21.86,.16,10.99),CREAM)
 solid(Vector3(0,3.028,-4.53),Vector3(21.86,.16,10.99))
 for wall in [[0.,-10.07,0.,21.86],[-10.83,-4.55,PI/2,11.],[10.83,-4.55,-PI/2,11.]]:
  b.push(Vector3(wall[0],0,wall[1]),Vector3(0,wall[2],0))
  var size=Vector3(wall[3],3.05,.20)
  b.box(Vector3(0,1.5,0),size,CREAM,1)
  solid(Vector3(0,1.5,0),size)
  b.box(Vector3(0,.74,.121),Vector3(size.x,1.46,.04),MINT,101)
  for h in [.086,1.46,2.864]:
   b.box(Vector3(0,h,.14),Vector3(size.x,.053 if h>1. else .163,.046),GREEN)
  b.pop()
 for x in [-6.,0.,6.]:
  b.box(Vector3(x,2.858,-4.51),Vector3(.39,.19,10.91),CREAM,1)
  var p=Vector3(x,1.48,-4.45)
  solid(p,Vector3(.46,2.96,.46))
  b.box(p,Vector3(.39,2.96,.39),CREAM,1)
  b.box(Vector3(x,.641,p.z),Vector3(.412,1.268,.412),MINT,101)
  for y in [.074,1.29]:b.box(Vector3(x,y,p.z),Vector3(.442,.093,.442),GREEN)
  contact(p,1.32,1.32)
 for z in [-1.65,-4.95,-8.25]:
  for x in [-8.,-4.,0.,4.,8.]:
   b.box(Vector3(x,2.838,z),Vector3(1.67,.168,.407),CHROME,4)
   for dz in [-.088,.088]:
    b.rod(Vector3(x-.78,2.735,z+dz),Vector3(x+.78,2.735,z+dz),.035,Color("#fffde0"),-1,8,0,1.86,true)
   for dx in [-.79,.79]:b.box(Vector3(x+dx,2.765,z),Vector3(.053,.133,.361),CREAM)
 for sign in [[-7.3,4],[-3.2,0],[8.2,5]]:
  notice(Vector3(sign[0],2.586,-9.84),2.86,.336,sign[1])
 # Thin horizontal battens along the top of the dispensary cabinets.
 for y in [2.36,2.411,2.462]:
  b.box(Vector3(2.94,y,-9.587),Vector3(6.69,.041,.556),WALNUT,108)

func cabinet(p,yaw,index):
 b.push(p,Vector3(0,yaw,0))
 var working=yaw==0. and absf(p.x)<6.
 var frame=OAK if index%3==0 else WALNUT
 solid(Vector3(0,1.15,0),Vector3(1.62,2.3,.61))
 contact(Vector3.ZERO,2.36,1.4)
 b.box(Vector3(0,.375,0),Vector3(1.607,.735,.57),frame,108,0.,.61)
 b.box(Vector3(0,1.49,-.231),Vector3(1.57,1.544,.047),CREAM,0,0.,.56)
 for col in 4:
  for row in 3:
   var x=(col-1.5)*.394
   var y=.20+.212*row
   b.box(Vector3(x,y,.294),Vector3(.38,.196,.03),CREAM if index%4==1 else OAK,108)
   b.box(Vector3(x,y,.32),Vector3(.143,.064,.017),BRASS,7)
   b.box(Vector3(x,y+.005,.33),Vector3(.115,.033,.007),PAPER)
   b.box(Vector3(x,y-.032,.343),Vector3(.118,.019,.032),DARK)
 for x in [-.78,.78]:b.box(Vector3(x,1.514,0),Vector3(.052,1.596,.56),frame,108)
 b.box(Vector3(0,2.303,0),Vector3(1.617,.084,.602),frame,108)
 for row in 5:
  var y=.745+row*.303
  b.box(Vector3(0,y,0),Vector3(1.51,.026,.477),CREAM)
  b.box(Vector3(0,y,.226),Vector3(1.51,.037,.03),frame,108)
  for group in 3:
   if rng.randf()<.17:continue
   var item=rng.randi_range(0,5)
   var count=rng.randi_range(2,4)
   for i in count:
    var pos=Vector3((group-1)*.49+(i-1.5)*.112,y+.013,.105+rng.randf_range(-.036,.025))
    medicine(pos,item)
    if working and group==0 and i==1 and row in [1,2]:
     shelves.append(p+pos+Vector3(0,.09,.04))
   b.box(Vector3((group-1)*.49,y,.249),Vector3(.128,.052,.009),PAPER)
 for x in [-.732,.012,.732]:
  b.box(Vector3(x,1.513,.26),Vector3(.028,1.494,.027),CHROME,7)
 # Leave the left sliding pane open at the working cabinets.
 if working:pane(Vector3(.366,1.512,.264),Vector3.RIGHT*.366,Vector3.UP*.747)
 else:pane(Vector3(0,1.512,.264),Vector3.RIGHT*.732,Vector3.UP*.747)
 if index%4==1:plant(Vector3(-.25,2.345,0),.64)
 b.pop()

func medicine(p,item):
 if item in [1,4]:
  var tint=Color("#703518") if item==4 else Color("#375341")
  b.rod(p,p+Vector3.UP*.135,.046,tint,-1,8,7)
  b.rod(p+Vector3.UP*.135,p+Vector3.UP*.158,.046,tint,.024,8,7)
  b.rod(p+Vector3.UP*.158,p+Vector3.UP*.187,.026,CREAM if item==4 else DARK,-1,8,0,0.,true)
  print_card(p+Vector3(0,.072,.047),.073,.081,10+item)
 else:
  var height=[.069,0.,.134,.167,0.,.217][item]
  var count=3 if item==0 else 1
  for i in count:
   var centre=p+Vector3.UP*(i+.5)*height
   b.box(centre,Vector3(.102,height,.085),CREAM)
   print_card(centre+Vector3.BACK*.043,.101,height*.98,10+item)

func counter(p,yaw,index):
 b.push(p,Vector3(0,yaw,0))
 solid(Vector3(0,.52,0),Vector3(1.68,1.,.79))
 contact(Vector3.ZERO,2.48,1.66)
 b.box(Vector3(0,.396,0),Vector3(1.679,.75,.709),DARK,108)
 for side in [-1,1]:
  for dx in [-.416,.416]:
   b.box(Vector3(dx,.442,side*.356),Vector3(.817,.602,.025),CREAM,0,0.,.74)
 b.box(Vector3(0,.757,0),Vector3(1.677,.057,.752),WALNUT,108)
 b.box(Vector3(0,.789,0),Vector3(1.62,.02,.68),MINT)
 for dx in [-.812,.812]:
  for dz in [-.349,.349]:
   b.box(Vector3(dx,.902,dz),Vector3(.029,.31,.031),CHROME,7)
  pane(Vector3(dx,.91,0),Vector3.FORWARD*.345,Vector3.UP*.127)
 for dz in [-.357,.357]:
  b.box(Vector3(0,1.045,dz),Vector3(1.678,.046,.069),WALNUT,108)
  pane(Vector3(0,.906,dz),Vector3.RIGHT*.817,Vector3.UP*.124)
 pane(Vector3(0,1.055,0),Vector3.RIGHT*.832,Vector3.FORWARD*.336)
 for i in 8:
  var x=(i-3.5)*.188
  var item=rng.randi_range(0,5)
  for row in 2:
   if rng.randf()>.22:medicine(Vector3(x,.799,.162-row*.325),item)
  b.box(Vector3(x,.81,.298),Vector3(.121,.026,.012),PAPER)
 if index in [5,7]:
  # Prescription window, with a slot for passing papers under the screen.
  if index==7:dispensing_window=p+Vector3(0,.018,-.78)
  solid(Vector3(0,1.6,.137),Vector3(1.68,1.15,.42))
  for x in [-.816,.816]:
   b.box(Vector3(x,1.592,.1),Vector3(.044,1.082,.563),WALNUT,108)
  for x in [-.424,.424]:
   b.box(Vector3(x,1.7,.34),Vector3(.032,.88,.036),CHROME,7)
  pane(Vector3(0,1.69,.342),Vector3.RIGHT*.801,Vector3.UP*.416)
  b.box(Vector3(0,1.267,.34),Vector3(1.64,.027,.039),CHROME,7)
  b.box(Vector3(0,2.131,.12),Vector3(1.68,.112,.622),WALNUT,108)
  notice(Vector3(0,2.112,.453),1.38,.228,1 if index==5 else 2)
  b.box(Vector3(0,1.065,.36),Vector3(1.66,.044,.39),OAK,108)
  b.box(Vector3(-.26,1.093,.372),Vector3(.192,.012,.227),PAPER)
  for line in 7:
   b.box(Vector3(-.26,1.1,.33+line*.018),Vector3(.14,.001,.002),DARK)
  b.rod(Vector3(-.12,1.094,.31),Vector3(-.067,1.094,.445),.006,GREEN,-1,6,0,0.,true)
 elif index==2:
  balance()
 elif index==3:
  register()
 elif index in [0,4,8,11]:
  plant(Vector3(.46,1.062,0),.9)
  solid(Vector3(.46,1.418,0),Vector3(.39,.73,.39),true)
 b.pop()

func balance():
 # A small equal-arm balance, with two suspended pans on the worktop.
 solid(Vector3(0,1.34,0),Vector3(.76,.58,.32),true)
 b.box(Vector3(0,1.089,0),Vector3(.434,.067,.265),WALNUT,108)
 b.rod(Vector3(0,1.12,0),Vector3(0,1.655,0),.026,BRASS,.014,10,7,0.,true)
 b.rod(Vector3(-.29,1.54,0),Vector3(.29,1.54,0),.016,BRASS,-1,10,7)
 for side in [-1,1]:
  var p=Vector3(.267*side,1.19,0)
  b.rod(p,p+Vector3.UP*.036,.057,BRASS,.128,16,7,0.,true)
  for i in 3:
   var rim=Vector3(.124,.035,0).rotated(Vector3.UP,i*TAU/3)
   b.rod(p+rim,p+Vector3.UP*.35,.003,CHROME,-1,4,7)

func register():
 solid(Vector3(0,1.33,0),Vector3(.67,.54,.64))
 b.box(Vector3(0,1.141,0),Vector3(.63,.159,.593),DARK,108)
 b.box(Vector3(0,1.143,.295),Vector3(.606,.12,.028),MINT,4)
 b.rod(Vector3(0,1.14,.309),Vector3(0,1.14,.346),.025,BRASS,-1,9,7,0.,true)
 b.box(Vector3(0,1.335,.06),Vector3(.532,.238,.391),MINT,4)
 b.box(Vector3(0,1.483,.117),Vector3(.496,.133,.204),CREAM,4)
 b.box(Vector3(0,1.487,.223),Vector3(.391,.082,.022),DARK)
 for i in 5:
  b.box(Vector3(.075*i-.15,1.487,.239),Vector3(.045,.054,.013),PAPER)
 for i in 9:
  for j in 3:b.box(Vector3(i*.05-.2,1.253,-.171-j*.049),Vector3(.033,.061,.033),CREAM if i<7 else GREEN)
 notice(Vector3(0,1.341,.278),.39,.109,3)

func plant(p,scale):
 b.push(p)
 b.rod(Vector3.ZERO,Vector3.UP*.24*scale,.112*scale,Color("#a45331"),.156*scale,12,0,0.,true)
 b.rod(Vector3.UP*.2*scale,Vector3.UP*.245*scale,.168*scale,OAK,-1,12)
 b.rod(Vector3.UP*.243*scale,Vector3.UP*.246*scale,.154*scale,DARK,-1,12,0,0.,true)
 for i in 15:
  var angle=i*2.4
  var leaf=Vector3(cos(angle),0,sin(angle))
  var start=Vector3.UP*.24*scale
  var reach=rng.randf_range(.19,.433)*scale
  var joint=start+Vector3.UP*rng.randf_range(.12,.48)*scale+leaf*reach*.26
  b.rod(start,joint,.006*scale,GREEN,-1,4)
  var tint=[Color("#326035"),Color("#638240"),Color("#26513a")][i%3]
  var mid=joint+leaf*reach*.45+Vector3.UP*.056*scale
  var tip=joint+leaf*reach-Vector3.UP*.107*scale
  for side in [-1,1]:
   var edge=mid+(leaf.cross(Vector3.UP)*side*.075-Vector3.UP*.047)*scale
   var n=(edge-joint).cross(tip-joint).normalized()*side
   var k=b.vertices.size()
   for v in [joint,mid,tip,edge]:b.vertex(v,n,tint,Vector2.ZERO,Vector2.ZERO)
   b.indices.append_array(PackedInt32Array([k,k+1,k+3,k+1,k+2,k+3]))
 b.pop()

func waiting_area():
 for x in [-9.3,-3.1,0.,6.2,9.3]:
  b.push(Vector3(x,0,.048))
  solid(Vector3(0,.393,0),Vector3(2.66,.753,.62))
  b.box(Vector3(0,.351,0),Vector3(2.54,.665,.559),MINT,101)
  b.box(Vector3(0,.691,0),Vector3(2.66,.061,.62),WALNUT,108)
  contact(Vector3.ZERO,3.54,1.51)
  plant(Vector3(.899,.723,0),1.22)
  if x!=6.2:
   notice(Vector3(-.393,1.183,0),.623,.891,8 if x<0 else 7)
   b.push(Vector3(-.393,1.183,-.024),Vector3(0,PI,0))
   print_card(Vector3.ZERO,.623,.891,9)
   b.pop()
  solid(Vector3(0,1.197,0),Vector3(2.66,1.,.633),true)
  b.pop()
 for x in [-3.1,8.85]:
  b.push(Vector3(x,0,-1.62))
  solid(Vector3(0,.452,0),Vector3(2.47,.867,.66))
  contact(Vector3.ZERO,3.49,1.63)
  for dx in [-.962,.962]:
   for dz in [-.211,.211]:
    b.box(Vector3(dx,.237,dz),Vector3(.042,.439,.042),DARK,4)
   b.box(Vector3(dx,.621,.242),Vector3(.044,.562,.045),DARK,4)
  for i in 5:b.box(Vector3(0,.47,i*.106-.212),Vector3(2.41,.054,.097),OAK,108)
  for h in [.689,.827]:b.box(Vector3(0,h,.206),Vector3(2.41,.121,.043),OAK,108)
  b.pop()
 for side in [-1,1]:
  b.push(Vector3(10.667*side,0,-1.393),Vector3(0,-side*PI/2,0))
  notice(Vector3(0,1.88,0),.78,1.158,7 if side>0 else 8)
  b.pop()
 b.push(Vector3(0,2.114,-4.186))
 b.rod(Vector3.FORWARD*.065,Vector3.ZERO,.253,DARK,-1,32,0,0.,true)
 b.rod(Vector3.ZERO,Vector3.BACK*.014,.231,PAPER,-1,32,0,.12,true)
 for i in 12:
  b.push(Vector3.ZERO,Vector3(0,0,i*TAU/12.))
  b.box(Vector3(0,.191,.018),Vector3(.014,.047,.006),DARK)
  b.pop()
 for angle in [-1.25,-1.73]:
  b.push(Vector3.ZERO,Vector3(0,0,angle))
  b.box(Vector3(0,.065,.024),Vector3(.015,.194 if angle< -1.5 else .136,.006),DARK)
  b.pop()
 b.pop()
