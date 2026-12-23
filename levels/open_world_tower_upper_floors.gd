extends RefCounted
## Isolated destination visuals only: no new level root, physics or sky. Lighting inherits destination visibility.
const Landing := preload("res://levels/open_world_tower_landing.gd")
const Tile := preload("res://lighting/tower_upper_practical_wet.gdshader")
const ORIGIN := Vector3(59.5,0,84.5)
# Upper rooms have their own 9×21 footprint independently of Arcade expansion.
const WALLS:Array[AABB]=[
	AABB(Vector3(54.96,0,74),Vector3(.12,3.2,21)),
	AABB(Vector3(63.92,0,74),Vector3(.12,3.2,21)),
	AABB(Vector3(55,0,73.96),Vector3(9,3.2,.12)),
	AABB(Vector3(55,0,94.92),Vector3(9,3.2,.12))
]
const PALETTE := ["#353b46","#5a6573","#252e3b","#84919a","#73cbd6","#e5a063"]

static func solids(floor_id:int)->Array[AABB]:
	var walls:Array[AABB]=[]
	if floor_id not in [3,4,5]:return walls
	for original:AABB in WALLS:
		var wall:=original
		if floor_id==5:wall.size.y=.95
		walls.append(wall)
	if floor_id==5:
		walls.append(AABB(Vector3(54.91,.95,82.6),Vector3(.30,1.83,2.8)))
	return walls

static func valid(p:Vector3,floor_id:int)->bool:
	return floor_id in [3,4,5] and p.is_finite() and p.x>=55.45 and p.x<=63.55 and p.z>=74.45 and p.z<=94.55

static func constrain(old:Vector3,target:Vector3,floor_id:int)->Vector3:
	if floor_id not in [3,4,5] or not target.is_finite():return old
	return Vector3(clampf(target.x,55.45,63.55),old.y,clampf(target.z,74.45,94.55))

static func build(g:Node3D,floor_id:int)->Node3D:
	if floor_id not in [3,4,5]:return null
	var root:=Node3D.new()
	root.name="TowerFloor%d"%floor_id
	root.position=ORIGIN
	root.visible=false
	g.add_child(root)
	var b:=[[],[],[],[],[],[]]
	var roof:=floor_id==5
	var h:=.95 if roof else 3.3
	# Actual emissive geometry: common elevator strip and east wall/parapet strip.
	var lamp_a:=Vector3(-4.28,2.63,-.5)
	var lamp_b:=Vector3(4.4 if roof else 4.34,.72 if roof else 2.43,2.3)
	var tint_a:=Color(PALETTE[4])
	var tint_b:=Color(PALETTE[4 if floor_id==3 else 5])
	for index in 2:
		var lamp:=OmniLight3D.new()
		lamp.name="ElevatorPractical" if index==0 else "EastPractical"
		lamp.position=lamp_a+Vector3(.16,0,0) if index==0 else lamp_b-Vector3(.16,0,0)
		lamp.light_color=tint_a if index==0 else tint_b
		lamp.light_energy=.92 if index==0 else .83
		lamp.omni_range=4.8 if index==0 else 4.2
		lamp.shadow_enabled=false
		root.add_child(lamp)
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(9,.18,21)
	var surface:=ShaderMaterial.new()
	surface.shader=Tile
	surface.set_shader_parameter("origin",ORIGIN)
	surface.set_shader_parameter("source_a",lamp_a)
	surface.set_shader_parameter("source_b",lamp_b)
	surface.set_shader_parameter("tint_a",tint_a)
	surface.set_shader_parameter("tint_b",tint_b)
	surface.set_shader_parameter("half_widths",Vector2(.975,.13 if roof else .725))
	surface.set_shader_parameter("is_roof",roof)
	surface.set_shader_parameter("base_tone",Color("#42334e") if roof else Color("#474c55"))
	mesh.material=surface
	var deck:=MeshInstance3D.new()
	deck.name="RelayDeck" if roof else "ServiceDeck"
	deck.mesh=mesh
	deck.position.y=-.09
	root.add_child(deck)
	if not roof:
		Landing.add(b,1,0,3.37,0,9,.14,21)
	for s:float in [-1.,1.]:
		Landing.add(b,1,s*4.48,h*.5,0,.12,h,21)
		Landing.add(b,1,0,h*.5,s*10.48,9,h,.12)
		Landing.add(b,3,s*4.48,h,0,.16,.08,21)
		Landing.add(b,3,0,h,s*10.48,9,.08,.16)
		for i in 7:
			var z:float=-8.9+i*2.8
			if absf(z+.5)<1.6:continue
			if roof:
				Landing.add(b,5,s*4.4,.72,z,.03,.06,.26)
			else:
				Landing.add(b,2,s*4.39,1.63,z,.06,1.38,1.98)
				Landing.add(b,4 if floor_id==3 else 5,s*4.34,2.43,z,.045,.055,1.45)
	if roof:
		# Relay housings and skyline stay entirely beyond the playable parapet.
		Landing.add(b,2,0,1.97,-10.56,4.15,.85,.26)
		for x:float in [-1.6,1.6]:Landing.add(b,3,x,1.15,-10.59,.08,.9,.08)
		for x:float in [-3.,2.8]:
			Landing.add(b,2,x,.75,-11.6,2.25,1.5,1.1)
			Landing.add(b,3,x,1.54,-11.6,2.32,.10,1.16)
			Landing.add(b,1,x,2.95,-11.55,.09,2.8,.09)
			for y:float in [3.3,3.65,4.1]:
				Landing.add(b,3,x,y,-11.55,.85,.04,.07)
			Landing.add(b,5,x,4.42,-11.55,.10,.10,.10)
		for i in 9:
			var x:=float(i-4)*6.8
			var z:float=-32.-3.*(i%3)
			var height:=7.+float(i*5%9)
			Landing.add(b,2,x,height*.5-6,z,5.,height,4.)
			for j in 3:
				Landing.add(b,4 if i%2 else 5,x,height-7.-j*1.2,z+2.03,2.7,.09,.06)
	# Working elevator is at the same west-side panel as the Arcade.
	Landing.add(b,2,-4.58,1.36,-.5,.40,2.72,2.8)
	for z:float in [-.98,-.02]:
		Landing.add(b,3,-4.36,1.25,z,.08,2.5,.92)
	Landing.add(b,4,-4.28,2.63,-.5,.06,.12,1.95)
	for i in b.size():
		if b[i].is_empty():continue
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(PALETTE[i])
		if i>=4:
			m.emission_enabled=true
			m.emission=m.albedo_color
		var box:=BoxMesh.new()
		box.material=m
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=box
		mm.instance_count=b[i].size()
		for n in b[i].size():mm.set_instance_transform(n,b[i][n])
		var batch:=MultiMeshInstance3D.new()
		batch.multimesh=mm
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(batch)
	var sign:=Label3D.new()
	sign.text="ROOFTOP" if roof else "LEVEL 0%d"%floor_id
	sign.modulate=Color("#8ef4fa") if roof else Color("#d4dcdf")
	sign.font_size=72
	sign.pixel_size=.010
	sign.outline_size=3
	sign.position=Vector3(0,1.98,-10.38)
	root.add_child(sign)
	return root
