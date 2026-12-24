extends Node3D

var cam=Camera3D.new()
var pilot
var rivals=[]
var ghost
var gate
var sun=DirectionalLight3D.new()
var flame=OmniLight3D.new()
var jets=[]
var garage=false
var close=false

func setup(zone):
 var env=Environment.new()
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 var sky=ShaderMaterial.new()
 sky.shader=preload("res://horizon.gdshader")
 sky.set_shader_parameter("panorama",load("res://art/"+["alps","canyon","city"][zone]+".png"))
 env.sky.sky_material=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=[Color("dcecff"),Color("ffe2ce"),Color("aea3ff")][zone]
 env.ambient_light_energy=0.93
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_exposure=0.89
 env.fog_enabled=not garage
 env.fog_light_color=[Color("99c8ef"),Color("f19566"),Color("332871")][zone]
 env.fog_density=0.00155
 env.fog_sky_affect=0.07
 cam.environment=env
 cam.far=3400
 add_child(cam)
 cam.make_current()
 add_child(sun)
 sun.rotation_degrees=Vector3(-48,-34,0)
 sun.light_energy=0.75 if zone==2 else 1.12
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=145
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS

func make_ship(model,color,exhaust,player=false):
 var hull=load("res://art/ship%d.glb"%model).instantiate()
 add_child(hull)
 for part in hull.find_children("*","MeshInstance3D",true,false):
  if part.name.begins_with("Livery") or part.name.begins_with("Engine"):
   var coat=StandardMaterial3D.new()
   coat.cull_mode=BaseMaterial3D.CULL_DISABLED
   coat.albedo_color=color
   coat.metallic=0.34
   coat.roughness=0.22
   if part.name.begins_with("Engine"):
    coat.albedo_color=exhaust
    coat.emission_enabled=true
    coat.emission=exhaust
    coat.emission_energy_multiplier=2.3
   part.material_override=coat
 var body=hull.find_child("Hull",true,false)
 if body:
  for side in [-1,1]:
   var beam=MeshInstance3D.new()
   beam.mesh=CylinderMesh.new()
   beam.mesh.top_radius=0.29
   beam.mesh.bottom_radius=0.035
   beam.mesh.height=1.0
   beam.rotation.x=-PI/2
   var mat=StandardMaterial3D.new()
   mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
   mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
   mat.albedo_color=Color(exhaust,0.84)
   beam.material_override=mat
   beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   body.add_child(beam)
   beam.position=Vector3(1.14*side,0,3.94)
   if player:jets.append(beam)
 if player:
  hull.add_child(flame)
  flame.position=Vector3(0,0.1,3.8)
  flame.light_color=exhaust
  flame.omni_range=7
 return hull

func build_track(index):
 var track=load("res://art/track%d.glb"%index).instantiate()
 add_child(track)
 var groups=JSON.parse_string(FileAccess.get_file_as_string("res://art/scatter%d.json"%index))
 for i in groups.size():
  var src=track.find_child("Scatter%d"%i,true,false)
  if not src:continue
  var copies=MultiMeshInstance3D.new()
  var m=MultiMesh.new()
  m.transform_format=MultiMesh.TRANSFORM_3D
  m.mesh=src.mesh
  var a=groups[i]
  m.instance_count=int(a.size()/16.0)
  for n in m.instance_count:
   var j=16*n
   var axes=Basis(Vector3(a[j],a[j+1],a[j+2]),Vector3(a[j+4],a[j+5],a[j+6]),Vector3(a[j+8],a[j+9],a[j+10]))
   m.set_instance_transform(n,Transform3D(axes,Vector3(a[j+12],a[j+13],a[j+14])))
  copies.multimesh=m
  copies.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(copies)
  src.hide()

func play(r,index,model,color,exhaust,record):
 setup(int(r.track.zone))
 build_track(index)
 pilot=make_ship(model,color,exhaust,true)
 for i in r.rivals.size():
  rivals.append(make_ship((i+1)%3,Color(["00deff","ffcc31","fa2461","72f441","8750ff"][i]),Color("75ecff")))
 if r.mode=="rush":
  gate=load("res://art/gate0.glb").instantiate()
  add_child(gate)
 if r.mode=="solo" and not record.is_empty():
  ghost=make_ship(model,color,exhaust)
  var tint=StandardMaterial3D.new()
  tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  tint.albedo_color=Color(0.2,0.94,1,0.28)
  tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  for mesh in ghost.find_children("*","MeshInstance3D",true,false):mesh.material_override=tint
 update_race(r,record)

func pose(obj,f,x,roll,t):
 obj.transform=f.translated_local(Vector3(x,0,0))
 var body=obj.find_child("Hull",true,false)
 if body:
  body.position.y=1.36+sin(t*5)*0.07
  body.rotation=Vector3(0.022,-roll*0.15,-roll*0.29)

func update_race(r,record):
 var f=r.frame(r.s)
 pose(pilot,f,r.x,r.turn,r.time)
 for i in rivals.size():
  var a=r.rivals[i]
  rivals[i].visible=not a.out and fposmod(a.s-r.s+45,r.track.length)<690
  if rivals[i].visible:pose(rivals[i],r.frame(a.s),a.x,0,r.time+i)
 if gate:gate.transform=r.frame(r.gate_s()).translated_local(Vector3(r.gate_x(),0,0))
 if ghost:
  var n=int(r.time*10)
  ghost.visible=n+1<record.size()
  if ghost.visible:
   var k=r.time*10-n
   pose(ghost,r.frame(lerpf(record[n][0],record[n+1][0],k)),lerpf(record[n][1],record[n+1][1],k),0,r.time)
 flame.light_energy=4.2 if r.turbo else 1.4
 for jet in jets:
  jet.scale.y=(4.9 if r.turbo else 1.2+r.v/105.0)*(1.0+sin(r.time*61)*0.05)
  jet.position.z=3.45+jet.scale.y/2
 cam.position=f*Vector3(r.x*0.94,3.5 if close else 5.5,10.3 if close else 14.0)
 cam.look_at(r.frame(r.s+27)*Vector3(r.x*0.76,1.58,0),f.basis.y)
 cam.rotate_object_local(Vector3.BACK,-r.turn*0.035)
 cam.fov=lerpf(cam.fov,60+r.v*0.071+(8 if r.turbo else 0),0.14)

func showcase(model,color,exhaust):
 garage=true
 setup(2)
 pilot=make_ship(model,color,exhaust,true)
 pose(pilot,Transform3D.IDENTITY,0,0,0)
 var floor_mesh=MeshInstance3D.new()
 floor_mesh.mesh=CylinderMesh.new()
 floor_mesh.mesh.top_radius=6.4
 floor_mesh.mesh.bottom_radius=6.7
 floor_mesh.mesh.height=0.5
 var mat=StandardMaterial3D.new()
 mat.metallic=0.65
 mat.roughness=0.24
 mat.albedo_color=Color("2c435a")
 floor_mesh.material_override=mat
 add_child(floor_mesh)
 cam.position=Vector3(8,5.3,-10)
 cam.look_at(Vector3(0,1.2,0))
 cam.h_offset=3.4
 cam.fov=46
 cam.environment.background_mode=Environment.BG_COLOR
 cam.environment.background_color=Color("0a1828")
 flame.light_energy=2.5
