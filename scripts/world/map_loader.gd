extends Node3D
## MapLoader — the runtime bootstrap for every map scene.
## Builds terrain, vegetation, structures, lighting, fog, a runtime-baked
## NavigationRegion3D, the player, the enemy patrol and the mission zones.
## Six map scenes share this script and only differ by `map_id`.

const DAY_NIGHT_SCRIPT := preload("res://scripts/world/day_night.gd")
const ZONE_SCRIPT := preload("res://scripts/world/mission_zone.gd")

@export var map_id: String = "forest"
@export var enemy_count: int = 8
@export var enemy_types: Array[String] = ["rifleman", "scout", "gunner"]
@export var spawn_position: Vector3 = Vector3(0, 2, 60)
@export var extraction_position: Vector3 = Vector3(0, 2, -70)
@export var world_size: float = 320.0

var player: CharacterBody3D


func _ready() -> void:
	Game.current_map_id = map_id
	_build_world()
	# Navigation baking is intentionally deferred/disabled on mobile: the maps
	# use lightweight direct steering and must not stall scene startup.
	_spawn_player()
	_spawn_enemies()
	_spawn_zones()
	_spawn_hud()
	Game.set_state(Game.State.PLAYING)


func _build_world() -> void:
	add_child(EnvironmentBuilder.build_environment(map_id))
	var sun: DirectionalLight3D = DAY_NIGHT_SCRIPT.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.shadow_enabled = SettingsManager.shadow_quality() > 0 and SettingsManager.graphics_preset != "low"
	sun.directional_shadow_max_distance = SettingsManager.draw_distance() * 0.5
	add_child(sun)

	var terrain := EnvironmentBuilder.build_terrain(map_id, world_size)
	add_child(terrain)
	add_child(EnvironmentBuilder.scatter(map_id))
	add_child(EnvironmentBuilder.build_structures(map_id))

	# Simple water/sand plane for the port and desert maps.
	if map_id in ["port", "desert"]:
		var plane := MeshInstance3D.new()
		var plane_mesh := PlaneMesh.new()
		plane_mesh.size = Vector2(world_size * 2, world_size * 2)
		plane.mesh = plane_mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.16, 0.32, 0.38) if map_id == "port" else Color(0.78, 0.68, 0.47)
		mat.roughness = 0.25 if map_id == "port" else 1.0
		plane.material_override = mat
		plane.position.y = -1.2
		add_child(plane)


func _build_navigation() -> void:
	var region := NavigationRegion3D.new()
	region.name = "NavigationRegion"
	var nav_mesh := NavigationMesh.new()
	nav_mesh.cell_size = 0.5
	nav_mesh.cell_height = 0.5
	nav_mesh.agent_height = 1.8
	nav_mesh.agent_radius = 0.6
	nav_mesh.agent_max_climb = 0.6
	nav_mesh.agent_max_slope = 45.0
	nav_mesh.region_min_size = 2.0
	nav_mesh.source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	region.navigation_mesh = nav_mesh
	add_child(region)
	# Bake at runtime (threaded) so no .import baking step is required.
	region.bake_navigation_mesh(true)


func _spawn_player() -> void:
	player = preload("res://scenes/player.tscn").instantiate()
	player.position = Vector3(spawn_position.x, 1.0, spawn_position.z)
	add_child(player)
	player.add_to_group("player")
	var active_camera := player.get_node_or_null("CameraRig/SpringArm/Camera") as Camera3D
	if active_camera != null:
		var camera_rig := player.get_node("CameraRig") as Node3D
		camera_rig.position.y = 1.55
		camera_rig.global_position = player.global_position + Vector3.UP * 1.55
		active_camera.near = 0.08
		active_camera.far = 420.0
		active_camera.make_current()
		active_camera.current = true
	else:
		push_error("MapLoader: player camera node is missing; creating emergency camera.")
		var fallback := Camera3D.new()
		fallback.name = "EmergencyCamera"
		fallback.position = player.global_position + Vector3(0, 3.0, 7.0)
		fallback.look_at(player.global_position + Vector3.UP * 1.4, Vector3.UP)
		add_child(fallback)
		fallback.current = true


func _spawn_enemies() -> void:
	var enemy_scene: PackedScene = preload("res://scenes/enemy.tscn")
	var rng := RandomNumberGenerator.new()
	rng.seed = map_id.hash() + 11
	var spawned := 0
	var mobile_cap := 4 if SettingsManager.graphics_preset == "low" else 6
	var target_count := mini(enemy_count, mini(mobile_cap, Game.MAX_ACTIVE_ENEMIES))
	for i in target_count:
		var enemy := enemy_scene.instantiate()
		enemy.enemy_type = enemy_types[i % enemy_types.size()]
		enemy.position = Vector3(rng.randf_range(-90, 90), 1.0, rng.randf_range(-90, 20))
		add_child(enemy)
		spawned += 1
		if i % 2 == 1:
			await get_tree().process_frame
	Game.active_enemies = spawned


func _spawn_zones() -> void:
	var observation := ZONE_SCRIPT.new()
	observation.name = "ObservationZone"
	observation.zone_id = "observation"
	observation.zone_type = "reach_zone"
	observation.position = Vector3(0, 2, -20)
	add_child(observation)

	var extraction := ZONE_SCRIPT.new()
	extraction.name = "ExtractionZone"
	extraction.zone_id = "extraction"
	extraction.zone_type = "extract"
	extraction.position = extraction_position
	add_child(extraction)

	for i in 3:
		var marker := ZONE_SCRIPT.new()
		marker.name = "IdentifyZone_%d" % i
		marker.zone_id = "identify_%d" % i
		marker.zone_type = "identify"
		marker.radius = 6.0
		marker.position = Vector3(-40 + i * 40, 2, -35)
		add_child(marker)


func _spawn_hud() -> void:
	var hud := preload("res://scenes/hud.tscn").instantiate()
	add_child(hud)
	var weapons = player.get_node("WeaponManager")
	hud.bind(player, weapons)
	hud.set_scope_visible(false, 4)

	var touch := preload("res://scripts/ui/touch_controls.gd").new()
	add_child(touch)
	touch.visible = DisplayServer.is_touchscreen_available()
