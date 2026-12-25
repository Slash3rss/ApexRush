// Engine plume: white-hot core, coloured edge, fading towards the tip.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform vec3 color : source_color;
varying float along;

void vertex(){
 along=0.5-VERTEX.y;
}

void fragment(){
 float core=clamp(dot(NORMAL,VIEW),0.0,1.0);
 ALBEDO=(color*color*3.2*pow(core,1.4)+vec3(0.8)*pow(core,7.0)*(1.0-along))*pow(1.0-along,1.3);
}
