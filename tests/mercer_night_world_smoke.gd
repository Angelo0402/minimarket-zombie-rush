extends SceneTree

const Aisle = preload("res://levels/minimarket_aisle_detail.gd")
const Plaza = preload("res://levels/mercer_plaza_night_detail.gd")
const Skyline = preload("res://levels/mercer_north_skyline.gd")
const WetStreet = preload("res://lighting/street_wet_look.gd")
const DogRound = preload("res://levels/d1_dog_round.gd")

class StreetFixture extends Node3D:
	var night_district := false
	var dev_entry_built := false
	func mat(color:Color, roughness:float, glow:=0.0)->StandardMaterial3D:
		var material:=StandardMaterial3D.new()
		material.albedo_color=color
		material.roughness=roughness
		material.emission_enabled=glow>0.0
		material.emission=color
		return material

var failures:=0

func _initialize()->void:
	call_deferred("run")

func check(condition:bool, message:String)->void:
	if not condition:
		failures+=1
		push_error(message)

func run()->void:
	var street:=StreetFixture.new()
	root.add_child(street)
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	street.add_child(world)
	for i in 2:
		Aisle.build(street)
		Plaza.build(street)
		Skyline.build(street)
		WetStreet.apply(street,world)
	check(street.get_child_count()==5,"World dressing must install only once")
	check(street.find_children("*","CollisionObject3D",true,false).is_empty(),"Cosmetic layer introduced a collider")
	check(street.has_node("StreetWetLook/WetAsphaltHighlights"),"Missing projected wet surface")
	check(street.has_node("MinimarketAisleDetail/AisleGlassReflectionFragments"),"Missing refrigerator door highlights")
	check(street.has_node("MercerNorthSkyline/WindowAndLampGlints"),"Missing distant city layer")
	var env:=world.environment
	check(env.background_mode==Environment.BG_SKY and env.fog_enabled,"Missing world night profile")
	var baseline:=env.fog_density
	var tint:=env.fog_light_color
	var dogs:=DogRound.new()
	dogs.setup(street,env)
	for wave in [5,10,15]:
		var alarms_before:int=dogs.alarm_count
		dogs.begin(wave)
		dogs.begin(wave)
		check(dogs.alarm_count==alarms_before+1,"Alarm must play once per dog round")
		dogs.tick(0.8)
		check(env.fog_density>baseline,"Dog fog must cover the world environment")
		dogs.finish()
		dogs.tick(4.0)
		check(env.fog_density>baseline,"Fog cleared before five seconds")
		dogs.tick(1.0)
		check(is_equal_approx(env.fog_density,baseline) and env.fog_light_color.is_equal_approx(tint),"Fog failed to return to the night profile")
	dogs.alarm.stop()
	await create_timer(0.15).timeout
	street.free()
	print("Mercer night world: %d failures"%failures)
	quit(1 if failures else 0)
