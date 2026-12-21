extends SceneTree
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	create_timer(25).timeout.connect(func(): quit(2))
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	while g.intro_playing or not is_instance_valid(g.player):
		await physics_frame
	g.aim(Vector2(45,-30))
	var rig: Skeleton3D = g.player.get_node("CharacterSkeleton")
	var bone := rig.find_bone("Forearm_R")
	if bone < 0:
		push_error("missing right elbow"); quit(1); return
	var rest := rig.get_bone_pose_rotation(bone)
	g.stick = Vector2.UP
	for i in 8: await physics_frame
	var pos: Vector3 = g.player.global_position
	var ammo: int = g.pistol_ammo
	g.fire()
	var fx: Node3D = g.muzzle_sprite
	var visible_flash := fx.is_visible_in_tree()
	g.fire() # A second input during cooldown must not consume ammo.
	var peak := 0.0
	for i in 10:
		await physics_frame
		peak = maxf(peak, rest.angle_to(rig.get_bone_pose_rotation(bone)))
	var travel := pos.distance_to(g.player.global_position)
	g.stick = Vector2.ZERO
	for i in 50: await physics_frame
	var drift := rest.angle_to(rig.get_bone_pose_rotation(bone))
	var ok: bool = g.pistol_ammo == ammo-1 and visible_flash and not fx.is_visible_in_tree() and peak > .055 and drift < .025 and travel > .1
	print("HERO_SHOT_POSE peak=",peak," drift=",drift," travel=",travel," pass=",ok)
	quit(0 if ok else 1)
