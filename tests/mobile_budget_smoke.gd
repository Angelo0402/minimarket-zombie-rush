extends SceneTree
## Phone live-cap math. Headless does not move the budget by itself.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var night: Node3D = (load("res://levels/night_combat.gd") as GDScript).new() as Node3D
	var stayed: bool = int(night.get("live_budget")) == 16
	night.note_frame(0.040)
	stayed = stayed and int(night.get("live_budget")) == 16
	for i in 12:
		night.consider_budget(22.0, 0.6)
	var dropped: bool = int(night.get("live_budget")) == 8
	for i in 12:
		night.consider_budget(16.7, 0.6)
	var restored: bool = int(night.get("live_budget")) == 16
	night.set("live_budget", 8)
	night.set("budget_cool", 0.0)
	night.consider_budget(30.0, 0.6)
	var floor_holds: bool = int(night.get("live_budget")) == 8
	var ok := stayed and dropped and restored and floor_holds
	print("BUDGET stayed=", stayed, " dropped=", dropped, " restored=", restored, " floor=", floor_holds, " pass=", ok)
	night.free()
	quit(0 if ok else 1)
