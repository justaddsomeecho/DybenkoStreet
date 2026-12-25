extends SceneTree
# GPU integration test for the hand-held light. Use a horizontal beam well
# above the rooftops so only the three known test surfaces can be in view.
func _initialize():call_deferred("exercise")

func meters(pixel):
 return ((pixel.r8-192.)*4096.+(pixel.g8-192.)*64.+pixel.b8-192.)/8192.

func exercise():
 var w=load("res://street.tscn").instantiate()
 root.add_child(w)
 w.begin_play(true)
 w.set_process(false)
 w.set_physics_process(false)
 var shadow=w.torch_shadows
 if not shadow.viewport:
  push_error("light_check requires a rendering display")
  quit(1)
  return
 var sheet=preload("res://batch.gd").new(shadow.viewport.get_child(1).material_override)
 var origin=Vector3(0,100.,0)
 sheet.quad(origin+Vector3(0,0,-12.125),Vector3.RIGHT*5.,Vector3.UP*5.,Color.WHITE)
 sheet.quad(origin+Vector3(-.72,.38,-2.14),Vector3.RIGHT*.145,Vector3.UP*.135,Color.WHITE)
 sheet.quad(origin+Vector3(.854,-1.,-5.458),Vector3.RIGHT*.255,Vector3.UP*.4,Color.WHITE)
 var cards=sheet.finish(shadow.viewport,"Distance targets")
 w.film.light_origin=origin
 w.film.beam=Vector3.FORWARD
 w.film.beam_strength=5.
 w.update_effects(54.)
 for i in 4:await RenderingServer.frame_post_draw
 var map=shadow.viewport.get_texture().get_image()
 if OS.get_environment("DYB_SHOTS"):
  map.save_png(OS.get_environment("DYB_SHOTS")+"/depth.png")
 var fails=0
 for target in [Vector3(0,0,-12.125),Vector3(-.72,.38,-2.14),Vector3(.854,-1.,-5.458),Vector3(.854,1.,-5.458)]:
  var uv=Vector2(.5,.5)+Vector2(target.x,-target.y)*(-w.winter.get_shader_parameter("torch_projection")/target.z)
  var value=map.get_pixelv(Vector2i(uv*Vector2(map.get_size())))
  var reference=12.125 if target.y==1. else -target.z
  var actual=meters(value)
  print("Target ",reference," m. Read ",actual," m at ",uv,". Encoded ",value)
  if absf(actual-reference)>.002:fails+=1
 cards.hide()
 for i in 2:await RenderingServer.frame_post_draw
 map=shadow.viewport.get_texture().get_image()
 print("Sky ",meters(map.get_pixelv(map.get_size()/2)))
 if meters(map.get_pixelv(map.get_size()/2))<31.9:fails+=1
 # Compare the center of the same receiving surface, first fully lit,
 # then behind an occluder. Also catch precision loss in the GPU decoder.
 var receiver=preload("res://batch.gd").new(w.winter)
 receiver.quad(origin+Vector3(0,0,-5.514),Vector3.RIGHT*8.,Vector3.UP*5.,Color(.58,.58,.58))
 var target=receiver.finish(w,"Neutral target")
 var proxy=MeshInstance3D.new()
 proxy.mesh=target.mesh
 proxy.material_override=cards.material_override
 shadow.viewport.add_child(proxy)
 var stop=preload("res://batch.gd").new(cards.material_override)
 stop.quad(origin+Vector3(0,0,-2.14),Vector3.RIGHT*.15,Vector3.UP*.15,Color.WHITE)
 var flag=stop.finish(shadow.viewport,"Occluder")
 w.cam.transform=Transform3D(Basis.IDENTITY,origin)
 var levels=[]
 for covered in [false,true]:
  flag.visible=covered
  for i in 3:await RenderingServer.frame_post_draw
  var frame=root.get_texture().get_image()
  var center=frame.get_size()/2
  var level=0.
  for x in range(-9,10):
   for y in range(-9,10):
    level+=frame.get_pixelv(center+Vector2i(x,y)).get_luminance()
  levels.append(level/361.)
 print("Unobstructed and shadowed target luminance ",levels)
 if levels[0]-levels[1]<.22:fails+=1
 if fails:
  push_error(str(fails)+" incorrect flashlight probes")
  quit(1)
  return
 print("PASS flashlight depth encoding, projection and visible shadows")
 w.shutdown()
