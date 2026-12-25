extends SceneTree
# Sample the actual pose rig against contact targets through travel, turns and braking.
const Gait=preload("res://locomotion.gd")
const Officer=preload("res://officer.gd")
var actor
var failed=false
var profiles=[[],[]]
const DT=1./60.
func _initialize():
 call_deferred("exercise")

func exercise():
 actor=Officer.new()
 root.add_child(actor)
 actor.make(null)
 var rig=actor
 var vertices=rig.shoes.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 for p in vertices:
  if p.y>.026:continue
  var side=0 if p.x>0 else 1
  var ankle=rig.skeleton.find_bone(rig.legs[side][2].name)
  profiles[side].append(rig.FACING*(p-rig.skeleton.get_bone_global_rest(ankle).origin))
 for points in profiles:assert(points.size()>80)
 for route in ["walk","fast","creep","reverse","strafe","diagonal","turn","spin","zig","sudden"]:
  simulate(route)
 actor.free()
 quit(1 if failed else 0)

func simulate(route):
 var gait=Gait.new()
 var p=Vector3.ZERO
 var yaw=0.
 gait.reset(p,yaw)
 var velocity=Vector3.ZERO
 var settling=0.
 var error=0.
 var shoe_height=0.
 var lowest=INF
 var crossed=0
 var rate=0
 var last_ind=0
 var bad_ind=0
 var last_points=[]
 var max_motion=0.
 var min_gap=INF
 var highest=0.
 var max_hip=0.
 for j in 290:
  var dir=Vector3.FORWARD
  var pace=1.94
  if route=="fast":pace=2.70
  if route=="creep":pace=.48
  if route=="reverse":
   pace=1.08
   dir=Vector3.BACK
  if route=="strafe":
   pace=1.08
   dir=Vector3.RIGHT
  if route=="diagonal":
   pace=1.08
   dir=(Vector3.RIGHT+Vector3.BACK).normalized()
  if route=="turn" and j>50 and j<185:yaw+=DT*1.6
  if route=="spin":
   pace=0.
   if j>50 and j<200:yaw+=DT*2.7
  if route=="zig" or route=="sudden":
   var goal=PI/2. if j>75 and j<150 else 0.
   if route=="sudden" and j>=130:goal=PI
   yaw=rotate_toward(yaw,lerp_angle(yaw,goal,.18),DT*6.6)
   dir=dir.rotated(Vector3.UP,goal-yaw)
  if j>210:pace=0.
  var world_dir=dir.rotated(Vector3.UP,yaw)
  velocity=velocity.move_toward(pace*world_dir,DT*10.)
  p+=velocity*DT
  gait.tick(DT,p,yaw,velocity)
  var motion=minf(1.,gait.speed/1.94)
  actor.position=p
  actor.rotation.y=yaw
  actor.pose(gait.phase,motion,DT*j,dir,gait.sample(actor,1.),gait.turn,smoothstep(1.86,2.7,gait.speed))
  if gait.planted>=0:
   if j>34 and j<=210:rate+=1
  var points=[]
  for i in 2:
   var foot=actor.legs[i][2].global_transform
   var ankle=foot.origin
   # Measure actual boot vertices, independent of the IK constants.
   var ground=INF
   for sole in profiles[i]:ground=minf(ground,(foot*sole).y)
   highest=maxf(highest,ground)
   lowest=minf(lowest,ground)
   if i==gait.support:
    var slip=ankle.distance_to(gait.ankles[i].origin)
    if slip>error:
     error=slip
     bad_ind=j
    shoe_height=maxf(shoe_height,absf(ground-(Gait.SOLE-Gait.DROP)))
   var hip=actor.to_local(actor.legs[i][0].global_position)
   max_hip=maxf(max_hip,absf(hip.y-.94))
   points.append(ankle)
   if j>0:
    var move=ankle.distance_to(last_points[i])
    if move>max_motion:
     max_motion=move
     last_ind=j
  var gap=(points[1]-points[0]).rotated(Vector3.UP,-yaw)
  if gap.x<.05:crossed+=1
  min_gap=minf(min_gap,Vector2(gap.x,maxf(0.,absf(gap.z)-.23)).length())
  last_points=points
  if j>270:settling=maxf(settling,maxf(points[0].y,points[1].y))
 # A plant is correct if the world-space ankle stays on its rolling pivot.
 # Also guard against tunnelling, leg crossover and a foot stuck mid-step.
 var ok=(rate>2 and error<.002 and shoe_height<.0005 and lowest>=0.
  and highest<.15 and max_motion<.16 and min_gap>.138 and crossed==0
  and absf(settling-Gait.SOLE)<.002 and max_hip<.085)
 if not ok:failed=true
 print("PASS " if ok else "FAIL ",route, "  %.2f steps/s, contact error %.3f mm (frame %d), mesh error %.3f mm, clearance %.1f mm, peak travel %.1f mm (frame %d)"%[
  rate*60./176.,error*1000,bad_ind,shoe_height*1000.,min_gap*1000,max_motion*1000,last_ind])
