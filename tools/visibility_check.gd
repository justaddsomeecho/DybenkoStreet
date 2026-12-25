extends SceneTree
# Run with --disable-render-loop and a graphics display. Compare a frozen
# view with all layers to the same image after the grocery doorway test.
func _initialize():call_deferred("exercise")

func equivalent(a:PackedByteArray,b:PackedByteArray):
 if a==b:return true
 # Quantizing the filtered shadow edge can round a channel up or down
 # by one level. Reject larger changes or a change to an extended area.
 var changed=0
 if a.size()!=b.size():return false
 for j in a.size():
  if a[j]==b[j]:continue
  if absi(a[j]-b[j])>1:return false
  changed+=1
 print("Single-level channel differences ",changed," of ",a.size())
 return changed*1000<a.size()

func exercise():
 var w=load("res://street.tscn").instantiate()
 root.add_child(w)
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 w.begin_play(true)
 w.set_process(false)
 w.set_physics_process(false)
 w.officer.hide()
 w.film.props.torch.hide()
 var out=OS.get_environment("DYB_SHOTS")
 var failed=false
 var saved=0
 var views=[
  [3.43,35.,0.],[-7.,-9.,.73],[19.1,39.7,3.01],[3.25,8.5,.4],[-8.05,16.3,1.52],
  [10.,41.54,-1.57],[13.2,41.54,-1.17],[14.12,41.5,-1.57],[15.2,41.54,1.44],
  [16.,41.75,-1.36],[18.6,43.56,1.22],[18.04,36.69,2.2],[15.94,40.31,.27],
  [12.42,36.6,-2.62],[14.985,31.12,3.11],[20.,37.55,-.33]]
 for index in views.size():
  var state=views[index]
  w.cam.position=Vector3(state[0],1.53,state[1])
  w.cam.rotation=Vector3(-.14,state[2],0.)
  w.cam.fov=52.
  w.film.beam=-w.cam.basis.z
  w.film.light_origin=w.cam.to_global(Vector3(-.27,-.23,-.32))
  w.film.beam_strength=5.
  w.update_effects(44.2)
  var shadow=w.torch_shadows.light
  var originals=[w.cam.cull_mask,shadow.cull_mask]
  var frames=[]
  var counts=[]
  for bypass in [true,false]:
   for i in 2:
    var camera=[w.cam,shadow][i]
    camera.cull_mask=originals[i]
    if bypass:
     camera.set_cull_mask_value(w.district.Grocery.EXTERIOR,true)
     camera.set_cull_mask_value(w.district.Grocery.INTERIOR,true)
   await process_frame
   RenderingServer.force_draw(false,1./60.)
   frames.append(root.get_texture().get_image())
   counts.append(root.get_render_info(0,1)+w.torch_shadows.viewport.get_render_info(0,1))
  saved+=counts[0]-counts[1]
  var ok=equivalent(frames[0].get_data(),frames[1].get_data())
  if not ok:
   failed=true
   if out!="":
    for i in 2:frames[i].save_png(out+"/portal-%d-%d.png"%[index,i])
  print("PASS " if ok else "FAIL ",index," at ",state," saved ",counts[0]-counts[1]," triangles")
 if saved<=0:failed=true
 w.audio.silence()
 quit(1 if failed else 0)
