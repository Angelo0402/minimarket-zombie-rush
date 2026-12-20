extends SceneTree
const Profile=preload("res://levels/d1_enemy_health.gd")
const Boss=preload("res://levels/d1_round_boss.gd")
const KINDS:=["walker","runner","brute","dog"]
const SPEEDS:=[1.24,2.52,0.87,2.86]
const MARKS:={
	1:[3,2,8,4], 2:[3,2,8,4], 3:[3,2,8,4], 5:[3,2,8,4],
	6:[4,3,8,4], 7:[4,3,8,4], 8:[4,3,9,4], 10:[4,3,9,5],
	11:[4,3,9,5], 14:[5,4,10,5], 15:[5,4,10,6],
	100:[15,14,24,23], 101:[15,14,24,23],
}
func _initialize()->void:
	call_deferred("test")
func test()->void:
	var g:Node3D=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var good:=true
	for round_index:int in MARKS:
		g.wave=round_index
		for i in KINDS.size():
			g.spawn_wave_actor(KINDS[i],Vector3(0,0,20),0)
			var actor:Node3D=g.wave_actors.pop_back()
			var hp:int=actor.get_meta("hp")
			var speed:float=actor.get_meta("speed")
			if hp!=MARKS[round_index][i] or not is_equal_approx(speed,SPEEDS[i]):
				print("BAD ",round_index," ",KINDS[i]," hp=",hp," speed=",speed)
				good=false
			actor.queue_free()
	g.wave=11
	g.spawn_wave_actor(Boss.TOKEN,Vector3(0,0,20),0)
	var boss:Node3D=g.wave_actors.back()
	good=good and boss.get_meta("hp")==28 and is_equal_approx(float(boss.get_meta("speed")),0.78) and Profile.spawn_hp("crawler",100,2)==2
	for i in KINDS.size():
		var previous:=int(MARKS[1][i])
		for round_index in range(1,105):
			var hp:=Profile.spawn_hp(KINDS[i],round_index,int(MARKS[1][i]))
			good=good and hp>=previous and hp-previous<=1
			previous=hp
	print("D1_HP ",good," ",MARKS)
	await process_frame
	g.queue_free()
	await process_frame
	await process_frame
	quit(0 if good else 1)
