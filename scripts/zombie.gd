extends CharacterBody3D

signal attacked(amount: float)
const Art = preload("res://scripts/art.gd")
const Models = preload("res://scripts/models.gd")
const Synty = preload("res://scripts/synty.gd")
var synty_skeleton: Skeleton3D
var external_model: Node3D
var external_animation: AnimationPlayer
var attack_visual = 0.0
const Steering = preload("res://scripts/steering.gd")
var memory = 0.0
var last_seen = Vector3.ZERO
var turn_bias = 1
var following_wall = false
var steer_time = 0.0
var steer_direction = Vector3.ZERO
var target: Node3D
var prey: Node3D
var sense_timer = 0.0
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
	floor_snap_length = 0.65
	floor_max_angle = deg_to_rad(47.0)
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
	external_model = Synty.human(visual,true)
	if external_model!=null:
		synty_skeleton = Models.skeleton(external_model)
	else:
		external_model = Models.spawn(visual,"characters/Zombie_Basic.gltf",1.9,PI)
	if external_model==null:
		limbs = Art.human(visual,true)
	else:
		external_animation = Models.animation_player(external_model)
		Models.animate(external_animation,["idle","stand"])
	home = position
	wander_angle = randf()*TAU
	turn_bias = -1 if randf()<0.5 else 1

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	cooldown = maxf(0.0,cooldown-delta)
	attack_visual = maxf(0.0,attack_visual-delta)
	var direction = Vector3.ZERO
	var move_speed = chase_speed
	var space = get_world_3d().direct_space_state
	sense_timer -= delta
	if sense_timer<=0.0 or not is_instance_valid(prey) or prey.is_queued_for_deletion():
		sense_timer = 0.3
		_choose_prey(space)
	memory = maxf(0.0,memory-delta)
	var visible = false
	var distance = INF
	var barrier: Dictionary = {}
	if is_instance_valid(prey) and not prey.is_queued_for_deletion():
		var difference = prey.global_position-global_position
		difference.y = 0.0
		distance = difference.length()
		if distance<12.0:
			barrier = _sight_hit(space,prey)
			visible = barrier.is_empty()
		if visible:
			memory = 5.0
			last_seen = prey.global_position
		if not barrier.is_empty() and (memory>0.0 or distance<5.0):
			var body = barrier.collider
			if body.has_meta("defense_owner") and body.has_meta("defense_key"):
				var owner = body.get_meta("defense_owner")
				if is_instance_valid(owner) and barrier.position.distance_to(global_position+Vector3.UP*0.9)<1.85:
					var key = str(body.get_meta("defense_key"))
					if not owner.defense_record(key).is_empty():
						_face(barrier.position,delta)
						if cooldown<=0.0:
							cooldown = 1.55
							attack_visual = 0.55
							owner.damage_defense(key,6)
						_walk(Vector3.ZERO,0.0,delta)
						return
		if visible and distance<=1.35:
			_face(prey.global_position,delta)
			if cooldown<=0.0:
				cooldown = 1.25
				attack_visual = 0.55
				if prey==target:
					attacked.emit(8.0)
				elif prey.is_in_group("animals"):
					prey.hit(1)
		elif visible or memory>0.0:
			var goal = last_seen-global_position
			goal.y = 0.0
			if goal.length()>0.55:
				direction = goal.normalized()
			else:
				memory = 0.0
		elif distance<5.0 and not barrier.is_empty() and barrier.collider.has_meta("defense_key"):
			direction = difference.normalized()
	if not visible and memory<=0.0 and direction.length_squared()<0.01:
		wander_timer -= delta
		if wander_timer<=0.0:
			wander_timer = randf_range(2.0,5.0)
			wander_angle += randf_range(-1.6,1.6)
		direction = Vector3(cos(wander_angle),0,sin(wander_angle))
		if position.distance_to(home)>7.0 or Vector2(position.x,position.z).length()>32.0:
			direction = (home-position).normalized()
		move_speed = 0.75
	if Vector2(position.x,position.z).length()>33.0:
		direction = -Vector3(position.x,0,position.z).normalized()
	steer_time -= delta
	if direction.length_squared()>0.01:
		if steer_time<=0.0 or steer_direction.dot(direction)<-0.3:
			var result = Steering.choose(space,global_position,direction,turn_bias,following_wall)
			steer_direction = result.direction
			turn_bias = result.bias
			following_wall = result.following
			steer_time = 0.25
		direction = steer_direction
	else:
		steer_direction = Vector3.ZERO
		steer_time = 0.0
	_walk(direction,move_speed,delta)

func _walk(direction: Vector3,move_speed: float,delta: float) -> void:
	velocity.x = direction.x*move_speed
	velocity.z = direction.z*move_speed
	velocity.y = -1.0 if is_on_floor() else velocity.y-24.0*delta
	move_and_slide()
	if direction.length_squared()>0.01:
		visual.rotation.y = lerp_angle(visual.rotation.y,atan2(-direction.x,-direction.z),minf(delta*9.0,1.0))
		phase += delta*7.0
	if is_instance_valid(synty_skeleton):
		Synty.pose(synty_skeleton,phase,direction.length_squared()>0.01,true)
	elif external_model==null:
		Art.animate(limbs,phase,direction.length_squared()>0.01,true)
		if attack_visual>0.0:
			limbs["arm_1"].rotation.x = 1.18+sin(attack_visual*PI/0.55)*0.70
	else:
		if attack_visual>0.0:
			Models.animate(external_animation,["attack","walk","idle"])
		elif direction.length_squared()>0.01:
			Models.animate(external_animation,["walk","run","idle"])
		else:
			Models.animate(external_animation,["idle","stand"])

func hit(damage: int = 1) -> bool:
	if is_queued_for_deletion():
		return false
	hp -= damage
	if hp <= 0:
		remove_from_group("zombies")
		queue_free()
		return true
	return false

func _face(point: Vector3,delta: float) -> void:
	var direction = point-global_position
	direction.y = 0.0
	if direction.length_squared()>0.01:
		visual.rotation.y = lerp_angle(visual.rotation.y,atan2(-direction.x,-direction.z),minf(delta*14.0,1.0))

func _sight_hit(space: PhysicsDirectSpaceState3D,obj: Node3D) -> Dictionary:
	var height = 1.0 if obj==target else 0.45
	var query = PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*0.9,obj.global_position+Vector3.UP*height,1)
	return space.intersect_ray(query)

func _choose_prey(space: PhysicsDirectSpaceState3D) -> void:
	var candidate: Node3D = null
	var best = 12.0
	var player_distance = global_position.distance_to(target.global_position)
	if player_distance<best:
		var hit = _sight_hit(space,target)
		if hit.is_empty() or (player_distance<5.0 and hit.collider.has_meta("defense_key")):
			candidate = target
			best = player_distance
	if candidate!=target or best>4.0:
		for animal in get_tree().get_nodes_in_group("animals"):
			if animal.is_queued_for_deletion():
				continue
			var distance = global_position.distance_to(animal.global_position)
			if distance>=minf(best,7.0):
				continue
			var hit = _sight_hit(space,animal)
			if hit.is_empty() or (distance<5.0 and hit.collider.has_meta("defense_key")):
				candidate = animal
				best = distance
	if candidate!=null:
		if candidate!=prey:
			memory = 0.0
		prey = candidate
	elif not is_instance_valid(prey) or prey.is_queued_for_deletion() or memory<=0.0:
		prey = null
