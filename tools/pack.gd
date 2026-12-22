extends SceneTree
func _initialize():
 var src=FileAccess.get_file_as_bytes("../tools/depth.bin")
 assert(src.size()==384*384*192*2)
 var out=FileAccess.open("res://art/lights.bin",FileAccess.WRITE)
 out.store_buffer(src.compress(FileAccess.COMPRESSION_ZSTD))
 out.close()
 quit()
