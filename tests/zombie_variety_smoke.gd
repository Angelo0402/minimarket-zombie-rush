extends SceneTree
## Bloque3 Arte: Polyy CC0 pools cycle every silhouette per kind,
## normalized to one target height per kind, clips playing.
const HEIGHTS:={"zombie_grocer":1.85,"zombie_red_dress":1.65,"zombie_cop":1.80,"zombie_chef":1.85,"zombie_butcher":1.85,"zombie_overalls":1.25,"zombie_runner":1.80,"zombie_red_hoodie":1.30,"zombie_brute":1.95,"zombie_bloater":1.75}
const FACTORS:={"zombie_red_dress":0.96,"zombie_overalls":0.92,"zombie_red_hoodie":0.98,"zombie_bloater":0.96}
const TARGET:={"walker":1.78,"runner":1.62,"brute":2.25}

func run()->void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var plan:=[["walker",6],["runner",2],["brute",2]]
	var seen:={}
	var heights_ok:=true
	var clips_ok:=true
	var x:=0.0
	for entry in plan:
		var kind:String=entry[0]
		seen[kind]=[]
		for i in range(int(entry[1])):
			g.spawn_wave_actor(kind,Vector3(x,0,15),i)
			x+=2.0
			var a:Node3D=g.wave_actors[g.wave_actors.size()-1]
			var model_name:String=str(a.get_meta("glb_model",""))
			if not seen[kind].has(model_name): seen[kind].append(model_name)
			if not bool(a.get_meta("is_glb",false)) or not HEIGHTS.has(model_name):
				heights_ok=false
			else:
				var body:Node3D=a.get_node("Body")
				var final_h:float=a.scale.x*body.scale.x*float(HEIGHTS[model_name])
				var want:float=float(TARGET[kind])*float(FACTORS.get(model_name,1.0))
				if absf(final_h-want)>0.05: heights_ok=false
				var ap:=body.find_child("AnimationPlayer",true,false) as AnimationPlayer
				if ap==null or not ap.is_playing() or not ["Zombie Shamble","Zombie Drag","Zombie Reach"].has(ap.current_animation):
					clips_ok=false
	var checks:={}
	checks["walker_silhouettes_6"]=seen["walker"].size()==6
	checks["runner_silhouettes_2"]=seen["runner"].size()==2
	checks["brute_silhouettes_2"]=seen["brute"].size()==2
	checks["heights_normalized"]=heights_ok
	checks["clips_playing"]=clips_ok
	print("ZOMBIE VARIETY ",seen," ",checks)
	var ok:=not checks.values().has(false)
	print("ZOMBIE VARIETY RESULT ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)

func _initialize()->void:
	call_deferred("run")
