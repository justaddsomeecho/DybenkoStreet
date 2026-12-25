extends SceneTree
# Convert Blender's packed arrays to a native resource once at build time.
func _initialize():
 var file=FileAccess.open(ProjectSettings.globalize_path("res://").path_join("../.ment-build/ment.bin"),FileAccess.READ)
 if not file:
  push_error("Run tools/ment.py in Blender first.")
  quit(1)
  return
 var n=file.get_32()
 var count=file.get_32()
 var a=[]
 a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=file.get_buffer(n*12).to_vector3_array()
 a[Mesh.ARRAY_NORMAL]=file.get_buffer(n*12).to_vector3_array()
 a[Mesh.ARRAY_COLOR]=file.get_buffer(n*16).to_color_array()
 a[Mesh.ARRAY_TEX_UV]=file.get_buffer(n*8).to_vector2_array()
 a[Mesh.ARRAY_TEX_UV2]=file.get_buffer(n*8).to_vector2_array()
 a[Mesh.ARRAY_BONES]=file.get_buffer(n*16).to_int32_array()
 a[Mesh.ARRAY_WEIGHTS]=file.get_buffer(n*16).to_float32_array()
 a[Mesh.ARRAY_INDEX]=file.get_buffer(count*4).to_int32_array()
 # The Blender exporter appends the source filename after the index buffer.
 var source=file.get_buffer(file.get_length()-file.get_position()).get_string_from_utf8()
 if not source.ends_with(".blend"):
  push_error("Missing Blender source name. Rebuild ment.bin with tools/ment.py.")
  quit(1)
  return
 var model=ArrayMesh.new()
 model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 assert(model.get_surface_count()==1 and file.get_position()==file.get_length())
 model.resource_name="Mikhail | "+source
 print("Officer mesh ",n," vertices, ",count/3," triangles, bounds ",model.get_aabb())
 quit(ResourceSaver.save(model,"res://art/ment.res",ResourceSaver.FLAG_COMPRESS))
