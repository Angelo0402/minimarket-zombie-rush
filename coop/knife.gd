extends RefCounted
## Knife authority PRUEBA: host validates range/arc/cooldown/downed.
## Starting kit CoD Zombies Mobile loop, third person. Original.
const RANGE := 1.65
const ARC_DOT := 0.64
const DAMAGE := 3
const COOLDOWN := 0.55
var _last: Dictionary = {}
var _seen: Dictionary = {}
func swing(peer:int, match_id:String, request_id:String, now:float, downed:bool, dist:float, dot:float) -> Dictionary:
	var key := match_id + ":" + str(peer) + ":" + request_id
	if _seen.has(key):
		return {"ok": true, "replay": true, "damage": 0}
	if downed:
		return {"ok": false, "reason": "downed", "damage": 0}
	if now - float(_last.get(peer, -99.0)) < COOLDOWN:
		return {"ok": false, "reason": "cooldown", "damage": 0}
	_last[peer] = now
	_seen[key] = true
	if dist > RANGE:
		return {"ok": true, "hit": false, "reason": "range", "damage": 0}
	if dot < ARC_DOT:
		return {"ok": true, "hit": false, "reason": "arc", "damage": 0}
	return {"ok": true, "hit": true, "damage": DAMAGE}
