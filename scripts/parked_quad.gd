extends StaticBody3D

const Quad = preload("res://scripts/quad.gd")
var yaw = 0.0

func _ready() -> void:
	add_to_group("quad_parked")
	collision_layer = 1
	collision_mask = 0
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(1.45,1.28,2.35)
	col.shape = shape
	col.position.y = 0.64
	add_child(col)
	Quad.visual(self)
	rotation.y = yaw
