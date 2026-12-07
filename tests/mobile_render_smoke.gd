extends Node

func _ready() -> void:
	var map := preload("res://scenes/maps/forest.tscn").instantiate()
	map.name = "MobileRenderSmokeMap"
	add_child(map)
	await get_tree().process_frame
	await get_tree().process_frame
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		push_error("MOBILE_RENDER_SMOKE_FAIL: no active Camera3D after map boot")
		get_tree().quit(1)
		return
	var player := map.get_node_or_null("Player") as Node3D
	if player == null:
		push_error("MOBILE_RENDER_SMOKE_FAIL: Player node missing")
		get_tree().quit(1)
		return
	if camera.global_position.y < player.global_position.y + 0.8:
		push_error("MOBILE_RENDER_SMOKE_FAIL: camera is too close to ground/player feet")
		get_tree().quit(1)
		return
	if map.get_node_or_null("Terrain") == null or map.get_node_or_null("WorldEnvironment") == null:
		push_error("MOBILE_RENDER_SMOKE_FAIL: terrain or WorldEnvironment missing")
		get_tree().quit(1)
		return

	var visual := player.get_node_or_null("Rig/PlayerSoldier")
	if visual == null:
		push_error("MOBILE_RENDER_SMOKE_FAIL: imported PlayerSoldier visual is missing")
		get_tree().quit(1)
		return
	var skeleton := _find_skeleton(visual)
	if skeleton == null:
		push_error("MOBILE_RENDER_SMOKE_FAIL: humanoid Skeleton3D is missing")
		get_tree().quit(1)
		return
	var hand_socket := visual.find_child("RightHandAttachment", true, false)
	if hand_socket == null:
		push_error("MOBILE_RENDER_SMOKE_FAIL: right-hand attachment was not created")
		get_tree().quit(1)
		return
	var anim := _find_animation_player(visual)
	if anim == null:
		push_error("MOBILE_RENDER_SMOKE_FAIL: imported soldier AnimationPlayer is missing")
		get_tree().quit(1)
		return
	var animation_names: Array[String] = []
	for animation_name in anim.get_animation_list():
		animation_names.append(animation_name)
	for library_name in anim.get_animation_library_list():
		var library: AnimationLibrary = anim.get_animation_library(library_name)
		if library != null:
			for animation_name in library.get_animation_list():
				animation_names.append(str(library_name) + "/" + str(animation_name))
	print("SOLDIER_ANIMATION_DIAGNOSTIC: scene=", visual.scene_file_path, " libraries=", anim.get_animation_library_list(), " clips=", animation_names.size(), " names=", animation_names)
	if animation_names.is_empty():
		push_error("MOBILE_RENDER_SMOKE_FAIL: imported soldier has no animation clips")
		get_tree().quit(1)
		return
	var weapon_manager := player.get_node("WeaponManager")
	var weapon: Weapon = weapon_manager.current_weapon()
	if weapon == null or weapon.get_parent().name != "RightHandAttachment":
		push_error("MOBILE_RENDER_SMOKE_FAIL: weapon is not parented to the right-hand socket")
		get_tree().quit(1)
		return
	print("MOBILE_RENDER_SMOKE_PASS: camera, map, animated humanoid, WeaponR socket and hand-mounted weapon verified.")
	get_tree().quit(0)


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null
