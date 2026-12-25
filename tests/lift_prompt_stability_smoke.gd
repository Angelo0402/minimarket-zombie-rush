extends SceneTree
## Probe the real floor-panel and Metro-door HUD on Title -> Play.
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for frame in 1200:
		if not g.intro_playing:break
		await process_frame
	g.set_process(false)
	var l=g.tower_lift
	for edge:Vector3 in [Vector3(15.45,0,84),Vector3(-8.85,0,108.4)]:
		g.player.position=edge+Vector3.RIGHT
		l._process(0)
		g.player.position=edge+Vector3.RIGHT*.025
		l._process(0)
		if l.action.visible:failures.append("entered prematurely")
		g.player.position=edge-Vector3.RIGHT*.025
		l._process(0)
		var label:String=l.action.text
		for i in 12:
			g.player.position=edge+Vector3.RIGHT*(.025 if i%2==0 else -.025)
			l._process(0)
			if not l.action.visible or l.action.text!=label:failures.append("prompt toggled")
		g.player.position=edge+Vector3.RIGHT*.35
		l._process(0)
		if l.action.visible:failures.append("stuck visible")
	print("LIFT_PROMPT_STABILITY failures=",failures)
	quit(0 if failures.is_empty() else 1)
