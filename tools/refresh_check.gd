extends SceneTree
# Run with multiple --fixed-fps values. The same 60 Hz input history
# should cover the same distance at each display rate. Inspect the final
# pose for the frame, after applying both the hand and boot constraints.
var w
var playing=false
var previous=[]
var maxima=[0.,0.]
var stalls=0
var valid=true
var frames=0

func _initialize():call_deferred("exercise")

func key(code,on):
 var event=InputEventKey.new()
 event.keycode=code
 event.physical_keycode=code
 event.pressed=on
 Input.parse_input_event(event)
 Input.flush_buffered_events()

func _process(dt):
 if not w or w.opening!=null:return false
 w._process(dt)
 if not playing:return false
 var points=[w.cam.global_position,w.officer.hands[0][0].global_position]
 for i in 2:
  if not points[i].is_finite():valid=false
  if previous.is_empty():continue
  var jump=points[i].distance_to(previous[i])
  maxima[i]=maxf(maxima[i],jump/dt)
  if i==0 and w.speed>1.91 and jump<.00001:stalls+=1
 frames+=1
 previous=points
 return false

func exercise():
 w=load("res://street.tscn").instantiate()
 root.add_child(w)
 w.begin_play(true)
 w.set_process(false)
 w.timer=3.
 w.player.position=Vector3(-1.,0.,42.)
 w.officer.rotation.y=0.
 w.previous_position=w.player.position
 w.facing=0.
 w.previous_facing=0.
 w.gait.reset(w.player.position,0.)
 w.yaw=0.
 w.pitch=-.14
 var steps=0
 for i in 71:await physics_frame
 playing=true
 for tick in 573:
  match tick:
   0,465:key(KEY_W,true)
   114:w.fast_walk=true
   302:w.inspect_mouse=true
   344,500:key(KEY_W,false)
   364:key(KEY_D,true)
   443:key(KEY_D,false)
   448:w.inspect_mouse=false
  var t=tick/60.
  w.yaw=.23*smoothstep(1.,2.,t)-.45*smoothstep(3.,4.5,t)
  await physics_frame
  if w.gait.planted>=0:steps+=1
  if not w.officer.visible:valid=false
 playing=false
 var finish=Vector2(w.player.position.x,w.player.position.z)
 var distance=finish.distance_to(Vector2(.409,27.93))
 var ok=valid and w.speed<.001 and stalls==0 and steps==29 and distance<.025 and maxima[0]<6.2 and maxima[1]<4.5
 print("PASS " if ok else "FAIL ",frames," frames, ",steps," steps, endpoint ",finish,
   ", camera %.2f m/s, wrist %.2f m/s, %d stalls"%[maxima[0],maxima[1],stalls])
 w.audio.silence()
 quit(0 if ok else 1)
