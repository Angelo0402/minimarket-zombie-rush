extends RefCounted
## The Foreman uses the standard brute contact and recoil; only D1 roster, size
## and health differ. Rooftop controller/UI are intentionally not involved.
const ROUND := 11
const HP := 28
const SCALE := 1.78
const SPEED := 0.78
const TOKEN := "d1_boss"
const TOTAL := 13
const SITES:Array[Vector3]=[
	Vector3(4.4,0,19.25),Vector3(-4.4,0,19.25),Vector3(9.25,0,24.2),
	Vector3(10.45,0,30.85),Vector3(-9.8,0,24.2),Vector3(0,0,17.55)
]

static func add_round_reserve(district:int, wave_mode:bool, night_district:bool, wave:int, opener_count:int, reserve:Array[String]) -> void:
	if district!=1 or not wave_mode or night_district or wave!=ROUND or TOKEN in reserve:
		return
	while opener_count+reserve.size()<TOTAL-1:
		reserve.append("walker" if reserve.size()%3!=1 else "runner")
	reserve.insert(mini(1,reserve.size()),TOKEN)

static func spawn_site(game:Node3D) -> Vector3:
	var fallback:=Vector3.INF
	for point in SITES:
		if not game.horde_site_clear(point):
			continue
		var body:=AABB(point+Vector3(-0.88,0.15,-0.68),Vector3(1.76,3.35,1.36))
		var occupied:=false
		for wall:AABB in game.map_boxes:
			if wall.intersects(body):
				occupied=true
				break
		if occupied:
			continue
		for car:Dictionary in game.cars:
			var obstacle:AABB=car.volume
			if obstacle.intersects(body):
				occupied=true
				break
		if occupied:
			continue
		if game.spawn_unseen(point):
			return point
		if not fallback.is_finite():
			fallback=point
	return fallback

static func update_clearance(actor:Node3D) -> void:
	var armor := actor.get_node_or_null("CharacterSkeleton") as Skeleton3D
	if armor==null:
		return
	var z:=actor.position.z
	var overhang:=absf(z-33.48) if absf(actor.position.x-10.45)<1.65 else INF
	if absf(actor.position.x)<1.55:
		overhang=minf(overhang,absf(z-9.03))
	# Compress the visual only while ducking under a real lintel. Collision and
	# swing remain on the authoritative actor. The matching ray height narrows.
	armor.scale.y=lerpf(0.73,1.0,smoothstep(0.40,1.15,overhang))
	actor.set_meta(&"d1_boss_height",armor.scale.y)
