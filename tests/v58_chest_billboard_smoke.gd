extends SceneTree
## Real shoulder / overhead cameras and real button events. The controlled
## fixture sets viewing positions only; the chest grants and saves actual loot.
var g:Node3D
var chest:Node3D
var candidate:=true
var passed:=true
var out:=""
func _initialize()->void:
	run.call_deferred()
func flag(name:String, ok:bool)->void:
	print("V58 ",name," ",ok)
	passed=passed and ok
func tick(count:int)->void:
	for i in count:
		await process_frame
func shot(name:String)->void:
	if DisplayServer.get_name()=="headless" or out.is_empty():
		return
	await RenderingServer.frame_post_draw
	flag(name,root.get_texture().get_image().save_png(out.path_join(name+".png"))==OK)
func click(p:Vector2)->void:
	var motion:=InputEventMouseMotion.new()
	motion.position=p
	motion.global_position=p
	root.push_input(motion,true)
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=p
		e.global_position=p
		e.pressed=down
		e.button_index=MOUSE_BUTTON_LEFT
		root.push_input(e,true)
func align_shoulder(position:Vector3)->void:
	g.set_camera_mode(false)
	g.player.position=position
	g.yaw=0.0
	g.pitch=0.0
	g.move_camera()
	var delta:Vector3=chest.focus.global_position-g.camera.global_position
	g.pitch=clampf((g.SHOULDER_LOOK_DOWN+10.0*delta.y/maxf(0.01,-delta.z))/11.0,-0.27,0.26)
	g.move_camera()
	chest._process(0.0)
func projected_width()->float:
	var c:Camera3D=g.camera
	var f:Label3D=chest.focus
	var font:Font=f.font if f.font!=null else ThemeDB.fallback_font
	var length:=0.0
	for line:String in f.text.split("\n"):
		length=maxf(length,font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,f.font_size).x+2.0*f.outline_size)
	var at:=f.global_position
	return length*f.pixel_size*c.unproject_position(at).distance_to(c.unproject_position(at+c.global_basis.x.normalized()))
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		out=args[0]
	if args.size()>1:
		candidate=args[1]!="baseline"
	if DisplayServer.get_name()=="headless":
		root.size=Vector2i(1560,878)
	seed(58101)
	# Select the ordinary common-rifle checkpoint outcome, not an artificial reward.
	set_meta("run_checkpoint",{"district":9,"rarity":"Common","reward":"rifle","claimed":false})
	change_scene_to_file("res://levels/night_district.tscn")
	await scene_changed
	g=current_scene
	g.set_process(false)
	await tick(3)
	chest=g.chest
	if not is_instance_valid(chest):
		flag("checkpoint created",false)
		quit(2)
		return
	var view:=root.get_visible_rect().size
	var aspect_scale:=clampf(view.x/maxf(1.0,view.y)/g.SHOULDER_REFERENCE_ASPECT,0.78,1.28)
	var lateral:float=g.SHOULDER_BOOM.x*aspect_scale
	var close_at:=chest.global_position+Vector3(-lateral,0,0.79)
	var far_at:=chest.global_position+Vector3(-lateral,0,7.4)
	align_shoulder(far_at)
	await tick(3)
	flag("distant chest visible, not interactive",chest.focus.visible and chest.focus.modulate.a>=.9 and not chest.near_button.visible)
	await shot("01_shoulder_distant")
	click(chest.near_button.get_global_rect().get_center())
	flag("far click cannot open",not chest.opened)
	align_shoulder(close_at)
	await tick(2)
	var p:Vector2=g.camera.unproject_position(chest.focus.global_position)
	var width:=projected_width()
	print("V58 near label width=",width," center=",p," aim=",root.get_visible_rect().get_center())
	flag("shoulder centered pose and valid range",p.distance_to(root.get_visible_rect().get_center())<24.0 and chest.near_button.visible)
	flag("near chest sizing / aim clearance" if candidate else "baseline large occlusion reproduced", (width<=209.0 and not chest.focus.visible) if candidate else (width>250 and chest.focus.visible))
	await shot("02_shoulder_near_closed")
	var before_ammo:int=g.ammo
	click(chest.near_button.get_global_rect().get_center())
	await tick(5)
	flag("real OPEN CHEST button",chest.opened and not chest.claimed and is_instance_valid(chest.loot) and chest.near_button.text=="TAKE RIFLE")
	align_shoulder(close_at)
	await tick(3)
	flag("reward text retained without crosshair cover",chest.focus.text=="COMMON RIFLE\nSTANDARD" and (not candidate or (projected_width()<=209.0 and not chest.focus.visible)))
	await shot("03_shoulder_near_loot")
	g.set_camera_mode(true)
	g.move_camera()
	await tick(4)
	flag("top-down loot and original scale restored",chest.focus.visible and is_equal_approx(chest.focus.pixel_size,0.007) and is_equal_approx(chest.focus.modulate.a,1.0) and chest.near_button.visible)
	await shot("04_overhead_near_loot")
	click(chest.near_button.get_global_rect().get_center())
	await tick(5)
	var save:Dictionary=get_meta("run_checkpoint")
	flag("real TAKE RIFLE, correct rarity and full checkpoint save",chest.claimed and g.chest_rewards.get("rifle","")=="Common" and g.using_rifle and g.rifle_ammo==g.rifle_capacity() and save.get("claimed",false) and save.get("rarity","")=="Common" and save.get("reward","")=="rifle")
	flag("no pistol shot or repeat prompt",g.pistol_ammo==before_ammo and not chest.near_button.visible)
	flag("top-down claimed label preserved",chest.focus.visible and chest.focus.text=="CHECKPOINT")
	quit(0 if passed else 1)
