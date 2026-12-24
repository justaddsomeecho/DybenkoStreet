extends RefCounted
# Small parts by the tracks and the case on the patrol car bonnet.
const STEEL=Color("#b2b6b3")
const IRON=Color("#525551")
const RUBBER=Color("#17191c")
const DARK=Color("#282829")
const RED=Color("#b62213")
const AMBER=Color("#f08e1a")
const WHITE=Color("#ddd9c3")
const CHROME=141
const LENS=139
const BEACON=140

# Rings of increasing depth form a convex lens with a rolled metal rim.
# Lens UVs are planar instead of the tube coordinates on a generic rod.
static func headlamp(b,p,r,tint,bulb=0.,segments=32):
 b.push(p)
 b.rod(Vector3(0,0,-.021),Vector3.ZERO,r*1.16,RUBBER,-1,segments,0)
 b.rod(Vector3.ZERO,Vector3.BACK*r*.12,r*1.135,STEEL,r*1.07,segments,CHROME)
 b.rod(Vector3.BACK*r*.12,Vector3.BACK*r*.133,r*1.07,IRON,r*.975,segments,CHROME)
 for j in 4:
  var ring=[.978,.8,.42,0.][j]
  var depth=.137+.148*(1.-ring*ring)
  for i in segments+1:
   var a=TAU*i/segments
   var xy=Vector2(cos(a),sin(a))*ring
   var v=Vector3(xy.x,xy.y,depth)
   var n=Vector3(.34*xy.x,.34*xy.y,1.).normalized()
   var k=b.vertices.size()
   b.vertex(v*r,n,tint,.5*xy+Vector2.ONE*.5,Vector2(LENS,bulb))
   if j and i:b.face(k-segments-2,k-1,k,k-segments-1)
 b.pop()

static func roof_light(b):
 b.push(Vector3(0,1.569,-.15))
 b.loft(Vector3.ZERO,[[.0,.144,.144],[.031,.137,.137],[.043,.125,.125],
   [.047,.111,.111]],IRON,CHROME,36)
 b.loft(Vector3.ZERO,[[.04,.116,.116],[.046,.118,.118],[.161,.107,.107],
   [.183,.097,.097],[.195,.078,.078],[.203,.048,.048],[.206,0.,0.]],AMBER,BEACON,40)
 for y in [.042,.051]:
  b.rod(Vector3.UP*y,Vector3.UP*(y+.005),.12,RUBBER,-1,36)
 for s in [-1,1]:
  b.box(Vector3(s*.581,-.105,0),Vector3(.097,.108,.127),RUBBER,4)
  b.box(Vector3(s*.606,-.088,0),Vector3(.022,.103,.101),STEEL,CHROME)
  b.rod(Vector3(s*.145,-.057,0),Vector3(s*.593,-.057,0),.014,STEEL,-1,9,CHROME)
 b.pop()

static func grille(b):
 # Inset slats, bridge, four indicator segments and the mounting screws.
 for s in [-1,1]:
  b.box(Vector3(0,.71+s*.116,2.135),Vector3(1.528,.014,.032),STEEL,CHROME)
  for x in [.388,.757]:
   b.box(Vector3(s*x,.71,2.136),Vector3(.014,.232,.033),STEEL,CHROME)
  for x in [.116,.236,.319]:
   b.box(Vector3(s*x,.71,2.135),Vector3(.011,.222,.009),IRON,4)
  b.box(Vector3(.633*s,.552,2.131),Vector3(.188,.054,.047),RUBBER)
  b.box(Vector3(.588*s,.552,2.16),Vector3(.073,.039,.019),WHITE,7,.055)
  b.box(Vector3(.665*s,.552,2.16),Vector3(.077,.039,.019),AMBER,7,.109)
  for j in 7:
   b.box(Vector3((.634+.01*j)*s,.552,2.172),Vector3(.003,.034,.002),Color("#c25d12"))
 b.box(Vector3(0,.708,2.156),Vector3(.091,.088,.028),STEEL,CHROME)
 b.box(Vector3(0,.708,2.173),Vector3(.077,.072,.013),RED,4)
 b.rod(Vector3(-.021,.724,2.185),Vector3(.023,.724,2.185),.005,WHITE)
 b.rod(Vector3(0,.726,2.185),Vector3(0,.687,2.185),.005,WHITE)

static func bumper(b):
 for side in [-1,1]:
  b.box(Vector3(side*.782,.394,2.068),Vector3(.111,.111,.272),STEEL,CHROME)
  b.box(Vector3(side*.757,.395,2.172),Vector3(.085,.141,.064),RUBBER)
  b.box(Vector3(side*.812,.399,2.108),Vector3(.057,.071,.156),RUBBER)
  for sign_y in [-1,1]:
   var screw=Vector3(side*.243,.517+sign_y*.045,2.184)
   b.rod(screw,screw+Vector3.BACK*.005,.007,IRON,-1,6,CHROME,0.,true)
  b.rod(Vector3(side*.762,.239,2.),Vector3(side*.773,.349,2.12),.026,IRON,-1,7,4)

static func door(b,s,patrol):
 # Dark channels follow the taper of the panels, including the police stripe.
 b.push(Vector3.ZERO,Vector3(0,s*PI/2,0))
 var edge=.844 if patrol else .831
 for x in [-.847,.177,1.102]:
  var line=Vector3(x*s,.304,.763)
  for offset in [Vector2(.508,.822),Vector2(.625,edge),Vector2(.791,edge),Vector2(.879,.80)]:
   var q=Vector3(x*s,offset.x,offset.y)
   b.rod(line,q,.004,RUBBER,-1,5)
   line=q
 for x in [-.716,.301]:
  var p=Vector3(s*x,.797,.849)
  b.box(p,Vector3(.15,.047,.021),RUBBER)
  b.box(p+Vector3(0,.004,.014),Vector3(.137,.027,.02),STEEL,CHROME)
  for i in [-1,1]:
   b.box(p+Vector3(.055*i,0,.027),Vector3(.022,.031,.023),IRON,CHROME)
  b.box(p+Vector3(0,0,.036),Vector3(.126,.017,.021),STEEL,CHROME)
 fitting(b,Vector3(-s*1.742,.723,edge+.004),.029,AMBER)
 fitting(b,Vector3(-s*.532,.774,edge+.004),.012,STEEL)
 b.box(Vector3(0,.331,.776),Vector3(1.916,.041,.039),IRON,4)
 b.box(Vector3(0,.357,.785),Vector3(1.857,.011,.036),STEEL,CHROME)
 b.pop()

static func fitting(b,p,r,c):
 b.rod(p-Vector3.BACK*.027,p+Vector3.BACK*.004,r*1.12,RUBBER,-1,12,4,0.,true)
 b.rod(p+Vector3.BACK*.004,p+Vector3.BACK*.009,r,c,-1,12,7,.04,true)

static func tire(b,hub,side):
 b.push(hub,Vector3(0,side*PI/2,0))
 # Rolled shoulder, bead and two shallow raised rings on the sidewall.
 var profile=[[.175,-.18],[.266,-.178],[.298,-.162],[.311,-.14],
   [.311,-.03],[.306,-.011],[.288,.001],[.268,.007],[.25,.011],
   [.225,.011],[.207,.009],[.199,.012],[.183,.008],[.172,.019]]
 var segments=40
 for row in profile.size():
  var r=profile[row]
  var a=profile[maxi(0,row-1)]
  var c=profile[mini(row+1,profile.size()-1)]
  for i in segments+1:
   var u=float(i)/segments
   var ray=Vector3(cos(u*TAU),sin(u*TAU),0)
   var point=ray*r[0]+Vector3.BACK*r[1]
   var normal=(ray*(c[1]-a[1])+Vector3.BACK*(a[0]-c[0])).normalized()
   var j=b.vertices.size()
   b.vertex(point,normal,Color("#242326"),Vector2(u,r[1]),Vector2(142,r[0]))
   if row and i:b.face(j-segments-2,j-1,j,j-segments-1)
 b.rod(Vector3(0,0,-.17),Vector3(0,0,.018),.18,IRON,-1,32,4,0.,true)
 b.rod(Vector3(0,0,.018),Vector3(0,0,.024),.163,STEEL,.149,32,CHROME,0.,true)
 b.oval(Vector3(0,0,.024),Vector3(.099,.099,.037),STEEL,CHROME,24,10)
 for i in 12:
  var dir=Vector3(cos(i*PI/6.),sin(i*PI/6.),0)
  var p=dir*.131+Vector3.BACK*.024
  b.rod(p,p+Vector3.BACK*.002,.014,RUBBER,-1,9,0,0.,true)
  if i%2==0:
   p=dir*.078+Vector3.BACK*.043
   b.rod(p,p+Vector3.BACK*.009,.011,IRON,-1,6,CHROME,0.,true)
 for r in [.169,.098]:preload("res://interiors.gd").ring(b,Vector3(0,0,.027),r,.005,STEEL)
 b.pop()

static func tram_end(b):
 # The coupling and brake hoses sit below the plough. Space the cable
 # clamps and leave the coupler aperture in shadow.
 b.box(Vector3(0,.438,7.357),Vector3(.279,.129,.054),RUBBER,4)
 b.box(Vector3(0,.437,7.39),Vector3(.153,.081,.017),Color("#090c10"))
 for s in [-1,1]:
  b.box(Vector3(s*.843,.617,7.073),Vector3(.223,.178,.1),DARK,4)
  b.box(Vector3(s*.843,.621,7.131),Vector3(.164,.113,.031),RUBBER)
  b.box(Vector3(s*.474,.628,7.076),Vector3(.474,.024,.021),IRON,4)
  for x in [.269,.411,.557,.684]:fitting(b,Vector3(s*x,.627,7.091),.012,STEEL)
  var last=Vector3(.568*s,.566,6.99)
  for i in 15:
   var u=(i+1.)/15.
   var p=Vector3(s*(.568-.478*u),.566-.167*u-.174*sin(PI*u),6.99+.207*sin(PI*.56*u))
   b.rod(last,p,.017,RUBBER,-1,8)
   if i in [1,11,13]:b.rod(last,p,.022,IRON,-1,8,7)
   last=p
  b.box(Vector3(.554*s,1.526,7.009),Vector3(.674,.025,.022),WHITE,4)
  for y in [1.046,1.104,1.162,1.22]:
   b.box(Vector3(.307*s,y,7.015),Vector3(.107,.031,.023),DARK,4)
   b.box(Vector3(.307*s,y+.013,7.026),Vector3(.108,.009,.038),RED,136)
  for i in range(-1,2):fitting(b,Vector3(.842*s,1.053+i*.06,7.009),.008,IRON)
  # The pilot has an angled return, following the two front quarter panels.
  b.push(Vector3(1.032*s,.656,6.873),Vector3(0,s*PI*.226,0))
  b.box(Vector3.ZERO,Vector3(.466,.152,.096),IRON,4)
  b.box(Vector3(0,-.012,.052),Vector3(.454,.047,.048),RUBBER)
  b.box(Vector3(0,.087,0),Vector3(.465,.041,.117),Color("#dce3e5"),3)
  b.pop()
