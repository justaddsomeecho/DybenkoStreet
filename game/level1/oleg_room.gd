extends Node3D
# Temporary sets below the street. Coordinates are local to the examination table.
const Batch=preload("res://batch.gd")
const ENAMEL=Color("#b7c8b3")
const IRON=Color("#424438")
const RUST=Color("#87513a")
const BLACK=Color("#171e1c")
const BRASS=Color("#aa9357")
const SHELL=Vector3(0,1.009,-.55)
const BURST=35.04
var b
var bench=Node3D.new()
var cellar=Node3D.new()
var eggs=Node3D.new()
var source
var fragments=[]
var mist
var slide
var leak
var rng=RandomNumberGenerator.new()

func build(w):
 name="Oleg's memory"
 position=Vector3(19,-14,-5)
 rng.seed=198847
 add_child(bench)
 add_child(cellar)
 # A separate pool of light keeps the doorway visible behind the table.
 var tiles=w.winter.duplicate()
 tiles.set_shader_parameter("key_position",position+Vector3(.34,2.38,2.34))
 tiles.set_shader_parameter("key_tint",Vector3(1.7,2.4,1.9))
 b=Batch.new(tiles)
 b.quad(Vector3.ZERO,Vector3.RIGHT*3.3,Vector3.FORWARD*9.,Color("#716e5b"),100)
 b.box(Vector3(0,2.79,1.7),Vector3(6.6,.15,12.),Color("#544f46"),1)
 for side in [-1,1]:
  wall(Vector3(3.2*side,0,0),-side*PI/2,6.4)
  wall(Vector3(1.95*side,0,3.2),PI,2.5)
  wall(Vector3(1.12*side,0,6.2),-side*PI/2,6.)
  b.box(Vector3(.685*side,1.08,3.2),Vector3(.1,2.16,.22),IRON,4)
  for i in 3:
   var p=Vector3(side*(2.85-.24*i),2.41,0)
   b.rod(p+Vector3.FORWARD*3.2,p+Vector3.BACK*3.2,.091,RUST,-1,14,4)
   for j in 6:
    var collar=p+Vector3.BACK*(j-2.6)
    b.rod(collar,collar+Vector3.BACK*.057,.113,IRON,-1,16,7)
  for i in 5:
   var x=side*(.91+i*.132)
   b.rod(Vector3(x,0,3.06),Vector3(x,2.71,3.06),.033,IRON,-1,10,4)
   b.rod(Vector3(x,1.29,3.06),Vector3(x,1.37,3.06),.049,RUST,-1,10,4)
 wall(Vector3(0,0,-3.2),0.,6.4)
 wall(Vector3(0,0,9.),PI,2.3)
 b.box(Vector3(0,2.41,3.2),Vector3(1.45,.64,.19),IRON,1)
 b.box(Vector3(0,2.27,3.08),Vector3(.48,.16,.04),BLACK)
 b.quad(Vector3(0,2.27,3.055),Vector3.LEFT*.208,Vector3.UP*.065,ENAMEL,69,.85)
 for z in [-1.4,1.5,4.7,7.5]:
  b.box(Vector3(0,2.614,z),Vector3(1.65,.18,.35),IRON,4)
  for dz in [-.076,.076]:
   b.rod(Vector3(-.72,2.504,z+dz),Vector3(.72,2.504,z+dz),.032,ENAMEL,-1,12,0,1.5 if z>2. else .27)
 # Cast-iron radiator, drain and exposed water main.
 for i in 22:
  var x=-2.83+i*.069
  b.box(Vector3(x,.48,2.95),Vector3(.045,.76,.19),IRON,4)
 for y in [.18,.78]:
  b.rod(Vector3(-3.2,y,2.96),Vector3(-1.28,y,2.96),.06,RUST,-1,12,4)
 for i in 8:b.box(Vector3(1.27+i*.041,.004,.55),Vector3(.019,.007,.32),BLACK,7)
 b.finish(self,"Tiled isolation room")
 b=Batch.new(w.winter)
 table()
 lab()
 b.finish(bench,"Microscope and sample rack")
 slide=MeshInstance3D.new()
 slide.mesh=QuadMesh.new()
 slide.mesh.size=Vector2(3.,2.)
 slide.material_override=ShaderMaterial.new()
 slide.material_override.shader=preload("res://level1/slide.gdshader")
 slide.material_override.set_shader_parameter("field",preload("res://art/noise.png"))
 slide.position=Vector3(0,1.6,-2.)
 bench.add_child(slide)
 b=Batch.new(w.winter)
 table()
 for side in [-1,1]:
  b.push(Vector3(2.71*side,0,-.4),Vector3(0,-side*PI/2,0))
  for x in [-1.56,0.,1.56]:
   for z in [-.28,.28]:b.box(Vector3(x,1.07,z),Vector3(.052,2.14,.053),IRON,4)
  for y in [.26,.82,1.38,1.94]:
   b.box(Vector3(0,y,0),Vector3(3.17,.052,.57),IRON,4)
   for j in 14:
    var p=Vector3((j-6.5)*.212,y+.027,0)
    bottle(p,rng.randf_range(.153,.32))
  b.pop()
 cellar.add_child(eggs)
 var glow=ShaderMaterial.new()
 glow.shader=preload("res://level1/eggs.gdshader")
 glow.set_shader_parameter("field",preload("res://art/noise.png"))
 glow.set_shader_parameter("cracks",w.winter.get_shader_parameter("shell_cracks"))
 for row in 6:
  for col in range(-8,9):
   var p=SHELL+Vector3(col*.102,0,-row*.114)
   b.rod(p-Vector3.UP*.054,p-Vector3.UP*.028,.032,IRON,.043,12,4)
   var egg=MeshInstance3D.new()
   egg.mesh=w.film.props.shelf_egg
   egg.material_override=glow
   egg.position=p
   egg.rotation=Vector3(rng.randf_range(-.24,.24),rng.randf()*TAU,PI/2+rng.randf_range(-.24,.24))
   egg.scale=Vector3.ONE*rng.randf_range(1.27,1.49)
   eggs.add_child(egg)
   if row==0 and col==0:
    source=egg
    egg.scale=Vector3.ONE*1.68
    egg.rotation=Vector3(0,1.34,PI/2)
 b.finish(cellar,"Incubation racks")
 for i in 22:
  b=Batch.new(w.winter)
  b.oval(Vector3.ZERO,Vector3(.011,.005,.002)*rng.randf_range(.45,1.4),Color("#caba87"),0,6,3,.6)
  var chip=b.finish(cellar,"Shell fragment")
  fragments.append([chip,Vector3(rng.randf_range(-1.3,1.3),rng.randf_range(.32,2.55),rng.randf_range(.06,1.64))])
 b=Batch.new(ShaderMaterial.new())
 b.material.shader=preload("res://level1/mist.gdshader")
 b.material.set_shader_parameter("field",preload("res://art/noise.png"))
 for i in 32:
  var direction=Vector3(rng.randf_range(-.48,.48),rng.randf_range(-.21,.56),rng.randf_range(.45,1.31))
  b.quad(direction,Vector3.RIGHT*.01,Vector3.UP*.01,Color.WHITE,i,rng.randf())
 mist=b.finish(cellar,"Rupture")
 mist.position=SHELL
 mist.extra_cull_margin=4.
 b=Batch.new(w.winter)
 for side in [-1,1]:
  b.push(Vector3(side*.184,1.021,-.085),Vector3(0,-side*.75,0))
  b.oval(Vector3.ZERO,Vector3(.076,.009,.025),Color("#544020"),7,24)
  for i in 15:
   var length=rng.randf_range(.009,.17)
   var pos=Vector3(rng.randf_range(-.061,.061),0.,-.022)
   var end=pos+Vector3(0,-length,-length*.21)
   b.rod(pos,end,.008,Color("#4f3d16"),.003,7,7)
   b.oval(end,Vector3(.004,.009,.004),Color("#836129"),7)
  b.pop()
 leak=b.finish(bench,"Overflow")

func wall(p,yaw,width):
 b.push(p,Vector3(0,yaw,0))
 b.box(Vector3(0,1.36,-.056),Vector3(width,2.73,.11),Color("#948d74"),1)
 b.box(Vector3(0,.788,0),Vector3(width,1.576,.034),Color("#617c72"),101)
 for h in [.06,1.59,2.61]:
  b.box(Vector3(0,h,.024),Vector3(width,.068,.058),IRON,4)
 for i in 12:
  var x=rng.randf_range(-width*.48,width*.48)
  var h=rng.randf_range(.05,.46)
  b.box(Vector3(x,2.58-h*.5,.003),Vector3(rng.randf_range(.007,.04),h,.004),Color("#696445"),1)
 b.pop()

func table():
 b.box(Vector3(0,.917,-.87),Vector3(1.94,.075,.87),Color("#698076"),4)
 for side in [-1,1]:
  for z in [-.51,-1.23]:
   var p=Vector3(.88*side,0,z)
   b.rod(p,p+Vector3.UP*.91,.032,IRON,-1,12,7)
  b.box(Vector3(0,.957,-.87+side*.399),Vector3(1.94,.014,.026),BRASS,7)
 b.box(Vector3(0,.21,-.87),Vector3(1.81,.043,.74),IRON,4)

func bottle(p,h):
 b.rod(p,p+Vector3.UP*h,.058,Color("#553618"),.057,13,7,0.,true)
 b.rod(p+Vector3.UP*h,p+Vector3.UP*(h+.052),.037,BLACK,-1,12,7,0.,true)
 b.quad(p+Vector3(0,h*.53,.06),Vector3.RIGHT*.046,Vector3.UP*h*.215,ENAMEL,170+rng.randi_range(0,5))

func lab():
 b.push(Vector3(-.035,.96,-.72))
 b.box(Vector3(0,.022,0),Vector3(.28,.044,.21),BLACK,7)
 b.rod(Vector3(0,.03,.072),Vector3(0,.34,.084),.033,IRON,-1,18,7)
 b.rod(Vector3(0,.34,.084),Vector3(0,.38,-.037),.037,BLACK,-1,18,7)
 b.box(Vector3(0,.175,-.048),Vector3(.212,.022,.174),BLACK,7)
 b.box(Vector3(0,.19,-.052),Vector3(.115,.006,.052),ENAMEL,7,1.)
 b.oval(Vector3(0,.196,-.052),Vector3(.021,.005,.014),Color("#574626"),7)
 for side in [-1,1]:
  b.rod(Vector3(0,.265,.074),Vector3(.076*side,.265,.074),.036,BRASS,.041,20,7,0.,true)
 b.rod(Vector3(0,.23,-.064),Vector3(0,.366,-.06),.019,BRASS,.037,20,7)
 b.rod(Vector3(0,.366,-.06),Vector3(0,.47,.008),.031,BLACK,-1,20,7)
 b.rod(Vector3(0,.47,.008),Vector3(0,.556,.072),.019,BRASS,-1,16,7)
 b.rod(Vector3(0,.533,.055),Vector3(0,.563,.077),.029,BLACK,-1,18,7,0.,true)
 for i in 7:
  var p=Vector3(.25+i*.06,0,-.081)
  b.rod(p,p+Vector3.UP*.25,.021,ENAMEL,-1,12,7,.21,true)
  b.rod(p,p+Vector3.UP*rng.randf_range(.06,.17),.022,Color("#5a461e"),-1,12,7)
  b.rod(p+Vector3.UP*.245,p+Vector3.UP*.27,.022,BRASS,-1,12,7,0.,true)
 for h in [.02,.18]:
  b.box(Vector3(.43,h,-.081),Vector3(.457,.018,.081),IRON,7)
 for i in 4:bottle(Vector3(-.27-i*.168,0,-.12),.18+.012*i)
 b.pop()

func show_time(t,beat):
 bench.visible=t<20.
 cellar.visible=t>=20.
 slide.visible=t>=12. and t<16.65
 slide.material_override.set_shader_parameter("clock",t)
 source.visible=t<BURST
 source.material_override.set_shader_parameter("beat",beat)
 var age=maxf(0.,t-BURST)
 mist.visible=age>0. and age<4.
 mist.material_override.set_shader_parameter("age",age)
 for pair in fragments:
  var chip=pair[0]
  chip.visible=age>0. and age<.91
  if chip.visible:
   chip.position=SHELL+pair[1]*age+Vector3.DOWN*4.9*age*age
   chip.rotation=pair[1]*age*11.
   if chip.position.y<.956 and chip.position.z<-.44:chip.position.y=.956
