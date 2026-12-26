# godot --headless -s tests/check.gd            rules, screens in both languages and one full race on every track
# godot -s tests/check.gd -- --screens          the same, with screenshots in ../preview
# Add --menus, --races, --english or --desk to run only that part.
extends SceneTree

# Words that are the same in both languages, and words of fonts and nodes.
const SAME=["CAM","START","MENU","FPS","ENGLISH","POLSKI","SLASH","RSS","AVENIR","NEXT","SEGOE","ARIAL","BLACK","HULL"]
var app
var failures=0
var letters=RegEx.create_from_string("\\p{L}+")

func _initialize():run.call_deferred()

func expect(ok,what):
 if ok:return
 failures+=1
 printerr("FAILED   "+what)

func capture(id):
 if "--screens" not in OS.get_cmdline_user_args():return
 await process_frame
 await RenderingServer.frame_post_draw
 var image=app.get_viewport().get_texture().get_image()
 image.save_png(ProjectSettings.globalize_path("res://../preview/native-"+id+".png"))
 return image

func words(text):
 return letters.search_all(text.to_upper()).map(func(hit):return hit.get_string())

# Words that only the Polish texts use.
func polish():
 var both={}
 for text in app.english.get_translated_message_list():
  for word in words(text):both[word]=true
 var list={}
 for text in app.english.get_message_list():
  for word in words(text):
   if not both.has(word):list[word]=true
 return list

# The accent of the old look.
func orange(color):
 return color.a>0 and color.s>0.65 and color.v>0.5 and (color.h<0.11 or color.h>0.97)

# Nothing on the current screen is orange, every text fits, and nothing is Polish when the game speaks English.
func look(id,forbidden={}):
 for item in app.ui.find_children("*","Control",true,false):
  var color=Color.BLACK
  if item is ColorRect:color=item.color
  elif item is Button:color=item.get_theme_stylebox("normal").bg_color
  elif item is Label:color=item.get_theme_color("font_color")
  expect(not orange(color),"no orange on "+id)
  if item is Label or item is Button:
   var shown=item.atr(item.text)
   expect(item.get_combined_minimum_size().x<=item.size.x+1,"%s has room for %s"%[id,shown])
   for word in words(shown):expect(not forbidden.has(word),"English on %s, not %s"%[id,shown])

# Every text in the code and the catalogue has an English version.
func translated():
 var quoted=RegEx.create_from_string("\"([^\"]*)\"")
 var texts=[]
 for file in ["main","loading","race","online"]:
  for line in FileAccess.get_file_as_string("res://"+file+".gd").split("\n"):
   if line.strip_edges().begins_with("#"):continue
   for hit in quoted.search_all(line):
    var text=hit.get_string(1)
    if text!=text.to_lower() and not text.ends_with(".bin") and words(text).any(func(word):return word.length()>2 and word not in SAME):texts.append(text.replace("%d. MIEJSCE","1. MIEJSCE"))
 for track in app.catalog.tracks:texts.append_array([track.name,track.tag])
 for craft in app.catalog.fleet:texts.append(craft.type)
 for engine in app.catalog.engines:texts.append(engine.name)
 # The server answers in Polish too. Its code is not in this repository.
 for hit in RegEx.create_from_string("(?:note\\(p,|text:)'([^']+)'").search_all(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://../server/server.mjs"))):texts.append(hit.get_string(1))
 var known=app.english.get_message_list()
 for text in texts:expect(text in known,"an English version of: "+text)

func tap(text):
 for item in app.find_children("*","Button",true,false):
  if item.text==text and not item.disabled:
   item.pressed.emit()
   return
 expect(false,"a button with "+text)

func language():
 var system="pl" if OS.get_locale_language()=="pl" else "en"
 expect(app.pilot.language==system and TranslationServer.get_locale().begins_with(system),"the first start follows the system language")
 translated()
 app.settings()
 tap("ENGLISH")
 expect(app.pilot.language=="en" and app.tr("USTAWIENIA")=="SETTINGS","English after a tap")
 tap("POLSKI")
 expect(app.pilot.language=="pl" and app.tr("USTAWIENIA")=="USTAWIENIA","Polish after a tap")
 app.restore({"language":"en"})
 expect(app.tr("USTAWIENIA")=="SETTINGS","the save keeps the language")
 app.restore({"language":"pl"})
 app.home()

# Mean colour of the darkest fifth of a picture.
func shadows(image):
 image.resize(64,36,Image.INTERPOLATE_LANCZOS)
 var dots=[]
 for i in 64*36:dots.append(image.get_pixel(i%64,int(i/64.0)))
 dots.sort_custom(func(a,b):return a.get_luminance()<b.get_luminance())
 var sum=Vector3.ZERO
 for i in 460:sum+=Vector3(dots[i].r,dots[i].g,dots[i].b)/460
 return sum

func covered(id):
 while app.cover.get_child_count()==0 or app.cover.get_child(0).progress<0.8:await process_frame
 if id:await capture(id)
 while app.loading:await process_frame

func run():
 app=load("res://main.tscn").instantiate()
 app.testing=true
 # All parts but the last one play on a phone.
 app.desk=false
 root.add_child(app)
 await covered("boot")
 app.set_process(false)
 await capture("home")
 var parts=Array(OS.get_cmdline_user_args()).filter(func(arg):return arg!="--screens")
 if parts.is_empty() or "--menus" in parts:
  tilt()
  numbers()
  shop()
  sound()
  graphics()
  language()
  await screens()
 if parts.is_empty() or "--races" in parts:await races()
 if parts.is_empty() or "--english" in parts:
  await english()
  await modes()
 if parts.is_empty() or "--desk" in parts:await desk()
 app.clear("finished")
 app.game=null
 app.engine.stream=null
 app.fx.stream=null
 for song in app.songs.values():song.stream=null
 await create_timer(0.35).timeout
 print("CHECK FAILED   %d"%failures if failures else "CHECK OK")
 quit(1 if failures else 0)

# Gravity for a phone leaned back from flat, with its right edge lowered by roll.
func hold(lean,roll,turned=0):
 var down=Vector3(sin(roll),-cos(roll)*sin(deg_to_rad(lean)),-cos(roll)*cos(deg_to_rad(lean)))
 # An iPhone reports portrait axes: turned is 1 with the notch on the right, -1 on the left.
 if turned:down=Vector3(-down.y*turned,down.x*turned,down.z)
 Input.set_gravity(down*9.8)

func tilt():
 for turned in [-1,1]:
  app.pilot.portrait=true
  for lean in [30,50,80,8]:
   for side in [-1,1]:
    hold(lean,side*0.3,turned)
    expect(sign(app.steering(app.gravity()))==side,"iPhone turned %d, lean %d, side %d"%[turned,lean,side])
  hold(50,0.0,turned)
  expect(app.steering(app.gravity())==0,"a level iPhone goes straight")
 app.pilot.portrait=false
 for side in [-1,1]:
  hold(50,side*0.3)
  expect(sign(app.steering(app.gravity()))==side,"screen axes, side %d"%side)
 app.pilot.reverse=true
 expect(app.steering(app.gravity())<0,"reversed steering")
 app.pilot.reverse=false
 # The centre button also recognises which axes the engine reports.
 hold(50,0.2,-1)
 app.calibrate()
 expect(app.pilot.portrait and app.steering(app.gravity())==0,"centre on portrait axes")
 hold(50,0.2)
 app.calibrate()
 expect(not app.pilot.portrait and app.steering(app.gravity())==0,"centre on screen axes")
 app.pilot.neutral=0.0
 Input.set_gravity(Vector3.ZERO)

# The number of every craft lies on its hull: in the middle, whole, not covered and not hanging in the air.
func numbers():
 for i in app.catalog.fleet.size():
  var craft=load("res://art/ship%d.glb"%i).instantiate()
  root.add_child(craft)
  var parts=craft.find_child("Hull",true,false).find_children("*","MeshInstance3D",true,false)
  var plates=parts.filter(func(part):return part.mesh.surface_get_material(0).transparency)
  expect(plates.size()==1,"craft %d has one number"%i)
  var picture=plates[0].mesh.surface_get_material(0).albedo_texture.get_image()
  if picture.is_compressed():picture.decompress()
  var size=Vector2(picture.get_size())
  var ink=Rect2(picture.get_used_rect())
  expect((ink.get_center()/size-Vector2(0.5,0.5)).length()<0.03,"the number of craft %d is in the middle of its picture, not at %s"%[i,ink.get_center()/size])
  expect(Rect2(Vector2.ONE,size-Vector2.ONE*2).encloses(ink),"no digit of craft %d is cut"%i)
  var film=plates[0].global_transform*plates[0].mesh.get_faces()
  var area=AABB(film[0],Vector3.ZERO)
  for p in film:area=area.expand(p)
  expect(absf(area.get_center().x)<0.005,"the number of craft %d is in the middle of the hull"%i)
  var below=[]
  for part in parts:
   if part==plates[0]:continue
   var faces=part.global_transform*part.mesh.get_faces()
   for n in range(0,faces.size(),3):
    var box=AABB(faces[n],Vector3.ZERO).expand(faces[n+1]).expand(faces[n+2])
    if box.position.x<area.end.x and box.end.x>area.position.x and box.position.z<area.end.z and box.end.z>area.position.z:below.append([faces[n],faces[n+1],faces[n+2]])
  var worst=0.0
  for n in range(0,film.size(),maxi(3,film.size()/120*3)):
   for p in [film[n],(film[n]+film[n+1]+film[n+2])/3]:
    var top=-9.0
    for face in below:
     var hit=Geometry3D.ray_intersects_triangle(Vector3(p.x,5,p.z),Vector3.DOWN,face[0],face[1],face[2])
     if hit:top=maxf(top,hit.y)
    worst=maxf(worst,absf(p.y-top-0.015))
  expect(worst<0.03,"the number of craft %d lies on the hull, off by %.2f"%[i,worst])
  craft.free()

func shop():
 var p=app.pilot
 var fleet=app.catalog.fleet
 expect(fleet.size()==8 and p.configs.size()==8,"eight craft, each with a setup")
 expect(p.owned==[0,1,2],"three craft to start with")
 expect(p.credits==fleet[3].cost,"the first new craft is affordable at once")
 app.shelf=3
 app.buy()
 expect(p.owned==[0,1,2,3] and p.credits==0 and p.model==3,"buying a craft")
 app.shelf=4
 app.buy()
 expect(p.owned==[0,1,2,3] and p.credits==0,"no credits, no craft")
 p.credits=9000
 app.shelf=3
 app.buy()
 expect(p.credits==9000,"an owned craft is not charged twice")
 app.cycle(1)
 expect(p.model==0,"the garage skips craft that are not owned")
 app.cycle(-1)
 expect(p.model==3,"the garage wraps around")
 expect(app.money(2500)=="2 500 KR" and app.money(12345678)=="12 345 678 KR" and app.money(50)=="50 KR","price format")
 # Version 1.2 saved three setups and knew nothing about the shop.
 var old={"track":4,"model":2,"stars":[3,2,1,1,0,0,0,0,0],"best":{0:41.5},"configs":[{"paint":5,"levels":[4,1,1],"engine":0},{"paint":1,"levels":[2,2,2],"engine":0},{"paint":2,"levels":[2,2,2],"engine":0}],"sound":false,"level":2,"motion":true}
 p.owned=[0,1,2]
 p.credits=2500
 app.restore(old)
 expect(p.configs.size()==8 and p.configs[0].paint==5 and p.configs[7].paint==fleet[7].paint,"an old save keeps its setups and gains new ones")
 expect(p.owned==[0,1,2] and p.credits==2500 and p.stars[0]==3 and p.track==4,"an old save keeps its progress")
 expect(p.music==0 and p.effects==0 and "sound" not in p,"an old save with the sound off stays silent")
 app.restore({"music":35})
 expect(p.music==35 and p.effects==0,"a new save keeps its own volumes")
 p.stars=[0,0,0,0,0,0,0,0,0]
 p.configs[0].paint=0
 p.merge({"track":0,"model":0,"best":{},"level":1,"motion":false},true)

func sound():
 expect(app.engine.bus=="effects" and app.fx.bus=="effects","engine and effects share a channel")
 for song in app.songs.values():expect(song.bus=="music" and song.stream.loop,"music loops on its own channel")
 for key in ["music","effects"]:
  for level in [100,50,0,70]:
   app.volume(level,key)
   expect(app.pilot[key]==level and is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(key)),pow(level/100.0,2)),"%s at %d"%[key,level])

func graphics():
 var view=app.get_viewport()
 for i in 4:
  app.quality("sharp",i)
  expect(is_equal_approx(view.scaling_3d_scale,[0.5,0.7,0.85,1.0][i]),"3D resolution %d"%i)
 app.restore({"scale":0})
 expect(app.pilot.sharp==1 and not app.pilot.has("scale"),"a save of version 1.3 keeps its 70%")
 easing()
 for i in 3:
  app.quality("smooth",i)
  expect(view.msaa_3d==[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][i],"edge smoothing %d"%i)
 for i in 4:
  app.quality("limit",i)
  expect(Engine.max_fps==[30,60,120,0][i],"FPS limit %d"%i)
 for i in [1,0]:
  app.quality("meter",i)
  expect(app.meter.visible==(i==1),"FPS counter %d"%i)
 app.home()

# A slow phone gets a lighter picture until it keeps up, unless the player has chosen one.
func easing():
 var race=func(fps):for i in fps*5:app.watch(1.0/fps)
 app.pilot.merge({"auto":true,"sharp":2,"shadows":2},true)
 race.call(60)
 race.call(30)
 expect(app.pilot.sharp==2 and app.pilot.shadows==2,"30 frames a second are enough")
 race.call(20)
 expect(app.pilot.sharp==1 and app.pilot.shadows==1 and is_equal_approx(app.get_viewport().scaling_3d_scale,0.7),"a slow race gets lighter")
 for i in 4:race.call(20)
 expect(app.pilot.sharp==0 and app.pilot.shadows==1,"and not lighter than 50%")
 app.quality("sharp",3)
 race.call(20)
 expect(app.pilot.sharp==3,"the choice of the player stays")
 app.pilot.shadows=2

# The music that plays on a screen, with its volume.
func heard():
 app.mix(10)
 app.mix(10)
 var list=[]
 for key in app.songs:
  if app.songs[key].playing:list.append([key,snappedf(app.songs[key].volume_linear,0.01)])
 return list

func options():
 app.touch=true
 for i in 3:
  app.tab=i
  app.settings()
  look("settings %d"%i)
  await capture("settings%d"%i)
 app.tab=0
 app.settings()
 var help=""
 for item in app.ui.get_children():
  if item is Label:help+=item.text+" "
 expect("Dopalacz" in help and "Spacja" not in help and "Esc" not in help,"no keyboard help on a phone")

func screens():
 expect(Color(app.catalog.paints[0])==app.BLUE,"the first paint is the blue of the game")
 look("home")
 var name=ProjectSettings.get_setting("application/config/name")
 ProjectSettings.set_setting("application/config/name","MAGLEV LEAGUE")
 app.home()
 look("home with a long name")
 ProjectSettings.set_setting("application/config/name",name)
 app.career()
 look("the map")
 await capture("map")
 app.events()
 look("the challenges")
 await capture("events")
 app.garage()
 look("the garage")
 await capture("garage")
 for i in range(3,8):
  app.shelf=i
  app.shop()
  look("the shop")
  app._process(0.01)
  await capture("shop%d"%i)
 await options()
 app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
 expect(app.screen=="home" and heard()==[["menu",1.0]],"menu music in the menu")

func races():
 app.touch=true
 for i in 9:
  app.pilot.track=i
  app.begin("race")
  await covered("loading" if i==0 else "")
  expect(app.stage.pilot.find_child("Hull",true,false)!=null,"the pilot has a hull")
  var wet=app.stage.find_children("*","MeshInstance3D",true,false).filter(func(part):return part.material_override is ShaderMaterial and part.material_override.shader.resource_path=="res://road.gdshader")
  expect(wet.size()==32,"track %d has a wet road in all 32 sections, not %d"%[i,wet.size()])
  signs(i)
  scenery(i)
  if i%3==0:
   app.countdown=0
   app._process(0.1)
   look("the race")
   var image=await capture("race%d"%i)
   if image:
    var picture=load("res://art/title.png").get_image()
    if picture.is_compressed():picture.decompress()
    var gap=shadows(image)-shadows(picture)
    expect(gap.length()<0.16,"race %d has the dark shadows of the title picture, off by %.3f"%[i,gap.length()])
  if i==0:
   arrows()
   await during()
  app.pause()
  app.resume()
  while not app.game.done and app.game.time<500:app.game.step(1.0/60,0,false,true)
  expect(app.game.done,"race %d has a finish"%i)
  var credits=app.pilot.credits
  app.finish()
  expect(app.pilot.credits-credits==roundi((1400-200*app.game.rank)*(1+0.1*i)/10)*10,"race %d pays for its place"%i)
  if i==0:await capture("finish")
  print("FINISH ",i," ",app.game.time," ",app.game.rank)
  app.home()
  await process_frame

# Buildings, rocks, trees and posts have the detailed materials, and nothing stands in the way of the craft.
# Without a window the copies have no places, so only a run with --screens sees what stands on the road.
func scenery(track):
 var stage=app.stage
 var road=app.catalog.tracks[track].samples
 var near={}
 for p in road:
  var cell=Vector2i(floori(p[0]/64),floori(p[2]/64))
  if cell not in near:near[cell]=[]
  near[cell].append(Vector3(p[0],p[1],p[2]))
 var copies={}
 var blocked=0
 for part in stage.find_children("*","MultiMeshInstance3D",true,false):
  var m=part.multimesh
  var skin=part.material_override
  expect(skin is ShaderMaterial,"scenery of track %d has its own shader"%track)
  if not skin is ShaderMaterial:continue
  var kind=skin.shader.resource_path.get_file().get_basename()
  copies[kind]=copies.get(kind,0)+m.instance_count
  var box=m.mesh.get_aabb()
  # A rock is much wider at its foot than beside the road, so its box is only the first guess.
  var shape=m.mesh.generate_triangle_mesh() if kind=="land" else null
  for n in m.instance_count:
   var pose=m.get_instance_transform(n)
   var middle=pose*box.get_center()
   var half=Vector3(pose.basis.x.length()*box.size.x,pose.basis.y.length()*box.size.y,pose.basis.z.length()*box.size.z)/2
   for a in [-1,0,1]:
    for b in [-1,0,1]:
     for p in near.get(Vector2i(floori(middle.x/64)+a,floori(middle.z/64)+b),[]):
      # Below the deck of the road and high above it there is room.
      if middle.y+half.y<p.y-9 or middle.y-half.y>p.y+22:continue
      var off=(p-middle)*Basis(pose.basis.x.normalized(),pose.basis.y.normalized(),pose.basis.z.normalized())
      if Vector2(maxf(0,absf(off.x)-half.x),maxf(0,absf(off.z)-half.z)).length()>=14:continue
      var back=pose.affine_inverse()
      if shape==null or range(12).any(func(k):return shape.intersect_segment(back*p,back*(p+Vector3(14,0,0).rotated(Vector3.UP,k*TAU/12)))):blocked+=1
 expect(blocked==0,"nothing stands on track %d, not %d parts"%[track,blocked])
 var skins={}
 for part in stage.find_children("*","MeshInstance3D",true,false):
  var skin=part.get_active_material(0)
  if skin is ShaderMaterial:
   var kind=skin.shader.resource_path.get_file().get_basename()
   skins[kind]=skins.get(kind,0)+1
   if kind=="steel":expect(part.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]!=null,"posts of track %d know their size"%track)
 expect(skins.get("steel",0)==128,"track %d has 128 groups of posts and barriers, not %d"%[track,skins.get("steel",0)])
 match track/3:
  0:
   expect(copies.get("tree",0)>3000 and skins.get("land",0)==1 and skins.get("water",0)==1,"track %d has trees, hills and a lake: %s %s"%[track,copies,skins])
   var before=stage.rotors.map(func(rotor):return rotor.basis)
   stage.update_race(app.game,[])
   stage._process(0.1)
   expect(before.size()==18 and range(18).all(func(n):return not before[n].is_equal_approx(stage.rotors[n].basis)),"18 wind turbines turn on track %d"%track)
  1:expect(copies.get("land",0)>100 and skins.get("land",0)==1,"track %d has rocks and desert: %s %s"%[track,copies,skins])
  2:expect(copies.get("tower",0)>3000 and skins.get("streets",0)==1,"track %d has towers and streets: %s %s"%[track,copies,skins])

func modes():
 app.pilot.track=8
 for mode in ["rush","solo","knockout"]:
  await app.begin(mode)
  var forbidden=polish()
  var steps=0
  while not app.game.done and app.game.time<500:
   app.game.step(1.0/60,0,false,false)
   steps+=1
   if steps%20:continue
   app.countdown=0.3 if steps<60 else -1.0
   app.update_hud(false)
   look(mode,forbidden)
  expect(app.game.done,mode+" has a finish")
  var credits=app.pilot.credits
  app.finish()
  look("the end of "+mode,forbidden)
  expect(app.pilot.credits>credits,mode+" pays")
  print("FINISH ",mode," ",app.game.time)
 # The next time trial meets the ghost of the first one, without the flat square of its soft shadow.
 await app.begin("solo")
 var parts=app.stage.ghost.find_children("*","MeshInstance3D",true,false).filter(func(part):return part.visible)
 expect(parts.size()>2,"the ghost has a body")
 for part in parts:
  var size=part.get_aabb().size
  var box=[size.x,size.y,size.z]
  box.sort()
  expect(box[0]>0.02 or box[1]<2,"the ghost has no shining square")

# The signs are repainted, and all but the ones with the route carry the name of the game.
func signs(track):
 var repainted=0
 for part in app.stage.find_children("*","MeshInstance3D",true,false):
  var skin=part.get_active_material(0)
  if skin is ShaderMaterial:repainted+=int(skin.shader.resource_path=="res://sign.gdshader")
  elif not app.stage.pilot.is_ancestor_of(part) and not app.stage.rivals.any(func(rival):return rival.is_ancestor_of(part)):
   expect(not orange(skin.albedo_color) or skin.albedo_texture,"no orange along track %d"%track)
 expect(repainted>20,"track %d has blue signs, not %d"%[track,repainted])
 var names=app.stage.find_children("*","Label3D",true,false)
 expect(names.size()==5 and names.all(func(name):return name.text.replace("  "," ")==ProjectSettings.get_setting("application/config/name")),"track %d shows the name of the game"%track)
 expect(names.all(func(name):return name.font.get_string_size(name.text,HORIZONTAL_ALIGNMENT_LEFT,-1,name.font_size).x*name.pixel_size<12.8),"the name fits the boards of track %d"%track)

# All screens in English.
func english():
 app.speak("en")
 app.home()
 var forbidden=polish()
 look("home",forbidden)
 await capture("en-home")
 app.career()
 look("the map",forbidden)
 await capture("en-map")
 app.events()
 look("the challenges",forbidden)
 await capture("en-events")
 for i in 8:
  app.shelf=i
  app.shop()
  look("the shop",forbidden)
  if i==4:await capture("en-shop")
 app.garage()
 look("the garage",forbidden)
 app.pilot.configs[app.pilot.model].engine=0
 app.pilot.awards.clear()
 app.change_engine()
 look("the garage",forbidden)
 await capture("en-garage")
 for keys in [true,false]:
  app.touch=not keys
  for i in 3:
   app.tab=i
   app.settings()
   look("settings",forbidden)
   if not keys:await capture("en-settings%d"%i)
 app.tab=0
 for change in [app.toggle_tilt,app.invert_tilt,app.calibrate,app.toggle_tilt]:
  change.call()
  app.show_motion()
  look("tilt settings",forbidden)
 app.pilot.track=0
 app.begin("race")
 await covered("en-loading")
 app.countdown=0
 app._process(0.1)
 look("the race",forbidden)
 await capture("en-race")
 app.pause()
 look("the pause",forbidden)
 await capture("en-pause")
 app.game.time=121.4
 app.game.rank=2
 app.finish()
 look("the end",forbidden)
 await capture("en-finish")
 app.loading_error(Node.new())
 look("an error",forbidden)
 app.home()

# Settings opened from a paused race change the picture at once and lead back to the race.
func during():
 expect(heard()==[["race",1.0]],"race music in a race")
 app.pause()
 await capture("pause")
 expect(heard()==[["race",0.4]],"quieter music in a paused race")
 app.settings()
 expect(heard()==[["race",1.0]],"full music while its volume is set")
 for i in [0,1,2]:
  app.quality("shadows",i)
  expect(app.stage.sun.shadow_enabled==(i>0),"shadows %d"%i)
 for i in [0,1]:
  app.quality("bloom",i)
  expect(app.stage.cam.environment.glow_enabled==(i==1),"bloom %d"%i)
 app.back()
 expect(app.screen=="paused","settings lead back to the pause")

func arrows():
 app.pilot.motion=true
 hold(50,0.0)
 app._process(0.05)
 expect(not app.hud.left.visible and not app.hud.right.visible,"tilt hides the arrows")
 expect(app.hud.brake.visible and app.hud.turbo.visible,"tilt keeps brake and boost")
 Input.set_gravity(Vector3.ZERO)
 app._process(0.05)
 expect(app.hud.left.visible and app.hud.right.visible,"arrows return without a sensor")
 app.pilot.motion=false

# A computer has a smaller interface than a phone. It holds on to the edges of a window of any size.
func desk():
 app.desk=true
 app.touch=false
 for screen in ["home","career","events","garage","shop","settings","online","race","pause"]:
  if screen=="online":
   app.link.set_process(false)
   app.link.status="on"
   app.link.me={"id":"K7MXQ2","name":"Nova","discord":false}
   app.link.friends=[{"id":"A","name":"Kometa","state":"on"}]
   app.link.room={"code":"AB7K","track":7,"state":"open","race":0,"grid":[],"players":[{"id":"K7MXQ2","name":"Nova","model":0,"paint":0,"here":true,"time":null}]}
  if screen=="race":await app.begin("race")
  else:app.call(screen)
  # Width and height of the window, and the size of an element compared with a phone.
  for window in [[1280,720,0.8],[1920,1080,2/3.0],[2560,1369,2/3.0],[3440,1440,2/3.0],[1024,768,1.0]]:
   root.size=Vector2i(window[0],window[1])
   app.fit()
   await process_frame
   await process_frame
   var id="%s in a window of %d x %d"%[screen,window[0],window[1]]
   expect(is_equal_approx(root.content_scale_factor,window[2]),"%s is smaller: %.2f"%[id,root.content_scale_factor])
   inside(id)
   if screen=="home":
    var view=root.get_visible_rect().size
    expect(is_equal_approx(button("»    START WYŚCIGU").position.x,74),"the menu keeps to the left edge: "+id)
    expect(is_equal_approx(view.x-button("USTAWIENIA").get_rect().end.x,57),"the settings keep to the right edge: "+id)
 app.link.room=null
 app.link.me=null
 app.link.status="off"
 app.game=null
 app.home()
 await window()
 app.desk=false
 app.tab=0
 app.settings()
 expect(button("EKRAN")==null,"a phone has no window to set")
 app.home()
 root.content_scale_factor=1
 root.size=Vector2i(1280,720)

# The window, its resolution and the size of the interface.
func window():
 var sizes=func(full,monitor,desktop):
  app.pilot.full=full
  return app.resolutions(monitor,desktop).map(func(size):return "%dx%d"%[size.x,size.y])
 for case in [
  [0,Vector2i(2560,1440),Vector2i(2560,1392),["1280x720","1600x900","1920x1080"]],
  [1,Vector2i(2560,1440),Vector2i(2560,1392),["1280x720","1600x900","1920x1080","2560x1440"]],
  [0,Vector2i(1920,1080),Vector2i(1920,1032),["1280x720","1600x900"]],
  [1,Vector2i(3440,1440),Vector2i(3440,1392),["1720x720","2150x900","2580x1080","3440x1440"]],
  [1,Vector2i(1366,768),Vector2i(1366,728),["1280x720","1366x768"]],
  [0,Vector2i(1080,1920),Vector2i(1080,1872),[]]]:
  var found=sizes.call(case[0],case[1],case[2])
  expect(found==case[3],"%s for %s, full %d: %s"%[case[3],case[1],case[0],found])
 app.pilot.full=0
 for lang in ["pl","en"]:
  app.speak(lang)
  app.tab=0
  app.settings()
  tap("EKRAN")
  look("the window settings in "+lang,polish() if lang=="en" else {})
 app.speak("pl")
 root.size=Vector2i(1920,1080)
 for row in [["MAŁY",8/15.0],["DUŻY",5/6.0],["ŚREDNI",2/3.0]]:
  tap(row[0])
  expect(is_equal_approx(root.content_scale_factor,row[1]),"%s interface: %.2f"%[row[0],root.content_scale_factor])
 expect(app.pilot.size==1,"the save keeps the size of the interface")
 if DisplayServer.get_name()=="headless":return
 var monitor=DisplayServer.screen_get_size(root.current_screen)
 tap("1600 × 900")
 await process_frame
 expect(root.size==Vector2i(1600,900) and root.mode==Window.MODE_WINDOWED,"a window of 1600x900, not %s"%root.size)
 expect(chosen("1600 × 900") and not chosen("1280 × 720"),"the button of this resolution is lit")
 tap("PEŁNY EKRAN")
 await process_frame
 expect(root.size==monitor and root.mode==Window.MODE_EXCLUSIVE_FULLSCREEN,"the whole monitor, not %s"%root.size)
 expect(chosen("%d × %d"%[monitor.x,monitor.y]) and root.scaling_3d_scale==1,"a full screen starts with its own resolution")
 tap("1280 × 720")
 expect(root.size==monitor and is_equal_approx(root.scaling_3d_scale,720.0/monitor.y),"the full screen shows 3D in 720 lines: %.2f"%root.scaling_3d_scale)
 tap("GRAFIKA")
 tap("70%")
 expect(is_equal_approx(root.scaling_3d_scale,0.7*720/monitor.y),"70% of the chosen resolution")
 tap("100%")
 tap("EKRAN")
 tap("OKNO")
 await process_frame
 expect(root.size==Vector2i(1600,900) and root.mode==Window.MODE_WINDOWED and root.scaling_3d_scale==1,"back to the window, sharp again")
 # The next start on the same monitor, and on a smaller one than the window was made for.
 app.pilot.frame[0]=99999
 app.arrange()
 expect(root.size==app.resolutions()[-1],"the largest window that fits")
 app.pilot.frame=[720,0]
 app.arrange()

func chosen(text):
 return button(text).get_theme_stylebox("normal").bg_color.is_equal_approx(app.DEEP)

func button(text):
 for item in app.ui.find_children("*","Button",true,false):
  if item.text==text:return item

# Everything lies in the window, and no button touches another one.
func inside(id):
 var view=root.get_visible_rect().grow(0.6)
 var taken=[]
 for item in app.ui.find_children("*","Control",true,false):
  if not item.is_visible_in_tree() or item is ScrollBar:continue
  var rect=item.get_global_rect()
  expect(view.encloses(rect),"%s is inside %s, not at %s"%[item.text if "text" in item else item.get_class(),id,rect])
  if item is Button:
   for other in taken:expect(not rect.grow(-0.6).intersects(other),"%s has its own place on %s"%[item.text,id])
   taken.append(rect)
