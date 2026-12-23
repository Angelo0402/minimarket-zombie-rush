extends Node3D

var game
const REACH:=5.25
var age:=0.0
var pulse:=0.0
var stream: Array[MeshInstance3D]=[]
var core:MeshInstance3D
var warm:OmniLight3D
var warm_tip:OmniLight3D
var active:=false
var burned:Dictionary={}
var palette:Array[StandardMaterial3D]=[]
var blasts:=0
const FireSurface=preload("res://fire_plume.gdshader")
var plume:Array[MeshInstance3D]=[]
var base_ribbon: Mesh
var roll:=0.0

func _ready()->void:
	for color in ["#fff3a1","#ff972f","#e63f20","#595565"]:
		var m:=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color=Color(color)
		palette.append(m)
	base_ribbon=make_ribbon()
	for i in range(3):
		var sheet:=ribbon(self,float(i)*1.73)
		sheet.hide()
		plume.append(sheet)
	warm=game.lamp(Vector3.ZERO,Color("#ff7838"),0.0,4.8)
	warm_tip=game.lamp(Vector3.ZERO,Color("#ff9d53"),0.0,4.3)

func cube(m:Material, host:Node3D)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=BoxMesh.new()
	n.mesh.size=Vector3.ONE
	n.material_override=m
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(n)
	return n

func trace(a:Vector3,b:Vector3)->Vector3:
	if game.has_method("at_tower_landing") and game.at_tower_landing():
		return game.nearest_contact(a,b,true).point
	var best:=b
	var distance:=a.distance_squared_to(b)
	for volume in game.map_boxes:
		var hit:Variant=volume.intersects_segment(a,b)
		if hit is Vector3 and a.distance_squared_to(hit)<distance:
			best=hit
			distance=a.distance_squared_to(hit)
	for car in game.cars:
		var bounds:AABB=car.volume
		var hit:Variant=bounds.intersects_segment(a,b)
		if hit is Vector3 and a.distance_squared_to(hit)<distance:
			best=hit
			distance=a.distance_squared_to(hit)
	return best

func clear_shot(a:Vector3,b:Vector3)->bool:
	return trace(a,b).distance_squared_to(b)<0.02

func flame(dt:float,muzzle:Vector3,direction:Vector3)->void:
	var forward:=direction.normalized()
	if forward.length_squared()<0.01:
		return
	var tip:=trace(muzzle,muzzle+forward*REACH)
	var reach:=muzzle.distance_to(tip)
	if reach<0.12:
		end_flame()
		return
	active=true
	var orient:=Basis.looking_at(forward,Vector3.UP)
	for i in range(plume.size()):
		var sheet:=plume[i]
		var spun:=orient*Basis(Vector3.FORWARD,float(i)*PI/3.0+0.15*sin(age*5.0))
		sheet.global_transform=Transform3D(spun.scaled_local(Vector3(1.0,1.0,reach)),muzzle)
		sheet.show()
	warm.global_position=muzzle
	warm.light_energy=2.0
	warm_tip.global_position=muzzle+forward*reach*0.72
	warm_tip.light_energy=1.60+sin(age*21.0)*0.25
	pulse-=dt
	if pulse>0.0:
		return
	pulse=0.22
	for actor in game.wave_actors.duplicate():
		if not is_instance_valid(actor) or actor.has_meta(&"d1_ground_elapsed") or (game.has_method("tower_actor_active") and not game.tower_actor_active(actor)):
			continue
		var target:Vector3=actor.global_position+Vector3.UP*actor.scale.y
		var offset:=target-muzzle
		var depth:=offset.dot(forward)
		if depth>0.0 and depth<reach+0.3 and (offset-forward*depth).length()<0.40+depth*0.14 and clear_shot(muzzle,target):
			ignite(actor)
			game.hit_wave_enemy(actor,target,1,forward,"flame")

func end_flame()->void:
	if not active:
		return
	active=false
	pulse=0.0
	for sheet in plume:
		sheet.hide()
	warm.light_energy=0.0
	warm_tip.light_energy=0.0

func ignite(actor:Node3D)->void:
	if burned.has(actor):
		return
	var bits:Array[MeshInstance3D]=[]
	for i in range(3):
		bits.append(ribbon(actor,6.0+i*1.62))
	burned[actor]={"bits":bits,"next":age+0.36,"death":-1.0}

func _process(dt:float)->void:
	age+=dt
	for child in get_children():
		if child is Node3D and child.has_meta(&"tower_scene_floor"):
			child.visible=game.tower_local_active(child)
	for actor in burned.keys():
		if not is_instance_valid(actor):
			burned.erase(actor)
			continue
		var status:Dictionary=burned[actor]
		var left:=1.0
		if game.wave_actors.has(actor):
			if game.has_method("tower_actor_active") and not game.tower_actor_active(actor):continue
			if age>=float(status.next):
				status.next=age+0.42
				game.hit_wave_enemy(actor,actor.global_position+Vector3.UP*0.8,1,Vector3.ZERO,"flame")
		else:
			if float(status.death)<0:
				status.death=age
			left=clampf(1.0-(age-float(status.death))/0.84,0.0,1.0)
		for i in range(status.bits.size()):
			var bit:MeshInstance3D=status.bits[i]
			if left<=0:
				bit.queue_free()
				continue
			var phase:=float(i)*TAU/3.0
			var at:Vector3=actor.global_position+Vector3(cos(phase)*0.25,0.40,sin(phase)*0.24)
			var up:=Vector3(cos(phase+age*3.5)*0.16,1.0,sin(phase+age*3.5)*0.16).normalized()
			var axis:=Basis.looking_at(up,Vector3.RIGHT)*Basis(Vector3.FORWARD,phase)
			bit.global_transform=Transform3D(axis.scaled_local(Vector3(0.54,0.54,(1.1+0.15*sin(age*7.0+phase))*left)),at)
			bit.material_override.set_shader_parameter("opacity",left*0.80)
		if left<=0.0:
			burned.erase(actor)

func grenade(from:Vector3,landing:Vector3)->void:
	var marker:=cube(palette[1],self)
	marker.scale=Vector3.ONE*0.25
	var goal:=landing+Vector3.UP*0.11
	var trip:int=int(game.tower_lift.trip) if is_instance_valid(game.tower_lift) else -1
	marker.set_meta(&"tower_grenade_trip",trip)
	var t:=create_tween()
	t.tween_method(arc.bind(marker,from,goal),0.0,1.0,0.55)
	t.tween_callback(blast.bind(marker,goal))

func arc(f:float,marker:MeshInstance3D,from:Vector3,goal:Vector3)->void:
	if not grenade_current(marker):
		marker.hide()
		return
	marker.global_position=from.lerp(goal,f)+Vector3.UP*sin(f*PI)*1.55
	marker.rotation.x=f*TAU*2.0

func grenade_current(marker:Node3D)->bool:
	return not is_instance_valid(game.tower_lift) or int(marker.get_meta(&"tower_grenade_trip",game.tower_lift.trip))==int(game.tower_lift.trip)

func blast(marker:MeshInstance3D,at:Vector3)->void:
	if not grenade_current(marker):
		marker.queue_free()
		return # Never detonate an origin-floor fuse in a reused upper staging area.
	marker.queue_free()
	blasts+=1
	if is_instance_valid(game.grenade_sound):
		game.grenade_sound.play()
	var light:OmniLight3D=game.lamp(at+Vector3.UP*0.22,Color("#ff974f"),6.3,7.0)
	if game.has_method("tower_mark_local"):game.tower_mark_local(light)
	var fade:=create_tween()
	fade.tween_property(light,"light_energy",0.0,0.32)
	fade.tween_callback(light.queue_free)
	for actor in game.wave_actors.duplicate():
		if not is_instance_valid(actor) or actor.has_meta(&"d1_ground_elapsed") or (game.has_method("tower_actor_active") and not game.tower_actor_active(actor)):
			continue
		var target:Vector3=actor.global_position+Vector3.UP*0.95
		if target.distance_to(at)<3.25 and clear_shot(at,target):
			if game.has_method("hit_grenade_enemy"):
				game.hit_grenade_enemy(actor,target,3,(target-at).normalized())
			else:
				game.hit_wave_enemy(actor,target,3,(target-at).normalized())
	for i in range(30):
		var bit:=cube(palette[i%4],self)
		var angle:=float(i)*2.39996
		var reach:=1.04+float(i%5)*0.30
		if game.has_method("tower_mark_local"):game.tower_mark_local(bit)
		bit.global_position=at
		bit.scale=Vector3.ONE*(0.17+float(i%4)*0.10)
		var tw:=create_tween().set_parallel()
		tw.tween_property(bit,"global_position",at+Vector3(cos(angle)*reach,0.40+float(i%5)*0.28,sin(angle)*reach),0.52).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(bit,"scale",Vector3.ONE*0.02,0.55)
		tw.chain().tween_callback(bit.queue_free)


func make_ribbon()->Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(24):
		var a:=float(i)/24.0
		var b:=float(i+1)/24.0
		for uv in [Vector2(a,0),Vector2(b,0),Vector2(b,1),Vector2(a,0),Vector2(b,1),Vector2(a,1)]:
			var x:float=uv.x
			var taper:=0.055+0.66*pow(x,1.05)
			st.set_uv(uv)
			st.add_vertex(Vector3(taper*(uv.y*2.0-1.0),x*x*0.20,-x))
	return st.commit()

func ribbon(host:Node3D, phase:float)->MeshInstance3D:
	var sheet:=MeshInstance3D.new()
	sheet.mesh=base_ribbon
	var m:=ShaderMaterial.new()
	m.shader=FireSurface
	m.set_shader_parameter("phase",phase)
	sheet.material_override=m
	sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(sheet)
	return sheet
