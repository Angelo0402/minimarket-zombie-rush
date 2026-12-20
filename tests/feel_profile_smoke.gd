extends SceneTree
## Isolated smoke for feel/night_feel_profile.gd — loads no scene/main.
## Run: godot --headless --path . --script res://tests/feel_profile_smoke.gd

const Feel := preload("res://feel/night_feel_profile.gd")


func _initialize() -> void:
	var checks: Array[bool] = []

	# Self-validation clean.
	checks.append(Feel.validate().is_empty())

	# Every real weapon resolves, known, with sane distinct feel.
	var energies := {}
	for weapon in Feel.WEAPONS:
		var p := Feel.muzzle_profile(weapon)
		checks.append(p["known"] and p["weapon"] == weapon)
		checks.append(float(p["burst_s"]) > 0.0 and float(p["light_energy"]) > 0.0)
		energies[weapon] = float(p["light_energy"])
	checks.append(energies["sniper"] > energies["heavy_rifle"]
		and energies["heavy_rifle"] > energies["rifle"]
		and energies["rifle"] > energies["pistol"]
		and energies["pistol"] > energies["smg"])

	# Pistol keeps the shipped baseline feel.
	var pistol := Feel.muzzle_profile("pistol")
	checks.append(is_equal_approx(float(pistol["burst_s"]), 0.105)
		and is_equal_approx(float(pistol["light_energy"]), 3.2)
		and is_equal_approx(float(pistol["kick_rad"]), 0.19))

	# Unknown weapon falls back to pistol, flagged.
	var fallback := Feel.muzzle_profile("railgun")
	checks.append(not fallback["known"] and fallback["weapon"] == "pistol"
		and is_equal_approx(float(fallback["light_energy"]), 3.2))

	# Returned dicts are copies: mutating one must not poison the profile.
	pistol["light_energy"] = 99.0
	checks.append(is_equal_approx(float(Feel.muzzle_profile("pistol")["light_energy"]), 3.2))

	# Shot feel: deterministic, varies between shots, stays in jitter band.
	var a := Feel.shot_feel("smg", 7)
	var b := Feel.shot_feel("smg", 7)
	var c := Feel.shot_feel("smg", 8)
	checks.append(is_equal_approx(float(a["pitch"]), float(b["pitch"])))
	checks.append(not is_equal_approx(float(a["pitch"]), float(c["pitch"])))
	var base := float(Feel.muzzle_profile("smg")["pitch"])
	var jitter := float(Feel.muzzle_profile("smg")["pitch_jitter"])
	var in_band := true
	for i in 60: # one second of SMG fire
		var shot := Feel.shot_feel("smg", i)
		in_band = in_band and absf(float(shot["pitch"]) / base - 1.0) <= jitter + 0.0001
	checks.append(in_band)

	# Rain presets: default is the shipped night_rain, ladder monotonic.
	var night := Feel.rain_preset()
	checks.append(night["known"] and night["preset"] == "night_rain"
		and int(night["rain_count"]) == 166
		and is_equal_approx(float(night["fog_density"]), 0.010))
	var storm := Feel.rain_preset("storm")
	var drizzle := Feel.rain_preset("drizzle")
	checks.append(int(storm["rain_count"]) > int(night["rain_count"])
		and int(night["rain_count"]) > int(drizzle["rain_count"])
		and float(storm["rain_db"]) > float(night["rain_db"]))
	var bad_rain := Feel.rain_preset("hurricane")
	checks.append(not bad_rain["known"] and bad_rain["preset"] == "night_rain")

	var ok := not checks.has(false)
	print("FEEL_PROFILE ", checks, " errors=", Feel.validate())
	quit(0 if ok else 1)
