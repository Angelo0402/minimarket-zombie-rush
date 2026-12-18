extends SceneTree

var t:=0.0
var phase:=0
var g:Node
var intro_seen:=false
var active_seen:=false
var lingering_seen:=false
var last_blast:=false
var cover:Node

func _initialize()->void:
	call_deferred("launch")

func launch()->void:
	cover=(load("res://menu/title.tscn") as PackedScene).instantiate()
	root.add_child(cover)
	current_scene=cover
	process_frame.connect(frame)

func face(target:Vector3)->void:
	var d:Vector3=target-g.player.position
	var r:=Vector2(d.x,d.z).length()
	g.yaw=atan2(-d.x,-d.z)+asin(clampf(0.92/maxf(0.94,r),-0.97,0.97))
	var depth:=sqrt(maxf(r*r-0.92*0.92,0.1))+2.92
	g.pitch=clampf((1.07+(target.y-2.48)*10.0/depth)/11.0,-0.27,0.26)
	g.move_camera()

func frame()->void:
	t+=1.0/30.0
	if phase==0 and t>=1.24:
		phase=1
		cover.play.pressed.emit()
	if phase<1 or not is_instance_valid(current_scene):
		return
	g=current_scene
	if g.get("district")==1:
		intro_seen=intro_seen or g.intro_playing
		if phase==1 and t>4.27 and not g.intro_playing:
			phase=2
			g.player.position=Vector3(0,0,18.05)
			g.wave_actors[0].position=Vector3(-0.32,0,14.55)
			g.wave_actors[1].position=Vector3(1.9,0,13.3)
			g.upgrades["flame"]=true
			g.special_ammo["flame"]=14
			g.equip_special("flame")
			face(g.wave_actors[0].position+Vector3.UP*1.0)
			g.shoot_mouse=true
		if phase==2 and t>=4.82:
			active_seen=g.fx.active
			g.shoot_mouse=false
			phase=3
		if phase==3 and t>=5.47:
			lingering_seen=not g.fx.active and not g.fx.burned.is_empty()
			phase=4
			g.player.position=Vector3(0,0,18.5)
			if g.wave_actors.size()<2:
				g.wave=2
				g.start_wave()
			g.wave_actors[0].position=Vector3(-0.7,0,12.7)
			g.wave_actors[1].position=Vector3(0.9,0,13.0)
			g.yaw=0.0
			g.pitch=-0.10
			g.move_camera()
			g.throw_grenade()
		if phase==4 and t>=7.53:
			last_blast=g.fx.blasts==1
			g.money=46
			phase=5
			g.load_next_district()
	elif g.get("district")==2 and is_instance_valid(g.chest):
		if phase==5:
			phase=6
			g.set_process(false)
			g.player.position=g.chest.position+Vector3(0,0,1.28)
			face(g.chest.position+Vector3.UP*0.3)
			g.chest.interact()
		if phase==6 and t>11.06:
			phase=7
			g.chest.interact()
		if t>12.82:
			var ok:bool=intro_seen and active_seen and lingering_seen and last_blast and g.chest.claimed
			print("MILESTONE CLIP ",ok," intro=",intro_seen," stream=",active_seen," burning=",lingering_seen," blast=",last_blast," chest=",g.chest.claimed)
			quit(0 if ok else 1)
	if t>16.0:
		quit(1)
