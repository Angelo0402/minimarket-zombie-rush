class_name LevelTransition
extends CanvasLayer

signal finished(scene: Node)
signal failed(message: String)

var bar: ProgressBar
var status_label: Label
var running:=false

func _ready() -> void:
	layer=12
	var canvas:=ColorRect.new()
	canvas.color=Color("#101a34")
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(canvas)
	var center:=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(center)
	var stack:=VBoxContainer.new()
	stack.custom_minimum_size.x=380
	center.add_child(stack)
	status_label=Label.new()
	status_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size",30)
	stack.add_child(status_label)
	bar=ProgressBar.new()
	bar.custom_minimum_size.y=22
	bar.show_percentage=false
	stack.add_child(bar)
	hide()

# Call with the current level's parent and the new scene resource path.
# Returns via signals. The current level remains intact if loading fails.
func open_level(level_name: String, path: String, host: Node, old_level: Node) -> void:
	if running:
		return
	running=true
	status_label.text="Loading "+level_name
	bar.value=0.0
	show()
	var tree:=get_tree()
	if ResourceLoader.load_threaded_request(path,"PackedScene")!=OK:
		report_error("Could not open "+level_name)
		return
	# Let the loading screen render before creating the scene.
	await tree.process_frame
	await tree.process_frame
	while true:
		var progress: Array=[]
		var status:=ResourceLoader.load_threaded_get_status(path,progress)
		if status==ResourceLoader.THREAD_LOAD_LOADED:
			break
		if status!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			report_error("Could not load "+level_name)
			return
		if not progress.is_empty():
			bar.value=clampf(float(progress[0]),0.0,0.99)*100.0
		await tree.process_frame
	var packed:=ResourceLoader.load_threaded_get(path) as PackedScene
	if not is_instance_valid(host) or packed==null:
		report_error("Could not prepare "+level_name)
		return
	bar.value=100.0
	await tree.process_frame
	if not is_instance_valid(host):
		report_error("This level is no longer available")
		return
	var next:=packed.instantiate()
	if is_instance_valid(old_level) and old_level.get_parent()==host:
		host.remove_child(old_level)
		old_level.queue_free()
	host.add_child(next)
	await tree.process_frame
	hide()
	running=false
	finished.emit(next)

func report_error(message: String) -> void:
	hide()
	running=false
	failed.emit(message)

func finish_district(next: Node, tree: SceneTree, was_current: bool, state: Dictionary) -> void:
	if was_current:
		tree.current_scene=next
	next.health=state.hp
	next.grenades=int(state.get("grenades",2))
	next.money=state.money
	next.pistol_ammo=state.pistol
	next.rifle_ammo=state.rifle
	next.upgrades=state.get("upgrades",{}).duplicate()
	next.special_ammo=state.get("special_ammo",{}).duplicate()
	next.weapon_collected=state.get("has_rifle",false)
	next.chest_rewards=state.get("rewards",{}).duplicate()
	next.equip(state.equipped)
	next.equip_special(state.get("special_weapon",""))
	if next.district>=2:
		next.save_checkpoint(false)
	next.refresh()
	queue_free()
