extends SceneTree
## Ventana tablas PRUEBA: tear, crossing bloquea, lease unico, +$10 una vez.
const Barricade:=preload("res://coop/window_barricade.gd")
var fails:Array[String]=[]
func check(n:String,c:bool)->void:
	print("WINDOW ",n,"=",c)
	if not c: fails.append(n)
func _initialize()->void:
	var b=Barricade.new(); root.add_child(b)
	check("entry_outside",b.entry_point.z<-2.0)
	check("tear",b.tear_board() and b.boards==2)
	b.set_crossing(true)
	check("crossing_blocks",not b.try_acquire(1))
	b.set_crossing(false)
	check("lease_one",b.try_acquire(1) and not b.try_acquire(2))
	var r:Dictionary=b.commit(1)
	check("pay10_once",r.ok and b.wallet(1)==10 and b.boards==3)
	check("no_double",not b.commit(1).ok and b.wallet(1)==10)
	check("other_peer_own",b.try_acquire(2) and b.commit(2).ok and b.wallet(2)==10)
	while b.boards<5:
		b.try_acquire(1); b.commit(1)
	check("full_no_pay",not b.try_acquire(1))
	print("WINDOW RESULT ", "PASS" if fails.is_empty() else "FAIL "+str(fails))
	quit(0 if fails.is_empty() else 1)
