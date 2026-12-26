extends RefCounted

# The rolling shutter faces west. Its slats project past the collision box.
const SHUTTER=preload("res://district.gd").KIOSK+Vector3(-1.387,0,0)
const STANCE=SHUTTER+Vector3.LEFT*.602
const FACING=-PI/2
const DURATION_SCALE=1.3
const HITS=[10./30.,15./30.,20./30.] # Blender frame 1 is time zero.
var w
var active=false
var started=0.
var elapsed=-1.
var next_hit=0
var reply_until=0.
var duration=0.

func prepare(world):
 w=world
 duration=w.officer.clips["Knock_Door"][0].length

func available():
 if active or w.opening!=null or not w.focused or w.egg_event_start>0.:return false
 if w.timer<reply_until or w.audio.kiosk_reply.playing:return false
 var delta=SHUTTER-w.player.position
 return delta.x>0. and delta.x<=1.05 and absf(delta.z)<=.535 and absf(delta.y)<.4

func knock():
 active=true
 started=w.timer
 next_hit=0

func approach(dt):
 # Use the normal collision and foot placement path for the last half step.
 var offset=STANCE-w.player.position
 offset.y=0.
 if elapsed>=0.:return Vector3.ZERO
 if offset.length()<.002 and absf(angle_difference(w.facing,FACING))<.002:
  elapsed=0.
  return Vector3.ZERO
 return (offset/dt).limit_length(1.42)

func advance(dt):
 if elapsed>=0.:
  # The pose, impacts and return all follow the same clip time.
  elapsed+=dt/DURATION_SCALE
  while next_hit<HITS.size() and elapsed+1e-6>=HITS[next_hit]:
   w.audio.kiosk_knock.play()
   next_hit+=1
  if elapsed+1e-6>=duration:
   elapsed=-1.
   active=false
   w.audio.kiosk_reply.play()
   reply_until=w.timer+w.audio.kiosk_reply.stream.get_length()

func view_offset(yaw):
 # From directly behind, the sleeve hides the knocking hand. Ease around
 # the right shoulder and leave an already side-on camera alone.
 if not active:return 0.
 var angle=angle_difference(FACING,yaw)
 var blend=smoothstep(0.,.42,w.timer-started)*smoothstep(0.,.48,duration-elapsed)
 return blend*(.52-angle)*(1.-smoothstep(.15,.83,absf(angle)))

func pose(actor):
 # Suppress the camera-follow twist while the knuckles are against the shutter.
 var weight=smoothstep(0.,.16,elapsed)*smoothstep(0.,.26,duration-elapsed)
 actor.trunk.rotation*=1.-weight
 actor.sample_clip("Knock_Door",elapsed,weight)
 # Lift the knuckles onto the slat above the gap at latch height.
 var shoulder=actor.arms[1][0]
 shoulder.global_basis=Basis(actor.global_basis.x,.064*weight)*shoulder.global_basis
