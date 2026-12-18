extends SceneTree
const D:=preload("res://coop/round_director.gd")
var fails:Array[String]=[]
func check(n:String,c:bool)->void:
	print("ROUND ",n,"=",c)
	if not c: fails.append(n)
func _initialize()->void:
	var d=D.new(2)
	var r1=d.begin_round()
	check("r1_total_cap",r1.round==1 and r1.total==8 and r1.cap==14)
	check("visible_spawn_blocked",d.next_spawn(false).is_empty() and d.alive==0)
	var s=d.next_spawn(true)
	check("unseen_spawn_id",s.id==1 and s.kind=="walker" and d.alive==1)
	# cap hard
	d.alive=d.cap(); check("cap_blocks",d.next_spawn(true).is_empty()); d.alive=1
	# drops max3
	check("drops_max3",d.register_drop() and d.register_drop() and d.register_drop() and not d.register_drop() and d.register_drop(true))
	# dogs 5 fog alarm guaranteed
	d.round_num=4; d.queue.clear(); d.alive=0
	var r5=d.begin_round()
	check("dogs5",r5.phase=="dogs" and r5.fog_alarm and r5.total==8 and d.cap()==8)
	d.tick(3.0); check("fog_in",d.fog>=0.99)
	while d.can_spawn(): d.next_spawn(true)
	var last={}
	while d.alive>0: last=d.on_death()
	check("dogs_clear_guaranteed_break",last.cleared and last.guaranteed_drop and d.phase=="break" and d.break_left==15.0)
	d.tick(5.0); check("fog_out_5s",d.fog<=0.01)
	# boss 11
	d.round_num=10; var r11=d.begin_round()
	check("boss11",r11.phase=="boss" and r11.boss and d.queue[0]=="boss" and d.cap()==7)
	# break auto next
	d.queue.clear(); d.alive=0; d.start_break(); var ev=d.tick(15.1)
	check("break_next_round",ev.round==12 and d.phase=="active")
	print("ROUND RESULT ","PASS" if fails.is_empty() else "FAIL "+str(fails))
	quit(0 if fails.is_empty() else 1)
