// Rock, sand, forest floor and snow. The picture is laid from three sides of the world, so it never stretches and has no seam.
shader_type spatial;
render_mode specular_disabled;
// Height and two slopes
uniform sampler2D rock : filter_linear_mipmap_anisotropic, repeat_enable;
// Grain and clouds
uniform sampler2D rough : filter_linear_mipmap_anisotropic, repeat_enable;
// Colours of the rock from the bottom up. They repeat after so many metres.
uniform sampler2D layers : source_color, repeat_enable;
uniform float turn=150.0;
uniform vec3 soil : source_color;
uniform vec3 dust : source_color;
uniform float snow=9999.0;
uniform float facets=0.4;
varying vec3 spot;
varying vec3 side;

void vertex(){
 // Copies are taller than wide, which bends their normals.
 vec3 scale=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 NORMAL=normalize(NORMAL/(scale*scale));
 spot=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 side=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

// The slope in the world, with the height in w.
vec4 lay(vec3 share,float size){
 vec3 p=spot*vec3(1.0,0.55,1.0)/size;
 vec3 x=texture(rock,p.zy).rgb*share.x;
 vec3 y=texture(rock,spot.xz/size).rgb*share.y;
 vec3 z=texture(rock,p.xy).rgb*share.z;
 vec4 sum=vec4(y.g+z.g,x.b*0.55+z.b*0.55,x.g+y.b,x.r+y.r+z.r);
 sum.xyz-=0.5*vec3(share.y+share.z,(share.x+share.z)*0.55,share.x+share.y);
 return sum;
}

void fragment(){
 vec3 flat_side=normalize(cross(dFdy(spot),dFdx(spot)));
 flat_side*=sign(dot(flat_side,side));
 vec3 n=normalize(mix(side,flat_side,facets));
 vec3 share=pow(abs(n),vec3(5.0));
 share/=share.x+share.y+share.z;
 vec4 big=lay(share,71.0);
 vec4 small=lay(share,14.0);
 float cloud=texture(rough,spot.xz/190.0).g;
 float grain=texture(rough,spot.xz/17.0).r;
 float relief=big.w*0.6+small.w*0.4;
 vec3 color=texture(layers,vec2((spot.y+cloud*17.0+big.w*4.0)/turn,0.5)).rgb*mix(0.4,1.2,relief);
 // Sand or soil stays where it is not steep.
 float plain=smoothstep(0.62,0.8,n.y+(small.w-0.5)*0.22);
 vec3 ground=mix(soil,dust,smoothstep(0.25,0.75,cloud*0.6+big.w*0.4))*mix(0.74,1.2,grain*0.35+small.w*0.65);
 color=mix(color,ground,plain);
 float white=smoothstep(snow,snow+24.0,spot.y+(big.w-0.5)*50.0)*smoothstep(0.4,0.62,n.y+(small.w-0.5)*0.3);
 color=mix(color,vec3(0.78,0.85,0.93),white);
 // Light follows the cracks.
 vec3 lean=big.xyz*1.7*(1.0-0.5*white)+small.xyz*1.1*(1.0-0.45*plain)*(1.0-0.6*white);
 NORMAL=normalize((VIEW_MATRIX*vec4(normalize(n-lean+n*dot(lean,n)),0.0)).xyz);
 ALBEDO=color;
 ROUGHNESS=0.95;
}
