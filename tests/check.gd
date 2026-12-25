# godot --headless -s tests/check.gd            rules, screens in both languages and one full race on every track
# godot -s tests/check.gd -- --screens          the same, with screenshots in ../preview
# Add --menus, --races or --english to run only that part.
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
 root.add_child(app)
 await covered("boot")
 app.set_process(false)
 await capture("home")
 var parts=Array(OS.get_cmdline_user_args()).filter(func(arg):return arg!="--screens")
 if parts.is_empty() or "--menus" in parts:
  tilt()
  shop()
  sound()
  graphics()
  language()
  await screens()
 if parts.is_empty() or "--races" in parts:await races()
 if parts.is_empty() or "--english" in parts:
  await english()
  await modes()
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
 app.quality("scale",0)
 expect(is_equal_approx(view.scaling_3d_scale,0.7),"3D resolution of 70%")
 app.quality("scale",2)
 expect(view.scaling_3d_scale==1,"full 3D resolution")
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
 app.back()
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
