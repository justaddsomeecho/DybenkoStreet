extends MultiMeshInstance3D
const MAX_MARKS=128
var current=0
var step_index=0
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
 for i in range(17):
  var sign_foot=1 if i%2 else -1
  var foot=Vector3(-7.21-.142*i+.115*sign_foot,.016,-3.-.557*i)
  if get_parent().district.snow_edge(foot)>.22:print_at(foot,.28-sign_foot*.1)
func print_at(p,angle):
 multimesh.set_instance_transform(current,Transform3D(Basis(Vector3.UP,angle),p))
 current=(current+1)%MAX_MARKS
 multimesh.visible_instance_count=min(MAX_MARKS,multimesh.visible_instance_count+1)
func advance(phase,p,angle,direction=Vector3.FORWARD):
 var step=floori((phase+.39)/PI)
 if step==step_index:return
 step_index=step
 var s=1 if step%2 else -1
 var offset=Vector3(.113*s+clampf(.255*direction.x,-.075,.075),0,.255*direction.z)
 var foot=p+offset.rotated(Vector3.UP,angle)
 foot.y=.016
 if abs(foot.x)>5.67 and get_parent().district.snow_edge(foot)>.22:print_at(foot,angle-.09*s)
