extends SceneTree
const LEVELS:=["res://main.tscn","res://levels/service_lot.tscn","res://levels/frozen_depot.tscn","res://levels/boiler_tunnels.tscn","res://levels/freight_yard.tscn","res://levels/neon_arcade.tscn","res://levels/metro_station.tscn","res://levels/rooftop_relay.tscn"]
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var all_ok:=true
	for d in range(1,LEVELS.size()+1):
		var scene:PackedScene=load(LEVELS[d-1])
		var g=scene.instantiate()
		root.add_child(g)
		g.set_process(false)
		await process_frame
		var total:=0
		var high:=0
		var here_ok:=true
		for w in range(1,4):
			var wave_start:int=g.wave
			var before:int=g.enemies_downed
			var expected:int=([4,6,8][w-1]+d-1) if d<=4 else ([[6,9,10],[6,9,10],[7,9,10],[7,9,11]][d-5][w-1])
			g.update_horde(0.1)
			here_ok=here_ok and g.wave_actors.size()==[2,3,3][w-1]
			for j in range(8):
				var prev: Array=g.wave_actors.duplicate()
				g.update_horde(3.0)
				for enemy in g.wave_actors:
					if not enemy in prev:
						here_ok=here_ok and g.player.position.distance_to(enemy.position)>=4.0
				high=maxi(high,g.wave_actors.size())
			for j in range(30):
				var was_queued:bool=not g.wave_queue.is_empty()
				for enemy in g.wave_actors.duplicate():
					g.hit_wave_enemy(enemy,enemy.position+Vector3.UP,99)
				if was_queued:
					here_ok=here_ok and not g.wave_cleared and g.wave_delay<0.0 and g.wave==wave_start
				if g.wave_queue.is_empty():
					break
				g.update_horde(3.0)
			var actual:int=g.enemies_downed-before
			here_ok=here_ok and expected==actual
			total+=actual
			if w<3:
				here_ok=here_ok and g.wave_delay>0.0 and not g.wave_cleared
				g.process_wave(2.4)
				here_ok=here_ok and g.wave==w+1
			else:
				here_ok=here_ok and g.wave_cleared
		print("HORDE district=",d," total=",total," peak=",high," pass=",here_ok)
		all_ok=all_ok and here_ok and high==g.HORDE_CAP
		g.queue_free()
		await process_frame
	quit(0 if all_ok else 1)
