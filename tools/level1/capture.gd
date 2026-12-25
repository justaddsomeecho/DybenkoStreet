extends SceneTree
# Build the original scene once, collect its indexed surfaces and sample the rig.
# All transforms are recorded after posing, in world space. No packed scene is saved.
const ORDER = ["winter", "contact", "footprint", "vapour", "glazing", "halo", "storm"]
var folder = OS.get_environment("DYB_FILM")
var file: FileAccess
var objects = []
var w
var film

func _initialize():
 call_deferred("capture")

func put_transform(t: Transform3D):
 for axis in [t.basis.x, t.basis.y, t.basis.z, t.origin]:
  file.store_float(axis.x)
  file.store_float(axis.y)
  file.store_float(axis.z)

func collect(parent):
 for n in parent.get_children():
  if n==w.opening.focus_pass:continue # The offline renderer applies its own depth pass.
  if n is MeshInstance3D and n.material_override is ShaderMaterial:
   var label = n.material_override.shader.resource_path.get_file().get_basename()
   var kind = ORDER.find(label)
   assert(kind != -1, "Unknown material")
   objects.append([kind,n])
  collect(n)

func texture_data(im: Image, channels: int):
 im.clear_mipmaps()
 file.store_32(im.get_width())
 file.store_32(im.get_height())
 file.store_32(channels)
 file.store_buffer(im.get_data())

# The runtime draws each imported surface with its own albedo. Store the
# fitting keys and named skin bindings in the offline renderer's vertex format.
func officer_surface(node,arrays,actor):
 var vertices=arrays[Mesh.ARRAY_VERTEX]
 var normals=arrays[Mesh.ARRAY_NORMAL]
 var uv=PackedVector2Array()
 var colors=PackedColorArray()
 var mat=node.material_override
 var albedo=mat.get_shader_parameter("portrait")
 var image=albedo.get_image() if albedo else Image.create_empty(1,1,false,Image.FORMAT_RGBA8)
 if not albedo:image.fill(Color.WHITE)
 if image.is_compressed():image.decompress()
 image.convert(Image.FORMAT_RGBA8)
 texture_data(image,4)
 uv.resize(vertices.size())
 colors.resize(vertices.size())
 colors.fill(mat.get_shader_parameter("dye"))
 arrays[Mesh.ARRAY_COLOR]=colors
 arrays[Mesh.ARRAY_TEX_UV2]=uv
 if arrays[Mesh.ARRAY_TEX_UV]==null:arrays[Mesh.ARRAY_TEX_UV]=uv
 var shapes=node.mesh.surface_get_blend_shape_arrays(0)
 # Normalized blend shapes store absolute positions and normals.
 for j in shapes.size():
  var weight=node.get_blend_shape_value(j)
  for v in vertices.size():
   vertices[v]+=(shapes[j][Mesh.ARRAY_VERTEX][v]-arrays[Mesh.ARRAY_VERTEX][v])*weight
   normals[v]+=(shapes[j][Mesh.ARRAY_NORMAL][v]-arrays[Mesh.ARRAY_NORMAL][v])*weight
 arrays[Mesh.ARRAY_VERTEX]=vertices
 arrays[Mesh.ARRAY_NORMAL]=normals
 if node.skin:
  var indices=arrays[Mesh.ARRAY_BONES]
  for i in indices.size():indices[i]=actor.skeleton.find_bone(node.skin.get_bind_name(indices[i]))
  arrays[Mesh.ARRAY_BONES]=indices

func capture():
 w = load("res://street.tscn").instantiate()
 root.add_child(w)
 w.set_process(false)
 w.set_physics_process(false)
 film = w.film
 collect(w)
 objects.sort_custom(func(a,b):return a[0]<b[0])
 file = FileAccess.open(folder+"/reel.bin",FileAccess.WRITE)
 assert(file != null)
 file.store_32(w.winter.get_shader_parameter("count"))
 file.store_buffer(w.lamps.to_byte_array())
 file.store_buffer(w.energy.to_byte_array())
 var clearing=w.winter.get_shader_parameter("clearing")
 for i in 4:file.store_float(clearing[i])
 file.store_buffer(w.winter.get_shader_parameter("paths").to_byte_array())
 for path in ["noise.png","ment.png","print.jpg","grocery.png","coat.png","tailoring.png","relief.png","district.jpg","eyes.png","collar.png"]:
  var im = Image.new()
  var data = FileAccess.get_file_as_bytes("res://art/"+path)
  if path.ends_with(".jpg"):im.load_jpg_from_buffer(data)
  else:im.load_png_from_buffer(data)
  im.convert(Image.FORMAT_RGBA8)
  texture_data(im,4)
 var depths = FileAccess.get_file_as_bytes("res://art/lights.bin").decompress(384*384*192*2,FileAccess.COMPRESSION_ZSTD)
 texture_data(Image.create_from_data(384*12,384*16,false,Image.FORMAT_RG8,depths),2)
 file.store_32(objects.size())
 var actor=w.officer
 file.store_32(actor.joints.size())
 var triangles = 0
 for pair in objects:
  var a = pair[1].mesh.surface_get_arrays(0)
  var dynamic = pair[0]==0 and pair[1].get_parent()!=w
  var officer=actor.model.is_ancestor_of(pair[1])
  var skinned=officer and pair[1].skin!=null
  file.store_32(pair[0]+(8 if dynamic else 0)+(16 if skinned else 0)+(32 if officer else 0))
  if officer:officer_surface(pair[1],a,actor)
  file.store_32(a[0].size())
  file.store_32(a[Mesh.ARRAY_INDEX].size())
  for i in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_INDEX]:
   file.store_buffer(a[i].to_byte_array())
  if skinned:
   file.store_buffer(a[Mesh.ARRAY_BONES].to_byte_array())
   file.store_buffer(a[Mesh.ARRAY_WEIGHTS].to_byte_array())
  triangles += a[Mesh.ARRAY_INDEX].size()/3
 print("Captured ",triangles," triangles in ",objects.size()," surfaces and ",w.winter.get_shader_parameter("count")," lights")
 file.store_32(film.FRAMES)
 for frame in film.FRAMES:
  var t = frame/24.0
  film.direct(t)
  w.district.store.tick(t)
  put_transform(w.cam.global_transform.affine_inverse())
  put_transform(film.shadow_view(t))
  file.store_float(w.cam.fov)
  file.store_float(film.focus)
  file.store_float(film.iris)
  file.store_float(film.exposure)
  file.store_float(w.eyelids(t))
  var head = w.officer.head.global_transform
  for v in [w.cam.global_position,w.officer.global_position,head*Vector3(0,-.013,-.118),-head.basis.z,film.key,film.tint,film.light_origin,film.beam*film.beam_strength]:
   file.store_float(v.x)
   file.store_float(v.y)
   file.store_float(v.z)
  file.store_buffer(actor.sole_points().to_byte_array())
  file.store_buffer(actor.shadow_points().to_byte_array())
  file.store_float(film.gaze.x)
  file.store_float(film.gaze.y)
  for v in [film.expression(t),head.basis.y,head.basis.x]:
   file.store_float(v.x)
   file.store_float(v.y)
   file.store_float(v.z)
  for pair in objects:
   var n = pair[1]
   put_transform(n.global_transform if n.is_visible_in_tree() else Transform3D(Basis.IDENTITY, Vector3(0,-1000,0)))
  for i in actor.joints.size():
   put_transform(actor.skeleton.get_bone_global_pose(i)*actor.skeleton.get_bone_global_rest(i).affine_inverse())
 file.close()
 quit()
