extends RefCounted

const Art = preload("res://scripts/art.gd")
const Models = preload("res://scripts/models.gd")
const PATH = "res://assets/synty_source/quad/SourceFiles/"
const CAPACITY = 100.0
const FUEL_PER_UNIT = 35.0
const FUEL_PER_METER = 0.18
const REPAIR_IRON = 5
const SPEED = 10.5

static func default_data() -> Dictionary:
	return {"owned":false,"fuel":0.0,"x":3.2,"z":0.0,"yaw":0.0}

static func normalize(data: Dictionary) -> Dictionary:
	var result = default_data()
	result.owned = bool(data.get("owned",false))
	result.fuel = clampf(float(data.get("fuel",0.0)),0.0,CAPACITY)
	result.x = float(data.get("x",3.2))
	result.z = float(data.get("z",0.0))
	result.yaw = float(data.get("yaw",0.0))
	var pos = Vector2(result.x,result.z)
	if not is_finite(pos.x) or not is_finite(pos.y) or pos.length()>30.0 or pos.length()<2.4:
		result.x = 3.2
		result.z = 0.0
	return result

static func refuel(data: Dictionary,bag: Dictionary) -> bool:
	if not data.get("owned",false) or float(data.fuel)>=CAPACITY-0.01 or int(bag.get("fuel",0))<1:
		return false
	bag.fuel = int(bag.fuel)-1
	data.fuel = minf(CAPACITY,float(data.fuel)+FUEL_PER_UNIT)
	return true

static func consume(data: Dictionary,distance: float) -> void:
	data.fuel = maxf(0.0,float(data.fuel)-maxf(0.0,distance)*FUEL_PER_METER)

static func visual(parent: Node3D,wreck: bool = false) -> Node3D:
	var holder = Node3D.new()
	parent.add_child(holder)
	var model = Models.spawn(holder,PATH+"Models/SM_Veh_QuadBike_01.fbx",1.28)
	if model!=null:
		Models.fit(model,Vector3(1.45,1.28,2.35))
		var texture_path = PATH+"Textures/Polygon_Quadbike_Texture_01.png"
		var texture: Texture2D = null
		if ResourceLoader.exists(texture_path):
			texture = ResourceLoader.load(texture_path) as Texture2D
		_style(model,texture,wreck)
	else:
		var body = Color("#88724c") if wreck else Color("#647762")
		var metal = Color("#444b4b")
		Art.box(holder,Vector3(0.76,0.45,1.95),body,Vector3(0,0.61,0))
		Art.box(holder,Vector3(0.48,0.15,0.82),metal,Vector3(0,0.95,0.24))
		Art.box(holder,Vector3(0.11,0.48,0.13),metal,Vector3(0,1.0,-0.56))
		Art.box(holder,Vector3(0.91,0.09,0.12),metal,Vector3(0,1.24,-0.56))
		for side in [-1,1]:
			for zz in [-0.80,0.80]:
				var wheel = Art.cylinder(holder,0.36,0.36,0.27,Color("#303332"),Vector3(side*0.58,0.36,zz))
				wheel.rotation.z = PI/2.0
				Art.box(holder,Vector3(0.53,0.12,0.67),body,Vector3(side*0.48,0.78,zz))
		Art.box(holder,Vector3(0.53,0.18,0.08),Color("#c5c6a2"),Vector3(0,0.67,-1.01))
	return holder

static func _style(node: Node,texture: Texture2D,wreck: bool) -> void:
	if node is MeshInstance3D and node.mesh!=null:
		var material = StandardMaterial3D.new()
		material.albedo_texture = texture
		material.albedo_color = Color("#a99c85") if wreck else Color.WHITE
		material.roughness = 0.85
		node.material_override = material
	for child in node.get_children():
		_style(child,texture,wreck)
