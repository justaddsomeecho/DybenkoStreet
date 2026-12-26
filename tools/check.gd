extends SceneTree
var w
var failed=false
func _initialize():call_deferred("exercise")
func key(code,pressed=true,alt=false,echo=false,location=KEY_LOCATION_UNSPECIFIED):
 var e=InputEventKey.new()
 e.keycode=code
 e.physical_keycode=code
 e.location=location
 e.pressed=pressed
 e.alt_pressed=alt
 e.echo=echo
 Input.parse_input_event(e)
 Input.flush_buffered_events()
func check(ok,title):
 print("PASS " if ok else "FAIL ",title)
 if not ok:failed=true
func frames(n):
 for i in n:await physics_frame
func check_approaches():
 # World positions measured at the foot of the steps, the stretcher, the
 # shop doors, the kiosk counter and the open front of the tram shelter.
 var routes=[
  [-12.5,-44.8],[-12.5,-26.08],[-12.5,-2.8],[-12.5,15.92],[-11.94,39.2],
  [12.5,-36.2],[12.5,-.46],[12.5,41.54],[8.46,17.92],[-8.23,21.7]
 ]
 for route in routes:
  var x=route[0]
  var z=route[1]
  var side=signf(x)
  var travel=4.36*side-x
  var clear=true
  # Sweep the player's actual capsule on both sides of the centre line.
  for lateral in [-.63,0.,.63]:
   var pos=Vector3(x,.025,z+lateral)
   if w.player.test_move(Transform3D(Basis.IDENTITY,pos),Vector3.RIGHT*travel):clear=false
   for i in 33:
    var p=pos.lerp(Vector3(5.62*side,pos.y,pos.z),i/32.)
    if w.district.snow_edge(p)>-.22:clear=false
  check(clear,"Clear route and shoulders at "+str(route))
  w.player.position=Vector3(x,.025,z)
  w.player.velocity=Vector3.ZERO
  w.yaw=side*PI/2.
  await frames(8)
  var before=w.tracks.current
  key(KEY_W)
  await frames(roundi(absf(travel)*60./1.94))
  key(KEY_W,false)
  await frames(15)
  var goal=Vector3(4.36*side,0,z)
  check(w.player.position.distance_to(goal)<.08 and w.tracks.current==before,"Walk to street without snow prints from "+str(route))
  if x==-11.94:
   w.yaw=0.
   key(KEY_W)
   await frames(70)
   key(KEY_W,false)
   await frames(15)
   var hatch=w.Ambulance.PARK+Vector3.BACK*(2.46+w.PLAYER_RADIUS)
   check(w.player.position.distance_to(hatch)<.06,"Reach the ambulance hatch from the stretcher")

func check_vrach():
 var v=w.get_node("Vrach")
 v.rng.seed=1234
 w.yaw=-PI/2.
 w.pitch=-.06
 w.player.velocity=Vector3.ZERO
 w.player.position=Vector3(-6.,.025,-.46)
 await frames(10)
 var start=v.clock
 await frames(30)
 check(v.clock==start,"Vrach waits when viewed from across the street")
 w.player.position=Vector3(7.,.025,-.46)
 await frames(110)
 check(v.speed>0. and v.actor.position.x>3.1,"Watching the pharmacy starts Vrach walking along the counter")
 w.yaw=PI/2.
 await frames(10)
 var paused=v.actor.transform
 start=v.clock
 await frames(40)
 check(v.clock==start and v.actor.transform==paused,"Vrach pauses in place when the camera turns away")
 w.player.position=v.actor.to_global(Vector3(0,0,-.8))
 w.yaw=0.
 await frames(45)
 var gap=w.player.position.distance_to(v.actor.global_position)
 check(v.clock>start and v.speed==0. and gap>=.63,"Vrach stops for Mikhail in the aisle")
 w.player.position=Vector3(7.,.025,-.46)
 w.yaw=-PI/2.
 var contacts=[]
 var returned=false
 for i in 900:
  await process_frame
  if v.state==v.GRAB and absf(v.elapsed-19./30.)<.001:
   var grip=v.actor.hands[1][0].to_global(v.GRIP)
   check(v.shelves.has(v.target) and grip.distance_to(v.to_global(v.target))<.015,"Vrach reaches stocked shelf "+str(v.target))
   contacts.append(v.target)
  if contacts.size()==2 and v.state==v.COUNTER:
   returned=v.actor.basis.z.z<-.99
   break
 check(returned and contacts[0].x!=contacts[1].x and contacts[0].y!=contacts[1].y,"Vrach turns back after visiting different cabinets and heights")
 check(not v.visiting and not v.greeting.playing,"Watching from outside never triggers the greeting")

func check_greeting():
 var v=w.get_node("Vrach")
 for count in [1,2]:
  # Walk across the inner edge of the doorway, then look back outside.
  v.rng.seed=2 if count==1 else 0
  w.player.position=Vector3(14.35,.025,-.46)
  w.player.velocity=Vector3.RIGHT*w.WALK_SPEED
  w.yaw=-PI/2.
  await frames(6)
  check(v.visiting and v.grabs_left==count,"Doorway starts a visit with %d grabs"%count)
  w.yaw=PI/2.
  var contacts=0
  for i in 1800:
   await process_frame
   if v.state==v.GRAB and absf(v.elapsed-19./30.)<.001:contacts+=1
   if v.greeting.playing:break
  var at_window=v.actor.global_position.distance_to(Vector3(22.03,.018,1.48))<.02
  check(v.state==v.WAIT and at_window and contacts==count and v.actor.basis.z.z<-.99,"Vrach faces the hall at Выдача лекарств after %d grabs"%contacts)
  check(v.greeting.playing and v.greeting.stream.loop_mode==AudioStreamWAV.LOOP_DISABLED and v.greeting.global_position.distance_to(v.actor.head.global_position)<.02,"Non-looping greeting from Vrach at the window")
  await frames(140)
  check(v.state==v.WAIT,"Vrach stays at the window during the visit")
  w.player.position=Vector3(12.,.025,-.46)
  await frames(150)
  check(not v.visiting and not v.greeting.playing and absf(v.actor.position.z-v.AISLE_Z)<.01,"Leaving resets Vrach for the next visit")

func check_closed_pharmacy():
 var shop=w.district.dispensary
 check(not shop.opened and not w.has_node("Vrach") and not w.vrach,"No doctor before the floating body")
 var lit=0
 for i in w.lamps.size():
  var lamp=w.lamps[i]
  if lamp.x>11. and shop.in_frontage(lamp.z) and is_equal_approx(lamp.y,2.81) and w.energy[i].x>0.:lit+=1
 check(lit==2,"Both pharmacy canopy lamps stay on behind closed doors")
 var index=w.district.entrance_lamp
 var entrance=w.district.opposite_entrance
 check(entrance.is_equal_approx(Vector3(-14.23,0,-2.8)) and w.lamps[index].x<0. and is_equal_approx(w.lamps[index].z,entrance.z),"Warm entrance faces the pharmacy across the road")
 var color=w.energy[index]
 check(color.x>2. and color.x>color.y and color.y>color.z and color.z>1.5,"Entrance lamp is bright yellow-white")
 for lateral in [-.58,0.,.58]:
  var pos=Vector3(12.45,.025,shop.DOOR_Z+lateral)
  check(w.player.test_move(Transform3D(Basis.IDENTITY,pos),Vector3.RIGHT*2.1),"Closed pharmacy blocks entry at "+str(lateral))

func check_pharmacy():
 # The grocery and conversation checks exercise the flashlight trigger.
 w.district.dispensary.open()
 await check_vrach()
 await check_greeting()
 # Walk up the cleared path, round the right end of the counter, then
 # cross the tracks to the apartment steps. Pass behind Vrach at the window.
 w.player.position=Vector3(7.,.025,-.46)
 w.player.velocity=Vector3.ZERO
 await frames(10)
 var before=w.tracks.current
 var v=w.get_node("Vrach")
 for goal in [Vector3(19.8,0,-.46),Vector3(19.8,0,5.),Vector3(22.85,0,5.),
   Vector3(22.85,0,-6.),Vector3(22.85,0,5.),Vector3(19.8,0,5.),
   Vector3(19.8,0,-.46),Vector3(12.5,0,-.46),Vector3(-12.5,0,w.district.opposite_entrance.z)]:
  var offset=goal-w.player.position
  w.yaw=atan2(-offset.x,-offset.z)
  key(KEY_W)
  await frames(roundi(offset.length()*60./w.WALK_SPEED))
  key(KEY_W,false)
  await frames(16)
  check(w.player.position.distance_to(goal)<.08,"Pharmacy route to "+str(goal)+" reached "+str(w.player.position))
  if goal==Vector3(19.8,0,-.46) and v.state!=v.WAIT:
   for i in 1800:
    if v.state==v.WAIT:break
    await process_frame
   check(v.state==v.WAIT,"Walking in from the street triggers the greeting")
 check(before==w.tracks.current and not w.visited_grocery and not w.interaction.visible,"Dry pharmacy floor and no grocery event")
 for obstacle in [[10.,-3.56,5.],[19.,-.46,4.],[22.7,-6.,2.]]:
  var pos=Vector3(obstacle[0],.025,obstacle[1])
  check(w.player.test_move(Transform3D(Basis.IDENTITY,pos),Vector3.RIGHT*obstacle[2]),"Pharmacy window, counter or cabinet collision from "+str(pos))

func check_ambulance():
 var van=w.get_node("RAF ambulance")
 var size=van.get_aabb().size
 check(size.z>4.9 and size.y>2.3 and size.x>2.15,"Full-size ambulance with roof equipment and mirrors")
 var beams=0
 for i in w.winter.get_shader_parameter("count"):
  if w.energy[i].w<0.:
   var p=Vector3(w.lamps[i].x,w.lamps[i].y,w.lamps[i].z)
   if p.z<w.Ambulance.PARK.z-2.4 and abs(p.y-.74)<.01:beams+=1
 check(beams==2,"Both ambulance headlights cast dipped beams")
 var motor=w.audio.motor
 check(motor.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD and motor.stream.loop_end>0 and motor.position.distance_to(w.Ambulance.PARK)<1.5,"Looping spatial engine idle in cab")
 var clouds=w.get_node("Condensation").mesh.surface_get_arrays(0)
 var pipe=w.Ambulance.street(w.Ambulance.PIPE)
 var plume=0
 for i in clouds[Mesh.ARRAY_VERTEX].size():
  if clouds[Mesh.ARRAY_TEX_UV2][i].y>1.5 and clouds[Mesh.ARRAY_VERTEX][i].distance_to(pipe)<.001:plume+=1
 check(plume>=4,"Exhaust plume originates at the tailpipe")

func exercise():
 w=load("res://street.tscn").instantiate()
 root.add_child(w)
 check_ambulance()
 var original=w.player
 var intro=w.opening
 check(intro!=null and intro.cues.size()==13 and is_equal_approx(intro.sound.stream.get_length(),39.),"Opening soundtrack and cues")
 var angle=w.yaw
 var mouse_input=InputEventMouseMotion.new()
 mouse_input.screen_relative=Vector2(120,-55)
 w._input(mouse_input)
 key(KEY_W)
 await frames(30)
 key(KEY_W,false)
 check(w.yaw==angle and w.phase==0. and w.player.velocity==Vector3.ZERO,"Controls locked during film")
 key(KEY_F1)
 key(KEY_F1,false)
 check(intro.english,"English captions")
 key(KEY_F1)
 key(KEY_F1,false)
 var cues={}
 var last_pos=Vector3.ZERO
 var last_heading=0.
 var duration=0.
 while w.opening!=null and duration<41.:
  if intro.cue>=0:cues[intro.cue]=true
  last_pos=w.player.position
  last_heading=w.officer.rotation.y
  await process_frame
  duration+=1./60.
 check(cues.size()==13,"All dialogue cues played")
 check(w.opening==null and duration>38. and duration<39.,"Automatic handoff at 39 seconds")
 if w.opening!=null:w.begin_play(true)
 check(w.player==original and last_pos.distance_to(w.player.position)<.02 and abs(last_heading-w.facing)<.01,"Same officer, position and heading")
 await frames(45)
 check_closed_pharmacy()
 var spawn=w.player.position
 var body=w.film.props.stretcher
 print("Spawn ",spawn," looking ",w.facing," camera ",w.cam.global_position," distance ",w.camera_distance)
 check(w.player.is_on_floor() and spawn.distance_to(Vector3(-11.128,0.,39.11))<.035,"Grounded at the entrance")
 check(body.visible and w.film.props.exhibit.visible and w.film.props.torch.visible and not w.film.props.folder.visible,"Evidence and torch persist")
 var marks_on_pavement=0
 for mark in w.film.markers:
  if mark.visible and w.district.snow_edge(mark.position)<=.22:marks_on_pavement+=1
 check(marks_on_pavement==0 and not w.film.steps.is_empty(),"Film footprints stop before the cleared pavement")
 check(w.cam.is_position_in_frustum(body.position) and w.cam.fov==54. and w.camera_distance>1.8,"View of body from gameplay camera")
 var start_tracks=w.tracks.current
 w.yaw=PI/2.
 key(KEY_W)
 await frames(70)
 key(KEY_W,false)
 await frames(12)
 check(abs(w.player.position.x-(w.film.BED.x+.33+w.PLAYER_RADIUS))<.04,"Stretcher collision "+str(w.player.position))
 check(w.tracks.current==start_tracks,"No snow tracks on the cleared pavement")
 w.yaw=2.39 # Back out diagonally into the snow.
 key(KEY_S)
 await frames(100)
 key(KEY_S,false)
 await frames(14)
 check(w.player.position.x>spawn.x+.93 and w.player.position.z<spawn.z-2.0,"Can leave the crime scene "+str(w.player.position))
 # A separate launch exercises the skip path.
 w.free()
 w=load("res://street.tscn").instantiate()
 root.add_child(w)
 await frames(4)
 key(KEY_SPACE)
 key(KEY_SPACE,false)
 await frames(10)
 check(w.opening==null and w.player.position.distance_to(spawn)<.01 and abs(w.facing-last_heading)<.01,"Skip reaches same starting state")
 check_closed_pharmacy()
 start_tracks=w.tracks.current
 key(KEY_S)
 await frames(130)
 key(KEY_S,false)
 await frames(15)
 check(w.player.position.distance_to(spawn)>3.9,"Free movement from skipped intro "+str(w.player.position))
 check(w.tracks.current!=start_tracks,"Tracks resume upon leaving the clearing")
 await check_approaches()
 await check_pharmacy()
 # Original street regression route begins beside the patrol car.
 w.player.position=Vector3(3.43,.04,35.)
 w.yaw=0.
 w.pitch=-.119
 await frames(10)
 var start=w.player.position
 for test in [[KEY_W,Vector3.FORWARD],[KEY_D,Vector3.RIGHT],[KEY_S,Vector3.BACK],[KEY_A,Vector3.LEFT]]:
  var pos=w.player.position
  key(test[0])
  await frames(36)
  key(test[0],false)
  await frames(15)
  var delta=w.player.position-pos
  check(delta.dot(test[1])>1.0 and delta.length()<1.25,"Movement "+OS.get_keycode_string(test[0])+" "+str(delta))
 check(w.player.position.distance_to(start)<.12,"Square walk")
 key(KEY_W)
 await frames(370)
 key(KEY_W,false)
 check(w.player.position.z>26. and w.player.position.z<27.2,"Patrol car collision "+str(w.player.position))
 w.player.position=Vector3(0.,.02,36.)
 key(KEY_W)
 key(KEY_SHIFT,true,false,false,KEY_LOCATION_RIGHT)
 await frames(25)
 check(absf(w.player.velocity.length()-1.94)<.01,"Right Shift leaves pace unchanged")
 key(KEY_SHIFT,false,false,false,KEY_LOCATION_RIGHT)
 key(KEY_SHIFT,true,false,false,KEY_LOCATION_LEFT)
 await frames(25)
 check(absf(w.player.velocity.length()-2.70)<.01,"Left Shift accelerates walking")
 key(KEY_SHIFT,false,false,false,KEY_LOCATION_LEFT)
 await frames(25)
 check(absf(w.player.velocity.length()-2.70)<.01,"Fast walking persists after Shift release")
 key(KEY_SHIFT,true,false,false,KEY_LOCATION_LEFT)
 key(KEY_SHIFT,true,false,true,KEY_LOCATION_LEFT)
 key(KEY_SHIFT,false,false,false,KEY_LOCATION_LEFT)
 await frames(20)
 check(absf(w.player.velocity.length()-1.94)<.01,"Second Shift tap restores walking and ignores key repeat")
 await frames(2825)
 key(KEY_W,false)
 check(w.player.position.z< -47. and w.player.position.z> -49.,"Walk full street to opposite barrier "+str(w.player.position))
 var tram=w.district.TRAM
 w.player.position=tram+Vector3(0,.02,8.6)
 key(KEY_W)
 await frames(95)
 key(KEY_W,false)
 check(absf(w.player.position.z-tram.z-6.985-w.PLAYER_RADIUS)<.08,"Tram blocks player")
 w.yaw=PI
 w.update_camera(.1)
 check(w.camera_distance<.5,"Camera avoids tram")
 w.yaw=0.
 var mouse=InputEventMouseMotion.new()
 mouse.screen_relative=Vector2(40,25)
 w._input(mouse)
 if DisplayServer.get_name()!="headless":
  check(w.yaw<0 and w.pitch<-.119,"Mouse rotates camera")
  key(KEY_ENTER,true,true)
  await frames(3)
  check(root.mode==Window.MODE_FULLSCREEN,"Fullscreen")
  key(KEY_ENTER,false,true)
  key(KEY_ENTER,true,true)
  await frames(3)
  check(root.mode==Window.MODE_WINDOWED,"Windowed")
 w.player.position=Vector3(8.97,.012,33.)
 w.player.velocity=Vector3.ZERO
 w.yaw=0.
 var before=w.tracks.current
 key(KEY_W)
 await frames(98)
 key(KEY_W,false)
 check(w.tracks.current!=before,"Boot tracks on snow")
 await frames(20)
 w.player.position=Vector3(3.43,.01,35.)
 var pos=w.player.position
 key(KEY_A)
 key(KEY_W)
 await frames(60)
 key(KEY_A,false)
 key(KEY_W,false)
 await frames(15)
 var delta=w.player.position-pos
 check(abs(delta.length()-1.94)<.03,"Diagonal speed normalized")
 w.yaw=PI/2.
 pos=w.player.position
 key(KEY_W)
 await frames(60)
 key(KEY_W,false)
 await frames(15)
 check(w.player.position.x<pos.x-1.89,"W follows camera rotation")
 var lowest=10.
 var highest=-10.
 for step in range(90):
  w.officer.pose(step*TAU/90.,1.,0.)
  var contact=10.
  for leg in w.officer.legs:
   var shoe=leg[2].global_transform
   var heel=(shoe*Vector3(0,-w.gait.DROP,w.gait.HEEL)).y
   var toe=(shoe*Vector3(0,-w.gait.DROP,w.gait.TOE)).y
   contact=min(contact,heel,toe)
  lowest=min(lowest,contact)
  highest=max(highest,contact)
 check(lowest>-.045 and highest<.047,"Boot contact over full stride "+str(Vector2(lowest,highest)))
 key(KEY_ESCAPE)
 check(w.exit_prompt.visible and not w.quitting,"Single Esc leaves game running")
 key(KEY_ESCAPE,true,false,true)
 check(not w.quitting,"Esc auto-repeat ignored")
 key(KEY_ESCAPE,false)
 key(KEY_ESCAPE)
 check(w.quitting,"Second Esc exits")
 if failed:
  print("TEST FAILED")
  quit(1)
 else:print("All checks passed")
