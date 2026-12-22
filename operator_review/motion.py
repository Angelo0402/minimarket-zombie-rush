from operator3d import *
names="""turntable idle walk_forward run_forward strafe_left strafe_right aim_idle shoot_pistol shoot_rifle reload_pistol reload_rifle hit_front hit_back flinch_back enter_downed downed_idle downed_crawl_forward revive_teammate revive_receive death_front melee throw_grenade open_door buy_weapon use_mystery_box repair_window walk_backward run_backward walk_strafe_left walk_strafe_right run_strafe_left run_strafe_right aim_walk aim_run aim_strafe_left aim_strafe_right shoot_smg shoot_shotgun shoot_heavy reload_smg reload_shotgun reload_heavy hit_left hit_right strong_hit downed_crawl_backward downed_crawl_left downed_crawl_right downed_hit death_back death_left death_right death_final buy_perk pickup_drop pickup_max_ammo interact_generic lobby_idle lobby_turn_left lobby_turn_right lobby_ready""".split()
dur=dict(zip(names,[3,2,1,.64,.88,.88,2,.5,.5,.32,2,.32,.32,.36,1,2,1.6,3,3,1.2,.56,1.24,.7,1,5.5,1.24]))
def duration(n):
 return dur.get(n,.32 if 'hit' in n else .5 if 'shoot' in n else 2 if 'reload' in n else .64 if 'run' in n else 1.6 if 'crawl' in n else 1)
def smooth(t):
 t=min(1,max(0,t));return t*t*(3-2*t)
def mix(a,b,t):return a+(b-a)*t
def path(t,*keys):
 for (u,a),(v,b) in zip(keys,keys[1:]):
  if t<=v:return mix(a,b,smooth((t-u)/(v-u)))
 return keys[-1][1]
def solve(a,b,l,r,pole):
 d=b-a;axis=unit(d);L=min(np.linalg.norm(d),l+r-.01)
 w=(L*L+l*l-r*r)/(2*max(L,1))
 return a+axis*w+unit(pole-axis*(pole@axis))*sqrt(max(0,l*l-w*w))
def sole(rot):
 # Lowest support point of the beveled outsole
 return max(-rot[2]@V(x,y+45,z-75) for z,f in [(0,.86),(6.84,1)] for x,y in [(a*w*f,b*d*f) for a in [-1,1] for b in [-1,1] for w,d in [(72,89.74),(30.24,131.5)]])
def pose(n,t):
 m={};props={};q=2*pi*t;wave=sin(q);breath=cos(q)
 run='run' in n;stride=run or 'walk' in n or 'strafe' in n
 side='strafe' in n;sign=-1 if 'backward' in n or 'left' in n else 1
 hit=('hit' in n or 'flinch' in n);impact=path(t,(0,0),(.24,1),(1,0)) if hit else 0
 recoil=path(t,(0,0),(.16,1),(.78,0)) if 'shoot' in n else 0
 recoil*=dict(shoot_smg=.62,shoot_rifle=.81,shoot_heavy=1.17,shoot_shotgun=1.34).get(n,1.)
 shoot='shoot' in n;reload='reload' in n;rifle='pistol' not in n
 down=1 if n.startswith('downed') else smooth((t-.05)/.84) if n=='enter_downed' else 1-smooth((t-.54)/.46) if n=='revive_receive' else 0
 dead=n.startswith('death');fall=smooth((t-.1)/.74) if dead else 0
 assist=n=='revive_teammate';kneel=smooth(t/.22)*smooth((1-t)/.22) if assist else 0
 crawl='crawl' in n
 interact=n in names[22:26]+names[53:57]
 toss=n=='throw_grenade';strike=n=='melee';punch=path(t,(0,0),(.2,-.22),(.5,1),(1,0)) if strike else 0
 ready=n=='lobby_ready'
 aiming=n.startswith('aim') or shoot or reload
 weapon=not (down or dead or assist or interact or toss or strike or n in ['enter_downed','revive_receive'])
 aim=1 if aiming else .2+.8*smooth(t/.55) if ready else 0
 crouch=max(kneel,down,fall);turn=(1 if 'left' in n else -1)*1.57*smooth(t) if 'lobby_turn' in n else 0
 twist=.05*wave if stride else 0
 base=Z(turn)
 hip=V(0,0,820+3*breath)
 if stride:hip=V((17 if side else 26)*wave,0,(713 if run else 776)+(25 if run else 9)*cos(2*q))
 hip=mix(hip,V(0,-50,522),crouch)
 if down:hip+=V(12*wave,14*breath,1+3*cos(q*2))*down
 if fall:hip=mix(hip,V(0,107,191),smooth((t-.45)/.47))
 backfall=n=='death_back'
 if backfall:hip=V(0,-475*fall,820-629*fall)
 if n in ['death_left','death_right']:base=Z((1 if 'left' in n else -1)*fall*1.17);hip=base@hip
 lean=-.04-(.18 if run else .055 if stride else 0)+impact*(-.21 if 'back' in n and 'flinch' not in n else .22 if 'left' not in n and 'right' not in n else 0)+recoil*.039-punch*.23
 lean=mix(lean,-1.72+.035*breath+.11*impact,down);lean=mix(lean,-.44+.055*cos(4*q),kneel);lean=mix(lean,-1.57,fall)
 roll=impact*(.2 if 'left' in n else -.2 if 'right' in n else 0)
 if dead:
  roll+=(-1 if 'left' in n else 1 if 'right' in n else 0)*.49*sin(pi*fall)
  if backfall:lean=mix(-.04,1.57,fall)
 if n.startswith('pickup_'):
  bend=sin(t*pi)**2
  hip[2]-=222*bend;lean-=.62*bend
 if n=='buy_perk':lean-=.11*sin(pi*t)
 if n=='strong_hit':hip[2]-=94*impact;lean+=.19*impact
 body=base@Y(roll)@X(lean)@Z(-twist-.22*punch)
 m['root']=transform(V(0,0,0));m['pelvis']=transform(hip,base@X(-.58*down+(1.57 if backfall else -1.57)*fall))
 m['spine']=transform(point(m['pelvis'],0,0,95),body)
 m['chest']=transform(point(m['spine'],0,0,150),body)
 m['neck']=transform(point(m['chest'],0,0,240),body)
 m['head']=transform(point(m['neck'],0,0,60),base@X(lean*.57-.49*kneel+(.58 if backfall else -.53)*fall)@Z(.055*wave if not aiming else 0))
 feet={}
 for s,k in sides:
  a=hip+base@V(s*103,0,0)
  foot=V(s*146,-s*48,75);rot=Z(-s*.105)
  if stride:
   u=(t+(.5 if s>0 else 0))%1;stance=.32 if run else .6
   span=(3750*.64*stance if run else 420 if side else 620)
   v=max(0,(u-stance)/(1-stance))
   offset=span*(.5-u/stance if u<stance else smooth(v)-.5)*sign
   foot=V(s*(184 if side else 103)+(offset*.57 if side else 0),offset if not side else -s*63,75+(225 if run else 105)*sin(pi*v)**2)
   rot=X(-(.95 if run else .45)*sin(pi*v)**2)
  if crouch:
   b=V(s*157,-368,174)
   if kneel and s<0:b=V(-180,264,75)
   if crawl:b+=V(sign*s*55*wave if 'left' in n or 'right' in n else 0,sign*s*70*wave if 'left' not in n and 'right' not in n else 0,20*(1+s*breath))
   if fall:b=mix(b,V(s*155,-646,126),smooth((t-.44)/.53))
   foot=mix(foot,b,crouch);rot=X(0 if kneel and s<0 else -1.32*crouch+.96*fall**3)
  if crouch:foot[2]=sole(rot)
  if backfall:
   rot=X(fall*1.13);foot=V(s*151,-s*48*(1-fall)+250*fall**3,sole(rot))
  if dead and not backfall and hip[2]<525:
   kz=137
   foot[0]=s*135
   foot[1]=(base.T@a)[1]-sqrt(max(0,390**2-(hip[2]-kz)**2-16**2))-sqrt(max(0,370**2-(foot[2]-kz)**2-16**2))
  if 'lobby_turn' in n:
   start=0 if ('left' in n)==(s<0) else .5
   u=min(1,max(0,(t-start)*2))
   step_angle=(1 if 'left' in n else -1)*1.57*smooth(u)
   foot=Z(step_angle-turn)@foot;rot=Z(step_angle-turn)@rot;foot[2]+=88*sin(pi*u)**2
  if stride:foot[2]=max(foot[2],sole(rot))
  foot=base@foot
  if np.linalg.norm(foot-a)>759.99:foot[2]=a[2]-sqrt(759.99**2-sum((foot[:2]-a[:2])**2))
  knee=solve(a,foot,390,370,base@V(.01*s,1,1.7*fall if backfall else -.18*crouch))
  for name,p,d in [('thigh',a,a-knee),('calf',knee,knee-foot)]:m[name+k]=transform(p,frame(d,base@I[0]))
  m['foot'+k]=transform(foot,base@rot);m['toes'+k]=transform(point(m['foot'+k],0,103,-37),base@rot)
  m['clavicle'+k]=transform(point(m['chest'],s*45,0,200),body)
 shoulder=point(m['chest'],0,0,200)
 prop='rifle' if rifle else 'pistol'
 lift=smooth(t/.17)*smooth((1-t)/.17) if reload else 0
 gunR=base@Z(.44*(1-aim)+.16*lift)@X(-.27*(1-aim)+.095*recoil+.13*lift)
 gun=shoulder+base@V((103+24*aim) if rifle else 45,(283 if rifle else 471)-58*lift-19*recoil,-12-148*(1-aim)-69*lift+10*recoil)
 if rifle:gun+=base@V(0,-13+38*lift,0)
 g=transform(gun,gunR)
 grip={'smg':137,'shotgun':207,'heavy':185}.get(n.split('_')[-1],196)
 support=point(g,0,grip,0) if rifle else point(g,-62,-12,-19)
 mag=V(0,109,-38) if rifle else V(0,0,-13)
 slide=V(0,64,79) if rifle else V(0,0,81)
 handL=support
 if reload:
  grasp=V(-8,0,-57 if rifle else -72);grab=mag+grasp;out=grab+V(0,0,-159);belt=V(-237,-103,-256) if rifle else V(-202,-204,-254)
  latch=slide+V(-40,2,18);pull=latch-V(0,58,0)
  lp=path(t,(0,gunR.T@(support-gun)),(.09,grab+V(-75,0,-30)),(.15,grab),(.3,out),(.42,belt),(.48,belt),(.56,out),(.68,grab),(.74,grab+V(-91,0,-62)),(.81,latch),(.87,pull),(.93,latch+V(-65,0,9)),(1,gunR.T@(support-gun)))
  handL=gun+gunR@lp
  if .15<t<.68:mag=lp-grasp
  slide=slide-V(0,path(t,(0,0),(.81,0),(.87,58),(.91,0)),0)
 if weapon:
  props={'gun':g,'mag':g@transform(mag),'slide':g@transform(slide),'spent':transform(V(0,0,-3000))}
  if reload and t>.32:
   dt=(t-.32)*1.9
   pos=point(g,-9,109 if rifle else 0,-197 if rifle else -172)+V(-240*dt,120*dt,-520*dt-4900*dt**2)
   if pos[2]>80:props['spent']=transform(pos,gunR@X(4*dt))
   if t<.45:props['mag']=transform(V(0,0,-3000))
 for s,k in sides:
  a=point(m['chest'],s*207,0,200);handR=gunR
  target=gun if s>0 else handL
  if not weapon and n in ['buy_weapon','use_mystery_box'] and t>=(.91 if n=='use_mystery_box' else .53):
   equip=smooth((t-(.91 if n=='use_mystery_box' else .53))/(.09 if n=='use_mystery_box' else .47))
   gunR=base@Z(.26+.18*equip)@X(-.27*equip)
   gun=shoulder+base@V(100,290-20*equip,-135-25*equip)
   g=transform(gun,gunR);support=point(g,0,196,0)
   props={'gun':g,'slide':g@transform(slide),'mag':g@transform(mag),'spent':transform(V(0,0,-3000))}
   target=gun if s>0 else support;handR=gunR
  elif not weapon:
   target=shoulder+base@V(s*266,235,-382);handR=base@X(-.88)
   if down or fall or n in ['enter_downed','revive_receive']:
    low=V(s*234+(sign*wave*70 if crawl and ('left' in n or 'right' in n) else 0),545+(sign*s*wave*107 if crawl else 0),54+(max(0,s*breath)*72 if crawl else 0))
    if dead:low=base@V(s*380,659,60) if not backfall else V(s*411,-502,76)
    target=mix(target,low,max(down,fall));handR=X(-.74*(1-max(down,fall)))
   if assist:target=mix(target,V(s*145,538,540+16*cos(q*4)),kneel)
   if strike and s>0:target+=V(-150,337,355)*punch;handR=X(-.88+.88*punch)
   if interact:
    act=sin(pi*t)**2
    if n=='repair_window':
     sec=t*1.24
     act=smooth(sec/.52)*(.73+.27*max(math.exp(-((sec-u)/.052)**2) for u in [.64,.82,1,1.18]))
    if n=='use_mystery_box':act=max(0,1-abs(t-.09)*10,1-abs(t-.91)*10)
    if s>0 or n in ['buy_weapon','use_mystery_box','repair_window']:
     target+=V(-s*130,320,328+50*wave)*act;handR=X(-.88+.88*act)
   if n in ['use_mystery_box','buy_weapon']:
    approach=smooth((t-(.82 if n=='use_mystery_box' else .26))/(.09 if n=='use_mystery_box' else .27))
    target=mix(target,shoulder+base@(V(100,290,-135)+Z(.26)@V(0,196 if s<0 else 0,0)),approach)
    handR=Z(.26*approach)@X(-.88*(1-approach))
   if n in ['pickup_drop','pickup_max_ammo']:
    target=mix(target,V(s*178,493,363),bend)
   if n=='buy_perk' and s>0:target+=V(-94,-212,182)*smooth((t-.55)/.3)
   if toss and s<0:
    target=path(t,(0,target),(.18,V(-235,177,936)),(.38,V(-255,302,1281)),(.56,V(-373,-153,1530)),(42/62,V(-253,345,1650)),(.82,V(-92,503,1215)),(1,target))
    handR=X(-.4)
  wrist=target-handR@V(0,65,0)
  if np.linalg.norm(wrist-a)>537.9:wrist=a+unit(wrist-a)*537.9
  elbow=solve(a,wrist,283,255,base@V(s*.75,.7 if backfall else -.56,-1+.94*fall))
  for name,p,d in [('upper_arm',a,a-elbow),('forearm',elbow,elbow-wrist)]:m[name+k]=transform(p,frame(d,base@I[0]))
  H=transform(wrist,handR);m['hand'+k]=H
  socket='weapon_socket_r' if s>0 else 'weapon_support_l';m[socket]=H@transform(V(0,65,0))
  for name,(parent,p) in bones.items():
   if parent=='hand'+k and name!=socket or '_tip'+k in name:m[name]=H@transform(p-bones['hand'+k][1])
  if s<0 and toss and t>.66:
   for name in ['index','middle','ring','little']:
    m[name+'_tip_l'][:3,:3]=handR@Z(1.1*smooth((t-.66)/.05)*smooth((1-t)/.2))
  if weapon and s<0 and reload and .145<t<.69:
   for name in ['index','middle','ring','little']:
    b=name+'_tip_l'
    m[b][:3,:3]=handR@Z(.16*sin(pi*(t-.145)/.545))
  if toss and s<0 and t>=.18:
   dt=max(0,t-42/62)
   props['grenade']=transform(point(H,0,65,0) if not dt else V(-253,345,1650)+V(0,3800*dt,1300*dt-5100*dt**2))
 return m,props,prop

events={'reload_pistol':{'mag_out':5,'mag_in':11,'slide':14,'reload_complete':16},
 'reload_rifle':{'mag_out':30,'mag_in':68,'bolt':87,'reload_complete':100},
 'throw_grenade':{'grenade_release':42},'melee':{'melee_hit':14},
 'repair_window':{'nail_1':32,'nail_2':41,'nail_3':50,'nail_4':59},
 'use_mystery_box':{'roll_start':25,'roll_end':250}}

