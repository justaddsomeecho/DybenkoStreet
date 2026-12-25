"""Use the project's spatial shaders and their original mesh attributes in EGL."""
import re
import sys
from pathlib import Path

here = Path(__file__).resolve().parent
game = here.parents[1] / 'game'
tmp = Path(sys.argv[1])
common = """#version 430 core
uniform mat4 MODEL_MATRIX, VIEW_MATRIX, PROJECTION_MATRIX, cast_view;
#define MODEL_NORMAL_MATRIX mat3(MODEL_MATRIX)
#define MODELVIEW_MATRIX (VIEW_MATRIX * MODEL_MATRIX)
uniform vec3 CAMERA_POSITION_WORLD;
uniform float TIME;
"""
skin = """
layout(location=5) in ivec4 bone;
layout(location=6) in vec4 weight;
uniform mat4x3 joints[128];
uniform bool skinned;
mat4x3 deformation(){
 if(!skinned)return mat4x3(1.);
 return joints[bone.x]*weight.x+joints[bone.y]*weight.y
       +joints[bone.z]*weight.z+joints[bone.w]*weight.w;
}
"""
vs = """
layout(location=0) in vec3 VERTEX;
layout(location=1) in vec3 NORMAL;
layout(location=2) in vec4 in_color;
layout(location=3) in vec2 in_uv;
layout(location=4) in vec2 in_data;
out vec4 COLOR;
out vec2 UV, UV2;
#define POSITION gl_Position
"""
fs = """
in vec4 COLOR;
in vec2 UV, UV2;
out vec4 result;
vec3 ALBEDO;
float ALPHA=1.;
"""
fullscreen = """#version 430 core
out vec2 coord;
void main(){
 coord=vec2((gl_VertexID<<1)&2,gl_VertexID&2);
 gl_Position=vec4(coord*2.-1.,1.,1.);
}
"""
def write(idx, vertex, fragment):
    (tmp/f'{idx}.vert').write_text(vertex)
    (tmp/f'{idx}.frag').write_text(fragment)

def source(label):
    src = (game/f'{label}.gdshader').read_text()
    src = re.sub(r'^(shader_type|render_mode).*$', '', src, flags=re.M)
    return re.sub(r'(uniform sampler2D \w+)\s*:[^;]+;',r'\1;',src)

for idx, label in enumerate(['winter','contact','footprint','vapour','glazing','halo','storm']):
    src = source(label)
    # Capture stores the imported surface tint in its vertex colors.
    src = src.replace('uniform vec4 dye : source_color = vec4(1.);', '').replace('dye.rgb', 'COLOR.rgb')
    # The offline shadow map already includes the cot.
    src = src.replace('uniform vec3 cot;', 'const vec3 cot=vec3(0.,-1000.,0.);')
    top, later = src.split('void vertex()')
    # Vapour contains a nested block, so match the closing brace at column zero.
    cut = later.index("}") if later.splitlines()[0].endswith("}") else later.index("\n}")+1
    vertex, fragment = later[:cut], later[cut+1:]
    vertex = common + vs + top.replace('varying ','out ') + """
void main(){
 COLOR=in_color;
 UV=in_uv;
 UV2=in_data;
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*MODEL_MATRIX*vec4(VERTEX,1.);
 """+vertex[1:]+"\n}\n"
    if label == 'halo':
        fragment = fragment.replace('SCREEN_UV', '(gl_FragCoord.xy / vec2(textureSize(depth_map,0)))')
    if label == 'winter':
        # The portrait is animated after skinning and before projection.
        vertex = vertex.replace(' local_n=NORMAL;', ' local_n=NORMAL; POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);')
        vertex = vertex.replace('layout(location=0) in vec3 VERTEX;', skin + 'layout(location=0) in vec3 rest_pos;')
        vertex = vertex.replace('layout(location=1) in vec3 NORMAL;', 'layout(location=1) in vec3 rest_normal;')
        vertex = vertex.replace(' COLOR=in_color;', '''
 mat4x3 pose=deformation();
 vec3 VERTEX=pose*vec4(rest_pos,1.);
 vec3 NORMAL=normalize(mat3(pose)*rest_normal);
 COLOR=in_color;''')
        fragment = """
uniform sampler2DShadow castmap;
float cast_shade(vec3 p){
 vec3 q=(cast_view*vec4(p,1.)).xyz;
 if(q.z<=.1||max(abs(q.x),abs(q.y))>q.z)return 1.;
 vec2 xy=q.xy/q.z;
 float fade=1.-smoothstep(.85,1.,max(abs(xy.x),abs(xy.y)));
 float bias=.0009+.00064*q.z;
 vec3 uvw=vec3(.5+.5*xy,1.-.1/(q.z-bias));
 vec2 k=vec2(.73/2048.,0.);
 float s=texture(castmap,uvw+vec3(k.x,k.x,0.));
 s+=texture(castmap,uvw+vec3(-k.x,k.x,0.));
 s+=texture(castmap,uvw+vec3(k.x,-k.x,0.));
 s+=texture(castmap,uvw+vec3(-k.x,-k.x,0.));
 return mix(1.,.145+.855*s*.25,fade);
}
""" + fragment
        fragment=fragment.replace('vec3 light=ambient;', 'float cover=cast_shade(p); vec3 light=ambient*mix(.77,1.,cover);')
        fragment=fragment.replace('col*=visibility;', 'col*=visibility*mix(cover,1.,.17);')
        fragment=fragment.replace('key_tint/','key_tint*mix(.68,1.,cover)/')
    fragment = common + fs + top.replace('varying ','in ') + fragment
    fragment += "\nvoid main(){fragment(); result=vec4(ALBEDO, ALPHA);}\n"
    write(idx,vertex,fragment)

sky = common + """
in vec2 coord;
out vec4 result;
vec3 COLOR, EYEDIR;
""" + source('sky') + """
void main(){
 vec2 a=(coord*2.-1.)/vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]);
 EYEDIR=normalize(vec3(a,-1.)*mat3(VIEW_MATRIX));
 sky();
 result=vec4(COLOR,1.);
}
"""
write(7,fullscreen,sky)
write(8,fullscreen,(here/'lens.frag').read_text())

write(9,common + skin + """
layout(location=0) in vec3 VERTEX;
void main(){
 vec3 q=(cast_view*MODEL_MATRIX*vec4(deformation()*vec4(VERTEX,1.),1.)).xyz;
 gl_Position=vec4(q.xy,q.z-.2,q.z);
}
""", "#version 430 core\nvoid main(){}\n")
