shader_type sky;
uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_disable;
void sky(){
 vec2 uv=SKY_COORDS;
 uv.x=abs(fract(uv.x+0.19)*2.0-1.0);
 uv.y=clamp(0.61+(uv.y-0.5)*1.95,0.002,0.998);
 COLOR=texture(panorama,uv).rgb;
}
