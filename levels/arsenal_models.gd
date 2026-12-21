extends RefCounted

# Original cartoon silhouettes only. Units are game coordinates, components
# are decorative solids. Models remain attached to the existing arm mount.
const EchoArt := preload("res://levels/echo_resonator_visual.gd")
const PrismArt := preload("res://levels/prism_pistol_visual.gd")
const TIPS := {
	"echo_resonator":EchoArt.TIP,
	"ray_pistol":PrismArt.TIP,
	"sniper":Vector3(0,0.025,-1.045),
	"smg":Vector3(0,0.020,-0.637),
	"burst_rifle":Vector3(0,0.020,-0.812),
	"heavy_rifle":Vector3(0,0.035,-0.923),
}

static func muzzle_tip(kind:String)->Vector3:
	return TIPS.get(kind,Vector3(0,0.02,-0.67))

static func build(g:Node3D,mount:Node3D,kind:String)->void:
	var shadow:Material=g.mat(Color("#192b46"),0.63,0.04)
	var toy_metal:Material=g.mat(Color("#6489a3"),0.55,0.08)
	var ivory:Material=g.mat(Color("#d9ded2"),0.65,0.08)
	match kind:
		"echo_resonator":
			EchoArt.build(g,mount)
		"ray_pistol":
			PrismArt.build(g,mount)
		"sniper":
			var violet:Material=g.mat(Color("#9578e5"),0.58,0.24)
			var lens:Material=g.arcade_glow(Color("#f5c8ff"))
			g.box(mount,Vector3(0,0.012,0.026),Vector3(0.23,0.19,0.51),violet)
			g.box(mount,Vector3(0,0.024,0.323),Vector3(0.13,0.115,0.25),shadow)
			g.box(mount,Vector3(0,0.025,-0.573),Vector3(0.125,0.13,0.65),toy_metal)
			g.box(mount,Vector3(0,0.025,-0.949),Vector3(0.172,0.174,0.176),ivory)
			g.box(mount,Vector3(0,0.025,-1.039),Vector3(0.096,0.091,0.016),shadow)
			g.box(mount,Vector3(0,0.178,-0.055),Vector3(0.16,0.16,0.39),shadow)
			g.box(mount,Vector3(0,0.178,-0.261),Vector3(0.14,0.14,0.043),lens)
			g.box(mount,Vector3(0,0.12,0.11),Vector3(0.10,0.07,0.08),toy_metal)
		"smg":
			var teal:Material=g.mat(Color("#39baa9"),0.61,0.23)
			g.box(mount,Vector3(0,0.011,-0.059),Vector3(0.31,0.235,0.64),teal)
			g.box(mount,Vector3(0,0.020,-0.435),Vector3(0.217,0.169,0.23),shadow)
			g.box(mount,Vector3(0,0.020,-0.58),Vector3(0.17,0.13,0.11),ivory)
			g.box(mount,Vector3(0,0.020,-0.631),Vector3(0.097,0.083,0.014),shadow)
			g.box(mount,Vector3(0,-0.172,-0.096),Vector3(0.172,0.27,0.197),shadow)
			g.box(mount,Vector3(0,-0.312,-0.07),Vector3(0.177,0.048,0.24),ivory)
			g.box(mount,Vector3(0,0.13,-0.115),Vector3(0.227,0.044,0.46),shadow)
			for s:float in [-1.0,1.0]:
				g.box(mount,Vector3(s*0.157,0.07,-0.15),Vector3(0.016,0.043,0.22),ivory)
		"burst_rifle":
			var orange:Material=g.mat(Color("#f08747"),0.57,0.22)
			var gold:Material=g.arcade_glow(Color("#ffd17a"))
			g.box(mount,Vector3(0,0.007,0.06),Vector3(0.249,0.20,0.54),shadow)
			g.box(mount,Vector3(0,0.023,-0.38),Vector3(0.288,0.216,0.50),orange)
			g.box(mount,Vector3(0,0.020,-0.695),Vector3(0.165,0.155,0.22),toy_metal)
			g.box(mount,Vector3(0,0.020,-0.805),Vector3(0.103,0.091,0.014),shadow)
			g.box(mount,Vector3(0,0.015,0.377),Vector3(0.18,0.13,0.24),ivory)
			g.box(mount,Vector3(0,-0.128,0.002),Vector3(0.16,0.22,0.181),toy_metal)
			for i in range(3):
				g.box(mount,Vector3(0,0.141,-0.25-float(i)*0.116),Vector3(0.226,0.026,0.045),gold)
		"heavy_rifle":
			var cobalt:Material=g.mat(Color("#4f78c8"),0.55,0.17)
			var coral:Material=g.arcade_glow(Color("#f48578"))
			g.box(mount,Vector3(0,0.015,0.033),Vector3(0.37,0.31,0.84),cobalt)
			g.box(mount,Vector3(0,0.032,-0.476),Vector3(0.32,0.251,0.36),shadow)
			g.box(mount,Vector3(0,0.035,-0.769),Vector3(0.29,0.223,0.293),ivory)
			g.box(mount,Vector3(0,0.035,-0.917),Vector3(0.177,0.125,0.013),shadow)
			g.box(mount,Vector3(0,-0.216,-0.112),Vector3(0.285,0.274,0.38),shadow)
			g.box(mount,Vector3(0,0.208,0.045),Vector3(0.29,0.078,0.33),toy_metal)
			for s:float in [-1.0,1.0]:
				g.box(mount,Vector3(s*0.188,0.072,-0.106),Vector3(0.014,0.060,0.28),coral)
				g.box(mount,Vector3(s*0.132,0.179,-0.210),Vector3(0.035,0.025,0.31),coral)
