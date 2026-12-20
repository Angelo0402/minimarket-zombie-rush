extends RefCounted
## Directed later-wave reserves. Preferred and fallback entries obey the
## existing spawn clearance; cadence, counts, and loot stay unmodified.
const PARKING:Array[Vector3]=[Vector3(9.15,0,24.15),Vector3(9.15,0,27.35)]
const SERVICE:Array[Vector3]=[Vector3(-16.8,0,14.7),Vector3(-16.8,0,28.2)]

static func preferred_site(g:Node3D,kind:String)->Vector3:
	if g.district!=1 or not g.wave_mode or g.wave<2:
		return Vector3.INF
	if kind=="runner":
		for site in PARKING:
			if g.horde_site_clear(site):
				return site
	elif kind=="brute":
		var first:=0 if absf(g.player.position.z-SERVICE[0].z)<=absf(g.player.position.z-SERVICE[1].z) else 1
		for i in [first,1-first]:
			var site:=SERVICE[i]
			if g.horde_site_clear(site):
				return site
	return Vector3.INF

static func cue_for(kind:String)->String:
	return "PARKING  •  RUNNER" if kind=="runner" else "SERVICE LANE  •  BRUTE"
