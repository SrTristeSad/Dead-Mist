extends Node3D

const Art = preload("res://scripts/art.gd")
const ResourceNode = preload("res://scripts/resource.gd")
const Zombie = preload("res://scripts/zombie.gd")
const Ruin = preload("res://scripts/ruin.gd")
const Terrain = preload("res://scripts/terrain.gd")
var terrain: Node3D
var fog_layers: Array[ShaderMaterial] = []
var forest_noise = FastNoiseLite.new()
var ruins: Array = []
var ruin_nodes: Array[Node3D] = []
var vehicles: Array = []
var spawn_exclusions: Array = []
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
	forest_noise.seed = seed_value ^ 25193
	forest_noise.frequency = 0.09
	forest_noise.fractal_octaves = 2
	var ground_color = Color("#68785a")
	var profiles = ["Bosque","Vale seco","Mata fechada","Campo abandonado","Bairro abandonado","Floresta morta","Região rochosa"]
	profile = "Abrigo" if base else profiles[rng.randi_range(0,profiles.size()-1)]
	if profile == "Vale seco":
		ground_color = Color("#827c5c")
	elif profile == "Mata fechada":
		ground_color = Color("#4f6854")
	elif profile == "Bairro abandonado":
		ground_color = Color("#77796b")
	elif profile=="Floresta morta":
		ground_color = Color("#807662")
	elif profile=="Região rochosa":
		ground_color = Color("#85857c")
	zombie_count = rng.randi_range(0,4) if base else rng.randi_range(0,26)
	if not base:
		_generate_ruins()
		_generate_vehicles(seed_value)
		_generate_quad_wreck()
	terrain = Terrain.new()
	add_child(terrain)
	terrain.setup(seed_value,base,profile,ruins,ground_color,vehicles)
	_fog()
	_decor(ground_color)
	if existing is Array:
		records = existing.duplicate(true)
	else:
		var abundance = rng.randf_range(0.0,1.0) if not base else 0.6
		var counts = {"tree":int(48*abundance),"stone":int(18*abundance),"iron":rng.randi_range(0,10),"berries":int(14*abundance),"water":rng.randi_range(0,5),"carrot":rng.randi_range(0,5),"potato":rng.randi_range(0,5)}
		if not base:
			if profile=="Mata fechada":
				counts.tree = int(70*abundance)
			elif profile=="Vale seco":
				counts.tree = int(18*abundance)
				counts.berries = int(5*abundance)
			elif profile=="Região rochosa":
				counts.stone = int(34*abundance)
				counts.iron = int(15*abundance)
				counts.tree = int(13*abundance)
			elif profile=="Floresta morta":
				counts.tree = int(36*abundance)
				counts.berries = int(3*abundance)
		if base:
			counts = {"tree":24,"stone":10,"iron":3,"berries":6,"water":2,"carrot":3,"potato":3}
		for kind in counts:
			for i in range(int(counts[kind])):
				var p = _free_point(6.5,32.0,str(kind))
				if p != Vector2.ZERO:
					var record = {"kind":kind,"x":p.x,"z":p.y,"hp":3 if kind=="tree" else 2}
					if kind=="tree" and profile=="Floresta morta":
						record["dead_tree"] = true
					records.append(record)
	if not base:
		for vehicle in vehicles:
			records.append(vehicle)
		for ruin in ruins:
			var loot_pos = Vector2(float(ruin.x),float(ruin.z))
			records.append({"kind":"loot","x":loot_pos.x,"z":loot_pos.y,"hp":1,
				"items":{"water":rng.randi_range(0,2),"iron":rng.randi_range(0,3),"berries":rng.randi_range(0,3),"wood":rng.randi_range(1,4),"pistol":1 if rng.randf()<0.24 else 0,"ammo":rng.randi_range(0,8),"arrow":rng.randi_range(0,5),"bolt":rng.randi_range(0,3)}})
	zombie_root = Node3D.new()
	zombie_root.name = "Zombies"
	add_child(zombie_root)

func _generate_ruins() -> void:
	var count = rng.randi_range(2,4) if profile=="Bairro abandonado" else rng.randi_range(0,2)
	for i in range(count):
		for attempt in range(35):
			var a = rng.randf()*TAU
			var p = Vector2(cos(a),sin(a))*rng.randf_range(14.0,25.0)
			var free = true
			for record in ruins:
				if p.distance_to(Vector2(float(record.x),float(record.z)))<Ruin.RADIUS*2.0:
					free = false
					break
			if not free:
				continue
			var record = {"x":p.x,"z":p.y,"style":rng.randi_range(0,1),"rotation":rng.randi_range(0,3)}
			ruins.append(record)
			var house = Ruin.new()
			house.record = record
			house.position = Vector3(p.x,0,p.y)
			house.rotation.y = float(record.rotation)*PI/2.0
			add_child(house)
			ruin_nodes.append(house)
			break

func _generate_vehicles(seed_value: int) -> void:
	# Keep roadside placement deterministic and independent of installed art.
	var road_rng = RandomNumberGenerator.new()
	road_rng.seed = seed_value
	var path_angle = road_rng.randf()*TAU
	var axis = Vector2(cos(path_angle),sin(path_angle))
	var side = Vector2(-axis.y,axis.x)
	var count = rng.randi_range(2,5) if profile=="Bairro abandonado" else rng.randi_range(0,2)
	for i in range(count):
		for attempt in range(40):
			var along = rng.randf_range(10.0,27.0)*(-1.0 if rng.randf()<0.5 else 1.0)
			var shoulder = rng.randf_range(3.7,5.8)*(-1.0 if rng.randf()<0.5 else 1.0)
			var point = axis*along+side*(shoulder-sin(along*0.12)*2.2)
			if point.length()>29.0:
				continue
			var free = true
			for house in ruins:
				if point.distance_to(Vector2(float(house.x),float(house.z)))<Ruin.RADIUS+3.2:
					free = false
					break
			for car in vehicles:
				if point.distance_to(Vector2(float(car.x),float(car.z)))<6.0:
					free = false
					break
			if not free:
				continue
			var facing = atan2(-axis.x,-axis.y)+rng.randf_range(-0.22,0.22)
			if rng.randf()<0.5:
				facing += PI
			vehicles.append({"kind":"vehicle","x":point.x,"z":point.y,"rotation":facing,
				"hp":1,"looted":false,"items":{"iron":rng.randi_range(1,3),"water":rng.randi_range(0,2),
				"wood":rng.randi_range(0,2),"ammo":rng.randi_range(0,5),"fuel":rng.randi_range(0,2)}})
			break

func _generate_quad_wreck() -> void:
	if rng.randf()>0.40:
		return
	# Use the same reserved footprint system as roadside wrecks.
	for attempt in range(35):
		var angle = rng.randf()*TAU
		var p = Vector2(cos(angle),sin(angle))*rng.randf_range(13.0,27.0)
		var free = true
		for house in ruins:
			if p.distance_to(Vector2(float(house.x),float(house.z)))<Ruin.RADIUS+3.2:
				free = false
				break
		for car in vehicles:
			if p.distance_to(Vector2(float(car.x),float(car.z)))<6.0:
				free = false
				break
		if not free:
			continue
		vehicles.append({"kind":"quad_wreck","x":p.x,"z":p.y,"rotation":angle,"hp":1,"looted":false,"items":{"iron":0}})
		return

func update_views(player: Vector3) -> void:
	for house in ruin_nodes:
		if is_instance_valid(house):
			house.update_view(player)

func _free_point(minimum: float, maximum: float,kind: String = "") -> Vector2:
	for attempt in range(35):
		var angle = rng.randf()*TAU
		var distance = sqrt(rng.randf_range(minimum*minimum,maximum*maximum))
		var p = Vector2(cos(angle),sin(angle))*distance
		var free = true
		if not is_base and kind=="tree" and attempt<26:
			var cover = forest_noise.get_noise_2d(p.x,p.y)
			if cover < (-0.16 if profile=="Mata fechada" else 0.04):
				continue
			var axis = Vector2(cos(terrain.path_angle),sin(terrain.path_angle))
			if absf(p.cross(axis)-sin(p.dot(axis)*0.12)*2.2)<2.2:
				continue
		for ruin in ruins:
			if p.distance_to(Vector2(float(ruin.x),float(ruin.z)))<Ruin.RADIUS:
				free = false
				break
		for car in vehicles:
			if p.distance_to(Vector2(float(car.x),float(car.z)))<4.0:
				free = false
				break
		for exclusion in spawn_exclusions:
			if p.distance_to(exclusion)<2.7:
				free = false
				break
		for r in records:
			if p.distance_to(Vector2(float(r["x"]),float(r["z"])))<2.9:
				free = false
				break
		if free and is_instance_valid(terrain):
			var center_height = height_at(p.x,p.y)
			for offset in [Vector2(0.7,0),Vector2(-0.7,0),Vector2(0,0.7),Vector2(0,-0.7)]:
				if absf(height_at(p.x+offset.x,p.y+offset.y)-center_height)>0.50:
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
		_spawn_zombie(p,player,attack_callback)
		spawn_exclusions.append(p)

func _spawn_zombie(p: Vector2,player: Node3D,attack_callback: Callable) -> Node3D:
	var zombie = Zombie.new()
	zombie.position = Vector3(p.x,height_at(p.x,p.y)+0.1,p.y)
	zombie.target = player
	zombie.chase_speed = rng.randf_range(1.7,3.1)
	zombie.attacked.connect(attack_callback)
	zombie_root.add_child(zombie)
	return zombie

func reinforce_base(player: Node3D,building: Node3D,attack_callback: Callable) -> bool:
	if not is_base or zombie_root.get_child_count()>=4:
		return false
	for attempt in range(25):
		var angle = rng.randf()*TAU
		var p = Vector2(cos(angle),sin(angle))*rng.randf_range(30.5,31.5)
		if p.distance_to(Vector2(player.position.x,player.position.z))<12.0:
			continue
		if is_instance_valid(building) and building.occupied(p):
			continue
		var blocked = false
		for record in records:
			if p.distance_to(Vector2(float(record.x),float(record.z)))<2.0:
				blocked = true
				break
		for group in ["zombies","animals"]:
			for actor in get_tree().get_nodes_in_group(group):
				if p.distance_to(Vector2(actor.position.x,actor.position.z))<4.0:
					blocked = true
					break
		if not blocked:
			_spawn_zombie(p,player,attack_callback)
			return true
	return false

func spawn_resource(record: Dictionary, now: float) -> void:
	var obj = ResourceNode.new()
	obj.record = record
	obj.position = Vector3(float(record["x"]),height_at(float(record.x),float(record.z)),float(record["z"]))
	if record.kind in ["vehicle","quad_wreck"]:
		obj.rotation.y = float(record.get("rotation",0.0))
	add_child(obj)
	obj.refresh(now)

func remove_resource(obj: Node3D) -> void:
	records.erase(obj.record)
	obj.remove_from_group("resources")
	obj.queue_free()

func height_at(x: float,z: float) -> float:
	return terrain.ground_height(Vector2(x,z)) if is_instance_valid(terrain) else 0.0

func _fog() -> void:
	var levels = [0.22,1.15,2.6,4.6,6.5]
	var densities = [0.48,0.52,0.55,0.58,0.40]
	for i in range(levels.size()):
		var mat = ShaderMaterial.new()
		mat.shader = FOG
		mat.set_shader_parameter("radius",RADIUS)
		mat.set_shader_parameter("layer_phase",float(i)*6.79)
		mat.set_shader_parameter("layer_density",densities[i])
		fog_layers.append(mat)
		var fog = MeshInstance3D.new()
		var plane = PlaneMesh.new()
		plane.size = Vector2(92,92)
		fog.mesh = plane
		fog.material_override = mat
		fog.position.y = levels[i]
		fog.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fog)

func update_fog(color: Color,light: float,rain: float = 0.0) -> void:
	for mat in fog_layers:
		mat.set_shader_parameter("fog_color",color)
		mat.set_shader_parameter("thickness",lerpf(10.8,8.0,light)+rain*2.0)

func _decor(color: Color) -> void:
	var amount = 175 if profile=="Mata fechada" else (45 if profile in ["Vale seco","Floresta morta","Região rochosa"] else 100)
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for i in range(amount):
		var angle = rng.randf()*TAU
		var p = Vector2(cos(angle),sin(angle))*sqrt(rng.randf())*32.0
		if p.length()<5.0:
			continue
		var blocked = false
		for ruin in ruins:
			if p.distance_to(Vector2(float(ruin.x),float(ruin.z)))<6.2:
				blocked = true
				break
		for car in vehicles:
			if p.distance_to(Vector2(float(car.x),float(car.z)))<3.2:
				blocked = true
				break
		if blocked:
			continue
		var axis = Vector2(cos(terrain.path_angle),sin(terrain.path_angle))
		if absf(p.cross(axis)-sin(p.dot(axis)*0.12)*2.2)<1.9:
			continue
		for j in range(3):
			var x = p.x+j*0.14
			var h = height_at(x,p.y)
			var size = rng.randf_range(0.65,1.35)
			var basis = Basis(Vector3.FORWARD,rng.randf_range(-0.3,0.3)).scaled(Vector3(size,size,size))
			transforms.append(Transform3D(basis,Vector3(x,h+0.12*size,p.y)))
			colors.append(color.lightened(rng.randf_range(0.04,0.24)))
	if transforms.is_empty():
		return
	var mesh = CylinderMesh.new()
	mesh.bottom_radius = 0.05
	mesh.top_radius = 0.0
	mesh.height = 0.24
	mesh.radial_segments = 4
	var material = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	var instances = MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = true
	instances.mesh = mesh
	instances.instance_count = transforms.size()
	for i in range(transforms.size()):
		instances.set_instance_transform(i,transforms[i])
		instances.set_instance_color(i,colors[i])
	var grass = MultiMeshInstance3D.new()
	grass.multimesh = instances
	grass.material_override = material
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass)
