extends Node3D
const District=preload("res://district.gd")
const Ambulance=preload("res://ambulance.gd")
const Batch=preload("res://batch.gd")
const STICK_DEADZONE=.18
const WALK_SPEED=1.94
const FAST_WALK_SPEED=2.70
const LOOK_RATE=Vector2(2.65,1.85) # Radians per second at full deflection.
const EXIT_WINDOW_MS=1500
var pad=-1
var start_held={}
var focused=true
var fast_walk=false
var ls_held={}
var district=District.new()
var winter=ShaderMaterial.new()
var halo=ShaderMaterial.new()
var contact=ShaderMaterial.new()
var halos
var shade
var lamps=PackedVector4Array()
var energy=PackedVector4Array()
var level=StaticBody3D.new()
var player=CharacterBody3D.new()
var cam=Camera3D.new()
var officer
var film=preload("res://level1/film.gd").new()
var opening=preload("res://level1/opening.gd").new()
var yaw=0.0
var pitch=-.119
var phase=0.0
var speed=0.0
var timer=0.0
var last_escape=-5000
var exit_prompt=Label.new()
var audio
var tracks
var mist
var camera_distance=2.16
var quitting=false
var previous_position=Vector3.ZERO
var previous_phase=0.
var previous_speed=0.
var previous_light_lag=0.
var light_lag=0.
var attention=Vector2.ZERO
var walking_direction=Vector3.FORWARD
var inspection=0.
var aim_distance=5.
var inspect_mouse=false
var previous_facing=0.
var facing=0.

func _ready():
 Input.joy_connection_changed.connect(pad_connection)
 for device in Input.get_connected_joypads():pad_connection(device,true)
 seed(19881217)
 winter.shader=preload("res://winter.gdshader")
 winter.set_shader_parameter("cards",preload("res://level1/cards.png"))
 winter.set_shader_parameter("field",preload("res://art/noise.png"))
 winter.set_shader_parameter("portrait",preload("res://art/ment.png"))
 winter.set_shader_parameter("grocery_print",preload("res://art/grocery.png"))
 winter.set_shader_parameter("atlas",preload("res://art/print.jpg"))
 halo.shader=preload("res://halo.gdshader")
 contact.shader=preload("res://contact.gdshader")
 halos=Batch.new(halo)
 shade=Batch.new(contact)
 var env=WorldEnvironment.new()
 env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_SKY
 env.environment.sky=Sky.new()
 var sky=ShaderMaterial.new()
 sky.shader=preload("res://sky.gdshader")
 sky.set_shader_parameter("field",preload("res://art/noise.png"))
 env.environment.sky.sky_material=sky
 add_child(env)
 add_child(level)
 level.name="Street collisions"
 winter.set_shader_parameter("clearing",District.CLEARING)
 district.build(self)
 if FileAccess.file_exists("res://art/lights.bin"):
  var packed=FileAccess.get_file_as_bytes("res://art/lights.bin")
  var depths=packed.decompress(384*384*192*2,FileAccess.COMPRESSION_ZSTD)
  var bitmap=Image.create_from_data(384*12,384*16,false,Image.FORMAT_RG8,depths)
  winter.set_shader_parameter("depths",ImageTexture.create_from_image(bitmap))
 winter.set_shader_parameter("count",lamps.size())
 lamps.resize(32)
 energy.resize(32)
 winter.set_shader_parameter("lamps",lamps)
 winter.set_shader_parameter("energy",energy)
 halos.finish(self,"Lamp halos").extra_cull_margin=6
 shade.finish(self,"Occlusion")
 snow()
 add_child(player)
 var cs=CollisionShape3D.new()
 cs.shape=CapsuleShape3D.new()
 cs.shape.radius=.29
 cs.shape.height=1.79
 cs.position.y=.90
 player.add_child(cs)
 player.collision_layer=2
 player.floor_snap_length=.25
 previous_position=player.position
 officer=preload("res://officer.gd").new()
 player.add_child(officer)
 officer.make(winter)
 vapour()
 audio=preload("res://ambience.gd").new()
 add_child(audio)
 tracks=preload("res://tracks.gd").new()
 add_child(tracks)
 add_child(cam)
 cam.near=.04
 cam.far=175
 cam.fov=54
 cam.current=true
 var ui=CanvasLayer.new()
 add_child(ui)
 var lens=ColorRect.new()
 ui.add_child(lens)
 lens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 lens.material=ShaderMaterial.new()
 lens.material.shader=preload("res://lens.gdshader")
 lens.mouse_filter=Control.MOUSE_FILTER_IGNORE
 film.prepare(self)
 ui.add_child(opening)
 opening.start(film,lens.material)
 ui.add_child(exit_prompt)
 exit_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
 exit_prompt.grow_horizontal=Control.GROW_DIRECTION_BOTH
 exit_prompt.position.y-=68
 exit_prompt.add_theme_constant_override("outline_size",6)
 exit_prompt.add_theme_color_override("font_outline_color",Color("#111820"))
 exit_prompt.hide()
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 update_effects(0.)
 get_tree().auto_accept_quit=false

func begin_play(skipped=false):
 if opening==null or quitting:return
 film.handoff()
 opening.finish(skipped)
 opening=null
 player.velocity=Vector3.ZERO
 previous_position=player.position
 facing=officer.rotation.y
 previous_facing=facing
 yaw=2.39
 pitch=-.345
 timer=0.
 camera_distance=2.16
 update_camera(0.)
 update_effects(film.DURATION)
 audio.begin()

func solid(p,size,angle=0.):
 var s=CollisionShape3D.new()
 s.shape=BoxShape3D.new()
 s.shape.size=size
 s.position=p
 s.rotation.y=angle
 level.add_child(s)
func glow(p,c,size,intensity=1.):
 var index=halos.vertices.size()
 for uv in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.RIGHT]:
  halos.vertex(p,Vector3.UP,c,uv,Vector2(size,intensity))
 halos.face(index,index+1,index+2,index+3)
func lamp(p,c,strength,radius,flicker=false,headlight=false):
 lamps.append(Vector4(p.x,p.y,p.z,1./(radius*radius)))
 energy.append(Vector4(c.r*strength,c.g*strength,c.b*strength,-1. if headlight else (1. if flicker else 0.)))
 assert(lamps.size()<=32)
func snow():
 var m=ShaderMaterial.new()
 m.shader=preload("res://storm.gdshader")
 m.set_shader_parameter("clearing",District.CLEARING)
 var flakes=Batch.new(m)
 for i in 4900:
  var p=Vector3(randf()*24,randf()*14,randf()*24)
  var k=Vector2(randf(),randf_range(.15,.83))
  for uv in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.RIGHT]:
   flakes.vertex(p,Vector3.UP,Color.WHITE,uv,k)
  flakes.face(i*4,i*4+1,i*4+2,i*4+3)
 flakes.finish(self,"Flurries").extra_cull_margin=170
func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST: shutdown()
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  ls_held.clear()
  inspect_mouse=false
  focused=false
  start_held.clear()
 if what==NOTIFICATION_APPLICATION_FOCUS_IN and is_inside_tree():
  focused=true
  Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func pad_connection(device,connected):
 if connected:
  if pad==-1:pad=device
 else:
  start_held.erase(device)
  ls_held.erase(device)
  if pad==device:pad=-1

func stick(x_axis,y_axis)->Vector2:
 if pad<0 or not focused:return Vector2.ZERO
 var raw=Vector2(Input.get_joy_axis(pad,x_axis),Input.get_joy_axis(pad,y_axis))
 # A circular dead zone preserves direction and gives partial walking speeds.
 var amount=clampf((raw.length()-STICK_DEADZONE)/(1.-STICK_DEADZONE),0.,1.)
 return raw.normalized()*amount

func rotate_view(delta:Vector2):
 yaw=wrapf(yaw-delta.x,-PI,PI)
 pitch=clampf(pitch-delta.y,-1.03,.82)

func request_exit(button):
 var now=Time.get_ticks_msec()
 if now-last_escape<EXIT_WINDOW_MS:
  shutdown()
  return
 last_escape=now
 exit_prompt.text="Press "+button+" again to exit"
 exit_prompt.show()

func _input(e):
 if quitting or not focused:return
 if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y,JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y,JOY_AXIS_TRIGGER_LEFT]:
  if absf(e.axis_value)>STICK_DEADZONE:pad=e.device
 if e is InputEventJoypadButton and e.button_index==JOY_BUTTON_LEFT_STICK:
  if not e.pressed:
   ls_held.erase(e.device)
  elif not ls_held.has(e.device):
   ls_held[e.device]=true
   pad=e.device
   if opening==null:fast_walk=not fast_walk
 if e is InputEventJoypadButton and e.button_index==JOY_BUTTON_START:
  if not e.pressed:
   start_held.erase(e.device)
  elif not start_held.has(e.device):
   start_held[e.device]=true
   request_exit("START")
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT:
  inspect_mouse=e.pressed and opening==null
 if opening==null and e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
  rotate_view(e.screen_relative*Vector2(.0024,.0022))
 if e is InputEventKey and e.pressed and not e.echo:
  if opening!=null:
   if e.keycode==KEY_SPACE:
    begin_play(true)
    return
   if e.keycode==KEY_F1:
    opening.english=not opening.english
  elif e.physical_keycode==KEY_SHIFT and e.location!=KEY_LOCATION_RIGHT:
   fast_walk=not fast_walk
  if e.keycode==KEY_ESCAPE:request_exit("Esc")
  if e.alt_pressed and e.keycode in [KEY_ENTER,KEY_KP_ENTER]:
   var win=get_window()
   win.mode=Window.MODE_WINDOWED if win.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] else Window.MODE_FULLSCREEN
func _physics_process(dt):
 if quitting or opening!=null:return
 previous_position=player.position
 previous_phase=phase
 previous_speed=speed
 previous_light_lag=light_lag
 previous_facing=facing
 var axis=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).normalized()
 if axis==Vector2.ZERO:axis=stick(JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
 var dir=Vector3(axis.x,0,axis.y).rotated(Vector3.UP,yaw)
 var pace=lerpf(FAST_WALK_SPEED if fast_walk else WALK_SPEED,1.08,smoothstep(0.,1.,inspection))
 var horizontal=Vector3(player.velocity.x,0,player.velocity.z).move_toward(dir*pace,dt*10.)
 player.velocity=horizontal+Vector3.UP*max(-8.,player.velocity.y-18.*dt)
 player.move_and_slide()
 var actual=player.get_real_velocity()
 speed=lerpf(speed,Vector2(actual.x,actual.z).length(),1.-exp(-dt*13))
 var trigger=pad>=0 and Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_LEFT)>.35
 var inspecting=focused and (inspect_mouse or trigger)
 inspection=move_toward(inspection,1. if inspecting else 0.,dt/(.34 if inspecting else .44))
 if inspecting:
  facing=lerp_angle(facing,yaw,1.-exp(-dt*9.))
 elif not dir.is_zero_approx():
  facing=lerp_angle(facing,atan2(-dir.x,-dir.z),1.-exp(-dt*12.))
 # A turn pulls the light behind the body. Filter the signed rate across
 # the +/-PI seam and let the offset settle even when walking stops.
 var turn_rate=angle_difference(previous_facing,facing)/dt
 light_lag=lerpf(light_lag,clampf(-.022*turn_rate,-.10,.10),1.-exp(-dt/.09))
 var local_velocity=Vector3(actual.x,0,actual.z).rotated(Vector3.UP,-facing)
 var stride_dir=local_velocity.normalized() if local_velocity.length()>.05 else Vector3.FORWARD
 walking_direction=walking_direction.lerp(Vector3.FORWARD.lerp(stride_dir,inspection),1.-exp(-dt*15.))
 phase+=dt*speed*4.56
 tracks.advance(phase,player.position,facing,walking_direction)
func _process(dt):
 if quitting:return
 if Time.get_ticks_msec()-last_escape>=EXIT_WINDOW_MS:exit_prompt.hide()
 if opening!=null:
  if opening.advance(dt):
   begin_play()
  else:
   update_effects(opening.clock)
  return
 timer+=dt
 var look=stick(JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y)
 if not look.is_zero_approx():rotate_view(look*LOOK_RATE*dt)
 # Interpolate the visible model and camera together between physics ticks.
 var blend=Engine.get_physics_interpolation_fraction()
 officer.position=(previous_position-player.position)*(1.-blend)
 officer.rotation.y=lerp_angle(previous_facing,facing,blend)
 var motion=clampf(lerpf(previous_speed,speed,blend)/WALK_SPEED,0.,1.)
 var stride_phase=lerpf(previous_phase,phase,blend)
 officer.pose(stride_phase,motion,timer+film.DURATION,walking_direction)
 update_camera(dt)
 # Ease back to the walking direction as the camera orbits behind his
 # field of view. A full orbit must never flip his head or wrist.
 var bearing=angle_difference(officer.rotation.y,yaw)
 var follow=1.-smoothstep(.95,2.4,abs(bearing))
 var look_at_street=Vector2(clampf(bearing,-.82,.82)*follow,clampf(pitch,-.87,.49))
 attention=attention.lerp(look_at_street,1.-exp(-dt*9.))
 var raised=smoothstep(0.,1.,inspection)
 var point=cam.global_position-cam.global_basis.z*9.
 if raised>0.:
  # Converge the camera and the off-axis torch at the first street surface.
  var hit=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position,point,1))
  var distance=cam.global_position.distance_to(hit.position) if hit else 9.
  aim_distance=lerpf(aim_distance,maxf(distance,camera_distance+1.),1.-exp(-dt*14.))
  point=cam.global_position-cam.global_basis.z*aim_distance
  raised*=1.-smoothstep(.42,1.25,abs(bearing))
 film.carry(timer,motion,stride_phase,lerpf(previous_light_lag,light_lag,blend),attention,raised,point)
 var buzz=update_effects(film.DURATION+timer)
 audio.advance(phase,player.position,timer,buzz)

func update_effects(time):
 winter.set_shader_parameter("walker",officer.global_position)
 winter.set_shader_parameter("torch_origin",film.light_origin)
 winter.set_shader_parameter("torch_beam",film.beam*film.beam_strength)
 mist.set_shader_parameter("time",time)
 mist.set_shader_parameter("mouth",officer.head.global_transform*Vector3(0,-.013,-.118))
 mist.set_shader_parameter("direction",-officer.head.global_basis.z)
 var t=fmod(time,11.8)
 var power=.11 if (t>4. and t<4.09) or (t>4.18 and t<4.24) or (t>4.47 and t<4.82) else .985+.015*sin(time*46.)
 winter.set_shader_parameter("buzz",power)
 halo.set_shader_parameter("buzz",power)
 return power
func update_camera(dt):
 var p=officer.global_position
 # Start wide enough to see the stretcher, then settle behind his shoulder.
 var settle=smoothstep(1.,2.7,timer)
 var weight=clampf(lerpf(previous_speed,speed,Engine.get_physics_interpolation_fraction())/WALK_SPEED,0.,1.)
 var step_phase=lerpf(previous_phase,phase,Engine.get_physics_interpolation_fraction())
 var raised=smoothstep(0.,1.,inspection)
 var bob=-.013*weight*cos(step_phase*2.-.72)+.003*sin(timer*2.7)
 var pivot=p+Vector3(0,1.51-.118*settle+bob,0)
 var sway=(1.-.7*raised)*.016*weight*sin(step_phase-.46)
 var basis_cam=Basis.from_euler(Vector3(pitch,yaw,-sway*.29))
 var offset=basis_cam*Vector3(.54-.11*settle+sway,.13-.067*settle,1.81-.39*settle+.087*weight)
 offset+=basis_cam*Vector3(-.052,.044,-.19)*raised
 cam.fov=54.-settle*(5.-2.*weight)-raised*8.
 var target=pivot+offset
 var space=get_world_3d().direct_space_state
 var length=offset.length()
 for lateral in [Vector3.ZERO,basis_cam.x*.15,-basis_cam.x*.15,basis_cam.y*.12,-basis_cam.y*.12]:
  var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(pivot,target+lateral,1))
  if hit: length=min(length,pivot.distance_to(hit.position)-.16)
 camera_distance=min(max(.16,length),camera_distance+dt*4.)
 # Widen the view between the grocery shelves before the camera reaches the coat.
 if District.Grocery.inside(p):
  cam.fov+=18.*(1.-smoothstep(.48,1.31,camera_distance))
 cam.position=pivot+offset.normalized()*camera_distance
 cam.basis=basis_cam
 officer.visible=camera_distance>(.71 if District.Grocery.inside(p) else .46)

func shutdown():
 if quitting:return
 quitting=true
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 if opening!=null:opening.sound.stop()
 audio.silence()
 await get_tree().create_timer(.12).timeout
 get_tree().quit()

func vapour():
 mist=ShaderMaterial.new()
 mist.shader=preload("res://vapour.gdshader")
 mist.set_shader_parameter("field",preload("res://art/noise.png"))
 var clouds=Batch.new(mist)
 for p in [Vector3(-3.16,.031,20.56),Vector3(3.84,.031,-23.13),Vector3(-3.04,.031,-7.2),Vector3.ZERO,Ambulance.street(Ambulance.PIPE)]:
  var breath=p==Vector3.ZERO
  var exhaust=p==Ambulance.street(Ambulance.PIPE)
  var amount=20 if exhaust else (7 if breath else 14)
  for i in amount:
   var idx=clouds.vertices.size()
   var uv2=Vector2((.144 if breath else 1.)*i/amount,2 if exhaust else (1 if breath else 0))
   for uv in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.RIGHT]:
    clouds.vertex(p,Vector3.UP,Color.WHITE,uv,uv2)
   clouds.face(idx,idx+1,idx+2,idx+3)
 clouds.finish(self,"Condensation").extra_cull_margin=110
