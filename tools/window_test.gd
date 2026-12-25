extends SceneTree
func _initialize():call_deferred("exercise")

# Exercise the full input path, including the root window shortcut.
func send_key(code,down,alt=false,physical_only=false,echo=false):
 var key=InputEventKey.new()
 if not physical_only:key.keycode=code
 key.physical_keycode=code
 key.alt_pressed=alt
 key.pressed=down
 key.echo=echo
 Input.parse_input_event(key)
 Input.flush_buffered_events()

func round_trip(code,physical_only=false):
 var previous=root.mode
 var size=root.size
 var screen=DisplayServer.screen_get_size(root.current_screen)
 send_key(code,true)
 send_key(code,false)
 await create_timer(.15).timeout
 if root.mode!=previous:return false
 send_key(KEY_ALT,true)
 # Some backends report the held Alt separately from the Enter event.
 send_key(code,true,not physical_only,physical_only)
 await create_timer(.35).timeout
 print(OS.get_keycode_string(code)," physical only ",physical_only," mode ",root.mode," size ",root.size," screen ",screen)
 if root.mode!=Window.MODE_FULLSCREEN or root.size!=screen:return false
 send_key(code,true,true,physical_only,true)
 send_key(code,true,true,physical_only)
 send_key(code,false,true,physical_only)
 await create_timer(.15).timeout
 if root.mode!=Window.MODE_FULLSCREEN or root.size!=screen:return false
 # Hold Alt across two distinct presses of Enter.
 send_key(code,true,true,physical_only)
 send_key(code,false,true,physical_only)
 send_key(KEY_ALT,false)
 await create_timer(.35).timeout
 print(OS.get_keycode_string(code)," restored mode ",root.mode," size ",root.size)
 return root.mode==previous and root.size==size

func exercise():
 var w=load("res://street.tscn").instantiate()
 root.add_child(w)
 await create_timer(.35).timeout
 if not await round_trip(KEY_ENTER) or not await round_trip(KEY_KP_ENTER,true):
  push_error("Alt+Enter failed during the opening")
  quit(1)
  return
 w.begin_play(true)
 root.mode=Window.MODE_MAXIMIZED
 await create_timer(.35).timeout
 if not await round_trip(KEY_KP_ENTER) or not await round_trip(KEY_ENTER,true):
  push_error("Alt+Enter failed during gameplay")
  quit(1)
  return
 root.mode=Window.MODE_WINDOWED
 await create_timer(.35).timeout
 await process_frame
 RenderingServer.force_draw(false,1./60.)
 var out=OS.get_environment("DYB_SHOTS")
 if out!="":root.get_texture().get_image().save_png(out+"/start.png")
 var mouse=InputEventMouseMotion.new()
 mouse.screen_relative=Vector2(40,25)
 w._input(mouse)
 print("Mouse: ",w.yaw," / ",w.pitch," capture mode ",Input.mouse_mode)
 var key=InputEventKey.new()
 key.pressed=true
 key.keycode=KEY_ESCAPE
 key.alt_pressed=false
 w._input(key)
 RenderingServer.force_draw(false,1./60.)
 if out!="":root.get_texture().get_image().save_png(out+"/hint.png")
 print("Single Esc visibility ",w.exit_prompt.visible)
 w.last_escape=Time.get_ticks_msec()-1600
 w._input(key)
 print("Previous Esc expired ",not w.quitting)
 w._input(key)
 print("Double Esc ",w.quitting)
 if not w.quitting:quit(1)
