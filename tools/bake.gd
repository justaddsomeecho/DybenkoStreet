extends SceneTree
# Run with Godot from game/ using --headless --script ../tools/bake.gd
func _initialize():
 call_deferred("bake")
func bake():
 var world=load("res://street.tscn").instantiate()
 root.add_child(world)
 var out=FileAccess.open("../tools/scene.bin",FileAccess.WRITE)
 out.store_buffer(world.lamps.to_byte_array())
 # Bake both storefronts with their leaves in the lit, open position.
 var pharmacy=world.district.dispensary
 pharmacy.open_doors()
 var store=world.district.store
 var geometry=world.get_children()+store.interior.get_children()
 for door in store.doors+pharmacy.doors:geometry.append_array(door.get_children())
 for child in geometry:
  if child is MeshInstance3D and child.visible and child.material_override==world.winter:
   var mesh=child.mesh
   var a=mesh.surface_get_arrays(0)
   out.store_32(a[0].size())
   out.store_32(a[Mesh.ARRAY_INDEX].size())
   out.store_buffer((child.global_transform*a[0]).to_byte_array())
   out.store_buffer(a[Mesh.ARRAY_INDEX].to_byte_array())
 out.store_32(0)
 out.close()
 print("Light count ",world.winter.get_shader_parameter("count"))
 quit()
