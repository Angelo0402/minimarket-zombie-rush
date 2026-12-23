extends RefCounted
## Original procedural dog visuals, +Z forward. No hitboxes or game state.
static var blob: SphereMesh
static var coat: ArrayMesh
static var muzzle: ArrayMesh
static var ember_mesh: ArrayMesh
static var materials: Dictionary = {}

static func build() -> Node3D:
	var dog := Node3D.new()
	dog.name = "FirehoundVisual"
	var chest := _pivot(dog,"Chest",Vector3(0,0.65,0))
	# Both contours are continuous cached meshes, leaving every driven pivot intact.
	if coat == null:
		coat = _contour([
			Vector4(-.59,-.065,.019,.023), Vector4(-.51,-.072,.127,.139),
			Vector4(-.37,-.061,.207,.178), Vector4(-.16,-.045,.228,.200),
			Vector4(.06,-.013,.250,.236), Vector4(.25,.005,.259,.254),
			Vector4(.40,.041,.208,.197), Vector4(.50,.103,.141,.126),
			Vector4(.55,.111,.012,.015)
		], "#51403a", "#302829")
	_mount(chest,"CharredCoat",coat)
	var head := _pivot(chest,"Head",Vector3(0,0.11,0.40))
	if muzzle == null:
		muzzle = _contour([
			Vector4(-.042,.047,.016,.028), Vector4(.030,.042,.119,.125),
			Vector4(.136,.031,.153,.154), Vector4(.230,.014,.130,.118),
			Vector4(.314,-.018,.103,.073), Vector4(.450,-.022,.086,.055),
			Vector4(.504,-.015,.071,.044), Vector4(.533,-.018,.013,.017)
		], "#635046", "#292123")
	_mount(head,"ScorchedMuzzle",muzzle)
	_piece(head,Vector3(0,-0.015,0.502),Vector3(0.148,0.072,0.077),"#211a1b")
	var jaw := _pivot(head,"Jaw",Vector3(0,-0.08,0.16))
	_piece(jaw,Vector3(0,-0.04,0.15),Vector3(0.22,0.10,0.32),"#623735")
	for side in [-1.0,1.0]:
		_piece(head,Vector3(side*0.097,0.091,0.274),Vector3(0.108,0.044,0.087),"#332522")
		var ear := _piece(head,Vector3(side*0.12,0.20,0.065),Vector3(0.10,0.27,0.10),"#413230")
		ear.rotation.z=side*-0.28
		_piece(head,Vector3(side*0.102,0.063,0.28),Vector3(0.034,0.013,0.021),"#bb522e",0.17)
		_piece(jaw,Vector3(side*0.087,0.013,0.251),Vector3(0.033,0.071,0.037),"#b8a182")
	for i in range(4):
		var side := -1.0 if i%2==0 else 1.0
		var front := i<2
		var raw := Vector3(side*(0.166 if front else 0.132),-0.075,0.25 if front else -0.37)
		var thigh := _pivot(chest,"Leg%d"%i,raw)
		var shin := _pivot(thigh,"Lower",Vector3(0,-0.242,0.025 if front else -0.055))
		_piece(thigh,Vector3(0,-0.091,0.003),Vector3(0.186,0.376,0.175),"#53433a")
		_piece(shin,Vector3(0,-0.106,0),Vector3(0.117,0.308,0.115),"#3b3030")
		var paw:=_pivot(shin,"Paw",Vector3(0,-0.248,0.025))
		_piece(paw,Vector3(0,0.004,0.033),Vector3(0.147,0.106,0.194),"#302627")
	var tail := _pivot(chest,"Tail",Vector3(0,0.00,-0.54))
	var taper := _piece(tail,Vector3(0,-0.07,-0.19),Vector3(0.115,0.11,0.50),"#372a2a")
	taper.rotation.x=-0.38
	# Local ember tongues share materials and never replace silhouette or light.
	var embers := _pivot(chest,"Embers",Vector3(0,0.177,0.086))
	if ember_mesh == null:
		ember_mesh = _contour([
			Vector4(-.55,0,.02,.02), Vector4(-.41,0,.47,.36),
			Vector4(-.11,0,.36,.26), Vector4(.30,.11,.19,.14),
			Vector4(.56,.32,.006,.007)
		], "#f7954b", "#873926", .53, true)
	for i in range(5):
		var flicker := _mount(embers,"CoalFlame%d"%i,ember_mesh)
		# Base intersects the charred contour; no visually detached capsules.
		flicker.position = Vector3(-.126+.061*i,.032+.011*(i%2),.037+.041*((i+2)%3))
		flicker.scale = Vector3(.035,.09+.026*(i%3),.046)
		flicker.rotation = Vector3(-.17,0,-.16+.07*i)
	return dog

static func animate(actor:Node3D,stride:float,attack:float,recoil:float,dt:float)->void:
	var dog := _visual(actor)
	if dog==null or dog.has_meta("defeat_visual"):
		return
	var chest := dog.get_node("Chest") as Node3D
	var head := chest.get_node("Head") as Node3D
	var jaw := head.get_node("Jaw") as Node3D
	var tail := chest.get_node("Tail") as Node3D
	# Movement is recognized by distance phase, not by walking in place.
	var gain := minf(1.0,9.0*maxf(0.0,dt))
	var position := actor.global_position
	var previous:Vector3=dog.get_meta("foot_previous",position)
	var traveled:=Vector2(position.x-previous.x,position.z-previous.z).length()
	dog.set_meta("foot_previous",position)
	var distance:=minf(traveled,.44) if traveled<1.0 and stride>0.0 else 0.0
	var requested := clampf(stride,0.0,1.0) if distance>0.0001 else 0.0
	# A client snapshot moves the real mirror at dt=0; the presentation
	# frame consumes that measured displacement once, never inventing feet travel.
	if bool(actor.get_meta(&"wave_visual_only",false)):
		var buffered:=float(dog.get_meta(&"foot_snapshot_distance",0.0))
		var carry:=float(dog.get_meta(&"foot_snapshot_hold",0.0))
		if traveled>=1.0 or stride<=0.0:
			buffered=0.0
			carry=0.0
		if dt<=0.0:
			buffered=minf(.44,buffered+distance)
			distance=0.0
		else:
			distance=minf(.44,buffered+distance)
			buffered=0.0
			carry=0.11 if distance>0.0001 else maxf(0.0,carry-dt)
		dog.set_meta(&"foot_snapshot_distance",buffered)
		dog.set_meta(&"foot_snapshot_hold",carry)
		requested=clampf(stride,0.0,1.0) if carry>0.0 and attack<0.0 else 0.0
	var move := lerpf(float(dog.get_meta("move",0.0)),requested,gain)
	dog.set_meta("move",move)
	var gait := fposmod(float(dog.get_meta("gait",0.0))+distance*TAU/1.24,TAU)
	dog.set_meta("gait",gait)
	var p:=clampf(attack,0.0,1.0)
	# Existing runner-derived host attack lands near .487. The visual merely
	# reads that phase: crouch, snap-through, then settle off the front paws.
	var anticipate:=smoothstep(0.0,.23,p)*(1.0-smoothstep(.26,.43,p))
	var bite:=smoothstep(.29,.48,p)*(1.0-smoothstep(.49,.82,p))
	var jaw_open:=smoothstep(.14,.36,p)*(1.0-smoothstep(.44,.57,p))
	var recover:=smoothstep(.57,.73,p)*(1.0-smoothstep(.73,1.0,p))
	var damp:=1.0-.70*maxf(anticipate,bite)
	chest.position.y=.60+.018*move*cos(gait*2.0)*damp-.080*anticipate+.039*bite-.039*recover
	chest.position.z=.18*bite-.094*anticipate-.13*recoil
	chest.rotation.x=.16*bite-.18*anticipate-.085*recover+.17*recoil
	chest.rotation.z=.105*recoil-.031*move*sin(gait)*damp
	head.rotation.x=.29*bite-.24*anticipate-.19*recoil
	jaw.rotation.x=.60*jaw_open+.098*bite
	tail.rotation.y=.31*sin(gait+.21)*move*damp
	
	for i in range(4):
		var leg:=chest.get_node("Leg%d"%i) as Node3D
		var lower:=leg.get_node("Lower") as Node3D
		var paw:=lower.get_node("Paw") as Node3D
		var phase:=gait+(PI if i in [1,2] else 0.0)
		var front:=i<2
		var reach:=sin(phase)*.205*move*damp
		var lift:=pow(maxf(0.0,cos(phase)),1.35)*.115*move*damp
		reach+=(.177 if front else -.09)*bite-(.073 if front else .022)*anticipate
		lift+=.034*bite if front else 0.0
		var xlen:=lower.position.length()
		var ylen:=paw.position.length()
		var hip:Vector3=chest.transform*leg.position
		var destination:=Vector3(hip.x,.054+lift,hip.z+reach)
		var relative:=chest.transform.affine_inverse()*destination-leg.position
		var axial:=Vector2(maxf(.19,-relative.y),relative.z)
		axial=axial.limit_length(xlen+ylen-.008)
		var hinge:=-acos(clampf((axial.length_squared()-xlen*xlen-ylen*ylen)/(2.0*xlen*ylen),-1.0,1.0))
		var aim:=-atan2(axial.y,axial.x)
		var upper:=aim-atan2(ylen*sin(hinge),xlen+ylen*cos(hinge))
		var rest_upper:=-atan2(lower.position.z,-lower.position.y)
		var rest_lower:=-atan2(paw.position.z,-paw.position.y)
		leg.rotation.x=upper-rest_upper
		lower.rotation.x=hinge+rest_upper-rest_lower
		paw.rotation.x=-chest.rotation.x-leg.rotation.x-lower.rotation.x
	var fire := chest.get_node("Embers") as Node3D
	var age := float(dog.get_meta("age",0.0))+dt
	dog.set_meta("age",age)
	# Shared, phase-driven lift on the existing mounted flame tongues only.
	# It peaks in the crouch and is gone before contact, with no retained
	# attack timer, material writes, additional lights or receiver prediction.
	var ember_lift:=smoothstep(.03,.19,p)*(1.0-smoothstep(.23,.42,p))
	for j in fire.get_child_count():
		var spark := fire.get_child(j) as Node3D
		var idle:=.79+.17*sin(age*9.0+float(j)*1.9)
		spark.scale.y=(.09+.026*float(j%3))*(idle+.15*ember_lift)

	# Solo weighted mesh follows the same completed gait/bite pose. Co-op and
	# legacy dogs do not install this callback or the ember accent.
	if dog.has_meta(&"weighted_sync"):
		var sync: Callable = dog.get_meta(&"weighted_sync")
		if sync.is_valid():
			sync.call()
			# Two overlapping swept contours per plume: shared geometry, opaque 
			# emissive core, no lights, transparency sorting or extra particles.
			if not fire.has_meta(&"layered_flames"):
				fire.set_meta(&"layered_flames",true)
				for j in fire.get_child_count():
					var plume := fire.get_child(j) as MeshInstance3D
					plume.position = Vector3((-.055 if j%2==0 else .059),.11+.023*j,-.39+.156*j)
					var core := _mount(plume,"HotCore",ember_mesh)
					core.scale = Vector3(.62,.68,.77)
					core.position = Vector3(.23,-.14,.12)
					if not materials.has("coal_core"):
						var m := StandardMaterial3D.new()
						m.albedo_color=Color("#ffd775")
						m.emission_enabled=true
						m.emission=Color("#ffad3b")
						m.emission_energy_multiplier=1.8
						materials["coal_core"]=m
					core.material_override=materials["coal_core"]
			for j in fire.get_child_count():
				var tongue := fire.get_child(j) as Node3D
				var wave := sin(age*8.1+j*2.3)
				tongue.scale=Vector3(.11+.022*sin(j*2.),(.26+.09*sin(j*1.9))*(1.+.13*wave+.20*ember_lift),.17)
				tongue.rotation=Vector3(-.44-.17*move+.09*wave,0,.11*sin(age*6.0+j))

static func defeat(game:Node3D,actor:Node3D,animate_collapse:=true)->void:
	var dog := _visual(actor)
	if dog==null or dog.has_meta("defeat_visual"):
		return
	dog.set_meta("defeat_visual",true)
	if not animate_collapse:
		(dog.get_node("Chest/Embers") as Node3D).hide()
	elif game.get("dev_entry_built")==true:
		# The held diagnostic map cannot tick bound tweens, and membership
		# retirement removes the actor in this frame. Keep only a visual copy.
		var holder:=_pivot(game,"FirehoundDevCollapse",Vector3.ZERO)
		holder.process_mode=Node.PROCESS_MODE_ALWAYS
		holder.global_transform=actor.global_transform
		var copy:=dog.duplicate(0) as Node3D
		holder.add_child(copy)
		copy.global_transform=dog.global_transform
		dog.hide()
		_run_collapse(copy)
		game.get_tree().create_timer(.36,true).timeout.connect(holder.queue_free)
	else:
		_run_collapse(dog)
	var burst := _pivot(game,"FirehoundAshPop",Vector3.ZERO)
	if game.has_method("tower_mark_local"):game.tower_mark_local(burst)
	if game.get("dev_entry_built")==true:
		burst.process_mode=Node.PROCESS_MODE_ALWAYS # Cosmetic only in held developer maps.
	# A single cached low-poly mesh, two shared materials, no lights/physics.
	# Start at shoulder height; expand beyond the corpse so the flash reads in third person.
	burst.global_position=actor.global_position+Vector3.UP*0.75
	var flash:=_piece(burst,Vector3.ZERO,Vector3(.30,.27,.30),"#ffee91",2.3)
	flash.name="FlashCore"
	var pulse:=burst.create_tween()
	pulse.tween_property(flash,"scale",Vector3(1.32,1.18,1.32),.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pulse.tween_property(flash,"scale",Vector3.ZERO,.15)
	for i in range(9):
		var angle:=TAU*float(i)/9.0
		var direction:=Vector3(cos(angle),.20+.13*float(i%4),sin(angle))
		var size:=Vector3(.15,.21,.15) if i%2==0 else Vector3(.12,.16,.12)
		var fleck:=_piece(burst,direction*.16,size,"#ff8a2d",1.85)
		var arc:=burst.create_tween().set_parallel(true)
		arc.tween_property(fleck,"position",direction*(1.15+.08*float(i%3)),.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		arc.tween_property(fleck,"scale",Vector3.ZERO,.24).set_delay(.18)
	game.get_tree().create_timer(.46).timeout.connect(burst.queue_free)

static func _run_collapse(dog:Node3D)->void:
	(dog.get_node("Chest/Embers") as Node3D).hide()
	var tween := dog.create_tween().set_parallel(true)
	tween.tween_property(dog,"rotation:z",1.42,0.29).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(dog,"position:y",-0.22,0.29).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

static func _visual(actor:Node3D)->Node3D:
	return actor if actor.name==&"FirehoundVisual" else actor.get_node_or_null("FirehoundVisual") as Node3D

static func _pivot(parent:Node3D,label:String,p:Vector3)->Node3D:
	var node := Node3D.new()
	node.name=label
	node.position=p
	parent.add_child(node)
	return node

static func _piece(root:Node3D,p:Vector3,size:Vector3,color:String,glow:=0.0)->MeshInstance3D:
	if blob==null:
		blob=SphereMesh.new()
		blob.radial_segments=8
		blob.rings=3
	if not materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color=Color(color)
		mat.roughness=0.85
		mat.emission_enabled=glow>0.0
		if glow>0.0:
			mat.emission=Color(color)
			mat.emission_energy_multiplier=glow
		materials[color]=mat
	var mesh := MeshInstance3D.new()
	mesh.mesh=blob
	mesh.material_override=materials[color]
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position=p
	mesh.scale=size
	root.add_child(mesh)
	return mesh

static func _mount(root:Node3D,label:String,shape:ArrayMesh)->MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name=label
	instance.mesh=shape
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(instance)
	return instance

# z, vertical center, horizontal radius, vertical radius per cross-section.
static func _contour(rings:Array[Vector4],top:String,underside:String,glow:=0.0,vertical:=false)->ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.roughness=.91
	if glow>0.0:
		material.emission_enabled=true
		material.emission=Color(top)
		material.emission_energy_multiplier=glow
	surface.set_material(material)
	const SIDES := 12
	for r in rings.size():
		var q:Vector4=rings[r]
		for i in SIDES:
			var a:=TAU*float(i)/SIDES
			var shade:=clampf(.46+.43*sin(a)+.08*sin(float(i*17+r*13)),0.0,1.0)
			surface.set_color(Color(underside).lerp(Color(top),shade))
			var v:=Vector3(cos(a)*q.z,q.y+sin(a)*q.w,q.x)
			surface.add_vertex(Vector3(v.x,v.z,-v.y) if vertical else v)
	for r in rings.size()-1:
		for i in SIDES:
			var a:=r*SIDES+i
			var b:=r*SIDES+(i+1)%SIDES
			for index in [a,a+SIDES,b,b,a+SIDES,b+SIDES]:
				surface.add_index(index)
	var last: int=(rings.size()-1)*SIDES
	for i in range(1,SIDES-1):
		for index in [0,i,i+1,last,last+i+1,last+i]:
			surface.add_index(index)
	# Godot's winding is clockwise viewed from the outside.
	surface.generate_normals()
	return surface.commit()
