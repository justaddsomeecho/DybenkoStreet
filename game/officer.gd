extends Node3D
const Gait=preload("res://locomotion.gd")
const MODEL=preload("res://art/Ment-MP2-v11.glb")
# glTF faces +Z. Use the same forward (-Z) and up (+Y) for every IK pivot.
const FACING=Basis(Vector3.LEFT,Vector3.UP,Vector3.FORWARD)
var model
var skeleton:Skeleton3D
var joints=[]
var axes=[]
var parents=[]
var clips={}
var trunk
var head
var hips
var legs=[]
var arms=[]
var hands=[]
var shoes
var materials={}
var light_grip
var file_grips=[]
var forearm
var leg_rest=[]
var rest_offsets=[]

func joint(label):
 return joints[skeleton.find_bone(label)]

func make(mat):
 model=MODEL.instantiate()
 model.basis=FACING
 add_child(model)
 skeleton=model.find_children("*","Skeleton3D")[0]
 var player=model.get_node("AnimationPlayer")
 player.active=false
 for i in skeleton.get_bone_count():
  var parent=skeleton.get_bone_parent(i)
  var pivot=Node3D.new()
  var node=joints[parent] if parent>=0 else self
  node.add_child(pivot)
  pivot.name=skeleton.get_bone_name(i)
  var frame=axes[parent] if parent>=0 else FACING
  var rest=skeleton.get_bone_rest(i)
  pivot.position=frame*rest.origin
  rest_offsets.append(pivot.position)
  joints.append(pivot)
  parents.append(frame)
  axes.append((frame*rest.basis).orthonormalized())
 hips=joint("root hips")
 trunk=joint("spine 1")
 head=joint("head neck upper")
 for side in ["left","right"]:
  var leg="leg "+side+" "
  var arm="arm "+side+" "
  legs.append([joint(leg+"thigh"),joint(leg+"knee"),joint(leg+"ankle")])
  leg_rest.append(joint(leg+"thigh").position)
  arms.append([joint(arm+"shoulder 2"),joint(arm+"elbow")])
  hands.append([joint(arm+"wrist")])
  for f in range(1,6):
   for part in ["a","b","c"]:hands.back().append(joint(arm+"finger "+str(f)+part))
 for title in player.get_animation_list():
  var clip=player.get_animation(title)
  var rotations={}
  var pos=-1
  for track in clip.get_track_count():
   var path=clip.track_get_path(track)
   if clip.track_get_type(track)==Animation.TYPE_ROTATION_3D:
    rotations[skeleton.find_bone(path.get_subname(0))]=track
   elif clip.track_get_type(track)==Animation.TYPE_POSITION_3D and path.get_subname(0)=="root hips":
    pos=track
  clips[title]=[clip,rotations,pos]
 for mesh in model.find_children("*","MeshInstance3D"):
  # The v11 fitting keys all have weight 1 in the glTF mesh defaults.
  for shape in mesh.mesh.get_blend_shape_count():mesh.set_blend_shape_value(shape,1.)
  mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if mesh.name.begins_with("24_shoes"):
   shoes=mesh
   rigid_boots()
  if mat:shade(mesh,mat)
 # Store prop offsets in the authored poses, before applying any direction or IK.
 sample_clip("Flashlight_Grip",0.,1.)
 var barrel=Basis(Vector3.RIGHT,deg_to_rad(-4.))
 var center=to_local(hands[0][0].global_position)+barrel*Vector3(.00943,-.07403,-.112)
 var inverse=Transform3D(barrel,center).affine_inverse()*global_transform.affine_inverse()
 light_grip=inverse*hands[0][0].global_transform
 forearm=inverse*arms[0][1].global_transform
 sample_clip("Hold_Document",0.,1.)
 var sheet=Basis(Vector3.RIGHT,deg_to_rad(39.))
 for i in 2:
  var wrist=global_transform.affine_inverse()*hands[i][0].global_transform
  file_grips.append(Transform3D(sheet.inverse()*wrist.basis,Vector3((2*i-1)*.159,-.02065,.132)))
 pose(0.,0.,0.)
 sync_skin()

func rigid_boots():
 # A hard sole cannot flex with the calf or toes during a planted step.
 shoes.skin=shoes.skin.duplicate()
 for side in ["left","right"]:
  var name_prefix="leg "+side+" "
  var ankle=skeleton.find_bone(name_prefix+"ankle")
  for i in shoes.skin.get_bind_count():
   if shoes.skin.get_bind_name(i) in [name_prefix+"knee",name_prefix+"toes"]:
    shoes.skin.set_bind_name(i,name_prefix+"ankle")
    shoes.skin.set_bind_pose(i,skeleton.get_bone_global_rest(ankle).affine_inverse())

func shade(mesh,mat):
 var original=mesh.get_active_material(0)
 if original.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:return
 var tex=original.albedo_texture
 if not materials.has(tex):
  var surface=mat.duplicate()
  surface.set_shader_parameter("officer",true)
  surface.set_shader_parameter("portrait",tex)
  var color=original.albedo_color
  # The source materials tint these albedos with Blender shader nodes.
  if original.resource_name.contains("Black leather"):color=Color(.19,.245,.29)
  if original.resource_name.contains("Black shearling"):color=Color(.14,.14,.15)
  surface.set_shader_parameter("dye",color)
  materials[tex]=surface
 mesh.material_override=materials[tex]

func lighting(mat):
 for key in ["key_position","key_tint","time","buzz","torch_origin","torch_beam","torch_depth","torch_right","torch_down","torch_projection"]:
  var value=mat.get_shader_parameter(key)
  for surface in materials.values():surface.set_shader_parameter(key,value)

# Both film seeks and interpolated game ticks sample the original tracks directly.
# Phase is measured in strides for locomotion and in seconds for the other clips.
func sample_clip(title,phase,weight,mask=""):
 if weight<=0.:return
 var data=clips[title]
 var clip:Animation=data[0]
 var time=fposmod(phase*clip.length if title=="Walk" or title=="Run" else phase,clip.length)
 if mask=="" and data[2]>=0:
  var pos=clip.position_track_interpolate(data[2],time)
  hips.position=hips.position.lerp(FACING*pos,weight)
 for i in data[1]:
  var pivot=joints[i]
  if mask!="" and not str(pivot.name).begins_with(mask):continue
  var rot=clip.rotation_track_interpolate(data[1][i],time)
  var local=parents[i]*Basis(rot)*axes[i].transposed()
  pivot.basis=local.orthonormalized() if weight>=1. else pivot.basis.slerp(local.orthonormalized(),weight)

func expression(gaze,blink,mood):
 # Preserve the director's gaze, blink and closed-mouth lip press on the MP2 face.
 for i in 2:
  var side="left" if i==0 else "right"
  var eye=joint("head eyeball "+side)
  eye.rotation+=Vector3(-gaze.y*1.6,gaze.x*2.,0.)
  for lid in ["upper","lower"]:
   var id=skeleton.find_bone("head eyelid "+side+" "+lid)
   var move=(-.007 if lid=="upper" else .002)*blink
   joints[id].position=rest_offsets[id]+Vector3.UP*(move-.007*gaze.y)
  for n in range(1,4):
   var id=skeleton.find_bone("head eyebrow "+side+" "+str(n))
   joints[id].position=rest_offsets[id]+Vector3.UP*(mood[i]*.004)
 var lip=skeleton.find_bone("head lip lower center")
 joints[lip].position=rest_offsets[lip]+Vector3.UP*(.0017*mood.z)

func sync_skin():
 for i in joints.size():
  var p=joints[i].transform
  var inv=parents[i].transposed()
  skeleton.set_bone_pose(i,Transform3D(inv*p.basis*axes[i],inv*p.origin))

# Drive two bones toward a world-space target, retaining the clip's axial twist.
func solve(first,second,end,goal,pole):
 var start=first.global_position
 var delta=goal-start
 var a=second.global_position.distance_to(start)
 var b=end.global_position.distance_to(second.global_position)
 var d=clampf(delta.length(),absf(a-b)+.001,a+b-.0001)
 var axis=delta.normalized()
 var along=(a*a-b*b+d*d)/(2.*d)
 var bend=axis*along+pole.slide(axis).normalized()*sqrt(maxf(0.,a*a-along*along))
 align_bone(first,second,bend)
 align_bone(second,end,axis*d-bend)

func align_bone(pivot,end,dir):
 var from=(end.global_position-pivot.global_position).normalized()
 pivot.global_basis=(Basis(Quaternion(from,dir.normalized()))*pivot.global_basis).orthonormalized()

func hold_file(t,frame,weight,bend):
 sample_clip("Hold_Document",t,weight,"spine")
 trunk.rotation.x-=bend
 sample_clip("Hold_Document",t,weight,"head")
 sample_clip("Hold_Document",t,weight,"arm")
 if weight<=0.:return
 for i in 2:
  var wrist=hands[i][0]
  var target=frame*file_grips[i]
  # Bring the gloves up outside the edges before sliding the fingers under.
  var reach=smoothstep(0.,.70,weight)
  var slide=1.-smoothstep(.72,1.,weight)
  target.origin+=frame.basis*Vector3((2*i-1)*.10*slide,0.,0.)
  var orient=wrist.global_basis.orthonormalized().slerp(target.basis,reach)
  var goal=wrist.global_position.lerp(target.origin,reach)+Vector3.UP*.13*sin(reach*PI)
  solve(arms[i][0],arms[i][1],wrist,goal,global_basis*Vector3((2*i-1)*.29,-1.,.51))
  wrist.global_basis=orient
  # Let the thumb clear the binding on the illustrated file.
  var finger=hands[i][1]
  var along=hands[i][3].global_position-finger.global_position
  finger.global_basis=Basis(along.cross(frame.basis.y).normalized(),.026*weight)*finger.global_basis.orthonormalized()

func hold_light(frame,wall,point,focus):
 sample_clip("Flashlight_Grip",0.,1.,"arm left")
 var upper=arms[0][0]
 var elbow=arms[0][1]
 var toward=frame*forearm.origin-upper.global_position
 toward+=global_basis*Vector3(0,-.139,.043)
 toward=toward.lerp(global_basis*Vector3(.048,-.31,.038),wall)
 align_bone(upper,elbow,toward)
 # Move the prop with the reachable elbow. Keep the glove, cuff and barrel
 # together even on a steep sweep or when the player tucks beside a wall.
 if focus>0.:
  # Converge the offset beam on the selected point by rotating the whole
  # forearm about the elbow, without bending the wrist off the barrel.
  var ray=point-elbow.global_position
  var offset=forearm.origin
  var distance=sqrt(maxf(.001,ray.length_squared()-offset.x*offset.x-offset.y*offset.y))
  var along=frame.basis*Vector3(-offset.x,-offset.y,-distance)
  var correction=Quaternion(along.normalized(),ray.normalized())
  frame.basis=Basis(Quaternion.IDENTITY.slerp(correction,focus))*frame.basis
 elbow.global_basis=frame.basis*forearm.basis
 hands[0][0].global_basis=frame.basis*light_grip.basis
 frame.origin=hands[0][0].global_position-frame.basis*light_grip.origin
 return frame

func sole_points()->PackedVector3Array:
 # Endpoints of the contact patch, inset from the edge of each boot.
 var points=PackedVector3Array()
 for leg in legs:
  var frame=leg[2].global_transform
  points.append(frame*Vector3(0,-Gait.DROP,Gait.HEEL-.035))
  points.append(frame*Vector3(0,-Gait.DROP,Gait.TOE+.044))
 return points

func shadow_points()->PackedVector3Array:
 # Low-frequency volume for the soft light from lamps and fluorescent
 # fittings. Read the final pose, including the hand and flashlight IK.
 var points=PackedVector3Array([
  hips.to_global(Vector3(0,-.335,0)),trunk.global_position,
  trunk.to_global(Vector3(0,.307,-.004)),head.to_global(Vector3(0,.078,-.027))])
 for i in 2:
  var leg=legs[i]
  var arm=arms[i]
  points.append(leg[1].global_position)
  points.append(leg[2].global_position)
  points.append(arm[0].global_position)
  points.append(arm[1].global_position)
  points.append(hands[i][0].global_position)
 return points

# Scripted walks are sampled out of order by the director. Use the same
# ankle pivots as free play but reconstruct them directly from distance.
func film_boot(i,phase,amount,direction):
 var s=i*2-1
 var u=fposmod(phase+i*PI,TAU)/PI
 var swing=u>=1.
 var t=u-1. if swing else u
 var travel=1.-2.*t
 if swing:travel=-1.-2.*t+4.*smoothstep(0.,1.,t)
 var foot=Vector3(s*.109,0,0)+direction*(.315*travel*amount)
 var roll=.208*(1.-smoothstep(.0,.27,t))-.39*smoothstep(.66,1.,t)
 var lift=0.
 if swing:
  foot.x+=s*.019*sin(t*PI)*amount
  roll=lerpf(-.39,-.205,smoothstep(.0,.39,t))+.413*smoothstep(.41,.938,t)
  lift=.095*pow(sin(PI*t),2.)*amount
 return Gait.ankle(i,foot,-s*.06,roll*amount, lift)

func pose(phase,amount,t,travel_dir=Vector3.FORWARD,feet=[],turn=0.,brisk=0.,drive=0.):
 sample_clip("Idle",t,1.)
 sample_clip("Walk",phase/TAU,amount)
 sample_clip("Run",phase/TAU,amount*brisk)
 trunk.position=rest_offsets[skeleton.find_bone("spine 1")]
 trunk.rotation.y+=.155*turn
 trunk.rotation.x-=.035*drive
 for i in 2:
  var leg=legs[i]
  leg[0].position=leg_rest[i]
  var foot=feet[i] if not feet.is_empty() else film_boot(i,phase,amount,travel_dir)
  var target=global_transform*foot
  var hip=leg[0].global_position
  var delta=target.origin-hip
  var max_length=leg[1].position.length()+leg[2].position.length()-.001
  if delta.length()>max_length:
   leg[0].global_position=target.origin-delta.normalized()*max_length
  var pole=(leg[1].global_position-leg[0].global_position).slide((leg[2].global_position-leg[0].global_position).normalized())
  solve(leg[0],leg[1],leg[2],target.origin,pole.normalized()+global_basis*Vector3.FORWARD)
  leg[2].global_basis=target.basis
