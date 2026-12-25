shader_type sky;
uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color;
uniform float richness;
uniform vec3 glow : source_color;

void sky(){
 // The painted light comes from the right edge of the panorama, so that edge goes where the sun is.
 vec2 uv=SKY_COORDS;
 uv.x=abs(fract(uv.x-atan(LIGHT0_DIRECTION.x,-LIGHT0_DIRECTION.z)/TAU)*2.0-1.0);
 uv.y=clamp(0.61+(uv.y-0.5)*2.6,0.002,0.998);
 vec3 color=texture(panorama,uv).rgb;
 color=mix(vec3(dot(color,vec3(0.2126,0.7152,0.0722))),color,richness)*tint;
 float sun=max(dot(EYEDIR,LIGHT0_DIRECTION),0.0);
 COLOR=color+glow*(0.3*pow(sun,7.0)+0.8*pow(sun,60.0)+2.5*pow(sun,1400.0));
}
