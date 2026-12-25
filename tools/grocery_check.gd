extends SceneTree
# Move the actual character through the open shop with ordinary WASD input.
var w
var failed=false
var visions=0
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

func check_targets():
 var store=w.district.store
 var origin=frame*Vector3(-5.4,1.35,-5.64)
 var near=frame*Vector3(-5.4,.02,-5.32)
 for target in [Vector3(-5.5,1.26,-7.62),Vector3(-8.46,1.26,-7.62),Vector3(-6.98,2.25,-7.58),Vector3(-6.98,1.28,-7.54)]:
  var dir=origin.direction_to(frame*target)
  check(store.beam_on_eggs(near,origin,dir),"Flashlight reaches egg display "+str(target))
 var far=frame*Vector3(-5.4,.02,-4.1)
 check(not store.beam_on_eggs(far,far+Vector3.UP*1.25,Vector3.RIGHT),"Out of range")
 check(not store.beam_on_eggs(near,origin,Vector3.LEFT),"Pointing away")
 var blocked=frame*Vector3(-6.12,1.28,-4.92)
 check(not store.beam_on_eggs(frame*Vector3(-5.79,.02,-4.67),blocked,blocked.direction_to(frame*Vector3(-8.46,1.28,-7.62))),"Next aisle blocks the beam")

func check_scene_change():
 var lens=w.lens.material
 check(lens.get_shader_parameter("sanitar").resource_path=="res://art/sanitar.jpg" and lens.get_shader_parameter("sanitar_mask").resource_path=="res://art/sanitar_mask.svg","Silhouette uses the original portrait and outline")
 var props=w.film.props
 var store=w.district.store
 check(props.stretcher.visible and not props.stretcher.is_ancestor_of(props.victim) and props.street_body!=null,"Orderly moves as the silhouette reaches full opacity")
 for mat in [w.winter,w.halo,w.sky,w.glazing,w.flakes_material,w.mist]:
  var tint=mat.get_shader_parameter("level_light")
  if tint==null or tint.y<=maxf(tint.x,tint.z):check(false,"Green lighting on "+mat.shader.resource_path)
 var eggs=store.rotten_eggs.multimesh
 check(not store.fresh_eggs.visible and store.rotten_eggs.visible and eggs.mesh==props.shelf_egg and eggs.instance_count==2910,"Pocket egg in every tray")

func check_vision_controls():
 # W is already held on approach. Try changing view, pace and aim as well.
 visions+=1
 var started=w.egg_event_start
 var laugh=w.audio.sanitar_laugh
 check(laugh.playing and laugh.stream.resource_path=="res://art/laugh+reverb.mp3" and not laugh.stream.loop,"Non-looping laugh starts with the silhouette")
 # Stop the sample early so a second trigger is observable at fixed FPS.
 laugh.stop()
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
 w.film.beam_strength=8.4
 w.update_egg_event()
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
 check(store.canopy_lamps.size()==2 and not store.canopy_glow.visible and not w.audio.hum.playing,"Both canopy lights, halos and lamp hum switch off")
 for i in store.canopy_lamps:lights[i]=Vector4.ZERO
 check(w.energy==lights and w.flakes_material.get_shader_parameter("energy")==lights,"Only the grocery lamps stop illuminating the street and snow")
 for mat in [w.winter]+w.officer.materials.values():
  if not mat.get_shader_parameter("shop_closed") or mat.get_shader_parameter("energy")!=lights:check(false,"Shop lighting disabled on world and officer")
 check(not is_instance_valid(store.interior) and trays.get_ref()==null and not meshes.is_empty() and meshes.all(func(ref):return ref.get_ref()==null),"Interior meshes and egg instances released, including flashlight copies")

func walk(x,z,title):
 var target=frame*Vector3(x,0,z)
 var delta=target-w.player.position
 delta.y=0.
 w.yaw=atan2(-delta.x,-delta.z)
 key(true)
 var remaining=roundi(delta.length()*60./w.WALK_SPEED)
 while remaining>0:
  await physics_frame
  remaining-=1
  if w.egg_event_start>0.:
   await check_vision_controls()
   if w.egg_event_start>0.:break
   # The vision stopped the player. Resume the route from rest with W held.
   remaining=roundi(w.player.position.distance_to(target)*60./w.WALK_SPEED)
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
 check(not w.audio.sanitar_laugh.playing,"No laugh before the egg interaction")
 check(w.film.props.victim.visible and w.district.store.fresh_eggs.visible and w.egg_event_start<0.,"No early trigger")
 await walk(-5.24,-6.64,"Walk to egg shelves")
 check(visions==1,"One continuous silhouette")
 check(not w.audio.sanitar_laugh.playing,"Laugh does not restart")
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
 check(visions==1 and w.egg_event_start==0. and not w.audio.sanitar_laugh.playing,"No repeat vision or laugh on return")
 await check_street_body()
 w.audio.silence()
 w.queue_free()
 await create_timer(.14).timeout
 quit(1 if failed else 0)
