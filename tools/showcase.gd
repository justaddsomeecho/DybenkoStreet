extends SceneTree
# Reproducible, real-time input takes. Capture at 60 Hz with --fixed-fps 60
# and --disable-render-loop. The optional start/end/step arguments let us
# sample a sequence or resume one without skipping animation or physics.
const FPS=60
const SHOTS={
 "pickup":[4.,0.,0.,0.,0.],
 "turn":[4.75,-1.05,16.96,-.065,-.145],
 "file":[3.5,0.,0.,0.,0.],
 "street":[6.25,1.56,38.52,-.193,-.094],
 "stride":[3.75,1.05,37.4,.0,-.093],
 "booth":[4.5,-6.46,-8.17,.728,-.073],
 "snow":[2.25,-8.84,-8.26,.0,-.156],
 "shop":[5.,9.2,41.54,-PI/2,-.091],
 "aisle":[3.75,17.1,37.12,-PI/2,-.158],
 "tram":[4.,3.45,preload("res://district.gd").TRAM.z+14.91,.295,-.09],
 "landing":[4.,-7.77,16.9,1.533,-.099]
}
var w
var out=OS.get_environment("DYB_SHOTS")
var shot
var active=false
var steps=[]

func _initialize():call_deferred("go")
func key(code,on):
 var e=InputEventKey.new()
 e.keycode=code
 e.physical_keycode=code
 e.pressed=on
 Input.parse_input_event(e)
 Input.flush_buffered_events()

func move_key(code,t,start,end):
 var pressed=t>=start and t<end
 if pressed==active:return
 key(code,pressed)
 active=pressed

func ramp(t,a,b):return smoothstep(a,b,t)
func perform(t,tick):
 match shot:
  "street":
   move_key(KEY_W,t,.18,5.57)
   w.fast_walk=t>1.92
   w.yaw=-.193+.315*ramp(t,1.18,4.32)-.42*ramp(t,4.48,6.65)
   w.pitch=-.094-.036*ramp(t,.96,2.38)+.084*ramp(t,4.88,6.73)
  "turn":
   # Walk, turn left and reverse. Stop briefly, then aim.
   move_key(KEY_W,t,.03,1.31)
   if tick==58:key(KEY_A,true)
   if tick==111:key(KEY_S,true)
   if tick==132:key(KEY_A,false)
   if tick==191:key(KEY_S,false)
   w.inspect_mouse=t>3.32
   w.yaw=-.065+.224*ramp(t,.34,2.1)-.113*ramp(t,2.19,4.7)
   w.pitch=-.145+.088*ramp(t,1.57,2.61)+.076*ramp(t,3.4,4.63)
  "stride":
   move_key(KEY_W,t,.0,4.)
   w.fast_walk=t>1.66
  "booth":
   move_key(KEY_W,t,.06,1.39)
   w.inspect_mouse=t>.95 and t<3.86
   w.yaw=.728+.095*ramp(t,1.2,2.53)-.082*ramp(t,2.79,4.6)
   w.pitch=-.073+.198*ramp(t,1.08,2.54)-.23*ramp(t,2.59,4.06)
  "snow":
   move_key(KEY_W,t,.0,3.)
   w.fast_walk=true
  "shop":
   move_key(KEY_W,t,0.,4.51)
   w.yaw=-PI/2-.31*ramp(t,3.8,5.87)
   w.pitch=-.091+.068*ramp(t,.23,1.6)-.105*ramp(t,2.17,4.57)
  "aisle":
   move_key(KEY_W,t,0.,1.72)
   w.inspect_mouse=t>.89 and t<3.38
   w.yaw=-PI/2-.257*ramp(t,1.1,3.9)
   w.pitch=-.158+.206*ramp(t,1.01,2.51)-.125*ramp(t,2.61,3.8)
  "tram":
   move_key(KEY_W,t,.0,2.85)
   w.yaw=.295+.207*ramp(t,1.,2.46)-.712*ramp(t,2.8,4.6)
   w.pitch=-.09+.191*ramp(t,1.41,3.91)
  "landing":
   move_key(KEY_W,t,.04,2.24)
   w.inspect_mouse=t>1.46 and t<3.61
   w.yaw=1.533-.44*ramp(t,1.39,3.61)
   w.pitch=-.099+.13*ramp(t,.79,2.03)-.207*ramp(t,2.68,4.36)

# Two cutaways show the actual foot contacts, free hand and coat in profile.
# All of the other exploration shots use the normal shoulder camera.
func track(t):
 var center=w.officer.global_position
 if shot=="stride":
  center+=Vector3(0,.927,-.22)
  var angle=.58-.813*ramp(t,-1.,4.55)
  var ray=Vector3(cos(angle),.061,-sin(angle))
  w.cam.position=center+ray*(3.52-.31*ramp(t,0.,3.9))
  w.cam.look_at(center)
  w.cam.fov=35.5
 elif shot=="snow":
  center+=Vector3(.0,.27,-.031)
  w.cam.position=center+Vector3(1.47,.28,-.48+.85*ramp(t,-.87,2.9))
  w.cam.look_at(center)
  w.cam.fov=31.5

func go():
 var args=OS.get_cmdline_user_args()
 if args.size()==0 or not SHOTS.has(args[0]) or out=="":
  push_error("Specify DYB_SHOTS and select a take from "+str(SHOTS.keys()))
  quit(1)
  return
 shot=args[0]
 var setup=SHOTS[shot]
 var length=roundi(setup[0]*FPS)
 var first=int(args[1]) if args.size()>1 else 0
 var end=mini(int(args[2]),length) if args.size()>2 else length
 var stride=maxi(1,int(args[3])) if args.size()>3 else 1
 DirAccess.make_dir_recursive_absolute(out)
 w=load("res://street.tscn").instantiate()
 root.add_child(w)
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 w.set_process(false)
 w.set_physics_process(false)
 await process_frame
 var intro=shot in ["file","pickup"]
 var entry=4.25 if shot=="pickup" else 8.25
 if not intro:
  w.begin_play(true)
  w.timer=3.
  w.player.position=Vector3(setup[1],0,setup[2])
  w.yaw=setup[3]
  w.pitch=setup[4]
  w.previous_facing=w.yaw
  w.facing=w.yaw
  w.officer.rotation.y=w.yaw
  w.previous_position=w.player.position
  w.gait.reset(w.player.position,w.yaw)
 for index in end:
  var t=index/float(FPS)
  if intro:
   w.opening.display(entry+t)
   w.opening.cue=-1
   w.update_effects(entry+t)
  else:
   perform(t,index)
   w._physics_process(1./FPS)
   w._process(1./FPS)
   track(t)
   if w.gait.planted>=0:
    var i=w.gait.planted
    var foot=w.gait.anchor[i]+Vector3(0,0,-.055).rotated(Vector3.UP,w.gait.heading[i])
    var snow=absf(foot.x)>5.67 and w.district.snow_edge(foot)>.22
    steps.append([index,i,w.speed,snow])
  # Flush camera and skeleton transforms before manually drawing the frame.
  await process_frame
  if index%30==0:print(shot," ",index," ",w.player.position," speed ",w.speed," camera ",w.camera_distance)
  if index<first or (index-first)%stride:continue
  RenderingServer.force_draw(false,1./FPS)
  var target=out+"/%s-%04d.jpg"%[shot,index]
  if root.get_texture().get_image().save_jpg(target,.97)!=OK:
   push_error("Unable to capture "+target)
   quit(1)
   return
 if end==length:
  var logbook=FileAccess.open(out+"/"+shot+".json",FileAccess.WRITE)
  logbook.store_string(JSON.stringify({"frames":end,"fps":FPS,"steps":steps}))
  logbook.close()
 w.audio.silence()
 quit()
