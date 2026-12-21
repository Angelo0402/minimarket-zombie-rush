extends SceneTree
## Carril HUD foto: health roja, ROUND pill, pistola ammo, cluster
## translucido, sin duplicados, joystick limpio. Escena real night.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1560, 720)
	var g: Node = load("res://levels/night_district.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	for i in 30:
		await process_frame
	g.intro_playing = false
	g.health = 73
	g.money = 40
	g.wave = 2
	g.grenades = 2
	g.pistol_ammo = 4
	g.sync_weapon()
	g.refresh()
	# Simulate legacy systems re-showing duplicates; HUD must suppress them.
	g.mobile_combat_hud.show()
	g.hint.show()
	g.reticle.show()
	g.alarm_label.show()
	g.throw_button.modulate.a = 0.85
	for i in 10:
		await process_frame
	var hud: Control = g.night_hud
	var photo: GDScript = load("res://photo_touch_hud.gd")
	var checks := {}
	checks["values_real"] = hud.hp == 73 and hud.wave_number == 2 and hud.ammo_count == 4 and hud.weapon == "pistol" and hud.grenade_count == 2
	checks["health_red"] = hud.HP_FILL.r > 0.9 and hud.HP_FILL.g < 0.25 and hud.HP_FILL.b < 0.3
	checks["translucent"] = hud.BUTTON_FILL.a < 0.35 and hud.PILL_FILL.a <= 0.55 and photo.GLASS.a < 0.2 and photo.LINE.a < 0.75 and photo.KNOB.a < 0.5
	checks["no_duplicates"] = not g.mobile_combat_hud.visible and not g.hint.visible and not g.reticle.visible and not g.alarm_label.visible
	checks["legacy_buttons_invisible"] = g.throw_button.modulate.a == 0.0 and g.switch_button.modulate.a == 0.0 and g.player_dash.button.modulate.a == 0.0
	checks["hd_icons"] = hud.GRENADE_ICON != null and hud.DASH_ICON != null
	var view := root.get_visible_rect()
	checks["cluster_in_view"] = view.encloses(g.throw_button.get_global_rect()) and view.encloses(g.player_dash.button.get_global_rect()) and view.encloses(hud.reload_button.get_global_rect())
	checks["ammo_pill_top_right"] = g.switch_button.get_global_rect().position.y < 80.0
	print("CARRIL_HUD ", JSON.stringify(checks))
	quit(1 if checks.values().has(false) else 0)
