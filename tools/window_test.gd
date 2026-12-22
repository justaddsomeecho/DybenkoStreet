extends SceneTree
func _initialize():call_deferred("exercise")
func exercise():
 var w=load("res://street.tscn").instantiate()
 root.add_child(w)
 w.begin_play(true)
 await process_frame
 await RenderingServer.frame_post_draw
 var out=OS.get_environment("DYB_SHOTS")
 if out!="":root.get_texture().get_image().save_png(out+"/start.png")
 var mouse=InputEventMouseMotion.new()
 mouse.screen_relative=Vector2(40,25)
 w._input(mouse)
 print("Mouse: ",w.yaw," / ",w.pitch," capture mode ",Input.mouse_mode)
 var key=InputEventKey.new()
 key.keycode=KEY_ENTER
 key.pressed=true
 key.alt_pressed=true
 print("Initial window mode: ",root.mode)
 w._input(key)
 await process_frame
 await process_frame
 print("Fullscreen mode: ",root.mode)
 w._input(key)
 await process_frame
 await process_frame
 print("Windowed mode: ",root.mode)
 key.keycode=KEY_ESCAPE
 key.alt_pressed=false
 w._input(key)
 await RenderingServer.frame_post_draw
 if out!="":root.get_texture().get_image().save_png(out+"/hint.png")
 print("Single Esc visibility ",w.exit_prompt.visible)
 w.last_escape=Time.get_ticks_msec()-1600
 w._input(key)
 print("Previous Esc expired ",not w.quitting)
 w._input(key)
 print("Double Esc ",w.quitting)
