extends RefCounted
## Original toy-like emitter geometry for a fictional arcade pulse.
const TIP:=Vector3(0.0,0.042,-0.60)

static func build(g:Node3D,mount:Node3D)->void:
	var shell:Material=g.mat(Color("#263053"),0.52)
	var porcelain:Material=g.mat(Color("#f1e4c0"),0.62,0.05)
	var brass:Material=g.mat(Color("#e6ac58"),0.43,0.13,0.20)
	var ion:Material=g.arcade_glow(Color("#79fff0"))
	var emitter:=Node3D.new()
	emitter.name="PrismEmitter"
	mount.add_child(emitter)
	g.box(emitter,Vector3(0,0.035,0.04),Vector3(0.245,0.215,0.43),shell)
	var handle:MeshInstance3D=g.box(emitter,Vector3(0,-0.126,0.13),Vector3(0.145,0.245,0.17),porcelain)
	handle.rotation.x=-0.19
	g.box(emitter,Vector3(0,0.045,-0.18),Vector3(0.252,0.173,0.149),porcelain)
	for side in [-1.0,1.0]:
		var wing:MeshInstance3D=g.box(emitter,Vector3(side*0.124,0.105,-0.04),Vector3(0.052,0.065,0.30),brass)
		wing.rotation.y=side*0.15
		g.box(emitter,Vector3(side*0.133,0.062,0.074),Vector3(0.015,0.056,0.126),ion)
	_axial_disk(emitter,Vector3(0,0.042,-0.325),0.092,0.22,shell)
	for i in 3:
		_axial_disk(emitter,Vector3(0,0.042,-0.291-0.088*float(i)),0.126-0.012*float(i),0.038,brass if i==0 else ion)
	_axial_disk(emitter,Vector3(0,0.042,-0.535),0.107,0.082,porcelain)
	var core:=MeshInstance3D.new()
	core.name="PrismCore"
	var lens:=SphereMesh.new()
	lens.radius=0.062
	lens.height=0.124
	lens.radial_segments=8
	lens.rings=4
	core.mesh=lens
	core.scale=Vector3(1,1,0.52)
	core.position=Vector3(0,0.042,-0.567)
	core.material_override=ion
	emitter.add_child(core)

static func _axial_disk(parent:Node3D,p:Vector3,r:float,depth:float,mat:Material)->void:
	var node:=MeshInstance3D.new()
	var disk:=CylinderMesh.new()
	disk.radial_segments=10
	disk.rings=0
	disk.top_radius=r
	disk.bottom_radius=r
	disk.height=depth
	node.mesh=disk
	node.material_override=mat
	node.rotation.x=PI/2.0
	node.position=p
	parent.add_child(node)
