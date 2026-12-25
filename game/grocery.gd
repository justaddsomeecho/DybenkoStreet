extends RefCounted
# Coordinates in the storefront frame. +Z points out towards the tracks.
const Batch=preload("res://batch.gd")
const DOOR_Z=41.54
const HALF=1.22
const INSIDE_X=14.36
# Render layers. Shared elements (the shell, doorway and actor) stay on 1.
const EXTERIOR=9
const INTERIOR=10
const PORTAL=Vector3(13.806,1.278,DOOR_Z)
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
var goods
var fresh_eggs
var rotten_eggs=MultiMeshInstance3D.new()
var egg_targets=[]
var scale_tray
var egg_counter:Transform3D
var storefront:Transform3D
var interior=Node3D.new()
var contacts
var doors=[]
var dark_glass
var canopy_lamps=[]
var canopy_glow
var closed=false
var blades
var seconds
var world
var rng=RandomNumberGenerator.new()

static func inside(p):
 return p.x>13.4 and p.x<24.75 and p.z>27.65 and p.z<48.3

static func entered(previous,current):
 return previous.x<=INSIDE_X and current.x>INSIDE_X and absf(current.z-DOOR_Z)<HALF

func update_visibility(camera:Camera3D):
 # The recessed entrance is the only opening between street and shop.
 # Cull conservatively using a box that includes the open door leaves.
 var p=camera.global_position
 var indoors=inside(p) and p.x>INSIDE_X and p.y<2.98
 var through=absf(p.x-PORTAL.x)<.75
 if not through:
  through=true
  for plane in camera.get_frustum():
   var support=plane.normal.abs().dot(Vector3(1.7,1.53,1.47))
   if plane.distance_to(PORTAL)>support:
    through=false
    break
 camera.set_cull_mask_value(EXTERIOR,through or not indoors)
 camera.set_cull_mask_value(INTERIOR,through or indoors)

func tick(time):
 if closed:return
 if blades:
  blades.rotation.y=fmod(time*2.35,TAU)
 if seconds:
  # A small overshoot as the clock advances once per second.
  var sub=fposmod(time,1.)
  var step=smoothstep(.0,.075,sub)+.049*sin(sub*43.)*exp(-sub*11.)
  seconds.rotation.z=-TAU*fmod(floor(time)+step,60.)/60.

func solid(p,size):
 return world.solid(b.transform*p,size,b.transform.basis.get_euler().y)

func camera_limit(p,size):
 return world.solid(b.transform*p,size,b.transform.basis.get_euler().y,true)

func fixture(p,size,c,k=0,overhang=0.):
 b.box(p,size,c,k,0.,.61)
 if p.y-size.y*.5<.06 and size.x<7.:
  contacts.transform=b.transform
  contacts.shadow(Vector3(p.x,.027,p.z),size.x+1.01,size.z+1.04,.84)
 solid(p,size+Vector3.RIGHT*2.*overhang)

func print_card(p,width,height,tile,emit=.06):
 b.quad(p,Vector3.RIGHT*width*.5,Vector3.UP*height*.5,IVORY,60+tile,emit)

func placard(p,width,tile):
 var h=.36
 var sign=camera_limit(p,Vector3(width+.055,h,.057))
 for x in [-1,1]:
  var a=p+Vector3(x*width*.37,0,0)
  b.rod(a,Vector3(a.x,2.95,a.z),.008,STEEL)
 b.box(p,Vector3(width+.055,h+.055,.057),DARK)
 for yaw in [0.,PI]:
  b.push(p,Vector3(0,yaw,0))
  print_card(Vector3(0,0,.03),width,h,tile,.26)
  b.pop()
 return sign

func pane(p,u,v):
 glass.transform=b.transform
 glass.quad(p,u,v,Color.WHITE)

func build(w,frame,paint):
 world=w
 storefront=frame
 interior.name="Гастроном • interior"
 w.add_child(interior)
 contacts=Batch.new(w.contact)
 rng.seed=1988
 b=Batch.new(w.winter)
 b.transform=frame
 glass=Batch.new(w.glazing)
 entrance(paint)
 b.finish(w,"Гастроном • entrance")
 b=Batch.new(w.winter)
 b.transform=frame
 room()
 b.finish(interior,"Sales floor")
 b=Batch.new(w.winter)
 b.transform=frame
 goods=preload("res://stock.gd").new(b,contacts)
 goods.room_details()
 finish_stock("Services")
 for i in 3:
  aisle(-6.86+i*3.25,[5,6,7][i])
  finish_stock("Shelves "+str(i+1))
 bread()
 finish_stock("Bread")
 deli(Vector3(7.33,0,-4.98),0,-PI/2)
 finish_stock("Deli")
 deli(Vector3(-.93,0,-7.72),13)
 finish_stock("Cheese")
 dairy()
 finish_stock("Dairy")
 eggs()
 finish_stock("Яйцо")
 checkout()
 shopping_baskets()
 ceiling_fan()
 clock_face()
 finish_stock("Checkout")
 glass.finish(interior,"Display glass")
 contacts.finish(interior,"Contact shadows")
 contacts=null
 goods=null
 glass=null
 b=null

func finish_stock(title):
 var stock=b.finish(interior,"Гастроном • "+title)
 stock.layers=1<<(INTERIOR-1)
 stock.visibility_range_end=39.
 stock.visibility_range_end_margin=3.
 var frame=b.transform
 b=Batch.new(world.winter)
 b.transform=frame
 goods.b=b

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
  build_door(x,side)
 # An opaque pane behind the closed leaves seals the opening, including the transom.
 var backing=Batch.new(world.winter)
 backing.quad(Vector3.ZERO,Vector3.RIGHT*HALF,Vector3.UP*1.26,Color("#13222a"),5)
 dark_glass=backing.finish(doors[0],"Dark glass")
 dark_glass.position=Vector3(.585,1.26,-.048)
 dark_glass.hide()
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

func build_door(x,side):
 # Keep each leaf, its glass, and its collision together for the flashlight and camera.
 var door=StaticBody3D.new()
 door.name="Гастроном • door "+str(side)
 door.transform=b.transform*Transform3D(Basis(Vector3.UP,-side*PI/2),Vector3(x,0,1.41))
 world.add_child(door)
 doors.append(door)
 var shape=CollisionShape3D.new()
 shape.shape=BoxShape3D.new()
 shape.shape.size=Vector3(1.17,2.43,.09)
 shape.position.y=1.215
 door.add_child(shape)
 var leaf=Batch.new(world.winter)
 for edge in [-.54,.54]:
  leaf.box(Vector3(edge,1.235,0),Vector3(.092,2.43,.09),TEAL,4)
 for y in [.31,1.08,2.4]:
  leaf.box(Vector3(0,y,0),Vector3(1.,.55 if y<.5 else .10,.088),TEAL,4)
 var pane_glass=Batch.new(world.glazing)
 pane_glass.quad(Vector3(0,1.45,0),Vector3.RIGHT*.5,Vector3.UP*.9,Color.WHITE,-1)
 pane_glass.finish(door,"Glass")
 for z in [-.095,.095]:
  leaf.rod(Vector3(-.44,1.1,z),Vector3(.44,1.1,z),.026,CREAM)
  for a in [-.42,.42]:leaf.rod(Vector3(a,1.1,0),Vector3(a,1.1,z),.024,STEEL)
 leaf.finish(door,"Frame")

func close():
 if closed:return
 closed=true
 for i in doors.size():
  var side=2*i-1
  doors[i].transform=storefront*Transform3D(Basis.IDENTITY,Vector3(3.1+side*.585,0,.825))
 dark_glass.show()
 world.glazing.set_shader_parameter("shop_closed",true)
 interior.hide()
 world.torch_shadows.release_branch(interior)
 interior.queue_free()
 canopy_glow.hide()
 # Keep the light indices aligned with the baked shadow atlas.
 for i in canopy_lamps:world.energy[i]=Vector4.ZERO
 for mat in [world.winter]+world.officer.materials.values():
  mat.set_shader_parameter("shop_closed",true)
  mat.set_shader_parameter("energy",world.energy)
 world.flakes_material.set_shader_parameter("energy",world.energy)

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
 goods.packet(p,tile,h,width)

func bottle(p,tint,juice=false):
 goods.bottle(p,tint,juice)

# Remaining slots on each side, bottom shelf first. A few adjacent packs
# and tins share a price card, with entire shelves left bare.
const AISLE_STOCK={
 5: [[[3],[],[8,9,10],[16,17]], [[],[1,2,14],[18],[5,6]]],
 6: [[[16,17],[2],[8,9,15],[]], [[6],[],[1,2,3],[13,14]]],
 7: [[[],[12,13],[4,5,17],[9]], [[0,1],[7],[],[11,16,17]]]
}

func aisle(x,dept):
 # Keep the camera and flashlight sweep just outside the shelf lips.
 const HALF_CORE=.16
 const END_PANEL=1.60
 const SLOT=.154
 b.push(Vector3(x,0,-4.06))
 camera_limit(Vector3(0,1.29,0),Vector3(2.*(HALF_CORE+.24),2.58,2.*(END_PANEL+.24)))
 fixture(Vector3(0,.81,0),Vector3(2.*HALF_CORE,1.62,3.14),TEAL,4,.237)
 placard(Vector3(0,2.44,1.43),.86,dept)
 for side in [-1,1]:
  var rows=AISLE_STOCK[dept][0 if side<0 else 1]
  b.push(Vector3(side*HALF_CORE,0,0),Vector3(0,PI*.5*side,0))
  for j in 5:
   var y=.22+.342*j
   b.box(Vector3(0,y,.102),Vector3(3.14,.043,.245),CREAM)
   b.box(Vector3(0,y-.017,.221),Vector3(3.14,.05,.024),STEEL,4)
   if j==4:continue
   goods.rails(3.08,y,.222,6)
   for group in 5:
    var ix=(j*3+group+dept)%8
    if dept==7:ix=[2,3,6,2,3][group]
    if dept==6:ix=(group+j)%3
    for a in 4:
     if group*4+a not in rows[j]:continue
     var loc=Vector3((group*4+a-9.5)*SLOT,y+.022,.121)
     if dept==6:
      # Only the middle rows still have double stacks.
      for stack in (2 if j==2 else 1):
       var p=loc+Vector3.UP*.123*stack
       goods.tin(p,ix%3)
     else:packet(loc,ix,.18+.023*(ix%4))
    print_card(Vector3((group-2)*4.*SLOT,y-.025,.237),.115,.057,32+ix)
  b.pop()
  b.push(Vector3(0,0,END_PANEL*side),Vector3(0,0 if side>0 else PI,0))
  b.box(Vector3(0,.84,0),Vector3(.72,1.63,.068),ENAMEL,4)
  solid(Vector3(0,.84,.102),Vector3(.72,1.63,.274))
  for row in 4:
   var y=.21+.30*row
   b.box(Vector3(0,y,.124),Vector3(.71,.035,.23),CREAM)
   if row!=(dept+side)%4:continue
   for i in ([0,1] if side<0 else [2,3]):
    var loc=Vector3((i-1.5)*SLOT,y+.02,.14)
    if dept==6:
     for step in 2:goods.tin(loc+Vector3.UP*(.121*step),int(y*4.)%3)
    else:packet(loc,[0,1,7,4][int(y*4.)%4] if dept==5 else [2,3,6,15][int(y*4.)%4])
  b.pop()
 b.pop()

func bread():
 const LOAVES=[[8],[0,1,18],[21,22],[]]
 b.push(Vector3(-10.14,0,-4.95),Vector3(0,PI/2,0))
 fixture(Vector3(0,1.02,0),Vector3(6.6,2.,.62),WOOD,108)
 for x in [-3.28,-1.62,0.,1.62,3.28]:
  b.box(Vector3(x,1.15,.42),Vector3(.064,1.91,.37),WOOD,108)
 for j in 4:
  var y=.31+.38*j
  b.box(Vector3(0,y,.463),Vector3(6.65,.054,.4),Color("#c39058"),108)
  b.box(Vector3(0,y+.045,.646),Vector3(6.65,.065,.037),WOOD,108)
  for i in 4:
   print_card(Vector3(-2.51+1.65*i,y+.04,.67),.153,.076,32+(j+i)%4)
   for a in 6:
    if i*6+a not in LOAVES[j]:continue
    var p=Vector3(-3.12+i*1.65+a*.249,y+.028,.485)
    var crust=Color("#b95e21")*rng.randf_range(.73,1.17)
    goods.loaf(p,crust,(j+i)%2==0)
 for i in 3:
  var x=.32+i*.49
  b.rod(Vector3(x,1.12,.5),Vector3(x,1.97,.5),.008,CREAM)
  if i!=1:continue
  for j in 2:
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

func deli(position,tile,yaw=0.):
 const BOTTLES=[[2,3,4,26],[],[9,10,26,27,28],[15,16,17]]
 b.push(position,Vector3(0,yaw,0))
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
  # Keep one tray in each half of the case stocked.
  var trays=[1,3] if tile==0 else [2,1]
  var stocked_tray=trays[0 if side<0 else 1]
  for tray in 4:
   var q=Vector3(mid-.735+.49*tray,.873,.023)
   b.box(q,Vector3(.463,.018,.79),STEEL,7)
   print_card(q+Vector3(0,.064,.405),.17,.085,36+tray)
   if tray!=stocked_tray:continue
   for j in (2 if side<0 else 1):
    var p=q+Vector3(0,.075,.254-.161*j)
    if tile==0:
     var c=[Color("#9c4a31"),Color("#70322d"),Color("#af6759"),Color("#b66238")][tray]
     b.rod(p-Vector3.RIGHT*.178,p+Vector3.RIGHT*.172,.063,c,-1,12,0,0.,true)
     for s in [-1,1]:
      b.oval(p+Vector3.RIGHT*.172*s,Vector3(.034,.063,.063),c,0,8,4)
      b.rod(p+Vector3.RIGHT*.129*s,p+Vector3.RIGHT*.135*s,.065,CREAM)
    else:
     var tone=Color("#dbab4c") if tray%2 else IVORY
     b.box(p,Vector3(.37,.121,.137),tone)
     for dx in [-.12,.12]:
      b.box(p+Vector3.RIGHT*dx,Vector3(.022,.123,.14),RED if tray%2 else TEAL)
     b.quad(p+Vector3.UP*.062,Vector3.RIGHT*.067,Vector3.FORWARD*.042,IVORY,73,.05)
 scale_dial(Vector3(0,.866,0))
 fixture(Vector3(0,1.01,-1.919),Vector3(5.25,2.,.524),TEAL,4)
 for j in 4:
  var y=.51+.4*j
  b.box(Vector3(0,y,-1.556),Vector3(5.24,.045,.243),CREAM)
  if tile==0 and j==0:
   goods.carton(Vector3(-1.6,y+.025,-1.537),false)
  if tile!=0:
   for i in BOTTLES[j]:
    bottle(Vector3(-2.44+i*.145,y+.024,-1.556),CREAM)
 if tile==0:
  b.rod(Vector3(-2.45,1.95,-1.419),Vector3(2.45,1.95,-1.419),.028,STEEL)
  for i in [3,12]:
   var p=Vector3(-2.31+i*.267,1.95,-1.418)
   goods.hanging_link(p,rng.randf_range(.56,.816))
 placard(Vector3(0,2.254,-.54),2.52,tile)
 b.pop()

func dairy():
 const DAIRY_STOCK=[[3,4,5,23],[],[12,13,28,29,30],[1,2],[19,20]]
 b.push(Vector3(6.53,0,-9.41))
 fixture(Vector3(0,1.073,0),Vector3(5.21,2.14,.86),TEAL,4)
 for j in 5:
  var y=.239+.376*j
  b.box(Vector3(0,y,.58),Vector3(5.24,.038,.34),CREAM)
  goods.rails(5.15,y,.744,7)
  for i in DAIRY_STOCK[j]:
   var p=Vector3(-2.42+.156*i,y+.02,.574)
   if i<17:bottle(p,CREAM)
   else:packet(p,11+j%2,.258)
  for i in 6:print_card(Vector3(-2.21+i*.84,y,.604+.15),.14,.07,32+j)
 solid(Vector3(0,1.,.55),Vector3(5.2,2.,.32))
 placard(Vector3(0,2.46,.69),2.09,1)
 b.pop()

func eggs():
 # Two banks of open trays flank the weighing station beside the cheeses.
 const BLUE=Color("#44638b")
 const STACKS=[[3,4,3,3,4,3],[3,2,3,3,2,3],[2,2,1,2,3,2]]
 b.push(Vector3(-6.98,0,-7.62))
 egg_counter=b.transform
 goods.shells=Batch.new(world.winter)
 fixture(Vector3(0,.381,0),Vector3(4.94,.714,.74),CREAM,4)
 b.box(Vector3(0,.105,0),Vector3(4.96,.126,.748),TEAL,4)
 b.box(Vector3(0,.701,.37),Vector3(4.96,.051,.035),BLUE,4)
 b.box(Vector3(0,.753,0),Vector3(.98,.03,.74),STEEL,7)
 scale_dial(Vector3(0,.768,.08))
 goods.egg_stack(Vector3(0,1.254,.08),1,false)
 scale_tray=camera_limit(Vector3(0,1.045,.08),Vector3(.63,.56,.34))
 for side in [-1,1]:
  b.push(Vector3(side*1.48,0,0))
  egg_targets.append(solid(Vector3(0,1.225,0),Vector3(1.98,.98,.74)))
  b.box(Vector3(0,1.22,-.336),Vector3(1.97,1.01,.05),ENAMEL,4)
  for x in [-.964,0.,.964]:
   b.box(Vector3(x,1.22,-.296),Vector3(.034,1.01,.032),STEEL,7)
  for row in STACKS.size():
   var y=.766+.316*row
   var front=.37-.121*row
   b.box(Vector3(0,y-.019,(front-.31)*.5),Vector3(1.98,.038,front+.31),CREAM,4)
   b.box(Vector3(0,y-.023,front),Vector3(1.98,.052,.022),BLUE,4)
   b.box(Vector3(0,y-.002,front+.011),Vector3(1.98,.009,.006),STEEL,7)
   for column in STACKS[row].size():
    var p=Vector3((column-2.5)*.321,y,front-rng.randf_range(.15,.193))
    var slot=column if side<0 else (column+2)%6
    goods.egg_stack(p,STACKS[row][slot],(slot+row*2)%5==1)
  b.pop()
 egg_targets.append(placard(Vector3(0,2.25,.04),2.06,12))
 b.pop()
 fresh_eggs=goods.shells.finish(interior,"Гастроном • Fresh eggs")
 goods.shells=null
 fresh_eggs.layers=1<<(INTERIOR-1)
 # One instance per cup, including the tray on the scales. Turn the
 # specimen upright with the cracked side towards the aisle.
 var shells=MultiMesh.new()
 shells.transform_format=MultiMesh.TRANSFORM_3D
 shells.instance_count=goods.egg_positions.size()
 var upright=Basis(Vector3.DOWN,Vector3.BACK,Vector3.LEFT)
 for i in shells.instance_count:
  var turn=.32+sin(i*13.7)*.78
  var axes=egg_counter.basis*Basis(Vector3.UP,turn)*upright
  shells.set_instance_transform(i,Transform3D(axes,goods.egg_positions[i]))
 rotten_eggs.name="Гастроном • Rotten eggs"
 rotten_eggs.multimesh=shells
 rotten_eggs.material_override=world.winter
 rotten_eggs.layers=fresh_eggs.layers
 rotten_eggs.hide()
 interior.add_child(rotten_eggs)

func beam_on_eggs(player,origin,beam):
 # Horizontal distance to the nearest counter edge, in the shop frame.
 var p=egg_counter.inverse()*player
 var edge=Vector2(maxf(absf(p.x)-2.47,0.),maxf(absf(p.z)-.37,0.))
 if edge.length_squared()>3.*3.:return false
 # Include hanging signs and stop at the first fixture in the beam.
 var ray=PhysicsRayQueryParameters3D.create(origin,origin+beam*4.5,1|4)
 var hit=world.get_world_3d().direct_space_state.intersect_ray(ray)
 if not hit:return false
 var body=hit.collider
 var shape=body.shape_owner_get_owner(body.shape_find_owner(hit.shape))
 if shape==scale_tray:return (egg_counter.inverse()*hit.position).y>=1.254
 return shape in egg_targets

func spoil_eggs():
 fresh_eggs.hide()
 rotten_eggs.show()

func checkout():
 b.push(Vector3(5.79,0,-1.41))
 camera_limit(Vector3(0,1.205,.36),Vector3(.65,.54,.67))
 fixture(Vector3(0,.47,0),Vector3(1.03,.94,2.2),ENAMEL,4)
 b.box(Vector3(0,.954,0),Vector3(1.121,.056,2.28),CREAM)
 b.box(Vector3(0,.989,-.45),Vector3(.91,.033,1.16),DARK)
 for x in [-.521,.521]:b.box(Vector3(x,1.,0),Vector3(.042,.083,2.27),STEEL)
 b.push(Vector3(0,1.01,.36),Vector3(0,PI*.5,0))
 b.box(Vector3(0,.065,0),Vector3(.61,.137,.514),TEAL,4)
 b.box(Vector3(0,.224,-.117),Vector3(.578,.317,.211),CREAM)
 for i in 8:
  for j in 4:b.box(Vector3(-.218+.061*i,.159,.041+.053*j),Vector3(.046,.044,.036),RED if i==7 else DARK)
 goods.till()
 b.pop()
 goods.checkout_belt()
 placard(Vector3(0,2.21,0),1.54,4)
 b.pop()

func ceiling_fan():
 # Four pressed-metal blades like the suspended fan over the main aisle.
 b.push(Vector3(2.64,2.52,-3.3))
 b.rod(Vector3.ZERO,Vector3.UP*.43,.026,STEEL)
 b.rod(Vector3.UP*.33,Vector3.UP*.43,.064,CREAM,.144,16)
 b.rod(Vector3.DOWN*.06,Vector3.UP*.09,.146,TEAL,.13,20,4,0.,true)
 b.oval(Vector3.DOWN*.065,Vector3(.119,.037,.119),CREAM,0,16,5)
 var pivot=Node3D.new()
 pivot.name="Ceiling fan"
 interior.add_child(pivot)
 pivot.transform=b.transform
 var fixed=b
 b=Batch.new(world.winter)
 for j in 4:
  b.push(Vector3.ZERO,Vector3(0,j*PI*.5+.27,0))
  b.box(Vector3(.19,0,0),Vector3(.19,.035,.063),STEEL,7)
  b.push(Vector3(.57,0,0),Vector3(.16,0,0))
  b.box(Vector3.ZERO,Vector3(.73,.023,.163),CREAM,4)
  b.box(Vector3(.318,0,0),Vector3(.022,.025,.165),TEAL)
  b.pop()
  b.pop()
 blades=b.finish(pivot,"Blades")
 blades.layers=1<<(INTERIOR-1)
 b=fixed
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
 var pivot=Node3D.new()
 pivot.name="Clock mechanism"
 interior.add_child(pivot)
 pivot.transform=b.transform
 var sweep=Batch.new(world.winter)
 sweep.rod(Vector3(0,-.041,.127),Vector3(0,.169,.127),.004,RED)
 sweep.rod(Vector3.BACK*.125,Vector3.BACK*.136,.016,STEEL,-1,12,7,0.,true)
 seconds=sweep.finish(pivot,"Seconds")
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
