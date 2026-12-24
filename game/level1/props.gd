extends RefCounted
# Coordinates for the stretcher are metres from the canvas. Head to the left.
const MeshBatch=preload("res://batch.gd")
const chrome=Color("#b1b8b2")
const iron=Color("#4a524f")
const rubber=Color("#282723")
const wrap=Color("#ccc6b5")
const hospital=Color("#b9c9c4")
const seam=Color("#728a8a")
const trousers=Color("#777465")
const hand=Color("#b38772")
const leather=Color("#352a22")
const paper=Color("#ecdbb8")
const ochre=Color("#d49c30")
const brass=Color("#c38d45")
const INK=Color("#302f2e")
var b
var world
var folder
var notebook
var dictaphone
var stretcher
var victim
var cot_contacts
var street_body
var exhibit
var shelf_egg
var shade
var torch
var cover
var rng=RandomNumberGenerator.new()

func parent(label):
 var n=Node3D.new()
 n.name=label
 world.add_child(n)
 return n

func build(w):
 world=w
 rng.seed=471988
 folder=parent("Investigation file")
 notebook=parent("Case notes")
 dictaphone=parent("Tape recorder")
 stretcher=parent("Orderly")
 exhibit=parent("Specimen")
 cover=parent("Paper shadow")
 b=MeshBatch.new(w.winter)
 paperwork()
 # Fit the illustrated file to the A4 pinch in Hold_Document.
 b.finish(folder,"Case 47").scale=Vector3(.21/.239,.12,.297/.328)
 # A field notebook supports the file, leaving room under the near edges.
 b=MeshBatch.new(w.winter)
 b.box(Vector3(0,.033,0),Vector3(.17,.060,.16),paper,9)
 for y in [.002,.065]:b.box(Vector3(0,y,0),Vector3(.177,.004,.167),leather,12)
 b.box(Vector3(-.086,.034,0),Vector3(.007,.062,.166),leather,12)
 b.finish(notebook,"Bound notes")
 b=MeshBatch.new(w.contact)
 b.shadow(Vector3(0,0,0),.35,.46,.98)
 b.finish(cover,"Folder occlusion")
 b=MeshBatch.new(w.winter)
 recorder()
 b.finish(dictaphone,"Recorder")
 b=MeshBatch.new(w.winter)
 shade=MeshBatch.new(w.contact)
 cot()
 evidence()
 b.finish(stretcher,"Canvas cot")
 b=MeshBatch.new(w.winter)
 clothes()
 shroud()
 pocket()
 victim=b.finish(stretcher,"Victim")
 cot_contacts=shade.finish(victim,"Soft contacts")
 b=MeshBatch.new(w.winter)
 egg()
 b.finish(exhibit,"Cracked shell")
 torch=parent("Inspection light")
 b=MeshBatch.new(w.winter)
 flashlight()
 b.finish(torch,"Reflector and knurled grip")

func stand_victim(feet,facing):
 # The cot model has its feet along +X and its chest facing +Y.
 # Anchor the soles at the requested height and keep the egg in the pocket.
 cot_contacts.hide()
 exhibit.reparent(victim)
 street_body=StaticBody3D.new()
 street_body.name="Orderly on the tracks"
 street_body.position=feet
 street_body.rotation.y=atan2(facing.x,facing.z)
 street_body.collision_mask=0
 world.add_child(street_body)
 victim.reparent(street_body,false)
 victim.transform=Transform3D(Basis(Vector3.DOWN,Vector3.BACK,Vector3.LEFT),
  Vector3(0,victim.get_aabb().end.x,-.129))
 victim.show()
 exhibit.show()
 # Use the actual silhouette for both flashlight aiming and contact.
 var shape=CollisionShape3D.new()
 shape.shape=victim.mesh.create_trimesh_shape()
 shape.shape.backface_collision=true
 shape.transform=victim.transform
 street_body.add_child(shape)

func remove_victim():
 victim.hide()
 exhibit.hide()
 if street_body:
  # Retain the hidden source meshes referenced by the flashlight depth pass.
  street_body.hide()
  street_body.collision_layer=0

func top(p,width,height,tile,emit=.04):
 b.quad(p,Vector3.RIGHT*width*.5,Vector3.FORWARD*height*.5,Color.WHITE,tile,emit)

func paperwork():
 # Cardboard covers, paper signatures, linen hinge and cotton string.
 b.box(Vector3(0,-.006,0),Vector3(.239,.003,.328),Color("#986638"),9)
 for j in range(7):
  b.push(Vector3(.003,j*.00148-.004,0),Vector3(0,rng.randf_range(-.012,.012),0))
  b.box(Vector3.ZERO,Vector3(.227,.00145,.318),paper*rng.randf_range(.8,1.04))
  b.pop()
 b.box(Vector3(0,.006,0),Vector3(.239,.002,.328),Color("#c6a575"))
 top(Vector3(0,.0073,0),.239,.328,13,.1)
 b.box(Vector3(-.116,0,0),Vector3(.009,.016,.328),Color("#9f7047"),6)
 for z in [-.094,.094]:
  b.rod(Vector3(-.106,.006,z),Vector3(-.106,.0088,z),.0042,brass,-1,20,7,0,true)
  b.rod(Vector3(-.106,.0088,z),Vector3(-.106,.009,z),.0025,leather,-1,16,7,0,true)
  b.rod(Vector3(-.106,.009,z),Vector3(-.121,.009,z-.001),.0014,paper)
  b.rod(Vector3(-.121,.009,z-.001),Vector3(-.121,-.008,z-.001),.0014,paper)
 b.rod(Vector3(-.106,.009,-.094),Vector3(-.106,.009,.094),.0014,paper)
 for z in [-.095,.043]:
  b.box(Vector3(.124,.002,z),Vector3(.024,.002,.047),Color("#91412a"),6)
 # Bent clip on the top edge.
 var points=[Vector3(-.076,.009,-.168),Vector3(-.076,.009,-.127),Vector3(-.074,.009,-.124),Vector3(-.068,.009,-.124),Vector3(-.066,.009,-.127),Vector3(-.066,.009,-.164),Vector3(-.068,.009,-.168),Vector3(-.074,.009,-.168),Vector3(-.074,.009,-.136)]
 for j in range(1,points.size()):
  b.rod(points[j-1],points[j],.00086,chrome,-1,8,7)

func recorder():
 b.box(Vector3(0,.024,0),Vector3(.106,.044,.184),rubber,12)
 b.box(Vector3(0,.045,0),Vector3(.104,.012,.182),iron,4)
 top(Vector3(0,.0513,0),.102,.178,17,.06)
 for j in range(4):
  b.box(Vector3(-.0345+j*.023,.052,.075),Vector3(.021,.009,.021),Color("#a72d17") if not j else chrome,7)
 for j in range(10):
  b.box(Vector3(-.043+j*.0095,.052,-.071),Vector3(.004,.003,.026),INK,4)
 b.oval(Vector3(-.042,.053,-.048),Vector3(.0034,.002,.0034),Color("#ff2816"),7,16,8,1.6)
 for s in [-1,1]:
  b.rod(Vector3(.049,.031,.011*s),Vector3(.056,.031,.011*s),.009,rubber,-1,24,7,0,true)
  b.box(Vector3(-.053*s,.04,0),Vector3(.002,.003,.181),chrome,7)

func cot():
 var canvas=Color("#59675b")
 b.box(Vector3(0,-.042,0),Vector3(1.97,.057,.612),canvas,6)
 b.box(Vector3(0,-.003,0),Vector3(1.949,.024,.585),Color("#868878"),6)
 for z in [-.31,.31]:
  b.rod(Vector3(-1.102,-.019,z),Vector3(1.102,-.019,z),.019,chrome,-1,16,7,0,true)
  for s in [-1,1]:
   b.rod(Vector3(.981*s,-.019,z),Vector3(1.144*s,-.019,z),.024,rubber,-1,16,12,0,true)
   b.rod(Vector3(.65*s,-.052,z*.87),Vector3(-.61*s,-.64,z*.87),.017,iron,-1,12,7)
   b.rod(Vector3(.66*s,-.052,z*.87),Vector3(.61*s,-.65,z*.87),.018,chrome,-1,14,7)
   b.rod(Vector3(.61*s,-.65,z*.87),Vector3(.6*s,-.77,z*.87),.023,iron,-1,12,7)
   b.rod(Vector3(.6*s,-.754,z*.87-.021),Vector3(.6*s,-.754,z*.87+.021),.081,rubber,-1,24,7,0,true)
   b.rod(Vector3(.6*s,-.754,z*.87-.022),Vector3(.6*s,-.754,z*.87+.022),.048,chrome,-1,24,7,0,true)
   for i in range(9):
    b.rod(Vector3((.99+.016*i)*s,-.019,z),Vector3((.994+.016*i)*s,-.019,z),.0246,iron,-1,12,12)
  for j in range(17):
   var x=(j-8)*.111
   b.rod(Vector3(x-.028,-.019,z),Vector3(x+.028,-.019,z),.023,canvas,-1,12,6)
   b.box(Vector3(x,-.018,z*.96),Vector3(.055,.042,.034),canvas,6)
 for x in [-.67,.67]:
  b.rod(Vector3(x,-.085,-.301),Vector3(x,-.085,.301),.018,chrome,-1,14,7)
  b.rod(Vector3(x*.91,-.64,-.28),Vector3(x*.91,-.64,.28),.018,iron,-1,14,7)
  b.oval(Vector3(x,-.05,.319),Vector3(.033,.035,.01),chrome,7)
 shade.shadow(Vector3(-.224,.011,0),1.68,.846,.96)
 shade.shadow(Vector3(-.728,.012,0),.58,.65,.79)
 for z in [-.117,.117]:shade.shadow(Vector3(.493,.012,z),1.049,.32,.88)
 # A folded wool pad under the head.
 b.oval(Vector3(-.752,.041,.002),Vector3(.21,.045,.244),Color("#7e8178"),6,36,16)

func clothes():
 # Trousers bunch at the knees. Both shoes rest on their heels.
 for s in [-1,1]:
  b.push(Vector3(.0,.11,s*.103),Vector3(0,-s*.052,PI/2))
  b.loft(Vector3.ZERO,[[-.787,.05,.058],[-.739,.065,.067],[-.7,.079,.075],[-.681,.073,.071],[-.611,.082,.077],[-.5,.091,.081],[-.432,.087,.082],[-.412,.096,.092],[-.394,.09,.092],[-.38,.098,.091],[-.352,.091,.086],[-.277,.102,.093],[-.16,.116,.097],[-.064,.121,.103],[.097,.125,.11]],trousers,8,56,.006)
  b.pop()
  b.push(Vector3(.815,.129,s*.147),Vector3(s*.31,0,0))
  b.loft(Vector3.ZERO,[[-.136,.032,.033],[-.118,.074,.066],[-.097,.089,.073],[-.024,.097,.074],[.024,.095,.07],[.093,.061,.071,0,.03],[.143,.047,.061,0,.041],[.168,.034,.045,0,.05],[.177,.001,.005,0,.051]],leather,12,36)
  b.oval(Vector3(.093,.016,0),Vector3(.02,.159,.079),rubber,7,32)
  for j in range(4):
   b.rod(Vector3(-.049+j*.009,.036+j*.014,-.044),Vector3(-.049+j*.009,.036+j*.014,.044),.0035,leather)
  b.pop()
 b.push(Vector3(0,.129,0),Vector3(0,0,PI/2))
 b.loft(Vector3.ZERO,[[-.178,.068,.142],[-.134,.099,.172],[-.064,.117,.18],[.019,.13,.178],[.127,.106,.157]],trousers,8,48,.007)
 b.loft(Vector3.ZERO,[[.031,.126,.184],[.034,.13,.187],[.081,.13,.187],[.09,.126,.181]],leather,12,48)
 b.loft(Vector3.ZERO,[[.068,.10,.156],[.113,.13,.19],[.148,.12,.184],[.195,.132,.187],[.26,.138,.194],[.39,.151,.208],[.456,.139,.217],[.513,.13,.212],[.562,.115,.184],[.583,.088,.107]],hospital,6,72,.006)
 b.loft(Vector3.ZERO,[[.53,.1,.102],[.574,.109,.089],[.668,.091,.084]],Color("#474d49"),6,28,.006)
 b.pop()
 b.box(Vector3(-.052,.26,0),Vector3(.043,.008,.072),chrome,7)
 b.box(Vector3(-.052,.265,0),Vector3(.031,.004,.058),leather,12)
 for s in [-1,1]:
  # Sleeves, seams, elastic cuffs, wrists and bent finger joints.
  b.push(Vector3(-.481,.101,s*.218),Vector3(0,-s*.075,-PI/2))
  b.loft(Vector3.ZERO,[[-.079,.001,.001],[-.052,.058,.048],[.018,.083,.073],[.161,.076,.059],[.249,.063,.056],[.282,.074,.065],[.295,.073,.058],[.317,.081,.064],[.359,.074,.061],[.423,.069,.061],[.506,.06,.052],[.529,.064,.053],[.546,.045,.039]],hospital,6,40,.005)
  b.loft(Vector3.ZERO,[[.512,.062,.054],[.54,.063,.054],[.548,.054,.05]],seam,6,32,.002)
  b.pop()
  b.push(Vector3(.060,.074,s*.254),Vector3(s*.138,s*.072,-.219))
  palm(s)
  b.pop()
  # Thin side seam, belt keeper and its two lines of stitching.
  b.box(Vector3(-.052,.233,s*.105),Vector3(.059,.013,.022),trousers,8)
  for k in [-1,1]:
   b.rod(Vector3(-.082,.24,.105*s+k*.008),Vector3(-.021,.24,.105*s+k*.008),.0008,seam)
  for j in range(19):
   var u=j/19.
   var v=(j+1.)/19.
   b.rod(Vector3(.127+.594*u,.123,s*(.204+.013*u)),Vector3(.127+.594*v,.123,s*(.204+.013*v)),.0016,Color("#4b473a"),-1,6,8)
 b.rod(Vector3(-.016,.26,.018),Vector3(.097,.245,.023),.0025,Color("#514b3c"),-1,6,8)
 b.rod(Vector3(.097,.245,.023),Vector3(.141,.22,.006),.0025,Color("#514b3c"),-1,6,8)
 for i in range(5):
  var x=-.135-i*.074
  var h=.261+i*.005
  b.box(Vector3(x,h,.005),Vector3(.077,.004,.029),hospital,6)
  b.oval(Vector3(x,h+.005,0),Vector3(.008,.003,.008),Color("#e0d6b7"),7)
  b.rod(Vector3(x-.003,h+.008,0),Vector3(x+.003,h+.008,0),.0008,seam)
 # The two folds of the collar and the staff pass.
 for s in [-1,1]:
  b.push(Vector3(-.485,.257,s*.058),Vector3(s*.23,s*.46,0))
  b.box(Vector3.ZERO,Vector3(.16,.009,.081),seam,6)
  b.box(Vector3(0,.005,0),Vector3(.159,.006,.078),hospital,6)
  b.pop()
 b.push(Vector3(-.288,.259,-.102),Vector3(-.442,-.05,-.092))
 b.box(Vector3.ZERO,Vector3(.108,.007,.076),Color("#453d32"),12)
 top(Vector3(0,.004,0),.102,.067,14,.12)
 b.box(Vector3(-.043,.005,0),Vector3(.006,.006,.034),chrome,7)
 b.pop()

func cloth_point(u,v):
 # Loose linen rests over the forehead, nose, jaw and cheeks.
 var x=-.987+.426*u+.009*sin(v*9.)+.002*sin(v*39.)
 var z=.309*v
 var dx=x+.75
 var r=sqrt(pow(dx/.169,2.)+pow((z-.017)/.137,2.))
 var h=.091+.214*pow(1.-smoothstep(.05,1.36,r),.72)
 h+=.038*exp(-pow((dx-.014)/.026,2.)-pow((z-.039)/.023,2.))
 h+=.014*exp(-pow((dx+.041)/.031,2.)-pow((z-.023)/.061,2.))
 h+=.014*exp(-pow((dx-.085)/.023,2.)-pow((z-.021)/.042,2.))
 h+=.079*smoothstep(.052,.182,dx)*(1.-smoothstep(.06,.232,abs(z)))
 var fall=smoothstep(.189,.314,abs(z))
 var pleat=.012*sin(54.*x+z*24.)+.005*sin(110.*x-z*17.)+.005*cos(z*83.+x*14.)
 h+=pleat*(.24+.88*smoothstep(.39,1.19,r))
 h+=.012*sin(37.*z+u*1.6)*smoothstep(.72,1.,u)
 h-=.148*fall*fall+.051*(1.-smoothstep(-.237,-.177,dx))
 return Vector3(x,h,z+fall*pleat)

func shroud():
 var nx=69
 var nz=80
 for j in range(nz+1):
  for i in range(nx+1):
   var u=float(i)/nx
   var v=2.*float(j)/nz-1.
   var p=cloth_point(u,v)
   var dx=cloth_point(u+.001,v)-cloth_point(u-.001,v)
   var dz=cloth_point(u,v+.001)-cloth_point(u,v-.001)
   var n=dz.cross(dx).normalized()
   var ao=.68+.31*max(0.,n.y)
   var tint=wrap if i>1 and i<nx-1 else Color("#aea99c")
   b.vertex(p,n,tint,Vector2(u,v),Vector2(6,0),ao)
   var m=b.vertices.size()-1
   if i and j:b.face(m-nx-2,m-1,m,m-nx-1)
 # A dark scarf at the neck where the cover meets the coat.
 b.oval(Vector3(-.601,.131,0),Vector3(.079,.114,.118),Color("#50483e"),6,28)

func flag(p,num):
 b.push(p,Vector3(0,-.08,0))
 for s in [-1,1]:
  b.push(Vector3(0,.044,.022*s),Vector3(-s*.448,0,0))
  b.box(Vector3.ZERO,Vector3(.092,.097,.003),ochre,0)
  if s>0:b.quad(Vector3(0,0,.0017),Vector3(.046,0,0),Vector3(0,.0485,0),Color.WHITE,14+num,.13)
  b.pop()
 b.pop()

func pocket():
 # The leading edge of a stitched patch pocket curls around the shell.
 b.push(Vector3(-.29,.25,.106),Vector3(.435,0,-.069))
 b.box(Vector3(-.002,-.019,0),Vector3(.133,.02,.095),seam,6)
 b.box(Vector3(-.047,.0,0),Vector3(.028,.008,.066),Color("#3e4c47"),6)
 var nx=32
 var nz=40
 var stitch=[]
 for j in range(nz+1):
  var v=2.*j/nz-1.
  for i in range(nx+1):
   var u=float(i)/nx
   var y=.013+.026*exp(-v*v*6.2-u*u*6.)+.006*(1.-v*v)+.002*sin(6.*v+u)-.013*v*v-.004*u*u
   var p=Vector3(-.063+u*.129-.003*sin(v*3.),y,.064*v)
   var n=Vector3(.08*u+.25*(1.-u),1.,v*.71).normalized()
   b.vertex(p,n,hospital,Vector2(u,v),Vector2(6,0))
   var k=b.vertices.size()-1
   if i and j:b.face(k-nx-2,k-1,k,k-nx-1)
   if i==0:stitch.append(p)
 for i in range(1,stitch.size()):
  var a=stitch[i-1]
  var q=stitch[i]
  b.rod(a,q,.0022,seam,-1,6,6)
  b.rod(a+Vector3(.009,-.00068,0),q+Vector3(.009,-.00068,0),.00115,seam,-1,5,6)
  if i%2:b.rod(a+Vector3(0,.002,0),q+Vector3(0,.002,0),.00068,paper)
 for z in [-.063,.063]:
  b.rod(Vector3(-.063,-.002,z),Vector3(.065,-.007,z),.002,seam,-1,8,6)
  for j in range(18):
   var a=Vector3(-.063+.007*j,-.0003*j,z)
   b.rod(a,a+Vector3(.004,0,0),.00058,paper)
 b.pop()

func evidence():
 flag(Vector3(-.542,.033,.284),1)
 flag(Vector3(.292,.016,.235),2)
 # Enamel ruler along the front edge, in centimetres.
 b.push(Vector3(-.316,.178,.249),Vector3(-.16,.06,-.08))
 b.box(Vector3.ZERO,Vector3(.136,.004,.018),iron,7)
 top(Vector3(0,.0022,0),.132,.0165,19,.07)
 b.pop()

func shellpoint(a,t):
 var r=.023*sqrt(max(0.,1.-t*t))*(1.-.145*t)
 return Vector3(.033*t,r*cos(a),r*sin(a))

func crack_uv(angle,t):
 return Vector2(.5+angle/TAU,.5+.5*t)

func egg():
 # Sample the very same shell at every eighth vertex for the shelf trays.
 # Store the hairline cracks once instead of instancing thousands of rods.
 var shelf=MeshBatch.new(world.winter)
 var cracks=Image.create(256,128,false,Image.FORMAT_L8)
 var scale=Vector2(cracks.get_size())
 var cream=Color("#caba87")
 var dark=Color("#433e23")
 var split=Color("#676028")
 var nx=96
 var ny=64
 for j in range(ny+1):
  var t=sin((float(j)/ny-.5)*PI)
  for i in range(nx+1):
   var a=float(i)*TAU/nx
   var p=shellpoint(a,t)
   var n=Vector3(p.x*.61,p.y,p.z).normalized()
   var fn=sin(p.z*485.+p.x*218.)*.39+cos(p.x*307.-p.y*430.)*.46+sin(p.y*1037.-p.z*513.)*.24
   var age=smoothstep(.05,.88,fn*.59+.65*t+.3*sin(a*3.+t*3.))
   var hue=cream.lerp(Color("#7f773b"),age*.89)
   var occlusion=.98-.44*smoothstep(.4,.99,t)
   b.vertex(p,n,hue,Vector2(float(i)/nx,t),Vector2(0,0),occlusion)
   if i%8==0 and j%8==0:
    shelf.vertex(p,n,hue,crack_uv(a,t),Vector2(143,0),occlusion)
    var end=shelf.vertices.size()-1
    var prev=end-(nx/8+1)
    if i and j:shelf.face(prev-1,end-1,end,prev)
   var k=b.vertices.size()-1
   if i and j:b.face(k-nx-2,k-1,k,k-nx-1)
 # A network of hairline cracks radiates from a bruised spot.
 for i in range(7):
  var angle=i*TAU/7.
  var u=-.36
  var v=.27
  var old=shellpoint(v,u)*1.009
  var from=crack_uv(v,u)*scale
  for j in range(9):
   u=clampf(u+.077*cos(angle)+rng.randf_range(-.048,.048),-.989,.989)
   v+=.121*sin(angle)+rng.randf_range(-.057,.057)
   var p=shellpoint(v,u)*1.012
   b.rod(old,p,.00062-j*.000059,dark,-1,6)
   var to=crack_uv(v,u)*scale
   var width=2 if j<5 else 1
   for step in 12:
    var pixel=Vector2i(from.lerp(to,step/12.))
    cracks.fill_rect(Rect2i(pixel,Vector2i.ONE*width),Color.WHITE)
   from=to
   old=p
 for i in range(97):
  var u=rng.randf_range(-.95,.85)
  var a=rng.randf_range(-1.3,1.92)
  var size=rng.randf_range(.00011,.00075)
  b.oval(shellpoint(a,u),Vector3(size,size,size)*.87,split,0,5,3)
  cracks.set_pixelv(Vector2i(crack_uv(a,u)*scale),Color.WHITE)
 for i in range(18):
  var a=rng.randf_range(.12,.48)
  var t=rng.randf_range(-.48,-.26)
  b.oval(shellpoint(a,t),Vector3(.002,.0008,.0018),split if i%2 else dark,7,9,5)
  cracks.fill_rect(Rect2i(Vector2i(crack_uv(a,t)*scale),Vector2i(4,4)),Color.WHITE)
 cracks.generate_mipmaps()
 world.winter.set_shader_parameter("shell_cracks",ImageTexture.create_from_image(cracks))
 shelf_egg=shelf.build_mesh()
 # Seepage and a loose flake of eggshell.
 b.oval(shellpoint(.47,-.412),Vector3(.0028,.0022,.0023),Color("#696421"),7,18)
 b.oval(shellpoint(.63,-.43),Vector3(.0012,.0014,.0011),Color("#978532"),7,16)
 b.push(shellpoint(.25,-.471)+Vector3(0,.0014,0),Vector3(.16,.29,-.44))
 b.box(Vector3.ZERO,Vector3(.004,.00025,.0035),cream)
 b.pop()


func flashlight():
 # Longitudinal axis is local -Z.
 for ring in [[.109,.104,.022,.026],[.104,.094,.026,.026],[.094,-.074,.023,.023],[-.074,-.105,.025,.048],[-.105,-.134,.048,.048]]:
  b.rod(Vector3(0,0,ring[0]),Vector3(0,0,ring[1]),ring[2],iron,ring[3],32,7,0,true)
 for j in range(16):
  var z=j*.009-.067
  b.rod(Vector3(0,0,z),Vector3(0,0,z-.003),.0238,rubber,-1,20,7)
 for z in [-.112,-.128,.1]:
  var r=.027 if z>0 else .049
  b.rod(Vector3(0,0,z),Vector3(0,0,z-.004),r,chrome,-1,32,7)
 b.rod(Vector3(0,0,-.134),Vector3(0,0,-.136),.042,Color("#fbefcc"),-1,36,144,1.,true)
 b.oval(Vector3(0,0,-.137),Vector3(.027,.027,.004),Color.WHITE,144,24,8,2.)
 b.box(Vector3(0,.026,-.065),Vector3(.021,.007,.016),rubber,12)

func palm(s):
 # Dorsal and palmar curves taper into four articulated, relaxed fingers.
 b.push(Vector3.ZERO,Vector3(0,0,-PI/2))
 b.loft(Vector3.ZERO,[[-.05,.026,.034],[-.004,.024,.029],[.014,.023,.032],[.034,.024,.037],[.055,.019,.041],[.074,.016,.042],[.083,.014,.038],[.091,.011,.029],[.097,.004,.014]],hand,0,44)
 b.pop()
 var pale=Color("#b99282")
 var shade=Color("#926554")
 var thumb=Vector3(.041,-.005,-s*.034)
 b.oval(thumb,Vector3(.027,.014,.013),hand,0,20,10)
 var joint=Vector3(.07,-.007,-s*.052)
 b.rod(thumb,joint,.012,hand,.01,16)
 b.oval(joint,Vector3(.011,.010,.010),hand,0,16)
 var tip=Vector3(.093,-.012,-s*.055)
 b.rod(joint,tip,.01,hand,.008,14)
 b.oval(tip,Vector3(.009,.008,.008),hand)
 b.oval(tip+Vector3(-.003,.006,-s*.003),Vector3(.007,.0015,.005),pale)
 for i in range(4):
  var z=s*(i*.0194-.029)
  var r=[.0101,.0103,.0095,.0085][i]
  var l=[.071,.078,.073,.059][i]
  var x=[.082,.086,.081,.072][i]
  var a=Vector3(x,.002,z)
  var dir=Vector3(1.,-.067,(i-1.42)*.076*s)
  var q=a+dir*l*.445
  var mid=q+dir*l*.31-Vector3.UP*(.002+i*.00048)
  var end=mid+dir*l*.245-Vector3.UP*.004
  b.oval(a,Vector3(.014,.012,r*1.04),hand,0,20)
  b.rod(a,q,r,hand,r*.91,16)
  b.oval(q,Vector3(.009,.009,r*.94),hand)
  b.rod(q,mid,r*.91,hand,r*.79,16)
  b.oval(mid,Vector3(.008,.0078,r*.83),hand)
  b.rod(mid,end,r*.79,hand,r*.698,16)
  b.oval(end,Vector3(.007,.0065,r*.71),hand)
  b.push(end+Vector3(-.004,.0064,0),Vector3(0,0,-.249))
  b.oval(Vector3.ZERO,Vector3(.006,.0016,.005),pale,0,16)
  b.pop()
  b.rod(q+Vector3(-.001,.0081,-.005),q+Vector3(.001,.0081,.005),.00058,shade)
