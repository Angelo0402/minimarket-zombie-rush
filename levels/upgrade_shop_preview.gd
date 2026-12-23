extends SubViewportContainer
## Isolated live model inspection. One shared approved pack model per selection;
## no world callbacks, collisions, ammo, or lights that affect the street.
const Models:=preload("res://levels/arsenal_models.gd")
var viewport:=SubViewport.new()
var mount:=Node3D.new()
var camera:=Camera3D.new()

func setup()->void:
	name="WeaponPreview"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	custom_minimum_size=Vector2(368,150)
	stretch=true
	add_child(viewport)
	viewport.disable_3d=false
	viewport.world_3d=World3D.new()
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	viewport.gui_disable_input=true
	var backdrop:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#12232f")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#d8e7ff")
	env.ambient_light_energy=0.98
	backdrop.environment=env
	viewport.add_child(backdrop)
	var lamp:=DirectionalLight3D.new()
	lamp.rotation_degrees=Vector3(-48,-32,-18)
	lamp.light_energy=1.35
	lamp.shadow_enabled=false
	viewport.add_child(lamp)
	mount.name="InspectionMount"
	viewport.add_child(mount)
	viewport.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.current=true

func clear_model()->void:
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	for child in mount.get_children():
		mount.remove_child(child)
		child.queue_free()
	hide()

func display(host:Node3D,key:String)->void:
	clear_model()
	if not Models.is_pack(key): return
	Models.build(host,mount,key)
	var first:=true
	var bounds:=AABB()
	for child in mount.find_children("*","MeshInstance3D",true,false):
		var node:=child as MeshInstance3D
		var part:AABB=node.global_transform*node.get_aabb()
		bounds=part if first else bounds.merge(part)
		first=false
	if first:return
	var center:=bounds.get_center()
	camera.size=maxf(.27,maxf(bounds.size.y*1.7,bounds.size.z*.67))
	camera.position=center+Vector3(1.85,.57,-.42)
	camera.look_at(center,Vector3.UP)
	show()
	viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
