extends SceneTree
## Real gameplay A/B capture PRUEBA (bloque3 Feel): same spot, pistol (A,
## baseline) vs sniper (B, profile) fired through main.fire() in district 1.
## Asserts per-weapon muzzle profile/light/scale/pitch actually applied.
## Non-headless (Xvfb): godot --path . --script res://tests/muzzle_feel_capture.gd -- <outdir>
var dir:="/tmp"
var frame_no:=0
var phase:="a"
func shot()->void:
	root.get_texture().get_image().save_png("%s/%s_%02d.png"%[dir,phase,frame_no])
	frame_no+=1
func _initialize()->void:
	root.size=Vector2i(1170,540)
	var out:=OS.get_cmdline_user_args()
	if out.size()>0: dir=out[0]
	call_deferred("run")
func run()->void:
	var title:Node=(load("res://menu/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene=title
	await process_frame
	title.play.pressed.emit()
	var g:Node=null
	for i in range(900):
		if is_instance_valid(current_scene) and current_scene.get("district")==1:
			g=current_scene; break
		await process_frame
	if not is_instance_valid(g):
		print("MUZZLE_FEEL FAIL launch"); quit(1); return
	for i in range(1200):
		if not g.intro_playing: break
		await process_frame
	Engine.time_scale=0.30 # stretch flash so GIF shows it; still real game
	for actor in g.wave_actors: # park horde behind camera so gun is visible
		if is_instance_valid(actor): actor.position=Vector3(-6,0,19)
	if is_instance_valid(g.enemy): g.enemy.position=Vector3(-6,0,19)
	g.player.position=Vector3(0,0,14.5)
	g.yaw=0.0; g.pitch=-0.10; g.move_camera()
	for i in 6:
		await process_frame
	# A: pistol baseline
	phase="a"; frame_no=0
	g.fire_cd=0.0; g.fire()
	var a_profile:Dictionary=g.muzzle_sprite.profile.duplicate()
	var a_light:float=g.light_flash.light_energy
	var a_scale:float=g.muzzle_sprite.scale.x
	var a_pitch:float=g.fire_sound.pitch_scale
	for i in 22:
		await process_frame; shot()
	# B: sniper via real shop buy (money set only to reach it in capture)
	g.money=200; g.refresh()
	var bought:bool=g.buy_upgrade("sniper")
	for i in 10:
		await process_frame
	for actor in g.wave_actors:
		if is_instance_valid(actor): actor.position=Vector3(-6,0,19)
	g.player.position=Vector3(0,0,14.5)
	g.yaw=0.0; g.pitch=-0.10; g.move_camera()
	phase="b"; frame_no=0
	g.fire_cd=0.0; g.fire()
	var b_profile:Dictionary=g.muzzle_sprite.profile.duplicate()
	var b_light:float=g.light_flash.light_energy
	var b_scale:float=g.muzzle_sprite.scale.x
	var b_pitch:float=g.rifle_sound.pitch_scale
	var b_vol:float=g.rifle_sound.volume_db
	for i in 26:
		await process_frame; shot()
	Engine.time_scale=1.0
	var ok:bool=bought \
		and a_profile.weapon=="pistol" and is_equal_approx(a_light,3.2) \
		and is_equal_approx(a_scale,1.0) and absf(a_pitch-0.985)<0.04 \
		and b_profile.weapon=="sniper" and is_equal_approx(b_light,6.0) \
		and is_equal_approx(b_scale,1.7) and absf(b_pitch-0.80)<0.02 \
		and b_vol>-5.3 and float(b_profile.kick_rad)>float(a_profile.kick_rad) \
		and float(b_profile.burst_s)>float(a_profile.burst_s)
	print("MUZZLE_FEEL A pistol light=",a_light," scale=",a_scale," pitch=",a_pitch,
		" B sniper light=",b_light," scale=",b_scale," pitch=",b_pitch," vol=",b_vol,
		" kick ",a_profile.kick_rad,"->",b_profile.kick_rad," bought=",bought)
	print("MUZZLE_FEEL RESULT ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
