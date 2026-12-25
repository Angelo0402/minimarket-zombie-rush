extends RefCounted
## Gameplay-only values for fictional arcade equipment. Velocity and lifetime
## are in world units/ticks and govern the gameplay-only sweep, not simulation.
const BURST_SPACING:=0.085
const CATALOG:Dictionary={
	"smg":{"title":"SMG","price":30,"capacity":60,"role":"FAST  •  SHORT RANGE","damage":1,"interval":0.095,"velocity":27.0,"life":0.30,"auto":true},
	"burst_rifle":{"title":"BURST RIFLE","price":35,"capacity":60,"role":"3-ROUND PULSE","damage":1,"interval":0.58,"velocity":29.0,"life":0.86,"auto":false},
	"heavy_rifle":{"title":"HEAVY RIFLE","price":45,"capacity":60,"role":"HEAVY  •  SINGLE SHOT","damage":3,"interval":0.52,"velocity":31.0,"life":0.92,"auto":false},
	"sniper":{"title":"SNIPER RIFLE","price":50,"capacity":60,"role":"SLOW  •  HIGH IMPACT","damage":5,"interval":1.05,"velocity":36.0,"life":1.15,"auto":false},
	"ray_pistol":{"title":"PRISM RAY PISTOL","price":0,"capacity":60,"role":"EPIC BOX REWARD","damage":6,"interval":0.44,"velocity":39.0,"life":0.68,"auto":false},
	"echo_resonator":{"title":"ECHO RESONATOR","price":0,"capacity":60,"role":"ULTRA BOX REWARD","interval":0.85,"auto":false}
}

static func profile(key:String)->Dictionary:
	return CATALOG.get(key,{})
