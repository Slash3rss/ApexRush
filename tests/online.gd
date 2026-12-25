# godot --headless -s tests/online.gd            two players meet on a local server and race to the finish
# godot -s tests/online.gd -- --screens          the same, with screenshots in ../preview
# Add --server=wss://cobalt-cup.ssrv.it/play to meet on another server.
# The local server is ../server/server.mjs and needs Node 24.
extends "res://tests/check.gd"

var server=0
var started=Time.get_ticks_msec()
var address="ws://127.0.0.1:4391/play"

func player():
 var view=SubViewport.new()
 view.size=Vector2i(1560,720)
 view.own_world_3d=true
 view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(view)
 var main=load("res://main.tscn").instantiate()
 main.testing=true
 main.desk=false
 main.touch=true
 main.link.address=address
 view.add_child(main)
 return main

func until(check,what,seconds=8.0):
 var end=Time.get_ticks_msec()+seconds*1000
 while not check.call():
  if Time.get_ticks_msec()>end:
   expect(false,what.call() if what is Callable else what)
   return false
  await process_frame
 return true

func texts(main):
 app=main
 return " | ".join(app.find_children("*","Control",true,false).filter(func(item):return item is Label or item is Button).map(func(item):return item.text))

# The text is on the screen of this player, sooner or later.
func reads(main,text):
 return await until(func():return text in texts(main),func():return "%s on the screen, not %s"%[text,texts(main)])

func press(main,text):
 app=main
 await until(func():return app.find_children("*","Button",true,false).any(func(item):return item.text==text and not item.disabled),func():return "a button with %s, not %s"%[text,texts(main)])
 tap(text)

func run():
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--server="):address=arg.trim_prefix("--server=")
 var a=player()
 var b=player()
 for main in [a,b]:
  while main.loading:await process_frame
 app=a
 expect(a.link.status=="off" and a.pilot.key=="","nobody is online before asking for it")
 look("home")
 await capture("home")
 await press(a,"GRA ONLINE")
 if address.begins_with("ws://127."):
  await reads(a,"Brak połączenia z serwerem. Próbuję ponownie…")
  look("online without a server")
  for pair in [["PORT","4391"],["HOST","127.0.0.1"],["DATA",":memory:"],["SITE","https://game.example"],["DISCORD_APP","1"]]:OS.set_environment(pair[0],pair[1])
  server=OS.create_process("node",["--disable-warning=ExperimentalWarning",ProjectSettings.globalize_path("res://../server/server.mjs")])
 if await meet(a,b):
  await race(a,b)
  await after(a,b)
 if server:OS.kill(server)
 for main in [a,b]:
  main.clear("finished")
  for sound in [main.engine,main.fx]+main.songs.values():sound.stream=null
 await create_timer(0.35).timeout
 print("CHECK FAILED   %d"%failures if failures else "CHECK OK","   %d s"%((Time.get_ticks_msec()-started)/1000))
 quit(1 if failures else 0)

func meet(a,b):
 if not await until(func():return a.link.status=="on","a connection without another tap",20):return false
 await until(func():return a.pilot.key.length()>20,"the key of the account is kept")
 await press(b,"GRA ONLINE")
 await until(func():return b.link.status=="on","the second player online")
 var code=b.link.me.id
 await reads(b,code)
 app=a
 look("online")
 await capture("online")
 # A nick, then a friend by code.
 a.hud.nick.text="Slash3rss"
 a.hud.nick.text_submitted.emit(a.hud.nick.text)
 await until(func():return a.link.me.name=="Slash3rss","a new nick")
 # Leaving the screen while typing keeps the nick too.
 a.hud.nick.grab_focus()
 a.hud.nick.text="Slash 3rss"
 a.home()
 await until(func():return a.link.me.name=="Slash 3rss","the nick that was being typed")
 a.online()
 a.hud.nick.text="Slash3rss"
 a.hud.nick.text_submitted.emit("Slash3rss")
 await until(func():return a.link.me.name=="Slash3rss","the first nick again")
 a.hud.friend.text="zzzzzz"
 await press(a,"DODAJ ZNAJOMEGO")
 await reads(a,"Nie ma pilota o tym kodzie.")
 a.hud.friend.text=code.to_lower()
 await press(a,"DODAJ ZNAJOMEGO")
 await reads(b,"Slash3rss")
 await press(b,"PRZYJMIJ")
 await until(func():return [a,b].all(func(main):return main.link.friends.size()==1 and main.link.friends[0].state=="on"),"two friends")
 # What is being typed survives news from the server.
 a.hud.friend.text="AB"
 b.hud.nick.text="Rywal"
 b.hud.nick.text_submitted.emit("Rywal")
 await reads(a,"Rywal")
 expect(a.hud.friend.text=="AB","news do not erase a half typed code")
 # A room, an invitation to a friend who is in the garage.
 await press(a,"ZAŁÓŻ POKÓJ")
 await until(func():return a.link.room!=null,"a room")
 expect(not a.find_children("*","Button",true,false).any(func(item):return item.text=="START WYŚCIGU" and not item.disabled),"nobody races alone")
 app=b
 b.pilot.model=2
 b.garage()
 await press(a,"ZAPROŚ")
 await reads(b,"Slash3rss zaprasza do wyścigu")
 await capture("invite")
 await press(b,"DOŁĄCZ")
 await until(func():return b.link.room!=null and b.screen=="online","the room of the friend")
 await reads(a,b.link.me.name)
 await until(func():return a.link.player(b.link.me.id)!=null and a.link.player(b.link.me.id).model==2,"the craft that was picked in the garage right before",2)
 await press(a,"›")
 await reads(b,"DOLINA ECHA")
 expect(not b.find_children("*","Button",true,false).any(func(item):return item.text=="›"),"only the host picks the track")
 await reads(b,"Slash3rss wybiera trasę i rozpoczyna wyścig.")
 for main in [a,b]:
  app=main
  look("the room")
 await capture("room-guest")
 app=a
 await capture("room")
 return true

func race(a,b):
 b.home()
 await reads(b,"POKÓJ  "+a.link.room.code)
 await press(a,"START WYŚCIGU")
 for main in [a,b]:await until(func():return main.screen=="driving","the race of both players",40)
 app=b
 await capture("online-start")
 expect(a.game.mode=="online" and a.game.track.number==2 and b.game.track.number==2,"the track of the room")
 expect(a.game.active==2 and a.game.rivals.size()==1,"one rival")
 expect(absf(a.game.x-b.game.x)>3 and a.game.x==b.game.rivals[0].x,"own places at the start")
 for main in [a,b]:await until(func():return main.countdown<=0,"the start")
 expect(absf(a.game.time-b.game.time)<0.3,"a start together")
 # Both drive with an automatic throttle, b steers aside.
 b.fingers={0:"left"}
 b.touch=true
 await create_timer(2.5).timeout
 b.fingers={}
 app=a
 for pair in [[a,b],[b,a]]:
  var seen=pair[0].game.rivals[0]
  var real=pair[1].game
  print("RIVAL  %.1f m along and %.1f m across from its real place at %d km/h"%[seen.s-real.s,seen.x-real.x,real.v*3.6])
  expect(real.s>30 and absf(seen.s-real.s)<9 and absf(seen.x-real.x)<2.5,"the rival is where it really is, not %.1f m and %.1f m away"%[seen.s-real.s,seen.x-real.x])
 expect(a.game.rank+b.game.rank==3,"one leader")
 expect(a.stage.rivals[0].find_children("*","Label3D",true,false)[0].text=="Rywal","the nick above the rival")
 look("the online race")
 # The one behind sees the other.
 app=a if a.game.rank==2 else b
 await capture("online-race")
 # A break does not stop the clock of the others.
 app=a
 a.pause()
 look("the online pause")
 await capture("online-pause")
 expect("Wyścig trwa dalej." in texts(a) and not "OD NOWA" in texts(a),"the pause of an online race")
 var place=a.game.s
 await create_timer(4.5).timeout
 var ghost=b.game.rivals[0]
 expect(ghost.out and ghost.s-place<b.game.stats.boost*2.6 and b.game.rank==1,"a rival who stopped disappears and falls behind")
 a.resume()
 await create_timer(0.2).timeout
 expect(absf(a.game.time-b.game.time)<0.5,"the clock went on during the break")
 # A lost connection comes back by itself.
 a.link.went+=3000
 a.link.socket.close()
 await until(func():return a.link.status!="on","a lost connection")
 await until(func():return a.link.status=="on","the way back",10)
 await create_timer(0.6).timeout
 expect(absf(a.link.clock()-b.link.clock())<0.4,"the clock of the race is right again after a sleep")
 expect(a.screen=="driving" and not b.game.rivals[0].out and absf(b.game.rivals[0].s-a.game.s)<9,"the race goes on after a lost connection")
 # To the last metres.
 var length=a.game.track.length
 for pair in [[a,250.0],[b,700.0]]:
  pair[0].game.laps=[1.0,1.0]
  pair[0].game.s=3*length-pair[1]
 var credits=a.pilot.credits
 await until(func():return a.screen=="end","the finish of the first player",12)
 await reads(a,"1. MIEJSCE")
 await reads(a,"NA TRASIE")
 expect(b.screen=="driving","the second player still drives")
 # The connection breaks right before the line.
 await until(func():return b.game.s>3*length-60,"the last metres",15)
 b.link.socket.close()
 await until(func():return b.screen=="end","the finish of the second player",15)
 await reads(b,"2. MIEJSCE")
 expect(a.pilot.credits-credits==1320 and b.pilot.credits==2500+1100,"credits for the places")
 await until(func():return a.link.room.state=="open","the end of the race")
 expect(a.link.player(b.link.me.id).time!=null and absf(a.link.player(b.link.me.id).time-b.game.time)<0.01,"the real time counts, not the one of the way back")
 for main in [a,b]:
  for p in main.link.room.players:await reads(main,main.clock(p.time))
  look("the results")
 app=a
 await capture("online-finish")

func after(a,b):
 await press(a,"DO POKOJU    »")
 await reads(a,"START WYŚCIGU")
 # A player who leaves during a race, and a race that ends without the last one.
 await press(a,"START WYŚCIGU")
 for main in [a,b]:await until(func():return main.screen=="driving","the second race",40)
 b.pause()
 await press(b,"WYJDŹ Z WYŚCIGU")
 await until(func():return a.link.room.players.size()==1 and b.link.room==null and b.screen=="online","a player who left")
 await until(func():return a.game.active==1,"nobody else in the race")
 a.pause()
 await press(a,"WYJDŹ Z WYŚCIGU")
 await until(func():return a.link.room==null,"an empty room")
 # Friends part after a second tap.
 await press(a,"✕")
 await press(a,"USUŃ?")
 await until(func():return a.link.friends.is_empty() and b.link.friends.is_empty(),"no more friends")
 # Discord opens a page of Discord.
 var pages=[]
 a.link.page.connect(func(url):pages.append(url))
 await press(a,"POŁĄCZ Z DISCORDEM")
 await until(func():return not pages.is_empty(),"the login page")
 expect(pages and pages[0].begins_with("https://discord.com/oauth2/authorize?"),"a page of Discord")
 # The account moves to a phone that knows its key.
 b.link.close()
 b.link.key=a.pilot.key
 b.link.open()
 await reads(a,"Twoje konto działa teraz na innym urządzeniu.")
 app=a
 look("an account in use elsewhere")
 await press(a,"POŁĄCZ TUTAJ")
 await until(func():return a.link.status=="on" and b.link.status=="moved","the account back here")
 b.link.version=0
 b.link.open()
 b.online()
 await reads(b,"Zaktualizuj grę, aby grać online.")
 # English, in every state of the screen.
 a.speak("en")
 app=a
 var forbidden=polish()
 # Codes are random and may contain the shortest Polish words.
 for short in forbidden.keys():
  if short.length()<4:forbidden.erase(short)
 a.online()
 look("online",forbidden)
 await capture("en-online")
 await press(a,"ZAŁÓŻ POKÓJ")
 await until(func():return a.link.room!=null,"another room")
 await reads(a,"START WYŚCIGU")
 app=a
 look("the room",forbidden)
 await capture("en-room")
 a.speak("pl")
