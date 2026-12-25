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
 w.solid(Vector3(0,1.16,WALL-.3),Vector3(4.,2.32,.6))
 await physics_frame
 await physics_frame
 torch=w.film.props.torch
 points=torch.get_child(0).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 for angle in [0.,-.64,.56,1.23,-1.34,-1.57,-1.85,-1.07,-2.27,-.82,-1.19,-1.44,-1.68]:
  for pitch in [-.87,-.28,.17,.49]:
   for raised in [0.,1.]:sweep(angle,pitch,raised)
 w.audio.silence()
 quit(1 if failed else 0)

func sweep(angle,pitch,raised):
 var elbow=INF
 var minimum=INF
 var worst=""
 var jump=0.
 var prev=Vector3.ZERO

 for i in 83:
  var distance=.291+maxf(.0,absf(41.-i)-6.)*.025
  w.player.position=Vector3(0,0,WALL+distance)
  w.previous_position=w.player.position
  w.previous_facing=angle
  w.facing=angle
  w.yaw=angle
  w.pitch=pitch
  w.inspection=raised
  w.previous_inspection=raised
  w.gait.reset(w.player.position,angle)
  w.timer=4.+i*DT
  w._process(DT)
  if i>0:jump=maxf(jump,prev.distance_to(torch.global_position))
  prev=torch.global_position
  elbow=minf(elbow,w.officer.arms[0][1].global_position.z-WALL-.082)
  var tr=torch.global_transform
  var z=tr.origin.z-WALL
  for p in points:
   var delta=z+(tr.basis*p).z
   if delta<minimum:
    minimum=delta
    worst="%.2f"%distance
 var ok=minimum>.0 and elbow>.0 and jump<.122
 if not ok:failed=true
 print("PASS " if ok else "FAIL ","yaw %.2f pitch %.2f aim %d  rim %.1f mm at %s m  peak %.1f mm/tick  elbow %.1f mm"%
   [angle,pitch,raised,1000.*minimum,worst,jump*1000.,elbow*1000.])
