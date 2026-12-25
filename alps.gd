# The forest of the Alps. The map holds two crossed pictures for every spruce, here each pair becomes one tree with three.
extends RefCounted

func build(stage,places):
 var tool=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 for n in 3:
  var out=Vector3(cos(n*PI/3),0,sin(n*PI/3))*0.5
  for corner in [[-1,1],[1,1],[1,0],[-1,1],[1,0],[-1,0]]:
   tool.set_uv(Vector2(corner[0]*0.5+0.5,corner[1]))
   tool.add_vertex(out*corner[0]+Vector3(0,0.5-corner[1],0))
 tool.generate_normals()
 var many=MultiMeshInstance3D.new()
 var m=MultiMesh.new()
 m.transform_format=MultiMesh.TRANSFORM_3D
 m.mesh=tool.commit()
 m.instance_count=int(places.size()/32.0)
 for n in m.instance_count:
  var j=32*n
  var high=places[j+5]*1.12
  m.set_instance_transform(n,Transform3D(Basis(Vector3.UP,atan2(-places[j+2],places[j])).scaled(Vector3(high*0.5,high,high*0.5)),Vector3(places[j+12],places[j+13],places[j+14])))
 many.multimesh=m
 many.material_override=ShaderMaterial.new()
 many.material_override.shader=preload("res://tree.gdshader")
 many.material_override.set_shader_parameter("pine",load("res://art/pine.png"))
 many.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 stage.add_child(many)
