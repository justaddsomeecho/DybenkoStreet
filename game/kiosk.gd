extends Label

# The rolling shutter faces west. Its slats project past the collision box.
const SHUTTER=preload("res://district.gd").KIOSK+Vector3(-1.387,0,0)
const STANCE=SHUTTER+Vector3.LEFT*.602
const FACING=-PI/2
const HITS=[10./30.,15./30.,20./30.] # Blender frame 1 is time zero.
var w
var active=false
var started=0.
var elapsed=-1.
var next_hit=0
var reply_until=0.
var duration=0.
var controller=false

func prepare(world):
 w=world
 duration=w.officer.clips["Knock_Door"][0].length
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
 grow_horizontal=Control.GROW_DIRECTION_BOTH
 position.y-=104
 var panel=StyleBoxFlat.new()
 panel.bg_color=Color("#101619e8")
 panel.border_color=Color("#d6b071")
 panel.border_width_left=3
 panel.set_content_margin_all(10.)
 panel.content_margin_left=19.
 panel.content_margin_right=19.
 add_theme_stylebox_override("normal",panel)
 add_theme_color_override("font_color",Color("#fff1d2"))
 add_theme_font_size_override("font_size",19)
 controller=w.pad>=0
 hide()

func available():
 if active or w.opening!=null or not w.focused or w.egg_event_start>0.:return false
 if w.timer<reply_until or w.audio.kiosk_reply.playing:return false
 var delta=SHUTTER-w.player.position
 return delta.x>0. and delta.x<=1.05 and absf(delta.z)<=.535 and absf(delta.y)<.4

func handle(e):
 var pressed=false
 if e is InputEventKey and e.pressed and not e.echo:
  controller=false
  pressed=e.physical_keycode==KEY_F or e.keycode==KEY_F
 elif e is InputEventJoypadButton and e.pressed:
  controller=true
  pressed=e.button_index==JOY_BUTTON_A
 elif e is InputEventJoypadMotion and absf(e.axis_value)>w.STICK_DEADZONE:
  controller=true
 elif e is InputEventMouseButton or e is InputEventMouseMotion:
  controller=false
 if not pressed or not available():return
 active=true
 started=w.timer
 next_hit=0
 hide()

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
  elapsed+=dt
  while next_hit<HITS.size() and elapsed+1e-6>=HITS[next_hit]:
   w.audio.kiosk_knock.play()
   next_hit+=1
  if elapsed+1e-6>=duration:
   elapsed=-1.
   active=false
   w.audio.kiosk_reply.play()
   reply_until=w.timer+w.audio.kiosk_reply.stream.get_length()
 visible=available() and not w.exit_prompt.visible
 if visible:text="Press  [ A ]  to knock" if controller else "Press  [ F ]  to knock"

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
