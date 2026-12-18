extends SceneTree
const Knife := preload("res://coop/knife.gd")
var fails: Array[String] = []
func check(n:String,c:bool)->void:
	print("KNIFE ",n,"=",c)
	if not c: fails.append(n)
func _initialize()->void:
	var k=Knife.new()
	check("hit_damage", k.swing(1,"m","r1",0.0,false,1.2,0.9).damage==2)
	check("replay_no_double", k.swing(1,"m","r1",0.1,false,1.2,0.9).damage==0)
	check("cooldown", not k.swing(1,"m","r2",0.2,false,1.2,0.9).ok)
	check("range_miss", k.swing(1,"m","r3",1.0,false,3.0,0.9).damage==0)
	check("arc_miss", k.swing(1,"m","r4",2.0,false,1.2,0.0).damage==0)
	check("downed_no", not k.swing(2,"m","r5",2.0,true,1.2,0.9).ok)
	check("other_peer_ok", k.swing(2,"m","r6",2.0,false,1.2,0.9).damage==2)
	print("KNIFE RESULT ","PASS" if fails.is_empty() else "FAIL "+str(fails))
	quit(0 if fails.is_empty() else 1)
