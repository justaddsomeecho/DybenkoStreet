extends SceneTree
# Move along both shelf edges, changing focus and direction beside the wall.
const DT=1./60.
var w
var failed=false
func _initialize():call_deferred("go")
func go():
 w=load("res://street.tscn").instantiate()
 root.add_child(w)
 w.begin_play(true)
 w.set_process(false)
 w.set_physics_process(false)
 await physics_frame
 await physics_frame
 for z in [37.12,37.156,36.64,36.1,35.88]:
  for reverse in [false,true]:route(z,reverse)
 w.audio.silence()
 quit(1 if failed else 0)

func route(z,reverse):
 var previous=Vector3.ZERO
 var jump=0.
 var bad_frame=0
 var min_dist=INF
 var hidden=0
 var limited=0
 var clipped=0
 var danger=0
 var closest=INF
 var last_y=0.
 var tilt_jump=0.
 var min_aim=INF
 w.speed=1.94
 w.previous_speed=w.speed
 w.camera_distance=2.1
 w.shoulder_inset=0.
 var space=w.get_world_3d().direct_space_state
 var query=PhysicsShapeQueryParameters3D.new()
 var shape=SphereShape3D.new()
 shape.radius=.076
 query.shape=shape
 query.collision_mask=5
 for i in 354:
  var t=i*DT
  var x=15.45+5.52*smoothstep(0.,5.3,t)
  w.player.position=Vector3(36.42-x if reverse else x,.023,z)
  var yaw=(PI*.5 if reverse else -PI*.5)+.195*sin(.98*t)-.066*sin(2.19*t)
  w.yaw=yaw
  w.facing=yaw
  w.previous_facing=yaw
  w.officer.rotation.y=yaw
  w.pitch=-.2+.22*sin(t*1.35)
  w.timer=4.+t
  w.phase=7.21*t
  w.previous_phase=w.phase-7.21*DT
  w.inspection=smoothstep(.43,1.52,t)-smoothstep(4.,4.46,t)
  w.officer.pose(w.phase,.83,43.+t)
  w.update_camera(DT)
  if i>0:
   var delta=w.cam.position.distance_to(previous)
   if delta>jump:
    jump=delta
    bad_frame=i
   tilt_jump=maxf(tilt_jump,absf(w.cam.position.y-last_y))
  previous=w.cam.position
  last_y=w.cam.position.y
  query.transform=Transform3D(Basis.IDENTITY,previous)
  if space.intersect_shape(query,1).size():clipped+=1
  min_dist=minf(w.camera_distance,min_dist)
  if not w.officer.visible:hidden+=1
  var axis=w.cam.global_basis.z
  var head=w.officer.head.to_global(Vector3(0,.084,-.014))
  var delta_to_head=head-w.cam.global_position
  var miss=delta_to_head.slide(axis).length()
  closest=minf(miss,closest)
  if w.inspection>.89:
   min_aim=minf(miss,min_aim)
   if miss<.143:danger+=1
  if w.camera_distance<.91:limited+=1
 var ok=hidden==0 and clipped==0 and jump<.122 and danger==0
 if not ok:failed=true
 print("PASS " if ok else "FAIL ",z," ",reverse," hidden ",hidden," clipped ",clipped," limited ",limited," jump %.1fmm at %d vertical %.1fmm min arm %.2fm, %d obscured, head %.2fm targeting %.2fm"%[jump*1000,bad_frame,tilt_jump*1000,min_dist,danger,closest,min_aim])
