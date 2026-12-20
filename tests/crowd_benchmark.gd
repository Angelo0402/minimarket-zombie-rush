extends Node
# Standalone scene, not part of the normal game flow.
const Motion=preload("res://zombie_motion.gd")
const TIERS := [8,16,24,32,48,64,80,96]
var game
var panel: Label
var crowd: Array[Node3D]=[]
var samples: Array[float]=[]
var visibility: Array[int]=[]
var lines: Array[String]=[]
var tier:=-1
var age:=0.0
var global_age:=0.0
var warm:=8.0
var window:=22.0
var previous:=0
var quick:=false
var ended:=false
var shot_cd:=0.0
var refresh_cd:=0.0

func _ready() -> void:
	quick="--quick" in OS.get_cmdline_user_args()
	if quick:
		warm=0.03
		window=0.05
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.wave_mode=false
	add_child(game)
	game.enemy.queue_free()
	game.enemy=null
	game.player.position=Vector3(0,0,19.0)
	game.pitch=-0.049
	game.move_camera()
	var layer:=CanvasLayer.new()
	layer.layer=3
	add_child(layer)
	panel=Label.new()
	panel.position=Vector2(28,63)
	panel.add_theme_font_size_override("font_size",24)
	panel.add_theme_constant_override("outline_size",9)
	panel.add_theme_color_override("font_outline_color",Color("#152130"))
	layer.add_child(panel)
	Engine.max_fps=120
	advance()

func advance() -> void:
	if tier>=0:
		store_tier()
	tier+=1
	if tier>=TIERS.size():
		var report:="\n".join(lines)
		var f:=FileAccess.open("user://crowd_benchmark.txt",FileAccess.WRITE)
		if f:
			f.store_string(report)
		panel.text="PRUEBA COMPLETA   •   p99 de tiempo entre fotogramas\n"+report
		ended=true
		if quick:
			get_tree().quit(0 if lines.size()==TIERS.size() else 1)
		return
	while crowd.size()<TIERS[tier]:
		var zombie:=Node3D.new()
		game.add_child(zombie)
		var index:=crowd.size()
		var kind: String="brute" if index%10==9 else "runner" if index%4==3 else "walker"
		zombie.set_meta("bench_kind",kind)
		zombie.scale=Vector3.ONE*(1.54 if kind=="brute" else 0.91 if kind=="runner" else 1.0)
		game.character(zombie,true,kind)
		crowd.append(zombie)
	age=0.0
	samples.clear()
	visibility.clear()
	previous=0

func _process(dt: float) -> void:
	if ended:
		return
	age+=dt
	global_age+=dt
	shot_cd-=dt
	if shot_cd<=0.0:
		shot_cd=0.34
		game.fire()
	var visible_count:=0
	# Stage rows to keep the characters in the same scene view. Animated
	# geometry and the real scene's rendering are exercised; not final wave AI.
	for i in range(crowd.size()):
		var z:=crowd[i]
		var row:=i/8
		var col:=i%8
		var phase:=global_age*1.85+0.39*float(i)
		z.position=Vector3((float(col)-3.5)*1.22+0.15*sin(phase),0,11.25+float(row)*0.53+0.13*cos(phase))
		z.rotation.y=0.20*sin(phase*0.7)
		z.rotation.x=-0.14*pow(maxf(0.0,sin(phase*1.4)),14.0)
		Motion.animate(z,z.get_meta("bench_kind"),0.73+0.17*sin(phase),-1.0,0.0,dt)
		if game.camera.is_position_in_frustum(z.position+Vector3.UP):
			visible_count+=1
	var now:=Time.get_ticks_usec()
	if previous>0 and age>=warm:
		samples.append(float(now-previous)*0.001)
		visibility.append(visible_count)
	previous=now
	refresh_cd-=dt
	if refresh_cd<=0.0:
		refresh_cd=0.30
		panel.text="PRUEBA   •   %d en escena / %d en cámara   •   %d FPS instantáneos\n%s\n%s" % [crowd.size(),visible_count,Engine.get_frames_per_second(),"Calentando esta ronda" if age<warm else "Midiendo esta ronda","\n".join(lines)]
	if age>=warm+window and samples.size()>=2:
		advance()

func store_tier() -> void:
	samples.sort()
	visibility.sort()
	var p99:=samples[clampi(ceili(samples.size()*0.99)-1,0,samples.size()-1)]
	var sum:=0.0
	for t in samples:
		sum+=t
	var fps:=1000.0/maxf(0.001,sum/samples.size())
	var in_view:=visibility[visibility.size()/2]
	var line:="%02d en escena / %02d en cámara • %5.1f FPS media • p99 %5.2f ms" % [crowd.size(),in_view,fps,p99]
	lines.append(line)
	print("CROWD ",line," samples=",samples.size()," renderer=",RenderingServer.get_current_rendering_method()," viewport=",get_viewport().get_visible_rect().size)
