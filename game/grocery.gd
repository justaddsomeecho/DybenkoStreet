extends RefCounted
# Coordinates in the storefront frame. +Z points out towards the tracks.
const Batch=preload("res://batch.gd")
const DOOR_Z=41.54
const HALF=1.22
const CREAM=Color("#e2d8b8")
const ENAMEL=Color("#98bfad")
const TEAL=Color("#245a52")
const STEEL=Color("#858f8b")
const DARK=Color("#302c26")
const WOOD=Color("#975433")
const RED=Color("#982a1a")
const IVORY=Color("#fff6d8")
var b
var glass
var world
var rng=RandomNumberGenerator.new()

static func inside(p):
 return p.x>13.4 and p.x<24.75 and p.z>27.65 and p.z<48.3

func solid(p,size):
 world.solid(b.transform*p,size,b.transform.basis.get_euler().y)

func fixture(p,size,c,k=0):
 b.box(p,size,c,k,0.,.61)
 if p.y-size.y*.5<.06 and size.x<7.:
  world.shade.transform=b.transform
  world.shade.shadow(Vector3(p.x,.027,p.z),size.x+1.01,size.z+1.04,.84)
 solid(p,size)

func print_card(p,width,height,tile,emit=.06):
 b.quad(p,Vector3.RIGHT*width*.5,Vector3.UP*height*.5,IVORY,60+tile,emit)

func placard(p,width,tile):
 var h=.36
 for x in [-1,1]:
  var a=p+Vector3(x*width*.37,0,0)
  b.rod(a,Vector3(a.x,2.95,a.z),.008,STEEL)
 b.box(p,Vector3(width+.055,h+.055,.057),DARK)
 for yaw in [0.,PI]:
  b.push(p,Vector3(0,yaw,0))
  print_card(Vector3(0,0,.03),width,h,tile,.26)
  b.pop()

func pane(p,u,v):
 glass.transform=b.transform
 glass.quad(p,u,v,Color.WHITE)

func build(w,frame,paint):
 world=w
 rng.seed=1988
 b=Batch.new(w.winter)
 b.transform=frame
 var mat=StandardMaterial3D.new()
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.albedo_color=Color(.43,.64,.65,.13)
 glass=Batch.new(mat)
 entrance(paint)
 room()
 for i in 3:
  aisle(-6.86+i*3.25,[5,6,7][i])
 bread()
 deli(-6.98,0)
 deli(-.93,13)
 dairy()
 juice()
 checkout()
 shopping_baskets()
 ceiling_fan()
 clock_face()
 b.finish(w,"Гастроном • sales floor")
 glass.finish(w,"Гастроном • display glass")

func entrance(paint):
 for ends in [[-10.93,3.1-HALF],[3.1+HALF,10.93]]:
  var x=(ends[0]+ends[1])*.5
  fixture(Vector3(x,1.68,.37),Vector3(ends[1]-ends[0],3.36,.91),paint,4)
  b.box(Vector3(x,1.48,-.10),Vector3(ends[1]-ends[0],2.96,.07),ENAMEL)
 fixture(Vector3(3.1,2.94,.37),Vector3(HALF*2, .84,.91),paint,4)
 print_card(Vector3(3.1,2.7,.84),1.08,.27,11,.48)
 b.push(Vector3(3.1,2.63,-.16),Vector3(0,PI,0))
 print_card(Vector3.ZERO,1.2,.27,9,.68)
 b.pop()
 for side in [-1,1]:
  var x=3.1+side*HALF
  b.box(Vector3(x,1.255,.36),Vector3(.11,2.51,1.07),TEAL,4)
  # Doors stand open against the jambs. Keep both camera and player out of the panes.
  b.push(Vector3(x,0,1.41),Vector3(0,-side*PI/2,0))
  solid(Vector3(0,1.215,0),Vector3(1.17,2.43,.09))
  for edge in [-.54,.54]:
   b.box(Vector3(edge,1.235,0),Vector3(.092,2.43,.09),TEAL,4)
  for y in [.31,1.08,2.4]:
   b.box(Vector3(0,y,0),Vector3(1.,.55 if y<.5 else .10,.088),TEAL,4)
  pane(Vector3(0,1.45,0),Vector3.RIGHT*.5,Vector3.UP*.9)
  for z in [-.095,.095]:
   b.rod(Vector3(-.44,1.1,z),Vector3(.44,1.1,z),.026,CREAM)
   for a in [-.42,.42]:b.rod(Vector3(a,1.1,0),Vector3(a,1.1,z),.024,STEEL)
  b.pop()
 b.box(Vector3(3.1,.022,.39),Vector3(2.36,.012,1.08),STEEL,4)
 for j in 17:b.box(Vector3(3.1,.032,.87-j*.059),Vector3(2.3,.01,.036),DARK)
 for i in range(-3,4):
  if i==1:continue
  var x=i*3.10
  b.box(Vector3(x,1.63,-.15),Vector3(2.96,2.04,.037),Color("#27474a"),5,.14)
  for slat in range(13):
   b.box(Vector3(x,2.62-.115*slat,-.186),Vector3(2.91,.068,.025),Color("#58726a"),4)
  for dx in [-1.46,0.,1.46]:b.box(Vector3(x+dx,1.63,-.21),Vector3(.052,2.07,.048),CREAM)
  b.box(Vector3(x,.625,-.23),Vector3(3.01,.067,.25),CREAM)

func room():
 fixture(Vector3(-.5,1.5,-10.07),Vector3(20.8,3.1,.20),CREAM,1)
 for x in [-10.68,9.7]:fixture(Vector3(x,1.5,-5.),Vector3(.21,3.1,10.1),CREAM,1)
 fixture(Vector3(-.5,3.03,-5.),Vector3(20.7,.16,10.25),Color("#d3ccb0"))
 b.quad(Vector3(-.5,.023,-5.),Vector3.RIGHT*10.25,Vector3.FORWARD*5.,Color("#b7ad95"),100)
 for i in range(11):
  b.box(Vector3(-10.5+i*2.,2.915,-5.),Vector3(.093,.08,9.94),CREAM)
 for z in [-1.65,-4.95,-8.25]:
  for x in [-8.5,-4.5,-.5,3.5,7.5]:
   b.box(Vector3(x,2.825,z),Vector3(1.81,.16,.37),STEEL,4)
   for dz in [-.085,.085]:
    b.rod(Vector3(x-.85,2.735,z+dz),Vector3(x+.85,2.735,z+dz),.036,Color("#d7fff1"),-1,8,0,1.85,true)
 for p in [Vector3(-10.55,0,-5),Vector3(9.56,0,-5),Vector3(-.5,0,-9.94)]:
  var size=Vector3(20.1,1.42,.05) if p.z< -9. else Vector3(.05,1.42,9.89)
  b.box(p+Vector3.UP*.72,size,ENAMEL,101)
  b.box(p+Vector3.UP*1.45,Vector3(size.x+.05,.06,size.z+.05),TEAL)
  b.box(p+Vector3.UP*.08,Vector3(size.x+.03,.15,size.z+.03),DARK)
 # Stockroom door behind the sales counters.
 b.box(Vector3(2.1,1.1,-9.87),Vector3(1.37,2.2,.14),TEAL,4)
 b.box(Vector3(2.1,1.69,-9.79),Vector3(.91,.67,.042),Color("#35443d"),5)
 b.rod(Vector3(2.54,.9,-9.74),Vector3(2.54,1.16,-9.74),.027,STEEL)

func packet(p,tile,h=.22,width=.142):
 b.box(p+Vector3.UP*h*.5,Vector3(width,h,.125),CREAM)
 print_card(p+Vector3(0,h*.53,.064),width*.97,h*.83,16+tile)
 b.box(p+Vector3(0,h,.0),Vector3(width,.015,.11),WOOD if tile%2 else TEAL)

func bottle(p,tint,juice_bottle=false):
 var h=.208 if juice_bottle else .154
 b.loft(p,[[0.,.044,.044],[.012,.051,.051],[h,.051,.051],[h+.032,.022,.022],[h+.07,.019,.019]],tint,5,9)
 b.rod(p+Vector3.UP*(h+.065),p+Vector3.UP*(h+.08),.023,RED if juice_bottle else STEEL,-1,8,7,0.,true)
 b.rod(p+Vector3.UP*.045,p+Vector3.UP*.118,.052,CREAM,-1,9)
 print_card(p+Vector3(0,.084,.053),.073,.065,30 if juice_bottle else 27)

func aisle(x,dept):
 b.push(Vector3(x,0,-4.14))
 fixture(Vector3(0,.81,0),Vector3(.81,1.62,3.56),TEAL,4)
 placard(Vector3(0,2.23,1.63),1.57,dept)
 for side in [-1,1]:
  b.push(Vector3(side*.4,0,0),Vector3(0,PI*.5*side,0))
  for j in 5:
   var y=.22+.342*j
   b.box(Vector3(0,y,.102),Vector3(3.58,.043,.245),CREAM)
   b.box(Vector3(0,y-.017,.221),Vector3(3.58,.05,.024),STEEL,4)
   if j==4:continue
   for group in 5:
    var ix=(j*3+group+dept)%8
    if dept==7:ix=[2,3,6,2,3][group]
    if dept==6:ix=(group+j)%3
    for a in 4:
     if rng.randf()<.17:continue
     var loc=Vector3(-1.64+.69*group+a*.159,y+.022,.121)
     if dept==6:
      for stack in rng.randi_range(1,2):
       var p=loc+Vector3.UP*.123*stack
       b.rod(p,p+Vector3.UP*.119,.071,STEEL,-1,10,7,0.,true)
       print_card(p+Vector3(0,.06,.073),.113,.092,24+ix%3)
     else:packet(loc,ix,.18+.023*(ix%4))
    print_card(Vector3(-1.40+.69*group,y-.025,.237),.115,.057,32+ix)
  b.pop()
  b.push(Vector3(0,0,1.81*side),Vector3(0,0 if side>0 else PI,0))
  b.box(Vector3(0,.84,0),Vector3(.99,1.63,.068),ENAMEL,4)
  for y in [.21,.51,.81,1.11]:
   b.box(Vector3(0,y,.124),Vector3(.97,.035,.23),CREAM)
   for i in 5:packet(Vector3(i*.164-.328,y+.02,.14),dept+2)
  b.pop()
 b.pop()

func bread():
 b.push(Vector3(-10.14,0,-4.95),Vector3(0,PI/2,0))
 fixture(Vector3(0,1.02,0),Vector3(6.6,2.,.62),WOOD,9)
 for x in [-3.28,-1.62,0.,1.62,3.28]:
  b.box(Vector3(x,1.15,.42),Vector3(.064,1.91,.37),WOOD,9)
 for j in 4:
  var y=.31+.38*j
  b.box(Vector3(0,y,.463),Vector3(6.65,.054,.4),Color("#c39058"),9)
  b.box(Vector3(0,y+.045,.646),Vector3(6.65,.065,.037),WOOD,9)
  for i in 4:
   print_card(Vector3(-2.51+1.65*i,y+.04,.67),.153,.076,32+(j+i)%4)
   for a in 6:
    if rng.randf()<.21 or (i==2 and j>=2):continue
    var p=Vector3(-3.12+i*1.65+a*.249,y+.028,.485)
    var crust=Color("#b95e21")*rng.randf_range(.73,1.17)
    b.loft(p,[[0.,.115,.14],[.131,.13,.159],[.169,.126,.145],[.20,.096,.114],[.213,0.,0.]],crust,9,10)
 for i in 3:
  var x=.32+i*.49
  b.rod(Vector3(x,1.12,.5),Vector3(x,1.97,.5),.008,CREAM)
  for j in 7:
   var p=Vector3(x,1.2+.102*j,.5)
   for k in 10:
    var a=Vector3.RIGHT.rotated(Vector3.BACK,k*TAU/10.)
    var c=a.rotated(Vector3.BACK,TAU/10.)
    b.rod(p+.079*a,p+.079*c,.024,Color("#d58b39"),-1,6)
 print_card(Vector3(-2.45,1.823,.319),1.54,.29,8,.27)
 placard(Vector3(0,2.38,.49),1.62,2)
 b.pop()

func scale_dial(p):
 b.push(p)
 b.box(Vector3(0,.044,0),Vector3(.54,.083,.32),TEAL,4)
 b.box(Vector3(0,.241,0),Vector3(.116,.38,.119),ENAMEL,4)
 b.box(Vector3(0,.466,0),Vector3(.61,.04,.32),STEEL,7)
 for z in [0.,PI]:
  b.push(Vector3.ZERO,Vector3(0,z,0))
  b.rod(Vector3(0,.265,.045),Vector3(0,.265,.091),.173,TEAL,-1,32,4,0.,true)
  b.rod(Vector3(0,.265,.092),Vector3(0,.265,.098),.147,IVORY,-1,32,0,.09,true)
  for i in range(-10,11):
   var d=Vector3.UP.rotated(Vector3.BACK,i*.145)
   var q=Vector3(0,.265,.102)
   b.rod(q+d*.135,q+d*(.106 if i%5==0 else .12),.003,DARK,-1,4)
  b.rod(Vector3(0,.225,.106),Vector3(-.052,.388,.106),.005,RED,-1,5)
  b.pop()
 b.pop()

func deli(x,tile):
 b.push(Vector3(x,0,-7.72))
 fixture(Vector3(0,.426,0),Vector3(5.18,.82,.98),ENAMEL,4)
 solid(Vector3(0,1.07,0),Vector3(5.18,.54,.97))
 for y in [.115,.713,.823]:
  b.box(Vector3(0,y,.498),Vector3(5.19,.051,.041),STEEL,7)
 for i in 8:
  b.box(Vector3(-2.53+i*.64,.412,.493),Vector3(.028,.536,.027),TEAL)
 b.box(Vector3(0,.842,0),Vector3(5.24,.043,1.04),CREAM)
 for sx in [-2.56,-.56,.54,2.56]:
  b.rod(Vector3(sx,.84,.505),Vector3(sx,1.312,.35),.019,STEEL,-1,7,7)
  b.rod(Vector3(sx,1.312,.35),Vector3(sx,1.312,-.452),.018,STEEL)
  pane(Vector3(sx,1.08,-.04),Vector3.UP*.218,Vector3.BACK*.41)
 for side in [-1,1]:
  var mid=side*1.56
  pane(Vector3(mid,1.073,.428),Vector3.RIGHT,Vector3(0,.233,-.077))
  pane(Vector3(mid,1.31,-.051),Vector3.RIGHT,Vector3.BACK*.4)
  b.box(Vector3(mid,1.319,.35),Vector3(2.04,.034,.036),STEEL,7)
  for tray in 4:
   var q=Vector3(mid-.735+.49*tray,.873,.023)
   b.box(q,Vector3(.463,.018,.79),STEEL,7)
   print_card(q+Vector3(0,.064,.405),.17,.085,36+tray)
   for j in 4:
    var p=q+Vector3(0,.075,.254-.161*j)
    if tile==0:
     var c=[Color("#9c4a31"),Color("#70322d"),Color("#af6759"),Color("#b66238")][tray]
     b.rod(p-Vector3.RIGHT*.178,p+Vector3.RIGHT*.172,.063,c,-1,12,0,0.,true)
     for s in [-1,1]:
      b.oval(p+Vector3.RIGHT*.172*s,Vector3(.034,.063,.063),c,0,8,4)
      b.rod(p+Vector3.RIGHT*.129*s,p+Vector3.RIGHT*.135*s,.065,CREAM)
    else:
     b.box(p,Vector3(.37,.121,.137),Color("#dbab4c") if tray%2 else IVORY)
 scale_dial(Vector3(0,.866,0))
 fixture(Vector3(0,1.01,-1.919),Vector3(5.25,2.,.524),TEAL,4)
 for j in 4:
  var y=.51+.4*j
  b.box(Vector3(0,y,-1.556),Vector3(5.24,.045,.243),CREAM)
  if tile!=0:
   for i in 34:
    if rng.randf()>.14:bottle(Vector3(-2.44+i*.145,y+.024,-1.556),CREAM)
 if tile==0:
  b.rod(Vector3(-2.45,1.95,-1.419),Vector3(2.45,1.95,-1.419),.028,STEEL)
  for i in 18:
   var p=Vector3(-2.31+i*.267,1.95,-1.418)
   b.rod(p,p-Vector3.UP*.132,.009,CREAM)
   b.rod(p-Vector3.UP*.132,p-Vector3.UP*rng.randf_range(.56,.83),.071,Color("#873825"),.081,12,0,0.,true)
 placard(Vector3(0,2.254,-.54),2.52,tile)
 b.pop()

func dairy():
 b.push(Vector3(6.53,0,-9.41))
 fixture(Vector3(0,1.073,0),Vector3(5.21,2.14,.86),TEAL,4)
 for j in 5:
  var y=.239+.376*j
  b.box(Vector3(0,y,.58),Vector3(5.24,.038,.34),CREAM)
  for i in 32:
   if rng.randf()<.22:continue
   var p=Vector3(-2.42+.156*i,y+.02,.574)
   if i<17:bottle(p,CREAM)
   else:packet(p,11+j%2,.258)
  for i in 6:print_card(Vector3(-2.21+i*.84,y,.604+.15),.14,.07,32+j)
 solid(Vector3(0,1.,.55),Vector3(5.2,2.,.32))
 placard(Vector3(0,2.46,.69),2.09,1)
 b.pop()

func juice():
 b.push(Vector3(8.13,0,-4.11),Vector3(0,-PI/2,0))
 fixture(Vector3(0,.49,0),Vector3(4.23,.96,.85),CREAM,101)
 b.box(Vector3(0,.991,0),Vector3(4.32,.066,.98),TEAL,4)
 solid(Vector3(0,.5,-.74),Vector3(4.18,1.,.75))
 # Bottle display behind the juice dispensers.
 fixture(Vector3(0,1.08,-1.19),Vector3(4.15,2.16,.33),TEAL,4)
 for row in 3:
  var y=1.014+row*.36
  b.box(Vector3(0,y,-.94),Vector3(4.18,.042,.25),CREAM)
  for col in 24:
   if rng.randf()>.22:bottle(Vector3(-1.88+col*.16,y+.024,-.941),[Color("#76391a"),Color("#dda035"),Color("#613129")][row],true)
 for i in 3:
  var x=-1.42+.43*i
  b.rod(Vector3(x,1.02,-.102),Vector3(x,1.95,-.102),.022,STEEL,-1,10,7)
  b.loft(Vector3(x,1.02,.08),[[.266,.036,.036],[.32,.086,.086],[.82,.169,.169],[.86,.17,.17]], [Color("#ac321c"),Color("#e79b25"),Color("#722335")][i],5,18,0,.16)
  for y in [1.32,1.89]:
   var radius=.176 if y>1.5 else .074
   b.rod(Vector3(x,y,.08),Vector3(x,y+.045,.08),radius,STEEL,-1,16,7,0.,true)
  b.rod(Vector3(x,1.31,.08),Vector3(x,1.212,.177),.016,STEEL)
  b.rod(Vector3(x,1.03,.18),Vector3(x,1.156,.18),.039,CREAM,.051,12,5)
 for j in 2:
  for i in 8:bottle(Vector3(.223+i*.22,1.025,.192-j*.237),Color("#95432a"),true)
 placard(Vector3(0,2.342,0),1.81,3)
 b.pop()

func checkout():
 b.push(Vector3(5.79,0,-1.41))
 fixture(Vector3(0,.47,0),Vector3(1.03,.94,2.2),ENAMEL,4)
 b.box(Vector3(0,.954,0),Vector3(1.121,.056,2.28),CREAM)
 b.box(Vector3(0,.989,-.45),Vector3(.91,.033,1.16),DARK)
 for x in [-.521,.521]:b.box(Vector3(x,1.,0),Vector3(.042,.083,2.27),STEEL)
 b.push(Vector3(0,1.01,.36),Vector3(0,PI*.5,0))
 b.box(Vector3(0,.065,0),Vector3(.61,.137,.514),TEAL,4)
 b.box(Vector3(0,.224,-.117),Vector3(.578,.317,.211),CREAM)
 for i in 8:
  for j in 4:b.box(Vector3(-.218+.061*i,.159,.041+.053*j),Vector3(.046,.044,.036),RED if i==7 else DARK)
 b.box(Vector3(0,.348,-.229),Vector3(.44,.116,.018),DARK)
 b.push(Vector3(0,.339,-.242),Vector3(0,PI,0))
 print_card(Vector3.ZERO,.188,.087,38)
 b.pop()
 b.pop()
 placard(Vector3(0,2.21,0),1.54,4)
 b.pop()

func ceiling_fan():
 # Four pressed-metal blades like the suspended fan over the main aisle.
 b.push(Vector3(2.64,2.52,-3.3))
 b.rod(Vector3.ZERO,Vector3.UP*.43,.026,STEEL)
 b.rod(Vector3.UP*.33,Vector3.UP*.43,.064,CREAM,.144,16)
 b.rod(Vector3.DOWN*.06,Vector3.UP*.09,.146,TEAL,.13,20,4,0.,true)
 b.oval(Vector3.DOWN*.065,Vector3(.119,.037,.119),CREAM,0,16,5)
 for j in 4:
  b.push(Vector3.ZERO,Vector3(0,j*PI*.5+.27,0))
  b.box(Vector3(.19,0,0),Vector3(.19,.035,.063),STEEL,7)
  b.push(Vector3(.57,0,0),Vector3(.16,0,0))
  b.box(Vector3.ZERO,Vector3(.73,.023,.163),CREAM,4)
  b.box(Vector3(.318,0,0),Vector3(.022,.025,.165),TEAL)
  b.pop()
  b.pop()
 b.pop()

func clock_face():
 # The investigation takes place just after a quarter past two.
 b.push(Vector3(2.1,2.523,-9.821))
 b.rod(Vector3.ZERO,Vector3.BACK*.093,.254,RED,-1,36,4,0,true)
 b.rod(Vector3.BACK*.095,Vector3.BACK*.102,.222,IVORY,-1,36,0,.17,true)
 for i in 12:
  var dir=Vector3.UP.rotated(Vector3.BACK,i*PI/6.)
  b.rod(dir*.164+Vector3.BACK*.106,dir*.205+Vector3.BACK*.106,.009,DARK,-1,6)
 b.rod(Vector3.BACK*.116,Vector3(.108,.045,.116),.014,DARK)
 b.rod(Vector3.BACK*.119,Vector3(.18,0,.119),.009,DARK)
 b.pop()

func shopping_baskets():
 b.push(Vector3(4.95,0,-.54))
 solid(Vector3(0,.39,0),Vector3(.61,.78,.47))
 b.box(Vector3(0,.063,0),Vector3(.59,.084,.431),TEAL,4)
 for j in 7:
  var y=.326+j*.056
  for s in [-1,1]:
   b.rod(Vector3(-.278,y,.2*s),Vector3(.278,y,.2*s),.012,RED)
   b.rod(Vector3(.278*s,y,-.2),Vector3(.278*s,y,.2),.012,RED)
   for i in 11:
    var x=(i-5)*.05
    b.rod(Vector3(x*.79,y-.224,.144*s),Vector3(x,y,.2*s),.005,STEEL,-1,4,7)
   for i in 7:
    var z=(i-3)*.055
    b.rod(Vector3(.212*s,y-.224,z*.76),Vector3(.278*s,y,z),.005,STEEL,-1,4,7)
 for s in [-1,1]:
  for side in [-1,1]:
   b.rod(Vector3(.16*s,.67,.193*side),Vector3(.16*s,.92,.032*side),.008,STEEL)
   b.rod(Vector3(.16*s,.92,.032*side),Vector3(0,.92,.032*side),.016,DARK)
 b.pop()
