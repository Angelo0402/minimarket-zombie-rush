extends SceneTree
## Actual director, locomotion, attacks and round transitions. Stage the player
## at the street panel and use hit_wave_enemy to clear non-probe actors.
const Vis=preload("res://levels/d1_spawn_visibility.gd")
var g
var bad:Array[String]=[]
func _initialize():run.call_deferred()
func ride(n:int)->bool:
	if not g.tower_lift.request_floor(n):return false
	for i in 180:
		await process_frame
		if not g.tower_lift.riding:return g.tower_floor_id()==n
	return false
func run():
	seed(9911)
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for i in 900:
		if not g.intro_playing and not g.wave_queue.is_empty():break
		await process_frame
	var hud=g.night_hud
	g.player.position=Vector3(14.5,0,84)
	for dest:int in [3,4,5]:
		if not await ride(dest):bad.append("ride %d"%dest);break
		var wave:int=g.wave
		var seen:Dictionary={}
		for a in g.wave_actors:seen[a.get_instance_id()]=true
		var prior:int=g.wave_queue.size()
		var probe:Node3D
		var origin:=Vector3.ZERO
		var hp:int=g.health
		var isolated:=false
		var walked:=false
		var contact:=false
		var queued:=false
		var entry:=""
		var startkills:int=g.enemies_downed
		for frame in 5500:
			if g.wave!=wave:break
			var popped:bool=g.wave_queue.size()<prior
			prior=g.wave_queue.size()
			for a in g.wave_actors.duplicate():
				var id:int=a.get_instance_id()
				if not seen.has(id):
					if not queued and popped and g.tower_actor_active(a) and a.get_meta("tower_floor_id",0)==dest:
						probe=a
						origin=a.position
						queued=true
						var hidden:bool=Vis.hidden(g.camera,g.camera.get_frustum(),g.camera.global_position-g.camera.global_basis.z*3.,a.position,g.tower_floor_solids())
						entry="ground" if a.has_meta("d1_ground_elapsed") else ("hidden" if hidden else "exposed")
					seen[id]=true
				if a.has_meta("d1_ground_elapsed"):continue
				if a==probe and not contact:
					if not isolated:
						var ahp:int=a.get_meta("hp")
						a.set_meta("tower_floor_id",1)
						g.hit_wave_enemy(a,a.position+Vector3.UP,999)
						isolated=int(a.get_meta("hp"))==ahp and g.wave_actors.has(a) and not g.tower_actor_active(a)
						a.set_meta("tower_floor_id",dest)
					walked=walked or origin.distance_to(a.position)>.3
					if not walked or g.health>=hp:continue
					contact=true
				g.hit_wave_enemy(a,a.position+Vector3.UP,999)
			if not queued:hp=g.health
			await process_frame
		print("UPPER_COMBAT F",dest," wave ",wave,"→",g.wave," entry=",entry," walked=",walked," contact=",hp-g.health," blocked=",isolated," kills=",g.enemies_downed-startkills)
		if not queued or entry not in ["ground","hidden"] or not walked or not contact or not isolated or g.wave!=wave+1 or g.night_hud!=hud:
			bad.append("F%d combat"%dest);break
	if bad.is_empty() and (not await ride(1) or g.player.position.distance_to(Vector3(14.5,0,84))>.3 or hud!=g.night_hud):bad.append("return")
	print("UPPER_COMBAT ", "PASS" if bad.is_empty() else str(bad))
	quit(0 if bad.is_empty() else 1)
