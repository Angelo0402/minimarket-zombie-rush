extends SceneTree
const Settings=preload("res://menu/control_settings.gd")

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var shoulder:=OS.get_cmdline_user_args().has("shoulder")
	var f:=ConfigFile.new()
	var read_ok:=f.load(Settings.SETTINGS_PATH)==OK
	var p:=Settings.read_top_down(f)
	var g:Node=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var proper:bool=read_ok and p==not shoulder and g.top_down==p and (g.camera.projection==Camera3D.PROJECTION_ORTHOGONAL)==p
	print("CAMERA_FRESH_PROCESS read=",read_ok," top_down=",p," proper=",proper)
	quit(0 if proper else 1)
