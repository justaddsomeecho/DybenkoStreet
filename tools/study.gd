extends SceneTree
# Fixed-seed gameplay views for repeatable comparisons.
func _initialize():
 call_deferred("run")

func run():
 var out=OS.get_environment("DYB_SHOTS")
 DirAccess.make_dir_recursive_absolute(out)
 var w=load("res://street.tscn").instantiate()
 root.add_child(w)
 w.begin_play(true)
 w.set_process(false)
 w.set_physics_process(false)
 w.timer=5.
 var shots=[
  ["tram",3.25,w.district.TRAM.z+11.,.4,-.115,0.],
  ["kiosk",4.,20.,-.66,-.06,0.],
  ["phone",-7.,-9.,.73,-.074,.96],
  ["street",3.43,35.,0.,-.12,0.],
  ["shop",7.6,34.,-.77,-.03,0.],
  ["entrance",-8.05,16.3,1.52,-.122,.95],
  ["checkout",16.,41.9,-1.7,-.14,0.],
  ["aisle",19.1,39.7,3.01,-.14,0.],
  ["deli",19.8,36.16,-1.67,-.18,0.],
  ["steps",-7.7,36.8,1.92,-.17,0.],
  ["crossing",1.82,-16.,.13,-.15,0.],
  ["bread",9.15,3.,-.98,-.09,.61],
  ["lead",2.,-17.,PI,-.04,0.],
  ["torch",2.,25.,-.29,-.19,1.],
  ["snow",-4.1,11.93,2.52,-.39,0.],
  ["back",8.6,40.5,-1.57,-.14,.33],
  ["stand",-4.2,22.4,1.39,-.07,0.],
  ["window",11.,36.,-1.57,-.11,1.],
 ]
 for shot in shots:
  if OS.get_cmdline_user_args().size() and shot[0] not in OS.get_cmdline_user_args():continue
  w.player.position=Vector3(shot[1],0.,shot[2])
  w.previous_position=w.player.position
  w.yaw=shot[3]
  w.pitch=shot[4]
  w.inspection=shot[5]
  w.facing=0. if shot[0]=="lead" else w.yaw
  w.officer.rotation.y=w.facing
  w.officer.pose(1.05,.63,44.)
  w.camera_distance=2.23
  w.update_camera(.1)
  w.film.carry(5.,.63,1.05,0.,Vector2(0.,w.pitch),w.inspection,w.cam.position-w.cam.basis.z*6.4)
  w.update_effects(44.,w.inspection)
  for frame in 3:await RenderingServer.frame_post_draw
  assert(root.get_texture().get_image().save_png(out+"/"+shot[0]+".png")==OK)
 print("Gameplay shots complete")
 w.shutdown()
