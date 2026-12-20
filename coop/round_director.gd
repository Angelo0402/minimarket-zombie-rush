extends RefCounted
## Round director PRUEBA (Angelo): CoD Zombies Mobile loop, third person.
## Host-only pure state. Dogs 5/10/15 fog+alarm, boss 11, drops max 3.
const BREAK_SECONDS := 15.0
const MAX_SPECIAL_DROPS := 3
var players := 1
var round_num := 0
var phase := "break" # break|active|dogs|boss
var queue: Array[String] = []
var alive := 0
var break_left := BREAK_SECONDS
var special_drops := 0
var spawn_seq := 0
var fog := 0.0 # 0..1, fades 5s
var alarm_fired := false
func _init(p:=1)->void: players=clampi(p,1,4)
func cap()->int:
	if phase=="dogs": return 8
	if phase=="boss": return 7 # boss + 6 adds
	if phase=="mixed": return 10
	return mini(18,10+2*players)
func total_for(r:int)->int:
	if r in [5,10,15]: return [0,0,0,0,0,8,0,0,0,0,12,0,0,0,0,16][r]
	if r%11==0: return 13+2*(r/11-1) # boss 11, repeats 22/33 endless
	var base:=int(round((6+3*(r-1))*(1.0+0.25*(players-1))))
	if phase_for(r)=="mixed": return base+6 # 16+: dogs mixed into zombies
	return base
func kind_for(r:int,i:int)->String:
	if r in [5,10,15]: return "dog"
	if r%11==0 and i==0: return "boss"
	if phase_for(r)=="mixed" and i%4==3: return "dog"
	if r>=7 and i%9==8: return "brute"
	if r>=3 and i%4==3: return "runner"
	return "walker"
func start_break()->void:
	phase="break"; break_left=BREAK_SECONDS; alarm_fired=false
func begin_round()->Dictionary:
	round_num+=1
	phase=phase_for(round_num)
	queue.clear()
	for i in total_for(round_num): queue.append(kind_for(round_num,i))
	alarm_fired=phase in ["dogs","boss","mixed"]
	return {"round":round_num,"phase":phase,"total":queue.size(),"cap":cap(),"fog_alarm":phase in ["dogs","mixed"],"boss":phase=="boss","special":phase!="active"}
func can_spawn()->bool: return phase!="break" and not queue.is_empty() and alive<cap()
func next_spawn(unseen:bool)->Dictionary:
	# Never force visible spawn: caller retries later.
	if not can_spawn() or not unseen: return {}
	spawn_seq+=1; alive+=1
	return {"id":spawn_seq,"kind":queue.pop_front(),"round":round_num}
func on_death()->Dictionary:
	alive=maxi(0,alive-1)
	var cleared=alive==0 and queue.is_empty() and phase!="break"
	var guaranteed=cleared and phase in ["dogs","boss","mixed"]
	if cleared: start_break()
	return {"cleared":cleared,"guaranteed_drop":guaranteed}
func tick(dt:float)->Dictionary:
	var ev={}
	if phase in ["dogs","mixed"]: fog=minf(fog_target_for(phase),fog+dt/3.0)
	elif fog>0.0: fog=maxf(0.0,fog-dt/5.0) # Angelo: dissipates 5s
	if phase=="break" and round_num>0:
		break_left-=dt
		if break_left<=0.0: ev=begin_round()
	return ev
func register_drop(guaranteed:=false)->bool:
	if special_drops>=MAX_SPECIAL_DROPS and not guaranteed: return false
	if special_drops<MAX_SPECIAL_DROPS: special_drops+=1
	return true
func collect_drop()->void: special_drops=maxi(0,special_drops-1)
# Bloque6 polish: one source for special-round presentation + actor stats.
# main.gd consumes these; campaign walker/runner/brute values mirror main.
static func phase_for(r:int)->String:
	# Angelo: dogs 5/10/15 only-dogs, boss 11, 16+ dogs+zombies mixed.
	# Endless repeats: boss every 11 (22/33), mixed every 5 from 20.
	if r in [5,10,15]: return "dogs"
	if r>0 and r%11==0: return "boss"
	if r>=16 and r%5==0: return "mixed"
	return "active"
static func is_special(r:int)->bool: return phase_for(r)!="active"
static func fog_target_for(phase:String)->float:
	return 1.0 if phase=="dogs" else 0.55 if phase=="mixed" else 0.38 if phase=="boss" else 0.0
static func cue_for(r:int)->String:
	return "HOUNDS IN THE FOG" if phase_for(r)=="dogs" else "HOUNDS MIXED IN" if phase_for(r)=="mixed" else "BOSS" if phase_for(r)=="boss" else ""
static func hp_bonus_for(r:int,kind:String)->int:
	# HP scales by round (Angelo); damage/speed do not. PRUEBA tune jugando.
	if r<=1: return 0
	match kind:
		"boss": return 4*(r/11-1) if r>=11 else 0
		"dog": return maxi(0,(r-5)/5)
		"brute": return (r-1)/3
		_: return (r-1)/4
static func stats_for(kind:String)->Dictionary:
	match kind:
		"dog": return {"hp":3,"speed":3.35,"damage":12,"reach":1.18,"coins":15,"recoil":0.62} # hellhound GLB arte-b7 (1.9m largo)
		"boss": return {"hp":16,"speed":1.02,"damage":27,"reach":1.92,"coins":100,"recoil":0.18}
		"brute": return {"hp":8,"speed":0.87,"damage":23,"reach":1.40,"coins":25,"recoil":0.32}
		"runner": return {"hp":2,"speed":2.52,"damage":8,"reach":1.02,"coins":10,"recoil":0.52}
		_: return {"hp":3,"speed":1.24,"damage":12,"reach":0.92,"coins":10,"recoil":0.47}
