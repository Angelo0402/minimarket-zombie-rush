extends Node3D
## Local D1 daytime look. Swaps independent immutable resources only when
## crossing the neighborhood seams; thunks do no material uploads per frame.
const SKY=preload("res://lighting/day_exterior_sky.gdshader")
const GAS_Z=64.60
const CITY_Z=105.0
const DOWNTOWN_Z:=153.0
const SUN_GAS:=Vector3(0.620,0.260,0.740)
const SUN_DOWNTOWN:=Vector3(0.67,0.48,0.38)
const SUN_CITY:=Vector3(-0.38,0.84,0.38)

var level:Node3D
var world:WorldEnvironment
var original:Environment
var gas:Environment
var city:Environment
var downtown:Environment
var sun:DirectionalLight3D
var zone:=-1

static func install(g:Node3D, env:WorldEnvironment)->Node3D:
	if not is_instance_valid(g) or not is_instance_valid(env) or env.environment==null:
		return null
	if g.district!=1 or not g.wave_mode:
		return null
	var prev:=g.get_node_or_null("DayExteriorLight")
	if prev!=null:
		return prev
	var runtime:Node3D=load("res://lighting/day_exterior_light.gd").new()
	runtime.name="DayExteriorLight"
	g.add_child(runtime)
	runtime.configure(g,env)
	return runtime

func configure(g:Node3D, env:WorldEnvironment)->void:
	level=g
	world=env
	original=world.environment
	gas=make_environment(true)
	city=make_environment(false)
	downtown=make_downtown_environment()
	sun=DirectionalLight3D.new()
	sun.name="ExteriorDaySun"
	sun.light_size=0.0
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=36.0
	sun.directional_shadow_fade_start=0.8
	sun.shadow_bias=0.22
	sun.shadow_normal_bias=2.1
	sun.hide()
	add_child(sun)
	refresh()

func _process(_dt:float)->void:
	refresh()

func _exit_tree()->void:
	if is_instance_valid(world) and world.environment in [gas,city,downtown] and original!=null:
		world.environment=original

func make_environment(warm:bool)->Environment:
	var e:=original.duplicate(false) as Environment
	var sky:=Sky.new()
	var surface:=ShaderMaterial.new()
	surface.shader=SKY
	surface.set_shader_parameter("gas_day",1.0 if warm else 0.0)
	surface.set_shader_parameter("horizon",Color("#e9dfce") if warm else Color("#eaf2fb"))
	surface.set_shader_parameter("upper",Color("#589ad0") if warm else Color("#8daccd"))
	surface.set_shader_parameter("cloud_ink",Color("#fff3e0") if warm else Color("#f7f9ff"))
	surface.set_shader_parameter("sun_at",SUN_GAS if warm else SUN_CITY)
	sky.sky_material=surface
	sky.radiance_size=Sky.RADIANCE_SIZE_32
	sky.process_mode=Sky.PROCESS_MODE_QUALITY
	e.background_mode=Environment.BG_SKY
	e.sky=sky
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("#d4e4f6") if warm else Color("#e0eaff")
	e.ambient_light_energy=0.71 if warm else 0.90
	e.fog_enabled=true
	e.fog_light_color=Color("#d3e1ec") if warm else Color("#dde8f3")
	e.fog_density=0.003 if warm else 0.010
	e.fog_sky_affect=0.0
	return e

func make_downtown_environment()->Environment:
	var e:=make_environment(true)
	var m:=e.sky.sky_material as ShaderMaterial
	m.set_shader_parameter("gas_day",0.70)
	m.set_shader_parameter("horizon",Color("#e3edee"))
	m.set_shader_parameter("upper",Color("#68a0cc"))
	m.set_shader_parameter("cloud_ink",Color("#f6f1d8"))
	m.set_shader_parameter("sun_at",SUN_DOWNTOWN)
	e.ambient_light_color=Color("#c8d8ed")
	e.ambient_light_energy=0.77
	e.fog_density=0.0058
	return e

func refresh()->void:
	if not is_instance_valid(level) or not is_instance_valid(world) or not is_instance_valid(level.player):
		return
	var z:float=level.player.global_position.z
	var new_zone:=3 if z>=DOWNTOWN_Z else 2 if z>=CITY_Z else 1 if z>=GAS_Z else 0
	if new_zone==zone:
		return
	zone=new_zone
	if zone==0:
		world.environment=original
		sun.hide()
		return
	if zone==3:
		world.environment=downtown
		sun.look_at_from_position(Vector3.ZERO,-SUN_DOWNTOWN.normalized(),Vector3.UP)
		sun.light_color=Color("#ffebb5")
		sun.light_energy=1.20
		sun.shadow_enabled=true
		sun.show()
		return
	var warm:=zone==1
	world.environment=gas if warm else city
	sun.look_at_from_position(Vector3.ZERO,-(SUN_GAS if warm else SUN_CITY).normalized(),Vector3.UP)
	sun.light_color=Color("#ffe0ab") if warm else Color("#e8f0ff")
	sun.light_energy=1.35 if warm else 0.72
	sun.shadow_enabled=warm
	sun.show()
