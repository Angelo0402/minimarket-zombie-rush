extends Node
const OrganicMesh := preload("res://art/player/organic_survivor_mesh.gd")

var actor: Node3D
var shell: MeshInstance3D
var shop: Node
var day: Node
var classic: Array[GeometryInstance3D] = []
var layer_masks: Array[int] = []
var organic_active := false

static func install(target: Node3D, rig: Skeleton3D) -> bool:
	if rig == null or rig.get_parent() != target:
		return false
	if target.has_node("OrganicPresentation"):
		return true
	var skin := OrganicMesh.build(rig)
	if skin == null or skin.mesh == null or skin.skin == null:
		if skin != null:
			skin.free()
		return false
	skin.hide()
	rig.add_child(skin)
	var selector = load("res://levels/hero_original_visual.gd").new()
	selector.name = "OrganicPresentation"
	selector.process_priority = 100
	selector.actor = target
	selector.shell = skin
	selector.shop = target.get_node_or_null("ShopReferenceOutfit")
	selector.day = target.get_node_or_null("DayReferenceOutfit")
	for mount in rig.get_children():
		if not mount is BoneAttachment3D or not String(mount.name).begins_with("Visual_"):
			continue
		for piece in mount.get_children():
			if piece is GeometryInstance3D and not piece.has_meta(&"held_item") and not piece.has_meta(&"wardrobe_visual"):
				selector.classic.append(piece)
				selector.layer_masks.append(piece.layers)
	target.add_child(selector)
	selector.refresh_visuals()
	return true

func _process(_dt: float) -> void:
	refresh_visuals()

func refresh_visuals() -> void:
	var show_organic := not bool(actor.get_meta(&"wardrobe_manual", false))
	if shop != null and bool(shop.get("indoors")):
		show_organic = false
	if day != null and bool(day.get("active")):
		show_organic = false
	if show_organic == organic_active:
		return
	organic_active = show_organic
	# Mask only the render layers: three independent wardrobe controllers still
	# own their exact visibility flags, even on a same-frame zone/style switch.
	for i in range(classic.size()):
		classic[i].layers = 0 if organic_active else layer_masks[i]
	shell.visible = organic_active
