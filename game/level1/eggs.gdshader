shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D cracks : repeat_enable,filter_linear_mipmap;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform float beat;
varying vec3 n;
varying vec3 point;
void vertex(){
 VERTEX*=1.+beat*.048;
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec2 st=UV*vec2(6.283,2.9)+MODEL_MATRIX[3].xz*7.;
 vec4 rot=textureLod(field,st*.032,1.);
 float mold=sin(st.x*4.+cos(st.y*5.))*sin(st.y*4.+sin(st.x*5.));
 mold+=.32*cos(st.y*15.+sin(st.x*14.))+.16*sin(st.x*24.+cos(st.y*17.));
 float fracture=texture(cracks,UV).r;
 float rim=1.-abs(dot(normalize(n),normalize(CAMERA_POSITION_WORLD-point)));
 float bruise=smoothstep(-.77,.16,mold+.86*(rot.b-.5));
 vec3 tint=mix(vec3(.067,.093,.041),vec3(.38,.49,.28),bruise);
 float light=.18+.55*max(0.,dot(normalize(n),vec3(.4,.6,.67)))+.2*rim;
 vec3 core=vec3(.28,1.,.51)*(.24+.76*beat);
 vec3 shell=tint*(light+beat*.43)*(.86+.23*rot.a);
 shell+=core*(.44*rim*rim+.17*rot.g+.09);
 shell=mix(shell,vec3(.03,.08,.04)+core*1.6,fracture);
 ALBEDO=shell*smoothstep(-.05,.29,UV.y);
}
