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
	return mini(18,10+2*players)
func total_for(r:int)->int:
	if r in [5,10,15]: return [0,0,0,0,0,8,0,0,0,0,12,0,0,0,0,16][r]
	if r==11: return 13
	return int(round((6+3*(r-1))*(1.0+0.25*(players-1))))
func kind_for(r:int,i:int)->String:
	if r in [5,10,15]: return "dog"
	if r==11 and i==0: return "boss"
	if r>=7 and i%9==8: return "brute"
	if r>=3 and i%4==3: return "runner"
	return "walker"
func start_break()->void:
	phase="break"; break_left=BREAK_SECONDS; alarm_fired=false
func begin_round()->Dictionary:
	round_num+=1
	phase="dogs" if round_num in [5,10,15] else "boss" if round_num==11 else "active"
	queue.clear()
	for i in total_for(round_num): queue.append(kind_for(round_num,i))
	alarm_fired=phase in ["dogs","boss"]
	return {"round":round_num,"phase":phase,"total":queue.size(),"cap":cap(),"fog_alarm":phase=="dogs","boss":phase=="boss"}
func can_spawn()->bool: return phase!="break" and not queue.is_empty() and alive<cap()
func next_spawn(unseen:bool)->Dictionary:
	# Never force visible spawn: caller retries later.
	if not can_spawn() or not unseen: return {}
	spawn_seq+=1; alive+=1
	return {"id":spawn_seq,"kind":queue.pop_front(),"round":round_num}
func on_death()->Dictionary:
	alive=maxi(0,alive-1)
	var cleared=alive==0 and queue.is_empty() and phase!="break"
	var guaranteed=cleared and phase in ["dogs","boss"]
	if cleared: start_break()
	return {"cleared":cleared,"guaranteed_drop":guaranteed}
func tick(dt:float)->Dictionary:
	var ev={}
	if phase=="dogs": fog=minf(1.0,fog+dt/3.0)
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
