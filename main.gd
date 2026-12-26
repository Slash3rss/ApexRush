extends Node3D
const Race=preload("res://race.gd")
const Stage=preload("res://stage.gd")
const Loader=preload("res://loading.gd")
const Online=preload("res://online.gd")
const BLUE=Color("3b82f6")
# The buttons are darker, so that white text stands out.
const DEEP=Color("2c68e7")
const ICE=Color("74f5ff")
const GOLD=Color("ffce59")
const DARK=Color("081426ef")
const MODES={"race":"Wyścig","solo":"Próba czasowa","rush":"Pogoń za czasem","knockout":"Eliminacja","online":"Wyścig online"}
const SAVE="user://pilot.bin"
# Label, key and the values at both ends of the bar.
const SPECS=[["PRĘDKOŚĆ","speed",88,113],["DOPALACZ","boost",125,170],["PRZYSPIESZENIE","acc",18,44],["PRZYCZEPNOŚĆ","grip",0.55,1.4],["OSZCZĘDNOŚĆ ENERGII","drain",34,14]]
# Label, key and value names of the graphics settings.
const GRAPHICS=[["ROZDZIELCZOŚĆ 3D","sharp",["50%","70%","85%","100%"]],["CIENIE","shadows",["WYŁ.","NISKIE","WYSOKIE"]],["WYGŁADZANIE KRAWĘDZI","smooth",["WYŁ.","2×","4×"]],["POŚWIATA ŚWIATEŁ","bloom",["WYŁ.","WŁ."]],["LIMIT FPS","limit",["30","60","120","BRAK"]],["LICZNIK FPS","meter",["WYŁ.","WŁ."]]]
# What the online screen says about the connection, and what the list says about a friend.
const LINK={"off":"Brak połączenia z serwerem. Próbuję ponownie…","connecting":"Łączenie z serwerem…","on":"","moved":"Twoje konto działa teraz na innym urządzeniu.","old":"Zaktualizuj grę, aby grać online.","full":"Za dużo prób. Spróbuj ponownie później."}
const PRESENCE={"on":["ONLINE",Color("8be36b")],"room":["W POKOJU",Color("74f5ff")],"race":["W WYŚCIGU",Color("ffce59")],"off":["OFFLINE",Color("7d8da3")],"asked":["CZEKA",Color("7d8da3")],"asks":["ZAPRASZA",Color("ffce59")]}
var catalog
var pilot={"key":"","track":0,"model":0,"stars":[0,0,0,0,0,0,0,0,0],"best":{},"ghosts":{},"awards":{},"configs":[],"owned":[0,1,2],"credits":2500,"level":1,"motion":false,"reverse":false,"neutral":0.0,"portrait":OS.has_feature("ios"),
 # A computer only: size of the interface, full screen, and the lines of the picture in a window and in full screen (0 is all).
 "size":1,"full":0,"frame":[720,0],
 "music":60,"effects":80,"sharp":2 if OS.has_feature("mobile") else 3,"auto":OS.has_feature("mobile"),"shadows":2,"smooth":1,"bloom":1,"limit":3,"meter":0,"language":"pl" if OS.get_locale_language()=="pl" else "en"}
var english=preload("res://english.gd").new()
var ui=CanvasLayer.new()
# Above the screens: the FPS counter and invitations.
var top=CanvasLayer.new()
# Where the next label or button goes.
var page=ui
var link=Online.new()
var card
var raced=""
var sent=0.0
var earned=0
var word=""
var removing=""
var heavy=SystemFont.new()
var font=SystemFont.new()
var screen="home"
var stage
var game
var countdown=3.0
var armed=false
var hud={}
var engine=AudioStreamPlayer.new()
var fx=AudioStreamPlayer.new()
var songs={}
var tab=0
var meter
# Frames and seconds of racing since the last look at the speed.
var pace=Vector2.ZERO
var touch=DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
var fingers={}
var phase=0.0
var notice=""
var preview_angle=0.0
var testing=false
# A computer shows smaller elements than a phone.
var desk=not OS.has_feature("mobile")
# The side of the screen that the next elements hold on to: 0 is left or top, 1 is right or bottom.
var side=Vector2(0.5,0.5)
var loading=false
var cover=CanvasLayer.new()
var facing=-1.0
var shelf=3

func _ready():
 loading=true
 font.font_names=PackedStringArray(["Avenir Next","Segoe UI","Arial"])
 font.font_weight=700
 heavy.font_names=PackedStringArray(["Arial Black","Avenir Next","Arial"])
 heavy.font_weight=900
 heavy.font_italic=true
 add_child(ui)
 get_window().size_changed.connect(fit)
 fit()
 TranslationServer.add_translation(english)
 speak(pilot.language)
 cover.layer=20
 add_child(cover)
 top.layer=30
 add_child(top)
 page=top
 side=Vector2(0.5,0)
 meter=label("",490,4,300,15,ICE,1)
 page=ui
 if AudioServer.bus_count==1:
  AudioServer.add_bus_effect(0,AudioEffectHardLimiter.new())
  for bus in ["music","effects"]:
   AudioServer.add_bus()
   AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
 var splash=Loader.new(font,heavy)
 splash.wide=desk
 cover.add_child(splash)
 await get_tree().process_frame
 catalog=JSON.parse_string(FileAccess.get_file_as_string("res://art/catalog.json"))
 for i in catalog.tracks.size():catalog.tracks[i].number=i+1
 restore(null if testing else saved())
 if not await splash.fetch(["res://art/motor.wav","res://art/fx.wav","res://art/title.png","res://art/menu.ogg","res://art/race.ogg"]):
  return loading_error(splash,true)
 for key in ["menu","race"]:
  songs[key]=AudioStreamPlayer.new()
  songs[key].stream=load("res://art/"+key+".ogg")
  songs[key].stream.loop=true
  songs[key].bus="music"
  songs[key].volume_linear=0
  add_child(songs[key])
 for player in [engine,fx]:
  player.bus="effects"
  add_child(player)
 engine.stream=load("res://art/motor.wav")
 engine.volume_db=2
 engine.finished.connect(func():
  if screen=="driving":engine.play())
 fx.stream=load("res://art/fx.wav")
 fx.volume_db=-3
 home()
 add_child(link)
 link.changed.connect(news)
 link.told.connect(tell)
 link.key=pilot.key
 if pilot.key:link.open()
 if not testing:link.page.connect(func(url):OS.shell_open(url))
 await reveal(splash)

func reveal(splash):
 splash.progress=0.95
 splash.caption="PRZYGOTOWANIE OBRAZU"
 await get_tree().process_frame
 if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
 await splash.dismiss(testing)
 loading=false

func loading_error(splash,boot=false):
 splash.queue_free()
 clear("error")
 loading=false
 label("Nie udało się wczytać gry." if boot else "Nie udało się wczytać trasy.",100,230,1080,32,BLUE,1)
 if boot:button("SPRÓBUJ PONOWNIE",425,390,430,68,get_tree().reload_current_scene)
 else:button("WRÓĆ DO MENU",425,390,430,68,home)

# A computer names the folder of the save after the game, and the game was APEX RUSH before.
func saved():
 for path in [SAVE,OS.get_user_data_dir().get_base_dir().path_join("APEX RUSH/pilot.bin")]:
  if FileAccess.file_exists(path):return FileAccess.open(path,FileAccess.READ).get_var()

func restore(data):
 if data is Dictionary:
  # Version 1.2 had one switch for all sound.
  if data.get("sound")==false:data.merge({"music":0,"effects":0})
  data.erase("sound")
  # Version 1.3 began at 70%.
  if data.has("scale"):data.sharp=data.scale+1
  data.erase("scale")
  pilot.merge(data,true)
 for i in range(pilot.configs.size(),catalog.fleet.size()):
  pilot.configs.append({"paint":int(catalog.fleet[i].paint),"levels":[2,2,2],"engine":0})
 for key in ["music","effects"]:volume(pilot[key],key)
 speak(pilot.language)
 if desk and not testing:arrange()
 else:adapt()

func speak(language):
 pilot.language=language
 TranslationServer.set_locale(language)

func volume(level,key):
 pilot[key]=int(level)
 AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(key),pow(level/100.0,2))

func adapt():
 fit()
 var sharp=[0.5,0.7,0.85,1.0][pilot.sharp]
 # Full screen always has all pixels of the monitor, so the interface stays sharp and only the 3D picture has fewer lines.
 if desk and pilot.full and pilot.frame[1]:sharp*=minf(1,pilot.frame[1]/float(get_window().size.y))
 get_viewport().scaling_3d_scale=sharp
 get_viewport().msaa_3d=pilot.smooth
 Engine.max_fps=[30,60,120,0][pilot.limit]
 meter.visible=pilot.meter==1
 if stage:stage.adapt(pilot)

# Puts the game in a window or on the whole monitor.
func arrange():
 var window=get_window()
 window.mode=Window.MODE_EXCLUSIVE_FULLSCREEN if pilot.full else Window.MODE_WINDOWED
 # A window made for a larger monitor gets the largest size that fits on this one.
 var list=[] if pilot.full else resolutions().filter(func(size):return size.y<=pilot.frame[0])
 if list:
  window.size=list[-1]
  window.move_to_center()
 adapt()

# What to choose from: windows that fit on the desktop with their title, or pictures for the full screen up to the whole monitor.
func resolutions(monitor=DisplayServer.screen_get_size(get_window().current_screen),desktop=DisplayServer.screen_get_usable_rect(get_window().current_screen).size):
 var room=desktop+get_window().size-get_window().get_size_with_decorations()
 var list=[]
 for lines in [720,900,1080,1440,2160]:
  var size=Vector2i(2*roundi(lines*(monitor.aspect() if pilot.full else 16/9.0)/2),lines)
  if lines<monitor.y if pilot.full else size.x<=room.x and lines<=room.y:list.append(size)
 if pilot.full:list.append(monitor)
 return list

# Fade to the music of the current screen, softer when a race is paused or over.
func mix(dt):
 if screen=="loading":return
 var racing=screen in ["driving","paused","end"] or (screen=="settings" and stage!=null)
 for key in songs:
  var song=songs[key]
  var goal=0.0
  if (key=="race")==racing:goal=0.4 if screen in ["paused","end"] else 1.0
  if goal>0 and not song.playing:song.play()
  song.volume_linear=move_toward(song.volume_linear,goal,dt)
  if song.volume_linear==0:song.stop()

func save():
 var cfg=pilot.configs[pilot.model]
 link.wear({"model":pilot.model,"paint":cfg.paint,"engine":cfg.engine})
 if testing:return
 var file=FileAccess.open(SAVE,FileAccess.WRITE)
 if file:file.store_var(pilot)

func clear(new_screen,keep_stage=false):
 # Ends typing: keeps the nick and closes the keyboard of the phone.
 get_viewport().gui_release_focus()
 screen=new_screen
 fingers.clear()
 engine.stop()
 fx.stop()
 hud.clear()
 page=ui
 side=Vector2(0.5,0.5)
 for c in ui.get_children():
  ui.remove_child(c)
  c.queue_free()
 if not keep_stage and is_instance_valid(stage):
  remove_child(stage)
  stage.queue_free()
  stage=null

# On a computer one unit is a pixel of a 1080p screen. In a small window it is at least 0.8 of a pixel, so that the text stays readable.
func fit():
 if not desk:return
 var window=get_window()
 var usual=clampf(0.8/minf(window.size.x/1280.0,window.size.y/720.0),2/3.0,1)
 window.content_scale_factor=minf(1,usual*[0.8,1.0,1.25][pilot.size])
 # In the garage and the shop the craft stands in the middle of the space beside the panel.
 if stage and stage.garage:stage.cam.h_offset=4.15*window.content_scale_factor

# Adds an element in its place on a screen of 1280x720. On any other screen it keeps the distance to the side it holds on to.
# A background (reach) that touches an edge goes on to the edge of the real screen.
func place(item,rect,reach=false):
 var free=page==ui or page==top
 # The left and right edges of a phone have rounded corners and the camera.
 var hold=Vector2(side.x if desk else 0.5,side.y) if free else Vector2.ZERO
 for i in 2:
  var full=[1280.0,720.0][i]
  var near=free and reach and rect.position[i]<=0
  var far=free and reach and rect.end[i]>=full
  item.set_anchor_and_offset(i+2,1.0 if far else hold[i],0.0 if far else rect.end[i]-hold[i]*full)
  item.set_anchor_and_offset(i,0.0 if near else hold[i],0.0 if near else rect.position[i]-hold[i]*full)
 page.add_child(item)

func box(rect,color):
 var bg=ColorRect.new()
 bg.color=color
 bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
 place(bg,rect,true)
 return bg

func art(name,rect=Rect2(0,0,1280,720)):
 var image=TextureRect.new()
 image.texture=load("res://art/"+name+".png")
 image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 image.mouse_filter=Control.MOUSE_FILTER_IGNORE
 place(image,rect,true)
 return image

func label(text,x,y,w,size=22,color=Color.WHITE,align=0,bold=false):
 var l=Label.new()
 l.text=str(text)
 l.horizontal_alignment=align
 l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 l.add_theme_font_override("font",heavy if bold else font)
 l.add_theme_font_size_override("font_size",size)
 l.add_theme_color_override("font_color",color)
 l.add_theme_color_override("font_shadow_color",Color("000814a0"))
 l.add_theme_constant_override("shadow_offset_y",2)
 l.mouse_filter=Control.MOUSE_FILTER_IGNORE
 place(l,Rect2(x,y,w,size*1.35))
 return l

func button(title,x,y,w,h,action,color=DARK,size=19):
 var b=Button.new()
 b.text=title
 b.focus_mode=Control.FOCUS_NONE
 b.add_theme_font_override("font",font)
 b.add_theme_font_size_override("font_size",size)
 b.add_theme_color_override("font_color",Color.WHITE)
 for state in ["normal","hover","pressed","disabled"]:
  var style=StyleBoxFlat.new()
  style.bg_color=color if state=="normal" else (Color("101c2db0") if state=="disabled" else color.lightened(0.18))
  style.set_corner_radius_all(7)
  style.set_border_width_all(1)
  style.border_color=Color("ffffff42")
  b.add_theme_stylebox_override(state,style)
 b.pressed.connect(action)
 place(b,Rect2(x,y,w,h))
 return b

func clock(t):
 if t==null:return "––:––.–––"
 var ms=roundi(t*1000)
 return "%02d:%02d.%03d"%[int(ms/60000.0),int(ms/1000.0)%60,ms%1000]

func medals(n):
 return "★".repeat(n)+"☆".repeat(3-n)

func money(n):
 var s=str(n)
 for i in range(s.length()-3,0,-3):s=s.insert(i," ")
 return s+" "+tr("KR")

func points():
 var n=0
 for a in pilot.awards.values():n+=a
 return n

func career_stars():
 var n=0
 for count in pilot.stars:n+=count
 return n

func home():
 clear("home")
 save()
 art("title")
 box(Rect2(0,0,1280,720),Color("00122528"))
 side.x=0
 box(Rect2(0,0,484,720),Color("0209198d"))
 box(Rect2(74,54,9,20),BLUE)
 label("SLASH3RSS    /    2027",96,51,360,18,Color.WHITE,0,true)
 var name=Loader.logo(heavy,84,390)
 for i in name.lines.size():label(name.lines[i],67,165+name.px*(i-1),390,name.px,BLUE if i else Color.WHITE,0,true)
 button("»    START WYŚCIGU",74,302,345,59,begin.bind("race"),DEEP,23)
 button(tr("POKÓJ")+"  "+link.room.code if link.room else "GRA ONLINE",74,370,345,52,online,DEEP if link.room else DARK)
 button("PRÓBA CZASOWA",74,431,168,52,begin.bind("solo"),DARK,17)
 button("WYZWANIA",251,431,168,52,events,DARK,17)
 button(tr("MAPA KARIERY")+"    •    %d / 27"%career_stars(),74,492,345,52,career)
 button("GARAŻ",74,553,168,52,garage)
 button("SKLEP",251,553,168,52,shop)
 side=Vector2(1,0)
 box(Rect2(868,38,160,49),DARK)
 label(money(pilot.credits),868,49,160,20,GOLD,1)
 button("USTAWIENIA",1038,38,185,49,settings)
 side=Vector2(0,1)
 box(Rect2(0,634,1280,86),Color("04101ce0"))
 label(tr(catalog.tracks[pilot.track].name).to_upper()+"    /    "+catalog.fleet[pilot.model].name.to_upper(),74,658,640,21,Color.WHITE,0,true)
 side.x=1
 label(tr("NAJLEPSZE OKRĄŻENIE")+"     "+clock(pilot.best.get(pilot.track)),730,662,477,18,ICE,2)

# What a screen adds next stands at the right end of the heading.
func heading(name):
 side=Vector2.ZERO
 box(Rect2(0,0,1280,90),Color("041220ef"))
 button("‹    MENU",56,19,152,52,home)
 label(name,239,24,750,31,Color.WHITE,0,true)
 side.x=1

func career():
 clear("career")
 art("map")
 box(Rect2(0,0,1280,720),Color("08162e61"))
 heading("MAPA KARIERY")
 label("%d / 27   ★"%career_stars(),925,24,283,28,GOLD,2)
 var coords=[[10,70],[16,34],[28,50],[40,28],[48,64],[59,43],[70,72],[78,42],[89,23]]
 var path=Control.new()
 path.mouse_filter=Control.MOUSE_FILTER_IGNORE
 place(path,Rect2(0,0,1280,720),true)
 var stops=[]
 path.draw.connect(func():path.draw_polyline(PackedVector2Array(stops.map(func(b):return b.get_rect().get_center())),Color("affaffbb"),4,true))
 for i in 9:
  # Spread over the whole map.
  side=Vector2(coords[i][0],coords[i][1])/100
  var p=Vector2(12.8*coords[i][0],84+coords[i][1]*5.85)
  var locked=i>0 and pilot.stars[i-1]==0
  var b=button("0%d"%(i+1),p.x-36,p.y-31,72,62,choose.bind(i),DEEP if i==pilot.track else DARK,23)
  b.disabled=locked
  stops.append(b)
  if not locked:label(medals(pilot.stars[i]),p.x-70,p.y+31,140,21,GOLD,1)
 var route=catalog.tracks[pilot.track]
 side=Vector2(0,1)
 box(Rect2(0,590,1280,130),Color("04101cf5"))
 label(tr(route.name).to_upper(),66,610,720,30,Color.WHITE,0,true)
 label(tr(route.tag)+"    /    "+tr("%.2f km    /    %d pól")%[route.length/1000,route.pads.size()],66,660,690,19,ICE)
 side.x=1
 button("START WYŚCIGU   »",875,622,324,64,begin.bind("race"),DEEP,22)

func choose(i):
 pilot.track=i
 save()
 career()

func events():
 clear("events")
 side.y=0
 # The picture grows with the space between the heading and the lower part.
 art("events",Rect2(0,90,1280,503)).set_anchor_and_offset(SIDE_BOTTOM,1,-127)
 heading(tr("WYZWANIA")+"    •    %d / 54"%points())
 label(catalog.tracks[pilot.track].name,770,27,415,23,ICE,2)
 side=Vector2(0.5,1)
 box(Rect2(0,421,1280,299),Color("061422ee"))
 for i in 2:
  side.x=0.25+0.5*i
  var x=65+635*i
  var mode=["knockout","rush"][i]
  label(tr(MODES[mode]).to_upper(),x,451,550,31,Color.WHITE,0,true)
  label(["Co 15 sekund odpada ostatni pilot.","Złote bramki wydłużają czas jazdy."][i],x,510,550,22)
  label(["PODIUM    /    2. MIEJSCE    /    1. MIEJSCE","4 BRAMKI    /    10 BRAMEK    /    20 BRAMEK"][i],x,552,560,16,ICE)
  button("START    »     "+medals(pilot.awards.get(mode+str(pilot.track),0)),x,603,496,66,begin.bind(mode),DEEP,24)

func showcase(i):
 var cfg=pilot.configs[i]
 stage=Stage.new()
 stage.fleet=catalog.fleet
 add_child(stage)
 stage.showcase(i,Color(catalog.paints[cfg.paint]),Color(catalog.engines[cfg.engine].color))
 stage.adapt(pilot)
 fit()
 side.y=1
 label("PRZECIĄGNIJ, ABY OBRÓCIĆ",72,631,634,17,ICE,1)

func shop():
 clear("shop")
 var craft=catalog.fleet[shelf]
 var short=int(craft.get("cost",0))-pilot.credits
 showcase(shelf)
 heading("SKLEP")
 label(money(pilot.credits),925,24,283,28,GOLD,2)
 side.y=0.5
 hud.panel=box(Rect2(770,114,464,558),DARK)
 button("‹",792,139,56,50,browse.bind(-1))
 button("›",1159,139,56,50,browse.bind(1))
 label(craft.name.to_upper(),841,135,322,26,Color.WHITE,1,true)
 label("%s     %d / %d"%[tr(craft.type).to_upper(),shelf+1,catalog.fleet.size()],841,172,322,15,ICE,1)
 for i in SPECS.size():
  var spec=SPECS[i]
  var y=222+i*53
  label(spec[0],800,y,391,16)
  box(Rect2(800,y+29,391,9),Color("435a71"))
  box(Rect2(800,y+29,391*inverse_lerp(spec[2],spec[3],craft[spec[1]]),9),BLUE)
  box(Rect2(798+391*inverse_lerp(spec[2],spec[3],catalog.fleet[pilot.model][spec[1]]),y+25,4,17),Color.WHITE)
 box(Rect2(800,500,4,17),Color.WHITE)
 label(tr("TWÓJ")+" "+catalog.fleet[pilot.model].name.to_upper(),814,497,377,15)
 if shelf in pilot.owned:
  label("MASZ GO W GARAŻU",800,546,391,18,GOLD,1)
  button("DO GARAŻU    »",800,591,391,56,pick,DARK,22)
 else:
  label("Kredyty zdobywasz w wyścigach i wyzwaniach.",790,548,411,16,ICE,1)
  button(tr("KUP")+"    /    "+money(int(craft.cost)) if short<=0 else tr("BRAKUJE")+"    "+money(short),800,591,391,56,buy,DEEP,22).disabled=short>0

func browse(d):
 shelf=posmod(shelf+d,catalog.fleet.size())
 shop()

func pick():
 pilot.model=shelf
 save()
 garage()

func buy():
 var cost=int(catalog.fleet[shelf].get("cost",0))
 if shelf in pilot.owned or pilot.credits<cost:return
 pilot.credits-=cost
 pilot.owned.append(shelf)
 pilot.model=shelf
 save()
 shop()
 fx.play()

func garage():
 clear("garage")
 var cfg=pilot.configs[pilot.model]
 showcase(pilot.model)
 heading("GARAŻ")
 button(tr("SKLEP")+"    /    "+money(pilot.credits),925,19,299,52,shop)
 side.y=0.5
 hud.panel=box(Rect2(770,114,464,558),DARK)
 button("‹",792,139,56,50,cycle.bind(-1))
 button("›",1159,139,56,50,cycle.bind(1))
 label(catalog.fleet[pilot.model].name.to_upper(),841,142,322,26,Color.WHITE,1,true)
 label("LAKIER",800,209,395,16,ICE)
 for i in 6:
  button("✓" if cfg.paint==i else "",800+69*i,241,56,44,paint.bind(i),Color(catalog.paints[i]),22)
 var left=6-cfg.levels.reduce(func(a,b):return a+b,0)
 label(tr("TUNING    /    WOLNE PUNKTY   %d")%left,800,308,397,16,ICE)
 for i in 3:
  var y=348+i*58
  label(["Silnik","Przyczepność","Kondensator"][i],800,y+6,203,19)
  button("−",1020,y,52,44,tune.bind(i,-1)).disabled=cfg.levels[i]<=0
  label(str(cfg.levels[i]),1072,y+5,65,21,GOLD,1)
  button("+",1138,y,52,44,tune.bind(i,1)).disabled=left==0 or cfg.levels[i]>=4
 button(tr("NAPĘD")+"    /    "+tr(catalog.engines[cfg.engine].name).to_upper()+"    ›",800,527,391,45,change_engine)
 button("ZAPISZ I WRÓĆ",800,591,391,53,home,DEEP)

func cycle(d):
 pilot.owned.sort()
 pilot.model=pilot.owned[posmod(pilot.owned.find(pilot.model)+d,pilot.owned.size())]
 garage()
func tune(i,d):
 pilot.configs[pilot.model].levels[i]+=d
 garage()
func paint(i):
 pilot.configs[pilot.model].paint=i
 garage()
func change_engine():
 var cfg=pilot.configs[pilot.model]
 var n=(cfg.engine+1)%catalog.engines.size()
 if catalog.engines[n].cost>points():
  if cfg.engine==0:
   side=Vector2(0.5,1)
   label("Zdobądź medal w wyzwaniach",68,565,634,22,GOLD,1)
   return
  n=0
 cfg.engine=n
 garage()

func sensor():
 var g=Input.get_gravity()
 return g if g.length()>0.45 else Input.get_accelerometer()

# Godot 4.8 on iOS reports portrait axes in landscape (godotengine/godot#126715), so turn them to the screen.
func gravity():
 var g=sensor()
 if not pilot.portrait:return g
 if abs(g.x)>3:facing=sign(g.x)
 return Vector3(g.y*facing,-g.x*facing,g.z)

func steering(g):
 var d=(g.normalized().x-pilot.neutral)*(-1 if pilot.reverse else 1)
 return sign(d)*clamp((abs(d)-0.025)/[0.41,0.28,0.16][pilot.level],0,1)

func show_motion():
 var g=gravity()
 var live=pilot.motion and g.length()>0.45
 var axis=steering(g) if live else 0
 hud.steer.position.x=242+axis*235
 hud.steer.color=ICE if live else Color("678498")
 hud.readout.text="PROSTO" if abs(axis)<0.02 else (tr("LEWO" if axis<0 else "PRAWO")+"   %d%%"%roundi(abs(axis)*100))
 if not live:hud.readout.text="BRAK SYGNAŁU" if pilot.motion else "STRZAŁKI"

func settings():
 var paused=screen=="paused" or (screen=="settings" and stage!=null)
 clear("settings",paused)
 if not paused:art("title")
 box(Rect2(0,0,1280,720),Color("030b17da"))
 box(Rect2(196,25,888,670),DARK)
 label("USTAWIENIA",260,43,500,34,Color.WHITE,0,true)
 for i in 2:button(["POLSKI","ENGLISH"][i],774+i*125,40,120,48,choose_language.bind(["pl","en"][i]),DEEP if pilot.language==["pl","en"][i] else DARK,17)
 var tabs=["STEROWANIE","DŹWIĘK","GRAFIKA"]
 if desk:tabs.append("EKRAN")
 var w=771.0/tabs.size()
 for i in tabs.size():button(tabs[i],260+i*w,102,w-12,54,open_tab.bind(i),DEEP if tab==i else DARK)
 [controls,volumes,graphics,display][tab].call()
 button("WRÓĆ",260,612,759,62,back,DEEP)

func choose_language(language):
 speak(language)
 settings()

func open_tab(i):
 tab=i
 settings()

func controls():
 if touch:
  label("Opuść krawędź telefonu po stronie, w którą chcesz skręcić.",260,175,770,21)
  label("Gaz automatyczny    •    Hamuj   /   »  Dopalacz   /   CAM  Kamera   /   II  Pauza",260,209,780,18,ICE)
 else:
  label("A / D   Skręt     •     S   Hamulec     •     Spacja   Dopalacz     •     C   Kamera",260,176,770,20,ICE)
  label("Enter   Start     •     Esc   Pauza lub powrót",260,209,780,18)
 button(tr("PRZECHYŁ")+"     "+tr("WŁ." if pilot.motion else "WYŁ."),260,252,356,54,toggle_tilt,DEEP if pilot.motion else DARK)
 button("ODWRÓĆ KIERUNEK",632,252,387,54,invert_tilt).disabled=not pilot.motion
 label("L",312,328,45,24,ICE,1)
 label("P",924,328,45,24,ICE,1)
 page=box(Rect2(388,341,504,6),Color("435a71"))
 box(Rect2(250,-10,4,26),Color.WHITE)
 hud.steer=box(Rect2(242,-7,20,20),ICE)
 page=ui
 hud.readout=label("",294,361,694,18,ICE,1)
 button("USTAW ŚRODEK",260,402,759,54,calibrate).disabled=not pilot.motion
 label("CZUŁOŚĆ",260,484,155,17,ICE)
 for i in 3:
  button(["NISKA","ŚREDNIA","WYSOKA"][i],423+i*201,472,195,52,sensitivity.bind(i),DEEP if pilot.level==i else DARK)
 label(notice,211,552,858,19,GOLD,1)
 show_motion()

func volumes():
 slider("MUZYKA","music",230)
 slider("SILNIK I EFEKTY","effects",390).drag_ended.connect(func(_changed):fx.play())

func slider(title,key,y):
 label(title,260,y,500,22,ICE)
 var value=label("%d%%"%pilot[key],819,y,200,22,Color.WHITE,2)
 var bar=HSlider.new()
 bar.step=5
 bar.value=pilot[key]
 bar.focus_mode=Control.FOCUS_NONE
 for part in [["slider",Color("435a71")],["grabber_area",BLUE],["grabber_area_highlight",BLUE]]:
  var style=StyleBoxFlat.new()
  style.bg_color=part[1]
  style.set_corner_radius_all(6)
  style.set_content_margin_all(6)
  bar.add_theme_stylebox_override(part[0],style)
 var knob=GradientTexture2D.new()
 knob.width=48
 knob.height=48
 knob.fill=GradientTexture2D.FILL_RADIAL
 knob.fill_from=Vector2(0.5,0.5)
 knob.fill_to=Vector2(1,0.5)
 knob.gradient=Gradient.new()
 knob.gradient.offsets=PackedFloat32Array([0.92,1])
 knob.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
 for part in ["grabber","grabber_highlight"]:bar.add_theme_icon_override(part,knob)
 bar.value_changed.connect(func(level):
  volume(level,key)
  value.text="%d%%"%level)
 place(bar,Rect2(260,y+42,759,60))
 return bar

func graphics():
 for i in GRAPHICS.size():
  var row=GRAPHICS[i]
  var y=180+i*70
  var w=437.0/row[2].size()
  label(row[0],260,y+13,320,18)
  for n in row[2].size():button(row[2][n],590+n*w,y,w-8,52,quality.bind(row[1],n),DEEP if pilot[row[1]]==n else DARK)

func display():
 var list=resolutions()
 var now=list.find_custom(func(size):return size.y==pilot.frame[1]) if pilot.full else list.find(get_window().size)
 if now<0 and pilot.full:now=list.size()-1
 choice("TRYB WYŚWIETLANIA",184,["OKNO","PEŁNY EKRAN"],pilot.full,func(i):
  pilot.full=i
  arrange())
 choice("ROZDZIELCZOŚĆ",324,list.map(func(size):return "%d × %d"%[size.x,size.y]),now,func(i):
  pilot.frame[pilot.full]=list[i].y
  arrange())
 choice("ROZMIAR INTERFEJSU",464,["MAŁY","ŚREDNI","DUŻY"],pilot.size,func(i):
  pilot.size=i
  adapt())

func choice(title,y,names,now,pick):
 label(title,260,y,500,18,ICE)
 var w=767.0/maxi(1,names.size())
 for i in names.size():
  button(names[i],260+i*w,y+34,w-8,54,func():
   pick.call(i)
   settings(),DEEP if i==now else DARK)

func quality(key,value):
 pilot[key]=value
 if key in ["sharp","shadows"]:pilot.auto=false
 adapt()
 settings()

func invert_tilt():
 pilot.reverse=not pilot.reverse
 notice="Kierunek odwrócony. Sprawdź ruch punktu na pasku."
 settings()

func calibrate():
 var g=sensor()
 if g.length()<0.45:notice="Brak sygnału czujnika. Strzałki pozostają dostępne."
 elif Vector2(g.x,g.y).length()<3:notice="Unieś telefon jak podczas jazdy i spróbuj ponownie."
 else:
  pilot.portrait=abs(g.x)>abs(g.y)
  pilot.neutral=gravity().normalized().x
  notice="Środek ustawiony. Sprawdź ruch punktu na pasku."
 settings()

func toggle_tilt():
 pilot.motion=not pilot.motion
 notice=""
 settings()

func sensitivity(i):
 pilot.level=i
 settings()

func back():
 save()
 if screen=="driving":pause()
 elif screen=="paused":resume()
 elif screen=="settings" and stage!=null:pause()
 elif screen!="home":home()

func begin(mode):
 if loading:return
 loading=true
 var index=pilot.track
 var crew=[]
 var own
 if mode=="online":
  raced=link.race()
  own=link.me.id
  index=int(link.room.track)
  for id in link.room.grid:
   var p=link.player(id)
   if p:crew.append({"id":id,"look":[int(p.model),Color(catalog.paints[int(p.paint)]),Color(catalog.engines[int(p.engine)].color),p.name]})
 clear("loading")
 var track=catalog.tracks[index]
 var splash=Loader.new(font,heavy,track,MODES[mode])
 splash.wide=desk
 cover.add_child(splash)
 await get_tree().process_frame
 var paths=["res://art/track%d.glb"%index,"res://art/%s.png"%["alps","canyon","city"][int(track.zone)]]
 for i in 6 if mode in ["race","knockout"] else 1:paths.append("res://art/ship%d.glb"%((pilot.model+i)%catalog.fleet.size()))
 if mode=="rush":paths.append("res://art/gate0.glb")
 for p in crew:
  var ship="res://art/ship%d.glb"%p.look[0]
  if ship not in paths:paths.append(ship)
 if not await splash.fetch(paths):
  if mode=="online":link.say("leave")
  return loading_error(splash)
 var cfg=pilot.configs[pilot.model]
 game=Race.new(catalog,index,mode,pilot.model,cfg.levels)
 if mode=="online":game.line_up(crew,own)
 splash.progress=0.87
 splash.caption="USTAWIANIE ŚCIGACZY"
 await get_tree().process_frame
 stage=Stage.new()
 stage.fleet=catalog.fleet
 stage.face=heavy
 add_child(stage)
 stage.play(game,index,pilot.model,Color(catalog.paints[cfg.paint]),Color(catalog.engines[cfg.engine].color),pilot.ghosts.get(index,[]))
 stage.adapt(pilot)
 countdown=3.0
 armed=false
 build_hud()
 await reveal(splash)
 screen="driving"
 engine.play()
 if mode=="online":link.say("ready")

func build_hud():
 if not loading:engine.play()
 side=Vector2.ZERO
 box(Rect2(52,30,270,87),Color("031023cf"))
 hud.place=label("",71,43,235,20,ICE)
 hud.lap=label("",71,76,237,19)
 side.x=1
 button("CAM",1011,38,93,61,camera)
 button("II",1117,38,84,61,pause)
 side.x=0.5
 hud.time=label("",425,38,430,33,Color.WHITE,1,true)
 side.y=0.5
 hud.msg=label("",240,206,800,39,Color.WHITE,1,true)
 side.y=1
 hud.info=label("",317,513,646,21,ICE,1)
 side.x=1
 # Without buttons for the thumbs there is room in the corner.
 var low=0 if touch else 120
 hud.speed=label("",917,464+low,286,42,Color.WHITE,2,true)
 box(Rect2(968,537+low,235,11),Color("051120c8"))
 hud.energy=box(Rect2(968,537+low,235,11),ICE)
 if touch:
  for i in 4:
   side.x=int(i>1)
   var key=["left","right","brake","turbo"][i]
   var b=button(["‹","›","HAMUJ","»"][i],[65,220,912,1067][i],578,142,102,func():pass,Color(DEEP,0.92) if i==3 else Color("061225c9"),22 if i==2 else 44)
   b.mouse_filter=Control.MOUSE_FILTER_IGNORE
   hud[key]=b
 var map=Line2D.new()
 var pts=PackedVector2Array()
 var bounds=Rect2(Vector2(game.path[0].origin.x,game.path[0].origin.z),Vector2.ZERO)
 for i in range(0,1024,8):
  var p=game.path[i].origin
  pts.append(Vector2(p.x,p.z))
  bounds=bounds.expand(pts[-1])
 hud.map_scale=165/max(bounds.size.x,bounds.size.y)
 hud.center=bounds.get_center()
 map.width=4
 map.default_color=Color("dfedffcf")
 for pt in pts:map.add_point((pt-hud.center)*hud.map_scale)
 map.add_point(map.points[0])
 side.x=0
 hud.map=Control.new()
 place(hud.map,Rect2(185,454 if touch else 565,0,0))
 hud.map.add_child(map)
 hud.pins=Node2D.new()
 hud.map.add_child(hud.pins)
 hud.pins.draw.connect(draw_pins)
 update_hud(pilot.motion and gravity().length()>0.45)

func map_point(distance):
 var pos=game.frame(distance).origin
 return (Vector2(pos.x,pos.z)-hud.center)*hud.map_scale

func draw_pins():
 var layer=hud.pins
 var player=map_point(game.s)
 var occupied=[player]
 for rival in game.rivals:
  if rival.out:continue
  var p=map_point(rival.s)
  var lead=(map_point(rival.s+8)-map_point(rival.s-8)).normalized()
  var side=lead.orthogonal()*sign(rival.x)
  var j=0
  while j<12 and occupied.any(func(pt):return pt.distance_to(p)<11):
   j+=1
   p=map_point(rival.s)+side*(10 if j%2 else 0)+lead*floor(j/2.0)*11
  occupied.append(p)
  layer.draw_circle(p,6.6,Color("031425"),true,-1,true)
  layer.draw_circle(p,4.7,GOLD,true,-1,true)
 layer.draw_circle(player,9,Color("061221"),true,-1,true)
 layer.draw_circle(player,7.2,Color.WHITE,true,-1,true)
 layer.draw_circle(player,5.6,BLUE,true,-1,true)

func update_hud(using_motion):
 var r=game
 hud.place.text=tr("POZYCJA   %d / %d")%[r.rank,r.active]
 hud.lap.text=tr("OKRĄŻENIE   %d / %d")%[r.laps.size()+1,1 if r.mode=="solo" else 3]
 if r.mode=="rush":
  hud.place.text=tr("BRAMKI   %d")%r.gates
  hud.lap.text=tr("SERIA   %d")%r.streak
 elif r.mode=="knockout":hud.lap.text=tr("RUNDA   %d / 5")%(7-r.active)
 elif r.mode=="solo":hud.place.text="PRÓBA CZASOWA"
 hud.time.text="%.1f s"%(r.deadline-r.time) if r.mode in ["rush","knockout"] else clock(r.time)
 hud.speed.text="%d KM/H"%roundi(r.v*3.6)
 hud.energy.size.x=r.energy*2.35
 hud.msg.text=str(ceili(countdown)) if countdown>0 else ("START" if r.time<0.7 else "")
 hud.info.text=r.message if r.time<r.until else ("TUNEL   •   ŁADOWANIE" if r.drafting else "")
 if r.mode=="rush" and hud.info.text.is_empty():hud.info.text=tr("BRAMKA    %d m")%ceil(r.gate_s()-r.s)
 if r.mode=="online":
  if link.status!="on":hud.info.text="BRAK POŁĄCZENIA"
  if link.went==null:hud.msg.text="CZEKAMY NA POZOSTAŁYCH"
 if countdown>0:
  hud.info.text=("IDEALNIE" if countdown<=0.45 else "ZA WCZEŚNIE") if armed else "DOPALACZ   •   START"
  hud.info.modulate=Color.GREEN_YELLOW if countdown<=0.45 else Color.WHITE
 else:hud.info.modulate=Color.WHITE
 hud.pins.queue_redraw()
 if touch:
  hud.left.visible=not using_motion
  hud.right.visible=not using_motion
  for k in ["left","right","brake","turbo"]:hud[k].modulate=ICE if k in fingers.values() else Color.WHITE

func camera():
 stage.close=not stage.close

func pause():
 clear("paused",true)
 box(Rect2(0,0,1280,720),Color("061221c9"))
 label("PAUZA",300,86,680,52,Color.WHITE,1,true)
 label(tr(game.track.name)+"     •     "+clock(game.time),305,177,670,24,ICE,1)
 button("WZNÓW",423,253,434,68,resume,DEEP,23)
 button("USTAWIENIA",423,339,434,62,settings)
 if game.mode=="online":
  button("WYJDŹ Z WYŚCIGU",423,418,434,62,quit)
  label("Wyścig trwa dalej.",305,510,670,22,GOLD,1)
  return
 button("OD NOWA",423,418,434,62,begin.bind(game.mode))
 button("MENU GŁÓWNE",423,497,434,62,home)

func resume():
 clear("driving",true)
 build_hud()

func reward(r):
 var base={"race":1400-200*r.rank,"online":1400-200*(r.rank if r.done else 6),"knockout":50+180*(6-r.rank),"rush":100+50*r.gates,"solo":300}[r.mode]
 return roundi(base*(1+0.1*(r.track.number-1))/10)*10

func finish():
 clear("end",true)
 var r=game
 var i=int(r.track.number)-1
 var result=tr("%d. MIEJSCE"%r.rank)
 var sub=""
 if r.mode=="race":
  var n=3 if r.rank==1 else (2 if r.rank<4 else 1)
  if pilot.stars[i]==0 and i<8:sub=tr("NOWY TOR")+"    /    "+tr(catalog.tracks[i+1].name).to_upper()
  pilot.stars[i]=max(pilot.stars[i],n)
  result+="     "+medals(n)
 elif r.mode=="solo":
  var record=pilot.ghosts.get(i,[])
  result="NA MECIE"
  if record.is_empty() or r.time<pilot.get("trial"+str(i),INF):
   pilot.ghosts[i]=r.trace
   pilot["trial"+str(i)]=r.time
   result="NOWY REKORD"
  sub=tr("REKORD")+"    "+clock(pilot["trial"+str(i)])
 elif r.mode!="online":
  var n=clamp(4-r.rank,0,3) if r.mode=="knockout" else int(r.gates>=4)+int(r.gates>=10)+int(r.gates>=20)
  var key=r.mode+str(i)
  pilot.awards[key]=max(n,pilot.awards.get(key,0))
  if r.mode=="rush":result=tr("BRAMKI   %d")%r.gates
  result+="     "+medals(n)
  sub=tr("WYZWANIA")+"    /    "+tr("%d PKT")%points()
 for lap in r.laps:pilot.best[i]=min(lap,pilot.best.get(i,INF))
 earned=reward(r)
 pilot.credits+=earned
 save()
 if r.mode=="online":
  if r.done:link.say("finish",{"time":r.time})
  return results()
 box(Rect2(0,0,1280,720),Color("020919dc"))
 label(tr(r.track.name).to_upper()+"    /    "+tr(MODES[r.mode]).to_upper(),140,92,1000,23,ICE,1)
 label(result,84,162,1112,57,Color.WHITE,1,true)
 label(sub,100,263,1080,26,GOLD,1)
 label(clock(r.time),186,336,908,43,Color.WHITE,1,true)
 label(tr("PRĘDKOŚĆ MAKS.   %d KM/H     /     KOLIZJE   %d")%[roundi(r.top*3.6),r.hits],134,412,1012,22,ICE,1)
 label(tr("+ %s     /     RAZEM   %s")%[money(earned),money(pilot.credits)],134,468,1012,24,GOLD,1)
 button("JESZCZE RAZ",145,540,313,72,begin.bind(r.mode),DEEP)
 button("MAPA KARIERY",482,540,313,72,career)
 button("MENU",819,540,313,72,home)

# --- Friends and races with them

func online():
 clear("online")
 save()
 art("title")
 box(Rect2(0,0,1280,720),Color("030b17c4"))
 heading("GRA ONLINE")
 hud.state=label("",690,28,534,18,GOLD,2)
 hud.view=[link.me!=null,link.room!=null]
 side=Vector2(0.5,0.5)
 if link.me:
  for x in [56,650]:box(Rect2(x,110,574,586),DARK)
  # The keyboard of a phone hides the lower half, so everything to type is at the top.
  label("TWÓJ NICK",674,122,250,15,ICE)
  label("TWÓJ KOD",936,122,264,15,ICE)
  hud.nick=field(link.me.name,"",674,146,250,18,rename)
  hud.nick.focus_exited.connect(rename)
  hud.friend=field("","KOD ZNAJOMEGO",674,210,250,8,befriend)
  button("DODAJ ZNAJOMEGO",936,210,264,52,befriend)
  label("KOD POKOJU",80,122,250,15,ICE)
  if not link.room:
   hud.code=field("","NP. AB7K",80,146,250,8,enter)
   button("DOŁĄCZ",342,146,264,52,enter)
 # News from the server fill this part again. What is being typed stays.
 hud.live=Control.new()
 hud.live.mouse_filter=Control.MOUSE_FILTER_IGNORE
 place(hud.live,Rect2())
 if link.status=="off":link.open()
 fill()

func fill():
 var offset=hud.list.scroll_vertical if hud.has("list") else 0
 for c in hud.live.get_children():
  hud.live.remove_child(c)
  c.queue_free()
 hud.erase("list")
 page=hud.live
 var state=LINK["off" if link.status=="connecting" and link.delay>1 else link.status]
 hud.state.text=word if word else (state if link.me else "")
 if link.me:
  if not hud.nick.has_focus():hud.nick.text=link.me.name
  button(link.me.id+"    "+tr("KOPIUJ"),936,146,264,52,copy.bind(link.me.id),DARK,20)
  mates()
  hud.list.set_deferred("scroll_vertical",offset)
  if link.room:lounge()
  else:
   button("ZAŁÓŻ POKÓJ",80,232,526,64,link.say.bind("create",{"track":pilot.track}),DEEP,23)
   label("Od 2 do 6 pilotów. Każdy jedzie swoim ścigaczem.",80,320,526,18)
   label("Załóż pokój i zaproś znajomych z listy albo podaj im kod.",80,354,526,17,ICE)
 else:
  label(state,140,300,1000,26,Color.WHITE,1)
  if link.status in ["moved","full"]:button("POŁĄCZ TUTAJ",425,380,430,64,reconnect,DEEP,22)
 page=ui

# The room: its code, track and players.
func lounge():
 var r=link.room
 var open=r.state=="open"
 var host=r.players[0].id==link.me.id
 label(r.code,80,142,250,43,GOLD,0,true)
 button("KOPIUJ",342,146,264,52,copy.bind(r.code))
 if host and open:
  for d in [-1,1]:button("‹" if d<0 else "›",80 if d<0 else 554,214,52,50,link.say.bind("track",{"track":posmod(int(r.track)+d,catalog.tracks.size())}))
 label(tr(catalog.tracks[int(r.track)].name).to_upper(),140,220,406,24,Color.WHITE,1,true)
 for i in r.players.size():
  var p=r.players[i]
  var y=280+i*46
  box(Rect2(80,y+3,7,30),Color(catalog.paints[int(p.paint)]))
  nick(p.name,102,y+3,260,21)
  var info=catalog.fleet[int(p.model)].name.to_upper()
  if not p.here:info="BRAK POŁĄCZENIA"
  elif p.time!=null:info=clock(p.time)
  elif not open:info="NA TRASIE"
  elif i==0:info="GOSPODARZ"
  label(info,372,y+6,234,16,ICE,2)
 if not open:label("Wyścig trwa. Poczekaj na jego koniec.",80,574,526,19,GOLD,1)
 elif host:
  var ready=r.players.filter(func(p):return p.here).size()>1
  if not ready:label("Zaproś znajomego z listy albo podaj mu kod pokoju.",80,340,526,17,ICE)
  button("START WYŚCIGU",80,562,526,60,link.say.bind("start"),DEEP,23).disabled=not ready
 else:label(tr("%s wybiera trasę i rozpoczyna wyścig.")%r.players[0].name,80,574,526,17,GOLD,1)
 button("WYJDŹ Z POKOJU",80,632,526,48,link.say.bind("leave"))

func mates():
 label("ZNAJOMI",674,276,250,15,ICE)
 var list=ScrollContainer.new()
 list.position=Vector2(674,302)
 list.size=Vector2(526,290)
 list.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 hud.live.add_child(list)
 hud.list=list
 var sheet=Control.new()
 sheet.custom_minimum_size=Vector2(510,link.friends.size()*52)
 sheet.mouse_filter=Control.MOUSE_FILTER_PASS
 list.add_child(sheet)
 page=sheet
 for i in link.friends.size():
  var f=link.friends[i]
  var y=i*52
  var presence=PRESENCE[f.state]
  box(Rect2(0,y+9,7,30),presence[1])
  nick(f.name,20,y+10,190,19)
  label(presence[0],212,y+13,112,15,presence[1])
  if f.state=="asks":button("PRZYJMIJ",330,y+2,104,44,link.say.bind("accept",{"id":f.id}),DEEP,16)
  elif link.room and link.room.state=="open" and f.state in ["on","room"] and not link.player(f.id):button("ZAPROŚ",330,y+2,104,44,link.say.bind("invite",{"id":f.id}),DEEP,16)
  button("USUŃ?" if removing==f.id else "✕",440,y+2,70,44,part.bind(f.id),DARK,16)
 for b in sheet.get_children():
  # Dragging a finger over a button moves the list too.
  if b is Button:b.mouse_filter=Control.MOUSE_FILTER_PASS
 page=hud.live
 if link.friends.is_empty():label("Brak znajomych. Dodaj kogoś kodem pilota.",674,310,526,18)
 label("Discord zachowa konto po zmianie telefonu.",674,600,526,15,ICE,1)
 button("DISCORD POŁĄCZONY" if link.me.discord else "POŁĄCZ Z DISCORDEM",674,632,526,48,link.say.bind("discord",{"lang":pilot.language})).disabled=link.me.discord

func field(text,hint,x,y,w,limit,action):
 var f=LineEdit.new()
 f.text=text
 f.placeholder_text=hint
 f.max_length=limit
 f.select_all_on_focus=true
 f.add_theme_font_override("font",font)
 f.add_theme_font_size_override("font_size",20)
 for state in ["normal","focus"]:
  var style=StyleBoxFlat.new()
  style.bg_color=Color("020a18")
  style.draw_center=state=="normal"
  style.set_corner_radius_all(7)
  style.set_border_width_all(2)
  style.border_color=BLUE if state=="focus" else Color("ffffff42")
  style.content_margin_left=14
  f.add_theme_stylebox_override(state,style)
 f.text_submitted.connect(func(_text):action.call())
 place(f,Rect2(x,y,w,52))
 return f

# A name chosen by a player: cut when too long, never translated.
func nick(text,x,y,w,size):
 var l=label(text,x,y,w,size)
 l.auto_translate_mode=Node.AUTO_TRANSLATE_MODE_DISABLED
 l.clip_text=true
 l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS

func rename():
 if link.me and hud.nick.text!=link.me.name:link.say("name",{"name":hud.nick.text})

func befriend():
 link.say("add",{"id":hud.friend.text})

func enter():
 link.say("join",{"code":hud.code.text})

func part(id):
 if removing==id:link.say("remove",{"id":id})
 removing="" if removing==id else id
 fill()

func copy(text):
 DisplayServer.clipboard_set(text)
 tell("Skopiowano.")

func reconnect():
 link.open()
 fill()

func quit():
 link.say("leave")
 online()

# A short message at the top of the online screen.
func tell(text):
 word=text
 if screen=="online":fill()
 await get_tree().create_timer(4).timeout
 if word!=text:return
 word=""
 if screen=="online":fill()

func news():
 if link.key!=pilot.key:
  pilot.key=link.key
  save()
 if screen=="online":
  if hud.view==[link.me!=null,link.room!=null]:fill()
  else:online()
 elif screen=="end" and game.mode=="online":
  # The connection may have broken at the finish.
  if game.done and link.race()==raced:link.say("finish",{"time":game.time})
  results()

# An invitation shows over every screen, but not while driving.
func cards():
 var due=link.invite!=null and not loading and screen!="driving"
 if due==(card!=null):return
 if card:
  card.queue_free()
  card=null
  return
 card=Control.new()
 page=top
 side=Vector2(0.5,0)
 place(card,Rect2())
 page=card
 box(Rect2(330,96,620,164),Color("0b1c3af7")).mouse_filter=Control.MOUSE_FILTER_STOP
 label(tr("%s zaprasza do wyścigu")%link.invite.name,350,112,580,22,Color.WHITE,1)
 label(catalog.tracks[int(link.invite.track)].name,350,146,580,18,ICE,1)
 button("DOŁĄCZ",354,188,280,54,accept,DEEP)
 button("ODRZUĆ",646,188,280,54,func():link.invite=null)
 page=ui

func accept():
 link.say("join",{"code":link.invite.code})
 link.invite=null
 online()

# The table fills up while the others finish.
func results():
 clear("end",true)
 var r=game
 var list=link.room.players.duplicate() if link.room else []
 list.sort_custom(func(a,b):return (INF if a.time==null else a.time)<(INF if b.time==null else b.time))
 box(Rect2(0,0,1280,720),Color("020919dc"))
 label(tr(r.track.name).to_upper()+"    /    "+tr(MODES[r.mode]).to_upper(),140,52,1000,23,ICE,1)
 label("%d. MIEJSCE"%r.rank if r.done else "NIE UKOŃCZONO",84,88,1112,54,Color.WHITE,1,true)
 for i in list.size():
  var p=list[i]
  var y=182+i*54
  box(Rect2(310,y,660,48),Color(DEEP,0.55) if link.me and p.id==link.me.id else DARK)
  box(Rect2(310,y,7,48),Color(catalog.paints[int(p.paint)]))
  label(i+1 if p.time!=null else "–",332,y+8,50,23,GOLD,1,true)
  nick(p.name,400,y+9,330,22)
  label(clock(p.time) if p.time!=null else ("NA TRASIE" if link.room.state!="open" else "NIE UKOŃCZONO"),700,y+10,250,20,ICE,2)
 label(tr("+ %s     /     RAZEM   %s")%[money(earned),money(pilot.credits)],134,528,1012,24,GOLD,1)
 button("DO POKOJU    »",330,588,304,72,online,DEEP)
 button("MENU",646,588,304,72,home)

func _notification(what):
 if what==NOTIFICATION_APPLICATION_FOCUS_IN:link.wait=0.0
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT and screen=="driving" and not testing:pause()
 # The back gesture of Android: one screen back, and out of the game from the menu.
 if what==NOTIFICATION_WM_GO_BACK_REQUEST and not loading:
  if screen=="home":get_tree().quit()
  else:back()

func _input(e):
 if loading:return
 if e is InputEventMouseButton and e.pressed:
  var typing=get_viewport().gui_get_focus_owner()
  if typing and not typing.get_global_rect().has_point(e.position):typing.release_focus()
 if e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_ESCAPE or e.keycode==KEY_P:back()
  elif screen=="home" and e.keycode==KEY_ENTER:begin("race")
  elif screen=="driving" and e.keycode==KEY_C:camera()
 if screen in ["garage","shop"] and e is InputEventMouseMotion and e.button_mask and e.position.x<hud.panel.position.x-10:
  preview_angle+=e.relative.x*0.012
 if screen=="driving" and touch and e is InputEventScreenTouch:
  fingers.erase(e.index)
  if e.pressed:
   for k in ["left","right","brake","turbo"]:
    if hud[k].visible and hud[k].get_rect().has_point(e.position):fingers[e.index]=k

# A phone with less than 27 frames a second over 4 s of racing gets a lighter picture, step by step.
func watch(dt):
 if not pilot.auto:return
 pace+=Vector2(1,dt)
 if pace.y<4:return
 if pace.x/pace.y<27 and (pilot.sharp>0 or pilot.shadows>1):
  pilot.sharp=maxi(0,pilot.sharp-1)
  pilot.shadows=mini(1,pilot.shadows)
  adapt()
 pace=Vector2.ZERO

func _process(dt):
 if meter.visible:meter.text="%d FPS"%Engine.get_frames_per_second()
 mix(dt)
 cards()
 if loading:return
 phase+=dt
 if link.race() and link.race()!=raced:
  begin("online")
  return
 var together=stage!=null and game!=null and game.mode=="online" and screen in ["driving","paused","settings"]
 # The race ended without this pilot.
 if together and link.status=="on" and link.race()!=raced:return finish()
 # The recording holds the boost first and the crash after 2.8 s.
 if fx.playing and fx.get_playback_position()>1.8 and fx.get_playback_position()<2.8:fx.stop()
 if screen=="settings" and tab==0:show_motion()
 if screen in ["garage","shop"]:
  stage.pilot.rotation.y=preview_angle+phase*0.34
  return
 if screen!="driving":return
 if countdown<=0:watch(dt)
 dt=min(dt,0.12)
 var g=gravity() if pilot.motion else Vector3.ZERO
 var motion=g.length()>0.45
 var keys=fingers.values()
 var axis=Input.get_axis("ui_left","ui_right")+int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A))
 if motion:
  axis+=steering(g)
 else:axis+=int("right" in keys)-int("left" in keys)
 var brake="brake" in keys or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
 var boost="turbo" in keys or Input.is_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0,JOY_BUTTON_A)
 if together:
  game.hear(link)
  # The clock of the server rules: a phone that was late or paused joins in at the current time.
  if countdown>0:countdown=3-link.clock()+dt
  elif absf(link.clock()-3-game.time)>0.5:game.time=link.clock()-3
 if countdown>0:
  if boost and not armed:
   armed=true
   if countdown<=0.45:game.launch=1.6
  countdown-=dt
  if countdown<=0 and game.launch>0:game.v=31
 else:
  var turbo=game.turbo
  var hits=game.hits
  var steps=maxi(1,ceili(dt*120))
  for i in steps:game.step(dt/steps,clamp(axis,-1,1),brake,boost)
  if game.hits>hits:fx.play(2.85)
  elif game.turbo and not turbo:fx.play()
 sent+=dt
 if together and countdown<=0 and sent>=1/15.0:
  sent=0.0
  link.say("s",{"c":Time.get_ticks_msec(),"d":[snappedf(game.s,0.01),snappedf(game.x,0.01),snappedf(game.v,0.1),snappedf(game.turn,0.01),int(game.turbo)]})
 engine.pitch_scale=0.72+game.v*0.009
 stage.update_race(game,pilot.ghosts.get(pilot.track,[]))
 update_hud(motion)
 if game.done:finish()
