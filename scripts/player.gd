extends CharacterBody3D

const Art = preload("res://scripts/art.gd")
var visual: Node3D
var limbs: Dictionary
var phase = 0.0
var speed = 6.0

func _ready() -> void:
	var hitbox = CollisionShape3D.new()
	var capsule = CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	hitbox.shape = capsule
	hitbox.position.y = 0.9
	add_child(hitbox)
	visual = Node3D.new()
	add_child(visual)
	limbs = Art.human(visual, false)
	collision_layer = 2
	collision_mask = 1 | 4

func _physics_process(delta: float) -> void:
	var axis = Input.get_vector("left","right","up","down")
	var direction = Vector3(axis.x,0,axis.y)
	var target = direction * speed
	velocity.x = move_toward(velocity.x,target.x,35.0*delta)
	velocity.z = move_toward(velocity.z,target.z,35.0*delta)
	velocity.y = -1.0 if is_on_floor() else velocity.y - 24.0*delta
	move_and_slide()
	if direction.length_squared() > 0.01:
		visual.rotation.y = lerp_angle(visual.rotation.y,atan2(-direction.x,-direction.z),minf(delta*14.0,1.0))
		phase += delta * 11.0
	Art.animate(limbs,phase,axis.length_squared()>0.01,false)

func reset_motion() -> void:
	velocity = Vector3.ZERO
