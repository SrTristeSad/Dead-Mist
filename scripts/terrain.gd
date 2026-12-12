extends Node3D

const Models = preload("res://scripts/models.gd")
const ROOT = "res://Assets/Synty/PolygonStarter/Prefabs/"
const HALF = 46.0
const STEP = 2.0
const GRID = 47
var noise = FastNoiseLite.new()
var tint_noise = FastNoiseLite.new()
var heights = PackedFloat32Array()
var pads: Array = []
var patches: Array = []
var amplitude = 0.0
var profile = ""
var base_region = false
var path_angle = 0.0
var rng = RandomNumberGenerator.new()

func setup(seed_value: int,base: bool,biome: String,ruins: Array,color: Color,vehicles: Array = []) -> void:
	base_region = base
	profile = biome
	rng.seed = seed_value
	noise.seed = seed_value
	noise.frequency = 0.065
	noise.fractal_octaves = 3
	tint_noise.seed = seed_value ^ 8917
	tint_noise.frequency = 0.15
	path_angle = rng.randf()*TAU
	amplitude = 0.0 if base else float({"Bosque":2.2,"Vale seco":3.6,"Mata fechada":2.0,"Campo abandonado":1.3,"Bairro abandonado":0.8,"Floresta morta":2.4,"Região rochosa":3.4}.get(biome,1.8))
	for ruin in ruins:
		pads.append({"point":Vector2(float(ruin.x),float(ruin.z)),"radius":6.2})
	for car in vehicles:
		pads.append({"point":Vector2(float(car.x),float(car.z)),"radius":4.0})
	if not base:
		_add_patches(ruins+vehicles)
	_build_surface(color)
	_add_horizon()

func _raw_height(p: Vector2) -> float:
	if base_region:
		return 0.0
	var radial = p.length()
	var height = noise.get_noise_2d(p.x,p.y)*amplitude
	var center = smoothstep(5.0,12.0,radial)
	var edge = 1.0-smoothstep(29.0,35.0,radial)
	var road_axis = Vector2(cos(path_angle),sin(path_angle))
	var distance = absf(p.cross(road_axis)-sin(p.dot(road_axis)*0.12)*2.2)
	height *= center*edge*lerpf(0.20,1.0,smoothstep(1.7,4.0,distance))
	for pad in pads:
		height *= smoothstep(float(pad.radius),float(pad.radius)+4.0,p.distance_to(pad.point))
	return height

func _v(x: int,z: int) -> Vector3:
	return Vector3(-HALF+x*STEP,heights[z*GRID+x],-HALF+z*STEP)

func _build_surface(color: Color) -> void:
	heights.resize(GRID*GRID)
	for z in range(GRID):
		for x in range(GRID):
			heights[z*GRID+x] = _raw_height(Vector2(-HALF+x*STEP,-HALF+z*STEP))
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(GRID-1):
		for x in range(GRID-1):
			var a = _v(x,z)
			var b = _v(x+1,z)
			var c = _v(x,z+1)
			var d = _v(x+1,z+1)
			_triangle(surface,a,b,c,color)
			_triangle(surface,b,d,c,color)
	surface.generate_normals()
	var mesh = surface.commit()
	var material = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var display = MeshInstance3D.new()
	display.mesh = mesh
	display.material_override = material
	body.add_child(display)
	var collider = CollisionShape3D.new()
	var shape = mesh.create_trimesh_shape()
	shape.backface_collision = true
	collider.shape = shape
	body.add_child(collider)

func _triangle(surface: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,color: Color) -> void:
	var p = (a+b+c)/3.0
	var n = tint_noise.get_noise_2d(p.x,p.z)
	var axis = Vector2(cos(path_angle),sin(path_angle))
	var xz = Vector2(p.x,p.z)
	var distance = absf(xz.cross(axis)-sin(xz.dot(axis)*0.12)*2.2)
	var tint = color.lerp(Color("#9b8d6c"),0.65*(1.0-smoothstep(1.0,2.8,distance)))
	if base_region:
		tint = color.lerp(Color("#92866a"),0.35*(1.0-smoothstep(1.0,2.8,distance)))
	tint = tint.lightened(maxf(0.0,n)*0.16).darkened(maxf(0.0,-n)*0.20)
	for point in [a,b,c]:
		surface.set_color(tint)
		surface.add_vertex(point)

func ground_height(p: Vector2) -> float:
	if heights.is_empty():
		return 0.0
	var grid_pos = (p+Vector2(HALF,HALF))/STEP
	var x = clampi(floori(grid_pos.x),0,GRID-2)
	var z = clampi(floori(grid_pos.y),0,GRID-2)
	var u = clampf(grid_pos.x-x,0.0,1.0)
	var v = clampf(grid_pos.y-z,0.0,1.0)
	var a = heights[z*GRID+x]
	var b = heights[z*GRID+x+1]
	var c = heights[(z+1)*GRID+x]
	var d = heights[(z+1)*GRID+x+1]
	var value = a+(b-a)*u+(c-a)*v if u+v<=1.0 else d+(c-d)*(1.0-u)+(b-d)*(1.0-v)
	for patch in patches:
		if p.distance_to(patch.point)>float(patch.radius):
			continue
		var faces: PackedVector3Array = patch.faces
		for i in range(0,faces.size(),3):
			var pa = faces[i]
			var pb = faces[i+1]
			var pc = faces[i+2]
			var first = Vector2(pb.x-pa.x,pb.z-pa.z)
			var second = Vector2(pc.x-pa.x,pc.z-pa.z)
			var rel = p-Vector2(pa.x,pa.z)
			var denominator = first.cross(second)
			if absf(denominator)<0.000001:
				continue
			var w1 = rel.cross(second)/denominator
			var w2 = first.cross(rel)/denominator
			if w1>=-0.0001 and w2>=-0.0001 and w1+w2<=1.0001:
				value = maxf(value,pa.y+(pb.y-pa.y)*w1+(pc.y-pa.y)*w2)
	return value

func _add_patches(ruins: Array) -> void:
	var names = ["SM_Generic_Ground_01","SM_Generic_Ground_02","SM_Generic_Ground_03","SM_Generic_Ground_04","SM_Generic_Ground_Flat_01"]
	var index = rng.randi_range(0,names.size()-1)
	var size = [4.2,8.0,14.0,14.0,11.0][index]
	var scale_value = 0.64 if index in [2,3,4] else 0.9
	var radius = float(size)*scale_value
	var packed = Models.load_scene(ROOT+names[index]+".tscn")
	if packed==null:
		return
	for attempt in range(24):
		var angle = rng.randf()*TAU
		var point = Vector2(cos(angle),sin(angle))*rng.randf_range(15.0,22.0)
		if point.length()+radius>30.0 or point.length()-radius<6.0:
			continue
		var blocked = false
		for ruin in ruins:
			if point.distance_to(Vector2(float(ruin.x),float(ruin.z)))<radius+8.0:
				blocked = true
				break
		if blocked:
			continue
		var patch = packed.instantiate()
		if not patch is Node3D:
			patch.free()
			return
		patch.position = Vector3(point.x,0.025,point.y)
		patch.scale = Vector3.ONE*scale_value
		patch.rotation.y = float(rng.randi_range(0,3))*PI/2.0
		add_child(patch)
		var faces = PackedVector3Array()
		_collect_faces(patch,faces)
		if faces.is_empty():
			patch.queue_free()
			return
		pads.append({"point":point,"radius":radius+2.5})
		patches.append({"point":point,"radius":radius+0.5,"faces":faces})
		return

func _collect_faces(node: Node,faces: PackedVector3Array) -> void:
	if node is CollisionShape3D and node.shape is ConcavePolygonShape3D:
		for vertex in node.shape.get_faces():
			faces.append(to_local(node.to_global(vertex)))
	for child in node.get_children():
		_collect_faces(child,faces)

func _add_horizon() -> void:
	for i in range(5):
		var angle = path_angle+i*TAU/5.0
		var name = "SM_Generic_Mountains_Grass_02" if i%2==0 else "SM_Generic_Mountains_Soft_01"
		var model = Models.spawn(self,ROOT+name+".tscn",3.5 if i%2==0 else 2.4,angle)
		if model!=null:
			model.position = Vector3(cos(angle)*45.0,-0.12,sin(angle)*45.0)
