extends SceneTree
# Skin the same indexed glove and cuff vertices as the game, in prop space.
var w
var actor
var source=PackedVector3Array()
var ids=PackedInt32Array()
var weights=PackedFloat32Array()
var bind_pose
var points=PackedVector3Array()
var used=PackedInt32Array()
var edges=PackedInt32Array()
var pad=PackedInt32Array()
var fingers=[[],[],[],[]]
var props={}
var failures={}
var folder
var torch
var recorder
var shots=OS.get_environment("DYB_SHOTS")
var samples={}
var worst_gap={}
var deck_clearance=INF

func _initialize():
 call_deferred("run")

func collect():
 var index=PackedInt32Array()
 for mesh in actor.model.find_children("*","MeshInstance3D"):
  if not (mesh.name.begins_with("24_hands") or mesh.name.contains("cuffs") or mesh.name.contains("Wrist binding")):continue
  var a=mesh.mesh.surface_get_arrays(0)
  bind_pose=mesh.skin
  for v in a[Mesh.ARRAY_INDEX]:index.append(v+source.size())
  source.append_array(a[Mesh.ARRAY_VERTEX])
  ids.append_array(a[Mesh.ARRAY_BONES])
  weights.append_array(a[Mesh.ARRAY_WEIGHTS])
 points.resize(source.size())
 var seen={}
 for i in range(0,index.size(),3):
  for j in 3:
   var v=index[i+j]
   var u=index[i+(j+1)%3]
   var key=Vector2i(mini(v,u),maxi(v,u))
   if seen.has(key):continue
   seen[key]=true
   edges.append(v)
   edges.append(u)
 var all_used={}
 for v in edges:all_used[v]=true
 used=PackedInt32Array(all_used.keys())
 for v in used:
  for k in 4:
   var j=4*v+k
   if weights[j]<=.5:continue
   var bone=str(bind_pose.get_bind_name(ids[j]))
   if bone.begins_with("arm left finger 1"):pad.append(v)
   for finger in 4:
    if bone.begins_with("arm left finger "+str(finger+2)):fingers[finger].append(v)
 for prop in [folder,torch,recorder,w.film.props.notebook]:
  var surface=TriangleMesh.new()
  surface.create_from_faces(prop.get_child(0).transform*prop.get_child(0).mesh.get_faces())
  props[prop]=surface
 print("Checking ",used.size()," glove and cuff vertices and ",edges.size()/2," edges")

func fail(label,t):
 failures[label]=failures.get(label,0)+1
 if failures[label]<=2:print(label," at ",t," s")

func check_light(t):
 var wrist=actor.hands[0][0].global_transform
 if wrist.origin.distance_to(torch.global_transform*actor.light_grip.origin)>.0001:fail("wrist drift",t)
 # The overhand grip rests along the top of the barrel behind the switch.
 var thumb_gap=INF
 for i in pad:
  var p=points[i]
  if p.y>0. and p.z>=-.074 and p.z<=.094:
   thumb_gap=minf(thumb_gap,Vector2(p.x,p.y).length()-.0238)
 if thumb_gap>.0015:fail("thumb off barrel",t)
 for f in fingers.size():
  var gap=INF
  for i in fingers[f]:
   var p=points[i]
   if p.y<0. and p.z>=-.074 and p.z<=.094:
    gap=minf(gap,Vector2(p.x,p.y).length()-.0238)
  if gap>.0035:fail("finger %d off handle"%f,t)

func check(prop:Node3D,t:float,label:String):
 var local=prop.global_transform.affine_inverse()*actor.skeleton.global_transform
 var pose:Array[Transform3D]=[]
 for j in actor.joints.size():
  pose.append(local*actor.skeleton.get_bone_global_pose(j)*bind_pose.get_bind_pose(j))
 samples[label]=samples.get(label,0)+1
 var gaps=[INF,INF]
 var box=prop.get_child(0).transform*prop.get_child(0).mesh.get_aabb()
 var low=INF
 var hit=false
 for i in used:
  var p=Vector3.ZERO
  for k in 4:
   var j=4*i+k
   if weights[j]>0.:
    p+=(pose[ids[j]]*source[i])*weights[j]
  points[i]=p
  var margin=INF
  if prop==torch:
   margin=maxf(Vector2(p.x,p.y).length()-.0238,maxf(-.074-p.z,p.z-.104))
  elif prop==folder:
   margin=maxf(absf(p.x)-.105,maxf(absf(p.y)-.0009,absf(p.z)-.1485))
   var world=prop.global_transform*p
   var car=(world-w.film.CAR).rotated(Vector3.UP,.116)
   if car.z<2.112:low=minf(low,car.y-.908+maxf(0.,car.z-2.)*.40)
  # Use the simple handle and cover volumes for containment and distance.
  # The triangle test below includes details like the switch and file tabs.
  if margin<0.:hit=true
  var side=0 if source[i].x>0. else 1
  gaps[side]=minf(gaps[side],margin)
 var tri:TriangleMesh=props[prop]
 for j in range(0,edges.size(),2):
  var p=points[edges[j]]
  var q=points[edges[j+1]]
  if not box.intersects_segment(p,q):continue
  if tri.intersect_segment(p,q):
   hit=true
   break
 if hit:fail(label+" intersection",t)
 if prop==torch:check_light(t)
 if prop==folder:
  deck_clearance=minf(deck_clearance,low)
  if low<0.:fail("car deck intersection",t)
 if prop==torch or (prop==folder and t>=6.35):
  var gap=maxf(gaps[0],gaps[1]) if prop==folder else gaps[0]
  worst_gap[label]=maxf(worst_gap.get(label,0.),gap*1000)
  var limit=.004 if prop==folder else .001
  if gap>limit:fail(label+" lost grip",t)

func place(t):
 if t<39.:
  w.film.direct(t)
  w.winter.set_shader_parameter("key_tint",w.film.tint)
  w.winter.set_shader_parameter("key_position",w.film.key)
 else:
  if w.opening!=null:w.begin_play(true)
  var motion=clampf((t-40.)*.5,0.,1.)
  var phase=(t-39.)*8.8464
  actor.pose(phase,motion,t)
  var look=Vector2(.76*sin(3.*t),-.18+.63*sin(5.*t))
  var point=actor.to_global(Vector3.FORWARD.rotated(Vector3.RIGHT,look.y).rotated(Vector3.UP,look.x)*5.+Vector3.UP*1.45)
  var raised=smoothstep(40.,40.34,t)-smoothstep(42.,42.44,t)
  w.film.carry(t-39.,motion,phase,.10*sin((t-39.)*4.),look,raised,point)
 w.update_effects(t)

func pictures(t):
 var prop=folder if t<12. else torch
 var views=[Vector3(.0,.47,-.22),Vector3(-.39,.085,-.055)] if t<12. else [Vector3(.36,-.085,-.12),Vector3(-.32,.19,-.10)]
 if w.opening!=null:
  w.opening.hide()
  w.opening.focus_pass.hide()
 for i in views.size():
  w.cam.global_position=prop.to_global(views[i])
  w.cam.look_at(prop.to_global(Vector3(0,0,.108)) if t<12. else prop.global_position, -prop.global_basis.z if t<12. else prop.global_basis.y)
  w.cam.fov=38. if t<12. else 29.
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(shots+"/grip-%d-%d.png"%[roundi(t*100),i])

func run():
 w=load("res://street.tscn").instantiate()
 root.add_child(w)
 w.set_process(false)
 w.set_physics_process(false)
 actor=w.officer
 folder=w.film.props.folder
 torch=w.film.props.torch
 recorder=w.film.props.dictaphone
 collect()
 if shots!="" and DisplayServer.get_name()!="headless":
  DirAccess.make_dir_recursive_absolute(shots)
  for t in [6.35,7.02,7.5,9.,17.,18.32,22.,33.,39.,42.]:
   place(t)
   await pictures(t)
 var rate=60
 for i in range(0,44*rate):
  var t=float(i)/rate
  if t>=11.75 and t<15.5:continue
  place(t)
  if t<11.75:
   check(folder,t,"folder")
   check(recorder,t,"recorder")
   check(w.film.props.notebook,t,"notebook")
  else:check(torch,t,"torch" if t<39 else "carry")
 print("Samples at ",rate," Hz: ",samples)
 print("Largest grip gaps (mm): ",worst_gap,"  Car deck clearance (mm): ",deck_clearance*1000)
 print("Failed frames: ",failures)
 w.audio.silence()
 w.queue_free()
 await create_timer(.14).timeout
 quit(0 if failures.is_empty() else 1)
