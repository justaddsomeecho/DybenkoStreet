extends RefCounted
# The flashlight follows the hand, including the wrist lag and IK correction.
# Share mesh buffers with the street. A separate world prevents a viewport
# texture feedback loop and excludes snow, halos and the light's own reflector.
const SIZE=640
const FOV=56.
var viewport:SubViewport
var light:Camera3D
var moving=[]
var material:ShaderMaterial

func prepare(w):
 if DisplayServer.get_name()=="headless":return
 viewport=SubViewport.new()
 viewport.name="Flashlight depth"
 viewport.size=Vector2i(SIZE,SIZE)
 viewport.own_world_3d=true
 viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
 viewport.disable_3d=false
 w.add_child(viewport)
 light=Camera3D.new()
 light.near=.038
 light.far=31.98
 light.fov=FOV
 light.environment=Environment.new()
 light.environment.background_mode=Environment.BG_COLOR
 light.environment.background_color=Color.WHITE
 viewport.add_child(light)
 light.current=true
 var depth=ShaderMaterial.new()
 depth.shader=preload("res://torch_depth.gdshader")
 material=w.winter
 for source in w.find_children("*","MeshInstance3D",true,false):
  if source.material_override!=material or w.officer.is_ancestor_of(source):continue
  if w.film.props.torch.is_ancestor_of(source):continue
  var proxy=MeshInstance3D.new()
  proxy.mesh=source.mesh
  proxy.layers=source.layers
  proxy.material_override=depth
  proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  viewport.add_child(proxy)
  proxy.transform=source.global_transform
  if source.get_parent()!=w:moving.append([source,proxy])
 material.set_shader_parameter("torch_depth",viewport.get_texture())
 material.set_shader_parameter("torch_projection",.5/tan(deg_to_rad(FOV)*.5))

func release_branch(branch):
 # These proxies share their source meshes in the flashlight's separate viewport.
 for i in range(moving.size()-1,-1,-1):
  if branch.is_ancestor_of(moving[i][0]):
   moving[i][1].hide()
   moving[i][1].queue_free()
   moving.remove_at(i)

func update(film):
 if not viewport:return
 if film.beam_strength<.01 or film.beam.length_squared()<.5:
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  return
 for pair in moving:
  pair[1].visible=pair[0].is_visible_in_tree()
  pair[1].transform=pair[0].global_transform
 var axes=Basis.looking_at(film.beam,Vector3.UP)
 light.transform=Transform3D(axes,film.light_origin)
 film.w.district.store.update_visibility(light)
 material.set_shader_parameter("torch_right",axes.x)
 material.set_shader_parameter("torch_down",-axes.y)
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
