// Towers of the night city. Windows are counted in metres: the same size on every wall, sharp from near and calm from far.
shader_type spatial;
uniform bool round=false;
// Six pictures in three rows
uniform sampler2D screens : source_color, filter_linear_mipmap_anisotropic;
// Of the whole box: its number, style, share of lit windows and the height of its lowest floor.
varying flat vec4 plan;
varying flat vec3 neon;
varying flat vec3 size;
varying flat vec3 eye;
varying vec3 spot;
varying vec3 face;

float hash(vec2 p){
 vec3 q=fract(vec3(p.xyx)*0.1031);
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}

// A tube of light. Far away it gets weaker instead of thinner than a pixel.
float tube(float off,float radius,float pixel){
 float wide=max(radius,pixel*0.75);
 return clamp((wide-abs(off))/pixel+0.5,0.0,1.0)*sqrt(radius/wide)+0.16*exp(-abs(off)*1.3);
}

void vertex(){
 plan=INSTANCE_CUSTOM;
 neon=COLOR.rgb;
 size=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 vec3 d=CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz;
 eye=vec3(dot(d,MODEL_MATRIX[0].xyz),dot(d,MODEL_MATRIX[1].xyz),dot(d,MODEL_MATRIX[2].xyz))/size;
 spot=VERTEX*size;
 face=NORMAL;
}

void fragment(){
 int style=int(plan.y+0.5);
 vec3 trait=fract(plan.x*vec3(0.1373,0.7317,0.4191));
 float wall=round?PI*size.x:(abs(face.x)>0.5?size.z:size.x);
 vec3 along=vec3(face.z,0.0,-face.x);
 float u=round?UV.x*wall:dot(spot,along)+wall*0.5;
 float v=spot.y+size.y*0.5;
 float pixel=max(fwidth(u),fwidth(v));
 vec3 skin=mix(vec3(0.012,0.017,0.03),vec3(0.05,0.055,0.07),trait.y*trait.y);
 float glass=0.0;
 vec3 light=vec3(0.0);
 if(style==7){
  // A screen with a picture, made of small lamps.
  float board=step(0.5,abs(face.z));
  float shown=mod(plan.x,6.0);
  vec2 at=(vec2(mod(shown,2.0),floor(shown/2.0))+vec2(u/wall,1.0-v/size.y))/vec2(2.0,3.0);
  vec2 lamp=abs(fract(vec2(u,v)*3.2)-0.5);
  float dots=mix(1.45-1.9*max(lamp.x,lamp.y),1.0,smoothstep(0.15,0.5,pixel*3.2));
  float rim=min(min(u,wall-u),min(v,size.y-v));
  light=board*(texture(screens,at).rgb*1.7*dots*step(0.6,rim)+neon*1.4*step(rim,0.6));
 }else if(abs(face.y)>0.5){
  // Roofs: dark felt with a light rim.
  vec2 edge=size.xz*0.5-abs(spot.xz);
  float rim=round?size.x*0.5-length(spot.xz):min(edge.x,edge.y);
  skin=vec3(0.02,0.024,0.034)*(0.7+0.6*hash(floor(spot.xz*0.4)+plan.x));
  light=neon*0.5*exp(-rim*0.8)*float(style<5);
 }else if(style==6){
  // Masts with a beacon on top.
  skin=mix(vec3(0.05),vec3(0.3,0.31,0.33),step(0.5,fract(v/9.0)));
  light=vec3(2.0,0.05,0.03)*smoothstep(1.7,1.2,size.y-v)*(0.55+0.45*sin(TIME*2.4+plan.x));
 }else if(style==5){
  // Machinery on the roof.
  skin*=0.6+0.8*mix(step(0.45,fract(v*1.4)),0.55,smoothstep(0.2,0.6,pixel*1.4));
  light=neon*0.35*exp(-v*0.9);
 }else{
  float margin=1.1+trait.x*1.4;
  float columns=max(1.0,floor((wall-2.0*margin)/mix(1.7,3.7,trait.y)));
  vec2 cell=vec2((wall-2.0*margin)/columns,mix(3.6,4.5,trait.z));
  vec2 grid=vec2(u-margin,v+plan.w)/cell;
  vec2 step_=vec2(fwidth(u),fwidth(v))/cell;
  vec2 id=floor(grid);
  vec2 part=grid-id;
  vec2 share=vec2(mix(0.62,0.94,trait.z),mix(0.46,0.8,trait.x));
  // Every fourth pier is wider.
  float pier=mod(id.x,4.0+floor(trait.x*3.0));
  share.x*=1.0-0.35*step(pier,0.5)*step(trait.y,0.7);
  vec2 far=smoothstep(0.3,1.1,step_);
  vec2 cover=mix(clamp((share*0.5-abs(part-0.5))/step_+0.5,0.0,1.0),share,far);
  // Only whole floors have windows.
  float inside=step(0.0,id.x)*step(id.x,columns-1.0)*step(plan.w,id.y*cell.y+0.5)*step((id.y+1.0)*cell.y,plan.w+size.y-0.8);
  glass=cover.x*cover.y*inside;
  // Lit rooms come in groups, and some floors work all night.
  vec2 block=vec2(5.0+floor(trait.x*5.0),3.0+floor(trait.z*5.0));
  float calm=smoothstep(0.35,1.2,max(step_.x/block.x,step_.y/block.y));
  float group=mix(hash(floor(id/block)+plan.x),0.45,calm);
  float night=step(0.93,hash(vec2(id.y,plan.x*3.1)))*(1.0-far.y);
  float want=clamp(plan.z*(0.15+1.9*group*group)+night*0.55,0.0,0.96);
  float luck=hash(id+plan.x*1.37);
  float lit=mix(step(luck,want),want,max(far.x,far.y));
  float own=fract(luck*57.31);
  vec3 warm=mix(vec3(1.0,0.56,0.24),vec3(1.0,0.76,0.5),fract(luck*91.7));
  vec3 cold=mix(vec3(0.2,0.55,1.0),vec3(0.62,0.86,1.0),fract(luck*91.7));
  float tone=step(0.66,fract(plan.x*0.317));
  vec3 lamp=mix(warm,cold,mix(tone,step(0.84,own),0.0)+(1.0-2.0*tone)*step(0.86,own)*(1.0-far.x));
  float power=mix(0.3+1.1*own*own,0.68,max(far.x,far.y));
  // From near a window shows a room: back wall, ceiling, floor and side walls.
  float close=1.0-smoothstep(0.04,0.12,max(step_.x,step_.y));
  if(close>0.0){
   vec3 ray=spot-eye;
   vec3 dir=vec3(dot(ray,along),ray.y,max(-dot(ray,face),0.001));
   vec2 to=(step(vec2(0.0),dir.xy)-part)*cell/(dir.xy+vec2(1e-5));
   float back=5.0/dir.z;
   float hit=min(min(to.x,to.y),back);
   vec3 end=vec3(part*cell,0.0)+dir*hit;
   float room=hit==back?0.62+0.5*exp(-abs(end.y/cell.y-0.75)*4.0):(hit==to.y?(dir.y>0.0?1.35:0.3):0.5);
   // Blinds of some rooms
   room=mix(room,0.9,step(0.78,fract(luck*31.7))*step(1.0-fract(luck*13.3),part.y));
   power*=mix(1.0,room*(1.0-0.09*end.z),close);
  }
  // Frames in the wide windows
  float frame=min(abs(part.x-0.5),abs(part.y-0.5-share.y*0.24)*cell.y/cell.x)*cell.x;
  light=lamp*lit*power*glass*mix(1.3,1.3*smoothstep(0.03,0.07,frame),close);
  skin*=1.0-0.45*step(part.y,0.12)*(1.0-far.y);
  // Neon: 1 on the corners, 2 around the crown, 3 on some floors, 4 up the middle.
  float glow=0.0;
  if(style==1)glow=round?tube((fract(u/wall*6.0)-0.5)*wall/6.0,0.35,pixel):tube(min(u,wall-u),0.55,pixel);
  else if(style==2)glow=tube(size.y-v-1.0,0.8,pixel)+0.6*tube(size.y-v-5.0,0.25,pixel);
  else if(style==3){
   float belt=cell.y*(9.0+floor(trait.x*8.0));
   glow=tube((fract((v+plan.w)/belt+0.5)-0.5)*belt,0.45,pixel);
  }else if(style==4)glow=tube(abs(u-wall*0.5)-wall*0.07,0.3,pixel);
  light+=neon*glow*1.5;
  glass*=1.0-min(1.0,glow);
 }
 ALBEDO=mix(skin,vec3(0.03,0.045,0.075),glass);
 METALLIC=glass*0.85;
 ROUGHNESS=mix(0.7,0.13,glass);
 EMISSION=light;
}
