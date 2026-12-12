extends StaticBody3D

const Art = preload("res://scripts/art.gd")
const Farm = preload("res://scripts/farm.gd")
const Models = preload("res://scripts/models.gd")
const Synty = preload("res://scripts/synty.gd")
const Quad = preload("res://scripts/quad.gd")
var record: Dictionary
var stage = -1
var visuals: Node3D
var hitbox: CollisionShape3D
var picker: CollisionShape3D

func _ready() -> void:
	add_to_group("resources")
	collision_layer = 1
	collision_mask = 0
	visuals = Node3D.new()
	add_child(visuals)
	hitbox = CollisionShape3D.new()
	add_child(hitbox)
	var area = Area3D.new()
	area.collision_layer = 16
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = false
	area.add_to_group("resource_picker")
	add_child(area)
	picker = CollisionShape3D.new()
	area.add_child(picker)

func refresh(now: float) -> void:
	var kind = str(record.get("kind","tree"))
	var new_stage = Farm.stage(record,now)
	if stage == new_stage:
		return
	stage = new_stage
	_update_picker(kind)
	for child in visuals.get_children():
		visuals.remove_child(child)
		child.queue_free()
	hitbox.set_deferred("disabled",true)
	if kind=="quad_wreck":
		Quad.visual(visuals,true)
		var shape = BoxShape3D.new()
		shape.size = Vector3(1.45,1.28,2.35)
		hitbox.set_deferred("shape",shape)
		hitbox.set_deferred("position",Vector3(0,0.64,0))
		hitbox.set_deferred("disabled",false)
		return
	if kind=="vehicle":
		_vehicle_visual()
		return
	var variant = absi(roundi(float(record.x)*97.0+float(record.z)*43.0))
	var synty_model = Synty.resource(visuals,kind,stage,variant,bool(record.get("dead_tree",false)))
	if synty_model!=null:
		if kind=="tree" and stage>=2:
			_set_collider(0.32*[0.10,0.34,0.70,1.0][stage],2.2*[0.10,0.34,0.70,1.0][stage])
		elif kind in ["stone","iron"]:
			_set_collider(0.68,1.0)
		return
	if _external_visual(kind):
		return
	if kind == "tree":
		var size = [0.10,0.34,0.70,1.0][stage]
		Art.cylinder(visuals,0.27*size,0.18*size,2.2*size,Color("#67503b"),Vector3(0,1.1*size,0))
		Art.cylinder(visuals,1.45*size,0.0,2.5*size,Color("#6f6250") if record.get("dead_tree",false) else Color("#3c634b"),Vector3(0,2.5*size,0))
		Art.cylinder(visuals,1.15*size,0.0,2.15*size,Color("#827460") if record.get("dead_tree",false) else Color("#537655"),Vector3(0,3.5*size,0))
		if stage >= 2:
			_set_collider(0.32*size,2.2*size)
	elif kind in Farm.CROPS:
		var soil = Color("#69523c")
		Art.rock(visuals,Vector3(0.85,0.10,0.85),soil,Vector3(0,0.045,0))
		var scale_to = [0.08,0.35,0.70,1.0][stage]
		if stage==0:
			Art.rock(visuals,Vector3(0.12,0.06,0.12),Color("#b69b61"),Vector3(0,0.10,0))
		else:
			for i in range(5):
				var a = i*TAU/5.0
				var leaf = Art.rock(visuals,Vector3(0.19,0.42,0.12)*scale_to,Color("#537c42"),Vector3(cos(a)*0.12*scale_to,0.16+0.14*scale_to,sin(a)*0.12*scale_to))
				leaf.rotation.z = sin(a)*0.65
				leaf.rotation.x = cos(a)*0.65
			if stage==3 and kind=="carrot":
				Art.cylinder(visuals,0.06,0.14,0.20,Color("#cf803d"),Vector3(0,0.14,0))
			elif stage==3:
				Art.rock(visuals,Vector3(0.25,0.16,0.19),Color("#b4a076"),Vector3(0.18,0.13,0.13))
	elif kind == "berries":
		Art.rock(visuals,Vector3(1.3,0.85,1.15),Color("#64794a"),Vector3(0,0.44,0))
		for n in range(5):
			var a = n*TAU/5
			Art.rock(visuals,Vector3(0.16,0.16,0.16),Color("#a4473d"),Vector3(cos(a)*0.43,0.72,sin(a)*0.43))
	elif kind == "loot":
		Art.box(visuals,Vector3(0.85,0.50,0.65),Color("#645747"),Vector3(0,0.25,0))
		Art.box(visuals,Vector3(0.90,0.09,0.70),Color("#938064"),Vector3(0,0.54,0))
		for x in [-0.28,0.28]:
			Art.box(visuals,Vector3(0.09,0.52,0.67),Color("#494d48"),Vector3(x,0.26,0))
		Art.box(visuals,Vector3(0.12,0.10,0.05),Color("#baa36d"),Vector3(0,0.43,0.34))
	elif kind == "water":
		Art.cylinder(visuals,0.18,0.18,0.55,Color("#588f9c"),Vector3(0,0.28,0))
		Art.cylinder(visuals,0.10,0.10,0.08,Color("#d5d8c9"),Vector3(0,0.59,0))
	else:
		var color = Color("#626e73") if kind == "iron" else Color("#888b7d")
		Art.rock(visuals,Vector3(1.4,1.0,1.2),color,Vector3(0,0.46,0))
		Art.rock(visuals,Vector3(0.7,0.65,0.8),color.lightened(0.12),Vector3(0.55,0.28,0.15))
		_set_collider(0.68,1.0)

func _set_collider(radius: float, height: float) -> void:
	var shape = CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	hitbox.set_deferred("shape",shape)
	hitbox.set_deferred("position",Vector3(0,height*0.5,0))
	hitbox.set_deferred("disabled",false)

func _update_picker(kind: String) -> void:
	var shape = BoxShape3D.new()
	var size = Vector3(1.15,0.9,1.15)
	if kind=="tree":
		var ratio = [0.20,0.34,0.70,1.0][stage]
		size = Vector3(2.8,4.6,2.8)*ratio
	elif kind in Farm.CROPS:
		size = Vector3(0.9,0.8,0.9)
	elif kind=="quad_wreck":
		size = Vector3(1.6,1.4,2.5)
	elif kind=="vehicle":
		size = Vector3(2.0,1.65,4.0)
	elif kind=="water":
		size = Vector3(0.65,0.8,0.65)
	elif kind in ["stone","iron"]:
		size = Vector3(1.6,1.15,1.4)
	shape.size = size
	picker.set_deferred("shape",shape)
	picker.set_deferred("position",Vector3(0,size.y*0.5,0))

func _external_visual(kind: String) -> bool:
	var file = ""
	var height = 1.0
	match kind:
		"tree":
			file = "nature/tree_pineTallA.glb" if absf(float(record.x))>absf(float(record.z)) else "nature/tree_oak.glb"
			height = [0.22,1.35,2.8,4.5][stage]
		"stone":
			file = "nature/rock_largeA.glb"
			height = 1.0
		"iron":
			file = "nature/rock_largeB.glb"
			height = 1.05
		"berries":
			file = "nature/plant_bush.glb"
			height = 0.85
		"carrot":
			if stage<3:
				return false
			file = "nature/crop_carrot.glb"
			height = 0.55
		"water":
			file = "survival/bottle.glb"
			height = 0.58
		"loot":
			file = "survival/chest.glb"
			height = 0.6
		_:
			return false
	var model = Models.spawn(visuals,file,height)
	if model==null:
		return false
	if kind=="tree" and stage>=2:
		_set_collider(0.32*height/4.5,2.2*height/4.5)
	elif kind in ["stone","iron"]:
		_set_collider(0.68,1.0)
	if kind=="berries":
		for n in range(5):
			var a = n*TAU/5
			Art.rock(visuals,Vector3(0.12,0.12,0.12),Color("#a4473d"),Vector3(cos(a)*0.35,0.55,sin(a)*0.35))
	return true

func _vehicle_visual() -> void:
	var model = Models.spawn(visuals,"res://Assets/Synty/PolygonStarter/Prefabs/SM_PolygonCity_Veh_Car_Small_01.tscn",1.55)
	if model!=null:
		Models.fit(model,Vector3(1.9,1.55,3.9))
	else:
		var colors = [Color("#68797d"),Color("#8b7664"),Color("#777d65")]
		var color = colors[posmod(roundi(float(record.x)*31.0+float(record.z)*17.0),colors.size())]
		Art.box(visuals,Vector3(1.75,0.58,3.82),color,Vector3(0,0.57,0))
		Art.box(visuals,Vector3(1.51,0.60,1.78),Color("#424f54"),Vector3(0,1.14,0.15))
		Art.box(visuals,Vector3(1.55,0.12,1.70),color,Vector3(0,1.48,0.15))
		for side in [-1,1]:
			for zz in [-1.25,1.25]:
				var tire = Art.cylinder(visuals,0.34,0.34,0.23,Color("#303334"),Vector3(side*0.86,0.34,zz))
				tire.rotation.z = PI/2.0
			Art.box(visuals,Vector3(0.36,0.17,0.07),Color("#c9bd92"),Vector3(side*0.53,0.62,-1.94))
			Art.box(visuals,Vector3(0.34,0.16,0.07),Color("#874a40"),Vector3(side*0.55,0.62,1.94))
		Art.box(visuals,Vector3(1.75,0.14,0.17),Color("#464b4a"),Vector3(0,0.31,-1.95))
		Art.box(visuals,Vector3(1.75,0.14,0.17),Color("#464b4a"),Vector3(0,0.31,1.95))
	var shape = BoxShape3D.new()
	shape.size = Vector3(1.9,1.45,3.90)
	hitbox.set_deferred("shape",shape)
	hitbox.set_deferred("position",Vector3(0,0.725,0))
	hitbox.set_deferred("disabled",false)
