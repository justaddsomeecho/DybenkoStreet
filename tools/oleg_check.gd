extends SceneTree
# Run with fixed 60 Hz. A graphics run also records frames from Oleg's memory.
var w
var failed=false
var shots=OS.get_environment("DYB_SHOTS")

func _initialize():call_deferred("run")

func check(ok,title):
 print("PASS " if ok else "FAIL ",title)
 if not ok:failed=true

func press(code):
 var event
 if code==JOY_BUTTON_A:
  event=InputEventJoypadButton.new()
  event.button_index=JOY_BUTTON_A
 else:
  event=InputEventKey.new()
  event.keycode=code
  event.physical_keycode=code
 event.pressed=true
 w._input(event)

func capture(label):
 if shots=="" or DisplayServer.get_name()=="headless":return
 RenderingServer.force_draw(false,1./60.)
 assert(root.get_texture().get_image().save_jpg(shots+"/"+label+".jpg",.96)==OK)

func run():
 for skip in [true,false]:
  await conversation(skip)
  w.set_process(false)
  w.set_physics_process(false)
  w.audio.silence()
  # Fixed FPS can reach shutdown before the mixer releases the loop.
  var deadline=Time.get_ticks_msec()+150
  while Time.get_ticks_msec()<deadline:await process_frame
  w.queue_free()
  await process_frame
 quit(1 if failed else 0)

func unlock_pharmacy():
 w.pickup.egg=w.district.store.pickup_eggs[0]
 w.egg_event_start=w.timer-w.VISION_DURATION
 w.update_egg_event()
 await process_frame
 check(not w.vrach and not w.district.dispensary.opened,"The vision alone leaves the pharmacy closed")
 var body=w.film.props.street_body
 w.player.position=body.position+Vector3(0,-1.5,2.5)
 w.film.light_origin=w.player.position+Vector3.UP*1.35
 w.film.beam=w.film.light_origin.direction_to(body.position+Vector3.UP*1.14)
 w.film.beam_strength=8.4
 w.update_egg_event()
 check(w.district.store.closed and w.vrach and w.district.dispensary.opened,"Flashlight hit unlocks Oleg’s visit")

func conversation(skip):
 w=load("res://street.tscn").instantiate()
 root.add_child(w)
 w.begin_play(true)
 w.timer=6.
 await unlock_pharmacy()
 if not w.vrach:return
 var v=w.vrach
 v.rng.seed=2
 w.yaw=-PI/2.
 w.pitch=-.06
 w.player.position=Vector3(14.35,.025,-.46)
 w.player.velocity=Vector3.RIGHT*w.WALK_SPEED
 for i in 6:await process_frame
 var window=Vector3(20.24,.025,1.48)
 w.player.position=window
 w.player.velocity=Vector3.ZERO
 w.facing=w.yaw
 w.gait.reset(window,w.yaw)
 for i in 5:await process_frame
 press(KEY_F)
 check(v.visiting and w.opening==null and not w.interaction.visible,"Wait for the doctor to finish his shelf rounds")
 for i in 1800:
  if v.state==v.WAIT:break
  await process_frame
 check(v.state==v.WAIT,"Oleg reaches the window")
 var position=w.player.position
 for offset in [Vector3.BACK,Vector3.LEFT,Vector3.RIGHT*2.7]:
  w.player.position=position+offset
  press(JOY_BUTTON_A)
  check(not v.can_talk() and w.opening==null,"No conversation from "+str(offset))
 w.player.position=position
 press(KEY_W)
 for i in 4:await process_frame
 check(w.interaction.visible and w.interaction.text=="[ F ] - Поговорить","Keyboard prompt")
 capture("00-window")
 if not skip:
  var axis=InputEventJoypadMotion.new()
  axis.axis=JOY_AXIS_RIGHT_X
  axis.axis_value=.4
  w._input(axis)
  for i in 4:await process_frame
  check(w.interaction.visible and w.interaction.text=="[ A ] - Поговорить","Controller prompt")
  capture("00-window-pad")
 var doctor=v.actor
 var player=w.player.position
 var camera=w.cam.transform
 var pass_node=w.cam.get_node("Surface reflections")
 press(KEY_F if skip else JOY_BUTTON_A)
 if not w.opening:
  check(false,"Conversation starts")
  return
 check(w.opening.focus_pass==pass_node,"Reuses the focus pass")
 var film=w.opening.film
 check(film.actor==v.actor and not v.greeting.playing and not w.interaction.visible,"Starts Oleg's story without overlapping the greeting")
 check(w.opening.cues.size()==17 and absf(w.opening.sound.stream.get_length()-film.DURATION)<.02,"Speech, captions and duration")
 check(w.winter.get_shader_parameter("level_light")==w.VISION_LIGHT and not film.pockets.is_empty(),"Green lighting and coat rig")
 press(KEY_F1)
 check(w.opening.english,"F1 switches subtitles")
 press(KEY_F1)
 press(JOY_BUTTON_A)
 check(w.opening.film==film,"No overlapping playback")
 check(not w.audio.heartbeat.playing,"No looping heartbeat during the story")
 if skip:
  w.opening.display(35.39)
  check(film.room.mist.visible and not film.room.source.visible and film.room.eggs.get_child_count()==102,"Rupture removes a single shell")
  press(KEY_SPACE)
 elif shots!="" and DisplayServer.get_name()!="headless":
  w.set_process(false)
  var times=[1.8,4.,7.6,9.3,11.7,14.4,17.1,19.1,20.8,23.7,24.5,26.8,28.8,31.25,34.8,35.18,35.54,36.7,37.5,39.6,41.6,43.2,44.5,47.6]
  for i in times.size():
   w.opening.display(times[i])
   await process_frame
   await process_frame
   capture("%02d-%05.2f"%[i+1,times[i]])
  w.opening.display(0.)
  w.set_process(true)
 for i in 3000:
  if not w.opening:break
  await process_frame
 check(w.opening==null and w.cam.transform.is_equal_approx(camera),"Return to window camera after "+("Space" if skip else "full playback"))
 check(w.player.position.is_equal_approx(player) and w.officer.visible,"Player returns to the same spot")
 var heart=w.audio.heartbeat
 check(heart.playing and heart.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD and is_equal_approx(heart.stream.get_length(),3.2),"Four double beats loop")
 await process_frame
 check(w.vrach==null and not is_instance_valid(v) and not is_instance_valid(doctor) and not w.has_node("Oleg's memory"),"Doctor, collision and temporary set released")
 press(KEY_F)
 press(JOY_BUTTON_A)
 check(not w.opening and not w.interaction.visible,"No prompt or replay at the empty window")
 var levels=[]
 check(is_equal_approx(heart.pitch_scale*75.,50.),"Heartbeat starts at 50 BPM")
 for frame in 361:
  var tint=w.winter.get_shader_parameter("level_light")
  levels.append(tint.y)
  if frame in [76,92,126]:
   if not skip:capture("heartbeat-%03d"%frame)
   check(tint.y>tint.x and tint.y>tint.z and w.winter.get_shader_parameter("buzz")==1.,"Green light overrides flicker")
   for mat in [w.halo,w.sky,w.glazing,w.flakes_material,w.mist,w.tracks.debris]+w.officer.materials.values():
    if mat.get_shader_parameter("level_light")!=tint:check(false,"Pulse on "+mat.shader.resource_path)
  await process_frame
 # At 50 BPM each double beat spans 72 frames. Check past the loop seam.
 for start in range(0,360,72):
  var first=levels[start+4]
  var second=levels[start+20]
  check(first>second and second>levels[start+13] and levels[start+13]>levels[start+54],"Slow double beat at frame "+str(start))
 var entrance=w.district.opposite_entrance
 for distance in [16.,9.,2.,9.,16.]:
  w.player.position=entrance+Vector3.RIGHT*distance
  for i in 3:await process_frame
  var bpm=heart.pitch_scale*75.
  var expected=110. if distance==2. else (80. if distance==9. else 50.)
  check(absf(bpm-expected)<.1,"Heartbeat at %.1f m is %.1f BPM"%[distance,bpm])
  if distance==2.:
   var peaks=0
   var previous=0.
   for i in 180:
    await process_frame
    var green=w.winter.get_shader_parameter("level_light").y
    if green>.99 and previous<=.99:peaks+=1
    previous=green
   check(peaks in [5,6],"Five or six primary light pulses in three seconds at the entrance")
 w.player.position=Vector3(12.,.025,-.46)
 for i in 4:await process_frame
 w.player.position=window
 for i in 4:await process_frame
 check(not w.has_node("Vrach") and not w.interaction.visible and heart.playing,"Pharmacy stays empty on re-entry")
 w.district.dispensary.open()
 check(w.district.dispensary.opened and not w.vrach,"Pharmacy stays open without respawning Vrach")
