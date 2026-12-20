extends RefCounted
## Cosmetic impulse for an accepted game shot. Does not read input or move the camera.
const DURATION := 0.16
var elapsed := DURATION
var strength := 0.0

func accept_shot(amount:float=1.0)->void:
	strength=clampf(amount,0.0,1.0)
	elapsed=0.0

func advance(dt:float)->void:
	elapsed=minf(DURATION,elapsed+maxf(dt,0.0))

func weight()->float:
	var remaining:=maxf(0.0,1.0-elapsed/DURATION)
	return strength*remaining*remaining

## Compose with the authored base pose exactly once per frame; never feed the
## previous recoil result back as the next base pose.
func hand_pose(base:Transform3D,support_hand:bool=false)->Transform3D:
	var w:=weight()*(0.62 if support_hand else 1.0)
	var posed:=base
	posed.origin+=Vector3(0.0,0.014,0.055)*w
	posed.basis=base.basis*Basis(Vector3.RIGHT,deg_to_rad(8.0)*w)
	return posed
