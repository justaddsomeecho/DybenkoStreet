extends RefCounted
const Trim=preload("res://vehicle_trim.gd")
const Interiors=preload("res://interiors.gd")
const Fixtures=preload("res://fixtures.gd")
var fittings=Fixtures.new()
var gutter=preload("res://gutter.gd").new()
const Grocery=preload("res://grocery.gd")
var store=Grocery.new()
const Pharmacy=preload("res://pharmacy.gd")
var dispensary=Pharmacy.new()
var opposite_entrance:Vector3
var entrance_lamp=-1

static func indoors(p):
 return Grocery.inside(p) or Pharmacy.inside(p)
const B=preload("res://batch.gd")
# Plan view of the shovelled entrance, centre X/Z followed by half extents.
const CLEARING=Vector4(-12.4,39.2,2.18,2.08)

const KIOSK=Vector3(10.4,0,17.92)
const STOP=Vector3(-8.97,0,21.7)
const TRAM=Vector3(1.6,0,-38.5)
const PATH_LIMIT=12
# Each rectangle holds the centre and half sizes in the street's XZ plane.
# Carry the shovelled area past the gutter so the road slush breaks at the kerb.
var paths=PackedVector4Array()

func approach(door:Vector3,half_width:float):
 var kerb=signf(door.x)*4.72
 paths.append(Vector4((door.x+kerb)*.5,door.z,absf(door.x-kerb)*.5,half_width))

static func edge(p:Vector3,area:Vector4)->float:
 return maxf(absf(p.x-area.x)-area.z,absf(p.z-area.y)-area.w)

func snow_edge(p:Vector3)->float:
 if indoors(p):return -1.
 var d=edge(p,CLEARING)
 for path in paths:d=minf(d,edge(p,path))
 return d

# Only the feet probe this layer. Navigation stays on a level plane to
# keep the capsule and the camera moving smoothly over ridges and rails.
const FOOT_SURFACE=8
const COVERS=[Vector3(-3.16,0,20.56),Vector3(3.84,0,-23.13),Vector3(-3.04,0,-7.2)]
var probe=PhysicsRayQueryParameters3D.new()

func floor_height(p:Vector3,compress=true)->float:
 var x=absf(p.x)
 if p.x>13.30 and p.x<14.34 and minf(absf(p.z-Grocery.DOOR_Z),absf(p.z-Pharmacy.DOOR_Z))<1.17:return .037
 if indoors(p):return .023
 if x>4.72:
  probe.from=Vector3(p.x,1.,p.z)
  probe.to=Vector3(p.x,-.075,p.z)
  var hit=w.get_world_3d().direct_space_state.intersect_ray(probe)
  if hit:
   var y=maxf(0.,hit.position.y)
   # Give way in deep powder. A boot still sits on top of the hard kerb.
   return y-.075*smoothstep(.066,.33,y) if compress else y
  return .009 if x>=5.64 else 0.
 if x>2.6:
  for cover in COVERS:
   var r=Vector2(cover.x-p.x,cover.z-p.z).length_squared()
   if r<.413*.413:return .0315 if r<.372*.372 else .013
 var rail=absf(absf(x-1.6)-.762)
 if rail<.0645:return .007 if rail<.0315 else .0025
 return 0.

const snow=Color("#dce3e5")
const soot=Color("#242528")
const metal=Color("#404243")
const ivory=Color("#c1bba4")
const concrete=Color("#978f80")
const blue=Color("#2b6879")
const amber=Color("#ffac5c")
const cyan=Color("#bfe9ff")
const black=Color("#11161a")
var w
var b
var glass
func pane(p,width,height,kind=1):
 glass.transform=b.transform
 glass.quad(p,Vector3.RIGHT*width*.5,Vector3.UP*height*.5,Color.WHITE,kind)
func flush(title):
 var mesh=b.finish(w,title)
 if mesh:mesh.layers=1<<(Grocery.EXTERIOR-1)
 b=B.new(w.winter)
 return mesh
func build(root):
 w=root
 b=B.new(w.winter)
 glass=B.new(w.glazing)
 # Draw the random bank sizes before the buildings to preserve the district seed.
 var banks=snow_banks()
 blocks()
 approach(KIOSK+Vector3.LEFT*1.1,1.02)
 approach(STOP+Vector3.LEFT*.94,2.95)
 assert(paths.size()<=PATH_LIMIT)
 var strips=paths.duplicate()
 strips.resize(PATH_LIMIT)
 w.winter.set_shader_parameter("paths",strips)
 ground(banks)
 streetlights()
 foliage()
 market()
 vehicles()
 evidence()
 flush("Street objects")
 glass.finish(w,"Glazing and frost").layers=1<<(Grocery.EXTERIOR-1)
func solid(p,size):
 var tr=b.transform
 w.solid(tr*p,size,tr.basis.get_euler().y)
func occlusion(p,width,depth,amount=.74):
 w.shade.transform=b.transform
 w.shade.shadow(p,width,depth,amount)
func ground(banks):
 w.solid(Vector3(0,-.25,0),Vector3(70,.5,190))
 for i in range(-16,16):
  b.quad(Vector3(0,0,i*5+2.5),Vector3(5.65,0,0),Vector3(0,0,-2.5),Color.WHITE,2)
  for s in [-1,1]:
   b.quad(Vector3(s*16,.009,i*5+2.5),Vector3(10.36,0,0),Vector3(0,0,-2.5),snow,3)
   for x in [.838,2.362]:
    b.box(Vector3(s*x,-.017,i*5+2.5),Vector3(.129,.039,5.),soot,4)
    b.box(Vector3(s*x,.003,i*5+2.5),Vector3(.063,.008,5.),Color("#868788"),7)
 for s in [-1,1]:
  if s<0:
   w.solid(Vector3(14.55*s,2,0),Vector3(.3,4,126))
  else:
   # The pharmacy window wall supplies its own collision along the entire frontage.
   for ends in [[-63.,Pharmacy.CENTRE-Pharmacy.HALF_WIDTH],
     [Pharmacy.CENTRE+Pharmacy.HALF_WIDTH,Grocery.DOOR_Z-Grocery.HALF],
     [Grocery.DOOR_Z+Grocery.HALF,63.]]:
    w.solid(Vector3(14.55,2,(ends[0]+ends[1])*.5),Vector3(.3,4,ends[1]-ends[0]))
  w.solid(Vector3(0,2,s*48.64),Vector3(35,4,.62))
  kerbs(s)
 for path in paths:
  for end in [-1,1]:shovel_ridge(path,end)
 gutter.drains(self)
 var body=StaticBody3D.new()
 body.name="Snow profile"
 body.collision_layer=FOOT_SURFACE
 body.collision_mask=0
 w.add_child(body)
 probe.collision_mask=FOOT_SURFACE
 surface(body,flush("Rutted snow and rails"))
 # Frustum-cull a street section at a time. Group after all random sizes
 # have been drawn to keep the building and foliage sequence unchanged.
 var groups={}
 for bank in banks:
  var cell=Vector2i(signi(int(bank[0].x)),floori(bank[0].z/16.))
  if not groups.has(cell):groups[cell]=[]
  groups[cell].append(bank)
 for cell in groups:
  for bank in groups[cell]:drift(bank[0],bank[1])
  surface(body,flush("Drifts "+str(cell)))

func surface(body,geometry):
 var skin=CollisionShape3D.new()
 skin.shape=geometry.mesh.create_trimesh_shape()
 skin.shape.backface_collision=true
 body.add_child(skin)

# A low broken lip of snow pushed to the sides. Taper it away where a
# path meets the wider landing, the kerb, or another cleared surface.
func shovel_ridge(path:Vector4,end:int):
 var side=signf(path.x)
 var distance=absf(path.x)+path.z-5.8
 var sections=ceili(distance/.13)
 var profile=[Vector2(0,0),Vector2(.095,.79),Vector2(.19,1),Vector2(.39,.46),Vector2(.58,0)]
 var z=path.y+end*path.w
 for i in range(sections+1):
  var t=distance*i/sections
  var x=side*(5.8+t)
  var ripple=sin(x*4.+z)+.56*sin(x*11.-z*3.)+.31*cos(x*27.+z)
  var h=(.077+.035*ripple)*smoothstep(0.,.54,minf(t,distance-t))
  for j in profile.size():
   var sample=profile[j]
   var p=Vector3(x,0,z+end*(.074+.028*ripple+sample.x*(1.+.17*ripple)))
   p.y=h*sample.y*smoothstep(.03,.16,snow_edge(p))-.004
   var slope=[-.64,-.42,.03,.24,.14][j]
   var n=Vector3(.09*sin(x*6.+z),1,end*slope).normalized()
   var k=b.vertices.size()
   b.vertex(p,n,snow,Vector2.ZERO,Vector2(3,0),.84+.16*sample.y)
   if i and j:
    var prev=k-profile.size()
    b.face(prev-1,prev,k,k-1)

func snow_banks():
 var banks=[]
 for s in [-1,1]:
  for z in range(-54,56):
   if (z+2)%14<4:continue
   var h=randf_range(.13,.41)
   banks.append([Vector3(s*5.99,0,z),Vector3(randf_range(.5,.91),h,randf_range(1.,2.2))])
  for i in range(110):
   var x=randf_range(11.6,14.4)
   var z=randf_range(-53,53)
   var r=Vector3(randf_range(.85,2.1),randf_range(.26,.64),randf_range(1.3,3.8))
   if s>0 and abs(z-38.)<10. or s>0 and abs(z+3)<10.: r.y*=.44
   banks.append([Vector3(s*x,0,z),r])
 return banks

# Each sloping end connects the raised coping to the flush crossing stones.
func kerbs(side):
 var cuts=[-80.,80.]
 for path in paths:
  if side*path.x<0:continue
  for end in [-1.,1.]:
   cuts.append(path.y+end*path.w)
   cuts.append(path.y+end*(path.w+.42))
 cuts.sort()
 for i in range(1,cuts.size()):
  var start=cuts[i-1]
  var length=cuts[i]-start
  var count=maxi(1,roundi(length/1.5))
  for j in count:
   var z0=start+length*j/count+.002
   var z1=start+length*(j+1)/count-.002
   var x=5.68*side
   var h0=.011+.046*clampf(snow_edge(Vector3(x,0,z0))/.42,0.,1.)
   var h1=.011+.046*clampf(snow_edge(Vector3(x,0,z1))/.42,0.,1.)
   var mid=Vector3(x,(h0+h1)*.5,(z0+z1)*.5)
   b.push(mid,Vector3(-atan2(h1-h0,z1-z0),0,0))
   b.box(Vector3(0,-.04,0),Vector3(.16,.08,Vector2(z1-z0,h1-h0).length()),concrete,1)
   b.pop()

func drift(p,r):
 # Use smaller cells near a shovelled edge and a continuous crest.
 var nearby=[]
 for area in [CLEARING]+Array(paths):
  if edge(p,area)<maxf(r.x,r.z)*1.3+1.:nearby.append(area)
 var n=32 if nearby else 22
 var rings=12 if nearby else 7
 var start=b.vertices.size()
 for ring in range(rings+1):
  var t=float(ring)/rings
  for i in range(n):
   var a=TAU*i/n
   var waviness=1.+.093*sin(a*3.+p.z*1.35)+.086*cos(5.*a+p.x)+.05*cos(a*7.+t*11.)
   var pos=Vector3(cos(a)*r.x*t*waviness,r.y*(1.-smoothstep(.0,1.,t))*lerpf(1.,waviness,smoothstep(.0,.48,t))-.014,r.z*sin(a)*t*waviness)
   var normal=Vector3(cos(a)*r.y/r.x*6.*t*(1.-t),1.,sin(a)*r.y/r.z*6.*t*(1.-t)).normalized()
   if nearby:
    var closest=INF
    var outward=Vector3.ZERO
    for area in nearby:
     var offset=Vector2(p.x+pos.x-area.x,p.z+pos.z-area.y)
     var gap=offset.abs()-Vector2(area.z,area.w)
     if maxf(gap.x,gap.y)<closest:
      closest=maxf(gap.x,gap.y)
      outward=Vector3(signf(offset.x),0,0) if gap.x>gap.y else Vector3(0,0,signf(offset.y))
    var u=clampf((closest-.34)/.69,0.,1.)
    var amount=smoothstep(0.,1.,u)
    normal=(Vector3.UP.lerp(normal/normal.y,amount)-outward*(pos.y+.014)*6.*u*(1.-u)/.69).normalized()
    pos.y=lerpf(-.014,pos.y,amount)
   if p.x+pos.x>13.65 and p.z+pos.z>27.:pos.y=-.014
   if p.x+pos.x>13.35 and Pharmacy.in_frontage(p.z+pos.z):pos.y=-.014
   b.vertex(p+pos,normal,snow,Vector2.ZERO,Vector2(3,0),1.-.18*t)
   if ring:
    var j=start+ring*n+i
    var next=start+ring*n+(i+1)%n
    b.face(j-n,j,next,next-n)
func blocks():
 for side in [-1,1]:
  for i in range(-1,2):
   var z=i*42+(5 if side<0 else -2)
   var h=5 if side==1 else 8
   b.push(Vector3(side*14.23,0,z),Vector3(0,-side*PI/2,0))
   block(12,h,side==1 and i==1,side==1 and i==0)
   b.pop()
   flush("Panel flats")
  for gap in [-21.,21.]:
   b.push(Vector3(side*14.23,0,gap+(5. if side<0 else -2.)),Vector3(0,-side*PI/2,0))
   b.box(Vector3(0,1.1,-.05),Vector3(4.62,2.21,.117),metal,4)
   for x in range(-11,12):
    b.box(Vector3(x*.204,1.1,.035),Vector3(.184,2.18,.083),Color("#424948"),9)
   b.box(Vector3(0,2.233,0),Vector3(4.7,.105,.25),snow,3)
   b.signboard(Vector3(.54,1.46,.096),1.14,.36,10,.06)
   for x in [-1,1]:
    b.box(Vector3(x*1.12,1.8,.098),Vector3(2.16,.116,.08),metal,4)
    b.box(Vector3(x*1.12,.41,.098),Vector3(2.16,.116,.08),metal,4)
   b.pop()
  b.push(Vector3(0,0,side*68),Vector3(0,PI if side>0 else 0.,0))
  block(16,9,false,false)
  b.pop()
  flush("Distant skyline")
  for i in [-1,0,1]:
   b.push(Vector3(side*29,0,i*48),Vector3(0,-side*PI/2,0))
   b.box(Vector3(0,17,-4),Vector3(46,34,10),concrete,1)
   for y in range(11):
    for x in range(14):
     var lit=randf()<.12
     b.quad(Vector3(x*3.2-21,y*2.9+2,1.05),Vector3(.76,0,0),Vector3(0,.82,0),amber if lit else black,5,.65 if lit else 0.)
   b.pop()
 flush("Outer district")
func block(cols,floors,shop,pharmacy):
 var width=cols*3.12
 var height=floors*2.94+.56
 var tint=[Color("#bfb8a4"),Color("#a59582"),Color("#969895"),Color("#b5aea1")].pick_random()
 if shop or pharmacy:
  # Carry the flats above the sales floor, with two solid wings alongside.
  b.box(Vector3(0,(height+3.1)*.5,-6.12),Vector3(width,height-3.1,12),tint,1)
  var left=-1.56-Pharmacy.HALF_WIDTH if pharmacy else -12.4
  var right=-1.56+Pharmacy.HALF_WIDTH if pharmacy else 8.32
  for ends in [[-width*.5,left],[right,width*.5]]:
   var p=Vector3((ends[0]+ends[1])*.5,1.55,-6.)
   var size=Vector3(ends[1]-ends[0],3.1,12.)
   b.box(p,size,tint,1)
   solid(p,size)
   b.box(Vector3(p.x,.35,-.06),Vector3(size.x,.7,.25),metal,1)
 else:
  b.box(Vector3(0,height*.5,-6.12),Vector3(width,height,12),tint,1,0,.49)
  solid(Vector3(0,height*.5,-6.),Vector3(width,height,12))
  b.box(Vector3(0,.35,-.06),Vector3(width,.7,.25),metal,1)
 b.box(Vector3(0,height,-6),Vector3(width+.43,.33,12.48),concrete,1)
 b.box(Vector3(0,height+.2,-6),Vector3(width+.49,.17,12.53),snow,3)
 for i in cols:
  var x=(i-(cols-1)*.5)*3.12
  var balcony=(i%6==1 or i%6==4)
  for j in floors:
   var y=j*2.94+2.03
   var c=tint*randf_range(.82,1.09)
   if not j and ((shop and i==6) or (pharmacy and i in range(2,9))):continue
   b.quad(Vector3(x,y,-.04),Vector3(1.557,0,0),Vector3(0,1.469,0),c,1,0,.73 if j else .44)
   if not j and (shop or pharmacy) and i in range(2,9):continue
   if not j and i%6==2:
    entrance(x)
    continue
   var lit=randf()<.135
   var glass=[Color("#ffd494"),Color("#ffac57"),Color("#d8e6d8"),Color("#ffc473")].pick_random() if lit else Color("#22313c")*randf_range(.51,1.08)
   var thick=1.1 if balcony else .89
   var frame=ivory*randf_range(.52,.92)
   b.quad(Vector3(x,y,.002),Vector3(thick+.105,0,0),Vector3(0,.91,0),soot)
   b.signboard(Vector3(x,y,.016),thick*2,1.58,randi_range(24,31),randf_range(.42,1.07) if lit else .0,glass)
   if j<2 and abs(b.transform.origin.z)<56.:pane(Vector3(x,y,.023),thick*2.,1.58)
   for dx in [-thick,thick,-.23]:
    b.box(Vector3(x+dx,y,.041),Vector3(.067,1.74,.083),frame)
   for dy in [-.826,.826]:
    b.box(Vector3(x,y+dy,.051),Vector3(thick*2+.09,.08,.13),frame)
   b.box(Vector3(x-.54,y+.42,.048),Vector3(.62,.049,.05),frame)
   b.box(Vector3(x,y-.8,.117),Vector3(thick*2+.19,.058,.17),snow,3)
   if balcony and j:
    b.box(Vector3(x,y-1.42,.55),Vector3(3.045,.177,1.25),concrete,1)
    var panel=[Color("#606963"),Color("#717b83"),Color("#8f8067"),Color("#918d80")].pick_random()
    for dx in [-1.46,1.46]:
     b.box(Vector3(x+dx,y-.85,.57),Vector3(.064,.992,1.17),panel,4)
    b.box(Vector3(x,y-.91,1.14),Vector3(2.98,.91,.082),panel,1,0,.62)
    b.box(Vector3(x,y-.31,1.15),Vector3(3.02,.053,.08),metal,4)
    b.box(Vector3(x,y-.267,1.15),Vector3(3.03,.043,.09),snow,3)
    for k in range(9):b.rod(Vector3(x-1.44+.36*k,y-1.39,1.193),Vector3(x-1.44+.36*k,y-.31,1.193),.014,soot)
    if randf()<.32:
     b.box(Vector3(x,y+.51,1.12),Vector3(2.94,1.59,.05),Color("#20303b"),5)
     for dx in [-1.43,-.72,0.,.72,1.43]:
      b.box(Vector3(x+dx,y+.51,1.17),Vector3(.058,1.61,.062),frame)
     for dx in [-1.44,1.44]:b.box(Vector3(x+dx,y+.51,.58),Vector3(.06,1.64,1.13),metal,5)
  if i%4==0:
   var above_shop=pharmacy and i in [4,8]
   b.rod(Vector3(x-1.43,3.3 if above_shop else .29,.12),Vector3(x-1.43,height,.12),.074,metal,.074,9,4)
   if not above_shop:b.rod(Vector3(x-1.43,.4,.12),Vector3(x-1.43,.19,.38),.079,metal)
   for dy in range(1 if above_shop else 0,floors):b.box(Vector3(x-1.43,dy*2.94+1,.11),Vector3(.22,.06,.24),soot)
  if i%3==0:
   b.box(Vector3(x,height+.58,-2.),Vector3(1.6,1.3,1.4),metal,1)
   b.rod(Vector3(x,height,-2.),Vector3(x,height+3.4,-2.),.022,soot)
   for h in [2.4,3.1]:b.rod(Vector3(x-.83,height+h,-2.),Vector3(x+.83,height+h,-2.),.017,soot)
 if shop or pharmacy: storefront(pharmacy)
func entrance(x):
 b.box(Vector3(x,1.28,.01),Vector3(1.95,2.63,.19),soot)
 b.box(Vector3(x,1.21,.117),Vector3(1.42,2.39,.116),Color("#284849"),4)
 for dx in [-.37,.37]:
  b.box(Vector3(x+dx,1.73,.19),Vector3(.55,.79,.048),black,5)
  pane(Vector3(x+dx,1.73,.215),.55,.79)
 b.box(Vector3(x,2.73,.77),Vector3(2.97,.2,1.73),concrete,1)
 b.box(Vector3(x,2.85,.77),Vector3(2.99,.1,1.77),snow,3)
 b.box(Vector3(x,.14,.53),Vector3(2.64,.27,1.13),concrete,1)
 b.box(Vector3(x,.074,1.18),Vector3(2.87,.14,.31),concrete,1)
 solid(Vector3(x,1.3,.57),Vector3(2.67,2.6,1.33))
 var door=b.transform*Vector3(x,0,0)
 var opposite=door.x<0. and Pharmacy.in_frontage(door.z)
 var bulb=Color("#ffebaa") if opposite else amber
 b.box(Vector3(x,2.51,.3),Vector3(.31,.14,.23),bulb,146 if opposite else 0,1.52 if opposite else .9)
 if abs(door.z)<54.:fittings.entrance(b,x)
 var p=b.transform*Vector3(x,2.4,.51)
 # Exclude the end-of-street backdrop, which faces along the tram tracks.
 if abs(p.z)<60:approach(door,1.32)
 if abs(p.z)<48 and abs(p.x)<16:
  if opposite:
   opposite_entrance=door
   entrance_lamp=w.lamps.size()
   w.halo.set_shader_parameter("entrance_bulb",p)
  w.lamp(p,bulb,2.65 if opposite else 1.22,5.)
  w.glow(p,bulb,3.35 if opposite else 2.3,1.38 if opposite else .81)
func storefront(pharmacy):
 b.push(Vector3(-1.56,0,0))
 if pharmacy:
  dispensary.build(w,b.transform)
 else:
  store.build(w,b.transform,Color("#7d2320"))
 for i in range(-3,4):
  if i==1:approach(b.transform*Vector3(3.1,0,0),1.65)
  # Draw the original curtain and poster choices even for the new clear bays.
  if pharmacy or i==1:
   for j in 2:randi_range(24,31)
   if i!=1 and randf()<.68:randi_range(16,22)
   continue
  b.box(Vector3(i*3.1,1.66,.86),Vector3(2.96,2.17,.071),black,5)
  for j in range(2):
   b.signboard(Vector3(i*3.1+(j-.5)*1.414,1.67,.907),1.35,2.01,randi_range(24,31),.28 if i in [-2,-1] else .03,Color("#c59860") if i in [-2,-1] else Color("#243239"))
  for dy in [.66,2.29,2.7]:
   b.box(Vector3(i*3.1,dy,.94),Vector3(3.,.067,.086),metal,4)
  if randf()<.68:randi_range(16,22)
  var poster=[9,15,10,18,0,14,12]
  var offset=.65 if i%2 else -.65
  if i in [-2,-1,0,2]:
   Fixtures.paper(b,Vector3(i*3.1+offset,1.485,.941),.78,1.115,poster[i+3],.019*sin(i),.105,.016)
  for dx in [-.737,.737]:pane(Vector3(i*3.1+dx,1.692,.998),1.44,1.961,2)
 fittings.shopfront(b,pharmacy)
 b.box(Vector3(0,3.1,1.4),Vector3(22.,.27,2.9),concrete,1)
 b.box(Vector3(0,3.27,1.46),Vector3(22.1,.16,2.96),snow,3)
 if not pharmacy:
  b.box(Vector3(0,3.81,2.61),Vector3(9.9,.97,.18),soot,4)
  b.signboard(Vector3(0,3.81,2.72),9.78,.895,0,.72)
 b.box(Vector3(0,4.32,2.59),Vector3(9.97,.073,.28),snow,3)
 b.signboard(Vector3(8.92,2.89,2.9),2.71,.41,1,.28)
 b.signboard(Vector3(10.55,2.9,2.9),.43,.41,13,.28)
 var canopy=w.halos if pharmacy else B.new(w.halo)
 for x in [-6.,3.1]:
  var pos=b.transform*Vector3(x,2.81,2.08)
  var c=amber if pharmacy else cyan
  var broken=not pharmacy and x>0
  b.box(Vector3(x,2.91,2.08),Vector3(1.44,.115,.26),c,0 if pharmacy else 145,-1.2 if broken else 1.25)
  if not pharmacy:store.canopy_lamps.append(w.lamps.size())
  w.lamp(pos,c,1.91,7.,broken)
  w.glow(pos,c,3.8,-1. if broken else .85,false,canopy)
 if not pharmacy:
  store.canopy_glow=canopy.finish(w,"Гастроном • lamp halos")
  store.canopy_glow.extra_cull_margin=6
 b.pop()
func wire(a,d,sag,r=.013):
 var last=a
 for i in range(1,11):
  var t=i*.1
  var p=a.lerp(d,t)-Vector3.UP*sag*4.*t*(1.-t)
  b.rod(last,p,r,black,-1,4)
  last=p
func pole_z(i):
 # Keep the lamp and its overhead spans on the south side of the stop entrance.
 return 12.9 if i==1 else i*14.+2.
func streetlights():
 for i in range(-4,5):
  var z=pole_z(i)
  var s=1 if i%2==0 else -1
  var x=s*6.53
  var p=Vector3(x,0,z)
  var c=Color("#ffbc62") if i%3!=1 else Color("#96dccd")
  b.rod(p,p+Vector3(0,8.52,0),.165,concrete,.095,12,1)
  b.rod(p,p+Vector3(0,1.39,0),.176,soot,.16,12,4)
  for y in [1.32,1.47,5.91,6.42,7.51,7.68]:
   b.rod(p+Vector3.UP*y,p+Vector3.UP*(y+.057),.175 if y<2 else .13,metal,-1,10,4)
  solid(p+Vector3.UP*3,Vector3(.34,6,.34))
  occlusion(p+Vector3.UP*.019,1.33,1.21)
  b.rod(p+Vector3.UP*7.52,p+Vector3(-s*.92,8.12,0),.055,metal)
  b.rod(p+Vector3(-s*.92,8.12,0),p+Vector3(-s*2.52,8.18,0),.055,metal)
  b.rod(p+Vector3.UP*7.13,p+Vector3(-s*1.61,8.1,0),.027,metal)
  var bulb=p+Vector3(-s*2.59,8.,0)
  b.oval(bulb+Vector3.UP*.11,Vector3(.66,.17,.266),metal,4,14,6)
  b.oval(bulb,Vector3(.546,.126,.214),c,0,14,6,1.65)
  w.glow(bulb-Vector3.UP*.12,c,9.,1.65)
  w.lamp(bulb-Vector3.UP*.2,c,4.78,16.)
  for h in [5.97,6.37]:
   wire(Vector3(-14,h+.83,z),Vector3(14,h+.83,z),.7)
  for ax in [-1.6,1.6]:
   b.rod(Vector3(ax,5.73,z),Vector3(ax,6.6,z),.016,soot)
   b.rod(Vector3(ax-.27,5.74,z),Vector3(ax+.27,5.74,z),.034,metal)
   if i<4:wire(Vector3(ax,5.73,z),Vector3(ax,5.73,pole_z(i+1)),.064,.022)
  if i<3:
   for j in [0,.28,.61]:wire(p+Vector3.UP*(8.44-j),p+Vector3(0,8.44-j,pole_z(i+2)-z),1.23)
  if i%2==0:
   for y in [1.62,1.98]:
    b.push(p+Vector3(-s*.14,y,0),Vector3(0,-s*1.41,0))
    b.signboard(Vector3(0,0,.052),.21,.325,randi_range(16,23))
    b.pop()
 for side in [-1,1]:
  for z in range(-46,48,2):
   # Reuse the displaced railing panels near the pharmacy.
   if z not in [-10,-8,-6] and ((z+2)%14<4 or (side==1 and z in range(14,24))):continue
   if snow_edge(Vector3(side*6.,0,z))<1.26:continue
   b.push(Vector3(side*6.,.01,z))
   for j in [-1,1]:
    b.rod(Vector3(0,0,j),Vector3(0,.94,j),.037,metal,-1,6,4)
    b.rod(Vector3(0,.21,j),Vector3(0,.83,-j),.019,metal)
   for h in [.18,.87]:
    b.rod(Vector3(0,h,-1),Vector3(0,h,1),.027,metal)
   b.rod(Vector3(0,.896,-1),Vector3(0,.896,1),.018,snow)
   solid(Vector3(0,.48,0),Vector3(.18,.93,2.))
   b.pop()
 for s in [-1,1]:
  for i in range(-5,6):
   b.push(Vector3(i*2.8,0,s*48.64),Vector3(0,PI if s>0 else 0,0))
   b.box(Vector3(0,.63,0),Vector3(2.78,1.26,.62),concrete,1)
   b.box(Vector3(0,1.31,0),Vector3(2.8,.14,.67),snow,3)
   for x in range(-2,3):
    b.push(Vector3(x*.57,.71,.32),Vector3(0,0,.51))
    b.box(Vector3.ZERO,Vector3(.29,.91,.022),Color("#99251b"),4)
    b.pop()
   if i%3==0:b.signboard(Vector3(0,1.01,.35),1.61,.44,10,.21)
   b.oval(Vector3(.2,-.08,.56),Vector3(1.86,.52,1.13),snow,3)
   b.pop()
 flush("Trolley wires and fencing")
func twig(p,dir,r,depth):
 var q=p+dir
 b.rod(p,q,r,Color("#403837"),r*.62,6 if depth>1 else 4,109)
 if abs(dir.normalized().y)<.65 and depth>1:
  b.rod(p+Vector3.UP*r*.85,q+Vector3.UP*r*.6,r*.41,snow,r*.21,4,3)
 if depth<=0:return
 var length=dir.length()
 for i in range(3 if depth>1 else 2):
  var angle=randf_range(0,TAU)
  var spread=Vector3(cos(angle),randf_range(-.26,.78),sin(angle))
  var v=(dir.normalized()+spread*randf_range(.46,1.23)+Vector3.UP*.16).normalized()
  twig(q,v*length*randf_range(.48,.84),r*.59,depth-1)
func foliage():
 for s in [-1,1]:
  for i in range(-6,7):
   var z=i*8+randf_range(-1.,1.)
   if s>0 and z>10 and z<26:continue
   var p=Vector3(s*randf_range(7.14,8.36),0,z)
   # Move trunk, branches, root mound and collision together.
   if s<0 and i==2:p.z=11.46
   if s<0 and i==3:p.z=26.58
   for path in paths:
    if path.x*s<0:continue
    if absf(p.z-path.y)<path.w+1.78:
     var offset=signf(p.z-path.y)
     if s>0 and i==0:offset=-1.
     p.z=path.y+offset*(path.w+1.78)
   var h=randf_range(1.7,2.94)
   var q=p+Vector3(randf_range(-.24,.24),h,.18)
   b.rod(p,q,.196,Color("#473e37"),.129,10,109)
   for j in range(5):
    var t=TAU*j*.2
    twig(q-Vector3.UP*randf()*.34,Vector3(cos(t)*1.12,randf_range(1.3,2.83),sin(t)*1.22),.083,3)
   twig(q,Vector3(.19,2.94,.2),.121,4)
   solid(p+Vector3.UP,Vector3(.4,2,.4))
   drift(p,Vector3(.77,.24,1.04))
   occlusion(p+Vector3.UP*.018,2.5,3.8,.59)
   if i%3==0:flush("Poplars")
 flush("Leafless trees")
func market():
 kiosk(KIOSK,-PI/2)
 phone(Vector3(-10.24,0,-13.),1.81)
 shelter(STOP)
 for side in [-1,1]:
  var seats=[-38.,-21.7,3.8,29.,44.2] if side<0 else [-41.,-23.,28.,36.6]
  for z in seats:
   b.push(Vector3(9.74*side,0,z),Vector3(0,-side*PI/2,0))
   bench()
   bin_at(Vector3(1.71,0,.26))
   b.pop()
 for i in range(84):
  var x=randf_range(3.,11.1)
  var z=randf_range(-43,44)
  if i%2==0:
   x=-x
  b.push(Vector3(x,.014 if absf(x)>5.76 else .005,z),Vector3(-PI/2,randf_range(0,TAU),0))
  var paper=randi_range(16,23)
  if snow_edge(b.transform.origin)>.16:gutter.bill(b,paper)
  b.pop()
 flush("Street furniture")
 gutter.litter(self)
 flush("Leaf litter and handbills")
func bench():
 for x in [-.81,.81]:
  b.box(Vector3(x,.245,.0),Vector3(.126,.49,.59),metal,4)
  b.rod(Vector3(x,.41,-.22),Vector3(x,.913,-.326),.04,metal)
 for j in range(4):
  b.box(Vector3(0,.485,-.204+.135*j),Vector3(2.14,.056,.12),Color("#744f38"),108)
 for j in range(3):
  b.box(Vector3(0,.63+j*.123,-.25-.022*j),Vector3(2.14,.104,.061),Color("#744f38"),108)
 b.box(Vector3(0,.94,-.29),Vector3(2.15,.064,.089),snow,3)
 b.oval(Vector3(-.26,.51,-.059),Vector3(.861,.087,.223),snow,3)
 solid(Vector3(0,.46,0),Vector3(2.15,.92,.62))
 occlusion(Vector3(0,.022,0),3.29,1.63)
func bin_at(p):
 b.push(p)
 b.loft(Vector3.ZERO,[[.015,.181,.181],[.61,.224,.224],[.644,.229,.229],[.66,.196,.196]],Color("#31504c"),4,12)
 b.rod(Vector3(0,.521,0),Vector3(0,.586,0),.208,black,-1,12,0,0,true)
 b.oval(Vector3(0,.63,-.11),Vector3(.179,.087,.112),snow,3)
 solid(Vector3(0,.32,0),Vector3(.42,.64,.42))
 occlusion(Vector3(0,.024,0),1.25,1.25)
 b.pop()
func kiosk(p,angle):
 b.push(p,Vector3(0,angle,0))
 var green=Color("#246069")
 solid(Vector3(0,1.44,0),Vector3(3.55,2.88,2.41))
 b.box(Vector3(0,1.44,0),Vector3(3.55,2.88,2.35),green,4,0,.54)
 b.box(Vector3(0,.163,0),Vector3(3.63,.32,2.44),metal,4)
 for j in range(26):
  b.box(Vector3(-1.72+j*.137,.681,1.191),Vector3(.019,.81,.04),blue,4)
 b.box(Vector3(0,2.81,0),Vector3(4.,.23,2.94),ivory,4)
 b.box(Vector3(0,2.99,0),Vector3(4.04,.17,2.99),snow,3)
 for i in range(3):
  b.push(Vector3.ZERO,Vector3(0,[0.,-PI/2,PI/2][i],0))
  var z=1.19 if i==0 else 1.79
  var width=3.36 if i==0 else 2.26
  b.box(Vector3(0,1.89,z),Vector3(width,1.51,.055),soot)
  b.box(Vector3(0,1.88,z+.04),Vector3(width-.08,1.41,.039),Color("#4f6966"),5,.076)
  for j in range(9 if i==0 else 6):
   var x=-width*.5+.214+j*.365
   if i==0 and j in [3,4,5]: continue
   for k in range(3):
    var old=randi_range(16,23)
    var id=[8,9,22,10,11,12,8,13,18][posmod(j*2+k*5+i,9)]
    var spot=Vector3(x,1.43+.409*k,z+.074)
    var emit=.426 if i==0 else .13
    if (i+j+k)%4==0:b.signboard(spot,.329,.381,old,emit)
    else:Fixtures.print_at(b,spot,.313,.381,id,emit)
  for k in [1.207,1.646,2.059,2.502]:
   b.box(Vector3(0,k,z+.079),Vector3(width,.022,.03),metal,4)
  for s in [-1,1]:
   b.box(Vector3(s*width*.49,1.88,z+.09),Vector3(.052,1.49,.082),ivory,4)
   b.box(Vector3(s*width*.182,1.88,z+.09),Vector3(.052,1.49,.082),ivory,4)
  if i:
   pane(Vector3(0,1.887,z+.114),width-.11,1.31,2)
  else:
   for s in [-1,1]:pane(Vector3(s*1.117,1.876,z+.116),.968,1.32,2)
  b.box(Vector3(0,1.103,z+.104),Vector3(width+.1,.071,.26),ivory,4)
  b.box(Vector3(0,1.154,z+.166),Vector3(width,.037,.141),snow,3)
  b.pop()
 b.box(Vector3(0,1.836,1.322),Vector3(1.12,1.29,.061),metal,4)
 for i in range(13):
  b.box(Vector3(0,1.248+i*.094,1.364),Vector3(1.07,.059,.046),concrete,4)
 Fixtures.print_at(b,Vector3(.017,1.86,1.396),.515,.42,21,.25)
 fittings.newsstand(b)
 b.box(Vector3(0,2.833,1.491),Vector3(3.86,.47,.12),green,4)
 b.signboard(Vector3(0,2.837,1.56),3.78,.417,2,.81)
 b.box(Vector3(0,3.102,1.505),Vector3(3.94,.118,.24),snow,3)
 var spot=b.transform*Vector3(0,2.551,1.66)
 w.glow(spot,amber,2.8,.66)
 w.lamp(spot,amber,1.35,5.6)
 for i in range(16):
  var x=randf_range(-1.83,1.83)
  b.rod(Vector3(x,2.72,1.496),Vector3(x,randf_range(2.36,2.63),1.5),randf_range(.013,.031),snow,.001,5,7)
 b.box(Vector3(0,2.55,1.46),Vector3(1.089,.046,.128),amber,0,.98)
 for x in [-1.76,1.76]:
  b.oval(Vector3(x,.08,0),Vector3(.51,.42,1.64),snow,3)
 bin_at(Vector3(-2.31,0,1.074))
 occlusion(Vector3(0,.016,0),6.4,5.5,.87)
 b.pop()
func phone(p,angle):
 b.push(p,Vector3(0,angle,0))
 var red=Color("#a62b1d")
 solid(Vector3(0,1.2,0),Vector3(1.24,2.43,1.24))
 b.box(Vector3(0,.084,0),Vector3(1.32,.161,1.32),metal,4)
 b.box(Vector3(0,2.331,0),Vector3(1.32,.27,1.32),red,4)
 b.box(Vector3(0,2.5,0),Vector3(1.36,.129,1.36),snow,3)
 for j in range(4):
  b.push(Vector3.ZERO,Vector3(0,j*PI/2,0))
  b.signboard(Vector3(0,2.331,.665),1.211,.219,3,1.)
  b.box(Vector3(.57,1.2,.57),Vector3(.096,2.36,.096),red,4)
  if j:
   pane(Vector3(0,1.474,.567),1.114,1.462,1)
   for dx in [-.51,.51]:b.box(Vector3(dx,1.477,.567),Vector3(.029,1.47,.051),soot,4)
   for y in [.73,1.77]:b.box(Vector3(0,y,.567),Vector3(1.12,.064,.112),red,4)
   b.box(Vector3(0,.46,.567),Vector3(1.139,.62,.086),red,4)
  b.pop()
 b.box(Vector3(0,1.49,-.41),Vector3(.41,.691,.284),Color("#427369"),4)
 b.rod(Vector3(.021,1.413,-.29),Vector3(.021,1.413,-.237),.114,metal,-1,24,7,0,true)
 fittings.phone(b)
 wire(Vector3(-.2,1.4,-.23),Vector3(-.33,.84,.15),.19,.014)
 b.rod(Vector3(-.33,.84,.15),Vector3(-.26,.526,.15),.034,black)
 for q in [Vector3(-.33,.84,.15),Vector3(-.26,.526,.15)]:b.oval(q,Vector3(.063,.049,.075),soot,7)
 b.box(Vector3(0,2.174,0),Vector3(.291,.071,.27),cyan,0,1.)
 w.lamp(b.transform*Vector3(0,2.,.28),cyan,1.81,4.2)
 w.glow(b.transform*Vector3(0,2.1,.24),cyan,1.5,.69)
 occlusion(Vector3(0,.023,0),2.6,2.5)
 b.pop()
func shelter(p):
 b.push(p,Vector3(0,PI/2,0))
 solid(Vector3(0,1.28,-.87),Vector3(5.88,2.61,.186))
 for x in [-2.84,0.,2.84]:
  b.box(Vector3(x,1.31,-.85),Vector3(.136,2.62,.137),blue,4)
  b.rod(Vector3(x,1.96,-.85),Vector3(x,2.55,.61),.051,blue)
 b.box(Vector3(0,2.663,0),Vector3(6.11,.241,2.81),blue,4)
 b.box(Vector3(0,2.844,0),Vector3(6.18,.16,2.86),snow,3)
 b.box(Vector3(0,1.16,-.87),Vector3(5.74,2.16,.128),Color("#335967"),4)
 for j in range(23):
  b.box(Vector3(-2.711+j*.245,1.29,-.791),Vector3(.03,2.39,.04),metal)
 for i in range(4):
  var p0=Vector3(-2.12+i*1.35,1.54,-.74)
  b.box(p0,Vector3(.97,1.342,.038),metal,4)
  Fixtures.paper(b,p0+Vector3.BACK*.029,.903,1.277,[11,9,10,13][i],.006*i,.103,.015)
 b.signboard(Vector3(0,2.65,1.411),3.6,.296,1,.61)
 for x in [-1.4,1.4]:
  b.push(Vector3(x,0,-.315))
  bench()
  b.pop()
 b.box(Vector3(0,2.489,.154),Vector3(1.44,.104,.264),cyan,0,.86)
 w.lamp(b.transform*Vector3(0,2.363,.16),cyan,1.12,4.92)
 b.pop()
 b.push(Vector3(-6.48,0,p.z-3.68),Vector3(0,.45,0))
 solid(Vector3(0,1.61,0),Vector3(.13,3.22,.13))
 b.rod(Vector3.ZERO,Vector3(0,3.41,0),.053,metal)
 b.box(Vector3(0,3.,0),Vector3(1.11,.82,.08),blue,4)
 b.signboard(Vector3(0,3.18,.045),1.052,.357,5,.31)
 b.signboard(Vector3(0,2.803,.045),1.052,.357,4,.37)
 b.box(Vector3(0,1.62,.084),Vector3(.456,.629,.051),blue,4)
 Fixtures.print_at(b,Vector3(.0,1.62,.112),.415,.583,7,.096)
 pane(Vector3(.0,1.62,.119),.41,.577,2)
 b.box(Vector3(0,3.427,0),Vector3(1.14,.07,.117),snow,3)
 b.pop()
# The vehicles have octagonal horizontal sections, including tapered glass.
func coachwork(rows,paint,k=136):
 Interiors.coachwork(b,rows,paint,k)

# Retain the RAF ambulance's original outlines for the fitted decals.
func shell(rows,paint,k=4):
 var prev=[]
 for row in rows:
  var y=row[0]
  var x=row[1]
  var front=row[2]
  var back=row[3]
  var bevel=row[4]
  var points=[Vector3(-x+bevel,y,front),Vector3(x-bevel,y,front),Vector3(x,y,front-bevel),Vector3(x,y,back+bevel),Vector3(x-bevel,y,back),Vector3(-x+bevel,y,back),Vector3(-x,y,back+bevel),Vector3(-x,y,front-bevel)]
  if prev.size():
   for i in 8:
    var j=(i+1)%8
    var u=points[j]-points[i]
    var v=points[i]-prev[i]
    var n=u.cross(v).normalized()
    if k==5:
     var pane_points=[prev[i],points[i],points[j],prev[j]]
     var coords=[Vector2.DOWN,Vector2.ZERO,Vector2.RIGHT,Vector2.ONE]
     glass.transform=b.transform
     var start=glass.vertices.size()
     for idx in 4:glass.vertex(pane_points[idx],n,Color.WHITE,coords[idx],Vector2(1,0))
     glass.face(start,start+1,start+2,start+3)
     b.rod(prev[i],points[i],.023,black,-1,7,4)
     b.rod(prev[i],prev[j],.014,soot)
     b.rod(points[i],points[j],.014,soot)
    else:
     var start=b.vertices.size()
     for a in [prev[i],points[i],points[j],prev[j]]:
      b.vertex(a,n,paint,Vector2.ZERO,Vector2(k,0))
     b.face(start,start+1,start+2,start+3)
  prev=points
 var start=b.vertices.size()
 for i in 8:b.vertex(prev[i],Vector3.UP,paint,Vector2.ZERO,Vector2(k,0))
 for j in range(1,7):b.indices.append_array(PackedInt32Array([start,start+j+1,start+j]))
func vehicles():
 tram()
 flush("Трамвай 17")
 car(Vector3(4.21,0,24.2),-.116,Color("#cba054"),true)
 flush("Patrol car")
 car(Vector3(-4.29,0,8.4),.088,Color("#8e3424"))
 flush("Parked sedan 1")
 car(Vector3(4.48,0,-12.1),PI,Color("#92866e"))
 flush("Parked sedan 2")
 car(Vector3(-4.33,0,-33.5),-.11,Color("#415669"))
 flush("Parked sedan 3")
 preload("res://ambulance.gd").new().build(self)
 flush("RAF ambulance")
func tram():
 b.push(TRAM)
 var cream=Color("#dac8a6")
 var red=Color("#b32f1c")
 var pale=Color("#ffdd99")
 solid(Vector3(0,1.77,0),Vector3(2.49,3.54,13.97))
 for i in range(-5,6,2):
  occlusion(Vector3(0,.015,i),4.97,6.1,.94)
 for s in [-1,1]:
  b.box(Vector3(.76*s,.49,0),Vector3(.17,.43,11.86),soot)
  for z in [-5.,-3.2,3.2,5.]:
   b.rod(Vector3(s*.61,.345,z),Vector3(s*.84,.345,z),.34,black,-1,22,4,0,true)
   b.rod(Vector3(s*.83,.345,z),Vector3(s*.87,.345,z),.16,metal,-1,16,4,0,true)
   b.box(Vector3(s*.89,.345,z),Vector3(.08,.174,.26),soot)
 coachwork([[.47,1.12,6.73,-6.73,.46],[.71,1.22,6.96,-6.96,.39],[1.48,1.26,7.,-7.,.34],[1.63,1.245,7.,-7.,.34]],red)
 coachwork([[1.59,1.26,7.01,-7.01,.34],[1.74,1.25,7.,-7.,.34]],cream)
 Interiors.tram(b)
 coachwork([[2.96,1.26,7.,-7.,.34],[3.32,1.24,6.96,-6.96,.36],[3.48,1.08,6.77,-6.77,.41]],cream)
 coachwork([[3.46,1.11,6.78,-6.78,.41],[3.55,1.04,6.72,-6.72,.44]],snow,3)
 for s in [-1,1]:
  b.push(Vector3.ZERO,Vector3(0,s*PI/2,0))
  for j in range(-5,6):
   var x=j*1.173
   var door=j in [-5,0,5] and s==-1
   if door:
    b.box(Vector3(x,1.82,1.257),Vector3(1.196,2.61,.046),soot,4)
    for dx in [-.42,-.14,.14,.42]:
     b.box(Vector3(x+dx,1.83,1.291),Vector3(.254,2.54,.051),cream,4)
     b.box(Vector3(x+dx,2.31,1.322),Vector3(.188,1.09,.021),black,5)
     b.box(Vector3(x+dx,1.,1.322),Vector3(.183,.46,.014),concrete,4)
    b.box(Vector3(x,.48,1.261),Vector3(1.21,.095,.26),metal,4)
    b.box(Vector3(x,.54,1.31),Vector3(1.16,.038,.16),snow,3)
   else:
    pane(Vector3(x,2.365,1.241),1.08,1.22,2)
    for dx in [-.558,.558]:
     b.box(Vector3(x+dx,2.365,1.226),Vector3(.059,1.284,.072),cream,4)
     b.box(Vector3(x+dx*.945,2.365,1.254),Vector3(.023,1.219,.025),soot)
    for dy in [-.58,.58]:b.box(Vector3(x,2.365+dy,1.249),Vector3(1.065,.047,.044),soot)
    b.box(Vector3(x,2.631,1.255),Vector3(1.069,.026,.055),metal,4)
    b.box(Vector3(x,1.751,1.284),Vector3(1.07,.043,.071),snow,3)
    if j in [-3,2,4] and s>0:
     b.box(Vector3(x+.25,2.541,1.183),Vector3(.382,.515,.018),soot,4)
     Fixtures.print_at(b,Vector3(x+.25,2.541,1.195),.367,.49,9 if j<0 else 7,.149)
    for y in [.69,1.48]:b.box(Vector3(x,y,1.242),Vector3(1.176,.041,.046),cream,4)
    if j in [-1,2]:b.signboard(Vector3(x,1.18,1.264),.61,.28,14,.18)
  b.pop()
  b.push(Vector3.ZERO,Vector3(0,PI if s<0 else 0.,0))
  for side in [-1,1]:
   pane(Vector3(side*.451,2.354,6.988),.905,1.247,1)
   b.push(Vector3(1.07*side,2.36,6.829),Vector3(0,side*PI/4,0))
   pane(Vector3.ZERO,.49,1.256,1)
   b.pop()
   b.box(Vector3(side*1.229,2.351,6.569),Vector3(.068,1.27,.232),cream,4)
   for y in [1.764,2.948]:
    b.box(Vector3(side*.452,y,7.004),Vector3(.901,.033,.039),soot)
  for dx in [-.91,0.,.91]:
   b.box(Vector3(dx,2.37,7.014),Vector3(.046,1.29,.055),cream,4)
  for dx in [-.46,.46]:
   b.rod(Vector3(dx+.12,1.74,7.05),Vector3(dx-.24,2.25,7.06),.014,soot)
   b.rod(Vector3(dx-.16,2.13,7.061),Vector3(dx+.21,2.5,7.07),.016,black)
   b.rod(Vector3(dx*2.,1.95,6.99),Vector3(dx*2.83,1.95,6.99),.022,metal)
   b.box(Vector3(dx*2.83,2.07,6.99),Vector3(.158,.29,.097),metal,4)
   b.rod(Vector3(dx*1.59,1.25,6.976),Vector3(dx*1.59,1.25,7.059),.085,soot,-1,12,4,0,true)
   b.rod(Vector3(dx*1.59,1.25,7.06),Vector3(dx*1.59,1.25,7.078),.063,amber if s>0 else Color.RED,-1,12,4,.79,true)
  Trim.tram_end(b)
  b.box(Vector3(0,.655,6.946),Vector3(1.896,.159,.24),metal,4)
  b.box(Vector3(0,.751,6.971),Vector3(1.881,.066,.26),snow,3)
  b.box(Vector3(0,.432,7.015),Vector3(.21,.17,.55),black,4)
  b.box(Vector3(0,.437,7.27),Vector3(.39,.21,.157),metal,4)
  b.box(Vector3(0,3.145,7.017),Vector3(1.638,.38,.094),metal,4)
  b.signboard(Vector3(0,3.145,7.074),1.56,.316,4,1.14)
  b.signboard(Vector3(.576,.973,7.019),.41,.19,14,.34)
  b.rod(Vector3(0,1.21,7.),Vector3(0,1.21,7.12),.211,soot,-1,28,4,0,true)
  Trim.headlamp(b,Vector3(0,1.21,7.119),.17,pale if s>0 else red,1.67 if s>0 else .59,44)
  if s>0:
   var p=b.transform*Vector3(0,1.21,7.185)
   w.glow(p,pale,5.63,1.76)
   w.lamp(p+Vector3(0,.17,1.02),pale,1.58,8.4,false,false,true)
  else:
   var p=b.transform*Vector3(0,1.21,7.185)
   w.glow(p,red,4.,1.58)
   w.lamp(p+Vector3(0,.08,-.51),Color("#ff2010"),1.38,4.35)
  b.pop()
 for i in [-3.,1.,4.]:
  b.box(Vector3(0,3.57,i),Vector3(1.36,.21,1.4),metal,4)
  b.box(Vector3(0,3.704,i),Vector3(1.39,.086,1.43),snow,3)
 for s in [-1,1]:
  for x in [-.45,.45]:
   b.rod(Vector3(x,3.65,4.),Vector3(x,4.64,4.+1.45*s),.039,soot)
   b.rod(Vector3(x,4.64,4.+1.45*s),Vector3(x,5.695,4.),.032,metal)
 b.rod(Vector3(-.88,5.695,4.),Vector3(.88,5.695,4.),.037,soot)
 b.pop()
func car(p,yaw,paint,patrol=false):
 b.push(p,Vector3(0,yaw,0))
 var chrome=Color("#b2b4ab")
 var light=Color("#ffdea2")
 solid(Vector3(0,.78,0),Vector3(1.69,1.56,4.27))
 occlusion(Vector3(0,.015,0),3.49,7.23,.99)
 for s in [-1,1]:
  occlusion(Vector3(0,.017,s*1.41),2.91,2.77,.91)
  for z in [1.32,-1.34]:
   var q=Vector3(s*.836,.313,z)
   Interiors.wheel_well(b,q,s,paint)
   Trim.tire(b,q,s)
 coachwork([[.268,.748,2.004,-2.015,.104],[.503,.817,2.112,-2.14,.087],[.788,.825,2.11,-2.12,.071],[.881,.792,2.067,-2.064,.084],[.908,.75,2.,-2.,.09]],paint)
 Interiors.sedan(b)
 shell([[.886,.766,1.01,-1.522,.082],[1.359,.633,.532,-1.138,.102]],Color("#33454a"),5)
 coachwork([[1.348,.647,.536,-1.142,.1],[1.402,.629,.517,-1.11,.138],[1.437,.534,.43,-1.03,.168]],paint)
 coachwork([[1.43,.566,.455,-1.061,.144],[1.47,.509,.421,-1.008,.158]],snow,3)
 for s in [-1,1]:
  for pair in [[1.008,.533],[-.177,-.177],[-1.504,-1.133]]:
   b.rod(Vector3(s*.75,.898,pair[0]),Vector3(s*.623,1.36,pair[1]),.039,paint,-1,9,4)
  b.rod(Vector3(s*.754,.911,.751),Vector3(s*.624,1.35,.391),.016,chrome)
  b.rod(Vector3(s*.764,.904,1.),Vector3(s*.764,.904,-1.51),.019,chrome)
  b.rod(Vector3(s*.656,1.358,.481),Vector3(s*.656,1.358,-1.1),.018,chrome)
  b.box(Vector3(s*.825,.621,0),Vector3(.021,.031,4.085),chrome,7)
  b.box(Vector3(s*.84,.939,.814),Vector3(.224,.118,.069),metal,4)
  b.rod(Vector3(s*.812,.866,.823),Vector3(s*.912,.953,.824),.016,chrome)
  b.push(Vector3.ZERO,Vector3(0,s*PI/2,0))
  if patrol:
   b.box(Vector3(0,.729,.829),Vector3(4.,.218,.014),Color("#163458"),4)
   b.signboard(Vector3(.24,.736,.84),1.09,.164,7,.22)
  b.pop()
  Trim.door(b,s,patrol)
  b.push(Vector3.ZERO,Vector3(0,PI if s<0 else 0.,0))
  Trim.bumper(b)
  b.box(Vector3(0,.399,2.127),Vector3(1.675,.107,.116),chrome,Trim.CHROME)
  b.box(Vector3(0,.398,2.189),Vector3(1.619,.043,.018),soot)
  b.box(Vector3(0,.515,2.152),Vector3(.543,.147,.045),soot)
  b.signboard(Vector3(0,.518,2.18),.514,.116,8,.096)
  if s>0:
   b.box(Vector3(0,.712,2.109),Vector3(1.514,.236,.039),black)
   Trim.grille(b)
   for j in range(7):b.box(Vector3(0,.623+j*.029,2.138),Vector3(.774,.012,.014),chrome,Trim.CHROME)
   for dx in [-.664,-.487,.487,.664]:
    b.rod(Vector3(dx,.711,2.101),Vector3(dx,.711,2.148),.093,black,-1,24)
    Trim.headlamp(b,Vector3(dx,.711,2.148),.077,light if patrol else concrete,1.09 if patrol else 0.)
    if patrol and abs(dx)>.55:
     w.glow(b.transform*Vector3(dx,.711,2.18),light,2.79,1.27)
   if patrol:w.lamp(b.transform*Vector3(0,.769,3.37),light,.94,5.1,false,false,true)
  else:
   for dx in [-.54,.54]:
    b.box(Vector3(dx,.681,2.127),Vector3(.357,.139,.043),Color("#a4130d"),7,.12)
    b.box(Vector3(dx*1.213,.68,2.15),Vector3(.094,.112,.017),amber,5)
  b.pop()
 for x in [-.3,.32]:
  b.rod(Vector3(x,.926,1.),Vector3(x+.22,.985,.953),.012,black)
  b.rod(Vector3(x-.18,.983,.955),Vector3(x+.29,.983,.955),.009,black)
 if patrol:
  b.box(Vector3(0,1.506,-.15),Vector3(1.35,.061,.14),metal,7)
  b.rod(Vector3(0,1.532,-.15),Vector3(0,1.608,-.15),.145,black,-1,28,4,0,true)
  Trim.roof_light(b)
  w.glow(b.transform*Vector3(0,1.68,-.15),amber,3.8,1.85,true)
  w.lamp(b.transform*Vector3(0,1.836,-.15),Color("#ff8532"),1.52,7.87,false,false,false,true)
  b.rod(Vector3(-.6,.89,-1.771),Vector3(-.66,2.29,-1.94),.009,soot,.003)
 else:
  for x in [-.34,.27]:
   b.oval(Vector3(x,.895,1.474),Vector3(.447,.082,.496),snow,3)
  b.oval(Vector3(0,.91,-1.721),Vector3(.748,.084,.307),snow,3)
  b.oval(Vector3(.46,.036,1.34),Vector3(.655,.207,.548),snow,3)
 b.pop()
func evidence():
 # Cast-iron access covers, left luggage, and a trail from the tram stop.
 for p in COVERS:
  b.push(p)
  b.rod(Vector3.ZERO,Vector3(0,.013,0),.413,black,-1,36,4,0,true)
  b.rod(Vector3(0,.014,0),Vector3(0,.023,0),.372,metal,-1,36,4,0,true)
  for i in range(-5,6):
   var x=i*.061
   var r=sqrt(.348*.348-x*x)
   b.box(Vector3(x,.027,0),Vector3(.028,.009,r*2.),soot,4)
  for z in [-.219,.219]:
   b.box(Vector3(0,.034,z),Vector3(.147,.01,.036),black)
  b.pop()
 for point in [STOP+Vector3(.45,.012,-2.14),Vector3(-9.83,.012,-11.83)]:
  b.push(point,Vector3(0,.78,0))
  var leather=Color("#683720")
  b.box(Vector3(0,.189,0),Vector3(.585,.364,.194),leather,4)
  for x in [-.193,.193]:
   b.box(Vector3(x,.189,0),Vector3(.038,.376,.204),soot,7)
   b.box(Vector3(x,.251,.105),Vector3(.054,.05,.009),Color("#c79b61"),7)
  for x in [-.08,.08]:
   b.rod(Vector3(x,.362,0),Vector3(x,.419,0),.012,metal)
  b.rod(Vector3(-.08,.419,0),Vector3(.08,.419,0),.017,black)
  b.signboard(Vector3(0,.167,.101),.21,.074,11,.16)
  occlusion(Vector3(0,.01,0),1.2,.72,.83)
  solid(Vector3(0,.2,0),Vector3(.58,.4,.21))
  b.pop()
 b.push(Vector3(6.91,.013,6.42),Vector3(0,.31,0))
 b.box(Vector3(0,.12,0),Vector3(.43,.236,.34),Color("#907054"),9)
 for j in range(3):
  b.box(Vector3(-.16+.16*j,.237,0),Vector3(.144,.012,.34),Color("#6c523f"),9)
 occlusion(Vector3(0,.011,0),.95,.68)
 solid(Vector3(0,.14,0),Vector3(.44,.28,.35))
 for i in range(8):
  var p=Vector3(randf_range(.27,.75),.057,randf_range(-.271,.62))
  b.oval(p,Vector3(.059,.062,.059),Color("#a4321d"),4)
  occlusion(p-Vector3.UP*.047,.19,.157)
 b.pop()
