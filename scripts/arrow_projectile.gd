extends Node3D

signal impacted(actor: Node3D,damage: int)
const Archery = preload("res://scripts/archery.gd")
var weapon = "bow"
var travel = Vector3.ZERO
var damage = 2
var remaining = 0.0
var velocity_size = 22.0

func launch(origin: Vector3,aim: Vector3,item: String,reach: float,power: int) -> void:
	weapon = item
	position = origin
	travel = (aim-origin).normalized()
	remaining = reach+0.5
	damage = power
	velocity_size = 25.0 if item=="crossbow" else 20.0
	if travel.length_squared()<0.01:
		queue_free()
		return
	look_at(global_position+travel,Vector3.UP)
	Archery.projectile(self,item)

func _physics_process(delta: float) -> void:
	var distance = minf(remaining,velocity_size*delta)
	if distance<=0.0:
		queue_free()
		return
	var end = global_position+travel*distance
	var query = PhysicsRayQueryParameters3D.create(global_position,end,1|4|8)
	var hit = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var actor = hit.collider
		if actor.is_in_group("zombies") or (actor.is_in_group("animals") and not actor.domestic):
			impacted.emit(actor,damage)
		queue_free()
		return
	global_position = end
	remaining -= distance
	if remaining<=0.0:
		queue_free()
