extends SceneTree
## Run with isolated XDG_DATA_HOME to avoid touching a real player's profile.
const Profile = preload("res://wardrobe/wardrobe_profile.gd")
var checks := {}
var g
var rig: Skeleton3D
var shell: MeshInstance3D
var fit
func _initialize() -> void:
	call_deferred("run")

func settle() -> void:
	for i in 6:
		await process_frame

func organic_only() -> bool:
	if not shell.is_visible_in_tree() or not g.pistol_mesh.is_visible_in_tree():
		return false
	for mount in rig.get_children():
		if not mount is BoneAttachment3D:
			continue
		for geo in mount.find_children("*","GeometryInstance3D",true,false):
			var cursor: Node = geo
			while cursor != mount and not cursor.has_meta("held_item"):
				cursor=cursor.get_parent()
			if cursor==mount and geo.is_visible_in_tree() and (geo.layers & g.camera.cull_mask)!=0:
				print("unexpected second layer ",geo.get_path())
				return false
	return true

func shop_only() -> bool:
	var shop=g.player.get_node("ShopReferenceOutfit")
	return shop.indoors and not shell.is_visible_in_tree() and not shop.pieces.is_empty() and shop.pieces[0].is_visible_in_tree() and g.pistol_mesh.is_visible_in_tree()

func walk_to(target: Vector3) -> bool:
	for i in 420:
		var diff: Vector3=target-g.player.position
		diff.y=0
		if diff.length()<0.2:
			break
		var heading: Vector3=Basis(Vector3.UP,-g.yaw)*diff.normalized()
		g.stick=Vector2(heading.x,heading.z)
		await process_frame
	g.stick=Vector2.ZERO
	await settle()
	return Vector2(g.player.position.x-target.x,g.player.position.z-target.z).length()<0.25

func run() -> void:
	if Profile.read().manual:
		push_error("Use an isolated user data directory with the default profile")
		quit(1)
		return
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	await settle()
	rig=g.player.get_node("CharacterSkeleton")
	shell=rig.get_node_or_null("OrganicSurvivorSkin") as MeshInstance3D
	fit=g.player.get_node("WardrobeFit")
	if not shell or not shell.skin or not shell.mesh:
		push_error("Playable Title→D1 hero has no skinned organic shell")
		quit(1)
		return
	checks.spawn_default=not fit.state.manual and organic_only()
	checks.walk_in=await walk_to(Vector3(0,0,7.8))
	checks.inside_default=shop_only()
	var custom: Dictionary=Profile.defaults()
	custom.manual=true
	custom.styles.top=1
	fit.apply(custom)
	await settle()
	checks.manual=fit.state.manual and not shell.is_visible_in_tree() and not fit.pieces.top.is_empty() and fit.pieces.top[0].is_visible_in_tree() and g.pistol_mesh.is_visible_in_tree()
	fit.apply(Profile.defaults())
	await settle()
	checks.cleared=not fit.state.manual and shop_only()
	checks.walk_out=await walk_to(Vector3(0,0,13.0))
	checks.outside_default=organic_only()
	print("HERO_APPEARANCE_HEADLESS ",checks)
	quit(1 if checks.values().has(false) else 0)
