shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// Keep all three digits in the upper quarter of the compatibility
// framebuffer. Dark sRGB levels can round-trip several codes too low.
// Six bits per channel give a 0.122 mm step over the first 32 metres.
void fragment(){
 float z=floor(clamp(-VERTEX.z*8192.,0.,262142.)+.5);
 vec3 digits=vec3(floor(z/4096.),floor(mod(z,4096.)/64.),mod(z,64.));
 ALBEDO=(192.+digits)/255.;
}
