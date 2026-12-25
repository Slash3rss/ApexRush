// The lake: waves that move, the sky in them and the glitter of the low sun.
shader_type spatial;
uniform sampler2D slope : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 deep : source_color;
varying vec3 spot;

void vertex(){
 spot=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}

void fragment(){
 float far=length(VERTEX);
 vec2 wave=texture(slope,spot.xz/97.0+TIME*vec2(0.012,0.007)).rg+texture(slope,spot.zx/41.0-TIME*vec2(0.017,0.013)).gr-1.0;
 wave*=0.42/(1.0+far/500.0);
 NORMAL=normalize((VIEW_MATRIX*vec4(-wave.x,1.0,-wave.y,0.0)).xyz);
 ALBEDO=deep;
 ROUGHNESS=mix(0.1,0.34,clamp(far/900.0,0.0,1.0));
 SPECULAR=0.75;
}
