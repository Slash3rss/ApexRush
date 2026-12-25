extends RefCounted

const LANES=[0,-6,6,0,6,-6,-6,0,6,-6,0,0,6]
var track
var mode
var stats
var path=[]
var bends=[]
var rivals=[]
var laps=[]
var trace=[]
var active=6
var rank=6
var time=0.0
var s=0.0
var x=0.0
var v=0.0
var vx=0.0
var turn=0.0
var energy=100.0
var pad=0.0
var cooldown=0.0
var turbo=false
var launch=0.0
var locked=false
var drafting=false
var done=false
var gates=0
var passed=0
var streak=0
var deadline=15.0
var last=0.0
var hits=0
var message=""
var until=0.0
var top=0.0

func _init(data,index,kind,model,levels):
 track=data.tracks[index]
 mode=kind
 for a in track.samples:
  path.append(Transform3D(Basis(Quaternion(a[3],a[4],a[5],a[6]).normalized()),Vector3(a[0],a[1],a[2])))
  bends.append(a[7])
 var ship=data.fleet[model]
 var e=levels[0]-2
 var g=levels[1]-2
 var c=levels[2]-2
 stats={"speed":ship.speed+e*3,"acc":ship.acc+e*1.6,"grip":ship.grip+g*0.095,"boost":ship.boost+e*2,"drain":ship.drain-c*2.6,"regen":6+c*0.7}
 if mode in ["race","knockout"]:
  for i in 5:
   rivals.append({"s":11.0+12*i,"x":4.0 if i%2 else -4.0,"v":0.0,"pace":85+index*0.72+i*4.4,"phase":i*3.9,"out":false})
 else:
  active=1
  rank=1

# The server draws the order at the start of an online race, in rows of three.
func line_up(crew,own):
 var lanes=[-3.5,3.5] if crew.size()==2 else [0.0,-6.6,6.6]
 for i in crew.size():
  var place={"id":crew[i].id,"look":crew[i].look,"s":-9.0*floor(i/3.0),"x":lanes[i%3],"v":0.0,"turn":0.0,"lost":0.0,"out":false,"gone":false,"done":false}
  if place.id==own:
   s=place.s
   x=place.x
   rank=i+1
  else:
   place.merge({"goal":place.s,"side":place.x})
   rivals.append(place)
 active=crew.size()

# News about the online rivals. Their places are a moment old, so they are moved on by that time.
func hear(link):
 for r in rivals:
  if link.status=="on":
   var p=link.player(r.id)
   r.gone=p==null
   r.done=p!=null and p.time!=null
  var pose=link.poses.get(r.id)
  if not link.fresh or pose==null or pose.age>1.5:continue
  r.goal=pose.s+pose.v*(pose.age+link.lag)
  r.side=pose.x
  r.v=pose.v
  r.turn=pose.turn
  if r.out or absf(r.goal-r.s)>40:
   r.s=r.goal
   r.x=r.side
  r.lost=0.0
 link.fresh=false
 active=1+rivals.filter(func(r):return not r.gone).size()

# Between the news a rival glides on, and without any for two seconds it disappears.
func follow(r,dt):
 r.lost+=dt
 r.out=r.gone or r.lost>2
 if r.out:return
 r.goal+=r.v*dt
 r.s+=maxf(0,r.v*dt+(r.goal-r.s)*minf(1,6*dt))
 r.x+=(r.side-r.x)*minf(1,10*dt)

func frame(distance):
 var f=fposmod(distance,track.length)*path.size()/track.length
 var i=int(f)%path.size()
 return path[i].interpolate_with(path[(i+1)%path.size()],f-floor(f))

func gate_s():
 return 185+passed*255

func gate_x():
 return LANES[passed%LANES.size()]

func notify(text):
 message=text
 until=time+1.15

func step(dt,axis,brake,boost):
 if done:return
 if mode in ["rush","knockout"]:dt=min(dt,deadline-time)
 time+=dt
 pad=max(0,pad-dt)
 cooldown=max(0,cooldown-dt)
 launch=max(0,launch-dt)
 if energy>18:locked=false
 var thrust=boost and energy>0 and not locked and not brake and launch<=0
 turbo=(thrust or launch>0 or pad>0) and not brake
 drafting=false
 var length=track.length
 for a in rivals:
  var ahead=fposmod(a.s-s,length)
  if not a.out and v>55 and not brake and ahead>8 and ahead<39 and abs(a.x-x)<2.8:drafting=true
 energy=clamp(energy+dt*((-stats.drain if thrust else stats.regen)+(17 if drafting else 0)),0,100)
 if energy<=0:locked=true
 var target=30 if brake else (stats.boost if turbo else stats.speed)
 v+=clamp(target-v,-dt*(76 if brake else 24),dt*(52 if turbo else stats.acc))
 top=max(top,v)
 turn=lerpf(turn,axis,1-exp(-dt*9*stats.grip))
 var bend=bends[int(fposmod(s,length)*path.size()/length)%path.size()]
 vx=lerpf(vx,turn*22*stats.grip-bend*v*v*0.12/stats.grip,1-exp(-dt*6*stats.grip))
 x+=vx*dt
 var before=s
 s+=dt*v
 for p in track.pads:
  if fposmod(before-p.s,length)>length-30 and fposmod(s-p.s,length)<30 and abs(x-p.x)<3.65:
   pad=1.05
   energy=min(100,energy+22)
   notify("POLE PRZYSPIESZENIA")
 rank=1
 var tail=null
 for r in rivals:
  if mode=="online":
   follow(r,dt)
   rank+=int(not r.gone and (r.done or r.s>s))
   continue
  if r.out:continue
  r.v+=clamp(r.pace+sin(time*0.63+r.phase)*5-r.v,-dt*12,dt*29)
  r.s+=dt*r.v
  r.x+=dt*clamp(6.7*sin(r.s*0.009+r.phase)-r.x,-6,6)
  if r.s>s:rank+=1
  if tail==null or r.s<tail.s:tail=r
  var gap=fposmod(r.s-s+length/2,length)-length/2
  if abs(gap)<5.5 and abs(x-r.x)<3.5 and cooldown<=0:
   vx=-19 if x<r.x else 19
   if gap>0 and not turbo:v*=0.87
   r.x=clamp(r.x-sign(vx)*1.6,-9,9)
   cooldown=0.45
   hits+=1
 if abs(x)>9.7:
  x=sign(x)*9.68
  vx=-sign(x)*13
  if cooldown<=0:
   v*=0.62
   pad=0.0
   cooldown=0.42
   hits+=1
 if mode=="rush":
  if s>=gate_s():
   if abs(x-gate_x())<=4.4:
    gates+=1
    streak+=1
    var bonus=max(1,2.4-0.2*floor((gates-1)/5.0))+(0.5 if streak>=3 else 0.0)
    deadline+=bonus
    notify(tr("+%.1f S   •   SERIA %d")%[bonus,streak])
   else:
    streak=0
    notify("POMINIĘTA BRAMKA")
   passed+=1
  done=time>=deadline
 elif mode=="knockout":
  if time+0.00001>=deadline:
   if rank==active:done=true
   else:
    tail.out=true
    active-=1
    deadline+=15
    notify("RYWAL ODPADA")
    done=active==1
 else:
  if mode=="solo" and trace.size()<=floor(time*10):trace.append([s,x])
  var finish=length*(1+laps.size())
  if s>=finish:
   var crossing=time-(s-finish)/v
   laps.append(crossing-last)
   last=crossing
   done=mode=="solo" or laps.size()==3
   if done:time=crossing
   else:notify(tr("OKRĄŻENIE %d / 3")%(laps.size()+1))
