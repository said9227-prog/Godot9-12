class_name EnvironmentBuilder
extends RefCounted
## EnvironmentBuilder — procedural terrain, vegetation and props for the six maps.
## Density and draw distance come from SettingsManager so the same code produces a
## LOW preset map on a MT6765 and a HIGH preset map on a tablet.

const BIOMES := {
	"forest": {"ground": Color(0.22, 0.28, 0.16), "trees": 260, "rocks": 70, "amplitude": 22.0, "fog": Color(0.62, 0.68, 0.62), "fog_density": 0.0045},
	"desert": {"ground": Color(0.74, 0.64, 0.43), "trees": 0, "rocks": 120, "amplitude": 30.0, "fog": Color(0.82, 0.74, 0.58), "fog_density": 0.0035},
	"city": {"ground": Color(0.35, 0.35, 0.33), "trees": 20, "rocks": 10, "amplitude": 6.0, "fog": Color(0.55, 0.56, 0.55), "fog_density": 0.006},
	"base": {"ground": Color(0.32, 0.33, 0.26), "trees": 40, "rocks": 40, "amplitude": 10.0, "fog": Color(0.6, 0.62, 0.55), "fog_density": 0.005},
	"snow": {"ground": Color(0.87, 0.89, 0.92), "trees": 140, "rocks": 60, "amplitude": 34.0, "fog": Color(0.86, 0.89, 0.93), "fog_density": 0.0075},
	"port": {"ground": Color(0.34, 0.36, 0.36), "trees": 0, "rocks": 30, "amplitude": 8.0, "fog": Color(0.62, 0.68, 0.7), "fog_density": 0.0055},
}


static func biome(map_id: String) -> Dictionary:
	return BIOMES.get(map_id, BIOMES["forest"])


static func build_terrain(map_id: String, size: float = 320.0) -> MeshInstance3D:
	# Use a stable, flat mobile terrain mesh. The previous displaced 128x128
	# heightfield could place the player below/inside the surface at spawn.
	var config := biome(map_id)
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	plane.subdivide_width = 48
	plane.subdivide_depth = 48

	var instance := MeshInstance3D.new()
	instance.name = "Terrain"
	instance.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = config["ground"]
	mat.roughness = 1.0
	mat.metallic = 0.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	instance.material_override = mat
	instance.create_trimesh_collision()
	return instance

static func scatter(map_id: String, seed_value: int = 0) -> Node3D:
	var config := biome(map_id)
	var root := Node3D.new()
	root.name = "Scatter"
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value if seed_value != 0 else map_id.hash()
	var density := SettingsManager.vegetation_density() if SettingsManager != null else 0.6
	var half := 150.0

	var tree_count := int(float(config["trees"]) * density)
	if tree_count > 0:
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.15
		trunk_mesh.bottom_radius = 0.24
		trunk_mesh.height = 5.4
		var canopy_mesh := SphereMesh.new()
		canopy_mesh.radius = 2.1
		canopy_mesh.height = 3.4
		var trunks := _batch("TreeTrunks", trunk_mesh, MeshFactory.material("wood"), tree_count)
		var canopies := _batch("TreeCanopies", canopy_mesh, _leaf_material(map_id, rng), tree_count)
		for i in tree_count:
			var pos := Vector3(rng.randf_range(-half, half), 0.0, rng.randf_range(-half, half))
			var scale := rng.randf_range(0.72, 1.22)
			var basis := Basis.IDENTITY.scaled(Vector3.ONE * scale)
			trunks.multimesh.set_instance_transform(i, Transform3D(basis, pos + Vector3.UP * 2.7))
			canopies.multimesh.set_instance_transform(i, Transform3D(basis, pos + Vector3.UP * 5.2))
		root.add_child(trunks)
		root.add_child(canopies)
	# A small curated set of real CC0 GLB props adds visual quality without
	# loading the full 3,300-model catalog into phone memory.
	if map_id in ["forest", "snow", "base"]:
		for i in 8:
			var tree_pos := Vector3(rng.randf_range(-110, 110), 0.0, rng.randf_range(-110, 110))
			_add_glb(root, "res://assets/models/tree.glb", tree_pos, Vector3.ONE * rng.randf_range(2.2, 3.2), rng.randf_range(0.0, TAU))
	for i in 5:
		var rock_pos := Vector3(rng.randf_range(-100, 100), 0.0, rng.randf_range(-100, 100))
		_add_glb(root, "res://assets/models/rocks.glb", rock_pos, Vector3.ONE * rng.randf_range(1.0, 1.8), rng.randf_range(0.0, TAU))

	var rock_count := int(float(config["rocks"]) * density)
	if rock_count > 0:
		var rock_mesh := SphereMesh.new()
		rock_mesh.radius = 1.6
		rock_mesh.height = 1.9
		var rocks := _batch("RockInstances", rock_mesh, MeshFactory.material("concrete", 1.0), rock_count)
		for i in rock_count:
			var pos := Vector3(rng.randf_range(-half, half), 0.55, rng.randf_range(-half, half))
			var scale := Vector3(rng.randf_range(0.45, 1.4), rng.randf_range(0.35, 0.8), rng.randf_range(0.55, 1.25))
			var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(scale)
			rocks.multimesh.set_instance_transform(i, Transform3D(basis, pos))
		root.add_child(rocks)
	return root


static func _add_glb(root: Node3D, path: String, pos: Vector3, model_scale: Vector3, yaw: float = 0.0) -> void:
	if not ResourceLoader.exists(path):
		return
	var packed := load(path) as PackedScene
	if packed == null:
		return
	var instance := packed.instantiate() as Node3D
	if instance == null:
		return
	instance.position = pos
	instance.scale = model_scale
	instance.rotation.y = yaw
	root.add_child(instance)


static func _batch(node_name: String, mesh: Mesh, material: Material, count: int) -> MultiMeshInstance3D:
	var batch := MultiMeshInstance3D.new()
	batch.name = node_name
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	batch.multimesh = mm
	batch.material_override = material
	return batch


static func _leaf_material(map_id: String, rng: RandomNumberGenerator) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.roughness = 1.0
	mat.albedo_color = Color(0.18, 0.31, 0.13)
	if map_id == "snow":
		mat.albedo_color = Color(0.18, 0.27, 0.2)
	elif map_id == "desert":
		mat.albedo_color = Color(0.44, 0.38, 0.22)
	mat.albedo_color = mat.albedo_color.lerp(Color(0.28, 0.36, 0.16), rng.randf_range(0.0, 0.2))
	return mat


static func build_structures(map_id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Structures"
	var rng := RandomNumberGenerator.new()
	rng.seed = map_id.hash() + 7
	match map_id:
		"city":
			_add_glb(root, "res://assets/models/building.glb", Vector3(-28, 0, -20), Vector3.ONE * 7.0)
			_add_glb(root, "res://assets/models/truck.glb", Vector3(18, 0, 6), Vector3.ONE * 2.0, deg_to_rad(90.0))
			for i in 14:
				var building := MeshFactory.build_building(rng.randf_range(10, 18), rng.randf_range(9, 15), rng.randi_range(2, 7))
				building.position = Vector3(float(i % 5) * 34.0 - 68.0, 0, float(i / 5) * 38.0 - 38.0)
				root.add_child(building)
			for i in 10:
				var wreck := MeshFactory.build_container("rust")
				wreck.position = Vector3(rng.randf_range(-70, 70), 0, rng.randf_range(-70, 70))
				wreck.rotation.y = rng.randf_range(0, TAU)
				wreck.scale = Vector3(0.62, 0.62, 0.62)
				root.add_child(wreck)
		"base":
			for i in 6:
				var building := MeshFactory.build_building(16, 12, 2)
				building.position = Vector3(float(i % 3) * 44.0 - 44.0, 0, float(i / 3) * 52.0 - 26.0)
				root.add_child(building)
			for corner in [Vector3(-60, 0, -60), Vector3(60, 0, -60), Vector3(-60, 0, 60), Vector3(60, 0, 60)]:
				var tower := MeshFactory.build_watchtower(14.0)
				tower.position = corner
				root.add_child(tower)
		"port":
			for i in 18:
				var container := MeshFactory.build_container(["rust", "camo_b", "concrete"][i % 3])
				container.position = Vector3(float(i % 6) * 9.0 - 22.0, float(i / 6) * 2.7, float(i % 3) * 5.0 - 5.0)
				root.add_child(container)
			var ship := MeshFactory.build_ship(64.0)
			ship.position = Vector3(0, -1.5, -70)
			root.add_child(ship)
		"desert":
			for i in 8:
				var building := MeshFactory.build_building(rng.randf_range(8, 14), rng.randf_range(8, 12), rng.randi_range(1, 2))
				building.position = Vector3(float(i % 4) * 38.0 - 57.0, 0, float(i / 4) * 46.0 - 23.0)
				root.add_child(building)
		"snow":
			for i in 5:
				var outpost := MeshFactory.build_building(9, 8, 1)
				outpost.position = Vector3(float(i % 3) * 46.0 - 46.0, 0, float(i / 3) * 54.0 - 27.0)
				root.add_child(outpost)
		_:
			for i in 4:
				var bunker := MeshFactory.build_building(11, 9, 1)
				bunker.position = Vector3(float(i % 2) * 52.0 - 26.0, 0, float(i / 2) * 58.0 - 29.0)
				root.add_child(bunker)
	return root


static func build_environment(map_id: String) -> WorldEnvironment:
	var config := biome(map_id)
	var environment := Environment.new()
	# Flat-color background and constant ambient light are deliberately used
	# for the Android Compatibility renderer: no sky shader or Vulkan dependency.
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = config["fog"].lerp(Color(0.30, 0.43, 0.58), 0.28)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.76, 0.68)
	environment.ambient_light_energy = 0.85
	environment.fog_enabled = false
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.glow_enabled = false

	var node := WorldEnvironment.new()
	node.name = "WorldEnvironment"
	node.environment = environment
	return node
