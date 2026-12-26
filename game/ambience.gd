extends Node
const Ambulance=preload("res://ambulance.gd")
var motor=AudioStreamPlayer3D.new()
var powder=[preload("res://art/snow0.wav"),preload("res://art/snow1.wav"),preload("res://art/snow2.wav")]
var paving=[preload("res://art/heel0.wav"),preload("res://art/heel1.wav"),preload("res://art/heel2.wav")]
var footsteps=[]
var current_step=0
var wind=AudioStreamPlayer.new()
var heartbeat=AudioStreamPlayer.new()
var heartbeat_tick=-1.
var heartbeat_cursor=0.
var latency=0.
var grocery_line=AudioStreamPlayer.new()
var sanitar_laugh=AudioStreamPlayer.new()
var street_reaction=AudioStreamPlayer.new()
var kiosk_knock=AudioStreamPlayer3D.new()
var kiosk_reply=AudioStreamPlayer3D.new()
var bell=AudioStreamPlayer3D.new()
var hum=AudioStreamPlayer3D.new()
var next_bell=11.4
var variant=0
func _ready():
 motor.stream=preload("res://art/idle.wav")
 motor.position=Ambulance.street(Ambulance.IDLE)
 motor.unit_size=3.6
 motor.max_distance=31.
 motor.volume_db=-23.
 add_child(motor)
 if AudioServer.get_driver_name()!="Dummy":motor.play()
 wind.stream=preload("res://art/wind.wav")
 wind.volume_db=-18
 add_child(wind)
 heartbeat.stream=preload("res://art/heartbeat.wav")
 heartbeat.volume_db=-1.5
 add_child(heartbeat)
 sanitar_laugh.stream=preload("res://art/laugh+reverb.mp3")
 add_child(sanitar_laugh)
 grocery_line.stream=preload("res://art/grocery_entry.wav")
 street_reaction.stream=preload("res://art/street_reaction.wav")
 for line in [grocery_line,street_reaction]:
  line.volume_db=-2.
  add_child(line)
 kiosk_knock.stream=preload("res://art/kiosk_knock.wav")
 kiosk_knock.max_polyphony=3
 kiosk_knock.volume_db=-4.
 kiosk_reply.stream=preload("res://art/kiosk_reply.wav")
 kiosk_reply.volume_db=-2.
 var shutter=preload("res://kiosk.gd").SHUTTER
 kiosk_knock.position=shutter+Vector3(0,1.4,.2)
 kiosk_reply.position=shutter+Vector3(.32,1.57,0)
 for source in [kiosk_knock,kiosk_reply]:
  source.unit_size=3.
  source.max_distance=14.
  add_child(source)
 # A stride at the faster pace lasts less than the recorded heel tail.
 # Leave the previous sample playing when the next boot touches down.
 for i in 3:
  var heel=AudioStreamPlayer.new()
  footsteps.append(heel)
  add_child(heel)
 hum.stream=preload("res://art/hum.wav")
 hum.volume_db=-24
 hum.position=Vector3(10.98,2.7,43.1)
 hum.unit_size=2
 hum.max_distance=13
 add_child(hum)
 bell.stream=preload("res://art/bell.wav")
 bell.position=Vector3(1.6,2.,4.73)
 bell.unit_size=4
 bell.volume_db=-16
 bell.max_distance=57
 add_child(bell)
func begin():
 if AudioServer.get_driver_name()=="Dummy":return
 create_tween().tween_property(motor,"volume_db",-10.,.65)
 wind.volume_db=-60.
 wind.play()
 hum.play()
 create_tween().tween_property(wind,"volume_db",-18.,.55)
func start_heartbeat(t):
 heartbeat_tick=t
 heartbeat_cursor=0.
 heartbeat.pitch_scale=50./75.
 latency=AudioServer.get_output_latency()
 heartbeat.play()

func heartbeat_time(t,distance):
 # The source loop is 75 BPM. Change speed without restarting a beat.
 var bpm=lerpf(110.,50.,smoothstep(2.,16.,distance))
 heartbeat_cursor+=(t-heartbeat_tick)*heartbeat.pitch_scale
 heartbeat_tick=t
 heartbeat.pitch_scale=bpm/75.
 if AudioServer.get_driver_name()=="Dummy":return heartbeat_cursor
 # The mixer reports source seconds, while latency is in wall seconds.
 return heartbeat.get_playback_position()+(AudioServer.get_time_since_last_mix()-latency)*heartbeat.pitch_scale

func advance(p,t,buzz):
 if AudioServer.get_driver_name()=="Dummy":return
 var indoors=smoothstep(13.45,16.3,p.x) if get_parent().district.indoors(p) else 0.
 if t>.55:wind.volume_db=-18.-16.*indoors
 motor.volume_db=-10.-13.*indoors
 hum.volume_db=(-24 if buzz>.5 else -47)-9.*indoors
 if t>next_bell:
  next_bell=t+randf_range(42.,75.)
  bell.play()
func land(on_snow,speed):
 if AudioServer.get_driver_name()=="Dummy":return
 variant=(variant+randi_range(1,2))%3
 var heel=footsteps[current_step]
 current_step=(current_step+1)%footsteps.size()
 heel.stream=(powder if on_snow else paving)[variant]
 heel.pitch_scale=randf_range(.91,1.025)+.055*smoothstep(1.7,2.7,speed)
 heel.volume_db=lerpf(-24.,-13.8,smoothstep(.02,2.7,speed))
 heel.play()

func silence():
 for source in [wind,heartbeat,hum,bell,motor,grocery_line,sanitar_laugh,street_reaction,kiosk_knock,kiosk_reply]+footsteps:source.stop()
