extends SceneTree

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var g:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var h=g.mobile_combat_hud
	var regs:Array=h.regions()
	var world:=root.get_visible_rect()
	var a:Rect2=regs[0]
	var b:Rect2=regs[1]
	var c:Rect2=regs[2]
	var start:Rect2=g.pause_panel.start_button.get_global_rect()
	var trigger:Vector2=g.fire_button_center()
	var in_bounds:bool=world.encloses(a.grow(8)) and world.encloses(b.grow(8)) and world.encloses(c.grow(8))
	var separated:bool=not a.intersects(b) and not b.intersects(c) and not a.intersects(c)
	var button_clear:bool=not a.intersects(start) and not b.intersects(start) and not c.intersects(start) and c.end.y<trigger.y-90.0
	var font:Font=h.get_theme_default_font()
	var text_clear:bool=font.get_string_size("FLAMETHROWER",HORIZONTAL_ALIGNMENT_LEFT,-1,17).x<143.0 and font.get_string_size("NEXT WAVE   3 s",HORIZONTAL_ALIGNMENT_LEFT,-1,26).x<230.0 and font.get_string_size("LOW HEALTH",HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+font.get_string_size("25",HORIZONTAL_ALIGNMENT_LEFT,-1,31).x<148.0
	g.health=25
	g.money=132
	g.upgrades["flame"]=true
	g.special_ammo["flame"]=3
	g.equip_special("flame")
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.wave_delay=2.0
	g.announce("WAVE 1 CLEARED")
	g.refresh()
	var values:bool=h.hit_points==25 and h.coins==132 and h.weapon=="FLAMETHROWER" and h.ammo_warning()=="LOW AMMO" and h.next_wave_seconds==2
	# Regression (2026-12-18): HD heart/coin icons shipped hollow (chroma ate the
	# fill) and read as clipped outlines. Center pixels must be opaque.
	var icons_solid:=true
	for icon_name in ["heart","coin"]:
		var tex:Texture2D=load("res://hud_hd/"+icon_name+".png")
		var img:=tex.get_image()
		icons_solid=icons_solid and img.get_pixel(img.get_width()/2,img.get_height()/2).a>0.8
	var flags:Array[bool]=[in_bounds,separated,button_clear,text_clear,values,icons_solid]
	print("HUD LAYOUT ",h.size," ",flags)
	if DisplayServer.get_name()!="headless":
		await process_frame
		await RenderingServer.frame_post_draw
		var tag:="wide" if float(world.size.x)/world.size.y>2.0 else "standard"
		var path:="../hud24_capture/"+tag+".png"
		var err:=root.get_texture().get_image().save_png(path)
		flags.append(err==OK)
	quit(1 if flags.has(false) else 0)
