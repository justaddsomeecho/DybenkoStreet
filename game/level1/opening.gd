extends Control
# The soundtrack is the master clock. The director animates the actual street,
# including the very same player body and camera used for free movement.
const ASPECT=1920./888.
const MIX=preload("res://level1/mix.wav")
var sound=AudioStreamPlayer.new()
var clock=0.
var english=false
var cues=JSON.parse_string(FileAccess.get_file_as_string("res://level1/cues.json"))
var cue=-1
var film
var lens
var focus_pass:MeshInstance3D
var briefing=true
var started=false
var latency=0.
var has_audio=AudioServer.get_driver_name()!="Dummy"
var fade=1.

func start(director,post):
 film=director
 lens=post
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 briefing=film==film.w.film
 sound.stream=MIX if briefing else film.MIX
 if not briefing:cues=JSON.parse_string(FileAccess.get_file_as_string(film.CAPTIONS))
 sound.volume_db=-1.5
 add_child(sound)
 focus_pass=film.w.cam.get_node_or_null("Surface reflections")
 if not focus_pass:make_focus_pass()
 film.w.cam.near=.016
 film.w.cam.far=180.
 display(0.)

func make_focus_pass():
 focus_pass=MeshInstance3D.new()
 focus_pass.name="Focus pull"
 focus_pass.mesh=QuadMesh.new()
 focus_pass.mesh.size=Vector2(2,2)
 focus_pass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 focus_pass.extra_cull_margin=180.
 focus_pass.material_override=ShaderMaterial.new()
 focus_pass.material_override.shader=preload("res://level1/focus.gdshader")
 focus_pass.material_override.set_shader_parameter("field",preload("res://art/noise.png"))
 focus_pass.material_override.render_priority=-127
 film.w.cam.add_child(focus_pass)

func advance(dt):
 if not started:
  started=true
  if has_audio:
   latency=AudioServer.get_output_latency()
   sound.play()
  return false
 var t=clock+dt
 if has_audio and sound.playing:
  t=maxf(clock,sound.get_playback_position()+AudioServer.get_time_since_last_mix()-latency)
 if t>=film.DURATION:return true
 display(t)
 return false

func display(t):
 clock=t
 film.direct(t)
 var w=film.w
 var viewport_size=get_viewport_rect().size.max(Vector2.ONE)
 var ratio=viewport_size.x/maxf(viewport_size.y,1.)
 # Keep the original framing inside a 2.16:1 aperture on any monitor.
 w.cam.fov=rad_to_deg(2.*atan(tan(deg_to_rad(w.cam.fov)*.5)*maxf(1.,ASPECT/ratio)))
 w.winter.set_shader_parameter("key_position",film.key)
 w.winter.set_shader_parameter("key_tint",film.tint)
 if not briefing:film.actor.lighting(w.winter)
 focus_pass.material_override.set_shader_parameter("focus",film.focus)
 focus_pass.material_override.set_shader_parameter("iris",film.iris)
 var blur=Vector2(film.iris,film.iris/maxf(.01,film.focus))
 w.halo.set_shader_parameter("lens_blur",blur)
 w.glazing.set_shader_parameter("lens_blur",blur)
 lens.set_shader_parameter("exposure",film.exposure)
 fade=1.-smoothstep(0.,.6667,t)+smoothstep(film.DURATION-.8333,film.DURATION-.0833,t)
 cue=-1
 for i in cues.size():
  if t>=cues[i][0] and t<cues[i][1]:
   cue=i
   break
 queue_redraw()

func finish(skipped):
 sound.stop()
 # Keep the camera's opaque depth pass during free exploration. Only the
 # focus pull is specific to the opening, so hand off with a closed iris.
 focus_pass.material_override.set_shader_parameter("iris",0.)
 film.w.halo.set_shader_parameter("lens_blur",Vector2.ZERO)
 film.w.glazing.set_shader_parameter("lens_blur",Vector2.ZERO)
 focus_pass.name="Surface reflections"
 lens.set_shader_parameter("exposure",1.)
 film.w.cam.near=.04
 film.w.cam.far=175.
 film.w.cam.fov=54.
 film=null
 if skipped:
  hide()
  queue_free()
 else:
  fade=1.
  queue_redraw()
  var tween=create_tween()
  tween.tween_method(reveal,1.,0.,.43)
  tween.tween_callback(queue_free)

func reveal(value):
 fade=value
 queue_redraw()

func line(text,point,px,alpha,bold=false):
 var font=ThemeDB.fallback_font
 var ink=Color(Color.WHITE,alpha)
 draw_string_outline(font,point,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color(0,0,0,.68*alpha))
 if bold:draw_string_outline(font,point,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,1,ink)
 draw_string(font,point,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)

func title(start_time,end_time,name_text,detail,y=562):
 if clock<start_time or clock>=end_time:return
 var dt=clock-start_time
 var alpha=1.-smoothstep(-.32,0.,clock-end_time)
 var pos=Vector2(125,y)
 line(name_text,pos+Vector2(-2,68),57,alpha*smoothstep(.08,.4,dt),true)
 line(detail,pos+Vector2(0,117),27,alpha*smoothstep(.26,.59,dt))

func _draw():
 if film!=null and size.x>0. and size.y>0.:
  var rect=size.min(Vector2(size.y*ASPECT,size.x/ASPECT))
  var gap=(size-rect)*.5
  draw_rect(Rect2(Vector2.ZERO,Vector2(size.x,gap.y)),Color.BLACK)
  draw_rect(Rect2(Vector2(0,size.y-gap.y),Vector2(size.x,gap.y)),Color.BLACK)
  draw_rect(Rect2(Vector2.ZERO,Vector2(gap.x,size.y)),Color.BLACK)
  draw_rect(Rect2(Vector2(size.x-gap.x,0),Vector2(gap.x,size.y)),Color.BLACK)
  var scale_factor=rect.x/1920.
  draw_set_transform(gap,0,Vector2.ONE*scale_factor)
  if not briefing:
   title(.35,3.52,"OLEG" if english else "ОЛЕГ","DOCTOR" if english else "ВРАЧ")
  elif clock<4.05:
   title(.78,4.05,"LENINGRAD" if english else "ЛЕНИНГРАД","17 DECEMBER 1988  ·  02:15" if english else "17 ДЕКАБРЯ 1988  ·  02:15",648)
  else:
   title(8.61,11.55,"MIKHAIL" if english else "МИХАИЛ","INVESTIGATOR" if english else "СЛЕДОВАТЕЛЬ")
  if cue>=0:
   var entry=cues[cue]
   var text=entry[5 if english else 4]
   var width=ThemeDB.fallback_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,39).x
   var y=851.+minf(96.,gap.y/scale_factor)
   line(text,Vector2(960.-width*.5,y),39,smoothstep(0.,.065,clock-entry[0])*smoothstep(0.,.09,entry[1]-clock))
  draw_set_transform(Vector2.ZERO)
 if fade>0.:draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,fade))
