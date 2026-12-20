extends RefCounted
## Night feel profile (bloque2 Feel/Sonido) — muzzle WIRED bloque3 via
## muzzle_flash_vfx.trigger(weapon_name); rain presets not wired (no CC0
## rain loop asset in repo yet; depot_wind ambient stays as shipped).
## Pure data + deterministic helpers: muzzle flash/light/kick/shake/sound per
## weapon, plus rain presets. No nodes, no RNG state, no per-frame allocation
## beyond the returned Dictionary (call once per shot / preset change).
## Baseline = current muzzle_flash_vfx.gd pistol feel (burst 0.105s,
## light 0.15s @ energy 3.2 / range 5.0, kick 0.19 rad over 0.22s) and
## lighting/night_district_atmosphere.gd rain (166 instances, fog 0.010).
## Integration (later, with ok): muzzle_flash_vfx reads muzzle_profile(),
## atmosphere reads rain_preset(); gameplay numbers stay in arsenal_weapons.gd.

const WEAPONS: Array[String] = [
	"pistol", "rifle", "smg", "burst_rifle",
	"heavy_rifle", "sniper", "minigun", "flame",
]

# burst_s/light_s: flash + OmniLight lifetimes. light_energy/range/color:
# OmniLight3D. flash_scale: muzzle mesh scale. kick_rad/kick_s: weapon-mount
# pitch kick. shake: camera shake amplitude (world units, kept tiny for
# mobile third-person) over shake_s. pitch/volume_db: shot sound base;
# pitch_jitter: deterministic +- variation so auto fire does not machine-gun
# the same sample. smoke: 0..1 wisp amount for a future pooled puff.
const MUZZLE: Dictionary = {
	"pistol": {
		"burst_s": 0.105, "light_s": 0.15, "light_energy": 3.2,
		"light_range": 5.0, "light_color": Color("#ffbd76"),
		"flash_scale": 1.0, "kick_rad": 0.19, "kick_s": 0.22,
		"shake": 0.012, "shake_s": 0.10,
		"pitch": 0.985, "pitch_jitter": 0.030, "volume_db": 0.0,
		"smoke": 0.25,
	},
	"rifle": {
		"burst_s": 0.11, "light_s": 0.16, "light_energy": 3.8,
		"light_range": 5.8, "light_color": Color("#ffb552"),
		"flash_scale": 1.15, "kick_rad": 0.23, "kick_s": 0.24,
		"shake": 0.018, "shake_s": 0.12,
		"pitch": 0.96, "pitch_jitter": 0.025, "volume_db": 0.5,
		"smoke": 0.35,
	},
	"smg": { # interval 0.095s: burst must die before the next round
		"burst_s": 0.07, "light_s": 0.09, "light_energy": 2.6,
		"light_range": 4.2, "light_color": Color("#ffc98a"),
		"flash_scale": 0.8, "kick_rad": 0.11, "kick_s": 0.14,
		"shake": 0.008, "shake_s": 0.07,
		"pitch": 1.06, "pitch_jitter": 0.045, "volume_db": -1.5,
		"smoke": 0.15,
	},
	"burst_rifle": {
		"burst_s": 0.10, "light_s": 0.14, "light_energy": 3.6,
		"light_range": 5.6, "light_color": Color("#ffb552"),
		"flash_scale": 1.1, "kick_rad": 0.20, "kick_s": 0.20,
		"shake": 0.016, "shake_s": 0.11,
		"pitch": 0.98, "pitch_jitter": 0.020, "volume_db": 0.3,
		"smoke": 0.30,
	},
	"heavy_rifle": {
		"burst_s": 0.14, "light_s": 0.20, "light_energy": 5.0,
		"light_range": 7.0, "light_color": Color("#ffa03c"),
		"flash_scale": 1.45, "kick_rad": 0.32, "kick_s": 0.32,
		"shake": 0.030, "shake_s": 0.18,
		"pitch": 0.88, "pitch_jitter": 0.015, "volume_db": 1.5,
		"smoke": 0.55,
	},
	"sniper": {
		"burst_s": 0.16, "light_s": 0.24, "light_energy": 6.0,
		"light_range": 8.0, "light_color": Color("#ffd9a0"),
		"flash_scale": 1.7, "kick_rad": 0.42, "kick_s": 0.42,
		"shake": 0.045, "shake_s": 0.26,
		"pitch": 0.80, "pitch_jitter": 0.010, "volume_db": 2.5,
		"smoke": 0.70,
	},
	"minigun": { # sustained: small per-round flash, light stays warm
		"burst_s": 0.06, "light_s": 0.08, "light_energy": 3.0,
		"light_range": 4.8, "light_color": Color("#ffbe6e"),
		"flash_scale": 0.9, "kick_rad": 0.07, "kick_s": 0.10,
		"shake": 0.010, "shake_s": 0.08,
		"pitch": 1.09, "pitch_jitter": 0.050, "volume_db": -1.0,
		"smoke": 0.40,
	},
	"flame": { # no flash pop: steady warm light, hiss pitch, no kick
		"burst_s": 0.05, "light_s": 0.12, "light_energy": 2.8,
		"light_range": 4.5, "light_color": Color("#ff8a3c"),
		"flash_scale": 0.6, "kick_rad": 0.02, "kick_s": 0.10,
		"shake": 0.004, "shake_s": 0.06,
		"pitch": 0.92, "pitch_jitter": 0.060, "volume_db": -2.0,
		"smoke": 0.85,
	},
}

# rain_count: MultiMesh instances (night_rain = current 166).
# fall_speed/slant_deg: shader feel. fog_density/ambient_energy mirror the
# atmosphere Environment. rain_db/wind_db: loop volumes (no rain loop asset
# yet — values ready for when one lands, $0). duck_db: world-bus dip under
# gunfire so shots punch through rain. thunder_s: [min,max] gap, 0 = none.
const RAIN_PRESETS: Dictionary = {
	"clear": {
		"rain_count": 0, "fall_speed": 0.0, "slant_deg": 0.0,
		"fog_density": 0.006, "ambient_energy": 0.30,
		"rain_db": -60.0, "wind_db": -24.0, "duck_db": 0.0,
		"thunder_s": Vector2.ZERO, "wet_reflection": 0.35,
	},
	"drizzle": {
		"rain_count": 80, "fall_speed": 7.0, "slant_deg": 10.0,
		"fog_density": 0.008, "ambient_energy": 0.28,
		"rain_db": -22.0, "wind_db": -20.0, "duck_db": -2.0,
		"thunder_s": Vector2.ZERO, "wet_reflection": 0.55,
	},
	"night_rain": { # current shipped look/sound target
		"rain_count": 166, "fall_speed": 9.5, "slant_deg": 16.0,
		"fog_density": 0.010, "ambient_energy": 0.27,
		"rain_db": -16.0, "wind_db": -18.0, "duck_db": -3.0,
		"thunder_s": Vector2(18.0, 40.0), "wet_reflection": 0.75,
	},
	"storm": {
		"rain_count": 260, "fall_speed": 12.5, "slant_deg": 24.0,
		"fog_density": 0.014, "ambient_energy": 0.23,
		"rain_db": -11.0, "wind_db": -13.0, "duck_db": -4.0,
		"thunder_s": Vector2(7.0, 16.0), "wet_reflection": 0.90,
	},
}
const DEFAULT_RAIN := "night_rain"


static func muzzle_profile(weapon: String) -> Dictionary:
	var known := MUZZLE.has(weapon)
	var profile: Dictionary = (MUZZLE[weapon] if known else MUZZLE["pistol"]).duplicate()
	profile["weapon"] = weapon if known else "pistol"
	profile["known"] = known
	return profile


static func rain_preset(name: String = DEFAULT_RAIN) -> Dictionary:
	var known := RAIN_PRESETS.has(name)
	var preset: Dictionary = (RAIN_PRESETS[name] if known else RAIN_PRESETS[DEFAULT_RAIN]).duplicate()
	preset["preset"] = name if known else DEFAULT_RAIN
	preset["known"] = known
	return preset


## Per-shot sound/feel values with deterministic variation (same weapon +
## shot_index always gives the same result; no RNG state to desync co-op).
static func shot_feel(weapon: String, shot_index: int) -> Dictionary:
	var p := muzzle_profile(weapon)
	# Cheap hash -> -1..1. Golden-ratio step decorrelates consecutive shots.
	var wave := sin(float(shot_index) * 2.399963 + float(weapon.hash() % 97) * 0.37)
	var pitch: float = p["pitch"] * (1.0 + wave * float(p["pitch_jitter"]))
	p["pitch"] = pitch
	p["volume_db"] = float(p["volume_db"]) + wave * 0.4
	p["flash_roll"] = wave * 0.6 # radians, breaks up identical flash silhouettes
	return p


## Self-check: returns error strings, empty = profile is sane.
static func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	for weapon in WEAPONS:
		if not MUZZLE.has(weapon):
			errors.append("missing muzzle: " + weapon)
			continue
		var p: Dictionary = MUZZLE[weapon]
		if float(p["burst_s"]) <= 0.0 or float(p["burst_s"]) > 0.25:
			errors.append(weapon + " burst_s out of range")
		if float(p["light_s"]) < float(p["burst_s"]):
			errors.append(weapon + " light dies before flash")
		if float(p["light_energy"]) <= 0.0 or float(p["light_energy"]) > 7.0:
			errors.append(weapon + " light_energy out of range")
		if float(p["kick_rad"]) < 0.0 or float(p["kick_rad"]) > 0.5:
			errors.append(weapon + " kick_rad out of range")
		if float(p["shake"]) < 0.0 or float(p["shake"]) > 0.06:
			errors.append(weapon + " shake too big for mobile")
		if float(p["pitch"]) < 0.7 or float(p["pitch"]) > 1.2:
			errors.append(weapon + " pitch out of range")
		if float(p["smoke"]) < 0.0 or float(p["smoke"]) > 1.0:
			errors.append(weapon + " smoke out of 0..1")
	# Feel ordering: heavy guns must read heavier than light ones.
	if not (MUZZLE["sniper"]["kick_rad"] > MUZZLE["heavy_rifle"]["kick_rad"]
			and MUZZLE["heavy_rifle"]["kick_rad"] > MUZZLE["pistol"]["kick_rad"]
			and MUZZLE["pistol"]["kick_rad"] > MUZZLE["smg"]["kick_rad"]):
		errors.append("kick ordering sniper>heavy>pistol>smg broken")
	if not (MUZZLE["sniper"]["light_energy"] > MUZZLE["pistol"]["light_energy"]
			and MUZZLE["pistol"]["light_energy"] > MUZZLE["smg"]["light_energy"]):
		errors.append("light ordering sniper>pistol>smg broken")
	# Auto weapons: flash must clear before the next round (arsenal intervals).
	if float(MUZZLE["smg"]["burst_s"]) >= 0.095:
		errors.append("smg burst overlaps next round")
	var order := ["clear", "drizzle", "night_rain", "storm"]
	for i in range(1, order.size()):
		var prev: Dictionary = RAIN_PRESETS[order[i - 1]]
		var cur: Dictionary = RAIN_PRESETS[order[i]]
		if int(cur["rain_count"]) <= int(prev["rain_count"]):
			errors.append("rain_count not increasing at " + order[i])
		if float(cur["rain_db"]) <= float(prev["rain_db"]):
			errors.append("rain_db not increasing at " + order[i])
		if float(cur["fog_density"]) <= float(prev["fog_density"]):
			errors.append("fog_density not increasing at " + order[i])
	if int(RAIN_PRESETS["storm"]["rain_count"]) > 300:
		errors.append("storm rain_count over mobile budget 300")
	return errors
