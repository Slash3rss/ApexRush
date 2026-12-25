// Wet asphalt: dark, with glossy streaks that mirror the sky, the sun and the lights on the rails.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D surface : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 strip : source_color;
uniform vec3 kerb : source_color;

void fragment(){
 vec3 color=texture(surface,UV).rgb;
 float light=dot(color,vec3(0.2126,0.7152,0.0722));
 float line=smoothstep(0.1,0.3,max(color.r,light));
 // The kerbs of the texture are orange.
 color+=clamp(color.r-color.b,0.0,1.0)*(kerb-vec3(1.0,0.09,0.01));
 float x=(UV.x-0.5)*24.0;
 // Whole turns per section, so the streaks meet where two sections join.
 float a=UV.y*TAU/3.0;
 float pool=sin(x*0.8+2.0*sin(a*2.0)+sin(a*5.0))+0.7*sin(a*9.0+x*0.3)*sin(x*1.9+a*4.0);
 pool=smoothstep(-0.4,1.2,pool)*(1.0-line*0.7);
 float rough=mix(0.44,0.13,pool)+(light-0.06)*1.2;
 ALBEDO=mix(color*0.34,color*1.15,line);
 ROUGHNESS=clamp(rough,0.1,0.7);
 SPECULAR=0.6;
 // Follow the mirrored view ray to the rail and light it up where it meets the strip, 1.05 m above the road.
 vec3 ray=reflect(-VIEW,NORMAL);
 float across=dot(ray,normalize(TANGENT));
 float height=dot(ray,NORMAL)*(12.0*sign(across)-x)/across;
 float blur=0.09+rough*0.9;
 float mirror=0.05+0.95*pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),4.0);
 EMISSION=strip*mirror*(1.0-line*0.8)*0.3/blur*exp(-pow((height-1.05)/blur,2.0));
}
