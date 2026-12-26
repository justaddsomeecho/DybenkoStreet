extends RefCounted

# Wrist-local centre of the grip at Blender frame 20.
const GRIP=Vector3(.001,-.105,-.044)
const CONTACT=19./30.
const HOLD=26./30.
var w
var egg
var home:Transform3D
var in_hand:Basis
var stance:Vector3
var facing:float
var started:float
var active=false
var waiting=false
var elapsed=-1.
var duration:float

func prepare(world):
 w=world
 duration=w.officer.clips["Grab_Shelf_Item"][0].length

func start():
 var store=w.district.store
 var frame=store.egg_counter
 facing=frame.basis.get_euler().y
 # Line the right hand up with the nearest tray, including at the scales.
 var nearest=INF
 for candidate in store.pickup_eggs:
  var slot=frame.inverse()*candidate.global_position
  var target=frame*Vector3(slot.x-.13,0,.79)
  var distance=w.player.position.distance_squared_to(target)
  if distance<nearest:
   nearest=distance
   stance=target
   egg=candidate
 home=egg.global_transform
 started=w.timer
 active=true

func approach(dt):
 if elapsed>=0.:return Vector3.ZERO
 var offset=stance-w.player.position
 offset.y=0.
 if offset.length()<.002 and absf(angle_difference(w.facing,facing))<.002:
  elapsed=0.
  return Vector3.ZERO
 return (offset/dt).limit_length(1.42)

func advance(dt):
 if not active or elapsed<0.:return
 elapsed+=dt
 if elapsed+1e-6>=duration:
  active=false
  waiting=true

func view_blend():
 # Ease above the right sleeve for the grab, without changing player input.
 if not active:return 0.
 return smoothstep(0.,.4,w.timer-started)*smoothstep(0.,.34,duration-elapsed)

func release():
 egg.hide()
 egg=null
 elapsed=-1.

func pose(actor):
 # Hold the closed, chest-high pose until the silhouette covers the shop.
 var weight=smoothstep(0.,.16,elapsed)
 var time=minf(elapsed,HOLD)
 actor.trunk.rotation*=1.-weight
 actor.sample_clip("Grab_Shelf_Item",time,weight)
 var wrist=actor.hands[1][0]
 # Fit the authored reach to each stack height. Keep the glove orientation
 # and lift out of the cup before easing back onto the stowing arc.
 var reach=smoothstep(.12,13./30.,elapsed)*smoothstep(0.,.32,1.08-elapsed)
 if reach>0.:
  var axes=wrist.global_basis
  var lift=smoothstep(CONTACT,.77,elapsed)
  var point=home.origin+actor.global_basis*Vector3(0,.055,.05)*lift
  var goal=wrist.global_position.lerp(point-axes*GRIP,reach)
  actor.trunk.rotation+=Vector3(-.41,.10,0)*reach
  var arm=actor.arms[1]
  var pole=arm[1].global_position-arm[0].global_position
  actor.solve(arm[0],arm[1],wrist,goal,pole.lerp(actor.global_basis*Vector3(.48,-1.,.1),reach))
  wrist.global_basis=axes
  if elapsed<CONTACT:in_hand=axes.inverse()*home.basis
 if elapsed>=CONTACT:
  egg.global_transform=Transform3D(wrist.global_basis*in_hand,wrist.to_global(GRIP))
