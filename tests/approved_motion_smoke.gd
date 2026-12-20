extends SceneTree
const Motion=preload("res://zombie_motion.gd")
var g:Node

func _initialize()->void:
	call_deferred("run")

func run()->void:
	g=load("res://levels/boiler_tunnels.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	var walker:Node3D=g.wave_actors[0]
	var before_pos:=walker.position
	# GLB walker: own Skeleton3D inside the model, no CharacterSkeleton rig.
	var glb_sk:=walker.get_node("Body").find_child("Skeleton3D",true,false) as Skeleton3D
	var head_meshes:=glb_sk.get_bone_count() if glb_sk else 0
	var ok:=head_meshes>15 and bool(walker.get_meta("is_glb",false))
	g.hit_wave_enemy(walker,walker.position+Vector3(0,1.2,0),1,Vector3(0.8,0,0.6))
	ok=ok and int(walker.get_meta("hp"))==2 and walker.position==before_pos
	var stagger_before:=walker.get_node("Body").rotation.length() as float
	for _i in range(32):
		Motion.animate(walker,"walker",0.0,-1.0,0.0,1.0/30.0)
	var stagger_after:=walker.get_node("Body").rotation.length() as float
	ok=ok and stagger_before>0.2 and stagger_after<0.10
	var ammo:int=g.pistol_ammo
	var shots:int=g.shots_in_flight.size()
	g.fire()
	var muzzle_on:bool=g.muzzle_sprite.visible and is_equal_approx(g.light_flash.light_energy,3.2)
	ok=ok and muzzle_on and g.pistol_ammo==ammo-1 and g.shots_in_flight.size()==shots+1
	g.muzzle_sprite.tick(0.08)
	var expected_body_yaw:float=g.player.rotation.y
	g.player.position.x+=0.24
	g.muzzle_sprite.tick(0.019)
	ok=ok and g.muzzle_sprite.visible and absf(g.muzzle_sprite.global_rotation.y-expected_body_yaw)<0.001
	g.muzzle_sprite.tick(0.007)
	var flash_stopped:bool=not g.muzzle_sprite.visible and g.light_flash.light_energy>0.0
	g.muzzle_sprite.tick(0.048)
	var lamp_stopped:bool=is_zero_approx(g.light_flash.light_energy)
	g.muzzle_sprite.tick(0.082)
	var kick_stopped:bool=is_zero_approx(g.pistol_mesh.rotation.x)
	ok=ok and flash_stopped and lamp_stopped and kick_stopped
	print("APPROVED_MOTION ok=",ok," head_meshes=",head_meshes," pose_at_hit=",stagger_before," pose_after_recovery=",stagger_after," flash_stopped=",flash_stopped," lamp_stopped=",lamp_stopped," kick_stopped=",kick_stopped," ammo=",g.pistol_ammo)
	quit(0 if ok else 1)
