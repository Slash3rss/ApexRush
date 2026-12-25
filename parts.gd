@tool
# Runs when Godot imports a track: every flat side of the posts and barriers gets its place in metres (UV) and its size (UV2) for steel.gdshader.
extends EditorScenePostImport

func _post_import(scene):
 for part in scene.find_children("*","MeshInstance3D",true,false):
  var old=part.mesh.surface_get_arrays(0)
  if old[Mesh.ARRAY_TEX_UV]!=null:continue
  var points=old[Mesh.ARRAY_VERTEX]
  var place=PackedVector2Array()
  var size=PackedVector2Array()
  place.resize(points.size())
  size.resize(points.size())
  for i in range(0,points.size()-5,6):
   # A side is two triangles: corner, below, beside, below, across, beside. Strips along the road join their corners in another order.
   var strip=points[i+3].distance_squared_to(points[i+2])<0.0004
   var a=points[i]
   var b=points[i+1]
   var d=points[i+2]
   if not strip and (points[i+3].distance_squared_to(b)>0.0004 or points[i+5].distance_squared_to(d)>0.0004):continue
   if strip:
    b=points[i+2]
    d=points[i+1]
   var wide=a.distance_to(d)
   var high=a.distance_to(b)
   var corners=[Vector2.ZERO,Vector2(0,high),Vector2(wide,0),Vector2(0,high),Vector2(wide,high),Vector2(wide,0)]
   if strip:corners=[Vector2.ZERO,Vector2(wide,0),Vector2(0,high),Vector2(0,high),Vector2(wide,0),Vector2(wide,high)]
   for n in 6:
    place[i+n]=corners[n]
    size[i+n]=Vector2(wide,high)
  var arrays=[]
  arrays.resize(Mesh.ARRAY_MAX)
  arrays[Mesh.ARRAY_VERTEX]=points
  arrays[Mesh.ARRAY_NORMAL]=old[Mesh.ARRAY_NORMAL]
  arrays[Mesh.ARRAY_TEX_UV]=place
  arrays[Mesh.ARRAY_TEX_UV2]=size
  arrays[Mesh.ARRAY_INDEX]=old[Mesh.ARRAY_INDEX]
  var mesh=ArrayMesh.new()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  mesh.surface_set_material(0,part.mesh.surface_get_material(0))
  part.mesh=mesh
 return scene
