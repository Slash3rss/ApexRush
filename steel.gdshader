// Painted steel of the posts, barriers and pylons. UV counts metres on every side and UV2 is the size of that side (parts.gd).
shader_type spatial;
render_mode cull_disabled;
uniform vec3 paint : source_color;
uniform vec3 lamp : source_color;
uniform float metal=0.0;
// Grain and clouds
uniform sampler2D rough : filter_linear_mipmap_anisotropic, repeat_enable;

// Far away a line gets weaker instead of thinner than a pixel.
float line(float off,float radius,float pixel){
 float wide=max(radius,pixel*0.7);
 return clamp((wide-abs(off))/pixel+0.5,0.0,1.0)*radius/wide;
}

// Distance to the nearest joint of equal panels. The ends of the side are joints too.
float joint(float place,float size,float panel){
 float count=max(1.0,floor(size/panel+0.5));
 return abs(fract(place/size*count+0.5)-0.5)*size/count;
}

void fragment(){
 vec2 size=max(UV2,vec2(0.01));
 vec2 pixel=max(fwidth(UV),vec2(0.0002));
 vec2 grit=texture(rough,UV*0.13).rg;
 float rain=texture(rough,vec2(UV.x*0.31,UV.y*0.017)).r;
 vec3 color=paint*mix(0.86,1.05,grit.g)*mix(0.92,1.04,mix(grit.r,rain,step(3.0,size.y)));
 vec2 off=vec2(joint(UV.x,size.x,2.7),joint(UV.y,size.y,3.1));
 float gap=max(line(off.x,0.03,pixel.x),line(off.y,0.03,pixel.y));
 float rim=max(line(off.x-0.075,0.03,pixel.x),line(off.y-0.075,0.03,pixel.y));
 color=mix(color*(1.0-0.72*gap),color+0.12,rim*0.5);
 // Tall pylons have a groove with lamps down the middle.
 float tall=step(12.0,size.y)*step(1.6,size.x)*step(size.x,3.1);
 if(tall>0.0){
  float mid=abs(UV.x-size.x*0.5);
  float ends=step(1.4,min(UV.y,size.y-UV.y));
  float groove=clamp((0.3-mid)/pixel.x+0.5,0.0,1.0)*ends;
  color=mix(color,vec3(0.004,0.009,0.02),groove);
  float spot=joint(UV.y+size.y/max(1.0,floor(size.y/3.1+0.5))*0.5,size.y,3.1);
  EMISSION=lamp*1.3*line(mid,0.07,pixel.x)*clamp((0.95-spot)/pixel.y+0.5,0.0,1.0)*ends;
 }
 ALBEDO=color;
 METALLIC=metal;
 ROUGHNESS=0.4+0.14*grit.r;
}
