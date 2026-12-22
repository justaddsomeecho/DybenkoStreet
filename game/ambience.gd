extends Node
const Ambulance=preload("res://ambulance.gd")
var motor=AudioStreamPlayer3D.new()
var powder=[preload("res://art/snow0.wav"),preload("res://art/snow1.wav"),preload("res://art/snow2.wav")]
var paving=[preload("res://art/heel0.wav"),preload("res://art/heel1.wav"),preload("res://art/heel2.wav")]
var footsteps=AudioStreamPlayer.new()
var wind=AudioStreamPlayer.new()
var bell=AudioStreamPlayer3D.new()
var hum=AudioStreamPlayer3D.new()
var next_bell=11.4
var step_index=0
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
 add_child(footsteps)
 footsteps.max_polyphony=3
 footsteps.volume_db=-15.6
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
func advance(phase,p,t,buzz):
 if AudioServer.get_driver_name()=="Dummy":return
 var indoors=smoothstep(13.45,16.3,p.x) if p.z>27.6 and p.z<48.3 else 0.
 if t>.55:wind.volume_db=-18.-16.*indoors
 motor.volume_db=-10.-13.*indoors
 hum.volume_db=(-24 if buzz>.5 else -47)-9.*indoors
 var current=floori((phase+.39)/PI)
 if current!=step_index:
  step_index=current
  variant=(variant+randi_range(1,2))%3
  var on_snow=abs(p.x)>5.35 and get_parent().district.snow_edge(p)>0.
  footsteps.stream=(powder if on_snow else paving)[variant]
  footsteps.pitch_scale=randf_range(.90,1.02)
  footsteps.play()
 if t>next_bell:
  next_bell=t+randf_range(42.,75.)
  bell.play()
func silence():
 for source in [wind,hum,bell,footsteps,motor]:source.stop()
