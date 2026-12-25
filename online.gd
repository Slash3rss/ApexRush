extends Node

# The link with the game server. It keeps the accounts, friends and rooms, while every phone drives its own craft.
signal changed
signal told(text)
signal page(url)
var address="wss://cobalt-cup.ssrv.it/play"
var version=1
var key=""
var craft={}
# off, connecting, on, moved (the account is in use elsewhere), old (this game needs an update) or full (too many attempts)
var status="off"
var wanted=false
var me
var friends=[]
var room
var invite
# The last known places of the pilots in a race, and how late they arrive.
var poses={}
var fresh=false
var lag=0.0
var went
var socket
var greeted=false
var silence=0.0
var wait=0.0
var delay=1.0

func open():
 if status in ["connecting","on"]:return
 wanted=true
 status="connecting"
 silence=0.0
 greeted=false
 socket=WebSocketPeer.new()
 socket.heartbeat_interval=10
 if socket.connect_to_url(address)!=OK:lose()

func close():
 wanted=false
 if socket:socket.close()
 lose()

func lose(code=-1):
 socket=null
 status={4001:"moved",4002:"old",4003:"full"}.get(code,"off")
 wait=delay*randf_range(0.5,1.0)
 delay=minf(delay*2,15.0)
 if status!="off":
  me=null
  room=null
  friends=[]
 changed.emit()

func say(kind,message={}):
 if status!="on" or socket.get_ready_state()!=WebSocketPeer.STATE_OPEN:return
 message.t=kind
 socket.send_text(JSON.stringify(message))

func wear(look):
 if look==craft:return
 craft=look
 say("craft",{"craft":craft})

func player(id):
 for p in room.players if room else []:
  if p.id==id:return p

# Names the race that this pilot belongs to and has not finished yet.
func race():
 if status!="on" or not room or room.state=="open" or me.id not in room.grid or player(me.id).time!=null:return ""
 return room.code+str(room.race)

# Seconds since the server let the race start.
func clock():
 return 0.0 if went==null else (Time.get_ticks_msec()-went)/1000.0

func _process(dt):
 if invite and Time.get_ticks_msec()>invite.until:invite=null
 if not socket:
  wait-=dt
  if wanted and status=="off" and wait<=0:open()
  return
 socket.poll()
 silence+=dt
 if socket.get_ready_state()==WebSocketPeer.STATE_OPEN:
  if not greeted:
   greeted=true
   socket.send_text(JSON.stringify({"t":"hello","v":version,"key":key,"craft":craft}))
  while socket and socket.get_available_packet_count():
   silence=0.0
   hear(JSON.parse_string(socket.get_packet().get_string_from_utf8()))
 if not socket:return
 if socket.get_ready_state()==WebSocketPeer.STATE_CLOSED:lose(socket.get_close_code())
 # In a race the server speaks all the time, so silence means a dead connection.
 elif silence>(4 if status=="on" else 12) and (status=="connecting" or went!=null):lose()

func hear(m):
 if not m is Dictionary:return
 match m.get("t"):
  "welcome":
   status="on"
   delay=1.0
   key=m.key
  "lobby":
   if m.room==null or m.room.clock==null:went=null
   else:
    # Small differences come from the network, large ones from a new race or a phone that slept.
    var start=Time.get_ticks_msec()-m.room.clock*1000
    if went==null or absf(start-went)>500:went=start
   me=m.me
   friends=m.friends
   room=m.room
   changed.emit()
  "f":
   # c is the time of this phone that came back from the server after w seconds there.
   if m.c:
    var trip=clampf((Time.get_ticks_msec()-m.c)/1000.0-m.w,0.0,1.0)
    lag=lerpf(lag,trip,0.1) if lag else trip
   poses={}
   for p in m.p:poses[p[0]]={"s":p[1],"x":p[2],"v":p[3],"turn":p[4],"age":p[6]}
   fresh=true
  "note":told.emit(m.text)
  "invite":
   invite=m
   invite.until=Time.get_ticks_msec()+60000
  "open":page.emit(m.url)
