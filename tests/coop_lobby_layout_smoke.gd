extends SceneTree
# Run twice with --resolution 1560x720 / 1280x720. Verifies native controls, NOT two-phone play.
var issues:Array[String]=[]
func _initialize():
	call_deferred("run")
func verify(ok:bool, reason:String):
	if not ok: issues.append(reason)
func button(root_node:Node, caption:String)->Button:
	for b in root_node.find_children("*","Button",true,false):
		if b.text.strip_edges().to_upper()==caption: return b
	return null
func tinted(c:Color)->bool:
	return c.g>0.55 and c.b>0.55 and minf(c.g,c.b)>c.r*1.23
func cyan(b:Button)->bool:
	if tinted(b.modulate) or tinted(b.self_modulate): return true
	for state in ["normal","pressed" if b.button_pressed else "normal"]:
		var s=b.get_theme_stylebox(state)
		if s is StyleBoxFlat and (tinted(s.bg_color) or (s.get_border_width(SIDE_TOP)>0 and tinted(s.border_color))): return true
	return tinted(b.get_theme_color("font_pressed_color" if b.button_pressed else "font_color"))
func run():
	var args:=OS.get_cmdline_user_args()
	var dims:=Vector2i(1560,720)
	if args.size()>0 and args[0]=="1280":dims=Vector2i(1280,720)
	root.size=dims
	root.content_scale_size=dims
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.multiplayer_button.pressed.emit()
	await scene_changed
	for i in 4: await process_frame
	var g=current_scene
	verify(g.from_menu and g.role=="menu","Multiplayer did not enter idle menu lobby")
	var h:Button=g.host_button
	var f:Button=g.find_button
	var r=button(g,"READY")
	var back=button(g,"BACK")
	if not (h and f and r and back):
		print("FAIL missing HOST/FIND MATCH/READY/BACK")
		quit(1)
		return
	var wardrobe:GridContainer=null
	for grid in g.find_children("*","GridContainer",true,false):
		if grid.find_children("*","Button",true,false).size()==5: wardrobe=grid
	if not wardrobe:
		print("FAIL no grid with 5 buttons")
		quit(1)
		return
	var picks=wardrobe.find_children("*","Button",true,false)
	var actor_ids={}
	var shell=g.find_child("LobbyLayout",true,false) as Control
	var header=g.find_child("Header",true,false) as Control
	var seats=g.find_child("SeatsContainer",true,false) as Control
	var stage=g.find_child("Stage",true,false) as Control
	var actions=g.find_child("Actions",true,false) as Control
	var ward=g.find_child("WardrobePanel",true,false) as Control
	var fb=button(g,"FEEDBACK")
	verify(shell!=null and header!=null and seats!=null and stage!=null and actions!=null and ward!=null and fb!=null,"missing required layout regions / feedback")
	if shell:
		verify(is_equal_approx(shell.anchor_left,0) and is_equal_approx(shell.anchor_top,0) and is_equal_approx(shell.anchor_right,1) and is_equal_approx(shell.anchor_bottom,1),"Layout is not full rect")
	if seats:
		for i in range(1,5): verify(seats.find_child("Seat"+str(i),true,false)!=null,"missing Seat"+str(i))
	if stage:
		verify(stage.find_child("CharacterPreview",true,false)!=null and stage.find_child("SubViewport",true,false)!=null,"missing live stage preview")
	if actions and stage: verify(actions.get_global_rect().get_center().x>stage.get_global_rect().get_center().x,"actions not on right")
	var regions:Array=[header,seats,stage,actions,ward]
	for i in regions.size():
		if not regions[i]: continue
		for j in i:
			if regions[j]: verify(not regions[i].get_global_rect().intersects(regions[j].get_global_rect()),"region overlap "+str(regions[i].name)+"/"+str(regions[j].name))
	var controls:Array=[h,f,r,back]
	if fb: controls.append(fb)
	controls.append_array(picks)
	var view:Rect2=g.get_viewport().get_visible_rect()
	for i in controls.size():
		var a:Button=controls[i]
		if not a.is_visible_in_tree(): continue
		var rect=a.get_global_rect()
		verify(rect.has_area() and view.encloses(rect),"offscreen "+a.text+" "+str(rect))
		for j in range(i):
			var other:Button=controls[j]
			if other.is_visible_in_tree(): verify(not rect.intersects(other.get_global_rect()),"overlap "+a.text+"/"+other.text)
	for b in picks:
		b.pressed.emit()
		await process_frame
		var id:String=g.my_character
		verify(not actor_ids.has(id),"duplicate id "+id)
		actor_ids[id]=true
		if b.has_meta("character_id"): verify(str(b.get_meta("character_id"))==id,"button ID mismatch")
		var selected:int=0
		for other in picks:
			if cyan(other): selected+=1
		verify(cyan(b) and selected==1,"not uniquely cyan: "+id)
	verify(actor_ids.size()==5,"expected 5 selectable IDs")
	h.pressed.emit()
	await process_frame
	var seat:Dictionary=g.session.seat_of(1)
	verify(g.role=="host" and not seat.is_empty() and g.multiplayer.has_multiplayer_peer(),"no native host")
	verify(not bool(seat.get("ready",true)),"host auto-ready")
	# Authoritative four-seat fixture: verifies layout with all slots without
	# claiming four physical network clients. Separate loopback uses two.
	verify(g.session.join(2,"operator_black",1)=="","fixture seat 2")
	verify(g.session.join(3,"operator_gray",1)=="","fixture seat 3")
	verify(g.session.join(4,"operator_olive",1)=="","fixture seat 4")
	g._refresh()
	await process_frame
	var avatars:int=0
	for holder in g.avatars:
		if holder.visible and holder.get_child_count()==1:avatars+=1
	verify(avatars==4 and g.session.seats.size()==4,"all four live stage avatars")
	var local_id:String=g.session.seat_of(1)["character"]
	g._choose_character("operator_black")
	verify(g.session.seat_of(1)["character"]==local_id and g.my_character==local_id,"duplicate skin incorrectly accepted")
	r.pressed.emit()
	verify(bool(g.session.seat_of(1).get("ready",false)),"READY did not set host ready")
	g._choose_character("operator_sand")
	verify(g.session.seat_of(1)["character"]==local_id and g.my_character==local_id,"ready lock failed")
	r.pressed.emit()
	verify(not bool(g.session.seat_of(1).get("ready",true)),"second READY did not unset")
	back.pressed.emit()
	await scene_changed
	verify(current_scene.scene_file_path=="res://menu/title.tscn","BACK route")
	verify(not current_scene.multiplayer.has_multiplayer_peer(),"socket still attached")
	print("LOBBY QA ", view, " IDs=",actor_ids.keys()," issues=",issues)
	quit(0 if issues.is_empty() else 1)
