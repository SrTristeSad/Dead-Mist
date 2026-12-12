extends CharacterBody3D

signal attacked(amount: float)
const Art = preload("res://scripts/art.gd")
var target: Node3D
var hp = 3
var cooldown = 0.0
var phase = 0.0
var visual: Node3D
var limbs: Dictionary
var chase_speed = 2.3
var wander_angle = 0.0
var wander_timer = 0.0
var home = Vector3.ZERO

func _ready() -> void:
	add_to_group("zombies")
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	var col = CollisionShape3D.new()
	var shape = CapsuleShape3D.new()
	shape.height = 1.8
	shape.radius = 0.32
	col.shape = shape
	col.position.y = 0.9
	add_child(col)
	visual = Node3D.new()
	add_child(visual)
	limbs = Art.human(visual,true)
	home = position
	wander_angle = randf()*TAU

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	cooldown = maxf(0.0,cooldown-delta)
	var difference = target.global_position-global_position
	difference.y = 0.0
	var distance = difference.length()
	var direction = Vector3.ZERO
	var move_speed = chase_speed
	if distance < 12.0:
		if distance > 1.35:
			direction = difference.normalized()
		elif cooldown <= 0.0:
			var query = PhysicsRayQueryParameters3D.create(global_position+Vector3.UP,target.global_position+Vector3.UP,1)
			if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
				cooldown = 1.25
				attacked.emit(8.0)
	else:
		wander_timer -= delta
		if wander_timer <= 0.0:
			wander_timer = randf_range(2.0,5.0)
			wander_angle += randf_range(-1.6,1.6)
		direction = Vector3(cos(wander_angle),0,sin(wander_angle))
		if position.distance_to(home) > 7.0 or Vector2(position.x,position.z).length()>32.0:
			direction = (home-position).normalized()
		move_speed = 0.75
	velocity.x = direction.x*move_speed
	velocity.z = direction.z*move_speed
	velocity.y = -1.0 if is_on_floor() else velocity.y-24.0*delta
	move_and_slide()
	if direction.length_squared()>0.01:
		visual.rotation.y = lerp_angle(visual.rotation.y,atan2(-direction.x,-direction.z),minf(delta*9.0,1.0))
		phase += delta*7.0
	Art.animate(limbs,phase,direction.length_squared()>0.01,true)

func hit(damage: int = 1) -> bool:
	hp -= damage
	if hp <= 0:
		remove_from_group("zombies")
		queue_free()
		return true
	return false
