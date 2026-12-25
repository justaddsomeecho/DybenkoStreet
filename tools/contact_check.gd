extends SceneTree
# Confirm that the material selection, print and kicked particles agree at
# the ankle. With a display, also verify the actual GPU motion and fade.
func _initialize():call_deferred("exercise")

func exercise():
 var w=load("res://street.tscn").instantiate()
 root.add_child(w)
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 w.begin_play(true)
 w.set_process(false)
 w.set_physics_process(false)
 var trail=w.tracks
 var actor=w.officer
 var out=OS.get_environment("DYB_SHOTS")
 var failed=false
 await physics_frame
 await physics_frame
 w.speed=2.7
 w.timer=4.
 for shot in [["snow",-8.16,-11.15,true,true],["pavement",-9.9,39.2,false,false],
   ["tarmac",2.01,32.4,false,true],["rail",.838,17.,false,false],
   ["store",17.1,41.54,false,false],["cover",-3.16,20.56,false,false]]:
  var origin=Vector3(shot[1],0.,shot[2])
  var yaw=.0
  var v=Vector3.FORWARD*w.speed
  w.gait.reset(origin-v*.9,yaw)
  for i in 54:w.gait.tick(1./60.,origin-v*(53-i)/60.,yaw,v)
  var foot=w.gait.support
  var offset=origin-w.gait.anchor[foot]
  for i in 2:
   w.gait.ankles[i].origin+=offset
   w.gait.ankles[i].origin.y+=w.district.floor_height(origin)
  origin.y=w.district.floor_height(origin)
  w.player.position=origin+offset
  actor.rotation.y=yaw
  actor.pose(w.gait.phase,1.,43.,Vector3.FORWARD,w.gait.sample(actor,1.))
  w.film.carry(4.,1.,w.gait.phase)
  var center=origin+Vector3(0,.085,0)
  w.cam.position=center+Vector3(.845,.281,-.314)
  w.cam.fov=27.
  w.cam.look_at(center)
  w.update_effects(43.)
  var previous=trail.current
  var powder=trail.land(origin,0.)
  var ok=powder==shot[3] and (previous!=trail.current)==shot[3] and trail.spray.visible==shot[4]
  if DisplayServer.get_name()!="headless":
   var frames=[]
   for dt in [.09,.23,.55]:
    trail.advance(w.timer+dt)
    await process_frame
    RenderingServer.force_draw(false,1./60.)
    var img=root.get_texture().get_image()
    if out!="":img.save_png(out+"/%s-%02d.png"%[shot[0],roundi(dt*100)])
    frames.append(img.get_data())
   if (frames[0]!=frames[2])!=shot[4]:ok=false
  w.timer+=1.
  trail.advance(w.timer)
  if trail.spray.visible:ok=false
  if not ok:failed=true
  print("PASS " if ok else "FAIL ",shot[0]," print ",previous!=trail.current," snow ",powder," spray expected ",shot[4])
 w.speed=.14
 trail.land(Vector3(-8.16,0,-11.15),0.)
 if trail.spray.visible:failed=true
 w.audio.silence()
 quit(1 if failed else 0)
