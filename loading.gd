extends Control

const BG=preload("res://art/launch.png")
const BLUE=Color("3b82f6")
const ICE=Color("74f5ff")
var track
var mode
var font
var title
var outline=PackedVector2Array()
var progress=0.0
var caption="URUCHAMIANIE"
var elapsed=0.0
var resources={}
var started=0
# A computer uses the whole width. A phone keeps clear of its corners.
var wide=false

func _init(face,display,route=null,kind=""):
 font=face
 title=display
 track=route
 mode=kind
 started=Time.get_ticks_msec()
 if track:
  caption="WCZYTYWANIE TRASY"
  var bounds=Rect2(Vector2(track.samples[0][0],track.samples[0][2]),Vector2.ZERO)
  for i in range(0,track.samples.size(),4):
   var p=Vector2(track.samples[i][0],track.samples[i][2])
   bounds=bounds.expand(p)
   outline.append(p)
  for i in outline.size():
   outline[i]=Vector2(183,448)+(outline[i]-bounds.get_center())*min(202/bounds.size.x,148/bounds.size.y)
  outline.append(outline[0])

func _ready():
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter=Control.MOUSE_FILTER_STOP

func _process(dt):
 elapsed+=dt
 queue_redraw()

func text_at(s,x,y,px,color=Color.WHITE,large=false):
 draw_string(title if large else font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

# The name of the game in two lines, in the largest size that fits the width.
static func logo(face,px,width):
 var lines=ProjectSettings.get_setting("application/config/name").split(" ",true,1)
 var widest=0.0
 for line in lines:widest=maxf(widest,face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
 return {"lines":lines,"px":int(minf(px,px*width/widest))}

func draw_logo(x,y,px,width):
 var name=logo(title,px,width)
 for i in name.lines.size():text_at(name.lines[i],x,y+i*name.px*0.94,name.px,BLUE if i else Color.WHITE,true)

func _draw():
 var scale_bg=max(size.x/BG.get_width(),size.y/BG.get_height())
 var extent=BG.get_size()*scale_bg
 draw_texture_rect(BG,Rect2((size-extent)*0.5,extent),false)
 var origin=(size-Vector2(1280,720))*0.5
 var shade=Color("020919")
 for i in 2:
  var from=Vector2.ZERO if i==0 else Vector2(0,size.y-212)
  var right=Vector2(size.x*0.56,0) if i==0 else Vector2(size.x,0)
  var down=Vector2(0,size.y) if i==0 else Vector2(0,212)
  var corners=PackedVector2Array([from,from+right,from+right+down,from+down])
  var a=Color(shade,0.88)
  var b=Color(shade,0.0)
  draw_polygon(corners,PackedColorArray([a,b,b,a] if i==0 else [b,b,a,a]))
 draw_set_transform(Vector2(0.0 if wide else origin.x*0.32,origin.y))
 for i in 3:
  var edge=Vector2(80+12*i,72)
  draw_line(edge,edge+Vector2(9,-20),BLUE,7,true)
 text_at("SLASH3RSS     /     2027",131,70,21)
 if track:
  draw_logo(74,158,45,330)
  text_at(tr("TOR  %02d    /    %s")%[track.number,tr(mode).to_upper()],79,267,20,ICE)
  var name=tr(track.name).to_upper()
  text_at(name,76,324,mini(41,int(510.0/title.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,41).x*41)),Color.WHITE,true)
  draw_polyline(outline,Color("020916"),10,true)
  draw_polyline(outline,Color("dcf6ff"),4,true)
  var marker=outline[int(fmod(elapsed*0.45,1.0)*outline.size())]
  draw_circle(marker,12,Color(BLUE,0.3))
  draw_circle(marker,6,BLUE)
  text_at(("%.2f KM"%(track.length/1000.0)).replace(".",tr(",")),300,416,29,Color.WHITE,true)
  text_at(tr(track.tag),300,455,19,ICE)
 else:
  draw_logo(72,316,92,480)
  text_at(tr("MISTRZOSTWA ŚCIGACZY"),86,470,19,ICE)
 draw_set_transform(Vector2(0.0 if wide else origin.x,size.y-720))
 text_at(tr(caption),77,607,18)
 var width=size.x-156 if wide else 1124.0
 var percent="%d%%"%floori(progress*100)
 text_at(percent,77+width-font.get_string_size(percent,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x,607,22,ICE)
 draw_rect(Rect2(78,630,width,6),Color("8da5bc65"))
 draw_rect(Rect2(78,630,width*progress,6),BLUE)
 for i in range(1,10):
  var x=78+width*i/10.0
  draw_line(Vector2(x,630),Vector2(x,636),Color("060d18"),3)
 draw_rect(Rect2(77+width*progress,627,4,12),Color.WHITE)

func fetch(paths):
 for path in paths:
  if ResourceLoader.load_threaded_request(path)!=OK:return false
 while resources.size()<paths.size():
  var amount=0.0
  for path in paths:
   if resources.has(path):
    amount+=1
    continue
   var part=[]
   var status=ResourceLoader.load_threaded_get_status(path,part)
   if status==ResourceLoader.THREAD_LOAD_LOADED:
    resources[path]=ResourceLoader.load_threaded_get(path)
    if not resources[path]:return false
    amount+=1
   elif status!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:return false
   elif not part.is_empty():amount+=clamp(part[0],0.0,1.0)
  progress=max(progress,0.80*amount/paths.size())
  await get_tree().process_frame
 caption="PRZYGOTOWANIE STARTU" if track else "PRZYGOTOWANIE MENU"
 await get_tree().process_frame
 return true

func dismiss(fast):
 caption="GOTOWE"
 progress=1.0
 await get_tree().process_frame
 if not fast:
  var remaining=(0.80 if track else 1.05)-(Time.get_ticks_msec()-started)*0.001
  if remaining>0:await get_tree().create_timer(remaining).timeout
  var tween=create_tween()
  tween.tween_property(self,"modulate:a",0.0,0.22)
  await tween.finished
 queue_free()
