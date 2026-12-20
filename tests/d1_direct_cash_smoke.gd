extends SceneTree
func _initialize(): call_deferred("go")
func clear(g):
 g.wave_queue.clear()
 for a in g.wave_actors: a.queue_free()
 g.wave_actors.clear()
func spawn(g,kind,p):
 g.spawn_wave_actor(kind,p,0)
 var actor:Node3D=g.wave_actors.back()
 g.ZombieGroundEntry.step(actor,1.0)
 return actor
func go():
 var g=load("res://main.tscn").instantiate()
 g.wave_mode=true
 g.district=1
 root.add_child(g)
 g.intro_playing=false
 g.set_process(false)
 clear(g)
 g.wave=6
 var a=spawn(g,"walker",Vector3(-4.0,0,19.0))
 var b=spawn(g,"walker",Vector3(4.0,0,18.0))
 var c=spawn(g,"brute",Vector3(6.0,0,27.0))
 var d=spawn(g,"runner",Vector3(-8.0,0,25.0))
 var cash:int=g.money
 g.hit_wave_enemy(a,a.position+Vector3.UP*1.6,1,Vector3.ZERO,"pistol")
 assert(g.money==cash and not a.has_meta("solo_kill_cash_paid"))
 g.hit_wave_enemy(a,a.position+Vector3.UP*1.6,99,Vector3.ZERO,"pistol")
 assert(g.money==cash+10 and g.mobile_combat_hud.coins==cash+10 and a.get_meta("solo_kill_cash_paid"))
 g.hit_wave_enemy(b,b.position+Vector3.UP*0.6,99,Vector3.ZERO,"pistol")
 assert(g.money==cash+20)
 g.hit_wave_enemy(a,a.position+Vector3.UP,99,Vector3.ZERO,"pistol")
 assert(g.money==cash+20)
 g.hit_wave_enemy(d,d.position+Vector3.UP,3,Vector3.ZERO,"",&"grenade")
 assert(g.money==cash+20 and d.get_meta("kind")=="crawler")
 g.hit_wave_enemy(d,d.position+Vector3.UP*.3,3,Vector3.ZERO,"pistol")
 assert(g.money==cash+30)
 g.hit_wave_enemy(c,c.position+Vector3.UP,99)
 assert(g.money==cash+55)
 g.wave=10
 g.dog_round.begin(10)
 var dog=spawn(g,"dog",Vector3(0,0,26.0))
 g.hit_wave_enemy(dog,dog.position+Vector3.UP*0.55,99)
 assert(g.money==cash+65 and g.ammo_drops.any(func(n):return n.has_meta("guaranteed_dog_ammo")))
 await create_timer(.65).timeout
 assert(g.drops.is_empty() and g.money==cash+65)
 var other=load("res://levels/service_lot.tscn").instantiate()
 root.add_child(other)
 other.intro_playing=false
 other.set_process(false)
 clear(other)
 var legacy=spawn(other,"walker",Vector3(0,0,14.0))
 other.hit_wave_enemy(legacy,legacy.position+Vector3.UP,99)
 assert(other.money==0)
 await create_timer(.55).timeout
 assert(other.drops.size()==1 and other.money==0)
 print("D1 DIRECT CASH PASS: $65, no D1 kill coins, D2 token preserved")
 quit()
