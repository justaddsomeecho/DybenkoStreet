extends SceneTree
# Drive a short test walk, including a sidestep past the parked car.
func _initialize():call_deferred("exercise")
func key(code,pressed):
 var e=InputEventKey.new()
 e.keycode=code
 e.physical_keycode=code
 e.pressed=pressed
 Input.parse_input_event(e)
 Input.flush_buffered_events()
func exercise():
 var w=load("res://street.tscn").instantiate()
 root.add_child(w)
 w.begin_play(true)
 w.yaw=0.
 w.pitch=-.119
 w.facing=0.
 w.previous_facing=0.
 w.officer.rotation.y=0.
 w.player.position=Vector3(3.43,.04,35.)
 await physics_frame
 var out=OS.get_environment("DYB_SHOTS")
 for frame in 216:
  if frame==9:key(KEY_W,true)
  if frame==52:key(KEY_A,true)
  if frame==80:key(KEY_A,false)
  if frame==144:key(KEY_W,false)
  if frame in range(80,148):
   var mouse=InputEventMouseMotion.new()
   mouse.screen_relative=Vector2(3.21*sin((frame-80)*PI/68.),-.21)
   w._input(mouse)
  # Cut to a front detail view at the same street light.
  if frame>=156:
   var progress=(frame-156)/60.
   w.player.position=Vector3(3.2,.01,29.)
   w.facing=0.
   w.previous_facing=0.
   w.previous_position=w.player.position
   w.yaw=3.73-.78*progress
   w.pitch=-.068
   w.cam.fov=43.-4.*progress
   w.camera_distance=1.56
  await RenderingServer.frame_post_draw
  if frame%24==0:print("frame ",frame," player ",w.player.position," camera ",w.camera_distance)
  if out!="":root.get_texture().get_image().save_jpg(out+"/walk%04d.jpg"%frame,.96)
 w.shutdown()
