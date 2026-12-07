extends Area3D
## MissionZone — a trigger volume that reports to MissionManager when the player
## enters it (observation points, extraction points, objective areas).

@export var zone_id: String = "observation"
@export var zone_type: String = "reach_zone"
@export var radius: float = 8.0
@export var one_shot: bool = true

var _triggered := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	shape.shape = sphere
	add_child(shape)


func _on_body_entered(body: Node3D) -> void:
	if _triggered and one_shot:
		return
	if not body.is_in_group("player"):
		return
	_triggered = true
	MissionManager.report(zone_type, 1, global_position)
	AudioManager.play("mission_alert", -8.0)
