extends RefCounted
## A floating amethyst surrounded by two intersecting orbits.
const TIP := Vector3(0,0.13,-0.44)

static func build(g:Node3D,mount:Node3D)->void:
	var center:=Vector3(0,0.13,-0.21)
	var core:=SphereMesh.new()
	core.radius=0.11
	core.height=0.34
	core.radial_segments=6
	core.rings=3
	var crystal:=MeshInstance3D.new()
	crystal.name="EchoCrystal"
	crystal.mesh=core
	crystal.position=center
	crystal.material_override=g.arcade_glow(Color("#ebbaff"))
	mount.add_child(crystal)
	var orbit:=TorusMesh.new()
	orbit.inner_radius=0.18
	orbit.outer_radius=0.21
	orbit.rings=24
	orbit.ring_segments=6
	var glaze:Material=g.mat(Color("#9067c9"),0.38,0.15)
	for tilt:float in [-0.78,0.78]:
		var halo:=MeshInstance3D.new()
		halo.mesh=orbit
		halo.position=center
		halo.rotation=Vector3(0.48,0.0,tilt)
		halo.material_override=glaze
		halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mount.add_child(halo)
