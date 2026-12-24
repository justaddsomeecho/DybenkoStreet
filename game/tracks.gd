extends MultiMeshInstance3D
const MAX_MARKS=128
var current=0
const MAX_GRAINS=72
var spray=MultiMeshInstance3D.new()
var debris=ShaderMaterial.new()
var particle=0
var expiry=0.
var steps=0
func _ready():
 var m=QuadMesh.new()
 m.size=Vector2(.162,.35)
 m.orientation=PlaneMesh.FACE_Y
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://footprint.gdshader")
 mat.set_shader_parameter("field",preload("res://art/noise.png"))
 m.material=mat
 multimesh=MultiMesh.new()
 multimesh.transform_format=MultiMesh.TRANSFORM_3D
 multimesh.mesh=m
 multimesh.instance_count=MAX_MARKS
 multimesh.visible_instance_count=0
 var quad=QuadMesh.new()
 debris.shader=preload("res://kickup.gdshader")
 quad.material=debris
 spray.multimesh=MultiMesh.new()
 spray.multimesh.transform_format=MultiMesh.TRANSFORM_3D
 spray.multimesh.use_custom_data=true
 spray.multimesh.mesh=quad
 spray.multimesh.instance_count=MAX_GRAINS
 spray.multimesh.visible_instance_count=0
 spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 spray.extra_cull_margin=.48
 spray.hide()
 add_child(spray)
 for i in range(17):
  var sign_foot=1 if i%2 else -1
  var foot=Vector3(-7.21-.142*i+.115*sign_foot,.016,-3.-.557*i)
  if get_parent().district.snow_edge(foot)>.22:print_at(foot,.28-sign_foot*.1)
func print_at(p,angle):
 # Fit a tangent plane through the print instead of hiding it below a ridge.
 var terrain=get_parent().district
 var axes=Basis(Vector3.UP,angle)
 p.y=terrain.floor_height(p,false)+.005
 var side=axes.x*.064
 var along=axes.z*.128
 axes.x.y=(terrain.floor_height(p+side,false)-terrain.floor_height(p-side,false))/.128
 axes.z.y=(terrain.floor_height(p+along,false)-terrain.floor_height(p-along,false))/.256
 axes.y=axes.z.cross(axes.x).normalized()
 multimesh.set_instance_transform(current,Transform3D(axes.orthonormalized(),p))
 current=(current+1)%MAX_MARKS
 multimesh.visible_instance_count=min(MAX_MARKS,multimesh.visible_instance_count+1)
func advance(t):
 if not spray.visible:return
 if t>expiry:spray.hide()
 else:debris.set_shader_parameter("time",t)

func land(contact,angle):
 var w=get_parent()
 var foot=contact+Vector3(0,0,-.055).rotated(Vector3.UP,angle)
 var snow=absf(foot.x)>5.67 and w.district.snow_edge(foot)>.22
 if snow:print_at(foot,angle)
 # Use the same contact patch for the sound, snow print and spray.
 # Keep the cleared sidewalk, metalwork and the shop floor dry.
 var pace=smoothstep(.57,2.7,w.speed)
 var road=absf(foot.x)<5.35 and w.district.floor_height(foot)==0.
 if pace>.06 and (snow or road):
  var amount=roundi(lerpf(9.,23.,pace) if snow else lerpf(3.,11.,pace))
  var origin=contact
  origin.y=w.district.floor_height(foot,false)
  var frame=Transform3D(Basis(Vector3.UP,angle),origin)
  var batch=spray.multimesh
  for i in amount:
   batch.set_instance_transform(particle,frame)
   batch.set_instance_custom_data(particle,Color(w.timer,pace,float(snow),float(1+(steps*37+i)%997)))
   particle=(particle+1)%MAX_GRAINS
  batch.visible_instance_count=mini(MAX_GRAINS,batch.visible_instance_count+amount)
  steps+=1
  expiry=w.timer+.43
  spray.show()
 return snow
