extends SceneTree
func _initialize(): call_deferred("go")
func clear(g):
 g.wave_queue.clear()
 for a in g.wave_actors: a.queue_free()
 g.wave_actors.clear()
func go():
 var g=load("res://main.tscn").instantiate()
 g.wave_mode=true
 g.district=1
 root.add_child(g)
 g.intro_playing=false
 g.set_process(false)
 clear(g)
 g.wave=6
 g.reset_ammo_drop_budget()
 g.money=77
 g.armor=19
 var rng:=RandomNumberGenerator.new()
 var winning_seed:=-1
 var losing_seed:=-1
 for s in 100:
  rng.seed=s
  if rng.randi_range(1,1000)<=g.AMMO_ROLL_PER_1000:
   winning_seed=s
  else:
   losing_seed=s
 assert(winning_seed>=0 and losing_seed>=0)
 var site:=Vector3(0,0,24.2)
 g.ammo_drop_rng.seed=losing_seed
 assert(not g._maybe_drop_d1_ammo(site) and g.ammo_drops.is_empty())
 for i in 3:
  g.ammo_drop_rng.seed=winning_seed
  assert(g._maybe_drop_d1_ammo(site))
  var crate:Node3D=g.ammo_drops.back()
  assert(crate.get_meta("ammo_origin_wave")==6 and is_equal_approx(crate.get_meta("ammo_expires_at")-g.tick,30.0))
  assert(crate.find_children("*","Label3D",true,false).is_empty())
  g.player.position=Vector3(crate.position.x,0,crate.position.z)
  g.pistol_ammo=0
  g.update_ammo_drops(0)
  assert(g.pistol_ammo==g.PISTOL_CAPACITY and g.ammo_drops.is_empty() and g.money==77 and g.armor==19)
 g.ammo_drop_rng.seed=winning_seed
 assert(not g._maybe_drop_d1_ammo(site) and g.ammo_generated_this_wave==3)
 g.wave=7
 g.reset_ammo_drop_budget()
 g.ammo_drop_rng.seed=winning_seed
 assert(g._maybe_drop_d1_ammo(site))
 var expiration:float=g.ammo_drops[0].get_meta("ammo_expires_at")
 g.player.position=Vector3(3,0,18)
 g.tick=expiration-0.01
 g.update_ammo_drops(0)
 assert(g.ammo_drops.size()==1)
 g.tick=expiration
 g.update_ammo_drops(0)
 assert(g.ammo_drops.is_empty() and g.ammo_generated_this_wave==1)
 g.wave=10
 g.dog_round.begin(10)
 g.reset_ammo_drop_budget()
 assert(not g._maybe_drop_d1_ammo(site) and not g.spawn_ammo_drop(site))
 g.spawn_wave_actor("dog",site,0)
 var dog:Node3D=g.wave_actors.back()
 g.hit_wave_enemy(dog,dog.position+Vector3.UP*.5,99)
 assert(g.ammo_drops.size()==1 and g.ammo_generated_this_wave==1 and not g.dog_round.active)
 assert(g.ammo_drops[0].get_meta("guaranteed_dog_ammo") and not g.spawn_ammo_drop(site,true))
 print("AMMO BUDGET PASS: random miss/hit, cap3 after pickup, 30s expiry, exactly one last dog, no cash/armor mutation on refill")
 quit()
