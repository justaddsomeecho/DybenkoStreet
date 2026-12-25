extends SceneTree
# Measure visible sole drift without consulting the animation's plant flags.
# Run with --fixed-fps 60. Use -- --measure to report a previous build.
const HZ=60
const DT=1./HZ
const SAMPLES=5*HZ
const START=Vector3(.034,0.,39.)
var soles=[[],[]]
var joints=[]
var w

func _initialize():
 call_deferred("run")

func run():
 w=load("res://street.tscn").instantiate()
 root.add_child(w)
 w.begin_play(true)
 w.set_process(false)
 w.set_physics_process(false)
 await physics_frame
 await physics_frame
 var actor=w.officer
 var mp2=actor.skeleton.find_bone("leg left ankle")>=0
 var mesh=actor.shoes if mp2 else actor.body
 var surface=mesh.mesh.surface_get_arrays(0)
 var vertices=surface[Mesh.ARRAY_VERTEX]
 for name in (["leg left ankle","leg right ankle"] if mp2 else ["BootL","BootR"]):
  joints.append(actor.skeleton.find_bone(name))
 for i in vertices.size():
  var v=vertices[i]
  if v.y>.026:continue
  # The tread is rigid. Transform it into ankle space just once.
  var side=1 if (v.x>0.)!=mp2 else 0
  var bone=joints[side]
  var weight=0.
  for slot in 4:
   var bind=surface[Mesh.ARRAY_BONES][4*i+slot]
   if (actor.skeleton.find_bone(mesh.skin.get_bind_name(bind)) if mp2 else bind)==bone:
    weight+=surface[Mesh.ARRAY_WEIGHTS][4*i+slot]
  assert(bone>=0 and weight>.9999)
  soles[side].append(mesh.skin.get_bind_pose(bone)*v)
 assert(soles[0].size()>80 and soles[1].size()>80)
 var event=InputEventKey.new()
 event.keycode=KEY_W
 event.physical_keycode=KEY_W
 event.pressed=true
 Input.parse_input_event(event)
 Input.flush_buffered_events()
 var walk=measure(false)
 var fast=measure(true)
 w.audio.silence()
 quit(0 if (walk and fast) or "--measure" in OS.get_cmdline_user_args() else 1)

func measure(fast):
 # Follow the same flat strip between the rails in both builds. Allow one
 # second for acceleration and the first step before collecting five seconds.
 w.fast_walk=fast
 w.timer=4.
 w.player.position=START
 w.player.velocity=Vector3.ZERO
 w.previous_position=START
 w.previous_facing=0.
 w.facing=0.
 w.officer.rotation.y=0.
 w.yaw=0.
 w.speed=0.
 w.phase=0.
 var skeleton=w.officer.skeleton
 var previous=[]
 var sum=0.
 var peak=0.
 for tick in HZ+SAMPLES:
  w._physics_process(DT)
  w._process(DT)
  var current=[]
  for joint in joints:
   current.append(skeleton.global_transform*skeleton.get_bone_global_pose(joint))
  if tick>=HZ:
   # Find the point closest to the flat road at the midpoint of this
   # interval. Compare that same vertex in both frames so a shift in the
   # supporting foot or the roll onto the toe is not counted as sliding.
   var lowest=INF
   var travel=0.
   for side in 2:
    for point in soles[side]:
     var a=previous[side]*point
     var b=current[side]*point
     var elevation=.5*(a.y+b.y)
     if elevation<lowest:
      lowest=elevation
      travel=Vector2(b.x-a.x,b.z-a.z).length()*1000.
   sum+=travel
   peak=maxf(peak,travel)
  previous=current
 var mean=sum/SAMPLES
 var target=w.FAST_WALK_SPEED if fast else w.WALK_SPEED
 var ok=absf(w.speed-target)<.01 and mean<.1 and peak<1.
 var status="MEASURE " if "--measure" in OS.get_cmdline_user_args() else ("PASS " if ok else "FAIL ")
 print(status,"%.2f m/s over %d frames, sole travel %.3f mm/frame mean, %.3f mm peak"%[w.speed,SAMPLES,mean,peak])
 return ok
