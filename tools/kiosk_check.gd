extends SceneTree
# Drive the normal street input, gait, imported glove and 3D audio players.
var w
var failed=false
var shots=OS.get_environment("DYB_SHOTS")

func _initialize():call_deferred("run")

func check(ok,title):
 print("PASS " if ok else "FAIL ",title)
 if not ok:failed=true

func send(event):
 Input.parse_input_event(event.duplicate())
 Input.flush_buffered_events()

func press(pad=false,echo=false):
 var event
 if pad:
  event=InputEventJoypadButton.new()
  event.device=2
  event.button_index=JOY_BUTTON_A
 else:
  event=InputEventKey.new()
  event.keycode=KEY_F
  event.physical_keycode=KEY_F
  event.echo=echo
 event.pressed=true
 send(event)
 event.pressed=false
 send(event)

func place(offset,angle):
 w.player.position=w.kiosk.SHUTTER+offset
 w.previous_position=w.player.position
 w.player.velocity=Vector3.ZERO
 w.facing=angle
 w.previous_facing=angle
 w.gait.reset(w.player.position,angle)
 for i in 4:await process_frame

func capture(label):
 if shots=="" or DisplayServer.get_name()=="headless":return
 RenderingServer.force_draw()
 RenderingServer.force_draw()
 assert(root.get_texture().get_image().save_png(shots+"/"+label+".png")==OK)

func leading_knuckle():
 var hand=w.officer.model.find_child("24_hands*",true,false)
 var mesh=hand.mesh.surface_get_arrays(0)
 var skin=hand.skin
 var skeleton=w.officer.skeleton
 var bones=[]
 for i in skin.get_bind_count():
  var bone=skeleton.find_bone(skin.get_bind_name(i))
  bones.append(skeleton.global_transform*skeleton.get_bone_global_pose(bone)*skin.get_bind_pose(i))
 var closest=Vector3(-INF,0,0)
 for i in mesh[Mesh.ARRAY_VERTEX].size():
  var point=Vector3.ZERO
  for k in 4:
   var j=4*i+k
   var weight=mesh[Mesh.ARRAY_WEIGHTS][j]
   if weight>0.:point+=weight*(bones[mesh[Mesh.ARRAY_BONES][j]]*mesh[Mesh.ARRAY_VERTEX][i])
  if point.x>closest.x:closest=point
 return closest

func exercise(pad):
 var k=w.kiosk
 press(pad)
 check(k.active and not w.interaction.visible,"A starts the knock" if pad else "F starts the knock")
 var start=w.timer
 var hits=[]
 var audio=w.audio
 var early=false
 var began=-1.
 while k.active and w.timer-start<2.5:
  await process_frame
  if k.elapsed>=0. and began<0.:began=w.timer-k.elapsed*k.DURATION_SCALE
  if audio.kiosk_reply.playing and k.active:early=true
  if audio.kiosk_knock.playing:
   hits.append(w.timer-began)
   audio.kiosk_knock.stop()
   var p=leading_knuckle()
   print("Strike ",hits.size()," time ",hits.back()," point ",p," gap mm ",(k.SHUTTER.x-p.x)*1000.)
   check(absf(k.SHUTTER.x-p.x)<.008 and absf(p.z-k.SHUTTER.z)<.48 and absf(p.y-1.436)<.0295,"Knuckles meet the closed shutter")
   if hits.size()==1 and not pad:
    capture("impact")
    press(not pad)
  elif hits.size()==1 and absf(k.elapsed-.4)<.006:
   check(leading_knuckle().x<k.SHUTTER.x-.055,"Fist rebounds")
   if not pad:capture("rebound")
 check(hits.size()==3,"Exactly three thuds despite repeated input")
 # At 60 Hz the slower strikes should land 13 frames apart.
 for i in mini(3,hits.size()):check(absf(hits[i]-(i+2)*13./60.)<.018,"Thud at contact "+str(i+1))
 check(not early and audio.kiosk_reply.playing and absf(w.timer-began-k.duration*k.DURATION_SCALE)<.018,"Reply only after the return pose")
 press(pad)
 check(not k.active and not w.interaction.visible,"No retrigger during reply")
 # The mixer runs in real time even when the game uses a fixed frame rate.
 var deadline=Time.get_ticks_msec()+roundi(audio.kiosk_reply.stream.get_length()*1000)+1000
 while audio.kiosk_reply.playing and Time.get_ticks_msec()<deadline:await process_frame
 check(not audio.kiosk_reply.playing,"The kiosk reply finishes")
 if w.timer<k.reply_until:await create_timer(k.reply_until-w.timer).timeout
 await process_frame
 check(w.interaction.visible and not k.active,"Prompt returns after reply")

func run():
 w=load("res://street.tscn").instantiate()
 root.add_child(w)
 press()
 check(not w.kiosk.active and not w.interaction.visible,"No interaction during the opening")
 w.begin_play(true)
 w.timer=6.
 w.yaw=-PI/2
 w.pitch=-.11
 for offset in [Vector3(-1.16,.02,0),Vector3(-.6,.02,-.64),Vector3(-.55,.02,.65),Vector3(1.3,.02,2.2),Vector3(3.35,.02,0)]:
  await place(offset,w.yaw)
  press()
  press(true)
  check(not w.interaction.visible and not w.kiosk.active,"No interaction at "+str(offset))
 await place(Vector3(-.92,.02,-.42),w.yaw+.85)
 press(false,true)
 check(not w.kiosk.active,"Ignore keyboard repeat")
 var key=InputEventKey.new()
 key.keycode=KEY_W
 key.pressed=true
 send(key)
 key.pressed=false
 send(key)
 await process_frame
 check(w.interaction.visible and w.interaction.text=="[ F ] - Постучать","Keyboard prompt near shutter")
 capture("prompt")
 await exercise(false)
 await place(Vector3(-.18,.02,.38),w.yaw+PI)
 var axis=InputEventJoypadMotion.new()
 axis.device=2
 axis.axis=JOY_AXIS_RIGHT_X
 axis.axis_value=.35
 send(axis)
 axis.axis_value=0.
 send(axis)
 await process_frame
 check(w.interaction.visible and w.interaction.text=="[ A ] - Постучать","Controller prompt near shutter")
 capture("prompt-controller")
 await exercise(true)
 await place(Vector3(-1.4,.02,0),w.yaw)
 check(not w.interaction.visible,"Walking away hides prompt")
 w.audio.silence()
 w.queue_free()
 await create_timer(.14).timeout
 quit(1 if failed else 0)
