extends SceneTree
# Move the actual character through the open shop with ordinary WASD input.
var w
var failed=false
var frame=Transform3D(Basis(Vector3.UP,-PI/2),Vector3(14.23,0,38.44))

func _initialize():call_deferred("run")

func check(ok,title):
 print("PASS " if ok else "FAIL ",title)
 if not ok:failed=true

func key(down):
 var e=InputEventKey.new()
 e.keycode=KEY_W
 e.physical_keycode=KEY_W
 e.pressed=down
 Input.parse_input_event(e)
 Input.flush_buffered_events()

func walk(x,z,title):
 var target=frame*Vector3(x,0,z)
 var delta=target-w.player.position
 delta.y=0.
 w.yaw=atan2(-delta.x,-delta.z)
 key(true)
 for i in roundi(delta.length()*60./w.WALK_SPEED):await physics_frame
 key(false)
 for i in 16:await physics_frame
 check(w.player.position.distance_to(target)<.09 and w.player.is_on_floor(),title+" "+str(w.player.position))

func run():
 w=load("res://street.tscn").instantiate()
 root.add_child(w)
 w.begin_play(true)
 w.player.position=frame*Vector3(3.1,.035,3.8)
 w.pitch=-.09
 for i in 10:await physics_frame
 var tracks=w.tracks.current
 await walk(3.1,-1.25,"Enter from pavement")
 await walk(3.1,-4.75,"Cross sales floor")
 await walk(6.26,-4.75,"Juice counter")
 await walk(6.26,-7.42,"Dairy")
 await walk(3.1,-7.42,"Aisle behind counter")
 await walk(3.1,-6.64,"Front of refrigerated cases")
 await walk(-2.01,-6.64,"Cheese counter")
 await walk(-2.01,-1.27,"Walk down canned foods aisle")
 await walk(-5.24,-1.27,"Front cross aisle")
 await walk(-5.24,-6.64,"Walk to sausage counter")
 await walk(-8.52,-6.64,"Turn at bread rack")
 await walk(-8.52,-1.27,"Walk past loaves")
 await walk(3.1,-1.27,"Return to checkout")
 check(w.tracks.current==tracks,"No snow tracks indoors")
 for obstacle in [[-.36,-4.14],[-3.61,-4.14],[-6.86,-4.14],[5.79,-1.41],[8.13,-4.11],[-.93,-7.72],[-6.98,-7.72]]:
  var pos=frame*Vector3(obstacle[0],.025,obstacle[1])
  check(w.player.test_move(Transform3D(Basis.IDENTITY,pos),Vector3.RIGHT*.1),"Solid fixture "+str(obstacle))
 await walk(3.1,3.8,"Exit through the same doors")
 w.audio.silence()
 w.queue_free()
 await create_timer(.14).timeout
 quit(1 if failed else 0)
