extends SceneTree
var g:Node3D
const DT=1.0/60.0
func _initialize()->void:call_deferred("run")
func run()->void:
	seed(515151)
	change_scene_to_file("res://levels/night_district.tscn")
	await scene_changed
	g=current_scene
	g.set_process(false)
	g.player.position=Vector3(0,0,14.8)
	var t=0.0
	var trace:Array=[]
	var last:int=g.night_combat.released
	var first:float=-1
	var elite:Array[int]=[]
	var safe:=true
	var peak:int=g.wave_actors.size()
	var no_sites_wall:=AABB(Vector3(-32,0,-24),Vector3(64,4,64))
	g.map_boxes.append(no_sites_wall)
	var no_budget:bool=not g.night_combat.release_one(g) and last==g.night_combat.released
	g.map_boxes.erase(no_sites_wall)
	for i in range(8000):
		t+=DT
		g.health=100
		g._process(DT)
		var n:int=g.night_combat.released
		if n>last:
			if first<0:first=t
			trace.append([snappedf(t,.001),n])
			for a in g.wave_actors:
				var ordinal:int=a.get_meta("night_spawn_ordinal",0)
				if ordinal>last:
					if a.get_meta("night_elite",false):elite.append(ordinal)
					safe=safe and g.player.position.distance_to(a.position)>3.55 and g.constrain_move(a.position,a.position).distance_to(a.position)<.06
			last=n
		peak=maxi(peak,g.wave_actors.size())
		if g.wave_cleared:break
		if i>=300 and i%70==69 and not g.wave_actors.is_empty():
			var a:Node3D=g.wave_actors[0]
			g.hit_wave_enemy(a,a.position+Vector3.UP,40)
		if i%120==0: await process_frame
	var ok:bool=peak==16 and last==72 and elite==[20,40,60] and g.enemies_downed==72 and g.wave_cleared and no_budget and safe
	print("PRESSURE first_reinforcement=",first," active_peak=",peak," total=",last," elites=",elite," no_safe_no_budget=",no_budget," safe_release=",safe," pass=",ok)
	print("RELEASE_TIMES ",JSON.stringify(trace))
	quit(0 if ok else 1)
