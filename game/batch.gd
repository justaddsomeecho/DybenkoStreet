extends RefCounted
# Build a single indexed mesh per rigid object or street section.
const PI2=TAU
var vertices:=PackedVector3Array()
var normals:=PackedVector3Array()
var colors:=PackedColorArray()
var uvs:=PackedVector2Array()
var data:=PackedVector2Array()
var indices:=PackedInt32Array()
var transform:=Transform3D.IDENTITY
var stack=[]
var material:Material
var shade:=1.0
func _init(mat):
 material=mat
func push(p:Vector3,rotation=Vector3.ZERO):
 stack.append(transform)
 transform=transform*Transform3D(Basis.from_euler(rotation),p)
func pop():
 transform=stack.pop_back()
func vertex(p:Vector3,n:Vector3,c:Color,uv:Vector2,k:Vector2,ao=1.0):
 vertices.append(transform*p)
 normals.append(transform.basis*n)
 colors.append(Color(c,shade*ao))
 uvs.append(uv)
 data.append(k)
func face(a,b,c,d):
 indices.append(a)
 indices.append(b)
 indices.append(c)
 indices.append(c)
 indices.append(d)
 indices.append(a)
func quad(p:Vector3,u:Vector3,v:Vector3,c:Color,kind=0,emit=0.0,base=1.0):
 var n=u.cross(v).normalized()
 var i=vertices.size()
 var k=Vector2(kind,emit)
 vertex(p-u-v,n,c,Vector2(0,1),k,base)
 vertex(p-u+v,n,c,Vector2(0,0),k)
 vertex(p+u+v,n,c,Vector2(1,0),k)
 vertex(p+u-v,n,c,Vector2(1,1),k,base)
 face(i,i+1,i+2,i+3)
func signboard(p,w,h,idx,emit=0.0,c=Color.WHITE):
 quad(p,Vector3(w*.5,0,0),Vector3(0,h*.5,0),c,20+idx,emit)
func box(p:Vector3,size:Vector3,c:Color,k=0,e=0.0,base=1.0):
 var x=Vector3(size.x*.5,0,0)
 var y=Vector3(0,size.y*.5,0)
 var z=Vector3(0,0,size.z*.5)
 quad(p+z,x,y,c,k,e,base)
 quad(p-z,-x,y,c,k,e,base)
 quad(p+x,-z,y,c,k,e,base)
 quad(p-x,z,y,c,k,e,base)
 quad(p+y,x,-z,c,k,e)
 quad(p-y,x,z,c,k,e,base)
func rod(a:Vector3,b:Vector3,r:float,c:Color,end=-1.0,sides=7,k=0,e=0.0,cap=false):
 var dir=(b-a).normalized()
 var right=dir.cross(Vector3.UP if abs(dir.y)<.96 else Vector3.RIGHT).normalized()
 var front=right.cross(dir)
 if end<0: end=r
 var start=vertices.size()
 for j in range(sides+1):
  var t=float(j)/sides
  var n=right*cos(t*TAU)+front*sin(t*TAU)
  vertex(a+r*n,n,c,Vector2(t,1),Vector2(k,e))
  vertex(b+end*n,n,c,Vector2(t,0),Vector2(k,e))
  var i=start+2*j
  if j: face(i-2,i-1,i+1,i)
 if cap:
  for j in range(1,sides-1):
   var i=start+2*j
   indices.append_array(PackedInt32Array([start,i,i+2,start+1,i+3,i+1]))
# Horizontal elliptical sections [y, radius x, radius z, z offset, x offset, occlusion].
func loft(p:Vector3,rings:Array,c:Color,k=0,sides=32,fold=0.0,e=0.0):
 var start=vertices.size()
 for row in rings.size():
  var r=rings[row]
  var a=rings[max(0,row-1)]
  var b=rings[min(row+1,rings.size()-1)]
  var offset=Vector3(r[4] if r.size()>4 else 0,r[0],r[3] if r.size()>3 else 0)
  var ao=r[5] if r.size()>5 else 1.0
  for j in range(sides+1):
   var t=j*TAU/sides
   var x=cos(t)
   var z=sin(t)
   var wrinkle=fold*(.52*cos(9*t+2*r[0])+.25*sin(14*t-6*r[0])+.22*cos(t*7+r[0]*22))
   var pos=Vector3(x*(r[1]+wrinkle),0,z*(r[2]+wrinkle))
   var h=b[0]-a[0]
   var rise=(a[1]-b[1])*x*x+(a[2]-b[2])*z*z
   var n=Vector3(x*h,rise,z*h*max(.25,r[1])/max(.16,r[2])).normalized()
   vertex(p+offset+pos,n,c,Vector2(t/TAU,r[0]),Vector2(k,e),ao)
   var i=start+row*(sides+1)+j
   if j and row: face(i-sides-2,i-1,i,i-sides-1)
func oval(p:Vector3,r:Vector3,c:Color,k=0,sides=16,rows=9,e=0.0):
 var rings=[]
 for i in rows+1:
  var a=PI*(float(i)/rows-.5)
  rings.append([r.y*sin(a),r.x*cos(a),r.z*cos(a)])
 loft(p,rings,c,k,sides,0,e)
func shadow(p:Vector3,w:float,d:float,strength=.75):
 quad(p,Vector3(w*.5,0,0),Vector3(0,0,-d*.5),Color.WHITE,8,strength)
func build_mesh():
 var m=ArrayMesh.new()
 var a=[]
 a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=vertices
 a[Mesh.ARRAY_NORMAL]=normals
 a[Mesh.ARRAY_COLOR]=colors
 a[Mesh.ARRAY_TEX_UV]=uvs
 a[Mesh.ARRAY_TEX_UV2]=data
 a[Mesh.ARRAY_INDEX]=indices
 m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 return m
func finish(parent,title="Geometry"):
 if not vertices.size(): return
 var instance=MeshInstance3D.new()
 instance.mesh=build_mesh()
 instance.material_override=material
 instance.name=title
 instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(instance)
 return instance
