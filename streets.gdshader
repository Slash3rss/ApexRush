// Streets between the towers, seen from the track above: lamps, lights of cars and dark yards.
shader_type spatial;
varying vec2 place;
uniform vec2 block=vec2(96.0,74.0);

float hash(vec2 p){
 vec3 q=fract(vec3(p.xyx)*0.1031);
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}

void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 // Turned like the towers.
 place=vec2(p.x*cos(0.22)-p.z*sin(0.22),p.x*sin(0.22)+p.z*cos(0.22));
}

// One street: across is measured from its middle, along runs down the street.
vec3 street(float along,float across,float number,float pixel){
 float off=abs(across);
 float near=1.0-smoothstep(8.0,9.5+pixel,off);
 // Lamps on both pavements
 float post=(fract(along/22.0+0.5)-0.5)*22.0;
 float soft=10.0+pixel*pixel;
 vec3 light=vec3(1.0,0.56,0.24)*0.9*exp(-(post*post*0.4+(off-7.4)*(off-7.4))/soft)*sqrt(10.0/soft);
 // Cars: white towards one end, red towards the other
 float way=sign(across);
 float lane=floor(off/3.3);
 float drive=along*way/19.0+TIME*(1.1+0.35*lane)+hash(vec2(number,lane*way))*40.0;
 float car=step(0.42,hash(vec2(floor(drive),number*3.0+lane*way)));
 vec2 d=vec2((fract(drive)-0.5)*19.0,(fract(off/3.3)-0.5)*3.3);
 float wide=1.1+pixel*0.8;
 float shine=car*step(lane,1.5)*exp(-(d.x*d.x*0.22+d.y*d.y)/(wide*wide))*1.1/wide;
 light+=(way>0.0?vec3(1.0,0.93,0.8):vec3(1.0,0.07,0.04))*shine*1.7;
 return light*near;
}

void fragment(){
 vec2 cell=place/block;
 vec2 id=floor(cell+0.5);
 vec2 off=(cell-id)*block;
 vec2 yard=floor(cell);
 float pixel=max(length(fwidth(place)),0.01);
 float luck=hash(yard);
 vec3 light=street(place.x,off.y,id.y,pixel)+street(place.y,off.x,id.x+500.0,pixel);
 // Squares and yards with their own light
 vec2 middle=(cell-yard-0.5)*block;
 vec3 tint=luck<0.3?vec3(0.05,0.5,0.9):(luck<0.55?vec3(0.9,0.06,0.45):vec3(0.8,0.4,0.15));
 light+=tint*0.13*exp(-dot(middle,middle)/900.0)*step(0.35,fract(luck*17.0));
 ALBEDO=vec3(0.012,0.016,0.03);
 ROUGHNESS=0.55;
 EMISSION=light;
}
