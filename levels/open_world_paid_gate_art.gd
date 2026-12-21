extends RefCounted
## Original side-alley shutter. Center is the threshold at ground height; +X faces street.
## Hide or raise returned panel to clear the full aperture; frame remains fixed.
static func build(game:Node3D, center:Vector3)->Node3D:
	var box:=BoxMesh.new()
	var metal:=StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo=true
	metal.metallic=.30
	metal.roughness=.70
	box.material=metal
	var frame:=Node3D.new()
	frame.name="NorthServiceShutterFrame"
	frame.position=center
	game.add_child(frame)
	var rim:=Color("#474655")
	var frame_parts:Array=[]
	for side in [-1.,1.]:
		frame_parts.append([Vector3(0,1.125,side*1.285),Vector3(.17,2.25,.07),rim])
	frame_parts.append([Vector3(0,2.365,0),Vector3(.29,.23,2.67),Color("#383b48")])
	# Recessed receipt plate; its muted amber bezel is painted, not a live lamp.
	frame_parts.append([Vector3(.10,1.04,1.31),Vector3(.05,.18,.12),Color("#363940")])
	frame_parts.append([Vector3(.129,1.055,1.31),Vector3(.012,.034,.074),Color("#bc8844")])
	# Closed back of the service bay and shallow shelving along its south flank.
	var back_x:float=-15.35-center.x
	frame_parts.append([Vector3(back_x,1.15,0),Vector3(.10,2.30,2.50),Color("#59483e")])
	for shelf_y in [.69,1.36]:
		frame_parts.append([Vector3(back_x+.70,shelf_y,-1.14),Vector3(1.15,.06,.18),rim])
		for j in 3:
			frame_parts.append([Vector3(back_x+.31+.31*j,shelf_y+.12,-1.15),Vector3(.23,.19,.13),Color("#967850") if j%2==0 else Color("#58716b")])
	_batch(frame,box,frame_parts)
	var panel:=Node3D.new()
	panel.name="NorthServiceShutterPanel"
	frame.add_child(panel)
	var pieces:Array=[[Vector3(0,1.125,0),Vector3(.075,2.25,2.50),Color("#52616b")]]
	for row in 12:
		pieces.append([Vector3(0,.12+.175*row,0),Vector3(.094,.025,2.49),Color("#68767a")])
	pieces.append([Vector3(0,.041,0),Vector3(.11,.082,2.50),Color("#353b43")])
	_batch(panel,box,pieces)
	return panel

static func _batch(parent:Node3D, box:BoxMesh, pieces:Array)->void:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=box
	mm.instance_count=pieces.size()
	for i in pieces.size():
		var p:Array=pieces[i]
		mm.set_instance_transform(i,Transform3D(Basis.from_scale(p[1]),p[0]))
		mm.set_instance_color(i,p[2])
	var view:=MultiMeshInstance3D.new()
	view.multimesh=mm
	view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(view)
