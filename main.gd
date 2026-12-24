extends Node3D
const Race=preload("res://race.gd")
const Stage=preload("res://stage.gd")
const ORANGE=Color("ff581c")
const ICE=Color("74f5ff")
const GOLD=Color("ffce59")
const DARK=Color("081426ef")
const MODES={"race":"Wyścig","solo":"Próba czasowa","rush":"Pogoń za czasem","knockout":"Eliminacja"}
const SAVE="user://pilot.bin"
var catalog
var pilot={"track":0,"model":0,"stars":[0,0,0,0,0,0,0,0,0],"best":{},"ghosts":{},"awards":{},"configs":[],"sound":true,"level":1,"motion":false}
var ui=CanvasLayer.new()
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
var touch=DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
var fingers={}
var motion_center=0.0
var phase=0.0
var notice=""
var preview_angle=0.0
var testing=false
var margin=Vector2.ZERO

func _ready():
 testing="--check-game" in OS.get_cmdline_user_args() or "--screens" in OS.get_cmdline_user_args()
 catalog=JSON.parse_string(FileAccess.get_file_as_string("res://art/catalog.json"))
 for i in 3:pilot.configs.append({"paint":i,"levels":[2,2,2],"engine":0})
 if not testing and FileAccess.file_exists(SAVE):
  var data=FileAccess.open(SAVE,FileAccess.READ).get_var()
  if data is Dictionary:pilot.merge(data,true)
 font.font_names=PackedStringArray(["Avenir Next","Segoe UI","Arial"])
 font.font_weight=700
 heavy.font_names=PackedStringArray(["Arial Black","Avenir Next","Arial"])
 heavy.font_weight=900
 heavy.font_italic=true
 add_child(ui)
 margin=(get_viewport().get_visible_rect().size-Vector2(1280,720))*0.5
 ui.offset=margin
 add_child(engine)
 add_child(fx)
 engine.stream=load("res://art/motor.wav")
 engine.volume_db=-17
 engine.finished.connect(func():
  if screen=="driving" and pilot.sound:engine.play())
 fx.stream=load("res://art/fx.wav")
 fx.volume_db=-10
 home()
 if testing:call_deferred("check_game")

func save():
 if testing:return
 var file=FileAccess.open(SAVE,FileAccess.WRITE)
 if file:file.store_var(pilot)

func clear(new_screen,keep_stage=false):
 screen=new_screen
 fingers.clear()
 engine.stop()
 fx.stop()
 hud.clear()
 for c in ui.get_children():
  ui.remove_child(c)
  c.queue_free()
 if not keep_stage and is_instance_valid(stage):
  remove_child(stage)
  stage.queue_free()
  stage=null

func box(rect,color):
 if rect.size.x==1280:
  rect.position.x-=margin.x
  rect.size.x+=margin.x*2
 if rect.size.y==720:
  rect.position.y-=margin.y
  rect.size.y+=margin.y*2
 var bg=ColorRect.new()
 bg.position=rect.position
 bg.size=rect.size
 bg.color=color
 bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ui.add_child(bg)
 return bg

func art(name,rect=Rect2(0,0,1280,720)):
 if rect.size==Vector2(1280,720):rect=Rect2(-margin,Vector2(1280,720)+margin*2)
 var image=TextureRect.new()
 image.texture=load("res://art/"+name+".png")
 image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 image.position=rect.position
 image.size=rect.size
 image.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ui.add_child(image)

func label(text,x,y,w,size=22,color=Color.WHITE,align=0,bold=false):
 var l=Label.new()
 l.text=str(text)
 l.position=Vector2(x,y)
 l.size=Vector2(w,size*1.35)
 l.horizontal_alignment=align
 l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 l.add_theme_font_override("font",heavy if bold else font)
 l.add_theme_font_size_override("font_size",size)
 l.add_theme_color_override("font_color",color)
 l.add_theme_color_override("font_shadow_color",Color("000814a0"))
 l.add_theme_constant_override("shadow_offset_y",2)
 l.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ui.add_child(l)
 return l

func button(title,x,y,w,h,action,color=DARK,size=19):
 var b=Button.new()
 b.text=title
 b.position=Vector2(x,y)
 b.size=Vector2(w,h)
 b.focus_mode=Control.FOCUS_NONE
 b.add_theme_font_override("font",font)
 b.add_theme_font_size_override("font_size",size)
 for state in ["normal","hover","pressed","disabled"]:
  var style=StyleBoxFlat.new()
  style.bg_color=color if state=="normal" else (Color("101c2db0") if state=="disabled" else color.lightened(0.18))
  style.set_corner_radius_all(7)
  style.set_border_width_all(1)
  style.border_color=Color("ffffff42")
  b.add_theme_stylebox_override(state,style)
 b.pressed.connect(action)
 ui.add_child(b)
 return b

func clock(t):
 if t==null:return "––:––.–––"
 var ms=roundi(t*1000)
 return "%02d:%02d.%03d"%[int(ms/60000.0),int(ms/1000.0)%60,ms%1000]

func medals(n):
 return "★".repeat(n)+"☆".repeat(3-n)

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
 box(Rect2(-margin.x,0,484+margin.x,720),Color("0209198d"))
 box(Rect2(74,54,9,20),ORANGE)
 label("AERO GP    /    2027",96,51,360,18,Color.WHITE,0,true)
 label("APEX",67,81,390,84,Color.WHITE,0,true)
 label("RUSH",67,163,390,84,ORANGE,0,true)
 button("»    START WYŚCIGU",74,302,345,59,begin.bind("race"),ORANGE,23)
 button("PRÓBA CZASOWA",74,370,345,52,begin.bind("solo"))
 button("WYZWANIA    •    %d / 54"%points(),74,431,345,52,events)
 button("MAPA KARIERY    •    %d / 27"%career_stars(),74,492,345,52,career)
 button("GARAŻ    /    "+catalog.fleet[pilot.model].name.to_upper(),74,553,345,52,garage)
 button("STEROWANIE",853,38,195,49,controls)
 button("DŹWIĘK   "+("ON" if pilot.sound else "OFF"),1058,38,165,49,sound_toggle)
 box(Rect2(0,634,1280,86),Color("04101ce0"))
 label(catalog.tracks[pilot.track].name.to_upper(),74,658,480,23,Color.WHITE,0,true)
 label("NAJLEPSZE OKRĄŻENIE     "+clock(pilot.best.get(pilot.track)),650,662,557,18,ICE,2)

func sound_toggle():
 pilot.sound=not pilot.sound
 home()

func heading(name):
 box(Rect2(0,0,1280,90),Color("041220ef"))
 button("‹    MENU",56,19,152,52,home)
 label(name,239,24,750,31,Color.WHITE,0,true)

func career():
 clear("career")
 art("map")
 box(Rect2(0,0,1280,720),Color("08162e61"))
 heading("MAPA KARIERY")
 label("%d / 27   ★"%career_stars(),925,24,283,28,GOLD,2)
 var coords=[[10,70],[16,34],[28,50],[40,28],[48,64],[59,43],[70,72],[78,42],[89,23]]
 var path=Line2D.new()
 path.width=4
 path.default_color=Color("affaffbb")
 ui.add_child(path)
 for i in 9:
  var p=Vector2(12.8*coords[i][0],84+coords[i][1]*5.85)
  path.add_point(p)
  var locked=i>0 and pilot.stars[i-1]==0
  var b=button("0%d"%(i+1),p.x-36,p.y-31,72,62,choose.bind(i),ORANGE if i==pilot.track else DARK,23)
  b.disabled=locked
  if not locked:label(medals(pilot.stars[i]),p.x-70,p.y+31,140,21,GOLD,1)
 var route=catalog.tracks[pilot.track]
 box(Rect2(0,590,1280,130),Color("04101cf5"))
 label(route.name.to_upper(),66,610,720,30,Color.WHITE,0,true)
 label(route.tag+"    /    %.2f km    /    %d pól"%[route.length/1000,route.pads.size()],66,660,690,19,ICE)
 button("START WYŚCIGU   »",875,622,324,64,begin.bind("race"),ORANGE,22)

func choose(i):
 pilot.track=i
 save()
 career()

func events():
 clear("events")
 art("events",Rect2(0,93,1280,500))
 heading("WYZWANIA")
 label(catalog.tracks[pilot.track].name,770,27,415,23,ICE,2)
 box(Rect2(0,421,1280,299),Color("061422ee"))
 for i in 2:
  var x=65+635*i
  var mode=["knockout","rush"][i]
  label(MODES[mode].to_upper(),x,451,550,31,Color.WHITE,0,true)
  label(["Co 15 sekund odpada ostatni pilot.","Złote bramki wydłużają czas jazdy."][i],x,510,550,22)
  label(["PODIUM    /    2. MIEJSCE    /    1. MIEJSCE","4 BRAMKI    /    10 BRAMEK    /    20 BRAMEK"][i],x,552,560,16,ICE)
  button("START    »     "+medals(pilot.awards.get(mode+str(pilot.track),0)),x,603,496,66,begin.bind(mode),ORANGE,24)

func garage():
 clear("garage")
 var cfg=pilot.configs[pilot.model]
 stage=Stage.new()
 add_child(stage)
 stage.showcase(pilot.model,Color(catalog.paints[cfg.paint]),Color(catalog.engines[cfg.engine].color))
 heading("GARAŻ")
 box(Rect2(770,114,464,558),DARK)
 button("‹",792,139,56,50,cycle.bind(-1))
 button("›",1159,139,56,50,cycle.bind(1))
 label(catalog.fleet[pilot.model].name.to_upper(),841,142,322,26,Color.WHITE,1,true)
 label("LAKIER",800,209,395,16,ICE)
 for i in 6:
  button("✓" if cfg.paint==i else "",800+69*i,241,56,44,paint.bind(i),Color(catalog.paints[i]),22)
 var left=6-cfg.levels.reduce(func(a,b):return a+b,0)
 label("TUNING    /    WOLNE PUNKTY   %d"%left,800,308,397,16,ICE)
 for i in 3:
  var y=348+i*58
  label(["Silnik","Przyczepność","Kondensator"][i],800,y+6,203,19)
  button("−",1020,y,52,44,tune.bind(i,-1)).disabled=cfg.levels[i]<=0
  label(str(cfg.levels[i]),1072,y+5,65,21,GOLD,1)
  button("+",1138,y,52,44,tune.bind(i,1)).disabled=left==0 or cfg.levels[i]>=4
 button("NAPĘD    /    "+catalog.engines[cfg.engine].name.to_upper()+"    ›",800,527,391,45,change_engine)
 button("ZAPISZ I WRÓĆ",800,591,391,53,home,ORANGE)
 label("PRZECIĄGNIJ, ABY OBRÓCIĆ",72,631,634,17,ICE,1)

func cycle(d):
 pilot.model=posmod(pilot.model+d,3)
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
   label("Zdobądź medal w wyzwaniach",68,565,634,22,GOLD,1)
   return
  n=0
 cfg.engine=n
 garage()

func gravity():
 var g=Input.get_gravity()
 if g.length()<1:g=Input.get_accelerometer()
 return g

func controls():
 var paused=screen=="paused" or (screen=="controls" and stage!=null)
 clear("controls",paused)
 if not paused:art("title")
 box(Rect2(0,0,1280,720),Color("030b17da"))
 box(Rect2(245,64,790,590),DARK)
 label("STEROWANIE",304,101,665,38,Color.WHITE,0,true)
 label("Na telefonie opuść lewą lub prawą krawędź, żeby skręcić.",304,177,684,20)
 label("A / D   skręt     •     S   hamulec     •     Spacja   dopalacz     •     C   kamera",304,218,685,18,ICE)
 button("PRZECHYŁ     "+("WŁ." if pilot.motion else "WYŁ."),304,282,312,62,toggle_tilt,ORANGE if pilot.motion else DARK)
 button("USTAW ŚRODEK",640,282,323,62,calibrate)
 for i in 3:
  button(["NISKA","ŚREDNIA","WYSOKA"][i],304+i*224,368,211,52,sensitivity.bind(i),ORANGE if pilot.level==i else DARK)
 label("CZUŁOŚĆ",306,433,668,15,ICE,1)
 label(notice,270,483,740,19,GOLD,1)
 button("WRÓĆ",304,545,659,60,back,ORANGE)

func calibrate():
 var g=gravity()
 if g.length()<1:
  notice="Brak sygnału czujnika. Strzałki pozostają dostępne."
 else:
  motion_center=g.normalized().x
  notice="Ustawiono środek"
 controls()

func toggle_tilt():
 pilot.motion=not pilot.motion
 notice=""
 if pilot.motion:calibrate()
 else:controls()

func sensitivity(i):
 pilot.level=i
 controls()

func back():
 save()
 if screen=="driving":pause()
 elif screen=="paused":resume()
 elif screen=="controls" and stage!=null:pause()
 elif screen!="home":home()

func begin(mode):
 clear("driving")
 var cfg=pilot.configs[pilot.model]
 game=Race.new(catalog,pilot.track,mode,pilot.model,cfg.levels)
 stage=Stage.new()
 add_child(stage)
 stage.play(game,pilot.track,pilot.model,Color(catalog.paints[cfg.paint]),Color(catalog.engines[cfg.engine].color),pilot.ghosts.get(pilot.track,[]))
 countdown=3.0
 armed=false
 build_hud()

func build_hud():
 if pilot.sound:engine.play()
 box(Rect2(52,30,270,87),Color("031023cf"))
 hud.place=label("",71,43,235,20,ICE)
 hud.lap=label("",71,76,237,19)
 hud.time=label("",425,38,430,33,Color.WHITE,1,true)
 hud.msg=label("",240,206,800,39,Color.WHITE,1,true)
 hud.info=label("",317,513,646,21,ICE,1)
 hud.speed=label("",917,464,286,42,Color.WHITE,2,true)
 box(Rect2(968,537,235,11),Color("051120c8"))
 hud.energy=box(Rect2(968,537,235,11),ICE)
 button("CAM",1011,38,93,61,camera)
 button("II",1117,38,84,61,pause)
 if touch:
  for i in 4:
   var key=["left","right","brake","turbo"][i]
   var b=button(["‹","›","HAMUJ","»"][i],[65,220,912,1067][i],578,142,102,func():pass,Color("f85114ea") if i==3 else Color("061225c9"),22 if i==2 else 44)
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
 map.position=Vector2(185,454 if touch else 565)
 map.width=4
 map.default_color=Color("dfedffcf")
 for pt in pts:map.add_point((pt-hud.center)*hud.map_scale)
 map.add_point(map.points[0])
 ui.add_child(map)
 hud.map=map
 hud.dot=box(Rect2(0,0,12,12),ORANGE)
 update_hud(pilot.motion and gravity().length()>1)

func update_hud(using_motion):
 var r=game
 hud.place.text="POZYCJA   %d / %d"%[r.rank,r.active]
 hud.lap.text="OKRĄŻENIE   %d / %d"%[r.laps.size()+1,1 if r.mode=="solo" else 3]
 if r.mode=="rush":
  hud.place.text="BRAMKI   %d"%r.gates
  hud.lap.text="SERIA   %d"%r.streak
 elif r.mode=="knockout":hud.lap.text="RUNDA   %d / 5"%(7-r.active)
 elif r.mode=="solo":hud.place.text="PRÓBA CZASOWA"
 hud.time.text="%.1f s"%(r.deadline-r.time) if r.mode in ["rush","knockout"] else clock(r.time)
 hud.speed.text="%d KM/H"%roundi(r.v*3.6)
 hud.energy.size.x=r.energy*2.35
 hud.msg.text=str(ceili(countdown)) if countdown>0 else ("START" if r.time<0.7 else "")
 hud.info.text=r.message if r.time<r.until else ("TUNEL   •   ŁADOWANIE" if r.drafting else "")
 if r.mode=="rush" and hud.info.text.is_empty():hud.info.text="BRAMKA    %d m"%ceil(r.gate_s()-r.s)
 if countdown>0:
  hud.info.text=("IDEALNIE" if countdown<=0.45 else "ZA WCZEŚNIE") if armed else "DOPALACZ   •   START"
  hud.info.modulate=Color.GREEN_YELLOW if countdown<=0.45 else Color.WHITE
 else:hud.info.modulate=Color.WHITE
 var pos=r.frame(r.s).origin
 hud.dot.position=hud.map.position+(Vector2(pos.x,pos.z)-hud.center)*hud.map_scale-Vector2(6,6)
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
 label(game.track.name+"     •     "+clock(game.time),305,177,670,24,ICE,1)
 button("WZNÓW",423,253,434,68,resume,ORANGE,23)
 button("STEROWANIE",423,339,434,62,controls)
 button("OD NOWA",423,418,434,62,begin.bind(game.mode))
 button("MENU GŁÓWNE",423,497,434,62,home)

func resume():
 clear("driving",true)
 build_hud()

func finish():
 clear("end",true)
 var r=game
 var i=pilot.track
 var result="%d. MIEJSCE"%r.rank
 var sub=""
 if r.mode=="race":
  var n=3 if r.rank==1 else (2 if r.rank<4 else 1)
  if pilot.stars[i]==0 and i<8:sub="NOWY TOR    /    "+catalog.tracks[i+1].name.to_upper()
  pilot.stars[i]=max(pilot.stars[i],n)
  result+="     "+medals(n)
 elif r.mode=="solo":
  var record=pilot.ghosts.get(i,[])
  result="NA MECIE"
  if record.is_empty() or r.time<pilot.get("trial"+str(i),INF):
   pilot.ghosts[i]=r.trace
   pilot["trial"+str(i)]=r.time
   result="NOWY REKORD"
  sub="REKORD    "+clock(pilot["trial"+str(i)])
 else:
  var n=clamp(4-r.rank,0,3) if r.mode=="knockout" else int(r.gates>=4)+int(r.gates>=10)+int(r.gates>=20)
  var key=r.mode+str(i)
  pilot.awards[key]=max(n,pilot.awards.get(key,0))
  if r.mode=="rush":result="%d BRAMEK"%r.gates
  result+="     "+medals(n)
  sub="WYZWANIA    /    %d PKT"%points()
 for lap in r.laps:pilot.best[i]=min(lap,pilot.best.get(i,INF))
 save()
 box(Rect2(0,0,1280,720),Color("020919dc"))
 label(r.track.name.to_upper()+"    /    "+MODES[r.mode].to_upper(),140,92,1000,23,ICE,1)
 label(result,84,162,1112,57,Color.WHITE,1,true)
 label(sub,100,263,1080,26,GOLD,1)
 label(clock(r.time),186,336,908,43,Color.WHITE,1,true)
 label("PRĘDKOŚĆ MAKS.   %d KM/H     /     KOLIZJE   %d"%[roundi(r.top*3.6),r.hits],134,424,1012,22,ICE,1)
 button("JESZCZE RAZ",145,540,313,72,begin.bind(r.mode),ORANGE)
 button("MAPA KARIERY",482,540,313,72,career)
 button("MENU",819,540,313,72,home)

func _notification(what):
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT and screen=="driving" and not testing:pause()

func _input(e):
 if e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_ESCAPE or e.keycode==KEY_P:back()
  elif screen=="home" and e.keycode==KEY_ENTER:begin("race")
  elif screen=="driving" and e.keycode==KEY_C:camera()
 if screen=="garage" and e is InputEventMouseMotion and e.button_mask and e.position.x<760:
  preview_angle+=e.relative.x*0.012
 if screen=="driving" and touch and e is InputEventScreenTouch:
  fingers.erase(e.index)
  if e.pressed:
   for k in ["left","right","brake","turbo"]:
    if hud[k].visible and hud[k].get_rect().has_point(e.position-margin):fingers[e.index]=k

func _process(dt):
 phase+=dt
 if screen=="garage":
  stage.pilot.rotation.y=preview_angle+phase*0.34
  return
 if screen!="driving":return
 dt=min(dt,0.12)
 var g=gravity() if pilot.motion else Vector3.ZERO
 var motion=g.length()>1
 var keys=fingers.values()
 var axis=Input.get_axis("ui_left","ui_right")+int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A))
 if motion:
  var d=g.normalized().x-motion_center
  axis+=sign(d)*clamp((abs(d)-0.043)/[0.46,0.31,0.2][pilot.level],0,1)
 else:axis+=int("right" in keys)-int("left" in keys)
 var brake="brake" in keys or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
 var boost="turbo" in keys or Input.is_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0,JOY_BUTTON_A)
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
  if pilot.sound:
   if game.hits>hits:fx.play(2.85)
   elif game.turbo and not turbo:fx.play()
   elif fx.playing and fx.get_playback_position()>1.8 and fx.get_playback_position()<2.8:fx.stop()
 engine.pitch_scale=0.72+game.v*0.009
 stage.update_race(game,pilot.ghosts.get(pilot.track,[]))
 update_hud(motion)
 if game.done:finish()

func capture(id):
 if "--screens" not in OS.get_cmdline_user_args():return
 await get_tree().process_frame
 await RenderingServer.frame_post_draw
 get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../preview/native-"+id+".png"))

func check_game():
 set_process(false)
 await capture("home")
 career()
 await capture("map")
 garage()
 await capture("garage")
 home()
 touch=true
 for i in 9:
  pilot.track=i
  begin("race")
  if not stage.pilot.find_child("Hull",true,false):push_error("Missing hull")
  if i%3==0:
   countdown=0
   _process(0.1)
   await capture("race"+str(i))
  pause()
  resume()
  while not game.done and game.time<500:game.step(1.0/60,0,false,true)
  if not game.done:push_error("Finish failed")
  finish()
  print("FINISH ",i," ",game.time," ",game.rank)
  home()
  await get_tree().process_frame
 for mode in ["rush","solo","knockout"]:
  begin(mode)
  while not game.done and game.time<500:game.step(1.0/60,0,false,false)
  finish()
  print("FINISH ",mode," ",game.time)
 clear("finished")
 game=null
 engine.stream=null
 fx.stream=null
 await get_tree().create_timer(0.35).timeout
 await get_tree().process_frame
 await get_tree().process_frame
 print("APEX CHECK OK")
 get_tree().quit()
