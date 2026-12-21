extends RefCounted
## Original street-surplus receiver chest. No imported artwork or lettering.
## Box local +Z is front, hinge axis X. Caller owns roll audio and rarity light; this static spot illuminates the closed case.
const LID_OPEN_X := -1.20

static func build(g:Node3D,root:Node3D)->Dictionary:
	var shell:Material=g.mat(Color("#333b3e"),0.80,0.0,0.16)
	var edge:Material=g.mat(Color("#566160"),0.67,0.0,0.28)
	var liner:Material=g.mat(Color("#1e292e"),0.88)
	var oxidation:Material=g.mat(Color("#624b3d"),0.87)
	var brass:Material=g.mat(Color("#9e875f"),0.62,0.0,0.29)
	g.box(root,Vector3(0,0.104,0),Vector3(1.21,0.128,0.79),shell)
	# Open interior, not a tinted cube replacing a cavity.
	for side in [-1.0,1.0]:
		var s:=float(side)
		g.box(root,Vector3(s*.575,0.34,0),Vector3(.086,.47,.79),shell)
		g.box(root,Vector3(0,.34,s*.375),Vector3(1.09,.47,.068),shell)
		g.box(root,Vector3(s*.521,.304,0),Vector3(.031,.34,.69),liner)
		for corner in [-1.0,1.0]:
			var z:=float(corner)
			g.box(root,Vector3(s*.558,.078,z*.331),Vector3(.13,.145,.13),edge)
			g.box(root,Vector3(s*.584,.343,z*.329),Vector3(.094,.48,.10),edge)
		g.box(root,Vector3(s*.35,.55,.402),Vector3(.15,.11,.052),brass)
		g.box(root,Vector3(s*.35,.28,.413),Vector3(.105,.043,.026),oxidation)
	g.box(root,Vector3(0,.174,0),Vector3(1.04,.046,.67),liner)
	g.box(root,Vector3(0,.45,.419),Vector3(.23,.069,.035),edge)
	g.box(root,Vector3(0,.44,.446),Vector3(.098,.026,.035),brass)
	# Pressed heads replace the four square plugs in the same envelope.
	var fastener:=CylinderMesh.new()
	fastener.top_radius=.015
	fastener.bottom_radius=.020
	fastener.height=.020
	fastener.radial_segments=8
	fastener.rings=0
	var front_slots:Array[float]=[-.457,-.16,.16,.457]
	for i in front_slots.size():
		var rivet:=MeshInstance3D.new()
		rivet.name="CaseFastener%d"%i
		rivet.mesh=fastener
		rivet.material_override=edge if i%3!=0 else brass
		rivet.position=Vector3(front_slots[i],.194,.413)
		rivet.rotation.x=PI*.5
		rivet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(rivet)
	var rim_mat:=StandardMaterial3D.new()
	rim_mat.albedo_color=Color("#455351")
	rim_mat.roughness=0.70
	var strip:=g.box(root,Vector3(0,.573,.329),Vector3(1.03,.017,.025),rim_mat) as MeshInstance3D
	strip.name="RevealRim"
	strip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lid:=Node3D.new()
	lid.name="MysteryBoxHinge"
	lid.position=Vector3(0,.59,-.38)
	root.add_child(lid)
	g.box(lid,Vector3(0,.041,.38),Vector3(1.265,.102,.80),edge)
	g.box(lid,Vector3(0,.104,.38),Vector3(1.20,.07,.746),shell)
	for side in [-1.0,1.0]:
		var x:float=float(side)*.46
		# One rubbed strap and one darker oxidized strap, both on the lid.
		g.box(lid,Vector3(x,.152,.38),Vector3(.087,.045,.72),oxidation if side<0.0 else edge)
		g.box(lid,Vector3(x,-.018,.05),Vector3(.16,.071,.13),brass)
	g.box(lid,Vector3(0,.021,.38),Vector3(1.03,.027,.64),liner)
	var spot:=SpotLight3D.new()
	spot.name="CaseSpotlight"
	spot.position=Vector3(0,2.48,0.12)
	spot.rotation.x=-PI*0.5
	spot.spot_range=3.15
	spot.spot_angle=33.0
	spot.light_color=Color("#ffe2ad")
	spot.light_energy=1.55
	spot.shadow_enabled=false
	root.add_child(spot)
	return {"lid":lid,"rim":strip}

static func paint_rim(rim:MeshInstance3D,color:Color,energy:float)->void:
	if not is_instance_valid(rim):
		return
	var mat:=rim.material_override as StandardMaterial3D
	if mat==null and rim.mesh!=null:
		mat=rim.mesh.surface_get_material(0) as StandardMaterial3D
	if mat==null:
		return
	mat.albedo_color=color.darkened(.45)
	mat.emission_enabled=energy>0.0
	mat.emission=color
	mat.emission_energy_multiplier=maxf(0.0,energy)
