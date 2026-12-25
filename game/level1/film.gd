extends RefCounted
const DURATION=39.
const FRAMES=int(DURATION*24)
const DOOR=Vector3(-14.23,0,39.2)
const BED=Vector3(-12.72,.839,39.20)
const CAR=Vector3(4.21,0,24.2)
var w
var props=preload("props.gd").new()
var exposure=1.0
var focus=10.0
var iris=0.0
var key=Vector3.ZERO
var tint=Vector3.ZERO
func bed(p):
 return BED+p.rotated(Vector3.UP,PI/2)
func car(p):
 return CAR+p.rotated(Vector3.UP,-.116)
func prepare(world):
 w=world
 clearance.shape=SphereShape3D.new()
 clearance.shape.radius=.087
 clearance.collision_mask=5
 props.build(w)
 props.stretcher.position=BED
 props.stretcher.rotation.y=PI/2
 # Long side parallel to the pavement. Keep the existing doorway solid.
 w.solid(BED+Vector3.DOWN*.269,Vector3(.66,1.14,2.29))
 w.winter.set_shader_parameter("cot",BED)
 props.exhibit.transform=props.stretcher.transform*Transform3D(Basis.from_euler(Vector3( .435,0,-.069)),Vector3(-.29,.25,.106))*Transform3D(Basis.from_euler(Vector3(0,.18,-.21)),Vector3(-.072,.017,0))
 props.dictaphone.position=car(Vector3(-.173,.909,1.76))
 props.dictaphone.rotation.y=.035
 props.folder.position=car(Vector3(.09,.92,1.78))
 props.folder.rotation.y=-.116
 props.notebook.position=car(Vector3(.09,.909,1.837))
 props.notebook.rotation.y=-.116
 props.cover.position=car(Vector3(.09,.909,1.966))
 props.cover.rotation.y=-.116
 var m=ShaderMaterial.new()
 m.shader=preload("res://footprint.gdshader")
 m.set_shader_parameter("field",preload("res://art/noise.png"))
 for i in range(24):
  var b=preload("res://batch.gd").new(m)
  b.quad(Vector3.ZERO,Vector3(.081,0,0),Vector3(0,0,-.175),Color.WHITE)
  var mark=b.finish(w,"Footprint")
  mark.hide()
  markers.append(mark)

var gaze=Vector2.ZERO
var last_gaze=Vector2.ZERO
var beam=Vector3.ZERO
var light_origin=Vector3.ZERO
var beam_strength=0.
var actor
var steps=[]
var markers=[]
var laststep=-1

func ramp(t,a,b):
 return smoothstep(a,b,t)
func pan(t,a,b):
 var v=clampf((t-a)/(b-a),0.,1.)
 return v*.54+smoothstep(0.,1.,v)*.46

func lens(eye,point,angle,depth_of_field=0.,subject=null):
 w.cam.position=eye
 w.cam.look_at(point,Vector3.UP)
 w.cam.fov=angle
 focus=eye.distance_to(subject if subject!=null else point)
 iris=depth_of_field

func flashlight(palm,target,wall,point,focus):
 beam=(target-palm).normalized()
 var frame=Transform3D(Basis.looking_at(beam,actor.global_basis.x.cross(beam)),palm)
 props.torch.global_transform=actor.hold_light(frame,wall,point,focus)
 beam=-props.torch.global_basis.z
 light_origin=props.torch.to_global(Vector3(0,0,-.145))

# Match the last inspection pose even when the introduction is skipped.
# Keep the flashlight in the same hand as control passes to the player.
var inspection_goal
var last_grip
var last_beam
var last_head
var last_trunk
var tucked=0.
var brush=0.
var clearance=PhysicsShapeQueryParameters3D.new()
func handoff():
 direct(DURATION)
 # Reuse the pre-IK target. The torch already includes the reach correction.
 last_grip=actor.to_local(inspection_goal)
 last_beam=actor.global_basis.inverse()*beam
 last_gaze=gaze
 last_head=actor.head.rotation
 last_trunk=actor.trunk.rotation
 w.winter.set_shader_parameter("key_tint",Vector3.ZERO)

func extension_limit(end):
 # Probe the entire line from the chest out to the glove or lamp, with
 # enough lead to tuck the elbow before the reflector reaches a surface.
 var origin=actor.global_position
 origin.y=end.y
 var delta=end-origin
 clearance.transform=Transform3D(Basis.IDENTITY,origin)
 clearance.motion=delta+delta.normalized()*.183
 var space=w.get_world_3d().direct_space_state
 var allowed=space.cast_motion(clearance)[0]
 return clampf((1.-allowed)*1.54,0.,1.)

func shoulder_room():
 # Check the wall to the left even when the light points along it. Tuck
 # the elbow and lean away without changing the walking or aiming direction.
 clearance.transform=Transform3D(Basis.IDENTITY,actor.to_global(Vector3(0,1.26,0)))
 clearance.motion=actor.global_basis*Vector3(-.632,0,-.117)
 var allowed=w.get_world_3d().direct_space_state.cast_motion(clearance)[0]
 return 1.-smoothstep(.413,1.,allowed)

func carry(t,motion,phase=0.,turn_lag=0.,attention=Vector2(0.,-.119),raised=0.,point=Vector3.ZERO,brisk=0.,drive=0.,dt=0.):
 var blend=smoothstep(0.,.85,t)
 # A short glance starts on a blink. The head leads the torso into a
 # turn while the lamp trails it. Keep a focused gaze during inspection.
 var cycle=fposmod(t+DURATION,31.7)
 var scan=(ramp(cycle,5.48,5.89)-ramp(cycle,6.53,7.44))*.189
 scan-=(ramp(cycle,14.61,15.03)-ramp(cycle,16.02,16.66))*.23
 scan+=(ramp(cycle,22.64,23.13)-ramp(cycle,24.3,25.19))*.167
 var relaxed=1.-raised
 var glance=scan*relaxed*(1.-motion)
 var watch=Vector2(-.049*attention.x+.41*turn_lag-.14*glance,-.168*attention.y)
 watch+=Vector2(.009,-.017)*(ramp(cycle,7.51,7.59)-ramp(cycle,7.93,8.06))*relaxed
 gaze=last_gaze.lerp(watch,blend)
 actor.head.rotation.y=attention.x*.69-actor.trunk.rotation.y*.56+glance-1.21*turn_lag+.034*sin(t*1.37)
 actor.head.rotation.x+=.48*attention.y+.021*drive-.12*absf(glance)
 actor.trunk.rotation.y+=.24*attention.x-.105*raised+.21*glance
 actor.trunk.rotation.x-=.056*raised
 actor.arms[1][1].rotation.x+=.26*raised
 actor.head.rotation=last_head.lerp(actor.head.rotation,blend)
 actor.trunk.rotation=last_trunk.lerp(actor.trunk.rotation,blend)
 # Rest the elbow low against the coat. As he steps out, bring the light
 # in towards the ribs and let the forearm absorb the shoulder motion.
 var local_grip=Vector3(-.251-.089*attention.x,1.091+.14*attention.y,-.381)
 # Follow a rightward sweep across the chest with the whole left arm.
 local_grip.x+=.11*smoothstep(.04,.79,-attention.x)
 local_grip+=Vector3(.035*brisk,.069*motion+.067*brisk+.026*drive,.028*brisk-.028*drive)*relaxed
 local_grip+=Vector3(.061,.296,-.117)*raised
 local_grip+=Vector3(.007*sin(.94*t),.009*sin(t*2.7-.41),.007*sin(t*1.74))*(1.-.78*raised)
 local_grip+=(1.-.78*raised)*motion*Vector3(.023*sin(phase-.4),-.021*cos(2.*phase-.65),.027*cos(phase-.61))
 local_grip=local_grip.rotated(Vector3.UP,turn_lag*.78)
 if dt>0.:
  brush=maxf(shoulder_room(),move_toward(brush,0.,dt*3.58))
  var lean=brush*blend
  actor.trunk.rotation.z-=.151*lean
  actor.head.rotation.z+=.123*lean
  actor.trunk.position.x+=.080*lean
  local_grip.x+=.109*lean
 var palm=actor.to_global(last_grip.lerp(local_grip,blend))
 # Let the beam settle 120 ms after the arm, keeping the glove rigid on the light.
 var aim=Vector3(.126-.027*motion*sin(phase-.82),-.062-.029*motion*cos(2.*phase-1.26),-1.)
 aim.y+=.008*sin(t*2.7-.86)-.032*drive
 aim=aim.rotated(Vector3.RIGHT,attention.y).rotated(Vector3.UP,attention.x*.88)
 var along=last_beam.lerp(aim.rotated(Vector3.UP,turn_lag),smoothstep(0.,.97,t))
 var direction=actor.global_basis*along
 if raised>0.:
  direction=direction.lerp((point-palm).normalized(),raised*blend)
 if dt>0.:
  var limit=maxf(extension_limit(palm),extension_limit(palm+direction.normalized()*.15))
  tucked=maxf(limit,move_toward(tucked,0.,dt*3.46))
  if tucked>.0:
   var amount=tucked*blend
   var close=actor.to_global(Vector3(-.192+.091*brush,1.019+.061*raised,-.137))
   actor.trunk.rotation.y+=.16*amount
   palm=palm.lerp(close,amount)
   var lowered=actor.global_basis*Vector3(.165,-.985,.045).normalized()
   direction=direction.normalized().slerp(lowered,amount)
 var wall=maxf(tucked,brush)*blend
 if w.kiosk.elapsed>=0.:w.kiosk.pose(actor)
 flashlight(palm,palm+direction,wall,point,raised*blend*(1.-wall))
 props.torch.visible=actor.visible
 beam_strength=lerpf(.425,(4.6+3.8*raised)*(1.-.68*tucked),blend)
 actor.expression(gaze,w.eyelids(t+DURATION),expression(t+DURATION,raised))
 actor.sync_skin()

func briefing(t):
 var grab=ramp(t,5.48,6.35)
 var lift=ramp(t,6.51,7.99)
 var look=ramp(t,9.52,10.96)
 var lower=ramp(t,10.37,11.93)
 var bend=.105+.58*grab-.68*lift+.014*sin(t*2.35)
 w.player.position=car(Vector3(.09,.005,2.52))
 actor.rotation.y=-.116
 actor.pose(0.,0.,t)
 var f=props.folder
 var p=Vector3(.09+.017*lift*sin(t*2.),.977+.341*lift-.128*lower,1.966+.129*lift+.063*lower)
 p.y+=lift*.006*sin(t*3.1)
 f.position=car(p)
 f.rotation=Vector3(.68*lift-.17*lower,-.116+.09*lift*sin(t*1.5),-.062*lift+.032*lift*sin(t*2.))
 props.cover.visible=lift<.19
 actor.hold_file(t,f.global_transform,grab,bend)
 actor.head.rotation+=Vector3(-.357*(1.-grab)+.04*sin(t*3.)+.39*look,.056*sin(t*2.7)+.63*look,.025*sin(t*1.6))
 var pulse=pow(.5+.5*cos(t*4.86),6.)
 key=car(Vector3(-.53,1.92,1.58))
 tint=Vector3(.55,.41,.275)+Vector3(.43,.17,.029)*pulse
 if t<4.25:
  var u=pan(t,0.,4.25)
  lens(Vector3(1.34+.85*u,.52+1.12*u,36.98-4.45*u),Vector3(2.18+.8*u,1.43-.13*u,23.36),39.-3.*u,5.,actor.global_position)
  exposure=1.09
 elif t<8.25:
  var u=pan(t,4.25,8.25)
  var track=ramp(t,6.45,8.18)
  var eye=car(Vector3(-.175+.165*u-.186*track,1.405+.11*u+.024*track,2.104+.045*u+.2*track))
  var target=f.position+Vector3(-.087+.08*u,.007,-.048+.036*u)
  lens(eye,target,34.-4.*u+12.*track,6.,f.position)
  exposure=.78
  tint*=.34
 else:
  var u=pan(t,8.25,11.75)
  var eye=car(Vector3(-.779+.39*u,1.47+.154*u,1.37+.079*u))
  var face=actor.head.global_position
  var target=face+Vector3(.16-.091*u,-.047+.097*u,-.078)
  lens(eye,target,30.-10.*u,15.,face+actor.global_basis*Vector3(0,.03,-.103))
  exposure=1.04
  key=car(Vector3(-.72,1.72,2.15))
  tint=Vector3(.66,.421,.217)+Vector3(.63,.105,.032)*pulse

func walk(t):
 # A cut takes us across the tracks. The stride length matches the rig.
 var u=pan(t,11.75,15.5)
 var v=clampf((t-11.75)/3.75,0.,1.)
 var distance=5.72*v
 var dir=Vector3(-.043,0,.999).normalized()
 w.player.position=Vector3(-8.99,.012,31.43)+dir*distance
 actor.rotation.y=atan2(-dir.x,-dir.z)
 actor.pose(1.+distance*PI/.63,1.,t)
 actor.head.rotation.y-=.68*ramp(t,13.66,15.5)
 var p=w.player.position
 var eye=p+Vector3(2.516-.502*u,1.03+.637*u+.013*sin(distance*TAU/.63),1.59-.675*u)
 lens(eye,p+Vector3(0,1.019+.378*u,.49),45.-17.*u,9.,p+Vector3(0,1.41,0))
 key=p+Vector3(.81,1.97,.64)
 tint=Vector3(1.102,1.364,1.295)
 exposure=1.18
 step(1.+distance*PI/.63)

func step(phase):
 var index=floori((phase+.39)/PI)
 if index==laststep or steps.size()>=markers.size():return
 laststep=index
 var foot=actor.to_global(Vector3(.113*(1 if index%2 else -1),.006,-.255))
 if w.district.snow_edge(foot)<=.22:return
 foot.y=.016
 var mark=markers[steps.size()]
 mark.position=foot
 mark.rotation.y=actor.rotation.y-.09*(1 if index%2 else -1)
 mark.visible=true
 steps.append(foot)

func inspection(t):
 var u=clampf((t-15.5)/2.75,0.,1.)
 var damp=ramp(t,17.45,18.19)
 var d=3.09*(u-.14*pow(u,7.))
 var end=3.09*.86
 var dir=Vector3(-.911,0,.412).normalized()
 w.player.position=bed(Vector3(.09,-.827,1.592))+(d-end)*dir
 actor.rotation.y=1.995-.201*damp
 actor.pose(.68+d*PI/.63,1.-damp,t)
 step(.68+d*PI/.63)
 var lean=ramp(t,18.56,20.87)-.72*ramp(t,25.49,26.63)+.4*ramp(t,27.2,28.83)-.67*ramp(t,31.49,32.87)
 var mid=ramp(t,26.69,28.94)-ramp(t,32.83,35.9)
 var up=ramp(t,35.81,37.66)
 var nose=ramp(t,25.96,26.48)-ramp(t,26.95,27.98)
 actor.trunk.rotation.x-=.081*damp+.32*lean-.12*nose
 actor.trunk.rotation.y+=.113*damp-.34*mid
 actor.head.rotation=Vector3(-.136-.193*damp+.052*lean+.055*sin(t*1.76)+.301*up+.21*nose,.025*sin(t*2.8)+.072*damp-.146*mid+.48*nose-.225*up,.036*sin(1.61*t)-.096*nose)
 # Pause on the pocket, recoil from the smell, then check the doorway.
 var study=ramp(t,22.07,22.42)-ramp(t,24.26,24.91)
 var glance=ramp(t,32.46,32.95)-ramp(t,33.83,34.69)
 actor.head.rotation+=Vector3(-.061*study+.069*glance,-.21*glance,.082*study+.048*glance)
 actor.trunk.rotation.y-=.059*(ramp(t,32.72,33.38)-ramp(t,34.05,35.04))
 var light=ramp(t,17.84,19.41)
 var pt=Vector3(-.289,.247,-.12).lerp(Vector3(-.36,.27,.11),ramp(t,20.98,22.64))
 pt=pt.lerp(Vector3(.148,.173,.06),mid)
 pt+=Vector3(.061*sin(t*1.83),.016*sin(t*2.16),.027*cos(t*2.094))
 pt.y-=up*.79
 # Carry the wrist across with the beam when he examines the far pocket.
 var goal=actor.to_global(Vector3(-.226+.045*cos(t*1.49)+.161*mid,
  1.166+.048*sin(t*1.16)+.134*light-.114*up,-.492-.102*lean+.11*up))
 inspection_goal=goal
 var palm=actor.hands[0][0].global_position.lerp(goal,light)
 flashlight(palm,bed(pt).lerp(palm+Vector3(.1,-1.,0),1.-light),0.,bed(pt),light*(1.-up))
 beam_strength=ramp(t,18.48,18.56)*.425
 var face=actor.head.global_position+actor.head.global_basis*Vector3(0,.032,-.098)
 key=bed(Vector3(-.61,1.15,.88))
 tint=Vector3(.257,.354,.459)
 exposure=1.
 if t<18.75:
  var v=pan(t,15.5,18.75)
  var eye=bed(Vector3(.68-2.31*v,1.052+.107*v,5.72-3.04*v))
  var target=bed(Vector3(.43-.7*v,.57-.24*v,.966-.63*v))
  lens(eye,target,39.-5.5*v,4.,bed(Vector3(0,.32,0)))
 elif t<19.92:
  var v=pan(t,18.75,19.92)
  var eye=bed(Vector3(-.497+.21*v,1.31-.04*v,1.366))
  var target=bed(Vector3(-.084+.044*v,.128,0.))
  lens(eye,target,35.-2.*v,6.,bed(Vector3(-.25,.25,0.)))
  exposure=.92
 elif t<21.5:
  var v=pan(t,19.92,21.5)
  var eye=bed(Vector3(-.295+.045*v,.68-.073*v,.027+.012*v))
  var target=bed(Vector3(-.313+.039*v,.253,-.081-.018*v))
  lens(eye,target,29.-5.*v,4.,bed(Vector3(-.289,.258,-.101)))
  exposure=.814
 elif t<25.75:
  var v=pan(t,21.5,25.75)
  var egg=props.exhibit.global_position
  var eye=bed(Vector3(-.544+.14*v,.483-.084*v,.351-.104*v))
  var target=egg+Vector3(-.016+.018*v,-.014+.014*v,-.044+.053*v)
  lens(eye,target,29.-8.*v,2.6,egg)
  focus+=.065*(1.-ramp(t,21.52,22.62))
  exposure=.817
 elif t<28.5:
  var v=pan(t,25.75,28.5)
  var eye=bed(Vector3(-.886+.269*v,.395+.087*v,.426-.185*v))
  var target=bed(Vector3(-.104,.711+.031*v,1.312))
  lens(eye,target,31.-4.*v,14.,face)
  key=bed(Vector3(-.85,.89,1.24))
  tint=Vector3(.24,.63,.54)
 elif t<31.75:
  var v=pan(t,28.5,31.75)
  var eye=bed(Vector3(.623-.296*v,.562+.207*v,.694+.032*v))
  var target=bed(Vector3(.224-.057*v,.121,.133-.046*v))
  lens(eye,target,35.-5.*v,5.,target)
  exposure=.993
  key=bed(Vector3(.312,.574,.676))
  tint=Vector3(.314,.361,.438)
 elif t<35.5:
  var v=pan(t,31.75,35.5)
  var eye=bed(Vector3(.921-.25*v,.46+.119*v,.52-.17*v))
  # Push in as he pauses over the evidence, keeping focus on the eyes.
  var target=bed(Vector3(.109,.719+.113*v,1.246)).lerp(face,ramp(t,31.75,34.96)*.88)
  lens(eye,target,30.-14.*v,16.,face)
  tint=Vector3(.24,.71,.58)
  key=bed(Vector3(.854,.97,1.22))
 else:
  var v=pan(t,35.5,DURATION)
  var eye=bed(Vector3(-.545-.331*v,.362+.166*v,-.159-.218*v))
  var target=props.exhibit.global_position.lerp(face,ramp(t,36.03,38.2))
  target+=Vector3(.02,-.036*v,.025*v)
  lens(eye,target,31.-7.*v,7.,face)
  focus=lerpf(eye.distance_to(props.exhibit.global_position),eye.distance_to(face),ramp(t,36.19,37.57))
  tint=Vector3(.36,.5,.75)

func focus_eyes(t):
 # Offsets are fractions of the iris patch width and height. Look across
 # the file in short fixations, then find the doorway ahead of the chin.
 if t<11.75:
  var read=ramp(t,5.47,6.42)-ramp(t,9.33,9.57)
  var line= -.031+.03*ramp(t,7.56,7.63)+.037*ramp(t,7.92,8.)-.069*ramp(t,8.26,8.34)
  line+=.042*ramp(t,8.74,8.81)
  return read*Vector2(line,.135)+Vector2(-.057,-.07)*(ramp(t,9.33,9.46)-ramp(t,9.99,10.96))
 if t<15.5:return Vector2(.055,-.023)*(ramp(t,13.43,13.56)-ramp(t,14.,15.42))
 var study=ramp(t,17.4,18.3)-ramp(t,25.79,26.01)
 var glance=ramp(t,25.81,25.96)-ramp(t,26.33,26.87)
 var look=ramp(t,32.26,32.43)-ramp(t,32.88,33.42)
 var lift=ramp(t,35.65,35.8)-ramp(t,36.16,37.71)
 return Vector2(.016,.117)*study+Vector2(-.048,-.061)*glance+Vector2(.045,-.06)*look+Vector2(.041,-.131)*lift

func expression(t,raised=0.):
 # The memo is a voice-over. Small asymmetrical changes of the brow
 # and a closed-mouth lip press follow his attention, without speech.
 if t<15.5:
  var read=ramp(t,6.51,7.44)-ramp(t,9.21,9.49)
  var notice=ramp(t,9.32,9.63)-ramp(t,9.94,10.66)
  var intent=ramp(t,10.31,11.02)-ramp(t,13.54,14.18)
  var lips=ramp(t,8.48,9.06)-ramp(t,9.44,10.01)
  return Vector3(-.41*read+.93*notice-.46*intent,-.32*read+.54*notice-.33*intent,.8*lips+.37*intent)
 if t<DURATION:
  var recoil=ramp(t,25.64,26.04)-ramp(t,27.14,27.84)
  var consider=ramp(t,32.31,32.89)-ramp(t,33.67,34.49)
  var question=ramp(t,36.73,37.61)-ramp(t,38.17,38.97)
  var lips=ramp(t,32.86,33.21)-ramp(t,33.9,34.53)
  return Vector3(-.52*recoil+.62*consider-.68*question,-.26*recoil-.32*consider+.78*question,
    recoil*.94+.88*lips+.46*question)
 var cycle=fposmod(t,31.7)
 var scan=ramp(cycle,14.61,14.92)-ramp(cycle,15.46,15.89)
 var ease=ramp(t,DURATION,DURATION+.77)
 return Vector3(.21*scan-.38*raised,.34*scan-.49*raised,.18*(.5+.5*cos(t*1.58))+.42*raised)*ease

func direct(t):
 gaze=focus_eyes(t)
 actor=w.officer
 props.folder.visible=t<11.75
 props.cover.visible=false
 props.torch.visible=t>=15.5
 if t<11.75:briefing(t)
 elif t<15.5:walk(t)
 else:inspection(t)
 actor.expression(gaze,w.eyelids(t),expression(t))
 actor.sync_skin()

# Perspective from the local key light. Only added objects and the actor cast
# into this map. The original street shadow atlas still supplies the rest.
func shadow_view(t):
 var source=Vector3(3.94,7.8,30.)
 var target=car(Vector3(0,1.1,2.1))
 var f=4.6
 if t>=15.5:
  source=DOOR+Vector3(.51,2.4,0)
  target=BED
  f=1.145
 elif t>=11.75:
  source=key
  target=actor.global_position+Vector3.UP*.86
  f=1.22
 var view=Transform3D(Basis.looking_at(target-source,Vector3.UP),source)
 return view.affine_inverse().scaled(Vector3(f,f,-1.))
