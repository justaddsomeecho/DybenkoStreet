extends Node3D
# Positions are local to the storefront. The same MP2 rig drives both characters.
const Rig=preload("res://officer.gd")
const Pickup=preload("res://egg_pickup.gd")
const GRIP=Pickup.GRIP
const WALK_SPEED=1.22
const TURN_SPEED=3.45
const HAND_OFFSET=.15
const AISLE_Z=-8.89
enum {COUNTER,WALK,SHELF,GRAB,RETURN,TO_WINDOW,SERVE,WAIT,BACK}
var actor=Rig.new()
var gait=Rig.Gait.new()
var rng=RandomNumberGenerator.new()
var shelves:PackedVector3Array
var target:Vector3
var window:Vector3
var visiting=false
var grabs_left=0
var greeting=AudioStreamPlayer3D.new()
var state=COUNTER
var elapsed=0.
var clock=0.
var speed=0.
var world

func prepare(stock,dispensing_window):
 world=get_parent()
 shelves=stock
 window=dispensing_window
 add_child(actor)
 actor.position=Vector3(3.1,.018,AISLE_Z)
 actor.rotation.y=PI
 actor.bind_model(preload("res://art/vrach.glb"),world.winter)
 greeting.stream=preload("res://art/vrach_greeting.wav")
 greeting.unit_size=7.
 greeting.max_distance=24.
 greeting.volume_db=-2.
 greeting.max_db=-1.
 actor.head.add_child(greeting)
 gait.reset(actor.global_position,actor.global_rotation.y)
 var shadow=preload("res://batch.gd").new(world.contact)
 shadow.shadow(Vector3(0,.01,0),1.04,.84,.74)
 shadow.finish(actor,"Contact")
 var body=StaticBody3D.new()
 var shape=CollisionShape3D.new()
 shape.shape=CapsuleShape3D.new()
 shape.shape.radius=.23
 shape.shape.height=1.78
 shape.position.y=.89
 body.add_child(shape)
 actor.add_child(body)
 animate()

func can_talk():
 if state!=WAIT or not visiting or world.opening or not world.focused:return false
 if world.egg_event_start>0. or world.pickup.active or world.kiosk.active:return false
 # Only the customer side of the 1.68 m dispensing bay, within a step of the glass.
 var offset=to_local(world.player.global_position)-window
 return absf(offset.x)<.84 and offset.z>1.17 and offset.z<=2.25

func watching():
 var p=to_local(world.player.global_position)
 if absf(p.x)>13. or absf(p.z)>12.:return false
 var cam=world.cam
 # Test the frontage from the street and the length of the counter inside.
 # Tracking only Vrach would strand him offscreen whenever he left the view.
 if p.z>.9 and cam.global_basis.z.dot(global_basis.z)<=0.:return false
 if cam.is_position_in_frustum(actor.global_position+Vector3.UP*1.35):return true
 for x in [-6.,-3.,0.,3.,6.]:
  if cam.is_position_in_frustum(to_global(Vector3(x,1.35,AISLE_Z))):return true
  if p.z>.9 and cam.is_position_in_frustum(to_global(Vector3(x,1.7,.9))):return true
 return false

func _physics_process(_dt):
 if world.opening or world.quitting:return
 var p=world.player.position
 if visiting:
  if not world.District.Pharmacy.inside(p):
   visiting=false
   grabs_left=0
   greeting.stop()
   if state in [TO_WINDOW,SERVE,WAIT]:
    speed=0.
    state=BACK
 elif world.District.Pharmacy.entered(world.previous_position,p):
  visiting=true
  grabs_left=rng.randi_range(1,2)

func _process(dt):
 if world.quitting:
  greeting.stop()
  return
 if world.opening or (not visiting and state!=BACK and not watching()):return
 actor.lighting(world.winter)
 advance(dt)

func turn_to(angle,dt):
 actor.rotation.y=wrapf(rotate_toward(actor.rotation.y,angle,TURN_SPEED*dt),-PI,PI)
 return absf(angle_difference(actor.rotation.y,angle))<.001

func walk_to(goal,dt):
 var delta=goal-actor.position
 if delta.length()<.0001:return true
 if not turn_to(atan2(-delta.x,-delta.z),dt):return false
 # Yield to Mikhail on both the shelf lane and the approach to the window.
 var player=actor.to_local(world.player.global_position)
 var blocked=absf(player.x)<.65 and player.z<0. and player.z>-.88
 speed=move_toward(speed,0. if blocked else minf(WALK_SPEED,sqrt(7.*delta.length())),dt*4.)
 var travel=speed*dt
 if blocked:travel=minf(travel,maxf(0.,-player.z-.65))
 actor.position=actor.position.move_toward(goal,travel)
 if actor.position.distance_to(goal)>.0001:return false
 speed=0.
 return true

func advance(dt):
 if dt<=0.:return
 clock+=dt
 var previous=elapsed
 elapsed+=dt
 var before=actor.global_position
 match state:
  COUNTER:
   if elapsed>=1.:
    var choices=[]
    for item in shelves:
     var distance=absf(item.x-HAND_OFFSET-actor.position.x)
     # Work towards the dispensing window once a customer enters.
     if visiting and item.x<minf(actor.position.x,window.x-3.4):continue
     if distance>1. and distance<5.2:choices.append(item)
    target=choices[rng.randi_range(0,choices.size()-1)]
    state=WALK
  WALK:
   if walk_to(Vector3(target.x-HAND_OFFSET,actor.position.y,AISLE_Z),dt):state=SHELF
  SHELF:
   if turn_to(0.,dt):
    state=GRAB
    elapsed=0.
  GRAB:
   # A reach already past contact on entry belongs to the street routine.
   if visiting and previous<Pickup.CONTACT and elapsed>=Pickup.CONTACT:
    grabs_left-=1
   if elapsed>=actor.clips["Grab_Shelf_Item"][0].length:
    state=TO_WINDOW if visiting and grabs_left==0 else RETURN
  RETURN:
   if turn_to(PI,dt):
    state=COUNTER
    elapsed=0.
  TO_WINDOW:
   if (speed==0. and absf(window.x-actor.position.x)<.1) or walk_to(Vector3(window.x,window.y,AISLE_Z),dt):
    speed=0.
    state=SERVE
  SERVE:
   if walk_to(window,dt):
    state=WAIT
    greeting.play()
  BACK:
   if walk_to(Vector3(actor.position.x,window.y,AISLE_Z),dt):state=RETURN
 gait.tick(dt,actor.global_position,actor.global_rotation.y,(actor.global_position-before)/dt)
 animate()

func animate():
 actor.sample_clip("Idle",clock,1.)
 actor.sample_clip("Walk",gait.phase/TAU,clampf(gait.speed/WALK_SPEED,0.,1.))
 actor.trunk.rotation.y+=.155*gait.turn
 if state==GRAB:reach()
 actor.plant_feet(gait.sample(actor,1.))
 actor.sync_skin()

func reach():
 var length=actor.clips["Grab_Shelf_Item"][0].length
 var weight=smoothstep(0.,.17,elapsed)*smoothstep(0.,.2,length-elapsed)
 # Blend in the crouch for the lower row, retaining the shelf hand and fingers.
 if target.y<1.3:
  actor.sample_clip("Grab_Floor_Item",elapsed/length*actor.clips["Grab_Floor_Item"][0].length,.35*weight)
 actor.sample_clip("Grab_Shelf_Item",elapsed,weight)
 var reach_weight=smoothstep(.15,.43,elapsed)*smoothstep(0.,.32,1.04-elapsed)
 var arm=actor.arms[1]
 var wrist=actor.hands[1][0]
 var axes=wrist.global_basis
 var goal=wrist.global_position.lerp(to_global(target)-axes*GRIP,reach_weight)
 actor.solve(arm[0],arm[1],wrist,goal,arm[1].global_position-arm[0].global_position)
 wrist.global_basis=axes
