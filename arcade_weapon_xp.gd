extends RefCounted
## Run-scoped mastery. Pass a unique positive life ID, not a pooled body ID.
## The caller snapshots the source weapon when the attack is created.
const CAP := 6
const HANDHELD := ["pistol", "rifle", "minigun", "flame", "smg", "burst_rifle", "heavy_rifle", "sniper", "ray_pistol"]
const ALIASES := {"handgun":"pistol", "assault_rifle":"rifle", "flamethrower":"flame"}
var _counts: Dictionary = {}
var _credited: Dictionary = {}

func _key(raw: String) -> String:
	var normalized := raw.strip_edges().to_lower().replace(" ", "_")
	return String(ALIASES.get(normalized, normalized))

func credit_kill(weapon_key: String, defeat_id: int) -> bool:
	var key := _key(weapon_key)
	if defeat_id <= 0 or not HANDHELD.has(key) or _credited.has(defeat_id):
		return false
	_credited[defeat_id] = true
	_counts[key] = mini(int(_counts.get(key, 0)) + 1, (CAP - 1) * (CAP + 4) / 2)
	return true

func status(weapon_key: String) -> Dictionary:
	var count := int(_counts.get(_key(weapon_key), 0))
	var level := 1
	while level < CAP and count >= level + 2:
		count -= level + 2
		level += 1
	return {"level":level, "xp":count, "needed":level + 2 if level < CAP else 0, "maxed":level == CAP}

func reset_run() -> void:
	_counts.clear()
	_credited.clear()
