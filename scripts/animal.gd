extends CharacterBody3D

const Art = preload("res://scripts/art.gd")
signal died(record: Dictionary, domestic: bool)
var threat: Node3D
var threat_timer = 0.0
var record: Dictionary
var domestic = false
var target: Node3D
var home = Vector3.ZERO
var heading = 0.0
var timer = 0.0
var phase = 0.0
var visual: Node3D
var legs: Array[Node3D] = []
var juvenile = false
var fleeing = false

func _ready() -> void:
	floor_snap_length = 0.65
	floor_max_angle = deg_to_rad(47.0)
	add_to_group("animals")
	collision_layer = 8
	collision_mask = 1
	home = position
	heading = randf()*TAU
	var col = CollisionShape3D.new()
	var shape = SphereShape3D.new()
	shape.radius = 0.32
	col.shape = shape
	col.position.y = 0.32
	add_child(col)
	visual = Node3D.new()
	add_child(visual)
	if record.kind=="chicken":
		_chicken()
	else:
		_rabbit()
	if domestic:
		Art.box(visual,Vector3(0.24,0.07,0.25),Color("#497f88"),Vector3(0,0.55,-0.24))
	set_juvenile(juvenile)

func _chicken() -> void:
	var feathers = Color("#d6d1b9") if record.female else Color("#b28158")
	Art.rock(visual,Vector3(0.52,0.52,0.77),feathers,Vector3(0,0.48,0))
	Art.rock(visual,Vector3(0.32,0.34,0.33),feathers.lightened(0.13),Vector3(0,0.77,-0.30))
	var beak = Art.cylinder(visual,0.10,0.0,0.20,Color("#d3a14c"),Vector3(0,0.74,-0.51))
	beak.rotation.x = -PI/2.0
	Art.rock(visual,Vector3(0.09,0.17,0.24),Color("#a44439"),Vector3(0,0.96,-0.28))
	for side in [-1,1]:
		Art.rock(visual,Vector3(0.15,0.30,0.42),feathers.darkened(0.12),Vector3(side*0.24,0.49,0.04))
		Art.rock(visual,Vector3(0.05,0.055,0.05),Color("#292d29"),Vector3(side*0.145,0.81,-0.36))
		_leg(Vector3(side*0.13,0.30,0),Color("#bc8b43"),0.25)
	for i in range(3):
		var tail = Art.rock(visual,Vector3(0.13,0.53,0.18),feathers.darkened(0.18),Vector3((i-1)*0.12,0.65,0.32))
		tail.rotation.x = 0.62

func _rabbit() -> void:
	var fur = Color("#8c8172") if record.female else Color("#a89b80")
	Art.rock(visual,Vector3(0.48,0.45,0.72),fur,Vector3(0,0.31,0.05))
	Art.rock(visual,Vector3(0.36,0.37,0.38),fur.lightened(0.09),Vector3(0,0.46,-0.32))
	Art.rock(visual,Vector3(0.20,0.22,0.20),Color("#dfd6c5"),Vector3(0,0.34,0.46))
	for side in [-1,1]:
		var ear = Art.rock(visual,Vector3(0.12,0.48,0.12),fur,Vector3(side*0.10,0.82,-0.28))
		ear.rotation.z = side*0.17
		Art.rock(visual,Vector3(0.055,0.06,0.055),Color("#282b29"),Vector3(side*0.16,0.51,-0.39))
		_leg(Vector3(side*0.14,0.23,-0.20),fur,0.19)
		_leg(Vector3(side*0.16,0.23,0.24),fur,0.19)

func _leg(at: Vector3,color: Color,length: float) -> void:
	var leg = Node3D.new()
	leg.position = at
	visual.add_child(leg)
	Art.box(leg,Vector3(0.09,length,0.10),color,Vector3(0,-length/2.0,0))
	Art.box(leg,Vector3(0.12,0.06,0.20),color,Vector3(0,-length,-0.04))
	legs.append(leg)

func set_juvenile(value: bool) -> void:
	juvenile = value
	if is_instance_valid(visual):
		visual.scale = Vector3.ONE*(0.58 if value else 1.0)

func _physics_process(delta: float) -> void:
	var direction = Vector3.ZERO
	var speed = 0.85
	fleeing = false
	threat_timer -= delta
	if threat_timer<=0.0:
		threat_timer = 0.35
		threat = null
		var nearest = 5.0
		for zombie in get_tree().get_nodes_in_group("zombies"):
			var distance = global_position.distance_to(zombie.global_position)
			if distance>=nearest:
				continue
			var query = PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*0.4,zombie.global_position+Vector3.UP*0.85,1)
			if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
				nearest = distance
				threat = zombie
	if is_instance_valid(threat) and threat.is_in_group("zombies"):
		var away = global_position-threat.global_position
		away.y = 0.0
		if away.length()>0.05 and away.length()<6.0:
			direction = away.normalized()
			speed = 3.5 if record.kind=="rabbit" else 2.8
			fleeing = true
	if not fleeing and not domestic and is_instance_valid(target):
		var away = position-target.position
		away.y = 0.0
		if away.length()<5.0 and away.length()>0.05:
			var query = PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*0.45,target.global_position+Vector3.UP*0.7,1)
			if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
				direction = away.normalized()
				speed = 3.5 if record.kind=="rabbit" else 2.8
				fleeing = true
	if not fleeing:
		timer -= delta
		if timer<=0.0:
			timer = randf_range(1.5,4.0)
			heading += randf_range(-1.8,1.8)
		direction = Vector3(cos(heading),0,sin(heading))
	var from_home = position-home
	from_home.y = 0.0
	if Vector2(position.x,position.z).length()>30.0:
		direction = -Vector3(position.x,0,position.z).normalized()
	elif domestic and not fleeing and from_home.length()>3.0:
		direction = -from_home.normalized()
	elif not domestic and not fleeing and from_home.length()>9.0:
		direction = -from_home.normalized()
	velocity.x = direction.x*speed
	velocity.z = direction.z*speed
	velocity.y = -1.0 if is_on_floor() else velocity.y-24.0*delta
	move_and_slide()
	if get_slide_collision_count()>0 and get_real_velocity().length()<0.25:
		heading += PI*0.7
		timer = 0.0
	if direction.length_squared()>0.01:
		visual.rotation.y = lerp_angle(visual.rotation.y,atan2(-direction.x,-direction.z),minf(1.0,delta*12.0))
	phase += delta*speed*6.0
	for i in range(legs.size()):
		legs[i].rotation.x = sin(phase+i*PI)*0.55

func hit(damage: int) -> bool:
	if is_queued_for_deletion():
		return false
	record.hp = int(record.get("hp",2))-damage
	if int(record.hp)<=0:
		remove_from_group("animals")
		died.emit(record,domestic)
		queue_free()
		return true
	return false
