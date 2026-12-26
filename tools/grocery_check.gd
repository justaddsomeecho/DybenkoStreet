extends SceneTree
# Move the actual character through the open shop with ordinary WASD input.
var w
var failed=false
var controller="--controller" in OS.get_cmdline_user_args()
var continuous=true
var frame=Transform3D(Basis(Vector3.UP,-PI/2),Vector3(14.23,0,38.44))

func _initialize():call_deferred("run")

func check(ok,title):
 print("PASS " if ok else "FAIL ",title)
 if not ok:failed=true

func key(down):
 var e=InputEventKey.new()
 e.keycode=KEY_W
 e.physical_keycode=KEY_W
 e.pressed=down
 Input.parse_input_event(e)
 Input.flush_buffered_events()

func interact(pad,echo=false):
 var e
 if pad:
  e=InputEventJoypadButton.new()
  e.button_index=JOY_BUTTON_A
 else:
  e=InputEventKey.new()
  e.physical_keycode=KEY_F
  e.echo=echo
 for down in [true,false]:
  e.pressed=down
  Input.parse_input_event(e.duplicate())
  Input.flush_buffered_events()

func axis(index,value):
 var event=InputEventJoypadMotion.new()
 event.axis=index
 event.axis_value=value
 Input.parse_input_event(event)
 Input.flush_buffered_events()

func check_targets():
 var store=w.district.store
 for x in [-5.5,-8.46,-6.98]:
  check(store.can_inspect_eggs(frame*Vector3(x,.02,-6.64)),"Within reach of egg display "+str(x))
 for pos in [Vector3(-5.4,.02,-5.32),Vector3(-4.4,.02,-6.64),Vector3(-6.98,.02,-8.3)]:
  check(not store.can_inspect_eggs(frame*pos),"Outside the front of the counter "+str(pos))

func capture(label):
 var shots=OS.get_environment("DYB_SHOTS")
 if shots!="" and DisplayServer.get_name()!="headless":
  RenderingServer.force_draw()
  RenderingServer.force_draw()
  assert(root.get_texture().get_image().save_png(shots+"/"+label+".png")==OK)

func inspect_eggs():
 var prompt=w.interaction
 var normal=w.winter.get_shader_parameter("level_light")
 # Aim directly into a tray. The former automatic trigger must stay inactive.
 w.film.light_origin=frame*Vector3(-5.4,1.35,-6.64)
 w.film.beam=w.film.light_origin.direction_to(frame*Vector3(-5.5,1.26,-7.62))
 w.film.beam_strength=8.4
 w.update_egg_event()
 interact(false,true)
 check(w.egg_event_start<0. and not w.audio.sanitar_laugh.playing and not w.film.props.street_body,"Approach, direct beam and key repeat leave the vision inactive")
 check(prompt.visible and prompt.text=="[ F ]  Осмотреть яйца","Keyboard egg prompt")
 if controller:
  axis(JOY_AXIS_RIGHT_X,.35)
  axis(JOY_AXIS_RIGHT_X,0.)
  await physics_frame
  check(prompt.visible and prompt.text=="[ A ]  Осмотреть яйца","Controller egg prompt")
 capture("egg-prompt")
 w.film.beam_strength=0.
 key(true)
 interact(controller)
 var pickup=w.pickup
 check(pickup.active and not prompt.visible and not w.kiosk.active,"Start the pickup without a beam using "+("A" if controller else "F"))
 var motion=InputEventMouseMotion.new()
 motion.screen_relative=Vector2(12,0)
 w._input(motion)
 interact(not controller)
 var contact=false
 var carried=false
 for i in 150:
  if not pickup.active:break
  await physics_frame
  var frame_time=pickup.elapsed*30.+1.
  if absf(frame_time-14.)<.01:capture("egg-reach")
  if absf(frame_time-20.)<.01:
   var palm=w.officer.hands[1][0].to_global(pickup.GRIP)
   contact=palm.distance_to(pickup.home.origin)<.005 and pickup.egg.visible
   capture("egg-grasp")
  if absf(frame_time-28.)<.01:
   var palm=w.officer.hands[1][0].to_global(pickup.GRIP)
   carried=pickup.egg.visible and pickup.egg.global_position.distance_to(palm)<.002 and palm.distance_to(pickup.home.origin)>.12
   capture("egg-carry")
 key(false)
 check(contact and carried,"The glove reaches the tray and carries the same egg away")
 check(pickup.waiting and pickup.egg.visible and not prompt.visible,"Mikhail holds the egg while waiting for a look input")
 interact(controller)
 axis(JOY_AXIS_LEFT_X,-.65)
 axis(JOY_AXIS_RIGHT_Y,.09)
 w._input(InputEventMouseMotion.new())
 var start=w.player.position
 for i in 12:await physics_frame
 axis(JOY_AXIS_LEFT_X,0.)
 axis(JOY_AXIS_RIGHT_Y,0.)
 for i in 18:await physics_frame
 check(w.player.position.distance_to(start)>.05 and w.egg_event_start<0. and not w.audio.sanitar_laugh.playing,"Walking, stick drift, zero mouse motion and repeat presses leave the vision pending")
 check(w.winter.get_shader_parameter("level_light")==normal and w.district.store.fresh_eggs.visible,"Lighting and other eggs stay unchanged until the first fade finishes")
 key(true)
 var yaw=w.yaw
 if controller:
  axis(JOY_AXIS_RIGHT_X,.65)
  await physics_frame
  axis(JOY_AXIS_RIGHT_X,0.)
 elif DisplayServer.get_name()=="headless":
  # The headless display cannot capture the mouse. Test the same look path.
  w.rotate_view(motion.screen_relative*Vector2(.0024,.0022))
 else:
  w._input(motion)
 check(w.egg_event_start>0. and w.yaw!=yaw,"Start the vision on camera movement with "+("right stick" if controller else "mouse"))
 if w.egg_event_start>0.:await check_vision_controls()
 key(false)
 capture("egg-green")
 check(w.film.props.torch.visible and w.inspection==0. and w.speed<.01 and w.pickup.elapsed<0.,"Mikhail returns to flashlight idle after the vision")
 interact(not controller)
 check(w.egg_event_start==0. and not prompt.visible and not w.audio.sanitar_laugh.playing,"No second inspection or laugh")

func check_scene_change():
 var lens=w.lens.material
 check(lens.get_shader_parameter("sanitar").resource_path=="res://art/sanitar.jpg" and lens.get_shader_parameter("sanitar_mask").resource_path=="res://art/sanitar_mask.svg","Silhouette uses the original portrait and outline")
 var props=w.film.props
 var store=w.district.store
 check(props.stretcher.visible and not props.stretcher.is_ancestor_of(props.victim) and props.street_body!=null,"Orderly moves as the silhouette reaches full opacity")
 var surfaces=[w.winter,w.halo,w.sky,w.glazing,w.flakes_material,w.mist]+w.officer.materials.values()
 check(surfaces.all(func(mat):return mat.get_shader_parameter("level_light")==Vector3(.14,.46,.21)),"Green lighting on the scene and officer 100 ms after inspection")
 check(w.pickup.egg==null and w.pickup.elapsed<0. and store.pickup_eggs.all(func(egg):return not egg.visible),"The held egg and grab pose clear under the silhouette")
 var eggs=store.rotten_eggs.multimesh
 check(not store.fresh_eggs.visible and store.rotten_eggs.visible and eggs.mesh==props.shelf_egg and eggs.instance_count==2910,"Pocket egg in every tray")

func check_vision_controls():
 # W is held. Try changing view, pace and aim as well.
 var started=w.egg_event_start
 var laugh=w.audio.sanitar_laugh
 check(laugh.playing and laugh.stream.resource_path=="res://art/laugh+reverb.mp3" and not laugh.stream.loop,"Non-looping laugh starts with the silhouette")
 # Stop the sample early so a second trigger is observable at fixed FPS.
 laugh.stop()
 interact(not controller)
 var previous=Vector2.ZERO
 var full_frames=0
 var start=w.player.position
 var view=Vector2(w.yaw,w.pitch)
 var aim=w.inspection
 var motion=InputEventMouseMotion.new()
 motion.screen_relative=Vector2(80,45)
 var shift=InputEventKey.new()
 shift.physical_keycode=KEY_SHIFT
 shift.pressed=true
 w._input(shift)
 check(not w.fast_walk,"Shift ignored during the vision")
 var click=InputEventJoypadButton.new()
 click.button_index=JOY_BUTTON_LEFT_STICK
 click.pressed=true
 w._input(click)
 click.pressed=false
 w._input(click)
 var mouse=InputEventMouseButton.new()
 mouse.button_index=MOUSE_BUTTON_RIGHT
 mouse.pressed=true
 w._input(mouse)
 var locked=true
 for i in 135:
  if w.egg_event_start<=0.:break
  w._input(motion)
  var lens=w.lens.material
  var vision=lens.get_shader_parameter("vision")
  var elapsed=w.timer-started
  if i==60:capture("egg-vision")
  if i==0 and (vision.x>.01 or vision.y>.6):continuous=false
  if i>0 and (vision.y<=previous.y or vision.y-previous.y>.01 or absf(vision.x-previous.x)>.25):continuous=false
  if elapsed>=.099 and elapsed<=1.901:
   if vision.x!=1.:continuous=false
   if full_frames==0:check_scene_change()
   full_frames+=1
  if lens.get_shader_parameter("exposure")!=1. or w.winter.get_shader_parameter("torch_beam").is_zero_approx():continuous=false
  previous=vision
  await physics_frame
  if w.player.position.distance_to(start)>.001 or Vector2(w.yaw,w.pitch)!=view or w.inspection!=aim or w.fast_walk:locked=false
 mouse.pressed=false
 w._input(mouse)
 check(absf(w.timer-started-2.)<.018 and full_frames>=108,"Two seconds with uninterrupted full opacity between fades")
 check(continuous and previous.y>1. and previous.x<.1,"Silhouette grows smoothly from small to large and fades out once")
 check(locked and w.egg_event_start==0.,"Movement, view, run and aim locked throughout the vision")

func check_street_body():
 var props=w.film.props
 var store=w.district.store
 var pharmacy=w.district.dispensary
 var lights=w.energy.duplicate()
 var meshes=[]
 for child in store.interior.find_children("*","MeshInstance3D",true,false):
  meshes.append(weakref(child.mesh))
 var trays=weakref(store.rotten_eggs.multimesh)
 var body=props.street_body
 var voice=w.audio.street_reaction
 check(body!=null and body.visible and props.victim.is_visible_in_tree(),"Orderly appears on the street")
 if not body:return
 var bounds=props.victim.global_transform*props.victim.get_aabb()
 var road=w.district.floor_height(body.position,false)
 var offset=body.position-w.film.CAR
 check(absf(bounds.position.y-road-1.5)<.02 and absf(body.position.x)<2. and Vector2(offset.x,offset.z).length()<3.,"Soles hover 1.5 m above the road beside the patrol car")
 var axes=props.victim.global_basis
 check((-axes.x).is_equal_approx(Vector3.UP) and axes.y.is_equal_approx(Vector3.BACK),"Body stays vertical and faces along the rails")
 check(not props.stretcher.is_ancestor_of(props.victim) and not props.cot_contacts.is_visible_in_tree() and props.exhibit.is_visible_in_tree(),"Cot stays empty and the pocket egg moves with the body")
 var chest=body.global_position+Vector3.UP*1.14
 var origin=Vector3(chest.x,1.35,chest.z+2.5)
 var ray=PhysicsRayQueryParameters3D.create(origin,chest,1)
 var space=w.get_world_3d().direct_space_state
 check(space.intersect_ray(ray).get("collider")==body,"Flashlight can hit the visible body")
 w.player.position=Vector3(chest.x,road,chest.z+3.01)
 w.film.light_origin=origin
 w.film.beam=origin.direction_to(chest)
 w.film.beam_strength=8.4
 w.update_egg_event()
 check(body.visible and w.street_reaction_at<0. and w.winter.get_shader_parameter("level_light")!=Vector3.ONE,"Direct hit from 3.01 m leaves the body and green lighting in place")
 w.player.position.z=chest.z+3.
 w.film.light_origin=Vector3(5.8,1.05,24.7)
 w.film.beam=w.film.light_origin.direction_to(body.position+Vector3.UP*.15)
 w.update_egg_event()
 check(body.visible and not voice.playing,"Patrol car blocks the flashlight")
 w.film.light_origin=origin
 w.film.beam=Vector3.RIGHT
 w.update_egg_event()
 w.film.beam=Vector3.FORWARD
 w.update_egg_event()
 check(body.visible,"Level beam passes below the hovering body")
 w.film.beam=origin.direction_to(chest)
 w.film.beam_strength=0.
 w.update_egg_event()
 check(body.visible and not voice.playing,"No reaction when looking away or with the beam off")
 check(not store.closed and store.canopy_glow.visible and w.energy==lights and store.rotten_eggs.visible,"Misses leave the shop open and lit with rotten eggs")
 check(not pharmacy.opened and not w.vrach,"Vision and missed beams leave the pharmacy closed")
 w.film.beam_strength=8.4
 w.update_egg_event()
 check(pharmacy.opened and w.vrach,"A direct hit opens the pharmacy and brings in Vrach")
 check(not body.visible and not props.victim.is_visible_in_tree() and not props.exhibit.is_visible_in_tree(),"Direct hit at 3 m removes body and specimen together")
 check(space.intersect_ray(ray).is_empty(),"No invisible obstruction left on the road")
 check(not voice.playing and w.winter.get_shader_parameter("level_light")==Vector3.ONE,"Lighting resets immediately before Mikhail speaks")
 var hit_time=w.timer
 while not voice.playing and w.timer-hit_time<.6:await process_frame
 check(voice.playing and absf(w.timer-hit_time-.4)<.018 and voice.stream.loop_mode==AudioStreamWAV.LOOP_DISABLED,"Mikhail reacts after 400 ms")
 # The audio mixer runs on wall time even during fixed-fps checks.
 var deadline=Time.get_ticks_msec()+2500
 while voice.playing and Time.get_ticks_msec()<deadline:await process_frame
 check(not voice.playing,"The spoken line finishes")
 w.update_egg_event()
 check(not voice.playing,"Street reaction plays only once")
 for mat in [w.winter,w.halo,w.sky,w.glazing,w.flakes_material,w.mist]+w.officer.materials.values():
  if mat.get_shader_parameter("level_light")!=Vector3.ONE:check(false,"Normal lighting on "+mat.shader.resource_path)
 check(w.winter.get_shader_parameter("level_light")==Vector3.ONE,"Normal lighting restored")
 check(store.closed and store.dark_glass.visible and w.glazing.get_shader_parameter("shop_closed"),"Closed doors have dark frosted glass")
 for lateral in [-.58,0.,.58]:
  var start=Vector3(12.55,.045,store.DOOR_Z+lateral)
  check(w.player.test_move(Transform3D(Basis.IDENTITY,start),Vector3.RIGHT*1.9),"Closed doors block entry at "+str(lateral))
 for lateral in [-.58,0.,.58]:
  var start=Vector3(12.45,.025,pharmacy.DOOR_Z+lateral)
  check(not w.player.test_move(Transform3D(Basis.IDENTITY,start),Vector3.RIGHT*2.1),"Open pharmacy clears the entrance at "+str(lateral))
 check(store.canopy_lamps.size()==2 and not store.canopy_glow.visible and not w.audio.hum.playing,"Both canopy lights, halos and lamp hum switch off")
 for i in store.canopy_lamps:lights[i]=Vector4.ZERO
 check(w.energy==lights and w.flakes_material.get_shader_parameter("energy")==lights,"Only the grocery lamps switch off on the street and snow")
 for mat in [w.winter]+w.officer.materials.values():
  if not mat.get_shader_parameter("shop_closed") or mat.get_shader_parameter("energy")!=lights:check(false,"Storefront lighting on world and officer")
 check(not is_instance_valid(store.interior) and trays.get_ref()==null and not meshes.is_empty() and meshes.all(func(ref):return ref.get_ref()==null),"Interior meshes and egg instances released, including flashlight copies")

func walk(x,z,title):
 var target=frame*Vector3(x,0,z)
 var delta=target-w.player.position
 delta.y=0.
 w.yaw=atan2(-delta.x,-delta.z)
 key(true)
 var remaining=roundi(delta.length()*60./w.WALK_SPEED)
 for i in remaining:await physics_frame
 key(false)
 for i in 16:
  await physics_frame
 check(w.player.position.distance_to(target)<.09 and w.player.is_on_floor(),title+" "+str(w.player.position))

func run():
 w=load("res://street.tscn").instantiate()
 root.add_child(w)
 w.begin_play(true)
 w.player.position=frame*Vector3(3.1,.035,3.8)
 w.pitch=-.09
 for i in 10:await physics_frame
 check_targets()
 var tracks=w.tracks.current
 var line=w.audio.grocery_line
 await walk(3.1,.42,"Approach the threshold")
 check(not line.playing and not w.visited_grocery,"No remark on approach")
 await walk(3.1,-1.25,"Enter from pavement")
 check(line.playing and w.visited_grocery,"Mikhail speaks on entry")
 line.stop()
 await walk(3.1,-4.75,"Cross sales floor")
 check(not line.playing,"No repeat indoors")
 await walk(6.26,-4.75,"Sausage counter")
 await walk(6.26,-7.42,"Dairy")
 await walk(3.1,-7.42,"Aisle behind counter")
 await walk(3.1,-6.64,"Front of refrigerated cases")
 await walk(-2.01,-6.64,"Cheese counter")
 await walk(-2.01,-1.27,"Walk down canned foods aisle")
 await walk(-5.24,-1.27,"Front cross aisle")
 interact(false)
 interact(true)
 check(not w.interaction.visible and not w.audio.sanitar_laugh.playing,"F and A do nothing from the cross aisle")
 check(w.film.props.victim.visible and w.district.store.fresh_eggs.visible and w.egg_event_start<0.,"No early trigger")
 await walk(-5.24,-6.64,"Walk to egg shelves")
 await inspect_eggs()
 await walk(-8.52,-6.64,"Turn at bread rack")
 check(w.lens.material.get_shader_parameter("vision")==Vector2.ZERO,"Silhouette clears and restores the shop view")
 check(w.winter.get_shader_parameter("torch_beam").is_equal_approx(w.film.beam*w.film.beam_strength) and w.film.beam_strength>0.,"Live flashlight remains on")
 await walk(-8.52,-1.27,"Walk past loaves")
 await walk(3.1,-1.27,"Return to checkout")
 check(w.tracks.current==tracks,"No snow tracks indoors")
 for obstacle in [[-.36,-4.14],[-3.61,-4.14],[-6.86,-4.14],[5.79,-1.41],[7.33,-4.98],[-.93,-7.72],[-8.46,-7.62],[-5.5,-7.62]]:
  var pos=frame*Vector3(obstacle[0],.025,obstacle[1])
  check(w.player.test_move(Transform3D(Basis.IDENTITY,pos),Vector3.RIGHT*.1),"Solid fixture "+str(obstacle))
 await walk(3.1,3.8,"Exit through the same doors")
 check(not line.playing,"No remark on exit")
 await walk(3.1,-1.25,"Re-enter the grocery")
 check(not line.playing,"One remark per playthrough")
 var tint=w.winter.get_shader_parameter("level_light")
 check(tint!=null and tint.y>maxf(tint.x,tint.z) and tint.y<1.,"Dim green light persists")
 check(w.egg_event_start==0. and not w.audio.sanitar_laugh.playing,"No repeat vision or laugh on return")
 await check_street_body()
 w.audio.silence()
 w.queue_free()
 await create_timer(.14).timeout
 quit(1 if failed else 0)
