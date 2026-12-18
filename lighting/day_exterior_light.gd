extends Node3D
## An explicitly opted-in day chapter owns one fixed daylight look.
## Night campaign scenes keep their own WorldEnvironment, even at old zone seams.
const SKY=preload("res://lighting/day_exterior_sky.gdshader")
const SUN_DIRECTION:=Vector3(0.67,0.48,0.38)
const SUN_ENERGY:=0.94
const AMBIENT_ENERGY:=0.67

var world:WorldEnvironment
var original:Environment
var daylight:Environment
var sun:DirectionalLight3D

static func install(g:Node3D,env:WorldEnvironment,standalone_day:bool=false)->Node3D:
	if not standalone_day or not is_instance_valid(g) or not is_instance_valid(env) or env.environment==null:
		return null
	var existing:=g.get_node_or_null("DayExteriorLight")
	if existing!=null:
		return existing
	var instance:Node3D=load("res://lighting/day_exterior_light.gd").new()
	instance.name="DayExteriorLight"
	g.add_child(instance)
	instance.configure(env)
	return instance

func configure(env:WorldEnvironment)->void:
	world=env
	original=world.environment
	daylight=_make_daylight(original)
	world.environment=daylight
	sun=DirectionalLight3D.new()
	sun.name="ExteriorDaySun"
	sun.light_size=0.0
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=36.0
	sun.directional_shadow_fade_start=0.8
	sun.shadow_bias=0.22
	sun.shadow_normal_bias=2.1
	sun.light_color=Color("#fff0cf")
	sun.light_energy=SUN_ENERGY
	sun.shadow_enabled=true
	add_child(sun)
	sun.look_at_from_position(Vector3.ZERO,-SUN_DIRECTION.normalized(),Vector3.UP)

func uninstall()->void:
	# Chapter return needs the original environment on the same frame. Detach
	# before queue_free so an immediate re-entry cannot reuse an exiting light.
	_restore_original()
	if is_instance_valid(sun):
		sun.hide()
	var host:=get_parent()
	if host!=null:
		host.remove_child(self)
	queue_free()

func _exit_tree()->void:
	_restore_original()

func _restore_original()->void:
	# Do not clobber a later owner that intentionally replaced our environment.
	if is_instance_valid(world) and world.environment==daylight and original!=null:
		world.environment=original

static func _make_daylight(previous:Environment)->Environment:
	var e:=previous.duplicate(false) as Environment
	var sky:=Sky.new()
	var surface:=ShaderMaterial.new()
	surface.shader=SKY
	surface.set_shader_parameter("gas_day",0.58)
	surface.set_shader_parameter("horizon",Color("#e4e9e8"))
	surface.set_shader_parameter("upper",Color("#6a9ec6"))
	surface.set_shader_parameter("cloud_ink",Color("#fcf2df"))
	surface.set_shader_parameter("sun_at",SUN_DIRECTION)
	sky.sky_material=surface
	sky.radiance_size=Sky.RADIANCE_SIZE_32
	sky.process_mode=Sky.PROCESS_MODE_QUALITY
	e.background_mode=Environment.BG_SKY
	e.sky=sky
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("#d4e2f5")
	e.ambient_light_energy=AMBIENT_ENERGY
	e.fog_enabled=true
	e.fog_light_color=Color("#d5e0e6")
	e.fog_density=0.0046
	e.fog_sky_affect=0.0
	return e
