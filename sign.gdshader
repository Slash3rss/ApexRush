// Signs and chevrons along the track with their orange repainted. bare clears the white text for a new one.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D surface : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 accent : source_color;
uniform bool bare=false;

void fragment(){
 vec3 ink=texture(surface,UV).rgb;
 if(bare)ink=mix(ink,vec3(0.004,0.008,0.016),smoothstep(0.02,0.06,ink.b));
 float share=clamp(ink.r-ink.b,0.0,1.0);
 ALBEDO=ink+share*(accent-vec3(1.0,0.11,0.01));
}
