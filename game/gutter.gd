extends RefCounted
# Small groups collect against the kerb, beside benches and at the stop.
# Use an independent seed so changing a detail cannot move a tree or a car.
const IRON=Color("#453e36")
const RUST=Color("#73523a")
const TIN=Color("#918573")
const DIRT=Color("#201e19")
const INK=Color("#101317")
const LEAVES=[Color("#95753a"),Color("#674727"),Color("#884f2a"),Color("#73552b")]
const GRATES=[-42.6,-21.1,-3.6,15.18,32.2,45.68]
var rng=RandomNumberGenerator.new()
func _init():
 rng.seed=418012

func drains(d):
 var b=d.b
 for side in [-1,1]:
  for z in GRATES:
   var p=Vector3(side*5.236,0,z+(.0 if side>0 else 1.16))
   d.occlusion(p+Vector3.UP*.002,1.31,1.92,.81)
   b.push(p,Vector3(0,rng.randf_range(-.03,.03),0))
   b.box(Vector3.ZERO,Vector3(.456,.004,.818),INK)
   for s in [-1,1]:
    b.box(Vector3(.209*s,.004,0),Vector3(.041,.013,.82),IRON,4)
    b.box(Vector3(0,.004,.385*s),Vector3(.42,.013,.063),IRON,4)
    for k in [-1,1]:
     var bolt=Vector3(.163*s,.011,k*.388)
     b.rod(bolt,bolt+Vector3.UP*.003,.012,TIN,-1,6,7,0.,true)
   for i in range(-6,7):
    var rust=rng.randf()
    b.box(Vector3(0,.004,i*.055),Vector3(.401,.01,.024),IRON.lerp(RUST,.52*rust),4)
   b.box(Vector3(0,.005,0),Vector3(.042,.013,.739),IRON,4)
   b.pop()

func leaf(b,p):
 b.push(p,Vector3(0,rng.randf_range(-PI,PI),0))
 var width=rng.randf_range(.017,.039)
 var length=rng.randf_range(.057,.111)
 var bend=rng.randf_range(.008,.025)
 var c=LEAVES[rng.randi_range(0,3)]*rng.randf_range(.71,1.13)
 for j in 6:
  var y=j*.2
  var w=width*[.065,.76,1.,.809,.414,.02][j]
  var curve=bend*pow(y,3.)
  for x in [-1,0,1]:
   var h=curve+abs(x)*w*.22+.0013*sin(p.z*18.+j*4.+x)
   var pt=Vector3(x*w+.114*length*y*y,h,(y-.5)*length)
   var n=Vector3(-x*.22,1.,-3.*bend*y*y/length).normalized()
   var i=b.vertices.size()
   b.vertex(pt,n,c,Vector2(.5+.5*x,y),Vector2.ZERO,1. if x else .73)
   if x!=-1 and j>0:b.face(i-4,i-1,i,i-3)
 b.quad(Vector3(0,.001,-length*.583),Vector3.RIGHT*.0013,Vector3.FORWARD*.018,c)
 b.pop()

func scatter(b,at,radius,count):
 for j in count:
  var dist=radius*sqrt(rng.randf())
  var offset=Vector3(dist,0,0).rotated(Vector3.UP,rng.randf()*TAU)
  var p=at+offset
  p.y+=rng.randf_range(.0,.004)
  if absf(p.x)>5.6 and absf(p.x)<5.8:continue
  if j%3!=1:
   leaf(b,p)
  else:
   var size=rng.randf_range(.009,.027)
   b.push(p,Vector3(0,3.14*rng.randf(),0))
   b.box(Vector3.ZERO,Vector3(size,size*.47,size*.8),DIRT.lerp(TIN,rng.randf()*.47))
   b.pop()

# A wet sheet folds on itself. Short torn edges, faded print, creases
# and a curled corner break the square silhouette against the pavement.
func bill(b,idx):
 var tile=[8,22,7,8,2,22,8,3][idx%8]
 var scale=rng.randf_range(.58,1.08)
 var wet=Color("#ada38a").lerp(Color("#e1dbcc"),rng.randf())
 var curl=rng.randf_range(.005,.033)
 var cut=rng.randf_range(.35,.91)
 for row in 6:
  var t=row*.2
  for col in 6:
   var u=col*.2
   var v=t
   if row==5:v=cut+.081*rng.randf()+.083*u
   else:v*=cut
   var h=curl*(u*u*u*v+.104*absf(sin(6.*u))+.12*cos(3.1*v))
   var p=Vector3((u-.5)*.212,(.5-v)*.28,h)*scale
   var n=Vector3(-curl*(3.*u*u*v+.56*cos(u*6.))/.212,curl*u*u*u/.28,1.).normalized()
   var i=b.vertices.size()
   b.vertex(p,n,wet,Vector2(u,v),Vector2(110+tile,0))
   if row>0 and col>0:b.face(i-7,i-1,i,i-6)

func litter(d):
 var b=d.b
 for s in [-1,1]:
  for z in GRATES:
   var p=Vector3(s*5.06,.006,z+.368+(0. if s>0 else 1.16))
   scatter(b,p,.371,rng.randi_range(8,19))
  for j in 23:
   var p=Vector3(s*rng.randf_range(4.87,5.46),.004,rng.randf_range(-46.,46.))
   scatter(b,p,rng.randf_range(.18,.69),rng.randi_range(4,15))
 for site in [Vector2(-7.93,20.44),Vector2(-9.85,23.96),Vector2(8.54,16.98),
   Vector2(-9.54,-12.52),Vector2(10.73,40.86),Vector2(12.,42.34),
   Vector2(-11.74,16.72),Vector2(-10.2,38.19),Vector2(8.18,1.12)]:
  var p=Vector3(site.x,.013,site.y)
  scatter(b,p,.82,rng.randi_range(9,24))
  for j in rng.randi_range(1,3):
   var offset=Vector3(rng.randf_range(.2,.62),.003,0).rotated(Vector3.UP,rng.randf()*TAU)
   b.push(p+offset,Vector3(-PI*.5,rng.randf_range(0,TAU),0))
   bill(b,rng.randi_range(0,7))
   b.pop()
