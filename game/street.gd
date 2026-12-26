extends Node3D
const District=preload("res://district.gd")
const Oleg=preload("res://level1/oleg.gd")
const Ambulance=preload("res://ambulance.gd")
const Batch=preload("res://batch.gd")
const STICK_DEADZONE=.18
const WALK_SPEED=1.94
const FAST_WALK_SPEED=2.70
const STREET_BODY_RANGE=3.
const VISION_FADE=.1
const VISION_DURATION=2.
const VISION_LIGHT=Vector3(.14,.46,.21)
const LOOK_RATE=Vector2(2.65,1.85) # Radians per second at full deflection.
const EXIT_WINDOW_MS=1500
const PLAYER_RADIUS=.40
@export var avoidance_steer_strength: float = 2.5
@export var avoidance_probe_distance: float = 0.65
var steering=0.
var pad=-1
var start_held={}
var focused=true
var fullscreen_held=false
var restore_mode=Window.MODE_WINDOWED
var fast_walk=false
var ls_held={}
var district=District.new()
var visited_grocery=false
var egg_event_start=-1. # Positive locks gameplay controls during the vision.
var street_reaction_at=-1.
var winter=ShaderMaterial.new()
var glazing=ShaderMaterial.new()
var halo=ShaderMaterial.new()
var contact=ShaderMaterial.new()
var halos
var shade
var lamps=PackedVector4Array()
var energy=PackedVector4Array()
var level=StaticBody3D.new()
var camera_limits=StaticBody3D.new()
var boom=SphereShape3D.new()
var player=CharacterBody3D.new()
var cam=Camera3D.new()
var officer
var film=preload("res://level1/film.gd").new()
var torch_shadows=preload("res://torch_shadows.gd").new()
var opening=preload("res://level1/opening.gd").new()
var english=false
var vrach
var yaw=0.0
var pitch=-.119
var phase=0.0
var speed=0.0
var gait=preload("res://locomotion.gd").new()
var drive=0.
var camera_offset=Vector3.ZERO
var follow_back=0.
var timer=0.0
var last_escape=-5000
var exit_prompt=Label.new()
var interaction=preload("res://interaction.gd").new()
var pickup=preload("res://egg_pickup.gd").new()
var kiosk=preload("res://kiosk.gd").new()
var audio
var tracks
var mist
var sky=ShaderMaterial.new()
var lens=ColorRect.new()
var flakes_material=ShaderMaterial.new()
var camera_distance=2.16
var shoulder_inset=0.
var quitting=false
var previous_position=Vector3.ZERO
var previous_phase=0.
var previous_speed=0.
var previous_inspection=0.
var previous_direction=Vector3.FORWARD
var previous_drive=0.
var previous_turn=0.
var previous_back=0.
var previous_offset=Vector3.ZERO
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
 # Window handles its shortcut before _input. Give both Enter keys one owner.
 get_window().fullscreen_shortcut_enabled=false
 Input.joy_connection_changed.connect(pad_connection)
 for device in Input.get_connected_joypads():pad_connection(device,true)
 seed(19881217)
 winter.shader=preload("res://winter.gdshader")
 winter.set_shader_parameter("cards",preload("res://level1/cards.png"))
 winter.set_shader_parameter("field",preload("res://art/noise.png"))
 winter.set_shader_parameter("coat_map",preload("res://art/coat.png"))
 winter.set_shader_parameter("tailoring",preload("res://art/tailoring.png"))
 winter.set_shader_parameter("relief",preload("res://art/relief.png"))
 winter.set_shader_parameter("portrait",preload("res://art/ment.png"))
 winter.set_shader_parameter("eyes",preload("res://art/eyes.png"))
 winter.set_shader_parameter("collar",preload("res://art/collar.png"))
 winter.set_shader_parameter("pharmacy_print",preload("res://art/pharmacy.png"))
 winter.set_shader_parameter("grocery_print",preload("res://art/grocery.png"))
 winter.set_shader_parameter("district_print",preload("res://art/district.jpg"))
 winter.set_shader_parameter("atlas",preload("res://art/print.jpg"))
 glazing.shader=preload("res://glazing.gdshader")
 glazing.set_shader_parameter("field",preload("res://art/noise.png"))
 glazing.render_priority=-42
 halo.shader=preload("res://halo.gdshader")
 contact.shader=preload("res://contact.gdshader")
 halos=Batch.new(halo)
 shade=Batch.new(contact)
 var env=WorldEnvironment.new()
 env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_SKY
 env.environment.sky=Sky.new()
 sky.shader=preload("res://sky.gdshader")
 sky.set_shader_parameter("field",preload("res://art/noise.png"))
 env.environment.sky.sky_material=sky
 add_child(env)
 add_child(level)
 level.name="Street collisions"
 camera_limits.name="Camera clearance"
 camera_limits.collision_layer=4
 camera_limits.collision_mask=0
 add_child(camera_limits)
 boom.radius=.135
 winter.set_shader_parameter("clearing",District.CLEARING)
 district.build(self)
 if FileAccess.file_exists("res://art/lights.bin"):
  var packed=FileAccess.get_file_as_bytes("res://art/lights.bin")
  var depths=packed.decompress(384*384*192*2,FileAccess.COMPRESSION_ZSTD)
  var bitmap=Image.create_from_data(384*12,384*16,false,Image.FORMAT_RG8,depths)
  winter.set_shader_parameter("depths",ImageTexture.create_from_image(bitmap))
 winter.set_shader_parameter("entrance_lamp",district.entrance_lamp)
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
 cs.shape.radius=PLAYER_RADIUS
 cs.shape.height=1.79
 cs.position.y=.90
 player.add_child(cs)
 player.collision_layer=2
 player.motion_mode=CharacterBody3D.MOTION_MODE_GROUNDED
 player.wall_min_slide_angle=deg_to_rad(5.)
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
 ui.add_child(lens)
 lens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 lens.material=ShaderMaterial.new()
 lens.material.shader=preload("res://lens.gdshader")
 lens.material.set_shader_parameter("sanitar",preload("res://art/sanitar.jpg"))
 lens.material.set_shader_parameter("sanitar_mask",preload("res://art/sanitar_mask.svg"))
 lens.material.set_shader_parameter("field",preload("res://art/noise.png"))
 lens.mouse_filter=Control.MOUSE_FILTER_IGNORE
 film.prepare(self)
 district.store.rotten_eggs.multimesh.mesh=film.props.shelf_egg
 torch_shadows.prepare(self)
 ui.add_child(opening)
 opening.start(film,lens.material)
 kiosk.prepare(self)
 pickup.prepare(self)
 ui.add_child(interaction)
 interaction.prepare(self)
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

func talk_to_oleg():
 var story=Oleg.new()
 story.prepare(self)
 opening=preload("res://level1/opening.gd").new()
 opening.english=english
 lens.get_parent().add_child(opening)
 lens.get_parent().move_child(opening,exit_prompt.get_index())
 opening.start(story,lens.material)

func begin_play(skipped=false):
 if opening==null or quitting:return
 english=opening.english
 if opening.film!=film:
  var story=opening.film
  opening.finish(skipped)
  opening=null
  story.restore()
  return
 film.handoff()
 opening.finish(skipped)
 opening=null
 player.velocity=Vector3.ZERO
 previous_position=player.position
 facing=officer.rotation.y
 previous_facing=facing
 gait.ground=district.floor_height
 gait.reset(player.position,facing)
 yaw=2.39
 pitch=-.345
 timer=0.
 camera_distance=2.16
 update_camera(0.)
 update_effects(film.DURATION)
 audio.begin()

func solid(p,size,angle=0.,camera_only=false):
 var s=CollisionShape3D.new()
 s.shape=BoxShape3D.new()
 s.shape.size=size
 s.position=p
 s.rotation.y=angle
 (camera_limits if camera_only else level).add_child(s)
 return s
func glow(p,c,size,intensity=1.,rotating=false,batch=null):
 if not batch:batch=halos
 var index=batch.vertices.size()
 for uv in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.RIGHT]:
  batch.vertex(p,Vector3.UP,c,uv,Vector2(size,intensity),.5 if rotating else 1.)
 batch.face(index,index+1,index+2,index+3)
func lamp(p,c,strength,radius,flicker=false,headlight=false,forward_beam=false,rotating=false):
 lamps.append(Vector4(p.x,p.y,p.z,1./(radius*radius)))
 var mode=2. if forward_beam else (-1. if headlight else (1. if flicker else 0.))
 if rotating:mode=3.
 energy.append(Vector4(c.r*strength,c.g*strength,c.b*strength,mode))
 assert(lamps.size()<=32)
func snow():
 var m=flakes_material
 m.shader=preload("res://storm.gdshader")
 m.set_shader_parameter("entrance_lamp",district.entrance_lamp)
 m.set_shader_parameter("lamps",lamps)
 m.set_shader_parameter("energy",energy)
 m.set_shader_parameter("count",winter.get_shader_parameter("count"))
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
  fullscreen_held=false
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
 if egg_event_start>0. or pickup.active or delta.is_zero_approx():return
 var before=Vector2(yaw,pitch)
 yaw=wrapf(yaw-delta.x,-PI,PI)
 pitch=clampf(pitch-delta.y,-1.03,.82)
 # Only captured mouse motion and the filtered right stick reach here.
 if pickup.waiting and not kiosk.active and Vector2(yaw,pitch)!=before:
  pickup.waiting=false
  egg_event_start=timer
  audio.sanitar_laugh.play()
  update_egg_event()

func request_exit(button):
 var now=Time.get_ticks_msec()
 if now-last_escape<EXIT_WINDOW_MS:
  shutdown()
  return
 last_escape=now
 exit_prompt.text="Press "+button+" again to exit"
 exit_prompt.show()

func toggle_fullscreen():
 var window=get_window()
 if window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]:
  window.mode=restore_mode
 else:
  restore_mode=Window.MODE_MAXIMIZED if window.mode==Window.MODE_MAXIMIZED else Window.MODE_WINDOWED
  window.mode=Window.MODE_FULLSCREEN

func _input(e):
 if quitting:return
 if e is InputEventKey and (e.keycode in [KEY_ENTER,KEY_KP_ENTER] or e.physical_keycode in [KEY_ENTER,KEY_KP_ENTER]):
  if not e.pressed:
   fullscreen_held=false
  elif not e.echo and not fullscreen_held and (e.alt_pressed or Input.is_physical_key_pressed(KEY_ALT)):
   fullscreen_held=true
   get_viewport().set_input_as_handled()
   toggle_fullscreen()
  return
 if not focused:return
 interaction.handle(e)
 if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y,JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y,JOY_AXIS_TRIGGER_LEFT]:
  if absf(e.axis_value)>STICK_DEADZONE:pad=e.device
 if e is InputEventJoypadButton and e.button_index==JOY_BUTTON_LEFT_STICK:
  if not e.pressed:
   ls_held.erase(e.device)
  elif not ls_held.has(e.device):
   ls_held[e.device]=true
   pad=e.device
   if opening==null and egg_event_start<=0.:fast_walk=not fast_walk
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
  elif egg_event_start<=0. and e.physical_keycode==KEY_SHIFT and e.location!=KEY_LOCATION_RIGHT:
   fast_walk=not fast_walk
  if e.keycode==KEY_ESCAPE:request_exit("Esc")

func steer_forward(goal:Vector3,current:Vector3,dt:float)->Vector3:
 # Aim the fan along the requested path. Using the deflected direction
 # here would make the probes oscillate at the edge of a doorway.
 var forward=goal.normalized()
 if avoidance_steer_strength<=0. or avoidance_probe_distance<=0. or current.dot(forward)<=.1:
  steering=0.
  return goal
 var right=forward.cross(Vector3.UP)
 var origin=player.global_position+Vector3.UP*1.05
 var space=get_world_3d().direct_space_state
 var ray=PhysicsRayQueryParameters3D.create(origin,origin+forward*avoidance_probe_distance,player.collision_mask)
 var blocked=not space.intersect_ray(ray).is_empty()
 var bias=0.
 for side in [-1,1]:
  ray.from=origin+right*(side*.125)
  ray.to=ray.from+forward.rotated(Vector3.UP,deg_to_rad(-25.*side))*avoidance_probe_distance
  if space.intersect_ray(ray):bias-=side
 # Symmetric hits cancel. Let move_and_slide handle broad walls and
 # keep the extra angle small even when only one shoulder is blocked.
 var target=bias*(.16 if blocked else .24)
 if bias==0.:
  steering=0.
  return goal
 steering=lerpf(steering,target,1.-exp(-avoidance_steer_strength*dt))
 return (forward+right*steering).normalized()*goal.length()

func _physics_process(dt):
 if quitting or opening!=null:return
 previous_position=player.position
 previous_phase=phase
 previous_speed=speed
 previous_inspection=inspection
 previous_direction=walking_direction
 previous_drive=drive
 previous_turn=gait.turn
 previous_back=follow_back
 previous_offset=camera_offset
 previous_light_lag=light_lag
 previous_facing=facing
 var locked=egg_event_start>0.
 var dir=Vector3.ZERO
 var horizontal=Vector3.ZERO
 if locked or kiosk.active or pickup.active:steering=0.
 if kiosk.active:
  horizontal=kiosk.approach(dt)
 elif pickup.active:
  horizontal=pickup.approach(dt)
 elif not locked:
  var axis=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).normalized()
  if axis==Vector2.ZERO:axis=stick(JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
  dir=Vector3(axis.x,0,axis.y).rotated(Vector3.UP,yaw)
  var pace=lerpf(FAST_WALK_SPEED if fast_walk else WALK_SPEED,1.08,smoothstep(0.,1.,inspection))
  var current=Vector3(player.velocity.x,0,player.velocity.z)
  var goal=dir*pace
  if axis.y<0.:goal=steer_forward(goal,current,dt)
  else:steering=0.
  horizontal=current.move_toward(goal,dt*10.)
 player.velocity=horizontal+Vector3.UP*max(-8.,player.velocity.y-18.*dt)
 player.move_and_slide()
 if not visited_grocery and District.Grocery.entered(previous_position,player.position):
  visited_grocery=true
  audio.grocery_line.play()
 var actual=player.get_real_velocity()
 speed=lerpf(speed,Vector2(actual.x,actual.z).length(),1.-exp(-dt*13))
 var trigger=pad>=0 and Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_LEFT)>.35
 # Track button releases during the vision, but keep the current flashlight pose.
 var inspecting=not locked and not kiosk.active and not pickup.active and focused and (inspect_mouse or trigger)
 if not locked:inspection=move_toward(inspection,1. if inspecting else 0.,dt/(.34 if inspecting else .44))
 if kiosk.active:
  facing=kiosk.FACING
 elif pickup.active:
  facing=pickup.facing
 elif inspecting:
  facing=lerp_angle(facing,yaw,1.-exp(-dt*9.))
 elif not dir.is_zero_approx():
  facing=lerp_angle(facing,atan2(-dir.x,-dir.z),1.-exp(-dt*12.))
 # A turn pulls the light behind the body. Filter the signed rate across
 # the +/-PI seam and let the offset settle even when walking stops.
 facing=rotate_toward(previous_facing,facing,dt*6.6)
 var turn_rate=angle_difference(previous_facing,facing)/dt
 light_lag=lerpf(light_lag,clampf(-.022*turn_rate,-.10,.10),1.-exp(-dt/.09))
 var local_velocity=Vector3(actual.x,0,actual.z).rotated(Vector3.UP,-facing)
 var stride_dir=local_velocity.normalized() if local_velocity.length()>.05 else Vector3.FORWARD
 walking_direction=walking_direction.lerp(stride_dir,1.-exp(-dt*15.))
 drive=lerpf(drive,clampf((speed-previous_speed)/(dt*6.),-1.,1.),1.-exp(-dt*10.))
 gait.tick(dt,player.position,facing,actual)
 phase=gait.phase
 if gait.planted>=0:
  var foot=gait.anchor[gait.planted]
  var snow_contact=tracks.land(foot,gait.heading[gait.planted])
  audio.land(snow_contact,speed)
 # Follow starts, braking and sidesteps without coupling aim to the bob.
 var drift=Vector3(actual.x,0,actual.z)*-.047
 camera_offset=camera_offset.lerp(drift,1.-exp(-dt*6.5))
 var extra=.096*smoothstep(.35,WALK_SPEED,speed)+.212*smoothstep(WALK_SPEED,FAST_WALK_SPEED,speed)
 follow_back=lerpf(follow_back,extra,1.-exp(-dt*5.25))
func _process(dt):
 if quitting:return
 if Time.get_ticks_msec()-last_escape>=EXIT_WINDOW_MS:exit_prompt.hide()
 if opening!=null:
  if opening.advance(dt):
   begin_play()
  elif opening.film==film:
   update_effects(opening.clock)
  return
 timer+=dt
 kiosk.advance(dt)
 pickup.advance(dt)
 interaction.refresh()
 tracks.advance(timer)
 var look=stick(JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y)
 if not look.is_zero_approx():rotate_view(look*LOOK_RATE*dt)
 # Interpolate the visible model and camera together between physics ticks.
 var blend=Engine.get_physics_interpolation_fraction()
 officer.position=(previous_position-player.position)*(1.-blend)
 officer.position.y=lerpf(gait.previous_y,gait.body_y,blend)-player.position.y
 officer.rotation.y=lerp_angle(previous_facing,facing,blend)
 var visual_speed=lerpf(previous_speed,speed,blend)
 var motion=clampf(visual_speed/WALK_SPEED,0.,1.)
 var stride_phase=lerpf(previous_phase,phase,blend)
 var brisk=smoothstep(WALK_SPEED-.08,FAST_WALK_SPEED,visual_speed)
 var acceleration=lerpf(previous_drive,drive,blend)
 var aiming=lerpf(previous_inspection,inspection,blend)
 officer.pose(stride_phase,motion,timer+film.DURATION,previous_direction.lerp(walking_direction,blend),
  gait.sample(officer,blend),lerpf(previous_turn,gait.turn,blend),brisk,acceleration)
 update_camera(dt,blend)
 # Ease back to the walking direction as the camera orbits behind his
 # field of view. A full orbit must never flip his head or wrist.
 var bearing=angle_difference(officer.rotation.y,yaw)
 var follow=1.-smoothstep(.95,2.4,abs(bearing))
 var look_at_street=Vector2(clampf(bearing,-.82,.82)*follow,clampf(pitch,-.87,.49))
 attention=attention.lerp(look_at_street,1.-exp(-dt*9.))
 var raised=smoothstep(0.,1.,aiming)
 var point=cam.global_position-cam.global_basis.z*9.
 if raised>0.:
  # Converge the camera and the off-axis torch at the first street surface.
  var hit=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position,point,1))
  var distance=cam.global_position.distance_to(hit.position) if hit else 9.
  aim_distance=lerpf(aim_distance,maxf(distance,camera_distance+1.),1.-exp(-dt*14.))
  point=cam.global_position-cam.global_basis.z*aim_distance
  raised*=1.-smoothstep(.42,1.25,abs(bearing))
 film.carry(timer,motion,stride_phase,lerpf(previous_light_lag,light_lag,blend),attention,raised,point,brisk,acceleration,dt)
 update_egg_event()
 var buzz=update_effects(film.DURATION+timer,aiming)
 audio.advance(player.position,timer,buzz)

func update_egg_event():
 if egg_event_start==0.:
  if street_reaction_at>0. and timer+1e-6>=street_reaction_at:
   street_reaction_at=-1.
   audio.street_reaction.play()
  var target=film.props.street_body
  if not target or not target.visible or film.beam_strength<=.01:return
  # Measure along the road, ignoring the height of the hovering soles.
  var delta=target.global_position-player.global_position
  if Vector2(delta.x,delta.z).length()>STREET_BODY_RANGE:return
  # The orderly must still be the first surface hit by the live flashlight.
  var origin=film.light_origin
  var ray=PhysicsRayQueryParameters3D.create(origin,origin+film.beam*32.,1|4)
  var hit=get_world_3d().direct_space_state.intersect_ray(ray)
  if hit and hit.collider==target:
   film.props.remove_victim()
   if audio.heartbeat_tick<0.:set_level_light(Vector3.ONE)
   district.store.close()
   district.dispensary.open()
   audio.hum.stop()
   street_reaction_at=timer+.4
  return
 if egg_event_start<0.:return
 var elapsed=timer-egg_event_start+1e-6
 var opacity=smoothstep(0.,VISION_FADE,minf(elapsed,VISION_DURATION-elapsed))
 var scale_factor=lerpf(.55,1.05,elapsed/VISION_DURATION)
 lens.material.set_shader_parameter("vision",Vector2(opacity,scale_factor) if elapsed<VISION_DURATION else Vector2.ZERO)
 # Change the shop and stretcher once the silhouette fully covers the scene.
 if elapsed>=VISION_FADE and not film.props.street_body:
  pickup.release()
  inspection=0.
  previous_inspection=0.
  district.store.spoil_eggs()
  # Hover upright between the rails, facing along the street toward the shop.
  var feet=Vector3(1.6,0,film.CAR.z+1.)
  feet.y=district.floor_height(feet,false)+1.5
  film.props.stand_victim(feet,Vector3.BACK)
  if audio.heartbeat_tick<0.:set_level_light(VISION_LIGHT)
 if elapsed>=VISION_DURATION:egg_event_start=0.

func start_heartbeat():
 for mat in [winter,halo,glazing,flakes_material]+officer.materials.values():
  mat.set_shader_parameter("heartbeat",true)
 audio.start_heartbeat(timer)

func set_level_light(tint):
 var surfaces=[winter,glazing,sky,halo,flakes_material,mist,
  tracks.debris,tracks.multimesh.mesh.material,film.markers[0].material_override]
 for mat in surfaces+officer.materials.values():
  mat.set_shader_parameter("level_light",tint)

# Separate close and recovery times. Return to the recorded gaze between
# blinks, including the hand-off from the last shot to the live camera.
static func eyelids(time):
 var cycle=fposmod(time,31.7)
 for beat in [1.32,5.48,8.35,12.42,14.61,18.79,22.64,23.01,28.27]:
  var t=cycle-beat
  if t>0. and t<.195:
   return smoothstep(.0,.064,t)*(1.-smoothstep(.085,.195,t))
 return 0.

func update_effects(time,aiming=0.):
 winter.set_shader_parameter("blink",eyelids(time))
 winter.set_shader_parameter("gaze",film.gaze)
 winter.set_shader_parameter("expression",film.expression(time,aiming))
 winter.set_shader_parameter("face_up",officer.head.global_basis.y)
 winter.set_shader_parameter("face_right",officer.head.global_basis.x)
 district.store.tick(time)
 district.store.update_visibility(cam)
 torch_shadows.update(film)
 winter.set_shader_parameter("walker",officer.global_position)
 winter.set_shader_parameter("soles",officer.sole_points())
 winter.set_shader_parameter("limbs",officer.shadow_points())
 for material in [winter,halo,flakes_material,sky,lens.material]:material.set_shader_parameter("time",time)
 var beam=film.beam*film.beam_strength
 for material in [winter,glazing,flakes_material]:
  material.set_shader_parameter("torch_origin",film.light_origin)
  material.set_shader_parameter("torch_beam",beam)
 mist.set_shader_parameter("time",time)
 mist.set_shader_parameter("mouth",officer.head.global_transform*Vector3(0,-.013,-.118))
 mist.set_shader_parameter("direction",-officer.head.global_basis.z)
 var t=fmod(time,11.8)
 var power=.11 if (t>4. and t<4.09) or (t>4.18 and t<4.24) or (t>4.47 and t<4.82) else .985+.015*sin(time*46.)
 if audio.heartbeat_tick>=0.:
  # The first thump begins 60 ms into each cycle. Leave room for the rise.
  var delta=player.position-district.opposite_entrance
  var distance=Vector2(delta.x,delta.z).length()
  var age=fposmod(audio.heartbeat_time(timer,distance),Oleg.PERIOD)-.06
  set_level_light(VISION_LIGHT*(1.18+1.16*Oleg.double_beat(age)))
  power=1.
 winter.set_shader_parameter("buzz",power)
 officer.lighting(winter)
 halo.set_shader_parameter("buzz",power)
 flakes_material.set_shader_parameter("buzz",power)
 return power
func update_camera(dt,blend=1.):
 var p=officer.global_position
 # Start wide enough to see the stretcher, then settle behind his shoulder.
 var settle=smoothstep(1.,2.7,timer)
 # Frame the interpolated shoulder and wrist. Sampling the live input
 # here would staircase the view at refresh rates above the physics rate.
 var weight=clampf(lerpf(previous_speed,speed,blend)/WALK_SPEED,0.,1.)
 var step_phase=lerpf(previous_phase,phase,blend)
 var raised=smoothstep(0.,1.,lerpf(previous_inspection,inspection,blend))
 var back=lerpf(previous_back,follow_back,blend)
 var bob=-.009*weight*cos(step_phase*2.-.83)+.003*sin(timer*2.7)
 var shop=District.indoors(p)
 var pivot=p+Vector3(0,1.51-.126*settle+bob,0)
 var sway=(1.-.74*raised)*.017*weight*sin(step_phase-.57)
 var bank=(-sway*.24-.008*lerpf(previous_turn,gait.turn,blend))*(1.-raised)
 var grab=pickup.view_blend()
 var view_yaw=lerp_angle(yaw,pickup.facing+.32,grab) if pickup.active else yaw+kiosk.view_offset(yaw)
 var basis_cam=Basis.from_euler(Vector3(lerpf(pitch,-.34,grab),view_yaw,bank))
 var offset=basis_cam*Vector3(.54-.064*settle+sway,.13-.085*settle,1.81-.36*settle+.047*weight-.35*grab)
 # Ease out for long strides, preserving the shoulder position in the
 # frame. Ignore the extra travel in the raised-light view and indoors.
 var room=settle*(1.-raised)*(1.-smoothstep(12.1,14.2,p.x) if absf(p.z-38.)<11. or District.Pharmacy.in_frontage(p.z) else 1.)
 offset+=basis_cam*Vector3(.022+.24*back,-.026-.28*back,.058+back)*room
 offset+=basis_cam*Vector3(-.041,.046,-.175)*raised
 offset+=previous_offset.lerp(camera_offset,blend)*settle*(1.-raised)
 cam.fov=54.-settle*(4.8-1.6*weight)-raised*8.9
 # Sweep the entire lens, including the corners between probe rays. Shelf
 # overhangs obstruct the lens without blocking the walkway.
 var query=PhysicsShapeQueryParameters3D.new()
 query.shape=boom
 query.transform=Transform3D(Basis.IDENTITY,pivot)
 query.motion=offset
 query.collision_mask=5
 var space=get_world_3d().direct_space_state
 var free=space.cast_motion(query)[0]*offset.length()
 # A parallel wall can block the right shoulder all the way along an
 # aisle. Test a higher, more central view before pulling the lens into
 # the character. Recover the normal framing gradually around corners.
 var adjustment=basis_cam*Vector3(-.705,1.016,0.)
 var inset=0.
 if free<offset.length()-.05:
  var best=free
  for i in range(1,17):
   var u=i*.0625
   query.motion=offset+adjustment*u
   var ratio=space.cast_motion(query)[0]
   var distance=ratio*query.motion.length()
   if distance>best+.015:
    inset=u
    best=distance
   if ratio>=.999:break
 # Move across before the shelf reaches the player and hold the line
 # over short gaps instead of bobbing behind each upright.
 var ease=dt*(2.92 if inset>shoulder_inset else 1.17)
 var target=move_toward(shoulder_inset,inset,ease)
 if target<inset:
  query.motion=offset+adjustment*target
  if space.cast_motion(query)[0]*query.motion.length()<minf(1.238,camera_distance-.035):
   target=inset
 shoulder_inset=target
 if shoulder_inset>0.:
  offset+=adjustment*shoulder_inset
  query.motion=offset
  free=space.cast_motion(query)[0]*offset.length()
  if free<1.17 and shoulder_inset>.53:
   var up=.358*(1.-smoothstep(.75,1.17,free))*smoothstep(.53,1.,shoulder_inset)
   var elevated=offset+basis_cam.y*up
   query.motion=elevated
   var allowed=space.cast_motion(query)[0]*elevated.length()
   if allowed>free:
    offset=elevated
    free=allowed
  basis_cam=basis_cam*Basis(Vector3.RIGHT,-.08*shoulder_inset)
  cam.fov+=5.9*shoulder_inset
 # At a glancing angle the swept sphere can overestimate the last few
 # centimetres of clearance. Keep the centre of the lens off the wall.
 var travel=offset.normalized()
 if free<offset.length():
  var probe=PhysicsRayQueryParameters3D.create(pivot,pivot+travel*(free+.33),5)
  var wall=space.intersect_ray(probe)
  if wall:
   var incidence=-wall.normal.dot(travel)
   if incidence>.42:free=minf(free,pivot.distance_to(wall.position)-boom.radius/incidence)
 camera_distance=minf(maxf(.12,free),camera_distance+dt*3.45)
 # Widen the view near shop fixtures before the camera reaches the coat.
 if shop:
  cam.fov+=18.*(1.-smoothstep(.48,1.31,camera_distance))
 cam.position=pivot+travel*camera_distance
 cam.basis=basis_cam
 officer.visible=camera_distance>(.71 if shop else .46)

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
 for p in District.COVERS+[Vector3.ZERO,Ambulance.street(Ambulance.PIPE)]:
  var breath=p==Vector3.ZERO
  var exhaust=p==Ambulance.street(Ambulance.PIPE)
  var amount=20 if exhaust else (7 if breath else 14)
  for i in amount:
   var idx=clouds.vertices.size()
   var uv2=Vector2((.144 if breath else 1.)*i/amount,2 if exhaust else (1 if breath else 0))
   var origin=p if exhaust or breath else p+Vector3.UP*.031
   for uv in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.RIGHT]:
    clouds.vertex(origin,Vector3.UP,Color.WHITE,uv,uv2)
   clouds.face(idx,idx+1,idx+2,idx+3)
 clouds.finish(self,"Condensation").extra_cull_margin=110
