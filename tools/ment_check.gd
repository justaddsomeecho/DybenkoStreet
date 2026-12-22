extends SceneTree
# Exercise the imported mesh at both the cinematic and player handoffs.
func _initialize():
 call_deferred("exercise")

func exercise():
 var w=load("res://street.tscn").instantiate()
 root.add_child(w)
 w.set_process(false)
 w.set_physics_process(false)
 var officer=w.officer
 var surface=officer.body.mesh.surface_get_arrays(0)
 var weights=surface[Mesh.ARRAY_WEIGHTS]
 var bones=surface[Mesh.ARRAY_BONES]
 var triangles=surface[Mesh.ARRAY_INDEX].size()/3
 assert(triangles>0 and triangles<50000)
 assert(officer.body.get_node(officer.body.skeleton)==officer.skeleton)
 assert(officer.skeleton.get_bone_count()==officer.joints.size())
 var used={}
 for v in surface[Mesh.ARRAY_VERTEX].size():
  var total=0.
  for j in 4:
   var idx=4*v+j
   if weights[idx]>0:
    assert(bones[idx]>=0 and bones[idx]<officer.joints.size())
    used[bones[idx]]=true
   total+=weights[idx]
  assert(absf(total-1.)<.001)
 assert(used.size()==officer.joints.size())
 var folder=OS.get_environment("DYB_SHOTS")
 if folder!="":
  DirAccess.make_dir_recursive_absolute(folder)
 if "--profiles" in OS.get_cmdline_user_args():
  assert(folder!="")
  await profiles(w,folder)
  w.shutdown()
  return
 for t in [6.8,9.3,13.4,19.2,26.6,33.2,38.0,39.,41.]:
  if t<39.:
   w.opening.display(t)
  elif t==39.:
   w.begin_play(true)
   var nodes=[w.film.props.torch]+officer.hands[0]+officer.hands[1]
   var previous=[]
   for node in nodes:previous.append(node.global_transform)
   officer.pose(0.,0.,t)
   w.film.carry(0.,0.)
   for j in nodes.size():
    var delta=previous[j].affine_inverse()*nodes[j].global_transform
    assert(delta.origin.length()<.0001)
    assert(delta.basis.x.distance_to(Vector3.RIGHT)<.0001)
    assert(delta.basis.y.distance_to(Vector3.UP)<.0001)
  else:
   officer.pose(.46,1.,t)
   w.film.carry(2.,1.)
   w.update_camera(.1)
  w.update_effects(t)
  for i in officer.joints.size():
   var actual=officer.skeleton.get_bone_global_pose(i)
   var expected=officer.global_transform.affine_inverse()*officer.joints[i].global_transform
   assert(actual.origin.distance_to(expected.origin)<.0001)
   assert(actual.basis.x.distance_to(expected.basis.x)<.0001)
   assert(actual.basis.y.distance_to(expected.basis.y)<.0001)
  if folder!="":
   await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   assert(root.get_texture().get_image().save_png(folder+"/ment-%03d.png"%roundi(t*10))==OK)
 print("PASS Ment mesh, ",triangles," triangles, all ",used.size()," joints, film, skip and walking poses")
 w.shutdown()

# Freeze the street and examine both sides under the same game lighting.
func profiles(w,folder):
 w.begin_play(true)
 w.player.position=Vector3(3.43,.01,35.)
 var actor=w.officer
 actor.rotation.y=0.
 w.film.props.torch.hide()
 w.film.beam_strength=0.
 w.cam.fov=23.
 for yaw in [0.,.61]:
  actor.pose(0.,0.,40.)
  actor.head.rotation=Vector3(-.25 if yaw else 0.,yaw,0.)
  actor.sync_skin()
  w.update_effects(40.)
  var center=actor.head.to_global(Vector3(0,.035,-.02))
  for angle in [-90,-55,0,55,90,135]:
   var ray=Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(angle)+yaw)
   w.cam.position=center+ray*1.04
   w.cam.look_at(center)
   await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   var path=folder+"/head-%s-%d.png"%["turn" if yaw else "rest",angle]
   assert(root.get_texture().get_image().save_png(path)==OK)
