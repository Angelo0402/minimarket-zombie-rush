extends RefCounted
## Night District open world: city blocks, streets, minimarket, props, multi-level LOD.
## Reuses main.gd combat, camera, horde and collision (map_boxes). Does not replace campaign maps.

const Lod:=preload("res://levels/open_world_lod.gd")
const Stream:=preload("res://levels/open_world_stream.gd")
const GRID:=6
const BLOCK:=28.0
const STREET:=12.0
const SPAN:=BLOCK+STREET
const HALF:=GRID*SPAN*0.5
const MIN_X:=-HALF+1.4
const MAX_X:=HALF-1.4
const MIN_Z:=-HALF+1.4
const MAX_Z:=HALF-1.4
const STYLES:Array[String]=["brick","flats","warehouse","office"]
const STYLE_SIZE:Dictionary={
	"brick":Vector3(12.0,12.8,10.0),
	"flats":Vector3(11.0,16.0,12.0),
	"warehouse":Vector3(14.0,6.4,11.0),
	"office":Vector3(10.0,19.2,10.0),
	"minimarket":Vector3(16.0,4.6,11.0)
}

static var spawn_sites:Array[Vector3]=[]

static func build(game:Node3D, world:WorldEnvironment)->void:
	spawn_sites.clear()
	var root:=Node3D.new()
	root.name="OpenWorld"
	game.add_child(root)
	_ground(root)
	_moon(root)
	_minimarket(game,root)
	var chunks:Array[Dictionary]=[]
	for ix in range(GRID):
		for iz in range(GRID):
			chunks.append(_chunk(game,root,ix,iz))
	_street_props(game,root)
	_bounds_walls(game,root)
	var stream:Node3D=Stream.new()
	game.add_child(stream)
	stream.configure(game,chunks)
	if is_instance_valid(world) and world.environment!=null:
		world.environment.fog_enabled=true
		world.environment.fog_density=0.0065
	if is_instance_valid(game.camera):
		game.camera.far=480.0
	var vp:=game.get_viewport()
	if vp!=null:
		vp.use_occlusion_culling=true

static func tune_after_night(game:Node3D, env:WorldEnvironment)->void:
	if is_instance_valid(env) and env.environment!=null:
		env.environment.fog_density=0.0065
		env.environment.fog_light_color=Color("#101824")
	if is_instance_valid(game.camera):
		game.camera.far=480.0

static func constrain(game:Node3D, old:Vector3, target:Vector3)->Vector3:
	var out:=target
	out.x=clampf(out.x,MIN_X,MAX_X)
	out.z=clampf(out.z,MIN_Z,MAX_Z)
	out.y=0.0
	for body:AABB in game.map_boxes:
		var block:=body.grow(0.27)
		if not block.has_point(out+Vector3.UP*0.73):
			continue
		if not block.has_point(Vector3(old.x,0.73,out.z)):
			out.x=old.x
		elif not block.has_point(Vector3(out.x,0.73,old.z)):
			out.z=old.z
		else:
			out=old
	return out

static func street_points()->Array[Vector3]:
	if spawn_sites.is_empty():
		_fill_spawn_sites()
	return spawn_sites

static func spawn_position(game:Node3D)->Vector3:
	if spawn_sites.is_empty():
		_fill_spawn_sites()
	var origin:Vector3=game.player.position
	var best:=Vector3.INF
	var best_score:=INF
	for j in range(spawn_sites.size()):
		var site:Vector3=spawn_sites[(game.horde_spawned+j)%spawn_sites.size()]
		var dist:=site.distance_to(origin)
		if dist<10.0 or dist>48.0:
			continue
		if not game.horde_site_clear(site):
			continue
		var score:=absf(dist-22.0)
		if score<best_score:
			best_score=score
			best=site
	if best.is_finite():
		return best
	for site:Vector3 in spawn_sites:
		if game.horde_site_clear(site):
			return site
	return Vector3.INF

static func _fill_spawn_sites()->void:
	spawn_sites.clear()
	for ix in range(GRID+1):
		for iz in range(GRID+1):
			var x:=-HALF+float(ix)*SPAN
			var z:=-HALF+float(iz)*SPAN
			spawn_sites.append(Vector3(x,0.0,z))
			spawn_sites.append(Vector3(x+SPAN*0.5,0.0,z))
			spawn_sites.append(Vector3(x,0.0,z+SPAN*0.5))

static func _ground(root:Node3D)->void:
	var asphalt:=Lod.fallback_box(Vector3(HALF*2.0+8.0,0.12,HALF*2.0+8.0),Color("#2a3340"))
	asphalt.name="OpenWorldGround"
	asphalt.position=Vector3(0,-0.06,0)
	root.add_child(asphalt)
	var walk:=Lod.fallback_box(Vector3(HALF*2.0,0.04,HALF*2.0),Color("#343e4a"))
	walk.position=Vector3(0,-0.01,0)
	root.add_child(walk)
	for i in range(GRID+1):
		var p:=-HALF+float(i)*SPAN
		var road_x:=Lod.fallback_box(Vector3(STREET-1.2,0.03,HALF*2.0),Color("#1e2630"))
		road_x.position=Vector3(p,0.01,0)
		root.add_child(road_x)
		var road_z:=Lod.fallback_box(Vector3(HALF*2.0,0.03,STREET-1.2),Color("#1e2630"))
		road_z.position=Vector3(0,0.012,p)
		root.add_child(road_z)
		for k in range(-8,9):
			var dash:=Lod.fallback_box(Vector3(0.18,0.02,2.2),Color("#c9a15a"),0.08)
			dash.position=Vector3(p,0.03,float(k)*12.0)
			root.add_child(dash)
			var dash_z:=Lod.fallback_box(Vector3(2.2,0.02,0.18),Color("#c9a15a"),0.08)
			dash_z.position=Vector3(float(k)*12.0,0.03,p)
			root.add_child(dash_z)

static func _minimarket(game:Node3D, root:Node3D)->void:
	var shop:=Node3D.new()
	shop.name="Minimarket"
	shop.position=Vector3(0,0,-1.5)
	root.add_child(shop)
	_lod_prop(shop,"minimarket",Vector3.ZERO,0.0,true)
	_cover(game,Vector3(0,2.3,-1.5),Vector3(16.2,4.6,11.2))
	var label:=Label3D.new()
	label.text="MINIMARKET"
	label.font_size=64
	label.pixel_size=0.012
	label.modulate=Color("#ffcd72")
	label.position=Vector3(0,4.9,-7.2)
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(label)
	game.lamp(Vector3(0,3.4,-7.4),Color("#ffcd72"),2.4,10.0)

static func _chunk(game:Node3D, root:Node3D, ix:int, iz:int)->Dictionary:
	var cx:=-HALF+STREET+BLOCK*0.5+float(ix)*SPAN
	var cz:=-HALF+STREET+BLOCK*0.5+float(iz)*SPAN
	var chunk:=Node3D.new()
	chunk.name="Chunk_%d_%d"%[ix,iz]
	chunk.position=Vector3(cx,0,cz)
	root.add_child(chunk)
	var detail:=Node3D.new()
	detail.name="Detail"
	chunk.add_child(detail)
	var hlod:=Node3D.new()
	hlod.name="HLOD"
	chunk.add_child(hlod)
	var near_origin:=Vector2(cx,cz).length()<22.0
	if not near_origin:
		var style:String=STYLES[(ix*3+iz*5)%STYLES.size()]
		var yaw:=0.0 if (ix+iz)%2==0 else PI
		_building(game,detail,hlod,style,Vector3(-5.4,0,-4.6),yaw)
		_building(game,detail,hlod,STYLES[(ix+iz+1)%STYLES.size()],Vector3(6.1,0,5.2),yaw+PI)
		_occluder(chunk,Vector3(0,8,0),Vector3(BLOCK-2.0,16.0,BLOCK-2.0))
	else:
		_occluder(chunk,Vector3(0,3,0),Vector3(10,6,10))
	_hlod_block(hlod,cx,cz)
	return {"cx":cx,"cz":cz,"detail":detail,"hlod":hlod}

static func _building(game:Node3D, detail:Node3D, _hlod:Node3D, style:String, local:Vector3, yaw:float)->void:
	var holder:=Node3D.new()
	holder.position=local
	holder.rotation.y=yaw
	detail.add_child(holder)
	_lod_prop(holder,style,Vector3.ZERO,0.0,true)
	var size:Vector3=STYLE_SIZE[style]
	var origin:Vector3=detail.get_parent().position+local
	_cover(game,origin+Vector3(0,size.y*0.5,0),Vector3(size.x,size.y,size.z))

static func _lod_prop(parent:Node3D, stem:String, pos:Vector3, yaw:float, building:bool)->void:
	var size:Vector3=STYLE_SIZE.get(stem,Vector3(1.6,1.2,3.8))
	var color:=Color("#3c4650")
	var paths:=[
		"res://assets/open_world/%s_lod0.glb"%stem,
		"res://assets/open_world/%s_lod1.glb"%stem,
		"res://assets/open_world/%s_lod2.glb"%stem
	]
	var appliers:=[Lod.lod0,Lod.lod1,Lod.lod2]
	for i in range(3):
		var inst:Node3D=Lod.instance_mesh(paths[i])
		if inst==null:
			inst=Lod.fallback_box(size if building else Vector3(1.6,1.1,4.0),color)
			inst.position.y=(size.y if building else 1.1)*0.5
		inst.position+=pos
		inst.rotation.y=yaw
		parent.add_child(inst)
		appliers[i].call(inst)
	var impostor:=_impostor(size if building else Vector3(1.8,1.4,4.2),color)
	impostor.position=pos+Vector3(0,(size.y if building else 1.4)*0.5,0)
	parent.add_child(impostor)
	Lod.lod3(impostor)
	var mass:=Lod.fallback_box(size if building else Vector3(1.7,1.2,4.0),color.darkened(0.12))
	mass.position=pos+Vector3(0,(size.y if building else 1.2)*0.5,0)
	parent.add_child(mass)
	Lod.lod3(mass)

static func _moon(root:Node3D)->void:
	var moon:=DirectionalLight3D.new()
	moon.name="OpenWorldMoon"
	moon.light_color=Color("#9bb4d0")
	moon.light_energy=0.42
	moon.rotation_degrees=Vector3(-48.0,35.0,0.0)
	moon.shadow_enabled=false
	root.add_child(moon)

static func _impostor(size:Vector3, color:Color)->Node3D:
	var root:=Node3D.new()
	root.name="Impostor"
	var card:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(maxf(size.x,size.z), size.y)
	card.mesh=quad
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color.lightened(0.10)
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	card.material_override=mat
	card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(card)
	return root

static func _hlod_block(hlod:Node3D, cx:float, cz:float)->void:
	if Vector2(cx,cz).length()<22.0:
		return
	var mass:=Lod.fallback_box(Vector3(BLOCK-3.0,11.0,BLOCK-3.0),Color("#2b3540"))
	mass.position=Vector3(0,5.5,0)
	hlod.add_child(mass)
	Lod.hlod(mass)

static func _street_props(game:Node3D, root:Node3D)->void:
	_fill_spawn_sites()
	var rng:=RandomNumberGenerator.new()
	rng.seed=90421
	for ix in range(GRID+1):
		for iz in range(GRID+1):
			var x:=-HALF+float(ix)*SPAN
			var z:=-HALF+float(iz)*SPAN
			_lamp(root,Vector3(x+4.2,0,z+4.2))
			_lamp(root,Vector3(x-4.2,0,z-4.2))
			if rng.randf()>0.35:
				_car(game,root,Vector3(x+5.4,0,z+rng.randf_range(-8,8)),PI*0.5)
			if rng.randf()>0.45:
				_trash(root,Vector3(x-5.1,0,z+3.4))
			if iz<GRID:
				_fence(root,Vector3(x+STREET*0.5+1.2,0,z+SPAN*0.5),0.0)
	for i in range(18):
		game.lamp(Vector3(-HALF+12.0+float(i)*12.0,3.6,8.0),Color("#ffc874"),1.15,11.0)

static func _lamp(root:Node3D, pos:Vector3)->void:
	var holder:=Node3D.new()
	holder.position=pos
	root.add_child(holder)
	_lod_prop(holder,"lamp",Vector3.ZERO,0.0,false)

static func _car(game:Node3D, root:Node3D, pos:Vector3, yaw:float)->void:
	if Vector2(pos.x,pos.z).length()<16.0:
		return
	var holder:=Node3D.new()
	holder.position=pos
	holder.rotation.y=yaw
	root.add_child(holder)
	_lod_prop(holder,"car",Vector3.ZERO,0.0,false)
	_cover(game,pos+Vector3(0,0.7,0),Vector3(2.0,1.4,4.3) if absf(yaw)<0.1 else Vector3(4.3,1.4,2.0))

static func _trash(root:Node3D, pos:Vector3)->void:
	var holder:=Node3D.new()
	holder.position=pos
	root.add_child(holder)
	var lod0:Node3D=Lod.instance_mesh("res://assets/open_world/trash_lod0.glb")
	if lod0==null:
		lod0=Lod.fallback_box(Vector3(0.64,0.82,0.64),Color("#3a4440"))
		lod0.position.y=0.41
	holder.add_child(lod0)
	Lod.lod0(lod0)
	var lod1:Node3D=Lod.instance_mesh("res://assets/open_world/trash_lod1.glb")
	if lod1==null:
		lod1=Lod.fallback_box(Vector3(0.6,0.8,0.6),Color("#3a4440"))
		lod1.position.y=0.4
	holder.add_child(lod1)
	Lod.apply_range(lod1,18.0,70.0,6.0)

static func _fence(root:Node3D, pos:Vector3, yaw:float)->void:
	var holder:=Node3D.new()
	holder.position=pos
	holder.rotation.y=yaw
	root.add_child(holder)
	var lod0:Node3D=Lod.instance_mesh("res://assets/open_world/fence_lod0.glb")
	if lod0==null:
		lod0=Lod.fallback_box(Vector3(2.4,1.3,0.08),Color("#596774"))
		lod0.position.y=0.65
	holder.add_child(lod0)
	Lod.lod0(lod0)
	var lod1:Node3D=Lod.instance_mesh("res://assets/open_world/fence_lod1.glb")
	if lod1==null:
		lod1=Lod.fallback_box(Vector3(2.4,1.2,0.07),Color("#4a5560"))
		lod1.position.y=0.6
	holder.add_child(lod1)
	Lod.apply_range(lod1,18.0,80.0,6.0)

static func _bounds_walls(game:Node3D, root:Node3D)->void:
	var h:=6.0
	_cover(game,Vector3(0,h*0.5,MIN_Z-1.2),Vector3(HALF*2.0+4.0,h,1.4))
	_cover(game,Vector3(0,h*0.5,MAX_Z+1.2),Vector3(HALF*2.0+4.0,h,1.4))
	_cover(game,Vector3(MIN_X-1.2,h*0.5,0),Vector3(1.4,h,HALF*2.0+4.0))
	_cover(game,Vector3(MAX_X+1.2,h*0.5,0),Vector3(1.4,h,HALF*2.0+4.0))
	for z in [MIN_Z-0.4, MAX_Z+0.4]:
		var wall:=Lod.fallback_box(Vector3(HALF*2.0,4.5,0.6),Color("#232a32"))
		wall.position=Vector3(0,2.25,z)
		root.add_child(wall)
		Lod.apply_range(wall,0.0,220.0,16.0)

static func _cover(game:Node3D, p:Vector3, d:Vector3)->void:
	game.map_boxes.append(AABB(p-d*0.5,d))

static func _occluder(parent:Node3D, pos:Vector3, size:Vector3)->void:
	var occ:=OccluderInstance3D.new()
	var box:=BoxOccluder3D.new()
	box.size=size
	occ.occluder=box
	occ.position=pos
	parent.add_child(occ)
