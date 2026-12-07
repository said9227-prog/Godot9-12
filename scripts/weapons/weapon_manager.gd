class_name WeaponManager
extends Node3D
## WeaponManager — owns the player's weapon inventory, switching and the
## BoneAttachment3D link that keeps the weapon in the character's right hand.

signal weapon_changed(weapon: Weapon)
signal weapon_list_changed(ids: Array)

@export var hand_attachment_path: NodePath = NodePath("../Rig/PlayerSoldier/Skeleton3D/RightHandAttachment")
@export var starting_weapons: Array[String] = ["m24", "pistol"]

var weapons: Array[Weapon] = []
var current_index: int = 0
var _models: Dictionary = {}


func _ready() -> void:
	for id in starting_weapons:
		add_weapon(id)
	if weapons.size() > 0:
		# Child _ready runs before Player creates the imported rig.
		call_deferred("_equip", 0)


func add_weapon(weapon_id: String) -> void:
	for w in weapons:
		if w.data_path == weapon_id:
			return
	var weapon := Weapon.new()
	weapon.name = "Weapon_%s" % weapon_id
	weapon.data_path = weapon_id
	add_child(weapon)
	weapon.setup(weapon_id)
	weapons.append(weapon)
	weapon.visible = false
	weapon_list_changed.emit(inventory_ids())


func remove_weapon(weapon_id: String) -> void:
	for i in weapons.size():
		if weapons[i].data_path == weapon_id:
			weapons[i].queue_free()
			weapons.remove_at(i)
			break
	weapon_list_changed.emit(inventory_ids())


func inventory_ids() -> Array:
	var out: Array = []
	for w in weapons:
		out.append(w.data_path)
	return out


func current_weapon() -> Weapon:
	if weapons.is_empty():
		return null
	return weapons[current_index]


func _equip(index: int) -> void:
	if weapons.is_empty():
		return
	current_index = wrapi(index, 0, weapons.size())
	for i in weapons.size():
		weapons[i].visible = (i == current_index)
	# Attach the active model to the hand bone so it follows the animation.
	var attachment := get_node_or_null(hand_attachment_path)
	if not (attachment is Node3D):
		var player_root := get_parent()
		if player_root != null:
			attachment = _find_attachment(player_root.get_node_or_null("Rig") if player_root.has_node("Rig") else player_root)
	if attachment is Node3D and current_weapon() != null:
		var w := current_weapon()
		if w.get_parent() != attachment:
			var old_parent := w.get_parent()
			if old_parent != null:
				old_parent.remove_child(w)
			attachment.add_child(w)
			w.transform = Transform3D.IDENTITY
	weapon_changed.emit(current_weapon())


func _find_attachment(node: Node) -> Node:
	if node.name in ["RightHandAttachment", "WeaponR"] and (node is BoneAttachment3D or node is Node3D):
		return node
	for child in node.get_children():
		var found := _find_attachment(child)
		if found != null:
			return found
	return null


func switch_next() -> void:
	_equip(current_index + 1)


func switch_previous() -> void:
	_equip(current_index - 1)


func switch_to(weapon_id: String) -> void:
	for i in weapons.size():
		if weapons[i].data_path == weapon_id:
			_equip(i)
			return


func fire(aim_point: Vector3, shooter: Node3D) -> Dictionary:
	var w := current_weapon()
	if w == null:
		return {}
	return w.fire(aim_point, shooter)


func reload() -> void:
	var w := current_weapon()
	if w != null:
		w.start_reload()


func is_reloading() -> bool:
	var w := current_weapon()
	return w != null and w.is_reloading


func zoom_levels() -> Array:
	var w := current_weapon()
	return w.zoom_levels() if w != null else [4, 8, 12]
