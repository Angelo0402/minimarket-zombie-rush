extends SceneTree
const WaveVisual:=preload("res://coop/developer_d1_wave_visual.gd")
func _initialize()->void:
	call_deferred("run")

func run()->void:
	var host:Node3D=load("res://main.tscn").instantiate()
	var guest:Node3D=load("res://main.tscn").instantiate()
	assert(host.configure_developer_entry("hero_a",0))
	assert(guest.configure_developer_entry("hero_b",0))
	var host_view:=SubViewport.new()
	var guest_view:=SubViewport.new()
	host_view.own_world_3d=true
	guest_view.own_world_3d=true
	root.add_child(host_view)
	root.add_child(guest_view)
	host_view.add_child(host)
	guest_view.add_child(guest)
	var okay:=WaveVisual.start_host(host)
	var ids:Dictionary={}
	var mirrors:Dictionary={}
	var saw_sink:=false
	var final_rows:Array[Dictionary]=[]
	for i in 550:
		var rows:=WaveVisual.gather(host,ids)
		for row in rows:
			okay=okay and WaveVisual.valid_row(row)
			var mirror:=mirrors.get(int(row.id)) as Node3D
			if mirror==null:
				mirror=WaveVisual.build_mirror(guest,row)
				mirrors[int(row.id)]=mirror
			else:
				WaveVisual.apply_mirror(guest,mirror,row,1.0/60.0)
			if float(row.entry)>=0.0:
				saw_sink=saw_sink or mirror.get_node("Body").position.y< -0.1
		final_rows=rows
		WaveVisual.advance_host(host,1.0/60.0)
	okay=okay and final_rows.size()==4 and host.wave_queue.is_empty() and mirrors.size()==4 and guest.wave_actors.is_empty() and guest.wave_queue.is_empty()
	okay=okay and saw_sink and host.tick==0.0 and guest.tick==0.0 and host.money==0 and guest.money==0 and host.health==100 and guest.health==100 and host.wave==1
	print("D1 WAVE OBSERVATION ",okay," ids=",ids.values()," guest=",mirrors.keys()," entry_visual=",saw_sink)
	host_view.queue_free()
	guest_view.queue_free()
	await process_frame
	await process_frame
	quit(0 if okay else 1)
