extends RefCounted
## Local lighting grade for the photographed shop. Add after ReferenceMarketArt.apply().
## Only the original interior run of fixtures is retinted; no new runtime lights.

static func apply(g:Node3D)->void:
	for obj in g.get_children():
		if obj is OmniLight3D:
			var p:Vector3=obj.position
			if absf(p.x+4.65)<0.01 and absf(p.y-1.5)<0.01:
				obj.light_color=Color("#c4deef")
				obj.light_energy=1.36
				obj.omni_range=4.6
			elif absf(p.x-2.3)<0.01 and absf(p.y-3.14)<0.01:
				obj.light_color=Color("#ffead0")
				obj.light_energy=1.38
				obj.omni_range=7.2
	if g.has_node("ReferenceMarketArt/VM_cyan"):
		var strips:MultiMeshInstance3D=g.get_node("ReferenceMarketArt/VM_cyan")
		strips.material_override=g.mat(Color("#d0ecfb"),.65,1.08)
	for obj in g.get_children():
		if obj is MeshInstance3D and obj.mesh is BoxMesh:
			var p:Vector3=obj.position
			var s:Vector3=obj.mesh.size
			if p.x < -5.16 and p.x > -5.22 and s.y < .12 and p.y > .3 and p.y < 2.45:
				obj.material_override=g.mat(Color("#88a8b7"),.60,.12)
	# Local broad soft fill beneath the paired fluorescent rows. No shadow maps.
	g.lamp(Vector3(0.0,3.47,5.25),Color("#fff3e5"),1.10,6.4)
	g.lamp(Vector3(0.0,3.47,0.05),Color("#fff4e9"),1.08,6.6)
