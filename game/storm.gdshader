shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,fog_disabled;
uniform vec4 clearing;
varying float opacity;
void vertex(){
 vec3 p=VERTEX;
 float t=TIME;
 p.y-=t*(.55+UV2.x*1.25);
 p.x+=t*.63+.32*sin(t*1.86+VERTEX.z*13.);
 p.z+=.3*cos(VERTEX.x+t);
 p=mod(p-CAMERA_POSITION_WORLD+vec3(12.,7.,12.),vec3(24.,14.,24.))-vec3(12.,7.,12.);
 opacity=(1.-smoothstep(5.,12.,length(p)))*smoothstep(.3,1.8,length(p))*UV2.y;
 // Fade flakes as they approach the sheltered entrance.
 vec3 world=p+CAMERA_POSITION_WORLD;
 if(world.x>13.35 && world.x<25. && world.z>27.5 && world.z<48.4 && world.y<3.12)opacity=0.;
 vec2 edge=abs(world.xz-clearing.xy)-clearing.zw;
 opacity*=smoothstep(0.,.65,max(max(edge.x,edge.y),world.y-2.55));
 vec3 q=mat3(VIEW_MATRIX)*p;
 q.xy+=vec2(UV.x-.5-(UV.y-.5)*.49,1.55*(UV.y-.5))*(.009+.021*UV2.x);
 POSITION=PROJECTION_MATRIX*vec4(q,1.);
}
void fragment(){
 ALBEDO=vec3(.66,.79,.87);
 ALPHA=opacity*(1.-smoothstep(.08,.51,length(UV-.5)));
}
