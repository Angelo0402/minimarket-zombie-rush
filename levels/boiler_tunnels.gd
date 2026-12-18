extends Node3D

const STEAM_TEXTURES: Array[Texture2D]=[
	preload("res://levels/boiler_steam/steam_0.png"),
	preload("res://levels/boiler_steam/steam_1.png"),
	preload("res://levels/boiler_steam/steam_2.png"),
	preload("res://levels/boiler_steam/steam_3.png")
]
const MAIN_PUFFS:=27
const SIDE_PUFFS:=6
var vapor: Array[Sprite3D]=[]
var rotor:Node3D
var wash:SpotLight3D
var age:=0.0

func build(g:Node3D)->void:
	var concrete:Material=g.mat(Color("#474750"),0.82)
	var floor_mat:Material=g.mat(Color("#343143"),0.30,0.0,0.42)
	var damp:Material=g.mat(Color("#65505b"),0.24,0.08,0.47)
	var metal:Material=g.mat(Color("#72584e"),0.55,0.12,0.28)
	var pipe:Material=g.mat(Color("#9c644f"),0.67,0.11)
	var warm:Material=g.mat(Color("#f9b874"),0.48,1.10)
	var emergency:Material=g.mat(Color("#ff3d54"),0.52,1.05)
	g.box(g,Vector3(0,-0.15,6),Vector3(15.5,0.19,28.3),floor_mat)
	for side in [-1,1]:
		var x:=float(side)
		g.box(g,Vector3(x*7.61,1.84,6),Vector3(0.43,3.68,28.3),concrete)
		g.box(g,Vector3(x*6.45,2.62,5.8),Vector3(0.21,0.24,27.2),pipe)
		g.box(g,Vector3(x*6.86,2.99,5.8),Vector3(0.32,0.30,27.2),metal)
		g.box(g,Vector3(x*6.98,0.10,5.8),Vector3(0.68,0.20,27.2),metal)
		for j in range(6):
			var z:=17.2-float(j)*4.4
			g.box(g,Vector3(x*7.09,1.76,z),Vector3(0.37,3.52,0.41),metal)
			g.box(g,Vector3(x*6.39,2.06,z),Vector3(0.20,1.06,0.24),pipe)
			g.box(g,Vector3(x*6.77,2.56,z),Vector3(0.70,0.30,0.32),metal)
			g.box(g,Vector3(x*6.57,2.18,z),Vector3(0.41,0.29,0.28),emergency if j%2==0 else warm)
			if j%2==0:
				g.lamp(Vector3(x*5.8,2.06,z),Color("#ff5c56") if side<0 else Color("#ffa06b"),2.30,7.5)
			g.box(g,Vector3(x*(3.3+0.29*float(j%3)),0.004,z+0.83),Vector3(1.8,0.011,0.82+0.17*float(j%3)),damp)
	for j in range(10):
		var z:=18-float(j)*2.5
		g.box(g,Vector3(0,-0.002,z),Vector3(1.7,0.02,0.12),metal)
		for k in range(5):
			g.box(g,Vector3(float(k-2)*0.28,0.011,z+0.37),Vector3(0.085,0.015,0.71),metal)
	for z in [12.7,1.6,-5.3]:
		var beam:MeshInstance3D=g.box(g,Vector3(0,3.38,z),Vector3(14.2,0.34,0.34),concrete)
		var trim:MeshInstance3D=g.box(g,Vector3(0,3.12,z),Vector3(3.6,0.12,0.27),warm)
		g.overhead_beams.append({"beam":beam,"trim":trim})
		g.lamp(Vector3(0,2.87,z),Color("#f6ab71"),3.0,8.0)
	g.box(g,Vector3(0,1.6,-7.7),Vector3(15.8,3.3,0.38),concrete)
	g.box(g,Vector3(0,1.36,-7.45),Vector3(4.5,2.72,0.14),metal)
	for j in range(8):
		g.box(g,Vector3(-1.75+j*0.50,1.45,-7.31),Vector3(0.19,1.28,0.09),concrete)
	g.block_sign("BOILER TUNNELS",Vector3(0,2.70,-7.25),Color("#ffe0a0"))
	# A slow, non-strobing sweep, lit from the underside of the overhead beam.
	rotor=Node3D.new()
	add_child(rotor)
	rotor.position=Vector3(2.35,2.77,11.6)
	g.box(rotor,Vector3(0,0.14,0),Vector3(0.34,0.1,0.34),g.mat(Color("#353848"),0.8))
	g.box(rotor,Vector3(0,0,-0.05),Vector3(0.24,0.17,0.24),g.mat(Color("#f6504a"),0.45,1.5))
	g.box(self,Vector3(2.35,3.06,11.6),Vector3(0.11,0.52,0.17),metal)
	g.box(self,Vector3(2.35,3.37,12.14),Vector3(0.13,0.15,1.12),metal)
	wash=SpotLight3D.new()
	add_child(wash)
	wash.position=Vector3(2.25,2.60,11.55)
	wash.light_color=Color("#ff3f4b")
	wash.spot_range=10.2
	wash.spot_angle=31
	wash.spot_attenuation=0.75
	wash.light_energy=4.5
	for i in range(MAIN_PUFFS+2*SIDE_PUFFS):
		var spr:=Sprite3D.new()
		spr.texture=STEAM_TEXTURES[i%STEAM_TEXTURES.size()]
		spr.pixel_size=0.018
		spr.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		spr.shaded=false
		spr.no_depth_test=false
		spr.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spr.render_priority=i%3
		add_child(spr)
		vapor.append(spr)
	_process(0)
	preload("res://levels/interior_utility_detail.gd").boiler(g)

func _process(dt:float)->void:
	age+=dt
	if not is_instance_valid(wash):
		return
	var sweep:=sin((age-1.3)*1.18)
	wash.look_at(to_global(Vector3(0.4+2.1*sweep,0.92,10.6+2.65*cos((age-2.3)*0.92))),Vector3.UP)
	wash.light_energy=3.3+1.4*(0.5+0.5*sin(age*1.24))
	rotor.rotation.y=age*1.25
	# The first cycle mirrors the preview; thereafter pulses repeat smoothly.
	var cycle:=fmod(age,8.0)
	var clear:=smoothstep(0.85,2.9,cycle)
	var refill:=smoothstep(4.45,7.70,cycle)
	var billow:=0.91-0.82*clear+0.82*refill
	for i in range(vapor.size()):
		var central:=i<MAIN_PUFFS
		var lane_id:=0 if central else int((i-MAIN_PUFFS)/float(SIDE_PUFFS))
		var band:=int(i/9.0) if central else lane_id
		var f:=fmod(age*(0.31+0.026*band)+float(i%9)/9.0,1.0)
		var spin:=float(i)*2.39996
		var spread:=0.20+0.55*f
		var x_offset:=0.34 if central else -5.30 if lane_id==0 else 5.30
		var z_offset:=12.30+float(band-1)*0.46 if central else 9.5-float(lane_id)*5.3
		var x:=x_offset+cos(spin+age*0.84)*spread+(f*f)*0.27
		var z_vapor:=z_offset+sin(spin+age*0.46)*spread
		var p:=vapor[i]
		p.position=Vector3(x,0.11+1.85*f+0.12*sin(spin+age*0.68),z_vapor)
		var size:=(0.44+0.80*f)*(1.0 if central else 0.78)
		p.scale=Vector3(size*1.35,size*0.91,size)
		p.rotation.z=0.34*sin(spin+age*0.71)
		var life:=sin(f*PI)
		var tint:=0.5+0.5*sweep
		var density:=billow if central else 0.50
		p.modulate=Color(0.85+0.14*tint,0.81-0.06*tint,0.81-0.03*tint,density*pow(life,1.25)*0.74)
