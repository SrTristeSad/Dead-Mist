extends CharacterBody3D

const Art = preload("res://scripts/art.gd")
const Models = preload("res://scripts/models.gd")
const Quad = preload("res://scripts/quad.gd")
const Archery = preload("res://scripts/archery.gd")
var driving = false
var drive_fuel = 0.0
var distance_driven = 0.0
var bike_visual: Node3D
var body_shape: CapsuleShape3D
const Synty = preload("res://scripts/synty.gd")
var synty_skeleton: Skeleton3D
var synty_grip: Node3D
var external_model: Node3D
var external_animation: AnimationPlayer
var visual: Node3D
var limbs: Dictionary
var phase = 0.0
var speed = 6.0
var hand_item: Node3D
var equipped = "hands"
var action_left = 0.0
var action_duration = 0.35
var action_kind = ""
var action_angle = 0.0

func _ready() -> void:
	floor_snap_length = 0.65
	floor_max_angle = deg_to_rad(47.0)
	var hitbox = CollisionShape3D.new()
	var capsule = CapsuleShape3D.new()
	body_shape = capsule
	capsule.radius = 0.35
	capsule.height = 1.8
	hitbox.shape = capsule
	hitbox.position.y = 0.9
	add_child(hitbox)
	visual = Node3D.new()
	add_child(visual)
	limbs = Art.human(visual, false)
	hand_item = Node3D.new()
	limbs["arm_1"].add_child(hand_item)
	hand_item.position = Vector3(0,-0.54,0)
	external_model = Synty.human(visual,false)
	if external_model!=null:
		synty_skeleton = Models.skeleton(external_model)
		synty_grip = Node3D.new()
		visual.add_child(synty_grip)
	else:
		external_model = Models.spawn(visual,"characters/Characters_Matt.gltf",1.95,PI)
	if external_model!=null:
		external_animation = Models.animation_player(external_model)
		# Keep the original rig available for equipped items until a proper bone socket is mapped.
		_update_model_visibility()
		Models.animate(external_animation,["idle","stand"])
	collision_layer = 2
	collision_mask = 1 | 4

func _physics_process(delta: float) -> void:
	if driving:
		_drive(delta)
		return
	var axis = Input.get_vector("left","right","up","down")
	var direction = Vector3(axis.x,0,axis.y)
	var target = direction * speed * (0.55 if action_left>0.0 else 1.0)
	velocity.x = move_toward(velocity.x,target.x,35.0*delta)
	velocity.z = move_toward(velocity.z,target.z,35.0*delta)
	velocity.y = -1.0 if is_on_floor() else velocity.y - 24.0*delta
	move_and_slide()
	if action_left>0.0:
		visual.rotation.y = action_angle
	elif direction.length_squared() > 0.01:
		visual.rotation.y = lerp_angle(visual.rotation.y,atan2(-direction.x,-direction.z),minf(delta*14.0,1.0))
		phase += delta * 11.0
	Art.animate(limbs,phase,axis.length_squared()>0.01,false)
	if equipped!="hands":
		limbs["arm_1"].rotation.x = 0.35 if equipped!="pistol" else 0.85
	if action_left>0.0:
		var progress = clampf(1.0-action_left/action_duration,0.0,1.0)
		var swing = sin(progress*PI)
		var angle = 0.4+1.75*swing
		if action_kind in ["shoot","archery"]:
			angle = 1.57-0.28*swing
		elif action_kind=="thrust":
			angle = 0.65+0.95*swing
		limbs["arm_1"].rotation.x = angle
		if action_kind=="archery":
			limbs["arm_-1"].rotation.x = 1.15
		action_left = maxf(0.0,action_left-delta)
	if is_instance_valid(synty_skeleton):
		var action = sin(clampf(1.0-action_left/action_duration,0.0,1.0)*PI) if action_left>0.0 else 0.0
		Synty.pose(synty_skeleton,phase,axis.length_squared()>0.01,false,action,equipped!="hands")
		Synty.grip(synty_skeleton,visual,synty_grip)
	elif is_instance_valid(external_model) and external_model.visible:
		if action_left>0.0:
			Models.animate(external_animation,["attack","punch","idle"])
		elif axis.length_squared()>0.01:
			Models.animate(external_animation,["run","walk"])
		else:
			Models.animate(external_animation,["idle","stand"])

func reset_motion() -> void:
	velocity = Vector3.ZERO
	action_left = 0.0

func perform_action(kind: String,point: Vector3,duration: float = 0.35) -> void:
	var direction = point-global_position
	direction.y = 0.0
	if direction.length_squared()>0.01:
		action_angle = atan2(-direction.x,-direction.z)
	else:
		action_angle = visual.rotation.y
	visual.rotation.y = action_angle
	action_kind = kind
	action_duration = duration
	action_left = duration

func set_equipment(item: String) -> void:
	if item==equipped:
		return
	equipped = item
	for child in hand_item.get_children():
		hand_item.remove_child(child)
		child.queue_free()
	if item in Archery.WEAPONS:
		Archery.weapon(hand_item,item)
	else:
		Art.equipment(hand_item,item)
	if is_instance_valid(synty_grip):
		for child in synty_grip.get_children():
			synty_grip.remove_child(child)
			child.queue_free()
		if item in Archery.WEAPONS:
			Archery.weapon(synty_grip,item)
		else:
			Art.equipment(synty_grip,item)
	_update_model_visibility()

func _update_model_visibility() -> void:
	if not is_instance_valid(external_model):
		return
	# Imported survivor is used unarmed; equipped actions retain the working grip rig.
	var imported = equipped=="hands" or is_instance_valid(synty_skeleton)
	external_model.visible = imported
	for child in visual.get_children():
		if child!=external_model and child!=synty_grip and child is Node3D:
			child.visible = not imported

func set_driving(value: bool,heading: float = 0.0) -> void:
	if driving==value:
		return
	driving = value
	reset_motion()
	distance_driven = 0.0
	visual.visible = not driving
	body_shape.radius = 0.72 if driving else 0.35
	if driving:
		bike_visual = Quad.visual(self)
		bike_visual.rotation.y = heading
	else:
		if is_instance_valid(bike_visual):
			remove_child(bike_visual)
			bike_visual.queue_free()
		bike_visual = null
		visual.rotation.y = heading

func _drive(delta: float) -> void:
	var axis = Input.get_vector("left","right","up","down")
	var direction = Vector3(axis.x,0,axis.y)
	var target_velocity = direction*Quad.SPEED if drive_fuel>0.001 else Vector3.ZERO
	velocity.x = move_toward(velocity.x,target_velocity.x,19.0*delta)
	velocity.z = move_toward(velocity.z,target_velocity.z,19.0*delta)
	velocity.y = -1.0 if is_on_floor() else velocity.y-24.0*delta
	var before = global_position
	move_and_slide()
	var moved = Vector2(global_position.x-before.x,global_position.z-before.z).length()
	distance_driven += moved
	drive_fuel = maxf(0.0,drive_fuel-moved*Quad.FUEL_PER_METER)
	if direction.length_squared()>0.01 and drive_fuel>0.0:
		bike_visual.rotation.y = lerp_angle(bike_visual.rotation.y,atan2(-direction.x,-direction.z),minf(delta*7.0,1.0))
