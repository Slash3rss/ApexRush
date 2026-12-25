# Rocks of the desert. Three shapes, each a tower of ledges with grooves worn by the rain, stand where the map has them.
extends RefCounted

# Height and radius of the ledges, both as a share of the whole rock.
const SHAPES=[
 [[0,0.76],[0.1,0.66],[0.22,0.55],[0.34,0.47],[0.42,0.44],[0.43,0.385],[0.52,0.375],[0.6,0.37],[0.61,0.335],[0.7,0.325],[0.79,0.32],[0.8,0.285],[0.88,0.28],[0.95,0.27],[0.985,0.24],[1,0.16]],
 [[0,0.72],[0.08,0.58],[0.18,0.46],[0.28,0.38],[0.29,0.33],[0.38,0.31],[0.47,0.3],[0.48,0.255],[0.57,0.245],[0.67,0.24],[0.68,0.2],[0.78,0.19],[0.87,0.18],[0.88,0.14],[0.95,0.13],[0.985,0.1],[1,0.05]],
 [[0,0.78],[0.12,0.7],[0.26,0.62],[0.38,0.565],[0.39,0.52],[0.5,0.51],[0.62,0.505],[0.63,0.47],[0.74,0.46],[0.86,0.455],[0.87,0.43],[0.94,0.425],[0.98,0.4],[1,0.33]]
]
const SIDES=44

func rock(shape,seed_):
 var wide=FastNoiseLite.new()
 wide.seed=seed_
 wide.frequency=1
 wide.fractal_octaves=2
 var rows=SHAPES[shape]
 var tool=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 for row in rows:
  for i in SIDES:
   var a=TAU*i/SIDES
   var x=cos(a)
   var z=sin(a)
   # The outline is the same at every height, so the walls stand straight.
   var bulge=1+0.3*wide.get_noise_3d(x*0.9,row[0]*0.25,z*0.9)
   var groove=pow(1-absf(wide.get_noise_3d(x*3.2,row[0]*0.35+7,z*3.2)),6)*0.15*smoothstep(0.2,0.45,row[0])
   var chip=0.05*wide.get_noise_3d(x*7,row[0]*9,z*7)
   var r=row[1]*(bulge-groove+chip)
   var y=row[0]+0.03*wide.get_noise_3d(x*1.7+20,0,z*1.7)*smoothstep(0,0.3,row[0])
   tool.add_vertex(Vector3(x*r,y-0.5,z*r))
 tool.add_vertex(Vector3(0,0.49,0))
 var top=rows.size()*SIDES
 for n in rows.size()-1:
  for i in SIDES:
   var a=n*SIDES+i
   var b=n*SIDES+(i+1)%SIDES
   for k in [a,b,a+SIDES,b,b+SIDES,a+SIDES]:tool.add_index(k)
 for i in SIDES:
  for k in [top-SIDES+i,top-SIDES+(i+1)%SIDES,top]:tool.add_index(k)
 tool.generate_normals()
 return tool.commit()

# places: matrices of the rocks on the map, 16 numbers each.
func build(stage,places,skin):
 var lists=[[],[],[]]
 for i in range(0,places.size(),16):
  var w=Vector3(places[i],places[i+1],places[i+2]).length()
  var slim=places[i+5]/w
  lists[1 if slim>3.1 else (2 if slim<1.75 else 0)].append(i)
 for shape in 3:
  if lists[shape].is_empty():continue
  var many=MultiMeshInstance3D.new()
  var m=MultiMesh.new()
  m.transform_format=MultiMesh.TRANSFORM_3D
  m.mesh=rock(shape,shape*7+3)
  m.instance_count=lists[shape].size()
  for n in m.instance_count:
   var j=lists[shape][n]
   var axes=Basis(Vector3(places[j],places[j+1],places[j+2]),Vector3(places[j+4],places[j+5],places[j+6]),Vector3(places[j+8],places[j+9],places[j+10]))
   m.set_instance_transform(n,Transform3D(axes,Vector3(places[j+12],places[j+13],places[j+14])))
  many.multimesh=m
  many.material_override=skin
  many.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  stage.add_child(many)
