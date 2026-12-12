extends Node3D

const Models = preload("res://scripts/models.gd")
const ROOT = "res://assets/synty_source/sky/"
const PERIOD = 100.0
const TRANSITION = 18.0
const DROP_COUNT = 220
const LABELS = ["Céu limpo","Nublado","Chuva","Tempestade"]
const CLOUD_LEVELS = [0.18,0.70,0.95,1.0]
const RAIN_LEVELS = [0.0,0.0,0.58,1.0]
const WIND_LEVELS = [0.55,1.15,1.75,3.0]
var seed_value = 1
var cover = 0.18
var rain = 0.0
var wind = 0.55
var current = 0
var wind_direction = Vector2(1.0,0.0)
var clouds: Array[Node3D] = []
var cloud_materials: Array[StandardMaterial3D] = []
var dome: Node3D
var dome_materials: Array[StandardMaterial3D] = []
var rain_mesh: MultiMeshInstance3D
var rain_instances: MultiMesh
var drop_positions: Array[Vector3] = []
var drop_ground: Array[float] = []
var rng = RandomNumberGenerator.new()
var sky_texture: Texture2D
var region: Node3D
var focus: Node3D
var view_camera: Camera3D
var visual_time = 0.0
var last_center = Vector2.ZERO

static func state_for(seed: int,slot: int) -> int:
	if slot<=0:
		return 0
	var random = RandomNumberGenerator.new()
	random.seed = seed ^ (slot*104729)
	var value = random.randf()
	if value<0.34:
		return 0
	if value<0.66:
		return 1
	if value<0.91:
		return 2
	return 3

static func sample(seed: int,elapsed: float) -> Dictionary:
	var time = maxf(0.0,elapsed)
	var slot = floori(time/PERIOD)
	var next = state_for(seed,slot)
	var prior = state_for(seed,slot-1)
	var blend = smoothstep(0.0,TRANSITION,fposmod(time,PERIOD))
	return {"state":next,"cover":lerpf(CLOUD_LEVELS[prior],CLOUD_LEVELS[next],blend),
		"rain":lerpf(RAIN_LEVELS[prior],RAIN_LEVELS[next],blend),
		"wind":lerpf(WIND_LEVELS[prior],WIND_LEVELS[next],blend)}

func setup(seed: int,player: Node3D,camera: Camera3D) -> void:
	seed_value = seed
	focus = player
	view_camera = camera
	rng.seed = seed ^ 67821
	var angle = rng.randf()*TAU
	wind_direction = Vector2(cos(angle),sin(angle))
	var tex_path = ROOT+"Textures/SimpleSky.png"
	if ResourceLoader.exists(tex_path):
		var texture = ResourceLoader.load(tex_path)
		if texture is Texture2D:
			sky_texture = texture
	_create_sky()
	_create_rain()

func bind_region(zone: Node3D) -> void:
	region = zone
	last_center = Vector2(99999,99999)
	drop_positions.clear()
	drop_ground.clear()
	if is_instance_valid(rain_mesh):
		rain_instances.visible_instance_count = 0

func update_weather(elapsed: float) -> void:
	var data = sample(seed_value,elapsed)
	current = data.state
	cover = data.cover
	rain = data.rain
	wind = data.wind

func description() -> String:
	return LABELS[current]

func _create_sky() -> void:
	# Dome remains a background element; its original UVs sample the supplied texture.
	dome = Models.spawn(self,ROOT+"FBX/SkyDome.fbx",190.0)
	if dome!=null:
		_style(dome,dome_materials,false)
		dome.position.y = -30.0
	for i in range(9):
		var file = ROOT+"FBX/Cloud_%02d.fbx" % (i%6+1)
		var cloud = Models.spawn(self,file,2.8+rng.randf()*2.4,rng.randf()*TAU)
		if cloud==null:
			continue
		_style(cloud,cloud_materials,true)
		var angle = i*TAU/9.0
		var distance = 36.0+rng.randf()*17.0
		cloud.position = Vector3(cos(angle)*distance,11.0+rng.randf()*5.0,sin(angle)*distance)
		clouds.append(cloud)

func _style(node: Node,materials: Array[StandardMaterial3D],cloud: bool) -> void:
	if node is MeshInstance3D and node.mesh!=null:
		var material = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.albedo_color = Color.WHITE
		if sky_texture!=null:
			material.albedo_texture = sky_texture
		if cloud:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		materials.append(material)
	for child in node.get_children():
		_style(child,materials,cloud)

func _create_rain() -> void:
	var mesh = CylinderMesh.new()
	mesh.top_radius = 0.012
	mesh.bottom_radius = 0.008
	mesh.height = 0.52
	mesh.radial_segments = 4
	var material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.73,0.84,0.94,0.46)
	rain_instances = MultiMesh.new()
	rain_instances.transform_format = MultiMesh.TRANSFORM_3D
	rain_instances.mesh = mesh
	rain_instances.instance_count = DROP_COUNT
	rain_instances.visible_instance_count = 0
	rain_mesh = MultiMeshInstance3D.new()
	rain_mesh.multimesh = rain_instances
	rain_mesh.material_override = material
	rain_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain_mesh)

func _spawn_drop(index: int,center: Vector2,initial: bool) -> void:
	var x = center.x+rng.randf_range(-22.0,22.0)
	var z = center.y+rng.randf_range(-18.0,18.0)
	var floor_height = region.height_at(x,z) if is_instance_valid(region) else 0.0
	var y = floor_height+rng.randf_range(0.3,11.5) if initial else floor_height+11.5
	if index>=drop_positions.size():
		drop_positions.append(Vector3(x,y,z))
		drop_ground.append(floor_height)
	else:
		drop_positions[index] = Vector3(x,y,z)
		drop_ground[index] = floor_height

func visual_update(delta: float,daylight: float) -> void:
	if not is_instance_valid(focus):
		return
	visual_time += delta
	var center = Vector2(focus.global_position.x,focus.global_position.z)
	var sky_tint = Color("#405375").lerp(Color.WHITE,daylight).lerp(Color("#7b8797"),cover*0.43)
	for material in dome_materials:
		material.albedo_color = sky_tint
	for material in cloud_materials:
		var tint = Color("#63738e").lerp(Color("#deded4"),daylight)
		tint = tint.darkened(cover*0.28)
		tint.a = lerpf(0.16,0.78,cover)
		material.albedo_color = tint
	# The isometric camera looks down: keep the cloud meshes on the periphery,
	# never between the camera and the active central gameplay area.
	for cloud in clouds:
		cloud.position.x += wind_direction.x*wind*delta
		cloud.position.z += wind_direction.y*wind*delta
		var point = Vector2(cloud.position.x,cloud.position.z)
		if point.length()>72.0:
			var side = Vector2(-wind_direction.y,wind_direction.x)
			var offset = clampf(point.dot(side),-50.0,50.0)
			point = -wind_direction*65.0+side*offset
			cloud.position.x = point.x
			cloud.position.z = point.y
		cloud.visible = point.distance_to(center)>25.0 and cover>0.12
	if not is_instance_valid(region):
		return
	var count = roundi(DROP_COUNT*rain)
	rain_instances.visible_instance_count = count
	if count<=0:
		return
	if center.distance_to(last_center)>15.0 or drop_positions.size()!=DROP_COUNT:
		drop_positions.clear()
		drop_ground.clear()
		for i in range(DROP_COUNT):
			_spawn_drop(i,center,true)
		last_center = center
	var velocity = Vector3(wind_direction.x*wind*0.65,-13.0-rain*5.0,wind_direction.y*wind*0.65)
	var rotation = Basis(Quaternion(Vector3.DOWN,velocity.normalized()))
	for i in range(count):
		var point = drop_positions[i]+velocity*delta
		if point.y<drop_ground[i]+0.06 or absf(point.x-center.x)>23.0 or absf(point.z-center.y)>19.0:
			_spawn_drop(i,center,false)
			point = drop_positions[i]
		else:
			drop_positions[i] = point
		rain_instances.set_instance_transform(i,Transform3D(rotation,point))
