extends SceneTree
# Exercise the gameplay rig on the rendered terrain, not just a flat floor.
const Gait=preload("res://locomotion.gd")
const DT=1./60.
var w
var failed=false
var profiles=[[],[]]
func _initialize():call_deferred("exercise")

func exercise():
 w=load("res://street.tscn").instantiate()
 root.add_child(w)
 w.set_process(false)
 w.set_physics_process(false)
 w.begin_play(true)
 await physics_frame
 await physics_frame
 var officer=w.officer
 var rig=officer
 var vertices=rig.shoes.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 for p in vertices:
  if p.y>.026:continue
  var side=0 if p.x>0 else 1
  var ankle=rig.skeleton.find_bone(rig.legs[side][2].name)
  profiles[side].append(rig.FACING*(p-rig.skeleton.get_bone_global_rest(ankle).origin))
 for point in [[.838,17.,.007],[.794,-12.,.0025],[5.68,41.56,.011],[10.41,41.54,.009],
   [13.9,41.54,.037],[15.3,41.54,.023],[-3.16,20.56,.0315],[0.,22.3,0.]]:
  var h=w.district.floor_height(Vector3(point[0],0,point[1]))
  if absf(h-point[2])>.001:
   print("FAIL terrain ",point," height ",h)
   failed=true
 for route in [["rails",-2.99,3.1,13.],["cover",2.98,4.7,-23.13],
   ["apron",4.64,8.13,41.54],["threshold",12.,16.8,41.54],["exit",15.6,12.7,41.54],
   ["kerb",4.5,7.44,7.3],["bank",7.31,4.25,8.44],["ridge",-4.14,-7.53,31.78]]:
  cross_street(route)
 w.audio.silence()
 quit(1 if failed else 0)

func cross_street(route):
 var gait=Gait.new()
 gait.ground=w.district.floor_height
 var p=Vector3(route[1],0,route[3])
 var to=Vector3(route[2],0,route[3])
 var sign_dir=signf(to.x-p.x)
 var yaw=-sign_dir*PI/2.
 var root_y=gait.terrain(p,yaw).y
 gait.reset(p,yaw)
 var reach=0.
 var gap=0.
 var low=INF
 var high=-INF
 var jump=0.
 var end=ceili(p.distance_to(to)/1.94/DT)
 for i in end+80:
  var velocity=Vector3.RIGHT*sign_dir*1.94 if i<end else Vector3.ZERO
  p+=velocity*DT
  gait.tick(DT,p,yaw,velocity)
  var level=gait.anchor[gait.support].y
  var previous=root_y
  root_y=gait.body_y
  jump=maxf(jump,absf(root_y-previous))
  var actor=w.officer
  w.player.position=p
  actor.rotation.y=yaw
  actor.position=Vector3.UP*root_y
  actor.pose(gait.phase,minf(1.,gait.speed/1.94),i*DT,Vector3.FORWARD,gait.sample(actor,1.))
  var foot=gait.support
  var shoe=actor.legs[foot][2].global_transform
  reach=maxf(reach,shoe.origin.distance_to(gait.ankles[foot].origin))
  # Compare the exported sole to the planted level on every physics tick.
  var bottom=INF
  for sole in profiles[foot]:bottom=minf(bottom,(shoe*sole).y)
  gap=maxf(gap,absf(bottom-level-(Gait.SOLE-Gait.DROP)))
  high=maxf(high,level)
  low=minf(low,level)
 var ok=gap<.002 and reach<.002 and jump<.045 and not gait.active
 if not ok:failed=true
 print("PASS " if ok else "FAIL ",route[0]," contact %.2f mm, reach %.2f mm, rise %.2f mm, height range %.2f mm"%
  [gap*1000.,reach*1000.,jump*1000.,(high-low)*1000.])
