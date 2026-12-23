extends SceneTree
## Real Title→Play, native kill and delayed death callback; no manually spawned
## stain/coin. F2 and F3 intentionally reuse world-space coordinates.
var g
var errors:Array[String]=[]
func _initialize():run.call_deferred()
func ck(v:bool,why:String):
	if not v:errors.append(why)
func ride(dest:int)->bool:
	if not g.tower_lift.request_floor(dest):return false
	for i in 180:
		await process_frame
		if not g.tower_lift.riding:return g.tower_floor_id()==dest
	return false
func run():
	change_scene_to_file("res://menu/title.tscn");await scene_changed
	current_scene.play.pressed.emit();await scene_changed
	g=current_scene
	for i in 1200:
		if not g.intro_playing and not g.wave_actors.is_empty():break
		await process_frame
	var hud=g.night_hud
	g.player.position=Vector3(14.5,0,84)
	if not await ride(2):print("BLOOD_SECTOR no Arcade");quit(1);return
	var target:Node3D
	for i in 420:
		for a in g.wave_actors:
			if g.tower_actor_active(a) and a.get_meta("kind")=="walker" and not a.has_meta(g.GroundEmergence.ACTIVE) and g.tower_floor_valid(a.position):
				target=a
				break
		if is_instance_valid(target):break
		await process_frame
	if not is_instance_valid(target):print("BLOOD_SECTOR no target");quit(1);return
	var pos:=target.position
	var wallet:int=g.money
	var kills:int=g.enemies_downed
	var cash_nodes:Array=g.drops.duplicate()
	var old_marks:Array=g.blood_marks.duplicate()
	g.hit_wave_enemy(target,pos+Vector3.UP,999,Vector3.FORWARD,"pistol")
	g.hit_wave_enemy(target,pos+Vector3.UP,999,Vector3.FORWARD,"pistol")
	ck(g.money==wallet+10 and g.enemies_downed==kills+1 and not g.wave_actors.has(target),"not exactly one accepted kill")
	if not await ride(3):print("BLOOD_SECTOR no F3");quit(1);return
	for i in 40:await process_frame
	var newmarks:Array=g.blood_marks.filter(func(m):return not old_marks.has(m))
	if newmarks.size()!=1:print("BLOOD_SECTOR expected one real stain, found ",newmarks.size());quit(1);return
	var mark:Node3D=newmarks[0]
	ck(g.tower_floor_valid(pos) and mark.get_meta("tower_scene_floor",0)==2 and not mark.is_visible_in_tree() and not g.tower_local_active(mark),"F2 death leaked into overlapping F3")
	ck(Vector2(mark.global_position.x,mark.global_position.z).distance_to(Vector2(pos.x,pos.z))<.8,"stain detached from lethal impact")
	if not await ride(2):print("BLOOD_SECTOR no return");quit(1);return
	ck(is_instance_valid(mark) and g.blood_marks.has(mark) and mark.is_visible_in_tree() and g.tower_local_active(mark),"return lost exact F2 stain")
	ck(g.drops==cash_nodes and g.money==wallet+10 and g.enemies_downed==kills+1 and g.night_hud==hud,"coin, duplicate reward, kill or session leak")
	print("BLOOD_SECTOR 2→3→2 visible_on_return=",mark.is_visible_in_tree()," stains=",newmarks.size()," cash=",g.money-wallet," errors=",errors)
	quit(0 if errors.is_empty() else 1)
