extends Node3D
## Visual-only night atmosphere, intentionally independent of the combat and camera.
## Player-facing direction is world-space game yaw; no input or collision is changed.

const CONE:=preload("res://lighting/night_district_cone.gdshader")
const ACCENTS:=preload("res://lighting/night_district_accents.gdshader")
const RAIN:=preload("res://lighting/night_district_rain.gdshader")
const MAX_TORCH:=11.4
const ANGLES:=[-0.436332,-0.218166,0.0,0.218166,0.436332]
const RAIN_COUNT:=166

const FLARE_ORIGIN:=Vector3(-4.02,0.0,3.65)
const GREEN_ORIGIN:=Vector3(4.40,0.0,5.30)

var game:Node3D
var torch_anchor:Node3D
var torch:SpotLight3D
var cone_material:ShaderMaterial
var rain_material:ShaderMaterial
var warm_lights:Array[OmniLight3D]=[]
var fire_pieces:Array[Node3D]=[]
var fire_seeds:Array[float]=[]
var rain_clock:=0.0
var trace_cd:=0.0
var elapsed:=0.0

func configure(g:Node3D, env:WorldEnvironment)->void:
	game=g
	name="NightDistrictAtmosphere"
	if is_instance_valid(env) and env.environment!=null:
		var profile:=env.environment
		profile.background_mode=Environment.BG_COLOR
		profile.background_color=Color("#070d18")
		profile.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		profile.ambient_light_color=Color("#5f7fa8")
		profile.ambient_light_energy=0.34
		profile.fog_enabled=true
		profile.fog_light_color=Color("#0d1828")
		profile.fog_density=0.0085
		# HD night grade: filmic tonemap + gentle glow on practicals/neon,
		# no shadow maps (60fps Galaxy gate). Glow threshold keeps HUD clean.
		profile.tonemap_mode=Environment.TONE_MAPPER_ACES
		profile.tonemap_exposure=1.12
		profile.tonemap_white=1.0
		profile.glow_enabled=true
		profile.glow_intensity=0.55
		profile.glow_strength=0.85
		profile.glow_bloom=0.08
		profile.glow_blend_mode=Environment.GLOW_BLEND_MODE_SOFTLIGHT
		profile.adjustment_enabled=true
		profile.adjustment_brightness=1.03
		profile.adjustment_contrast=1.08
		profile.adjustment_saturation=1.14
	_build_torch()
	_build_rain()
	var anchors:Array[Vector3]=[Vector3(-6.2,0.0,7.9),Vector3(6.5,0.0,16.9)]
	var street:=load("res://levels/night_district_art.gd") as Script if ResourceLoader.exists("res://levels/night_district_art.gd") else null
	if street!=null and street.has_method("atmosphere_anchors"):
		anchors.assign(street.atmosphere_anchors())
	for i in mini(anchors.size(),2):
		_build_fire(anchors[i],float(i)*2.61)
	_build_reference_accents()
	_process(0.0)

func _build_torch()->void:
	torch_anchor=Node3D.new()
	torch_anchor.name="AimTorchVisuals"
	add_child(torch_anchor)
	var cone:=MeshInstance3D.new()
	var floor_mesh:=PlaneMesh.new()
	floor_mesh.size=Vector2(12.2,MAX_TORCH)
	cone.mesh=floor_mesh
	cone.position=Vector3(0.0,0.031,-MAX_TORCH*0.5)
	cone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cone_material=ShaderMaterial.new()
	cone_material.shader=CONE
	cone.material_override=cone_material
	torch_anchor.add_child(cone)
	torch=SpotLight3D.new()
	torch.position=Vector3(0.05,1.27,-0.26)
	torch.rotation_degrees.x=-18.0
	torch.light_color=Color("#b3daff")
	torch.light_energy=2.65
	torch.spot_range=MAX_TORCH
	torch.spot_angle=26.0
	torch.spot_attenuation=1.10
	torch.spot_angle_attenuation=1.10
	torch.light_specular=0.92
	torch.shadow_enabled=false
	torch_anchor.add_child(torch)

func _build_rain()->void:
	var ribbon:=QuadMesh.new()
	ribbon.size=Vector2(0.027,0.65)
	var set:=MultiMesh.new()
	set.transform_format=MultiMesh.TRANSFORM_3D
	set.use_custom_data=true
	set.mesh=ribbon
	set.instance_count=RAIN_COUNT
	set.custom_aabb=AABB(Vector3(-26.0,-0.4,-26.0),Vector3(52.0,11.0,65.0))
	var random:=RandomNumberGenerator.new()
	random.seed=904804
	var slant:=Basis.from_euler(Vector3(-0.58,0.22,-0.28))
	for i in RAIN_COUNT:
		var p:=Vector3(random.randf_range(-14.0,14.0),0.0,random.randf_range(-14.0,14.0))
		# The shader inversely rotates dynamic displacement into instance-local coordinates.
		set.set_instance_transform(i,Transform3D(slant,p))
		set.set_instance_custom_data(i,Color(random.randf(),random.randf(),random.randf_range(0.26,0.85),1.0))
	var display:=MultiMeshInstance3D.new()
	display.name="BoundedNightRain"
	display.multimesh=set
	display.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain_material=ShaderMaterial.new()
	rain_material.shader=RAIN
	display.material_override=rain_material
	add_child(display)

func _build_fire(anchor:Vector3,seed:float)->void:
	var pool:=OmniLight3D.new()
	pool.position=anchor+Vector3(0.0,0.74,0.0)
	pool.light_color=Color("#ff974c")
	pool.light_energy=3.35
	pool.omni_range=5.3
	pool.omni_attenuation=1.15
	pool.light_specular=1.0
	pool.shadow_enabled=false
	add_child(pool)
	warm_lights.append(pool)

	var ember_mat:=StandardMaterial3D.new()
	ember_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ember_mat.albedo_color=Color("#ff702e")
	var core_mat:=StandardMaterial3D.new()
	core_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.albedo_color=Color("#ffd177")
	var fire:=Node3D.new()
	fire.position=anchor
	fire.name="VoxelFire_%s"% warm_lights.size()
	add_child(fire)
	for i in 4:
		var piece:=MeshInstance3D.new()
		var mesh:=BoxMesh.new()
		mesh.size=Vector3(0.24+0.06*float(i%2),0.38,0.28)
		piece.mesh=mesh
		piece.material_override=core_mat if i==0 else ember_mat
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.position=Vector3((float(i)-1.40)*0.165,0.26+float(i%2)*0.10,(float(i%2)-0.50)*0.16)
		piece.rotation.y=seed+float(i)*0.51
		fire.add_child(piece)
		fire_pieces.append(piece)
		fire_seeds.append(seed+float(i)*1.30)

func _accent_material(color:Color, smoke:bool=false)->ShaderMaterial:
	var material:=ShaderMaterial.new()
	material.shader=ACCENTS
	material.set_shader_parameter("tint",color)
	material.set_shader_parameter("plume",smoke)
	return material

func _accent_mesh(parent:Node3D, label:String, mesh:Mesh, at:Vector3, material:Material)->MeshInstance3D:
	var display:=MeshInstance3D.new()
	display.name=label
	display.mesh=mesh
	display.position=at
	display.material_override=material
	display.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(display)
	return display

func _accent_pool(parent:Node3D, label:String, origin:Vector3, hue:Color, span:Vector2, energy:float)->void:
	var ground:=PlaneMesh.new()
	ground.size=span
	_accent_mesh(parent,label+"WetPool",ground,origin+Vector3.UP*0.023,_accent_material(hue))
	var rim:=OmniLight3D.new()
	rim.name=label+"Rim"
	rim.position=origin+Vector3.UP*0.52
	rim.light_color=Color(hue.r,hue.g,hue.b)
	rim.light_energy=energy
	rim.omni_range=5.1
	rim.omni_attenuation=1.42
	rim.shadow_enabled=false
	parent.add_child(rim)

func _build_reference_accents()->void:
	# Author this only inside Night District, outside collision/interaction systems.
	var group:=Node3D.new()
	group.name="StaticReferenceAccents"
	add_child(group)
	_accent_pool(group,"BusFlare",FLARE_ORIGIN,Color(1.0,0.15,0.083,0.50),Vector2(8.1,9.6),3.4)
	_accent_pool(group,"GreenPractical",GREEN_ORIGIN,Color(0.36,0.89,0.18,0.32),Vector2(7.4,9.2),2.2)
	var smoke:=QuadMesh.new()
	smoke.size=Vector2(5.45,4.75)
	var plume:=_accent_mesh(group,"FrozenSmoke",smoke,FLARE_ORIGIN+Vector3(-0.48,2.09,-1.17),_accent_material(Color(0.96,0.045,0.105,0.74),true))
	plume.rotation_degrees=Vector3(-38.0,28.0,-7.0)
	var cap:=StandardMaterial3D.new()
	cap.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	cap.albedo_color=Color("#ff7d69")
	var flare:=BoxMesh.new()
	flare.size=Vector3(0.34,0.095,0.18)
	var lamp:=_accent_mesh(group,"FlareSource",flare,FLARE_ORIGIN+Vector3.UP*0.085,cap)
	lamp.rotation.y=0.40

func _ray_limit(origin:Vector3,angle:float)->float:
	var forward:=Basis(Vector3.UP,angle)*Vector3.FORWARD
	var end:=origin+forward*MAX_TORCH
	var limit:=MAX_TORCH
	for volume:AABB in game.map_boxes:
		var hit:Variant=volume.intersects_segment(origin,end)
		if hit is Vector3:
			limit=minf(limit,origin.distance_to(hit as Vector3))
	return limit

func _process(delta:float)->void:
	if not is_instance_valid(game) or not is_instance_valid(game.player):
		return
	elapsed+=delta
	rain_clock=fmod(rain_clock+delta,10000.0)
	var at:Vector3=game.player.global_position
	torch_anchor.global_position=at
	var facing:float=game.yaw
	torch_anchor.rotation.y=facing
	trace_cd-=delta
	if trace_cd<=0.0:
		trace_cd=0.0833
		var limits:=PackedFloat32Array()
		for a:float in ANGLES:
			limits.append(_ray_limit(at+Vector3.UP*0.66,facing+a))
		cone_material.set_shader_parameter("edge_limits",Vector4(limits[4],limits[3],limits[1],limits[0]))
		cone_material.set_shader_parameter("center_limit",limits[2])
		torch.spot_range=clampf(maxf(limits[2],minf(limits[0],limits[4])*0.67)+0.64,1.0,MAX_TORCH)
	rain_material.set_shader_parameter("rain_clock",rain_clock)
	rain_material.set_shader_parameter("field_center",Vector2(at.x,at.z-2.7))
	for i in warm_lights.size():
		warm_lights[i].light_energy=3.05 + 0.23*sin(elapsed*4.7+float(i)*2.7)+0.14*sin(elapsed*8.2+float(i))
	for i in fire_pieces.size():
		var phase:=fire_seeds[i]
		fire_pieces[i].scale.y=1.02+0.31*sin(elapsed*6.1+phase)+0.11*sin(elapsed*11.0+phase)
		fire_pieces[i].rotation.z=0.10*sin(elapsed*4.2+phase)
