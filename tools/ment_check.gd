extends SceneTree
# Exercise the imported mesh at both the cinematic and player handoffs.
func _initialize():
 call_deferred("exercise")

# Compare an unconstrained joint on the live skeleton with the imported
# rotation, independently of the rig's track lookup and basis conversion.
func check_track(officer,title,bone,time):
 var clip=officer.model.get_node("AnimationPlayer").get_animation(title)
 var path=NodePath("MP2 Rig/Skeleton3D:"+bone)
 var track=clip.find_track(path,Animation.TYPE_ROTATION_3D)
 assert(track>=0)
 var expected=clip.rotation_track_interpolate(track,fposmod(time,clip.length))
 var actual=officer.skeleton.get_bone_pose_rotation(officer.skeleton.find_bone(bone))
 assert(actual.angle_to(expected)<.002,"%s track mismatch on %s"%[title,bone])

func exercise():
 var w=load("res://street.tscn").instantiate()
 root.add_child(w)
 w.set_process(false)
 w.set_process_input(false)
 w.set_physics_process(false)
 var officer=w.officer
 # Blender's original diffuse maps omit the portrait and iris color layers.
 # Check both bakes survive import and reach the street shader.
 for prefix in ["24_head","24_in"]:
  var part=officer.model.find_child(prefix+"*",true,false)
  var baked=part.mesh.surface_get_material(0).albedo_texture
  var minimum=2048 if prefix=="24_head" else 512
  assert(baked.get_width()>=minimum and baked.get_height()>=minimum,"Missing baked "+prefix+" texture")
  assert(part.material_override.get_shader_parameter("portrait")==baked)
 var triangles=0
 var used={}
 assert(officer.skeleton.get_bone_count()==99)
 var one_shots=["Flashlight_Grip","Knock_Door","Grab_Shelf_Item","Grab_Floor_Item"]
 for title in ["Idle","Walk","Run","Hold_Document"]+one_shots:
  var clip=officer.clips[title][0]
  assert(clip.length>0. and clip.get_track_count()>0)
  var one_shot=title in one_shots
  assert(clip.loop_mode==(Animation.LOOP_NONE if one_shot else Animation.LOOP_LINEAR))
 var shelf=officer.clips["Grab_Shelf_Item"][0]
 assert(is_equal_approx(shelf.length,41./30.) and shelf.get_track_count()==23)
 for i in shelf.get_track_count():
  var bone=str(shelf.track_get_path(i).get_subname(0))
  assert(bone.begins_with("arm right ") or bone.begins_with("head neck ") or bone in ["spine 3","spine 4"])
 var pickup=officer.clips["Grab_Floor_Item"]
 assert(is_equal_approx(pickup[0].length,47./30.) and pickup[2]>=0)
 for side in ["left","right"]:
  assert(officer.skeleton.find_bone("leg "+side+" knee") in pickup[1])
 for part in officer.model.find_children("*","MeshInstance3D"):
  var surface=part.mesh.surface_get_arrays(0)
  triangles+=surface[Mesh.ARRAY_INDEX].size()/3
  if not part.skin:continue
  assert(part.get_node(part.skeleton)==officer.skeleton)
  var weights=surface[Mesh.ARRAY_WEIGHTS]
  var bones=surface[Mesh.ARRAY_BONES]
  for v in surface[Mesh.ARRAY_VERTEX].size():
   var total=0.
   for j in 4:
    var idx=4*v+j
    if weights[idx]>0:
     var bone=part.skin.get_bind_name(bones[idx])
     assert(officer.skeleton.find_bone(bone)>=0)
     used[bone]=true
    total+=weights[idx]
   assert(absf(total-1.)<.001)
 assert(triangles>0 and triangles<50000)
 assert(used.size()>=60)
 var folder=OS.get_environment("DYB_SHOTS")
 if folder!="" and DisplayServer.get_name()!="headless":
  DirAccess.make_dir_recursive_absolute(folder)
 if "--profiles" in OS.get_cmdline_user_args():
  assert(folder!="")
  await profiles(w,folder)
  w.shutdown()
  return
 var lens=w.opening.focus_pass.material_override
 for t in [6.8,9.3,13.4,19.2,26.6,33.2,38.0,39.,41.]:
  if t<39.:
   w.opening.display(t)
   if t<11.75:
    check_track(officer,"Hold_Document","arm right finger 2b",t)
    check_track(officer,"Idle","pelvis",t)
   elif t>=15.5:
    check_track(officer,"Flashlight_Grip","arm left finger 2b",0.)
   var expected_blur=Vector2(w.film.iris,w.film.iris/w.film.focus)
   assert(w.halo.get_shader_parameter("lens_blur").is_equal_approx(expected_blur))
   assert(w.glazing.get_shader_parameter("lens_blur").is_equal_approx(expected_blur))
  elif t==39.:
   w.begin_play(true)
   assert(is_zero_approx(lens.get_shader_parameter("iris")))
   assert(w.halo.get_shader_parameter("lens_blur")==Vector2.ZERO)
   assert(w.glazing.get_shader_parameter("lens_blur")==Vector2.ZERO)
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
   var actual=officer.model.transform*officer.skeleton.get_bone_global_pose(i)
   actual.basis*=officer.axes[i].transposed()
   var expected=officer.global_transform.affine_inverse()*officer.joints[i].global_transform
   assert(actual.origin.distance_to(expected.origin)<.0001)
   assert(actual.basis.x.distance_to(expected.basis.x)<.0001)
   assert(actual.basis.y.distance_to(expected.basis.y)<.0001)
  if folder!="" and DisplayServer.get_name()!="headless":
   await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   assert(root.get_texture().get_image().save_png(folder+"/ment-%03d.png"%roundi(t*10))==OK)
 for title in ["Idle","Walk","Run"]:
  var motion=0. if title=="Idle" else 1.
  var clip=officer.clips[title][0]
  for fraction in [.0,.25,.5,.75,1.]:
   var time=clip.length*fraction
   officer.pose(TAU*fraction,motion,time,Vector3.FORWARD,[],0.,1. if title=="Run" else 0.)
   w.film.carry(3.,motion,TAU*fraction)
   check_track(officer,title,"arm right shoulder 2",time)
   check_track(officer,"Flashlight_Grip","arm left finger 2b",0.)
 # Layer each strike on a moving gait. Single-key rest tracks would reset the legs.
 var knock=officer.clips["Knock_Door"][0]
 assert(is_equal_approx(knock.length,35./30.))
 for frame in [11,13,16,18,21]:
  var t=(frame-1)/30.
  officer.sample_clip("Walk",t,1.)
  var legs_before={}
  for joint in officer.joints:
   if joint.name in ["root hips","pelvis","spine 1","spine 2"] or str(joint.name).begins_with("leg "):
    legs_before[joint]=joint.transform
  officer.sample_clip("Knock_Door",t,1.)
  officer.sync_skin()
  for joint in legs_before:assert(joint.transform==legs_before[joint])
  check_track(officer,"Knock_Door","arm right wrist",t)
  check_track(officer,"Knock_Door","arm right finger 2b",t)
 print("PASS Ment mesh, ",triangles," triangles, all ",used.size()," weighted joints, film, skip and knock over walk")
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
