class_name MeshFactory
extends RefCounted
## MeshFactory — procedural placeholder geometry for the soldier, weapons and props.
## READ DEVELOPMENT_STATUS.md: these are PLACEHOLDER meshes built from primitive
## shapes so the project is fully playable before licensed rigged assets exist.
## Swap them by loading your .glb in the same node paths; the Skeleton3D +
## BoneAttachment3D contract is already in place (see build_soldier).

static var _palette := {
	"camo_a": Color(0.22, 0.25, 0.16),
	"camo_b": Color(0.31, 0.32, 0.22),
	"skin": Color(0.62, 0.48, 0.36),
	"gunmetal": Color(0.16, 0.17, 0.16),
	"wood": Color(0.28, 0.21, 0.13),
	"sand": Color(0.72, 0.63, 0.44),
	"snow": Color(0.86, 0.88, 0.9),
	"concrete": Color(0.55, 0.55, 0.52),
	"rust": Color(0.45, 0.29, 0.18),
}


static func material(key: String, roughness: float = 0.85, metallic: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _palette.get(key, Color(0.5, 0.5, 0.5))
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


static func _part(parent: Node3D, mesh: Mesh, mat: StandardMaterial3D, transform: Transform3D, name: String) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = name
	instance.mesh = mesh
	instance.material_override = mat
	instance.transform = transform
	parent.add_child(instance)
	return instance


## Soldier: a real Skeleton3D with a hand bone and a BoneAttachment3D, so a
## rigged model can be dropped in without touching the weapon code.
static func build_soldier() -> Node3D:
	var root := Node3D.new()
	root.name = "Soldier"

	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	root.add_child(skeleton)

	var bones := ["Hips", "Spine", "Chest", "Head", "RightArm", "RightHand", "LeftArm", "LeftHand", "RightLeg", "LeftLeg"]
	var offsets := {
		"Hips": Vector3(0, 0.95, 0), "Spine": Vector3(0, 1.15, 0), "Chest": Vector3(0, 1.35, 0),
		"Head": Vector3(0, 1.72, 0), "RightArm": Vector3(0.32, 1.42, 0), "RightHand": Vector3(0.46, 1.02, -0.22),
		"LeftArm": Vector3(-0.32, 1.42, 0), "LeftHand": Vector3(-0.46, 1.02, -0.22),
		"RightLeg": Vector3(0.16, 0.9, 0), "LeftLeg": Vector3(-0.16, 0.9, 0),
	}
	for bone_name in bones:
		skeleton.add_bone(bone_name)
	for i in bones.size():
		var bone_name: String = bones[i]
		var parent_index := -1
		match bone_name:
			"Spine", "Chest", "Head", "RightArm", "LeftArm", "RightLeg", "LeftLeg":
				parent_index = skeleton.find_bone("Hips")
			"RightHand":
				parent_index = skeleton.find_bone("RightArm")
			"LeftHand":
				parent_index = skeleton.find_bone("LeftArm")
		skeleton.set_bone_parent(i, parent_index)
		var pose := Transform3D(Basis.IDENTITY, offsets[bone_name])
		if parent_index >= 0:
			pose = Transform3D(Basis.IDENTITY, offsets[bone_name] - offsets[bones[parent_index]])
		skeleton.set_bone_pose_position(i, pose.origin)

	# The weapon is attached to the right hand bone, following its animation.
	var hand := BoneAttachment3D.new()
	hand.name = "RightHandAttachment"
	hand.set_bone_name("RightHand")
	skeleton.add_child(hand)

	var camo_a := material("camo_a", 0.95)
	var camo_b := material("camo_b", 0.95)
	var vest := material("gunmetal", 0.7)

	_part(root, CapsuleMesh.new(), camo_b, Transform3D(Basis.IDENTITY, Vector3(0, 1.05, 0)), "Torso")
	_part(root, BoxMesh.new(), vest, Transform3D(Basis.IDENTITY, Vector3(0, 1.18, -0.02)), "Vest").mesh.size = Vector3(0.56, 0.5, 0.34)
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.16
	head_mesh.height = 0.32
	_part(root, head_mesh, material("skin", 0.8), Transform3D(Basis.IDENTITY, Vector3(0, 1.78, 0)), "Head")
	var helmet := SphereMesh.new()
	helmet.radius = 0.19
	helmet.height = 0.22
	_part(root, helmet, camo_a, Transform3D(Basis.IDENTITY, Vector3(0, 1.83, 0)), "Helmet")
	var pack := BoxMesh.new()
	pack.size = Vector3(0.42, 0.55, 0.24)
	_part(root, pack, camo_a, Transform3D(Basis.IDENTITY, Vector3(0, 1.2, 0.28)), "Backpack")
	var arm := CapsuleMesh.new()
	arm.radius = 0.09
	arm.height = 0.62
	_part(root, arm, camo_b, Transform3D(Basis.from_euler(Vector3(0, 0, 0.35)), Vector3(0.34, 1.2, -0.05)), "RightArm")
	_part(root, arm, camo_b, Transform3D(Basis.from_euler(Vector3(0, 0, -0.35)), Vector3(-0.34, 1.2, -0.05)), "LeftArm")
	var leg := CapsuleMesh.new()
	leg.radius = 0.11
	leg.height = 0.86
	_part(root, leg, camo_a, Transform3D(Basis.IDENTITY, Vector3(0.16, 0.5, 0)), "RightLeg")
	_part(root, leg, camo_a, Transform3D(Basis.IDENTITY, Vector3(-0.16, 0.5, 0)), "LeftLeg")
	var boot := BoxMesh.new()
	boot.size = Vector3(0.2, 0.13, 0.34)
	_part(root, boot, vest, Transform3D(Basis.IDENTITY, Vector3(0.16, 0.06, -0.06)), "RightBoot")
	_part(root, boot, vest, Transform3D(Basis.IDENTITY, Vector3(-0.16, 0.06, -0.06)), "LeftBoot")
	var goggles := BoxMesh.new()
	goggles.size = Vector3(0.28, 0.08, 0.06)
	_part(root, goggles, material("gunmetal", 0.25, 0.4), Transform3D(Basis.IDENTITY, Vector3(0, 1.8, -0.15)), "Goggles")
	return root


## Sniper rifle built to the correct scale/orientation to sit in the hand bone.
static func build_sniper_rifle(weapon_id: String = "m24") -> Node3D:
	var root := Node3D.new()
	root.name = "Rifle_%s" % weapon_id
	var body_mat := material("gunmetal", 0.45, 0.6)
	var stock_mat := material("wood" if weapon_id in ["m40", "svd"] else "gunmetal", 0.7)

	var receiver := BoxMesh.new()
	receiver.size = Vector3(0.07, 0.1, 0.95)
	_part(root, receiver, body_mat, Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.25)), "Receiver")

	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.018
	barrel.bottom_radius = 0.024
	barrel.height = 0.72
	_part(root, barrel, body_mat, Transform3D(Basis.from_euler(Vector3(Math.PI * 0.5, 0, 0)), Vector3(0, 0.01, -0.95)), "Barrel")

	var stock := BoxMesh.new()
	stock.size = Vector3(0.06, 0.16, 0.42)
	_part(root, stock, stock_mat, Transform3D(Basis.from_euler(Vector3(-0.12, 0, 0)), Vector3(0, -0.05, 0.28)), "Stock")

	var scope_body := CylinderMesh.new()
	scope_body.top_radius = 0.032
	scope_body.bottom_radius = 0.032
	scope_body.height = 0.3
	_part(root, scope_body, body_mat, Transform3D(Basis.from_euler(Vector3(Math.PI * 0.5, 0, 0)), Vector3(0, 0.12, -0.32)), "Scope")
	var lens := CylinderMesh.new()
	lens.top_radius = 0.03
	lens.bottom_radius = 0.03
	lens.height = 0.01
	_part(root, lens, material("gunmetal", 0.1, 0.9), Transform3D(Basis.from_euler(Vector3(Math.PI * 0.5, 0, 0)), Vector3(0, 0.12, -0.47)), "Objective")

	var magazine := BoxMesh.new()
	magazine.size = Vector3(0.05, 0.14, 0.12)
	_part(root, magazine, body_mat, Transform3D(Basis.IDENTITY, Vector3(0, -0.11, -0.12)), "Magazine")

	var bolt := CylinderMesh.new()
	bolt.top_radius = 0.012
	bolt.bottom_radius = 0.012
	bolt.height = 0.14
	_part(root, bolt, body_mat, Transform3D(Basis.from_euler(Vector3(0, 0, Math.PI * 0.5)), Vector3(0.07, 0.04, -0.18)), "Bolt")

	var bipod := CylinderMesh.new()
	bipod.top_radius = 0.01
	bipod.bottom_radius = 0.01
	bipod.height = 0.28
	_part(root, bipod, body_mat, Transform3D(Basis.from_euler(Vector3(0.5, 0, 0)), Vector3(0.06, -0.12, -0.72)), "BipodL")
	_part(root, bipod, body_mat, Transform3D(Basis.from_euler(Vector3(-0.5, 0, 0)), Vector3(-0.06, -0.12, -0.72)), "BipodR")
	return root


static func build_tree(seed_value: int = 0) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value if seed_value != 0 else randi()
	var root := Node3D.new()
	var trunk := CylinderMesh.new()
	trunk.top_radius = rng.randf_range(0.12, 0.22)
	trunk.bottom_radius = trunk.top_radius * 1.6
	trunk.height = rng.randf_range(4.0, 8.5)
	_part(root, trunk, material("wood", 1.0), Transform3D(Basis.IDENTITY, Vector3(0, trunk.height * 0.5, 0)), "Trunk")
	var canopy := SphereMesh.new()
	canopy.radius = rng.randf_range(1.6, 2.9)
	canopy.height = canopy.radius * 1.5
	var leaf := StandardMaterial3D.new()
	leaf.albedo_color = Color(0.16 + rng.randf_range(0, 0.08), 0.27 + rng.randf_range(0, 0.1), 0.11)
	leaf.roughness = 1.0
	_part(root, canopy, leaf, Transform3D(Basis.IDENTITY, Vector3(0, trunk.height * 1.02, 0)), "Canopy")
	return root


static func build_rock(seed_value: int = 0) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value if seed_value != 0 else randi()
	var root := Node3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = rng.randf_range(0.8, 3.2)
	mesh.height = mesh.radius * 1.2
	var instance := _part(root, mesh, material("concrete", 1.0), Transform3D(Basis.IDENTITY, Vector3(0, mesh.radius * 0.35, 0)), "Rock")
	instance.scale = Vector3(1.0, rng.randf_range(0.45, 0.8), rng.randf_range(0.8, 1.3))
	instance.rotation.y = rng.randf_range(0, TAU)
	return root


static func build_building(width: float = 12.0, depth: float = 10.0, floors: int = 3) -> Node3D:
	var root := Node3D.new()
	var height := float(floors) * 3.2
	var body := BoxMesh.new()
	body.size = Vector3(width, height, depth)
	_part(root, body, material("concrete", 0.95), Transform3D(Basis.IDENTITY, Vector3(0, height * 0.5, 0)), "Body")
	var roof := BoxMesh.new()
	roof.size = Vector3(width * 1.04, 0.3, depth * 1.04)
	_part(root, roof, material("rust", 1.0), Transform3D(Basis.IDENTITY, Vector3(0, height + 0.15, 0)), "Roof")
	var window_mat := material("gunmetal", 0.15, 0.2)
	for floor_index in floors:
		for side in [-1, 1]:
			var window_mesh := BoxMesh.new()
			window_mesh.size = Vector3(width * 0.7, 1.3, 0.12)
			_part(root, window_mesh, window_mat,
				Transform3D(Basis.IDENTITY, Vector3(0, 1.9 + float(floor_index) * 3.2, side * (depth * 0.5 + 0.02))),
				"Window_%d_%d" % [floor_index, side])
	return root


static func build_container(color_key: String = "rust") -> Node3D:
	var root := Node3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(6.1, 2.6, 2.44)
	_part(root, box, material(color_key, 0.85, 0.1), Transform3D(Basis.IDENTITY, Vector3(0, 1.3, 0)), "Box")
	return root


static func build_watchtower(height: float = 12.0) -> Node3D:
	var root := Node3D.new()
	var steel := material("gunmetal", 0.7, 0.4)
	for offset in [Vector3(1.2, 0, 1.2), Vector3(-1.2, 0, 1.2), Vector3(1.2, 0, -1.2), Vector3(-1.2, 0, -1.2)]:
		var leg := CylinderMesh.new()
		leg.top_radius = 0.12
		leg.bottom_radius = 0.16
		leg.height = height
		_part(root, leg, steel, Transform3D(Basis.from_euler(Vector3(0, 0, offset.x * 0.03)), offset + Vector3(0, height * 0.5, 0)), "Leg")
	var cabin := BoxMesh.new()
	cabin.size = Vector3(3.2, 2.4, 3.2)
	_part(root, cabin, material("camo_b", 0.9), Transform3D(Basis.IDENTITY, Vector3(0, height + 1.2, 0)), "Cabin")
	return root


static func build_ship(length: float = 60.0) -> Node3D:
	var root := Node3D.new()
	var hull := BoxMesh.new()
	hull.size = Vector3(length, 6.0, 12.0)
	_part(root, hull, material("rust", 0.9, 0.1), Transform3D(Basis.IDENTITY, Vector3(0, 3.0, 0)), "Hull")
	var deck := BoxMesh.new()
	deck.size = Vector3(length * 0.45, 5.0, 9.0)
	_part(root, deck, material("concrete", 0.9), Transform3D(Basis.IDENTITY, Vector3(-length * 0.18, 8.0, 0)), "Superstructure")
	var mast := CylinderMesh.new()
	mast.top_radius = 0.18
	mast.bottom_radius = 0.24
	mast.height = 16.0
	_part(root, mast, material("gunmetal", 0.7, 0.5), Transform3D(Basis.IDENTITY, Vector3(-length * 0.18, 18.0, 0)), "Mast")
	return root
