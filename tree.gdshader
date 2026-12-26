// Spruces: three crossed pictures that take the light as if the tree were round.
shader_type spatial;
render_mode world_vertex_coords, cull_disabled, alpha_to_coverage, vertex_lighting, specular_disabled;
uniform sampler2D pine : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying flat float own;

void vertex(){
 vec3 out_=VERTEX-MODEL_MATRIX[3].xyz;
 NORMAL=normalize(vec3(out_.x,length(MODEL_MATRIX[0].xyz)*0.3,out_.z));
 own=fract(sin(dot(MODEL_MATRIX[3].xz,vec2(12.99,78.23)))*43758.5);
}

void fragment(){
 vec4 c=texture(pine,UV);
 ALPHA=c.a;
 ALPHA_SCISSOR_THRESHOLD=0.45;
 ALPHA_ANTIALIASING_EDGE=0.3;
 ALPHA_TEXTURE_COORDINATE=UV*vec2(textureSize(pine,0));
 ALBEDO=c.rgb*mix(vec3(0.34,0.43,0.43),vec3(0.72,0.75,0.62),own)*mix(1.0,0.45,UV.y*UV.y);
 if(!FRONT_FACING)NORMAL=-NORMAL;
 BACKLIGHT=vec3(0.05,0.07,0.03);
 ROUGHNESS=0.9;
}
