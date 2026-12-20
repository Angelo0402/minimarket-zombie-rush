extends RefCounted

const CABINET_FOOTPRINTS := &"neon_arcade_cabinet_footprints"

# Roofless arcade: each machine has one matching, solid core; cosmetic face
# and floor details never enter the movement/projectile/camera AABB registry.
static func build(g: Node3D, env: WorldEnvironment) -> void:
	env.environment.background_color=Color("#100e26")
	env.environment.ambient_light_color=Color("#a9a7dd")
	env.environment.ambient_light_energy=0.74
	var art:=Node3D.new()
	art.name="NeonArcadeVisuals"
	g.add_child(art)
	var footprints:Array[Rect2]=[]
	g.set_meta(CABINET_FOOTPRINTS,footprints)
	var floor_a:Material=g.mat(Color("#29243f"),0.58)
	var floor_b:Material=g.mat(Color("#353450"),0.62)
	var aisle:Material=g.mat(Color("#342049"),0.57)
	var case_dark:Material=g.mat(Color("#1a2035"),0.67)
	var wall:Material=g.mat(Color("#201d3c"),0.77)
	var rail:Material=g.mat(Color("#36345b"),0.58)
	var glass:Material=g.mat(Color("#141a29"),0.44)
	var cyan:Material=g.arcade_glow(Color("#64f5ef"))
	var rose:Material=g.arcade_glow(Color("#ff79c7"))
	var gold:Material=g.arcade_glow(Color("#ffd87b"))
	var floor_cyan:Material=g.mat(Color("#377580"),0.67,0.16)
	var floor_rose:Material=g.mat(Color("#7c426f"),0.67,0.16)
	g.box(art,Vector3(0,-0.15,5.7),Vector3(15.7,0.27,27.9),floor_a)
	# Checkerboard tile instances share one mesh/material and draw call.
	var offsets:Array[Vector3]=[]
	for row in range(23):
		for col in range(13):
			if (row+col)%2==0:
				offsets.append(Vector3((col-6)*1.19,-0.022,-7.1+row*1.19))
	_stamp(art,offsets,Vector3(1.172,0.017,1.172),floor_b)
	g.box(art,Vector3(0,-0.009,5.85),Vector3(3.64,0.017,26.6),aisle)
	for s:float in [-1.,1.]:
		var tint:Material=(cyan if s<0 else rose)
		var motif:Material=(floor_cyan if s<0 else floor_rose)
		g.box(art,Vector3(1.82*s,0.004,5.85),Vector3(0.067,0.012,26.65),motif)
		var dashes:Array[Vector3]=[]
		for i in range(10):
			dashes.append(Vector3(2.0*s,0.009,-6.45+i*2.68))
		_stamp(art,dashes,Vector3(0.24,0.012,0.59),motif)
		g.box(g,Vector3(7.56*s,1.58,5.9),Vector3(0.46,3.16,27.05),wall)
		g.box(art,Vector3(7.29*s,2.78,5.9),Vector3(0.11,0.095,26.85),tint)
		g.box(art,Vector3(7.27*s,0.31,5.9),Vector3(0.15,0.14,26.5),rail)
		for j in range(7):
			var z:float=-6.4+j*3.86
			g.box(art,Vector3(7.28*s,1.6,z),Vector3(0.14,2.14,0.14),rail)
		# Positions leave 2.6 units at each flank and open crossovers.
		for i in range(4):
			_cabinet(g,art,Vector3(s*3.88,0,-3.55+i*3.30),s,i,case_dark,rail,glass,tint,gold)
		for z:float in [-3.5,6.7]:
			var glow:OmniLight3D=g.lamp(Vector3(5.2*s,2.65,z),Color("#6ce0fd") if s<0 else Color("#f47cb7"),1.35,8.15)
			glow.shadow_enabled=false
	# No rear wall over the center spawn camera; side quadrants frame entry.
	for s:float in [-1.,1.]:
		g.box(g,Vector3(5.32*s,1.16,19.55),Vector3(3.81,2.32,0.36),wall)
		g.box(art,Vector3(5.32*s,2.32,19.33),Vector3(3.8,0.09,0.15),cyan if s<0 else rose)
	# Open center under the sign keeps normal district gate approach clear.
	for s:float in [-1.,1.]:
		g.box(g,Vector3(4.38*s,1.58,-7.56),Vector3(5.72,3.16,0.43),wall)
		g.box(art,Vector3(4.43*s,2.75,-7.31),Vector3(5.57,0.10,0.12),cyan if s<0 else rose)
		for j in range(3):
			g.box(art,Vector3((4.3+0.36*(j-1))*s,1.56+abs(j-1)*0.18,-7.30),Vector3(0.29,0.10,0.12),cyan if s<0 else rose)
	g.box(art,Vector3(0,3.24,-7.49),Vector3(4.8,0.62,0.30),case_dark)
	var title:=Label3D.new()
	title.text="NEON ARCADE"
	title.pixel_size=0.012
	title.font_size=57
	title.outline_size=7
	title.modulate=Color("#b5f8ff")
	title.position=Vector3(0,3.27,-7.30)
	art.add_child(title)
	preload("res://levels/interior_arcade_detail.gd").apply(art)

static func _cabinet(g: Node3D, art: Node3D, p: Vector3, s:float, i:int, case_dark:Material, rail:Material, glass:Material, tint:Material, gold:Material) -> void:
	var size:=Vector3(0.97,1.20,1.09)
	g.box(g,p+Vector3(0,0.60,0),size,case_dark)
	var half:=Vector2(size.x,size.z)*0.5
	var footprints:Array[Rect2]=g.get_meta(CABINET_FOOTPRINTS)
	footprints.append(Rect2(Vector2(p.x,p.z)-half,half*2.0).grow(0.30))
	g.box(g,p+Vector3(0.11*s,1.53,0),Vector3(0.73,0.70,1.09),case_dark)
	g.box(art,p+Vector3(-0.267*s,1.52,0),Vector3(0.038,0.46,0.86),rail)
	g.box(art,p+Vector3(-0.292*s,1.52,0),Vector3(0.024,0.37,0.73),glass)
	g.box(art,p+Vector3(-0.293*s,1.81,0),Vector3(0.036,0.088,0.86),tint)
	for n in range(3):
		g.box(art,p+Vector3(-0.310*s,1.51+0.065*float((i+n)%3-1),float(n-1)*0.16),Vector3(0.011,0.060,0.087),gold if n==1 else tint)
	g.box(art,p+Vector3(-0.35*s,1.19,0),Vector3(0.24,0.061,1.01),rail)
	g.box(art,p+Vector3(-0.393*s,1.23,0.21),Vector3(0.073,0.052,0.073),gold)
	g.box(art,p+Vector3(0,0.37,0.549),Vector3(0.73,0.045,0.014),tint)
	g.box(art,p+Vector3(0,1.67,0.549),Vector3(0.41,0.12,0.017),tint)
	g.box(art,p+Vector3(0,1.885,0),Vector3(0.70,0.019,0.087),tint)

static func _stamp(root:Node3D, positions:Array[Vector3], size:Vector3, material:Material)->void:
	var mesh:=BoxMesh.new()
	mesh.size=size
	mesh.material=material
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=mesh
	batch.instance_count=positions.size()
	for i in positions.size():
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,positions[i]))
	var instance:=MultiMeshInstance3D.new()
	instance.multimesh=batch
	root.add_child(instance)

# Main map_boxes are used by aiming, camera and spawn; player/AI use the
# same solid cabinet base footprints through the district movement hook.
static func constrain_move(g:Node3D, old:Vector3, target:Vector3)->Vector3:
	var p:=Vector2(target.x,target.z)
	for rect:Rect2 in g.get_meta(CABINET_FOOTPRINTS,[]):
		if not rect.has_point(p):
			continue
		if not rect.has_point(Vector2(old.x,target.z)):
			return Vector3(old.x,target.y,target.z)
		if not rect.has_point(Vector2(target.x,old.z)):
			return Vector3(target.x,target.y,old.z)
		return old
	return target
