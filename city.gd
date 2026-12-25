# The night city: every tower of the map becomes a building of several parts, with low blocks and lit streets between them.
extends RefCounted

const NEON=[Color(0.02,0.75,1.0),Color(1.0,0.05,0.42),Color(0.05,0.3,1.0),Color(0.02,0.75,1.0),Color(1.0,0.05,0.42),Color(0.42,0.08,1.0)]
const GROUND=-26.0
const BLOCK=Vector2(96,74)
const TURN=0.22
var dice=RandomNumberGenerator.new()
var boxes=PackedFloat32Array()
var rounds=PackedFloat32Array()
var spot
var number=0.0
var neon

# A part of the current tower: middle and size on the ground, lowest and highest point, style of the shader.
func part(x,z,w,d,low,high,style,lit=0.0,turn=0.0,list=boxes):
 var c=cos(TURN)
 var s=sin(TURN)
 var cx=cos(TURN+turn)
 var sx=sin(TURN+turn)
 var h=high-low
 list.append_array([cx*w,0,sx*d,spot.x+c*x+s*z,0,h,0,(low+high)/2,-sx*w,0,cx*d,spot.z-s*x+c*z,neon.r,neon.g,neon.b,1,number,style,lit,low-GROUND])

# Machinery and masts.
func roof(w,d,y,masts):
 part(dice.randf_range(-0.12,0.12)*w,dice.randf_range(-0.12,0.12)*d,w*0.42,d*0.36,y,y+dice.randf_range(4,8),5)
 part(dice.randf_range(-0.3,0.3)*w,dice.randf_range(-0.3,0.3)*d,w*0.16,d*0.2,y,y+dice.randf_range(2,4),5)
 for i in masts:
  var x=dice.randf_range(-0.2,0.2)*w
  part(x,dice.randf_range(-0.2,0.2)*d,1.1,1.1,y,y+dice.randf_range(16,46),6)

# A screen on the wall that the pilots see when they come closer.
func screen(w,top,track):
 var near=0
 for i in range(0,track.samples.size(),4):
  if flat(track.samples[i]).distance_squared_to(Vector2(spot.x,spot.z))<flat(track.samples[near]).distance_squared_to(Vector2(spot.x,spot.z)):near=i
 var road=track.samples[near]
 if flat(road).distance_to(Vector2(spot.x,spot.z))>w*0.5+95:return
 var wide=minf(w*0.86,44)
 var high=wide*9/16
 var y=road[1]+high*0.5+4
 if y+high*0.6>top:return
 var from=flat(track.samples[posmod(near-int(170*track.samples.size()/track.length),track.samples.size())])-Vector2(spot.x,spot.z)
 var side=roundf((atan2(from.x,from.y)-TURN)/(PI/2))*PI/2
 var out=Vector2(sin(side),cos(side))*(w*0.5+0.7)
 part(out.x,out.y,wide,1.0,y-high/2,y+high/2,7,0,side)

func flat(sample):return Vector2(sample[0],sample[2])

func tower(w,top):
 var g=GROUND-4
 var tall=top-g
 var lit=dice.randf_range(0.3,0.8)
 var line=[0,1,1,2,2,3,4][dice.randi()%7]
 match dice.randi()%7:
  0,1:
   # Three steps
   part(0,0,w,w,g,g+tall*0.56,line,lit)
   part(0,0,w*0.78,w*0.78,g+tall*0.56,g+tall*0.83,line,lit)
   part(0,0,w*0.54,w*0.54,g+tall*0.83,top,2,lit)
   roof(w*0.54,w*0.54,top,2)
  2:
   # A slab between two fins
   part(0,0,w*0.9,w*0.56,g,top,[0,3][dice.randi()%2],lit)
   for a in [-1,1]:part(a*w*0.47,0,w*0.07,w*0.66,g,top+tall*0.05,1)
   part(0,0,w*0.98,w*0.7,g,g+tall*0.1,2,0.8)
   roof(w*0.8,w*0.5,top,1)
  3:
   # A turning tower
   var steps=11
   for i in steps:part(0,0,w*0.7,w*0.7,g+tall*i/steps,g+tall*(i+1)/steps,2 if i==steps-1 else 1,lit,i*0.085)
   part(0,0,w*0.34,w*0.34,top,top+7,5)
   part(0,0,1.4,1.4,top+7,top+48,6)
  4:
   # Twins with bridges
   for a in [-1,1]:
    var high=top if a>0 else g+tall*0.86
    part(a*w*0.29,0,w*0.42,w*0.62,g,high,line,lit)
    roof(w*0.4,w*0.55,high,1 if a>0 else 0)
   for y in [0.34,0.6]:part(0,0,w*0.2,w*0.24,g+tall*y,g+tall*y+9,2,0.9)
   part(0,0,w,w*0.8,g,g+tall*0.08,2,0.8)
  5:
   # A round tower
   part(0,0,w,w,g,g+tall*0.09,2,0.8,0,rounds)
   part(0,0,w*0.84,w*0.84,g+tall*0.09,g+tall*0.9,[0,1,3][dice.randi()%3],lit,0,rounds)
   part(0,0,w*0.62,w*0.62,g+tall*0.9,top,2,0.8,0,rounds)
   roof(w*0.5,w*0.5,top,2)
  6:
   # A shaft on a base, with a crown
   part(0,0,w,w,g,g+tall*0.13,2,0.7)
   part(0,0,w*0.8,w*0.8,g+tall*0.13,top-9,line,lit)
   part(0,0,w*0.7,w*0.7,top-9,top-5,5)
   part(0,0,w*0.84,w*0.84,top-5,top,2,0.5)
   roof(w*0.7,w*0.7,top,2)

# Blocks of low houses along the streets, up to the horizon.
func low(track):
 var c=cos(TURN)
 var s=sin(TURN)
 var road=[]
 for i in range(0,track.samples.size(),32):road.append(flat(track.samples[i]))
 for i in range(-24,24):
  for j in range(-31,31):
   var p=(Vector2(i,j)+Vector2(0.5,0.5))*BLOCK
   var at=Vector2(p.x*c+p.y*s,p.y*c-p.x*s)
   var near=false
   for q in road:
    if q.distance_squared_to(at)<600*600:
     near=true
     break
   spot=Vector3(at.x,0,at.y)
   number=dice.randi_range(1,900)
   neon=NEON[dice.randi()%NEON.size()]
   if not near:
    # Far from the road one big block is enough.
    part(0,0,dice.randf_range(54,78),dice.randf_range(38,58),GROUND-1,GROUND+9+70*pow(dice.randf(),3),[0,0,2,1,3][dice.randi()%5],dice.randf_range(0.3,0.9))
    continue
   for half in [-1,1]:
    number=dice.randi_range(1,900)
    neon=NEON[dice.randi()%NEON.size()]
    var w=dice.randf_range(24,34)
    var d=dice.randf_range(34,52)
    var high=GROUND+6+34*pow(dice.randf(),2)
    part(half*19,0,w,d,GROUND-1,high,[0,0,2,2,3][dice.randi()%5],dice.randf_range(0.25,0.8))
    part(half*19+dice.randf_range(-6,6),dice.randf_range(-12,12),w*0.4,d*0.3,high,high+3,5)

func group(stage,list,mesh,skin):
 var many=MultiMeshInstance3D.new()
 var m=MultiMesh.new()
 m.transform_format=MultiMesh.TRANSFORM_3D
 m.use_colors=true
 m.use_custom_data=true
 m.mesh=mesh
 m.instance_count=int(list.size()/20.0)
 m.buffer=list
 many.multimesh=m
 many.material_override=skin
 many.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 stage.add_child(many)

# places: matrices of the towers on the map, 16 numbers each.
func build(stage,places,track):
 dice.seed=places.size()
 for i in range(0,places.size(),16):
  var h=places[i+5]
  spot=Vector3(places[i+12],0,places[i+14])
  number=dice.randi_range(1,900)
  neon=NEON[dice.randi()%NEON.size()]
  var w=Vector2(places[i],places[i+2]).length()
  tower(w,places[i+13]+h/2)
  screen(w,places[i+13]+h/2,track)
 low(track)
 var skin=ShaderMaterial.new()
 skin.shader=preload("res://tower.gdshader")
 skin.set_shader_parameter("screens",load("res://art/screens.png"))
 group(stage,boxes,BoxMesh.new(),skin)
 var pipe=CylinderMesh.new()
 pipe.top_radius=0.5
 pipe.bottom_radius=0.5
 pipe.height=1
 pipe.radial_segments=40
 pipe.rings=1
 skin=skin.duplicate()
 skin.set_shader_parameter("round",true)
 group(stage,rounds,pipe,skin)
