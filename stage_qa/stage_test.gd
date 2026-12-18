extends "res://tests/wardrobe_smoke.gd"
func run()->void:
	if ProjectSettings.get_setting("application/config/name") != "MZR Isolated Wardrobe QA":
		quit(2)
		return
	var args:=OS.get_cmdline_user_args()
	out=args[0] if not args.is_empty() else ""
	change_scene_to_file("res://stage_qa/stage.tscn")
	await scene_changed
	await frames(4)
	g=current_scene
	var menu:Node=g.locker
	checks.four_explicit_seats=not paused and menu.is_visible_in_tree() and g.seats.size()==4 and g.seats[0].text.ends_with("LOCAL") and g.seats[3].text.ends_with("OPEN")
	tap_control(menu.next_button)
	tap_control(menu.swatches[4])
	tap_control(menu.slot_buttons[1])
	tap_control(menu.next_button)
	await frames(3)
	var chosen:Dictionary=Profile.read()
	checks.real_fit=chosen.manual and chosen.styles.top==1 and chosen.styles.head==1 and g.player.get_node("CharacterSkeleton").get_bone_count()==7 and menu.preview_fit.state==chosen
	await snap("01_locker")
	tap_control(menu.back_button)
	await scene_changed
	await frames(8)
	g=current_scene
	checks.real_district=g.night_district and g.district==9 and not paused
	checks.top_visible=g.player.get_node("WardrobeFit").pieces.top[0].is_visible_in_tree()
	checks.dressed=g.player.get_node("WardrobeFit").state==chosen and g.player.get_meta("wardrobe_manual") and g.player.get_node("WardrobeFit").pieces.head[0].is_visible_in_tree()
	await snap("02_district")
	print("LOCKER_TRANSITION ",JSON.stringify(checks))
	quit(1 if checks.values().has(false) else 0)
