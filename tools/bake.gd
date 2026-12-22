extends SceneTree
# Run with Godot from game/ using --headless --script ../tools/bake.gd
func _initialize():
 call_deferred("bake")
func bake():
 var world=load("res://street.tscn").instantiate()
 root.add_child(world)
 var out=FileAccess.open("../tools/scene.bin",FileAccess.WRITE)
 out.store_buffer(world.lamps.to_byte_array())
 for child in world.get_children():
  if child is MeshInstance3D and child.material_override==world.winter:
   var mesh=child.mesh
   var a=mesh.surface_get_arrays(0)
   out.store_32(a[0].size())
   out.store_32(a[Mesh.ARRAY_INDEX].size())
   out.store_buffer(a[0].to_byte_array())
   out.store_buffer(a[Mesh.ARRAY_INDEX].to_byte_array())
 out.store_32(0)
 out.close()
 print("Light count ",world.winter.get_shader_parameter("count"))
 quit()
