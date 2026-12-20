extends RefCounted
## Revive / downed authority PRUEBA (Angelo rules, host-only pure state).
## Downed: crawl 60s bleed-out, never auto-revive. Teammate holds 5s in
## range (circle only, no numbers) -> back at half health. Leaving range
## or stopping decays progress. Bleed-out = dead until next round
## (respawn keeps money, loses other guns: flags for caller). All down/
## dead = team wipe = game over. Solo companion in main.gd is a stand-in;
## real co-op peers drive the same state through Sesion/RPC later.
const BLEED_SECONDS := 60.0
const REVIVE_HOLD := 5.0
const REVIVE_RANGE := 1.9
const CRAWL_SPEED := 0.85
var players := {} # peer -> {hp,max_hp,downed,dead,bleed,progress,reviver}

func add_player(peer: int, max_hp: int) -> void:
	players[peer] = {"hp": max_hp, "max_hp": max_hp, "downed": false,
		"dead": false, "bleed": 0.0, "progress": 0.0, "reviver": -1}

func is_downed(peer: int) -> bool:
	return bool(players.get(peer, {}).get("downed", false))

func is_dead(peer: int) -> bool:
	return bool(players.get(peer, {}).get("dead", false))

func progress(peer: int) -> float: # 0..1 for the circle, never a number HUD
	return clampf(float(players.get(peer, {}).get("progress", 0.0)) / REVIVE_HOLD, 0.0, 1.0)

func down(peer: int) -> Dictionary:
	if not players.has(peer) or is_downed(peer) or is_dead(peer):
		return {"ok": false}
	var p: Dictionary = players[peer]
	p.hp = 0; p.downed = true; p.bleed = BLEED_SECONDS
	p.progress = 0.0; p.reviver = -1
	return {"ok": true, "bleed": BLEED_SECONDS, "crawl_speed": CRAWL_SPEED,
		"team_wipe": team_wipe()}

func hold(reviver: int, target: int, dt: float, dist: float) -> Dictionary:
	# One tick of holding revive. Reviver must be up, target downed, in range.
	if reviver == target or not is_downed(target) or is_downed(reviver) or is_dead(reviver):
		return {"ok": false, "reason": "invalid"}
	if dist > REVIVE_RANGE:
		return {"ok": false, "reason": "range", "progress": progress(target)}
	var p: Dictionary = players[target]
	p.reviver = reviver
	p.progress = minf(REVIVE_HOLD, float(p.progress) + dt)
	if float(p.progress) >= REVIVE_HOLD:
		p.downed = false; p.bleed = 0.0; p.progress = 0.0; p.reviver = -1
		p.hp = int(p.max_hp) / 2 # half health (Angelo)
		return {"ok": true, "revived": true, "hp": p.hp, "progress": 1.0}
	return {"ok": true, "revived": false, "progress": progress(target)}

func tick(dt: float) -> Array:
	# Bleed-out + progress decay when nobody is holding this tick.
	var events: Array = []
	for peer in players:
		var p: Dictionary = players[peer]
		if not bool(p.downed):
			continue
		if int(p.reviver) < 0 and float(p.progress) > 0.0:
			p.progress = maxf(0.0, float(p.progress) - dt * 0.5)
		p.reviver = -1 # holder must re-assert every tick via hold()
		p.bleed = float(p.bleed) - dt
		if float(p.bleed) <= 0.0:
			p.downed = false; p.dead = true; p.progress = 0.0
			events.append({"peer": peer, "bled_out": true, "team_wipe": team_wipe()})
	return events

func team_wipe() -> bool:
	if players.is_empty():
		return false
	for peer in players:
		if not bool(players[peer].downed) and not bool(players[peer].dead):
			return false
	return true

func respawn_next_round(peer: int) -> Dictionary:
	# Dead teammate returns next round: keeps money, loses other guns.
	if not is_dead(peer):
		return {"ok": false}
	var p: Dictionary = players[peer]
	p.dead = false; p.downed = false; p.hp = int(p.max_hp)
	return {"ok": true, "hp": p.hp, "keep_money": true, "lose_other_guns": true}
