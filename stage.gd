extends Node3D

const City=preload("res://city.gd")
const Canyon=preload("res://canyon.gd")
const Alps=preload("res://alps.gd")

# Light of every zone after the title picture. The last row is the garage.
const LOOKS=[
 {"art":"alps","sun":Color("ffc788"),"power":2.6,"height":0.44,"shade":Color("8fb0c4"),"fill":0.5,"fog":Color("6d8a9c"),"haze":0.0011,"tint":Color("d9e0de"),"richness":0.42,"glow":Color("ffcf9a"),"exposure":0.82},
 {"art":"canyon","sun":Color("ffb066"),"power":2.6,"height":0.4,"shade":Color("8d9db4"),"fill":0.5,"fog":Color("94705f"),"haze":0.0011,"tint":Color("b9b4b0"),"richness":0.75,"glow":Color("ffae62"),"exposure":0.95},
 {"art":"city","sun":Color("9cc4e6"),"power":0.6,"height":0.8,"shade":Color("7fa0bd"),"fill":0.5,"fog":Color("1a2350"),"haze":0.0014,"tint":Color("c4ccd0"),"richness":0.8,"glow":Color("000000"),"exposure":1.0},
 {"art":"alps","sun":Color("ffdfba"),"power":1.35,"height":0.9,"shade":Color("93b4c8"),"fill":0.75,"fog":Color("000000"),"haze":0.0,"tint":Color("cbd6d8"),"richness":0.5,"glow":Color("ffcf9a"),"exposure":1.0}
]
# The blue of slash3rss.dev.
const BLUE=Color("3b82f6")
var fleet
var face
var cam=Camera3D.new()
var pilot
var rivals=[]
var ghost
var gate
var sun=DirectionalLight3D.new()
var flame=OmniLight3D.new()
var jets=[]
var rotors=[]
var garage=false
var close=false

# heading: direction of the start line. The sun hangs low ahead of it, to the left.
func setup(look,heading=Vector3.FORWARD):
 var env=Environment.new()
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 var sky=ShaderMaterial.new()
 sky.shader=preload("res://horizon.gdshader")
 sky.set_shader_parameter("panorama",load("res://art/"+look.art+".png"))
 for key in ["tint","richness","glow"]:sky.set_shader_parameter(key,look[key])
 env.sky.sky_material=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=look.shade
 env.ambient_light_energy=look.fill
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.tonemap_exposure=look.exposure
 env.tonemap_white=5
 env.fog_enabled=not garage
 env.fog_light_color=look.fog
 env.fog_density=look.haze
 env.fog_sun_scatter=0.25
 env.fog_sky_affect=0.05
 env.glow_intensity=0.55
 env.glow_hdr_threshold=0.95
 env.adjustment_enabled=true
 env.adjustment_color_correction=curves()
 cam.environment=env
 cam.far=3400
 add_child(cam)
 cam.make_current()
 add_child(sun)
 var toward=heading.slide(Vector3.UP).normalized().rotated(Vector3.UP,0.36)
 sun.basis=Basis.looking_at(-(toward+Vector3.UP*look.height))
 sun.light_color=look.sun
 sun.light_energy=look.power
 sun.light_specular=0.45

func adapt(options):
 var low=options.shadows==1
 sun.shadow_enabled=options.shadows>0
 sun.directional_shadow_max_distance=80 if low else 145
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL if low else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 cam.environment.glow_enabled=options.bloom==1

# Tone curves of the title picture: shadows sink to blue-black, red leads only in the highlights.
func curves():
 var map=GradientTexture1D.new()
 map.gradient=Gradient.new()
 map.gradient.offsets=PackedFloat32Array([0,0.12,0.3,0.55,0.8,1])
 map.gradient.colors=PackedColorArray([Color(0,0.004,0.01),Color(0.068,0.09,0.102),Color(0.235,0.272,0.293),Color(0.54,0.552,0.556),Color(0.825,0.81,0.79),Color(1,0.985,0.96)])
 return map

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
    coat.albedo_color=Color.BLACK
    coat.emission_enabled=true
    coat.emission=exhaust*exhaust
    coat.emission_energy_multiplier=1.5
   part.material_override=coat
  elif part.mesh.surface_get_material(0).transparency:part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var body=hull.find_child("Hull",true,false)
 if body:
  for jet in fleet[model].get("jets",[[-1.14,0,3.45,1],[1.14,0,3.45,1]]):
   var beam=MeshInstance3D.new()
   beam.mesh=CylinderMesh.new()
   beam.mesh.top_radius=0.5*jet[3]
   beam.mesh.bottom_radius=0.14*jet[3]
   beam.mesh.height=1.0
   beam.mesh.cap_top=false
   beam.mesh.cap_bottom=false
   beam.rotation.x=-PI/2
   var mat=ShaderMaterial.new()
   mat.shader=preload("res://jet.gdshader")
   mat.set_shader_parameter("color",exhaust)
   beam.material_override=mat
   beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   body.add_child(beam)
   beam.position=Vector3(jet[0],jet[1],jet[2]+0.5)
   if player:jets.append([beam,jet])
 if player:
  hull.add_child(flame)
  flame.position=Vector3(0,0.1,3.8)
  flame.light_color=exhaust
  flame.omni_range=7
 return hull

func coat(shader,values):
 var skin=ShaderMaterial.new()
 skin.shader=shader
 for key in values:skin.set_shader_parameter(key,values[key])
 return skin

# Colours of the rock from the bottom up, for land.gdshader.
func layers(colors):
 var map=GradientTexture1D.new()
 map.gradient=Gradient.new()
 var at=PackedFloat32Array()
 var list=PackedColorArray()
 for i in colors.size():
  # Every layer keeps its colour for most of its height.
  at.append_array([(i+0.12)/colors.size(),(i+0.88)/colors.size()])
  list.append_array([Color(colors[i]),Color(colors[i])])
 map.gradient.offsets=at
 map.gradient.colors=list
 return map

func build_track(index,night,forest,route):
 var track=load("res://art/track%d.glb"%index).instantiate()
 add_child(track)
 var road=ShaderMaterial.new()
 road.shader=preload("res://road.gdshader")
 road.set_shader_parameter("strip",Color("37cfff" if night else "61efff"))
 road.set_shader_parameter("kerb",BLUE)
 var signs=[]
 var rough=load("res://art/rough.png")
 var land
 if forest:land=coat(preload("res://land.gdshader"),{"rough":rough,"rock":load("res://art/rock.png"),"layers":layers(["39434c","525d66","434e57","66717a","4a555e"]),"turn":190.0,"soil":Color("20291f"),"dust":Color("3c4836"),"snow":105.0,"facets":0.25})
 elif not night:land=coat(preload("res://land.gdshader"),{"rough":rough,"rock":load("res://art/rock.png"),"layers":layers(["6e3325","8f4630","5c2a20","a65a3c","7a3a29","b87250","86402c","60291f","9c5136"]),"turn":170.0,"soil":Color("7e412c"),"dust":Color("a96a48")})
 for part in track.find_children("*","MeshInstance3D",true,false):
  var mat=part.mesh.surface_get_material(0)
  # Only the asphalt is both textured and metallic.
  if mat.albedo_texture and mat.metallic>0.2:
   road.set_shader_parameter("surface",mat.albedo_texture)
   part.material_override=road
  elif mat.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED and mat.albedo_color.b>0.95 and mat.albedo_color.r<0.5:
   mat.albedo_color=Color("00c4f2")
  elif mat.albedo_texture and mat.albedo_texture.get_width()>=4*mat.albedo_texture.get_height():
   var skin=ShaderMaterial.new()
   skin.shader=preload("res://sign.gdshader")
   skin.set_shader_parameter("surface",mat.albedo_texture)
   skin.set_shader_parameter("accent",BLUE)
   part.material_override=skin
   if mat.albedo_texture.get_width()==1024:signs.append(part)
  elif mat.vertex_color_use_as_albedo:part.material_override=land
  elif mat.albedo_color==Color("e9eff5"):
   if part.get_parent() not in rotors and part.get_parent().get_child_count()==4:rotors.append(part.get_parent())
  elif part.mesh.surface_get_format(0)&Mesh.ARRAY_FORMAT_TEX_UV2:
   if mat.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED:
    if mat.albedo_color.r>0.95 and mat.albedo_color.b<0.15:mat.albedo_color=BLUE
    continue
   var paint=BLUE if mat.albedo_color.r>0.95 and mat.albedo_color.b<0.15 else mat.albedo_color
   part.material_override=coat(preload("res://steel.gdshader"),{"rough":rough,"paint":paint,"lamp":Color("37cfff" if night else "61efff"),"metal":0.0 if paint.b>0.85 else 0.45})
  elif part.mesh.get_aabb().size.x>4000 and night:
   part.material_override=ShaderMaterial.new()
   part.material_override.shader=preload("res://streets.gdshader")
  elif part.mesh.get_aabb().size.x>4000:part.material_override=coat(preload("res://water.gdshader"),{"slope":load("res://art/wave.png"),"deep":Color("123642")})
 # The start and every second sign over the road carry the name of the game, the others the route.
 for i in signs.size():
  if i>0 and i%2==0:continue
  signs[i].material_override.set_shader_parameter("bare",true)
  var title=Label3D.new()
  title.text=ProjectSettings.get_setting("application/config/name").replace(" ","  ")
  title.font=face
  title.font_size=96
  title.outline_size=0
  title.pixel_size=minf(0.0234,12.4/face.get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,96).x)
  title.position.z=0.05
  signs[i].add_child(title)
 var groups=JSON.parse_string(FileAccess.get_file_as_string("res://art/scatter%d.json"%index))
 for i in groups.size():
  var src=track.find_child("Scatter%d"%i,true,false)
  if not src:continue
  if night:City.new().build(self,groups[i],route)
  elif forest:Alps.new().build(self,groups[i])
  else:Canyon.new().build(self,groups[i],land)
  src.hide()

# The wind turbines turn.
func _process(dt):
 for rotor in rotors:rotor.rotate_object_local(Vector3.BACK,dt*0.63)

func play(r,index,model,color,exhaust,record):
 var zone=int(r.track.zone)
 setup(LOOKS[zone],-r.frame(0).basis.z)
 build_track(index,zone==2,zone==0,r.track)
 pilot=make_ship(model,color,exhaust,true)
 for i in r.rivals.size():
  var look=r.rivals[i].get("look",[(model+1+i)%fleet.size(),Color(["00deff","ffcc31","fa2461","72f441","8750ff"][i]),Color("75ecff"),""])
  rivals.append(make_ship(look[0],look[1],look[2]))
  if look[3]:tag(rivals[i],look[3])
 if r.mode=="rush":
  gate=load("res://art/gate0.glb").instantiate()
  add_child(gate)
 if r.mode=="solo" and not record.is_empty():
  ghost=make_ship(model,color,exhaust)
  var tint=StandardMaterial3D.new()
  tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  tint.albedo_color=Color(0.2,0.94,1,0.28)
  tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  for mesh in ghost.find_children("*","MeshInstance3D",true,false):
   mesh.material_override=tint
   # The soft shadow under the craft is a flat square, which would shine here.
   var own=mesh.mesh.surface_get_material(0)
   mesh.visible=own==null or not own.transparency
 update_race(r,record)

# The nick stays above the craft, in the same size from near and far.
func tag(ship,nick):
 var title=Label3D.new()
 title.text=nick
 title.font=face
 title.font_size=40
 title.outline_size=14
 title.outline_modulate=Color("031425")
 title.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 title.fixed_size=true
 title.no_depth_test=true
 title.pixel_size=0.0009
 title.position.y=3.7
 ship.add_child(title)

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
  if rivals[i].visible:pose(rivals[i],r.frame(a.s),a.x,a.get("turn",0.0),r.time+i)
 if gate:gate.transform=r.frame(r.gate_s()).translated_local(Vector3(r.gate_x(),0,0))
 if ghost:
  var n=int(r.time*10)
  ghost.visible=n+1<record.size()
  if ghost.visible:
   var k=r.time*10-n
   pose(ghost,r.frame(lerpf(record[n][0],record[n+1][0],k)),lerpf(record[n][1],record[n+1][1],k),0,r.time)
 flame.light_energy=4.2 if r.turbo else 1.4
 for pair in jets:
  var beam=pair[0]
  beam.scale.y=(4.9 if r.turbo else 1.2+r.v/105.0)*(1.0+sin(r.time*61)*0.05)*pair[1][3]
  beam.position.z=pair[1][2]+beam.scale.y/2
 cam.position=f*Vector3(r.x*0.94,3.5 if close else 5.5,10.3 if close else 14.0)
 cam.look_at(r.frame(r.s+27)*Vector3(r.x*0.76,1.58,0),f.basis.y)
 cam.rotate_object_local(Vector3.BACK,-r.turn*0.035)
 cam.fov=lerpf(cam.fov,60+r.v*0.071+(8 if r.turbo else 0),0.14)

func showcase(model,color,exhaust):
 garage=true
 setup(LOOKS[3],Vector3.RIGHT)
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
 mat.albedo_color=Color("3c4a55")
 floor_mesh.material_override=mat
 add_child(floor_mesh)
 cam.position=Vector3(8,5.3,-10)
 cam.look_at(Vector3(0,1.2,0))
 cam.h_offset=3.4
 cam.fov=46
 cam.environment.background_mode=Environment.BG_COLOR
 cam.environment.background_color=Color("1a2b36")
 cam.environment.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 flame.light_energy=2.5
