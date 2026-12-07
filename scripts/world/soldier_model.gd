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
	visual.scale = Vector3.ONE * 1.15
	parent.add_child(visual)
	var skeleton := _find_skeleton(visual)
	if skeleton != null:
		skeleton.name = "Skeleton3D"
		var bone_name := _find_hand_bone(skeleton)
		if not bone_name.is_empty():
			var socket := BoneAttachment3D.new()
			socket.name = "RightHandAttachment"
			socket.set_bone_name(bone_name)
			skeleton.add_child(socket)
			return visual
	var fallback_socket := Node3D.new()
	fallback_socket.name = "RightHandAttachment"
	fallback_socket.position = Vector3(0.34, 1.08, -0.32)
	visual.add_child(fallback_socket)
	return visual
static func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null
static func _find_hand_bone(skeleton: Skeleton3D) -> String:
	for index in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(index)
		var normalized := bone.to_lower().replace("_", "").replace(" ", "")
		if normalized.ends_with("righthand") or normalized.ends_with("handr") or normalized.ends_with("handright"):
			return bone
	return ""
