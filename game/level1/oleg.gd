extends RefCounted
# Oleg's recollection uses the opening's clock, camera and subtitle pass.
const MIX=preload("res://level1/oleg.wav")
const CAPTIONS="res://level1/oleg.json"
const DURATION=49.
const PERIOD=.8
const Room=preload("res://level1/oleg_room.gd")
var room=Room.new()
var w
var actor
var home:Transform3D
var camera_home:Transform3D
var camera_fov
var torch_visible
var pockets=[]
var exposure=1.
var focus=1.
var iris=0.
var key=Vector3.ZERO
var tint=Vector3.ZERO

func prepare(world):
 w=world
 actor=w.vrach.actor
 home=actor.global_transform
 camera_home=w.cam.transform
 camera_fov=w.cam.fov
 torch_visible=w.film.props.torch.visible
 w.vrach.greeting.stop()
 for sound in [w.audio.wind,w.audio.motor,w.audio.hum,w.audio.bell]:sound.stream_paused=true
 w.officer.hide()
 w.film.props.torch.hide()
 for mat in [w.winter,w.glazing]:mat.set_shader_parameter("torch_beam",Vector3.ZERO)
 w.set_level_light(w.VISION_LIGHT)
 for label in ["14 *","15 *"]:
  var mesh=actor.model.find_child(label,true,false)
  for i in mesh.mesh.get_surface_count():
   var mat=mesh.get_active_material(i)
   if mat is ShaderMaterial and not mat in pockets:pockets.append(mat)
 w.add_child(room)
 room.build(w)

func restore():
 for mat in pockets:mat.set_shader_parameter("pocket_load",0.)
 for sound in [w.audio.wind,w.audio.motor,w.audio.hum,w.audio.bell]:sound.stream_paused=false
 w.torch_shadows.release_branch(w.vrach)
 w.vrach.queue_free()
 w.vrach=null
 w.cam.transform=camera_home
 w.cam.fov=camera_fov
 w.officer.show()
 w.film.props.torch.visible=torch_visible
 room.hide()
 room.queue_free()
 w.winter.set_shader_parameter("key_tint",Vector3.ZERO)
 w.start_heartbeat()
 w.update_effects(w.film.DURATION+w.timer,w.inspection)
 w.interaction.refresh()

func shot(eye,point,angle,aperture=2.):
 w.cam.global_position=room.position+eye
 w.cam.look_at(room.position+point)
 w.cam.fov=angle
 focus=eye.distance_to(point)
 iris=aperture

func reach(target,weight):
 var arm=actor.arms[1]
 var wrist=actor.hands[1][0]
 var axes=wrist.global_basis
 var goal=wrist.global_position.lerp(actor.to_global(target),weight)
 actor.solve(arm[0],arm[1],wrist,goal,actor.global_basis*Vector3(.58,-.64,.36))
 wrist.global_basis=axes

static func pulse(age):
 return exp(-maxf(0.,age)*9.)*smoothstep(-.045,0.,age)

static func double_beat(age):
 return pulse(age)+.57*pulse(age-.172)

func direct(t):
 var beat=0.
 # The recording drops out after the eighteenth double beat.
 if t>=20. and t<34.6:
  var age=t-20.-minf(17.,floor((t-19.96)/PERIOD))*PERIOD
  beat=double_beat(age)
 room.visible=t>=3.52
 room.show_time(t,beat)
 room.leak.visible=t>=3.52 and t<8.8
 w.lens.material.set_shader_parameter("time",t)
 w.winter.set_shader_parameter("time",t)
 exposure=1.36
 tint=Vector3(.92,1.35,.93)
 key=room.position+Vector3(-.5,1.75,-.64)
 actor.global_transform=Transform3D(Basis.IDENTITY,room.position)
 actor.pose(0.,0.,t)
 var load_amount=0.
 if t<3.52:
  actor.global_transform=home
  actor.head.rotation.y+=.13*(1.-smoothstep(.6,1.6,t))
  key=actor.to_global(Vector3(-.48,1.83,-.52))
  shot(room.to_local(actor.to_global(Vector3(.08,1.57,-.9+.052*t))),room.to_local(actor.to_global(Vector3(.101,1.565,-.048))),30.,3.)
 elif t<8.8:
  var lift=smoothstep(3.9,5.6,t)
  reach(Vector3(.202+.073*lift,1.12+.16*lift,-.164-.082*lift),1.)
  room.leak.global_transform=actor.global_transform
  key=room.position+Vector3(.35,1.25,-.46)
  shot(Vector3(.52-.158*lift,1.23,-.392),Vector3(.173,.992,-.09),31.,.84)
 elif t<12.:
  actor.global_position.z-=.32
  actor.trunk.rotation.x-=.22+.153*smoothstep(9.,11.9,t)
  actor.head.rotation.x-=.44
  reach(Vector3(.187,1.235,-.408),1.)
  key=room.position+Vector3(-.32,1.48,-.98)
  shot(Vector3(-.76,1.31+.048*(t-8.8),-1.026),Vector3(0,1.338+.041*(t-8.8),-.674),37.,3.)
 elif t<16.65:
  shot(Vector3(0,1.6,-1.23),Vector3(0,1.6,-2.),54.,0.)
 elif t<20.:
  actor.head.rotation.x-=.28*(1.-smoothstep(16.65,18.,t))
  shot(Vector3(.136,1.69,-.487+.048*(t-16.65)),Vector3(.007,1.679,-.085),21.,.55)
  exposure*=1.-smoothstep(19.45,19.96,t)
 elif t<Room.BURST:
  investigate(t,beat)
 elif t<39.8:
  recoil(t-Room.BURST)
 elif t<44.:
  var step=(t-39.8)/.298
  var run=1.-smoothstep(42.97,44.,t)
  var z=1.38+1.57*(t-39.8)-.76*pow(maxf(0.,t-42.97),2.)
  actor.global_transform=Transform3D(Basis(Vector3.UP,PI),room.position+Vector3(0,0,z))
  actor.pose(step*PI,run,t,Vector3.FORWARD,[],0.,1.)
  key=room.position+Vector3(.55,2.16,z-.35)
  var shake=Vector3(.046*sin(step*PI),.032*cos(step*TAU),0)*run
  shot(Vector3(.21,1.45,z-1.83)+shake,Vector3(0,1.24,z),46.)
 else:
  actor.global_transform=Transform3D(Basis(Vector3.UP,PI),room.position+Vector3(0,0,7.17))
  var dread=smoothstep(44.,48.15,t)
  var thump=pulse(t-44.8)+pulse(t-46.6)+pulse(t-48.05)
  load_amount=.83*dread+.3*thump
  actor.head.rotation.x-=.55*dread
  reach(Vector3(.35,1.135,-.18),.91)
  key=actor.to_global(Vector3(.27,.96,-.38))
  tint*=.64+1.48*thump
  shot(room.to_local(actor.to_global(Vector3(.729-.168*dread,.987,-.389))),room.to_local(actor.to_global(Vector3(.186,.91-.055*dread,-.124))),34.,.9)
 for mat in pockets:mat.set_shader_parameter("pocket_load",load_amount)
 actor.sync_skin()

func investigate(t,beat):
 var dist=minf((t-20.)*.99,3.8)
 var z=3.97-dist
 actor.global_position.z+=z
 actor.pose(dist*TAU/1.26,1.-smoothstep(3.48,3.8,dist),t)
 actor.trunk.rotation.x-=.31*smoothstep(25.,31.,t)
 actor.head.rotation.x-=.42*smoothstep(22.,25.,t)
 actor.head.rotation.y+=.22*sin(t*1.72)*(1.-smoothstep(27.,31.,t))
 key=room.position+Vector3(0,1.24,-.44)
 tint=Vector3(.4,1.55,.61)*(.42+beat)
 if t<24.:
  exposure*=smoothstep(20.,20.43,t)
  key.z+=.73*z
  key.y+=.36
  shot(Vector3(-.43,1.13,-1.34+.076*(t-20.)),Vector3(0,1.27,z),43.)
 elif t<27.1:
  var x=t-24.
  shot(Vector3(1.16-.32*x,1.27+.12*x,-.23),Vector3(.35-.21*x,1.014,-.83),32.,3.)
 elif t<31.:
  shot(Vector3(-.55+.08*(t-27.1),1.103,-.78),Vector3(0,1.46,-.064),34.,3.)
 else:
  var s=smoothstep(31.,35.,t)
  shot(Vector3(.084*(1.-s),1.079,-.292-.086*s),Room.SHELL,32.,.64)
  focus-=.037

func recoil(age):
 var hit=smoothstep(.04,.44,age)
 var turn=smoothstep(3.48,4.76,age)
 var z=.17+.46*hit+.75*smoothstep(.48,3.54,age)
 actor.global_transform=Transform3D(Basis(Vector3.UP,PI*turn),room.position+Vector3(0,0,z))
 actor.pose((z-.17)*TAU/1.26,.77*sin(PI*smoothstep(.04,3.86,age)),age,Vector3.BACK)
 actor.trunk.rotation.x+=-.31+.55*hit-.24*smoothstep(.6,1.95,age)
 actor.head.rotation.x+=-.42+.64*hit-.45*smoothstep(.6,1.71,age)
 reach(Vector3(-.107,1.59,-.34),hit*(1.-smoothstep(2.03,3.86,age)))
 key=room.position+Vector3(.24,1.49,z-.47)
 tint=Vector3(.52,1.8,.72)*(.5+exp(-age*3.))
 if age<1.96:
  shot(Vector3(1.52,1.21+.15*hit,-.49),Vector3(0,1.28+.07*hit,z*.47-.22),43.)
 else:
  shot(Vector3(.46,1.61,z-1.05-.4*turn),Vector3(0,1.49,z),31.+11.*turn)
