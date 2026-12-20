extends "res://main.gd"
## Isolated test scene. Uses the real campaign rig/panel, not the multiplayer service.
func _ready()->void:
	if ProjectSettings.get_setting("application/config/name") != "MZR Isolated Wardrobe QA":
		push_error("Launch only from an isolated copy named MZR Isolated Wardrobe QA.")
		return
	super()
	pause_panel.toggle_pause()
	pause_panel.open_wardrobe()
	var panel:Node=pause_panel.wardrobe_panel
	panel.back_button.text="READY • ENTER DISTRICT"
	panel.back_requested.disconnect(pause_panel.close_wardrobe)
	panel.back_requested.connect(enter_district,CONNECT_ONE_SHOT)

func enter_district()->void:
	pause_panel.wardrobe_panel.dismiss()
	get_tree().paused=false
	get_tree().change_scene_to_file.call_deferred("res://levels/night_district.tscn")
