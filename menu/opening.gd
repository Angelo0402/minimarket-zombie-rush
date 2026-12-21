extends Node3D

const DURATION:=3.3
var game
var age:=0.0
var gameplay_pose:=Transform3D.IDENTITY
var original_yaw:=0.0
var original_pitch:=0.0
var hero_position:=Vector3.ZERO
var facing:=Basis.IDENTITY

func begin(level:Node3D)->void:
	game=level
	original_yaw=game.yaw
	original_pitch=game.pitch
	hero_position=game.player.position
	facing=Basis(Vector3.UP,original_yaw)
	game.move_camera()
	gameplay_pose=game.camera.transform
	game.ui.hide()
	game.pause_panel.hide()
	game.pause_panel.set_process_input(false)
	if is_instance_valid(game.upgrade_kiosk):
		game.upgrade_kiosk.hide()
	game.reset_controls()
	apply_dolly(0.0)

func apply_dolly(u:float)->void:
	if u>=1.0:
		game.camera.transform=gameplay_pose
		return
	# A continuous low three-quarter-rear dolly rises and settles over the shoulder.
	var t:=smoothstep(0.0,1.0,u)
	var p0:=hero_position+facing*Vector3(-1.60,1.56,4.40)
	var p1:=hero_position+facing*Vector3(-1.05,1.48,3.22)
	var p2:=hero_position+facing*Vector3(0.56,2.46,2.66)
	var p3:=gameplay_pose.origin
	var pos:=p0.lerp(p1,t).lerp(p1.lerp(p2,t),t).lerp(p1.lerp(p2,t).lerp(p2.lerp(p3,t),t),t)
	game.camera.position=pos
	var broad_focus:=hero_position+facing*Vector3(0.0,1.22,-2.65)
	game.camera.look_at(broad_focus,Vector3.UP)
	var handoff:=smoothstep(0.58,1.0,u)
	game.camera.basis=game.camera.basis.slerp(gameplay_pose.basis,handoff).orthonormalized()

func _process(dt:float)->void:
	if not is_instance_valid(game):
		return
	age+=dt
	apply_dolly(clampf(age/DURATION,0.0,1.0))
	var glance:=0.30*smoothstep(0.26,0.78,age)-0.64*smoothstep(0.93,1.69,age)+0.34*smoothstep(1.90,2.72,age)
	game.player.rotation.y=original_yaw+glance
	# Animate the real starting wave rather than hiding and replacing it at the cut.
	for actor in game.wave_actors:
		if actor.has_meta(&"d1_ground_elapsed"):
			continue # The ground entry starts when the player can act.
		var toward:Vector3=hero_position-actor.position
		toward.y=0.0
		var walk:=toward.length()>2.75
		if walk:
			actor.position=game.constrain_move(actor.position,actor.position+toward.normalized()*dt*0.80)
		actor.rotation.y=atan2(toward.x,toward.z)
		game.ZombieMotion.animate(actor,actor.get_meta("kind","walker"),0.80 if walk else 0.0,-1,0,dt)
	if age>=DURATION:
		finish()

func finish()->void:
	game.yaw=original_yaw
	game.pitch=original_pitch
	game.intro_playing=false
	game.reset_controls()
	game.apply_camera_projection()
	game.move_camera()
	game.ui.show()
	game.pause_panel.show()
	game.pause_panel.set_process_input(true)
	if is_instance_valid(game.upgrade_kiosk):
		game.upgrade_kiosk.show()
	game.refresh()
	queue_free()
