extends RefCounted
# Small packaged goods. Model and shade the silhouette, cap and closed end
# separately from the artwork, so the print stays on the product as it turns.
const IRON=Color("#87877a")
const PAPER=Color("#e7d7b4")
const CHROME=Color("#b9bdb6")
const RED=Color("#ac3d29")
const TRIM=Color("#3b4842")
const SIDES=["ae391b","387372","295647","5c3026","204373","884327","502926","2c527d",
             "296b55","344650","a43720","2c6e8f","285440","a5442d","a43720","864128"]
var rng=RandomNumberGenerator.new()
var b
var shade
var shells
var egg_positions=PackedVector3Array()

func _init(batch,contacts):
 b=batch
 shade=contacts
 rng.seed=19881712

func shadow(p,width,depth,opacity):
 shade.transform=b.transform
 shade.shadow(p+Vector3.UP*.0014,width,depth,opacity)

func packet(p,tile,h,width):
 var size=h*rng.randf_range(.961,1.022)
 var paper=tile in [0,1,4,5,7,13]
 var tint=Color(SIDES[tile])
 b.push(p+Vector3(0,0,rng.randf_range(-.019,.016)),Vector3(0,rng.randf_range(-.103,.103),0))
 shadow(Vector3.ZERO,width*1.76,.203,.55)
 var top=size*(.855 if paper else .98)
 var front=.058
 b.box(Vector3(0,top*.5,0),Vector3(width,top,front*2.),tint,0,0.,.61)
 # The front panels are whole drawings, with folded side panels visible
 # past the shelf edge rather than a floating rectangular label.
 b.quad(Vector3(0,top*.5,front+.001),Vector3.RIGHT*width*.494,Vector3.UP*top*.492,Color.WHITE,76+tile,.028,.73)
 if paper:
  for side in [-1,1]:
   b.push(Vector3.ZERO,Vector3(0,0. if side==1 else PI,0))
   var v=Vector3(0,(size-top)*.5,-front*.5)
   b.quad(Vector3(0,(top+size)*.5,front*.5),Vector3.RIGHT*width*.5,v,tint.lerp(PAPER,.35),0)
   b.pop()
  b.box(Vector3(0,size+.004,.0),Vector3(width*.984,.012,.014),PAPER)
 else:
  b.box(Vector3(0,size*.987,0),Vector3(width*.986,.009,.118),tint.lerp(PAPER,.296))
 for side in [-1,1]:
  b.push(Vector3(side*width*.5,top*.5,0),Vector3(0,side*PI/2,0))
  b.quad(Vector3(0,top*.281,.001),Vector3.RIGHT*.048,Vector3.UP*.009,PAPER)
  b.quad(Vector3(0,-top*.289,.001),Vector3.RIGHT*.044,Vector3.UP*.003,PAPER)
  b.pop()
 b.pop()

func band(y,height,radius,index):
 var start=b.vertices.size()
 for i in 12:
  var t=i/11.
  var angle=(t-.5)*3.58
  var n=Vector3(sin(angle),0,cos(angle))
  for j in 2:
   var p=n*radius+Vector3.UP*(y+j*height)
   b.vertex(p,n,Color.WHITE,Vector2(t,1.-j),Vector2(76+index,.033),.86+.125*j)
  var k=start+i*2
  if i:b.face(k-2,k-1,k+1,k)

func tin(p,tile):
 b.push(p,Vector3(0,rng.randf_range(-.282,.282),0))
 shadow(Vector3.ZERO,.219,.213,.48)
 b.rod(Vector3.ZERO,Vector3.UP*.119,.07,IRON,-1,12,7,0.,true)
 for y in [.003,.113]:
  b.rod(Vector3.UP*y,Vector3.UP*(y+.006),.073,CHROME,-1,12,7)
 var lid=b.vertices.size()
 for i in 12:
  var angle=i*TAU/12.
  var p0=Vector3(sin(angle)*.069,.1196,cos(angle)*.069)
  b.vertex(p0,Vector3.UP,CHROME,Vector2.ZERO,Vector2(7,0))
 for j in range(1,11):b.indices.append_array(PackedInt32Array([lid,lid+j+1,lid+j]))
 band(.011,.096,.071,8+tile)
 b.pop()

func bottle(p,tint,juice=false):
 b.push(p+Vector3(0,0,rng.randf_range(-.018,.016)),Vector3(0,rng.randf_range(-.362,.362),0))
 shadow(Vector3.ZERO,.181,.178,.58)
 var h=.208 if juice else .154
 var cap=RED if juice else (Color("#487591") if rng.randf()<.644 else Color("#528055"))
 b.loft(Vector3.ZERO,[[.0,.04,.04],[.013,.051,.051],[h-.016,.051,.051],[h,.048,.048],
  [h+.027,.024,.024],[h+.041,.019,.019],[h+.064,.019,.019]],tint,5,11)
 b.rod(Vector3.UP*(h+.056),Vector3.UP*(h+.075),.024,cap,-1,10,7,0.,true)
 b.rod(Vector3.UP*(h+.072),Vector3.UP*(h+.081),.021,CHROME,-1,10,7,0.,true)
 b.rod(Vector3.UP*.048,Vector3.UP*.121,.0517,PAPER,-1,10)
 band(.049,.071,.053,14 if juice else (12 if cap.g>cap.b else 11))
 b.pop()

func egg_stack(p,count,brown,pickup_parent=null):
 var loose
 # Open six-by-five pulp trays. The lower part of each shell sits in a cup.
 const PULP=Color("#b9af91")
 const SHELL=[[.013,.011,.011,0,0,.42],[.025,.021,.021,0,0,.73],
  [.038,.0225,.0225],[.053,.018,.018],[.063,.01,.01],[.066,0.,0.]]
 const COVERED=[[.016,.014,.014,0,0,.42],[.035,.023,.023],[.055,.017,.017],[.066,0.,0.]]
 var tint=Color("#d79760") if brown else Color("#fff9e9")
 shadow(p,.428,.369,.66)
 for level in count:
  var open=level==count-1
  b.push(p+Vector3.UP*(.067*level))
  b.box(Vector3(0,.018,0),Vector3(.312,.009,.262),PULP,0,0.,.62)
  for col in 6:
   for row in 5:
    var center=Vector3((col-2.5)*.051,0,(row-2)*.051)
    if row==0 or row==4 or col==0 or col==5:
     b.rod(center,center+Vector3.UP*.015,.015,PULP,.025,6)
    var color=tint.lerp(PAPER,rng.randf_range(.0,.32))
    shells.transform=b.transform
    egg_positions.append(b.transform*(center+Vector3.UP*.033))
    if pickup_parent and open and col==3 and row==4:
     # Separate one front egg from the batch and round off its hidden base.
     var shell=preload("res://batch.gd").new(shells.material)
     shell.loft(Vector3.DOWN*.033,[[0.,0.,0.],[.007,.008,.008]]+SHELL,color,0,8)
     loose=shell.finish(pickup_parent,"Shelf egg")
     loose.global_transform=b.transform.translated_local(center+Vector3.UP*.033)
    else:
     shells.loft(center,SHELL if open else COVERED,color,0,8 if open else 6)
  # Raised dividers between adjacent eggs support the next tray.
  for col in 5:
   for row in 4:
    if not open and col>0 and col<4 and row>0 and row<3:continue
    var cell=Vector3((col-2)*.051,.022,(row-1.5)*.051)
    b.rod(cell,cell+Vector3.UP*.045,.015,PULP,.006,5,0,0.,true)
  b.pop()
 return loose

func loaf(p,crust,rye):
 b.push(p,Vector3(0,rng.randf_range(-.121,.121),0))
 shadow(Vector3.ZERO,.33,.406,.64)
 var width=rng.randf_range(.102,.115)
 var h=rng.randf_range(.17,.198)
 var top=width*(.94 if rye else .78)
 if rye:crust=crust.lerp(Color("#472718"),.525)
 if rye:
  b.loft(Vector3.ZERO,[[.0,width*.91,.135],[h*.63,width,.153],[h*.803,width,.148],
    [h*.95,top,.123],[h,top*.52,.085],[h+.004,.0,.0]],crust,137,13,.003)
 else:
  # Score the domed surface within the loaf, including exposed crumb.
  var first=b.vertices.size()
  var steps=18
  var rings=13
  var seed=rng.randf()*6.
  for j in range(rings+1):
   var t=j*PI/rings-PI*.5
   var z=.163*sin(t)
   for i in range(steps+1):
    var a=i*TAU/steps
    var u=sin(a)*cos(t)
    var y=cos(a)*cos(t)
    var x=width*u
    var slash=absf(sin((z+.42*x)*35.+seed))
    var split=(1.-smoothstep(.15,.55,slash))*smoothstep(.18,.68,y)*(1.-smoothstep(.091,.152,absf(z)))
    var p0=Vector3(x,h*.454*(1.+y)-split*.010,z)
    var normal=Vector3(u,y*1.14,.65*sin(t)).normalized()
    var tone=crust.lerp(Color("#edb35f"),split*.98)
    b.vertex(p0,normal,tone,Vector2.ZERO,Vector2(137,0),.82+.18*y)
    var next=first+j*(steps+1)+i
    if i and j:b.face(next-steps-2,next-1,next,next-steps-1)

 b.pop()

func hanging_link(p,h):
 # The tied ends pinch down to the string instead of terminating as flat tubes.
 b.push(p,Vector3(0,0,rng.randf_range(-.088,.088)))
 var flesh=Color("#893422")*rng.randf_range(.764,1.08)
 var end=-h
 b.rod(Vector3.ZERO,Vector3(0,-.139,0),.004,PAPER)
 b.loft(Vector3.ZERO,[[end,.01,.01],[end+.022,.053,.053],[end+.064,.076,.076],
   [-.202,.074,.074],[-.152,.061,.061],[-.134,.014,.014]],flesh,0,10,.002)
 for t in range(3):
  var y=lerpf(-.201,end+.061,.125+.366*t)
  b.rod(Vector3(0,y,0),Vector3(0,y+.004,0),.077,PAPER,-1,10)
 b.rod(Vector3(0,end,0),Vector3(0,end-.031,0),.004,PAPER)
 b.pop()

func carton(p,closed):
 b.push(p,Vector3(0,rng.randf_range(-.087,.087),0))
 var tan=Color("#b28a5d")*rng.randf_range(.82,1.16)
 b.box(Vector3(0,.141,0),Vector3(.504,.275,.336),tan,0,0.,.72)
 b.box(Vector3(0,.284,0),Vector3(.511,.013,.342),tan)
 b.box(Vector3(-.004,.292,0),Vector3(.003,.004,.339),TRIM)
 for side in [-.166,.164]:
  b.box(Vector3(side,.148,0),Vector3(.019,.292,.348),PAPER)
 b.quad(Vector3(0,.163,.17),Vector3.RIGHT*.105,Vector3.UP*.047,PAPER,(66 if closed else 65),.02)
 b.pop()

func till():
 # Mechanical number wheels, backlit customer display, drawer and journal roll.
 b.box(Vector3(0,.348,-.229),Vector3(.441,.114,.021),TRIM,7)
 b.push(Vector3(0,.347,-.243),Vector3(0,PI,0))
 var segments=[0x3f,0x3f,0x5b,0x06,0x3f]
 for i in segments.size():
  var x=-.13+.064*i+(.016 if i>2 else .0)
  b.box(Vector3(x,0,0),Vector3(.056,.085,.011),Color("#142325"))
  for j in 7:
   if (segments[i] & (1<<j))==0:continue
   var y=[.03,.015,-.015,-.03,-.015,.015,0.][j]
   var offset=[0.,.015,.015,0.,-.015,-.015,0.][j]
   var size=Vector3(.029,.006,.003) if offset==0. else Vector3(.006,.026,.003)
   b.box(Vector3(x+offset,y,.007),size,Color("#a8e7af"),0,.394)
 b.box(Vector3(.036,-.03,.01),Vector3(.007,.009,.003),PAPER,0,.427)
 b.pop()
 b.box(Vector3(0,.062,.26),Vector3(.552,.095,.023),IRON,4)
 b.box(Vector3(0,.062,.274),Vector3(.201,.041,.018),CHROME,7)
 b.rod(Vector3(-.244,.385,-.107),Vector3(-.117,.385,-.107),.054,PAPER,-1,18,0,0.,true)
 b.rod(Vector3(-.248,.385,-.107),Vector3(-.112,.385,-.107),.014,TRIM,-1,8,7,0.,true)
 b.quad(Vector3(-.18,.419,-.141),Vector3.RIGHT*.06,Vector3(0,.031,-.052),PAPER)
 for i in 4:
  b.box(Vector3(.145,.213+i*.021,-.228),Vector3(.138,.006,.008),TRIM,7)
 for i in 2:
  var x=-.16+i*.32
  b.box(Vector3(x,.022,0),Vector3(.118,.027,.529),TRIM)
 for i in 5:
  b.rod(Vector3(.229-i*.03,.387,-.07),Vector3(.229-i*.03,.394,-.07),.01,RED if i==0 else CHROME,-1,6,7,0.,true)

func checkout_belt():
 # Rubber belt, steel rollers, shallow change tray and abandoned receipt.
 for i in 9:
  var z=-1.005+i*.119
  b.box(Vector3(0,1.006,z),Vector3(.91,.001,.005),TRIM)
 for j in 2:
  var p=Vector3(.482*j-.311,1.007,-.435-.232*j)
  b.push(p,Vector3(0,.343-.834*j,0))
  b.box(Vector3.ZERO,Vector3(.092,.003,.218),PAPER)
  for line in 11:
   var z=.09-line*.014
   b.box(Vector3(-.02,.002,z),Vector3(.033,.001,.003),IRON)
   b.box(Vector3(.025,.002,z),Vector3(.019,.001,.003),IRON)
  b.pop()
 for i in 4:
  b.rod(Vector3(-.427,.993,.796+i*.069),Vector3(.43,.993,.796+i*.069),.032,IRON,-1,9,7)
 for side in [-1,1]:
  b.box(Vector3(.538*side,.517,.0),Vector3(.014,.715,1.945),TRIM,4)
  b.box(Vector3(.55*side,.523,0),Vector3(.017,.681,1.883),Color("#698f85"),4)
  b.box(Vector3(.535*side,.145,0),Vector3(.025,.061,2.184),CHROME,7)
  b.box(Vector3(.535*side,.868,0),Vector3(.028,.029,2.19),CHROME,7)
  for j in 8:
   b.box(Vector3(.56*side,.267+j*.03,.55),Vector3(.008,.015,.335),TRIM)
 b.box(Vector3(0,.459,-1.103),Vector3(.866,.745,.021),TRIM,4)
 b.box(Vector3(0,.459,-1.119),Vector3(.823,.713,.021),Color("#799f8f"),4)
 for i in 8:
  b.box(Vector3(-.18,.313+i*.036,-1.132),Vector3(.264,.014,.008),TRIM)

func rails(length,y,z,count):
 # A pressed lip, low retaining rail and the clips that hold the rail.
 b.rod(Vector3(-length*.5,y+.046,z),Vector3(length*.5,y+.046,z),.006,CHROME,-1,6,7)
 for i in count:
  var x=lerpf(-length*.498,length*.498,i/float(count-1))
  b.box(Vector3(x,y+.018,z),Vector3(.013,.062,.015),IRON,4)

func room_details():
 # Conduits end in boxes at the pillars instead of passing through
 # the window openings and door. All positions are in the shop frame.
 var cream=Color("#b9af91")
 for i in 2:
  var y=2.729+i*.094
  b.rod(Vector3(-10.51,y,-9.873),Vector3(9.547,y,-9.873),.029,IRON,-1,8,4)
  for x in [-10.49,9.49]:
   b.rod(Vector3(x,y,-9.873),Vector3(x,y,-.217),.029,IRON,-1,8,4)
   for z in range(-9,0,2):
    b.rod(Vector3(x,y,z),Vector3(x,y,z+.081),.039,TRIM,-1,8,4)
 for x in [-10.11,-4.73,.576,4.653,9.212]:
  b.box(Vector3(x,2.77,-9.842),Vector3(.217,.243,.192),cream,4)
  b.box(Vector3(x,2.77,-9.736),Vector3(.194,.224,.017),IRON,4)
  b.rod(Vector3(x,2.756,-9.819),Vector3(x,1.722,-9.811),.02,TRIM)
 for x in [-8.32,-2.681,4.98,7.597]:
  b.box(Vector3(x,2.413,-9.873),Vector3(.853,.313,.107),TRIM)
  for i in 6:
   b.box(Vector3(x,2.292+i*.046,-9.812),Vector3(.817,.023,.042),cream,4)
 for z in [-1.65,-4.95,-8.25]:
  for x in [-8.5,-4.5,-.5,3.5,7.5]:
   for dx in [-.871,.871]:
    b.box(Vector3(x+dx,2.747,z),Vector3(.07,.126,.344),TRIM,4)
   for dx in [-.746,-.296,.296,.746]:
    b.box(Vector3(x+dx,2.691,z),Vector3(.009,.009,.334),IRON,7)
   for dz in [-.174,.174]:
    b.box(Vector3(x,2.729,z+dz),Vector3(1.81,.071,.019),cream,4)
  b.rod(Vector3(-10.526,2.863,z+.253),Vector3(9.55,2.863,z+.253),.017,IRON,-1,7,4)
 # Staff door and the two old seasonal posters beside it.
 for dx in [-.671,.671]:
  b.box(Vector3(2.1+dx,1.117,-9.769),Vector3(.063,2.231,.073),TRIM,4)
 for dx in [-.472,.472]:
  b.box(Vector3(2.1+dx,1.687,-9.743),Vector3(.046,.729,.041),IRON)
 b.box(Vector3(2.1,.207,-9.778),Vector3(1.244,.312,.046),IRON,4)
 for dx in [-.477,.477]:
  for dy in [-.106,.106]:
   b.rod(Vector3(2.1+dx,.194+dy,-9.761),Vector3(2.1+dx,.194+dy,-9.744),.014,CHROME,-1,8,7,0.,true)
 const Signs=preload("res://fixtures.gd")
 Signs.paper(b,Vector3(1.03,1.846,-9.929),.552,.74,10,.014,.025)
 Signs.paper(b,Vector3(3.41,1.677,-9.929),.582,.797,15,-.027,.04)
 b.push(Vector3(9.461,1.598,-1.23),Vector3(0,-PI*.5,0))
 Signs.paper(b,Vector3.ZERO,1.03,1.44,18,-.026)
 b.pop()
