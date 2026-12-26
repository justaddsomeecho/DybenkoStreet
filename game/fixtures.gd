extends RefCounted
# Small, close-range details in the local coordinates of each facade.
# +Z faces the viewer. Keep random choices independent of the district layout.
const INK=Color("#151a1d")
const GREEN=Color("#194144")
const IRON=Color("#484b49")
const TIN=Color("#949287")
const WOOD=Color("#604132")
const BRASS=Color("#b7975a")
const PAPER=Color("#ffefd2")
const SNOW=Color("#dce3e5")
const ICE=Color("#9db2b6")
var rng=RandomNumberGenerator.new()

func _init():
 rng.seed=17121988

static func print_at(b,p,width,height,number,emit=.05,tint=Color.WHITE):
 b.quad(p,Vector3.RIGHT*width*.5,Vector3.UP*height*.5,tint,110+number,emit)

static func cable(b,points,radius,tint=INK):
 for k in range(1,points.size()):
  b.rod(points[k-1],points[k],radius,tint,-1,6,4)

static func button(b,p,radius,color):
 b.rod(p,p+Vector3.BACK*radius*.48,radius,color,-1,9,7,0.,true)

# Slightly raised paper. A pinned top and curled lower margin catch
# the beam at different angles and lift a real shadow off the backing.
static func paper(b,p,width,height,number,angle=.0,light=.052,bend=.024):
 b.push(p,Vector3(0,0,angle))
 var start=b.vertices.size()
 for row in 5:
  var y=row*.25
  for column in 5:
   var x=column*.25
   var corner=pow(y,4.)*pow(x,3.)
   var h=bend*(.14*sin(6.28*x)*y+.86*corner+.09*sin(y*13.))
   var normal=Vector3(-bend*(.879*cos(6.28*x)*y+2.58*pow(y,4.)*x*x)/width,
        bend*(.14*sin(6.28*x)+3.44*pow(y*x,3.)+1.17*cos(y*13.))/height,1.).normalized()
   b.vertex(Vector3((x-.5)*width,(.5-y)*height,h),normal,Color.WHITE,Vector2(x,y),Vector2(110+number,light))
   if row and column:
    var j=start+row*5+column
    b.face(j-1,j-6,j-5,j)
 button(b,Vector3(.0,height*.458,.0023),.0077,BRASS)
 b.pop()

func noticeboard(b,at,variant):
 b.push(at)
 b.box(Vector3.ZERO,Vector3(.995,.904,.078),INK,4)
 b.box(Vector3(0,0,.043),Vector3(.94,.85,.025),Color("#684836"),108)
 for s in [-1,1]:
  b.box(Vector3(s*.485,0,.056),Vector3(.044,.94,.057),WOOD,108)
  b.box(Vector3(0,.45*s,.056),Vector3(.94,.044,.057),WOOD,108)
  for t in [-1,1]:button(b,Vector3(s*.485,t*.447,.085),.009,TIN)
 b.box(Vector3(0,.491,.058),Vector3(1.09,.025,.184),TIN,4)
 b.box(Vector3(0,.515,.057),Vector3(1.075,.026,.172),SNOW,3)
 print_at(b,Vector3(0,.348,.061),.866,.119,0,.128)
 paper(b,Vector3(-.292,.041,.067),.254,.34,2,-.038)
 paper(b,Vector3(.032,.122,.069),.277,.198,3,.056)
 paper(b,Vector3(.306,.056,.067),.227,.296,7 if variant else 19,-.071,.078)
 paper(b,Vector3(-.009,-.205,.07),.249,.324,19 if variant else 2,.035,.057,.017)
 paper(b,Vector3(-.312,-.272,.074),.206,.144,3,-.081)
 paper(b,Vector3(.269,-.219,.082),.215,.264,10 if variant else 13,.1,.049,.033)
 # Staple holes and the remaining tabs of a torn-off advertisement.
 for i in 8:
  b.box(Vector3(-.412+i*.029,-.141,.061),Vector3(.023,rng.randf_range(.017,.041),.004),PAPER)
 b.pop()

func service(b,position,small=false):
 b.push(position)
 var casing=Color("#6b766b") if small else Color("#646b6b")
 var width=.41 if small else .613
 var height=.52 if small else .858
 b.box(Vector3(0,0,.061),Vector3(width,height,.204),casing,4,0.,.61)
 b.box(Vector3(0,0,.167),Vector3(width-.019,height-.022,.012),INK,4)
 b.box(Vector3(0,0,.182),Vector3(width-.035,height-.04,.029),casing,4)
 b.box(Vector3(0,height*.5,.087),Vector3(width+.038,.029,.27),IRON,4)
 b.box(Vector3(0,height*.5+.02,.08),Vector3(width+.027,.02,.237),SNOW,3)
 for s in [-1,1]:
  var m=Vector3(-width*.461,height*.30*s,.183)
  b.rod(m-Vector3.UP*.047,m+Vector3.UP*.047,.018,IRON,-1,8,7,0,true)
 for j in 4:
  var y=-height*.36+j*.023
  b.box(Vector3(.0,y,.198),Vector3(width*.48,.012,.007),INK)
  b.box(Vector3(.0,y+.006,.204),Vector3(width*.5,.007,.016),IRON,4)
 button(b,Vector3(width*.36,0.,.196),.023,TIN)
 b.box(Vector3(width*.36,0.,.208),Vector3(.005,.021,.005),INK)
 if small:
  print_at(b,Vector3(0,.094,.198),.249,.069,23,.06)
 else:
  print_at(b,Vector3(-.025,.057,.198),.214,.191,4,.055)
  print_at(b,Vector3(0,.313,.198),.266,.071,23,.072)
 b.pop()

func entrance(b,x):
 b.push(Vector3(x,0,0))
 var variant=x>0
 # Steel jambs, glazing beads, kick plates and their fixing screws.
 for s in [-1,1]:
  b.box(Vector3(s*.755,1.336,.146),Vector3(.082,2.185,.127),GREEN,4)
  b.box(Vector3(s*.665,1.327,.181),Vector3(.019,2.121,.029),IRON,4)
  b.box(Vector3(s*.354,.509,.182),Vector3(.652,.315,.019),Color("#64625b"),4)
  for dx in [-.29,.29]:
   for dy in [-.115,.115]:
    button(b,Vector3(s*.354+dx,.509+dy,.192),.0091,TIN)
  for h in [.66,1.255,2.113]:
   var pivot=Vector3(s*.709,h,.225)
   b.rod(pivot-Vector3.UP*.073,pivot+Vector3.UP*.073,.018,IRON,-1,9,7,0.,true)
   b.box(pivot-Vector3(.028*s,0,.028),Vector3(.078,.066,.016),IRON,4)
  for t in [-1,1]:
   b.box(Vector3(s*.37+t*.288,1.73,.201),Vector3(.024,.831,.051),GREEN,4)
   b.box(Vector3(s*.37,1.73+t*.408,.201),Vector3(.573,.024,.051),GREEN,4)
  b.box(Vector3(s*.136,1.07,.186),Vector3(.115,.294,.022),IRON,4)
  for dy in [-.087,.087]:
   var p=Vector3(s*.136,1.07+dy,.197)
   b.rod(p,p+Vector3.BACK*.081,.014,TIN,-1,8,7)
  b.rod(Vector3(s*.136,.968,.278),Vector3(s*.136,1.168,.278),.018,BRASS,-1,10,7,0.,true)
  b.box(Vector3(.827*s,1.31,.121),Vector3(.041,2.06,.042),IRON,4)
  b.box(Vector3(.791*s,2.387,.24),Vector3(.18,.22,.46),GREEN,4)
  b.rod(Vector3(s*.839,2.38,.191),Vector3(s*1.241,2.598,1.043),.025,IRON,-1,8,4)
 b.box(Vector3(0,1.35,.181),Vector3(.022,2.145,.021),INK)
 b.box(Vector3(0,2.423,.151),Vector3(1.586,.06,.133),GREEN,4)
 print_at(b,Vector3(.0,2.274,.18),.586,.139,1 if variant else 20,.137)
 button(b,Vector3(.133,.837,.176),.024,BRASS)
 b.box(Vector3(.133,.83,.189),Vector3(.008,.015,.007),INK)
 # A caged lamp, short cable run and a steel cap on the concrete canopy.
 b.box(Vector3(0,2.599,.3),Vector3(.429,.062,.281),INK,4)
 for j in range(-2,3):
  b.rod(Vector3(j*.058,2.435,.419),Vector3(j*.058,2.597,.419),.004,INK)
 b.rod(Vector3(-.164,2.485,.421),Vector3(.164,2.485,.421),.005,INK)
 b.box(Vector3(0,2.75,1.648),Vector3(3.018,.133,.037),Color("#3a5451"),4)
 for j in 17:
  var x0=rng.randf_range(-1.42,1.42)
  var p=Vector3(x0,2.697,1.668)
  var length=rng.randf_range(.04,.31)
  b.rod(p,p+Vector3(.005,-length,-.011),.013+.065*length,ICE,.002,7,7,.034)
 noticeboard(b,Vector3(1.567,1.657,.011),variant)
 service(b,Vector3(-1.573,1.26,.013),not variant)
 for i in 2:
  var a=-1.674+i*.134
  cable(b,[Vector3(a,.08,.096),Vector3(a,.584,.096),Vector3(a,.72,.084),Vector3(a,1.28,.084)],.029)
  for h in [.37,.703]:
   b.rod(Vector3(a,h,.096),Vector3(a,h+.042,.096),.036,TIN,-1,9,4)
  cable(b,[Vector3(a,1.28,.045),Vector3(a,2.264+i*.066,.045),Vector3(a+.09,2.402+i*.066,.045),
    Vector3(-1.161,2.402+i*.066,.045),Vector3(-.971,2.581,.045),Vector3(.0,2.58,.23)],.011)
 for i in 3:
  var a=Vector3(-1.15+.1*i,.285,1.03)
  b.box(a,Vector3(.061,.014,.134),IRON,4)
 b.box(Vector3(0,.279,.308),Vector3(1.51,.026,.128),IRON,4)
 for j in range(-4,5):
  b.box(Vector3(.11*j,.278,.69),Vector3(.081,.012,.506),INK)
 b.pop()

func phone(b):
 # The recessed dial sits on the existing cylindrical brass rim.
 var dial=Vector3(.021,1.413,-.231)
 print_at(b,dial,.206,.206,6,.138)
 b.rod(dial+Vector3(.041,-.045,.017),dial+Vector3(.094,-.067,.017),.008,BRASS,-1,6,7)
 b.box(Vector3(.041,1.688,-.26),Vector3(.238,.099,.043),IRON,4)
 b.box(Vector3(.041,1.692,-.236),Vector3(.108,.014,.006),INK)
 b.box(Vector3(-.011,1.234,-.265),Vector3(.162,.091,.031),TIN,4)
 b.box(Vector3(-.011,1.244,-.243),Vector3(.119,.037,.021),INK)
 b.box(Vector3(-.198,1.552,-.332),Vector3(.082,.036,.246),IRON,7)
 for dx in [-.16,.16]:
  for dy in [1.209,1.783]:button(b,Vector3(dx,dy,-.265),.013,TIN)
 b.box(Vector3(.011,1.972,-.485),Vector3(.318,.226,.029),IRON,4)
 print_at(b,Vector3(.011,1.972,-.468),.296,.208,5,.12)
 b.box(Vector3(0,1.046,-.359),Vector3(.86,.053,.364),TIN,4,0.,.61)
 b.box(Vector3(.353,1.079,-.364),Vector3(.029,.04,.342),IRON,4)
 for i in 12:
  b.box(Vector3(i*.077-.42,.173,0),Vector3(.063,.036,.926),WOOD,108)
 for s in [-1,1]:
  b.box(Vector3(s*.54,1.603,.543),Vector3(.021,.936,.072),TIN,4)
  b.box(Vector3(s*.622,1.41,.424),Vector3(.017,.427,.054),TIN,4)
  for dy in [.326,1.182,1.961]:
   button(b,Vector3(s*.571,dy,.622),.013,TIN)
 for x in [-.22,-.11,0.,.11,.22]:
  b.rod(Vector3(x,2.104,-.185),Vector3(x,2.104,.185),.007,IRON)
 for v in range(10):
  var p=Vector3(rng.randf_range(-.64,.64),2.477,.677)
  b.rod(p,p+Vector3.DOWN*rng.randf_range(.046,.213),.021,ICE,.002,6,7)

func newsstand(b):
 # Brass latch, shutter rails, change tray and two wrapped bundles.
 b.box(Vector3(0,1.142,1.441),Vector3(1.297,.058,.347),Color("#595c59"),4)
 b.box(Vector3(-.273,1.179,1.527),Vector3(.264,.021,.132),TIN,7)
 for x in [-.523,.523]:
  b.box(Vector3(x,1.828,1.392),Vector3(.036,1.275,.033),GREEN,4)
  for i in 6:
   button(b,Vector3(x,1.284+i*.213,1.412),.007,TIN)
 b.box(Vector3(0,1.349,1.407),Vector3(.053,.169,.04),IRON,4)
 b.rod(Vector3(-.043,1.367,1.457),Vector3(.043,1.367,1.457),.02,TIN,-1,9,7)
 b.box(Vector3(0,1.301,1.466),Vector3(.084,.082,.041),BRASS,4)
 button(b,Vector3(0,1.31,1.49),.013,INK)
 for i in 2:
  b.push(Vector3(1.059+.408*i,.017,1.566),Vector3(0,.325-.54*i,0))
  var count=9 if i else 15
  for k in count:
   b.push(Vector3(.003*sin(k*2.),.009+k*.012,0),Vector3(0,.038*sin(k*4.),0))
   b.box(Vector3.ZERO,Vector3(.355,.011,.251),Color("#b9ab8e"),0)
   if k==count-1:
    b.quad(Vector3(0,.006,0),Vector3.RIGHT*.178,Vector3.FORWARD*.125,PAPER,118 if i else 132,.067)
   b.pop()
  for dx in [-.104,.104]:
   b.box(Vector3(dx,.003+count*.012,0),Vector3(.006,.006,.265),WOOD)
   for s in [-1,1]:
    b.box(Vector3(dx,count*.006,s*.13),Vector3(.007,.012*count,.006),WOOD)
  b.pop()

func shopfront(b,pharmacy):
 # Slender fluorescent fitting, junction boxes and canopy snow stops.
 var cream=Color("#b5ab92")
 for sx in [-1.,1.]:
  b.box(Vector3(sx*10.963,1.513,.91),Vector3(.085,3.012,.186),IRON,4)
  for h in [.66,1.91,2.63]:
   b.box(Vector3(sx*10.946,h,.92),Vector3(.15,.076,.228),TIN,4)
 var pipe=Color("#454f4d")
 for x in [-6.,3.1]:
  b.box(Vector3(x,2.926,2.077),Vector3(1.851,.053,.356),pipe,4)
  for dx in [-.9,.9]:
   b.box(Vector3(x+dx,2.846,2.077),Vector3(.074,.159,.322),TIN,4)
  for z in [1.93,2.218]:
   b.rod(Vector3(x-.89,2.782,z),Vector3(x+.89,2.782,z),.015,IRON)
  b.box(Vector3(x+1.315,2.78,.899),Vector3(.248,.249,.116),cream,4)
  cable(b,[Vector3(x+1.308,2.78,.962),Vector3(x+1.314,2.911,1.095),Vector3(x+.866,2.935,2.091)],.016,pipe)
 for i in range(-3,4):
  if i==1:continue
  var x=i*3.1
  for dx in [-1.477,0.,1.477]:
   b.box(Vector3(x+dx,1.684,.948),Vector3(.046,2.017,.084),IRON,4)
  b.box(Vector3(x,.612,.974),Vector3(3.045,.052,.247),cream,4)
  b.box(Vector3(x,.65,1.027),Vector3(3.,.035,.157),SNOW,3)
  for j in 3:
   var p=Vector3(x-1.09+j*.73,.393,.837)
   b.box(p,Vector3(.508,.17,.029),INK)
   for t in 4:
    b.box(p+Vector3(0,-.076+t*.044,.021),Vector3(.537,.021,.024),pipe,4)
 for i in 50:
  var r=rng.randf_range(.011,.031)
  var p=Vector3(rng.randf_range(-10.97,10.97),3.124,2.899)
  b.rod(p,p-Vector3(.013,r*rng.randf_range(3.,13.),0),r,ICE,.001,5,7)
 if not pharmacy:
  print_at(b,Vector3(4.982,1.739,1.023),.548,.462,17,.19)
