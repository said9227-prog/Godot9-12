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
	print("MOBILE_RENDER_SMOKE_PASS: active camera, eye-height view, terrain and environment are present.")
	get_tree().quit(0)
