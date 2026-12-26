extends SceneTree
# Move into and away from a wall from multiple directions. Sample all
# reflector vertices so the check catches the rim as well as the light.
const DT=1./60.
var failed=false
var w
var torch
var points
const WALL=32.
func _initialize():call_deferred("exercise")

func exercise():
 w=load("res://street.tscn").instantiate()
 root.add_child(w)
 w.set_process(false)
 w.set_physics_process(false)
 w.begin_play(true)
 var wall=w.solid(Vector3(0,1.16,WALL-.3),Vector3(4.,2.32,.6))
 await physics_frame
 await physics_frame
 torch=w.film.props.torch
 points=torch.get_child(0).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var start=torch.global_position
 w._process(DT)
 check(start.distance_to(torch.global_position)<.02,"Smooth flashlight handoff")
 await check_pose(wall)
 for angle in [0.,-.64,.56,1.23,-1.34,-1.57,-1.85,-1.07,-2.27,-.82,-1.19,-1.44,-1.68]:
  for pitch in [-.87,-.28,.17,.49]:
   for raised in [0.,1.]:sweep(angle,pitch,raised)
 # Aim across the body as the camera turns faster than the shoulders.
 for bearing in [-.82,.82]:sweep(-PI/4.,0.,1.,bearing)
 check_steering()
 w.audio.silence()
 quit(1 if failed else 0)

func check(ok,title):
 print("PASS " if ok else "FAIL ",title)
 if not ok:failed=true

func check_pose(wall):
 # Toggle the wall in place so the world-space foot solve is identical.
 var actor=w.officer
 actor.rotation.y=0.
 w.player.position=Vector3(0,0,WALL+w.PLAYER_RADIUS+.001)
 actor.pose(0.,0.,43.)
 var initial=actor.joints.map(func(joint):return joint.transform)
 var poses=[]
 var reaches=[]
 for disabled in [true,false]:
  wall.disabled=disabled
  await physics_frame
  for i in initial.size():actor.joints[i].transform=initial[i]
  w.film.carry(4.,0.,0.,0.,Vector2.ZERO,1.,actor.to_global(Vector3(0,1.35,-4.)),0.,0.,DT)
  var shoulder=actor.arms[0][0].global_position
  reaches.append(torch.global_position-shoulder)
  check(actor.hands[0][0].global_position.distance_to(torch.global_transform*actor.light_grip.origin)<.0001,
   "Glove stays on handle, wall disabled = "+str(disabled))
  var bones=[]
  for i in actor.skeleton.get_bone_count():
   if actor.joints[i] in [actor.arms[0][0],actor.arms[0][1],actor.hands[0][0]]:continue
   bones.append(actor.skeleton.get_bone_pose(i))
  poses.append(bones)
 check(poses[0]==poses[1],"Wall leaves all bones outside flashlight IK unchanged")
 check(reaches[1].length()<reaches[0].length()-.05 and reaches[1].angle_to(reaches[0])<.001,
  "Grip retracts along the shoulder-to-target vector")

func check_steering():
 w.inspection=0.
 w.yaw=0.
 var event=InputEventKey.new()
 event.physical_keycode=KEY_W
 event.keycode=KEY_W
 event.pressed=true
 Input.parse_input_event(event)
 Input.flush_buffered_events()
 for side in [0,-1,1]:
  w.player.position=Vector3(side*2.28,0,WALL+.58)
  w.player.velocity=Vector3.FORWARD*w.WALK_SPEED
  w.steering=0.
  for i in 5:w._physics_process(DT)
  var vx=w.player.velocity.x
  var away=absf(vx)<.001 if side==0 else vx*side>.02
  check(away and absf(vx)<.3 and absf(w.player.velocity.z+w.WALK_SPEED)<.03,
   "Forward approach, lateral speed %.3f m/s at side %d"%[vx,side])
 w.player.position=Vector3(0,0,WALL+w.PLAYER_RADIUS+.01)
 w.player.velocity=Vector3.ZERO
 w.yaw=-PI/4.
 for i in 40:w._physics_process(DT)
 check(w.player.position.x>.65 and absf(w.player.position.z-WALL-w.PLAYER_RADIUS)<.005,
  "Diagonal input slides along the wall at capsule radius")
 event=event.duplicate()
 event.pressed=false
 Input.parse_input_event(event)
 Input.flush_buffered_events()

func sweep(angle,pitch,raised,bearing=0.):
 var elbow=INF
 var wrist=INF
 var minimum=INF
 var worst=""
 var jump=0.
 var prev=Vector3.ZERO

 for i in 83:
  var distance=w.PLAYER_RADIUS+.001+maxf(.0,absf(41.-i)-6.)*.025
  w.player.position=Vector3(0,0,WALL+distance)
  w.previous_position=w.player.position
  w.previous_facing=angle
  w.facing=angle
  w.yaw=angle+bearing
  w.pitch=pitch
  w.inspection=raised
  w.previous_inspection=raised
  w.gait.reset(w.player.position,angle)
  w.timer=4.+i*DT
  w._process(DT)
  if i>0:jump=maxf(jump,prev.distance_to(torch.global_position))
  prev=torch.global_position
  elbow=minf(elbow,w.officer.arms[0][1].global_position.z-WALL-.082)
  wrist=minf(wrist,w.officer.hands[0][0].global_position.z-WALL-.066)
  var tr=torch.global_transform
  var z=tr.origin.z-WALL
  for p in points:
   var delta=z+(tr.basis*p).z
   if delta<minimum:
    minimum=delta
    worst="%.2f"%distance
 var ok=minimum>.0 and elbow>.0 and wrist>.0 and jump<.122
 if not ok:failed=true
 print("PASS " if ok else "FAIL ","yaw %.2f bearing %.2f pitch %.2f aim %d  rim %.1f mm at %s m  peak %.1f mm/tick  elbow %.1f mm  wrist %.1f mm"%
   [angle,bearing,pitch,raised,1000.*minimum,worst,jump*1000.,elbow*1000.,wrist*1000.])
