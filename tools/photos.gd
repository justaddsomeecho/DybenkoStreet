extends SceneTree
# Screenshot harness, intentionally kept outside the exported project.
func _initialize():
 call_deferred("shoot")
func shoot():
 var w=load("res://street.tscn").instantiate()
 root.add_child(w)
 w.begin_play(true)
 w.yaw=0.
 w.pitch=-.119
 w.facing=0.
 w.previous_facing=0.
 w.officer.rotation.y=0.
 w.player.position=Vector3(3.43,.04,35.)
 w.set_physics_process(false)
 w.set_process(false)
 await physics_frame
 var n=0
 var shots=[
  [3.43,35,0.,-.119],
  [4.,20.,-.66,-.06],
  [-3.,2.,.41,-.09],
  [2.,-17.,.38,-.1],
  [4.,32.,PI,-.09],
  [-7.,-9.,.73,-.074],
  [-4.7,11.,2.55,-.12],
  [3.8,8.5,.4,-.115],
  [7.6,34.,-.77,-.03],
  [7.9,3.,-.87,-.085],
  [2.,-18.,PI,-.035],
  [8.9,14.,.3,-.48]
 ]
 for shot in shots:
  if OS.get_cmdline_user_args().size() and str(n) not in OS.get_cmdline_user_args():
   n+=1
   continue
  w.player.position=Vector3(shot[0],.01,shot[1])
  w.yaw=shot[2]
  w.pitch=shot[3]
  w.officer.pose(1,.34,1.)
  w.camera_distance=2.23
  w.update_camera(.1)
  w.film.carry(1.,.34)
  w.update_effects(40.)
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(OS.get_environment("DYB_SHOTS")+"/shot%d.png"%n)
  n+=1
 w.shutdown()
