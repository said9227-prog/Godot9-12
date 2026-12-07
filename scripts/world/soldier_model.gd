extends RefCounted
class_name SoldierModel

const MODEL_PATH := "res://assets/models/soldier.glb"

static func attach(parent: Node3D, instance_name: String = "Soldier") -> Node3D:
	var visual: Node3D
	if ResourceLoader.exists(MODEL_PATH):
		var packed := load(MODEL_PATH) as PackedScene
		if packed != null:
			visual = packed.instantiate() as Node3D
	if visual == null:
		visual = MeshFactory.build_soldier()
		push_warning("SoldierModel: GLB unavailable; visible fallback is active.")
	visual.name = instance_name
	visual.scale = Vector3.ONE
	parent.add_child(visual)
	var skeleton := _find_skeleton(visual)
	if skeleton != null:
		var bone_name := _find_weapon_bone(skeleton)
		if not bone_name.is_empty():
			var socket := BoneAttachment3D.new()
			socket.name = "RightHandAttachment"
			socket.bone_name = bone_name
			skeleton.add_child(socket)
		else:
			var marker := _find_named_node(visual, ["WeaponR", "RightHand", "RightHandAttachment"])
			if marker is Node3D:
				var socket := Node3D.new()
				socket.name = "RightHandAttachment"
				marker.add_child(socket)
			else:
				push_warning("SoldierModel: no hand bone or marker; using fallback socket.")
				_add_fallback_socket(visual)
	else:
		_add_fallback_socket(visual)
	play_state(visual, "idle")
	return visual


static func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null


static func _add_fallback_socket(visual: Node3D) -> void:
	var socket := Node3D.new()
	socket.name = "RightHandAttachment"
	socket.position = Vector3(0.34, 1.08, -0.32)
	visual.add_child(socket)


static func _find_named_node(root: Node, names: Array[String]) -> Node:
	if root.name in names:
		return root
	for child in root.get_children():
		var found := _find_named_node(child, names)
		if found != null:
			return found
	return null


static func _find_weapon_bone(skeleton: Skeleton3D) -> String:
	for preferred in ["WeaponR", "RightHand", "hand.R", "Hand_R", "hand_r", "mixamorig:RightHand"]:
		if skeleton.find_bone(preferred) >= 0:
			return preferred
	for index in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(index)
		var normalized := bone.to_lower().replace("_", "").replace(" ", "").replace(".", "").replace(":", "")
		if normalized.ends_with("weaponr"):
			return bone
	for index in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(index)
		var normalized := bone.to_lower().replace("_", "").replace(" ", "").replace(".", "").replace(":", "")
		if normalized.ends_with("righthand") or normalized.ends_with("handr") or normalized.ends_with("handright"):
			return bone
	return ""


static func play_state(visual: Node3D, state: String, force_restart: bool = false) -> void:
	if visual == null:
		return
	var player := _find_animation_player(visual)
	if player == null:
		return
	var candidates: Array[String] = []
	match state:
		"walk":
			candidates = ["aiming walk", "walk", "jog"]
		"run":
			candidates = ["rifle run", "run", "sprint"]
		"aim":
			candidates = ["rifle aim", "aim idle", "rifle idle", "idle"]
		"aim_walk":
			candidates = ["aiming walk", "rifle aiming walk", "walk"]
		"crouch":
			candidates = ["crouch aim", "crouch idle", "crouch"]
		"fire":
			candidates = ["rifle fire", "fire single", "rifle fire single", "fire"]
		"reload":
			candidates = ["rifle reload", "reload"]
		_:
			candidates = ["rifle idle", "idle"]
	var clip := _find_clip(player, candidates)
	if clip.is_empty() or (player.current_animation == clip and not force_restart):
		return
	if force_restart:
		player.stop()
	player.play(clip, 0.18, 1.0)


static func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null


static func _find_clip(player: AnimationPlayer, candidates: Array[String]) -> String:
	var names: Array[String] = []
	for animation_name in player.get_animation_list():
		names.append(animation_name)
	for library_name in player.get_animation_library_list():
		var library: AnimationLibrary = player.get_animation_library(library_name)
		if library == null:
			continue
		for animation_name in library.get_animation_list():
			var full_name: String = str(library_name) + "/" + str(animation_name) if library_name != &"" else str(animation_name)
			if not names.has(full_name):
				names.append(full_name)
	for candidate in candidates:
		var needle := candidate.to_lower().replace(" ", "").replace("_", "").replace("-", "")
		for clip_name in names:
			var normalized := clip_name.to_lower().replace(" ", "").replace("_", "").replace("-", "")
			if normalized == needle or normalized.contains(needle):
				return clip_name
	return ""
