extends Node3D

const Art = preload("res://scripts/art.gd")
const ResourceNode = preload("res://scripts/resource.gd")
const Zombie = preload("res://scripts/zombie.gd")
const FOG = preload("res://scripts/fog.gdshader")
const RADIUS = 36.0
var records: Array = []
var rng = RandomNumberGenerator.new()
var profile = ""
var zombie_count = 0
var is_base = false
var zombie_root: Node3D

func generate(seed_value: int, base: bool, existing: Variant = null) -> void:
	is_base = base
	rng.seed = seed_value
	var ground_color = Color("#68785a")
	var profiles = ["Bosque","Vale seco","Mata fechada","Campo abandonado"]
	profile = "Abrigo" if base else profiles[rng.randi_range(0,profiles.size()-1)]
	if profile == "Vale seco":
		ground_color = Color("#827c5c")
	elif profile == "Mata fechada":
		ground_color = Color("#4f6854")
	_ground(ground_color)
	_fog()
	_decor(ground_color)
	zombie_count = rng.randi_range(0,4) if base else rng.randi_range(0,26)
	if existing is Array:
		records = existing.duplicate(true)
	else:
		var abundance = rng.randf_range(0.0,1.0) if not base else 0.6
		var counts = {"tree":int(48*abundance),"stone":int(18*abundance),"iron":rng.randi_range(0,10),"berries":int(14*abundance),"water":rng.randi_range(0,5),"carrot":rng.randi_range(0,5),"potato":rng.randi_range(0,5)}
		if base:
			counts = {"tree":24,"stone":10,"iron":3,"berries":6,"water":2,"carrot":3,"potato":3}
		for kind in counts:
			for i in range(int(counts[kind])):
				var p = _free_point(6.5,32.0)
				if p != Vector2.ZERO:
					records.append({"kind":kind,"x":p.x,"z":p.y,"hp":3 if kind=="tree" else 2})
	zombie_root = Node3D.new()
	zombie_root.name = "Zombies"
	add_child(zombie_root)

func _free_point(minimum: float, maximum: float) -> Vector2:
	for attempt in range(35):
		var angle = rng.randf()*TAU
		var distance = sqrt(rng.randf_range(minimum*minimum,maximum*maximum))
		var p = Vector2(cos(angle),sin(angle))*distance
		var free = true
		for r in records:
			if p.distance_to(Vector2(float(r["x"]),float(r["z"])))<2.9:
				free = false
				break
		if free:
			return p
	return Vector2.ZERO

func populate(player: Node3D, now: float, attack_callback: Callable) -> void:
	for record in records:
		spawn_resource(record,now)
	for i in range(zombie_count):
		var p = _free_point(14.0,31.0)
		if p == Vector2.ZERO:
			continue
		var z = Zombie.new()
		z.position = Vector3(p.x,0.1,p.y)
		z.target = player
		z.chase_speed = rng.randf_range(1.7,3.1)
		z.attacked.connect(attack_callback)
		zombie_root.add_child(z)

func spawn_resource(record: Dictionary, now: float) -> void:
	var obj = ResourceNode.new()
	obj.record = record
	obj.position = Vector3(float(record["x"]),0,float(record["z"]))
	add_child(obj)
	obj.refresh(now)

func remove_resource(obj: Node3D) -> void:
	records.erase(obj.record)
	obj.remove_from_group("resources")
	obj.queue_free()

func _ground(color: Color) -> void:
	var ground = StaticBody3D.new()
	ground.collision_layer = 1
	add_child(ground)
	Art.box(ground,Vector3(92,0.5,92),color,Vector3(0,-0.25,0))
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(92,0.5,92)
	col.shape = shape
	col.position.y = -0.25
	ground.add_child(col)

func _fog() -> void:
	var mat = ShaderMaterial.new()
	mat.shader = FOG
	mat.set_shader_parameter("radius",RADIUS)
	for level in [0.12,0.7,1.5,2.7]:
		var fog = MeshInstance3D.new()
		var plane = PlaneMesh.new()
		plane.size = Vector2(92,92)
		fog.mesh = plane
		fog.material_override = mat
		fog.position.y = level
		fog.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fog)

func _decor(color: Color) -> void:
	for i in range(90):
		var angle = rng.randf()*TAU
		var p = Vector2(cos(angle),sin(angle))*sqrt(rng.randf())*34.0
		var patch = Art.rock(self,Vector3(rng.randf_range(0.8,3.2),0.025,rng.randf_range(0.7,2.5)),color.darkened(rng.randf_range(0.04,0.14)),Vector3(p.x,0.012,p.y))
		patch.rotation.y = angle
		if i%3 == 0:
			for j in range(3):
				var blade = Art.cylinder(self,0.07,0.0,rng.randf_range(0.18,0.38),color.lightened(0.08),Vector3(p.x+j*0.14,0.12,p.y))
				blade.rotation.z = rng.randf_range(-0.25,0.25)
