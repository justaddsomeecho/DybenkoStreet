extends SceneTree
# Exercise the real input path without requiring a controller on the build host.
const DEVICE=2
var w
var failed=false

func _initialize():call_deferred("exercise")

func check(ok,title):
 print("PASS " if ok else "FAIL ",title)
 if not ok:failed=true

func axis(index,value):
 var event=InputEventJoypadMotion.new()
 event.axis=index
 event.axis_value=value
 event.device=DEVICE
 Input.parse_input_event(event)
 Input.flush_buffered_events()

func button(index,pressed):
 var event=InputEventJoypadButton.new()
 event.device=DEVICE
 event.button_index=index
 event.pressed=pressed
 Input.parse_input_event(event)
 Input.flush_buffered_events()

func frames(count):
 for i in count:await physics_frame

func exercise():
 w=load("res://street.tscn").instantiate()
 root.add_child(w)
 var yaw=w.yaw
 axis(JOY_AXIS_LEFT_Y,-1.)
 axis(JOY_AXIS_RIGHT_X,1.)
 await frames(15)
 check(w.opening!=null and w.yaw==yaw and w.phase==0.,"Sticks locked during the opening")
 axis(JOY_AXIS_LEFT_Y,0.)
 axis(JOY_AXIS_RIGHT_X,0.)
 button(JOY_BUTTON_START,true)
 check(w.exit_prompt.visible and "START" in w.exit_prompt.text and not w.quitting,"START prompts during opening")
 button(JOY_BUTTON_START,true)
 check(not w.quitting,"Holding START does not confirm")
 button(JOY_BUTTON_START,false)
 w.last_escape=Time.get_ticks_msec()-1600
 await frames(3)
 check(not w.exit_prompt.visible,"Exit prompt expires")
 w.begin_play(true)
 w.player.position=Vector3(0,.02,36.)
 w.yaw=0.
 w.pitch=0.
 await frames(10)
 var origin=w.player.position
 axis(JOY_AXIS_LEFT_X,.10)
 axis(JOY_AXIS_RIGHT_Y,.12)
 await frames(20)
 check(w.player.position.distance_to(origin)<.01 and w.pitch==0.,"Centred sticks ignore drift")
 axis(JOY_AXIS_LEFT_X,0.)
 axis(JOY_AXIS_RIGHT_Y,0.)
 axis(JOY_AXIS_LEFT_Y,-.59)
 await frames(60)
 axis(JOY_AXIS_LEFT_Y,0.)
 await frames(15)
 check(absf(origin.z-w.player.position.z-.97)<.04,"Half speed with partial tilt")
 origin=w.player.position
 axis(JOY_AXIS_LEFT_X,1.)
 axis(JOY_AXIS_LEFT_Y,-1.)
 await frames(60)
 axis(JOY_AXIS_LEFT_X,0.)
 axis(JOY_AXIS_LEFT_Y,0.)
 await frames(15)
 var delta=w.player.position-origin
 check(delta.x>1.3 and delta.z< -1.3 and absf(delta.length()-1.94)<.04,"Diagonal stick speed capped at walking speed")
 button(JOY_BUTTON_LEFT_STICK,true)
 button(JOY_BUTTON_LEFT_STICK,true)
 button(JOY_BUTTON_LEFT_STICK,false)
 axis(JOY_AXIS_LEFT_Y,-1.)
 await frames(30)
 check(absf(w.player.velocity.length()-2.70)<.01,"LS toggles once and stays fast after release")
 axis(JOY_AXIS_LEFT_Y,-.59)
 await frames(20)
 check(absf(w.player.velocity.length()-1.35)<.02,"Fast walking respects partial stick tilt")
 button(JOY_BUTTON_LEFT_STICK,true)
 button(JOY_BUTTON_LEFT_STICK,false)
 axis(JOY_AXIS_LEFT_Y,-1.)
 await frames(20)
 check(absf(w.player.velocity.length()-1.94)<.01,"Second LS tap restores normal walking")
 axis(JOY_AXIS_LEFT_Y,0.)
 await frames(15)
 axis(JOY_AXIS_RIGHT_X,1.)
 await frames(30)
 axis(JOY_AXIS_RIGHT_X,0.)
 check(absf(w.yaw+1.325)<.06,"Right stick turns camera right")
 axis(JOY_AXIS_RIGHT_Y,-1.)
 await frames(36)
 check(is_equal_approx(w.pitch,.82),"Right stick up stops at upper limit")
 axis(JOY_AXIS_RIGHT_Y,1.)
 await frames(70)
 check(is_equal_approx(w.pitch,-1.03),"Right stick down stops at lower limit")
 axis(JOY_AXIS_RIGHT_Y,0.)
 w.yaw=PI/2.
 origin=w.player.position
 axis(JOY_AXIS_LEFT_Y,-1.)
 await frames(60)
 check(w.player.position.x<origin.x-1.69,"Stick movement follows camera yaw")
 axis(JOY_AXIS_LEFT_Y,0.)
 w.pitch=-.12
 axis(JOY_AXIS_TRIGGER_LEFT,1.)
 await frames(40)
 check(w.inspection==1. and w.cam.fov<43. and w.film.beam_strength>8.,"Trigger raises and focuses the light")
 button(JOY_BUTTON_LEFT_STICK,true)
 var aimed_heading=w.facing
 axis(JOY_AXIS_LEFT_X,1.)
 await frames(30)
 check(w.walking_direction.x>.9 and absf(angle_difference(aimed_heading,w.facing))<.05,"Sidestep keeps the beam on target")
 check(absf(w.player.velocity.length()-1.08)<.01,"Inspection keeps its careful pace with fast walking selected")
 button(JOY_BUTTON_LEFT_STICK,false)
 Input.joy_connection_changed.emit(DEVICE,false)
 await frames(15)
 axis(JOY_AXIS_LEFT_X,0.)
 check(w.player.velocity.length()<.05,"Unplugging stops movement")
 await frames(20)
 check(w.inspection==0. and w.cam.fov>48.,"Disconnect releases inspection")
 var mouse=InputEventMouseButton.new()
 mouse.button_index=MOUSE_BUTTON_RIGHT
 mouse.pressed=true
 w._input(mouse)
 await frames(30)
 check(w.inspection==1.,"Right mouse raises the light")
 mouse.pressed=false
 w._input(mouse)
 await frames(35)
 check(w.inspection==0.,"Right mouse release lowers the light")
 axis(JOY_AXIS_LEFT_Y,0.)
 button(JOY_BUTTON_START,true)
 check(not w.quitting and w.exit_prompt.visible,"Late second press starts a new exit window")
 button(JOY_BUTTON_START,false)
 button(JOY_BUTTON_START,true)
 check(w.quitting,"Two distinct START presses exit")
 if failed:quit(1)
 else:print("All controller checks passed")
