extends RefCounted
# Furnish the two vehicle types behind the glazing, in local vehicle space.
const BLACK=Color("#15191b")
const RUBBER=Color("#201e1e")
const VINYL=Color("#54342c")
const STEEL=Color("#8b8b82")
const CREAM=Color("#dcc8a4")
const TAN=Color("#a57d53")
const RED=Color("#b13921")
const PAPER=Color("#e4d7b6")
const F=preload("res://fixtures.gd")

static func ring(b,p,radius,thick,c,segments=24):
 var prev=p+Vector3.RIGHT*radius
 for i in range(1,segments+1):
  var t=TAU*i/segments
  var q=p+Vector3(cos(t),sin(t),0)*radius
  b.rod(prev,q,thick,c,-1,6,7)
  prev=q

static func sedan(b):
 b.box(Vector3(0,.919,-.256),Vector3(1.358,.028,2.257),RUBBER,12)
 b.box(Vector3(0,1.332,-.296),Vector3(1.118,.046,1.51),Color("#413f36"),6)
 b.box(Vector3(0,.961,.632),Vector3(1.335,.078,.304),BLACK,12)
 b.box(Vector3(0,1.232,.549),Vector3(.229,.072,.054),RUBBER,4)
 b.rod(Vector3(0,1.229,.574),Vector3(0,1.321,.486),.012,BLACK)
 for side in [-1,1]:
  var x=.344*side
  b.push(Vector3(x,.992,-.221),Vector3(-.14,0,0))
  b.box(Vector3.ZERO,Vector3(.51,.28,.117),VINYL,12)
  b.oval(Vector3(0,.124,0),Vector3(.249,.052,.061),VINYL,12,16,6)
  for i in [-1,1]:
   b.rod(Vector3(i*.077,.12,0),Vector3(i*.077,.257,0),.009,STEEL,-1,7,7)
  b.oval(Vector3(0,.222,0),Vector3(.16,.092,.057),VINYL,12,18,8)
  for j in range(-3,4):
   b.rod(Vector3(j*.056,-.08,.058),Vector3(j*.056,.149,.058),.005,RUBBER)
  b.pop()
  b.box(Vector3(x,1.295,.431),Vector3(.406,.018,.116),RUBBER)
 b.box(Vector3(0,.978,-.967),Vector3(1.277,.237,.141),VINYL,12)
 b.box(Vector3(0,.977,-1.099),Vector3(1.244,.031,.331),BLACK)
 b.push(Vector3(.346,1.024,.371),Vector3(.491,0.,0.))
 ring(b,Vector3.ZERO,.172,.013,RUBBER)
 b.rod(Vector3(0,0,-.01),Vector3(0,0,.136),.036,RUBBER,-1,14,7,0.,true)
 for i in 3:
  var t=i*TAU/3+.5236
  b.rod(Vector3.ZERO,Vector3(cos(t),sin(t),0)*.172,.013,BLACK)
 b.pop()
 # Radio aerial, bonnet slots, paint seams and pressed wheel rims.
 for s in [-1,1]:
  b.rod(Vector3(s*.621,.91,1.042),Vector3(s*.656,.91,1.967),.004,BLACK)
  for k in 13:
   b.box(Vector3(s*(.19+k*.021),.91,1.128),Vector3(.009,.005,.111),RUBBER)

static func tram(b):
 # Interior trim and stanchions. Leave a line of sight through the car.
 b.box(Vector3(0,1.74,0),Vector3(2.342,.021,13.114),Color("#604d3b"),108)
 b.box(Vector3(0,2.946,0),Vector3(2.416,.062,13.424),CREAM,4,0.,.61)
 for s in [-1,1]:
  b.box(Vector3(s*1.214,2.366,0),Vector3(.051,1.268,.065),CREAM,4)
  for h in [1.827,2.813]:
   b.rod(Vector3(s*.987,h,-6.347),Vector3(s*.987,h,6.347),.018,STEEL,-1,8,7)
  for z in range(-5,6,2):
   b.rod(Vector3(.526*s,1.738,z),Vector3(.526*s,2.932,z),.023,TAN,-1,9,7)
   b.rod(Vector3(.526*s,2.753,z),Vector3(.882*s,2.927,z),.018,TAN,-1,7,7)
  for z in [-5.714,-4.191,-3.353,-2.515,-1.677,-.839,.839,1.677,2.515,3.353,4.191,5.714]:
   if s<0 and abs(z)>5.:continue
   b.push(Vector3(s*.819,1.925,z),Vector3(-.154,0.,0.))
   b.box(Vector3.ZERO,Vector3(.476,.427,.094),VINYL,12,0.,.672)
   b.oval(Vector3(0,.195,0),Vector3(.238,.052,.054),VINYL,12,12,5)
   b.rod(Vector3(-.195,.272,0),Vector3(.195,.272,0),.019,TAN,-1,8,7)
   for end in [-.185,.185]:b.rod(Vector3(end,.205,0),Vector3(end,.272,0),.019,TAN)
   b.pop()
 for k in range(-3,4):
  b.box(Vector3(0,2.894,1.775*k),Vector3(.338,.052,1.239),STEEL,4)
  b.box(Vector3(0,2.861,1.775*k),Vector3(.277,.038,1.083),CREAM,0,.473 if k<2 else .156)
 for z in [-4.7,1.3,4.62]:
  b.box(Vector3(-.403,2.148,z),Vector3(.15,.239,.159),RED,4)
  b.box(Vector3(-.403,2.194,z+.084),Vector3(.112,.021,.022),BLACK)
 # Driver's bulkhead, console and hand controller under the front glass.
 b.box(Vector3(0,2.202,5.296),Vector3(2.391,.882,.042),Color("#624933"),108)
 b.box(Vector3(.481,2.021,5.87),Vector3(.521,.621,.177),BLACK,12)
 b.box(Vector3(0,1.839,6.532),Vector3(1.803,.189,.497),RUBBER,12)
 for x in [-.38,.44,.58,.716]:
  b.rod(Vector3(x,1.92,6.458),Vector3(x,2.032,6.407),.015,STEEL)
  b.oval(Vector3(x,2.031,6.406),Vector3(.035,.032,.031),RED if x<0 else BLACK,7,9,5)
 b.box(Vector3(-.439,1.953,6.816),Vector3(.561,.117,.05),CREAM,4)
 b.signboard(Vector3(-.439,1.954,6.845),.532,.105,4,.196)

# Radius and extent vary independently for each pressed section. Weld
# normals along the corner arcs and preserve the sharp horizontal trim.
static func coachwork(b,rows,color,kind):
 var n=24
 var previous=[]
 var last_start=-1
 for row in rows:
  var corners=[]
  var normals=[]
  var r=row[4]*1.155
  for i in 4:
   var cent=Vector3((row[1]-r)*(1. if i<2 else -1.),row[0],row[2]-r if i==0 or i==3 else row[3]+r)
   for j in 6:
    var angle=(float(i)+j*.2)*PI*.5
    var radial=Vector3(sin(angle),0,cos(angle))
    corners.append(cent+radial*r)
    normals.append(radial)
  if previous:
   var start=b.vertices.size()
   for i in n:
    var axis=corners[i]-previous[i]
    var normal=normals[i]
    normal.y=-normal.dot(axis)/maxf(.0001,axis.y)
    normal=normal.normalized()
    var bottom=normal
    if last_start>=0:
     var seam=last_start+2*i+1
     var prior=b.normals[seam]
     var world=b.transform.basis*normal
     if prior.dot(world)>.48:
      var smoothed=prior.slerp(world,.5).normalized()
      b.normals[seam]=prior.slerp(smoothed,.79)
      bottom=b.transform.basis.transposed()*world.slerp(smoothed,.79)
    b.vertex(previous[i],bottom,color,Vector2.ZERO,Vector2(kind,0))
    b.vertex(corners[i],normal,color,Vector2.ZERO,Vector2(kind,0))
    var a=start+2*i
    var j=start+2*((i+1)%n)
    b.face(a,a+1,j+1,j)
   last_start=start
  previous=corners
 var top=b.vertices.size()
 for p in previous:b.vertex(p,Vector3.UP,color,Vector2.ZERO,Vector2(kind,0))
 var center=Vector3(0,rows[-1][0],(rows[-1][2]+rows[-1][3])*.5)
 b.vertex(center,Vector3.UP,color,Vector2.ZERO,Vector2(kind,0))
 for j in n:
  b.indices.append_array(PackedInt32Array([top+n,top+(j+1)%n,top+j]))

static func wheel_well(b,hub,s,paint):
 b.push(hub,Vector3(0,s*PI/2,0))
 # Rubber lining and rolled lip follow the upper half of the tire.
 for i in 25:
  var angle=(i-2)*PI/20.
  var ray=Vector3(cos(angle),sin(angle),0)
  var center=Vector3(0,0,-.006-.012*maxf(0.,-.1-ray.y))
  var start=b.vertices.size()
  b.vertex(center+ray*.294,Vector3.BACK,BLACK,Vector2.ZERO,Vector2.ZERO)
  b.vertex(center+ray*.344,Vector3.BACK,RUBBER,Vector2.ZERO,Vector2.ZERO)
  b.vertex(center+ray*.354+Vector3.BACK*.005,Vector3.BACK,paint,Vector2.ZERO,Vector2(136,0))
  b.vertex(center+ray*.37-Vector3.BACK*.024,Vector3.BACK,paint,Vector2.ZERO,Vector2(136,0))
  if i:
   for j in 3:
    var idx=start+j
    b.face(idx-4,idx,idx+1,idx-3)
 b.pop()
