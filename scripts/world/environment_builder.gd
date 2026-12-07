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
	var config := biome(map_id)
	var noise := FastNoiseLite.new()
	noise.seed = map_id.hash()
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = 0.0038
	noise.fractal_octaves = 4

	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	plane.subdivide_width = 128
	plane.subdivide_depth = 128

	var surface := SurfaceTool.new()
	surface.create_from(plane, 0)
	var arrays := surface.commit_to_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var amplitude := float(config["amplitude"])
	for i in vertices.size():
		var vertex := vertices[i]
		var falloff := clampf(1.0 - (Vector2(vertex.x, vertex.z).length() / (size * 0.55)), 0.0, 1.0)
		vertex.y = noise.get_noise_2d(vertex.x, vertex.z) * amplitude * falloff
		vertices[i] = vertex
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var instance := MeshInstance3D.new()
	instance.name = "Terrain"
	instance.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = config["ground"]
	mat.roughness = 1.0
	mat.metallic = 0.0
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
	for i in tree_count:
		var tree := MeshFactory.build_tree(rng.randi())
		tree.position = Vector3(rng.randf_range(-half, half), 0, rng.randf_range(-half, half))
		tree.rotation.y = rng.randf_range(0, TAU)
		var scale := rng.randf_range(0.75, 1.35)
		tree.scale = Vector3(scale, scale, scale)
		root.add_child(tree)

	var rock_count := int(float(config["rocks"]) * density)
	for i in rock_count:
		var rock := MeshFactory.build_rock(rng.randi())
		rock.position = Vector3(rng.randf_range(-half, half), 0, rng.randf_range(-half, half))
		root.add_child(rock)
	return root


static func build_structures(map_id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Structures"
	var rng := RandomNumberGenerator.new()
	rng.seed = map_id.hash() + 7
	match map_id:
		"city":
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
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 1.1
	environment.fog_enabled = true
	environment.fog_light_color = config["fog"]
	environment.fog_density = float(config["fog_density"])
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = false

	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = config["fog"].lerp(Color(0.18, 0.3, 0.52), 0.55)
	sky_material.sky_horizon_color = config["fog"]
	sky_material.ground_bottom_color = config["ground"]
	sky_material.ground_horizon_color = config["fog"]
	sky.sky_material = sky_material
	environment.sky = sky

	var node := WorldEnvironment.new()
	node.name = "WorldEnvironment"
	node.environment = environment
	return node
