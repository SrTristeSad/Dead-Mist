extends Node3D

const Art = preload("res://scripts/art.gd")
const CELL = 3.0
signal defense_changed(kind: String, destroyed: bool)
const RESISTANCE = {"wall":90,"door":65,"fence":45,"gate":55}
const REPAIR_AMOUNT = 25
const Farm = preload("res://scripts/farm.gd")
const TYPES = ["floor","wall","door","campfire","chest","fence","gate","torch","workbench","feeder","trough"]
const EDGES = ["wall","door","fence","gate"]
const STATIONS = ["campfire","chest","torch","workbench","feeder","trough"]
const NAMES = {"floor":"Piso","wall":"Parede","door":"Porta","campfire":"Fogueira","chest":"Baú","fence":"Cerca","gate":"Portão","torch":"Tocha","workbench":"Bancada","feeder":"Comedouro","trough":"Bebedouro"}
const COSTS = {"floor":{"wood":3},"wall":{"wood":4},"door":{"wood":5,"iron":1},"campfire":{"wood":3,"stone":5},"chest":{"wood":6,"iron":1},"fence":{"wood":2},"gate":{"wood":3,"iron":1},"torch":{"wood":2,"stone":1},"workbench":{"wood":8,"iron":3},"feeder":{"wood":4,"stone":2},"trough":{"wood":3,"stone":4}}
var records: Array = []
var nodes: Dictionary = {}
var preview: Node3D
var mode = false
var selection = 0
var facing = 0
var candidate: Dictionary = {}
var allowed = false

func _ready() -> void:
	preview = Node3D.new()
	add_child(preview)

func restore(data: Array) -> void:
	records = data.duplicate(true)
	for record in records:
		_spawn(record)

func target(player: Node3D) -> Dictionary:
	var forward = Vector3.FORWARD.rotated(Vector3.UP,player.visual.rotation.y)
	var pos = player.position+forward*3.0
	var x = roundi(pos.x/CELL)
	var z = roundi(pos.z/CELL)
	var kind = TYPES[selection]
	var r = {"kind":kind,"x":x,"z":z,"facing":facing,"open":false}
	return r

func position_of(r: Dictionary) -> Vector3:
	var p = Vector3(float(r.x)*CELL,0,float(r.z)*CELL)
	if r.kind in EDGES:
		p += Vector3.FORWARD.rotated(Vector3.UP,float(r.facing)*PI/2.0)*CELL/2.0
	return p

func key_of(r: Dictionary) -> String:
	var p = position_of(r)
	if r.kind=="floor":
		return "floor:%d:%d" % [int(r.x),int(r.z)]
	if r.kind in STATIONS:
		return "station:%d:%d" % [int(r.x),int(r.z)]
	return "edge:%d:%d:%d" % [roundi(p.x*2/CELL),roundi(p.z*2/CELL),int(r.facing)%2]

func can_pay(bag: Dictionary,cost: Dictionary) -> bool:
	for item in cost:
		if int(bag.get(item,0))<int(cost[item]):
			return false
	return true

func valid(r: Dictionary, player: Node3D, resources: Array, enemies: Array, bag: Dictionary) -> bool:
	var p = position_of(r)
	var v = Vector2(p.x,p.z)
	if v.length()<4.5 or v.length()>30.0:
		return false
	if nodes.has(key_of(r)) or not can_pay(bag,COSTS[r.kind]):
		return false
	if r.kind in ["wall","door"]:
		var adjacent = r.duplicate()
		var direction = Vector3.FORWARD.rotated(Vector3.UP,float(r.facing)*PI/2.0)
		adjacent.x += roundi(direction.x)
		adjacent.z += roundi(direction.z)
		adjacent.kind = "floor"
		var own = r.duplicate()
		own.kind = "floor"
		if not nodes.has(key_of(own)) and not nodes.has(key_of(adjacent)):
			return false
	if r.kind in EDGES and Vector2(player.position.x,player.position.z).distance_to(v)<1.8:
		return false
	if r.kind in STATIONS and Vector2(player.position.x,player.position.z).distance_to(v)<1.65:
		return false
	for record in resources:
		if v.distance_to(Vector2(float(record.x),float(record.z)))<2.2:
			return false
	for enemy in enemies:
		if v.distance_to(Vector2(enemy.position.x,enemy.position.z))<1.8:
			return false
	return true

func update_preview(player: Node3D,resources: Array,enemies: Array,bag: Dictionary) -> void:
	preview.visible = mode
	if not mode:
		return
	var next = target(player)
	var ok = valid(next,player,resources,enemies,bag)
	if next==candidate and ok==allowed and preview.get_child_count()>0:
		return
	candidate = next
	allowed = ok
	for c in preview.get_children():
		preview.remove_child(c)
		c.queue_free()
	var p = position_of(candidate)
	preview.position = p
	preview.rotation.y = 0.0 if candidate.kind=="floor" else float(candidate.facing)*PI/2.0
	var size = Vector3(2.95,0.13,2.95) if candidate.kind=="floor" else Vector3(2.95,2.4,0.18)
	if candidate.kind in STATIONS:
		size = Vector3(1.35,0.85,1.15)
	if candidate.kind in ["feeder","trough"]:
		size = Vector3(1.6,0.65,0.85)
	if candidate.kind=="workbench":
		size = Vector3(1.9,1.25,0.9)
	if candidate.kind=="torch":
		size = Vector3(0.42,1.85,0.42)
	if candidate.kind in ["fence","gate"]:
		size = Vector3(2.95,1.2,0.18)
	var color = Color("#6bbd8a") if allowed else Color("#d25f53")
	var m = Art.box(preview,size,color,Vector3(0,size.y*0.5,0))
	var mat = m.material_override as StandardMaterial3D
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.45
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func place(player: Node3D,resources: Array,enemies: Array,bag: Dictionary) -> bool:
	var r = target(player)
	if not valid(r,player,resources,enemies,bag):
		return false
	for item in COSTS[r.kind]:
		bag[item] = int(bag[item])-int(COSTS[r.kind][item])
	records.append(r)
	_spawn(r)
	return true

func _solid(parent: Node3D,size: Vector3,at: Vector3) -> void:
	var body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var owner_node = parent
	while owner_node!=self and owner_node!=null:
		if owner_node.has_meta("defense_key"):
			body.set_meta("defense_key",owner_node.get_meta("defense_key"))
			body.set_meta("defense_owner",self)
			break
		owner_node = owner_node.get_parent()
	parent.add_child(body)
	var shape = BoxShape3D.new()
	shape.size = size
	var col = CollisionShape3D.new()
	col.shape = shape
	col.position = at
	body.add_child(col)

func _spawn(r: Dictionary) -> void:
	var node = Node3D.new()
	node.position = position_of(r)
	if r.kind!="floor":
		node.rotation.y = float(r.facing)*PI/2.0
	add_child(node)
	nodes[key_of(r)] = node
	if RESISTANCE.has(r.kind):
		r["hp"] = clampi(int(r.get("hp",RESISTANCE[r.kind])),1,int(RESISTANCE[r.kind]))
		node.set_meta("defense_key",key_of(r))
		var label = Label3D.new()
		label.name = "Integrity"
		label.position.y = 2.85 if r.kind in ["wall","door"] else 1.62
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 30
		label.pixel_size = 0.009
		label.outline_size = 6
		label.modulate = Color("#f0c293")
		node.add_child(label)
		_update_integrity(r)
	var wood = Color("#786044")
	if r.kind=="trough":
		_spawn_trough(node,r)
		return
	if r.kind=="feeder":
		_spawn_feeder(node,wood)
		update_feeder(r)
		return
	if r.kind=="workbench":
		_spawn_workbench(node,wood)
		return
	if r.kind=="torch":
		_spawn_torch(node,wood)
		return
	if r.kind in ["fence","gate"]:
		for side in [-1,1]:
			Art.box(node,Vector3(0.18,1.35,0.22),wood.darkened(0.12),Vector3(side*1.40,0.675,0))
			_solid(node,Vector3(0.20,1.35,0.25),Vector3(side*1.40,0.675,0))
		var panel = Node3D.new()
		node.add_child(panel)
		panel.position.x = -1.30
		if r.kind=="gate" and bool(r.get("open",false)):
			panel.rotation.y = PI/2.0
		for i in range(6):
			Art.box(panel,Vector3(0.16,1.12,0.15),wood.lightened(0.05),Vector3(0.14+i*0.46,0.57,0))
		for y in [0.35,0.90]:
			Art.box(panel,Vector3(2.60,0.13,0.20),wood,Vector3(1.30,y,0))
		_solid(panel,Vector3(2.60,1.20,0.22),Vector3(1.30,0.60,0))
		return
	if r.kind=="campfire":
		for i in range(9):
			var a = i*TAU/9.0
			Art.rock(node,Vector3(0.38,0.24,0.33),Color("#777d78"),Vector3(cos(a)*0.55,0.13,sin(a)*0.55))
		for i in range(3):
			var log = Art.box(node,Vector3(0.90,0.17,0.19),wood,Vector3(0,0.15+i*0.05,0))
			log.rotation.y = i*TAU/3.0
		var flame = Node3D.new()
		flame.name = "Flame"
		node.add_child(flame)
		for i in range(3):
			var fire = Art.cylinder(flame,0.16,0.0,0.60+i*0.09,Color("#e48a3e") if i%2==0 else Color("#f2c568"),Vector3((i-1)*0.17,0.52,0))
			fire.rotation.z = (i-1)*0.18
		var light = OmniLight3D.new()
		light.light_color = Color("#ffae57")
		light.omni_range = 5.0
		light.light_energy = 1.4
		light.position.y = 0.7
		flame.add_child(light)
		flame.visible = false
		_solid(node,Vector3(1.25,0.35,1.25),Vector3(0,0.175,0))
		return
	if r.kind=="chest":
		Art.box(node,Vector3(1.40,0.64,0.86),wood,Vector3(0,0.39,0))
		Art.box(node,Vector3(1.46,0.13,0.92),wood.lightened(0.15),Vector3(0,0.78,0))
		for x in [-0.54,0.54]:
			Art.box(node,Vector3(0.11,0.67,0.89),wood.darkened(0.25),Vector3(x,0.39,0))
		Art.box(node,Vector3(0.18,0.19,0.07),Color("#bca46b"),Vector3(0,0.60,-0.46))
		_solid(node,Vector3(1.46,0.85,0.92),Vector3(0,0.425,0))
		return
	if r.kind=="floor":
		for i in range(6):
			Art.box(node,Vector3(0.48,0.08,2.96),wood.lightened(float(i%3)*0.045),Vector3(-1.25+i*0.5,0.045,0))
		return
	for side in [-1,1]:
		Art.box(node,Vector3(0.16,2.5,0.24),wood.darkened(0.2),Vector3(side*1.40,1.25,0))
	if r.kind=="wall":
		for i in range(8):
			Art.box(node,Vector3(2.75,0.29,0.15),wood.lightened(float(i%3)*0.04),Vector3(0,0.16+i*0.30,0))
		_solid(node,Vector3(3.0,2.5,0.22),Vector3(0,1.25,0))
	else:
		Art.box(node,Vector3(3.0,0.25,0.23),wood,Vector3(0,2.37,0))
		for side in [-1,1]:
			Art.box(node,Vector3(0.80,2.25,0.18),wood,Vector3(side*1.08,1.12,0))
			_solid(node,Vector3(0.84,2.25,0.25),Vector3(side*1.08,1.12,0))
		var leaf = Node3D.new()
		node.add_child(leaf)
		leaf.position.x = -0.66
		if bool(r.get("open",false)):
			leaf.rotation.y = PI/2.0
		for i in range(5):
			Art.box(leaf,Vector3(0.25,2.18,0.13),wood.lightened(0.12),Vector3(0.13+i*0.26,1.10,0))
		Art.box(leaf,Vector3(0.11,0.11,0.19),Color("#b9a074"),Vector3(1.15,1.08,0))
		_solid(leaf,Vector3(1.31,2.2,0.19),Vector3(0.65,1.1,0))

func toggle_door(player: Node3D,enemies: Array) -> bool:
	var nearest: Dictionary = {}
	var best = 3.2
	for r in records:
		if not r.kind in ["door","gate"]:
			continue
		var d = position_of(r).distance_to(player.position)
		if d<best:
			best = d
			nearest = r
	if nearest.is_empty():
		return false
	var p = position_of(nearest)
	var clearance = 2.0 if nearest.kind=="gate" else 1.5
	if p.distance_to(player.position)<clearance:
		return false
	for enemy in enemies:
		if p.distance_to(enemy.position)<clearance:
			return false
	var key = key_of(nearest)
	var old = nodes[key]
	remove_child(old)
	old.queue_free()
	nearest.open = not bool(nearest.get("open",false))
	_spawn(nearest)
	return true

func occupied(point: Vector2) -> bool:
	for r in records:
		var p = position_of(r)
		if point.distance_to(Vector2(p.x,p.z))<2.1:
			return true
	return false

func nearest_station(player: Node3D,kind: String) -> Dictionary:
	var nearest: Dictionary = {}
	var best = 3.2
	for record in records:
		if record.kind!=kind:
			continue
		var distance = position_of(record).distance_to(player.position)
		if distance<best:
			best = distance
			nearest = record
	return nearest

func update_stations(now: float) -> void:
	for record in records:
		if not record.kind in ["campfire","torch"]:
			continue
		var node = nodes.get(key_of(record))
		if is_instance_valid(node):
			var flame = node.get_node_or_null("Flame")
			if is_instance_valid(flame):
				flame.visible = record.kind=="torch" or (bool(record.get("cooking",false)) and now<float(record.get("ready_at",0.0)))
				flame.scale.y = 1.0+sin(now*9.0+float(record.x)*1.7)*0.13
				if record.kind=="torch":
					var light = flame.get_node_or_null("TorchLight")
					if light!=null:
						light.light_energy = 1.65+sin(now*11.0+float(record.z))*0.14

func _spawn_torch(node: Node3D,wood: Color) -> void:
	Art.cylinder(node,0.12,0.10,1.48,wood,Vector3(0,0.74,0))
	Art.cylinder(node,0.32,0.23,0.14,Color("#777770"),Vector3(0,0.07,0))
	Art.cylinder(node,0.17,0.23,0.24,Color("#484541"),Vector3(0,1.45,0))
	var flame = Node3D.new()
	flame.name = "Flame"
	flame.position.y = 1.60
	node.add_child(flame)
	var outer = Art.cylinder(flame,0.17,0.0,0.45,Color("#e87b33"),Vector3(0,0.20,0))
	var inner = Art.cylinder(flame,0.10,0.0,0.32,Color("#ffd279"),Vector3(0,0.17,0))
	for mesh in [outer,inner]:
		var material = mesh.material_override as StandardMaterial3D
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light = OmniLight3D.new()
	light.name = "TorchLight"
	light.position.y = 0.20
	light.light_color = Color("#ffb06a")
	light.light_energy = 1.7
	light.omni_range = 7.0
	light.omni_attenuation = 1.4
	flame.add_child(light)
	_solid(node,Vector3(0.30,1.5,0.30),Vector3(0,0.75,0))

func defense_record(key: String) -> Dictionary:
	for record in records:
		if RESISTANCE.has(record.kind) and key_of(record)==key:
			return record
	return {}

func _update_integrity(record: Dictionary) -> void:
	var node = nodes.get(key_of(record))
	if not is_instance_valid(node):
		return
	var label = node.get_node_or_null("Integrity")
	if label!=null:
		var hp = int(record.hp)
		var maximum = int(RESISTANCE[record.kind])
		label.text = "%d/%d" % [hp,maximum]
		label.visible = hp<maximum

func damage_defense(key: String,amount: int) -> bool:
	var record = defense_record(key)
	if record.is_empty() or amount<=0:
		return false
	record.hp = maxi(0,int(record.hp)-amount)
	var broken = int(record.hp)==0
	if broken:
		var node = nodes.get(key)
		nodes.erase(key)
		records.erase(record)
		if is_instance_valid(node):
			remove_child(node)
			node.queue_free()
	else:
		_update_integrity(record)
	defense_changed.emit(str(record.kind),broken)
	return true

func nearest_defense(player: Node3D,damaged_only: bool = false) -> Dictionary:
	var nearest: Dictionary = {}
	var best = 3.2
	for record in records:
		if not RESISTANCE.has(record.kind):
			continue
		if damaged_only and int(record.hp)>=int(RESISTANCE[record.kind]):
			continue
		var d = position_of(record).distance_to(player.position)
		if d<best:
			best = d
			nearest = record
	return nearest

func repair_defense(key: String,player: Node3D,bag: Dictionary) -> bool:
	var record = defense_record(key)
	if record.is_empty() or position_of(record).distance_to(player.position)>3.2:
		return false
	var maximum = int(RESISTANCE[record.kind])
	if int(record.hp)>=maximum or int(bag.get("wood",0))<1:
		return false
	bag["wood"] = int(bag["wood"])-1
	record.hp = mini(maximum,int(record.hp)+REPAIR_AMOUNT)
	_update_integrity(record)
	return true

func _spawn_workbench(node: Node3D,wood: Color) -> void:
	Art.box(node,Vector3(1.9,0.14,0.90),wood.lightened(0.16),Vector3(0,0.99,0))
	for x in [-0.78,0.78]:
		for z in [-0.31,0.31]:
			Art.box(node,Vector3(0.15,0.94,0.15),wood,Vector3(x,0.47,z))
	Art.box(node,Vector3(1.64,0.10,0.70),wood.darkened(0.12),Vector3(0,0.27,0))
	Art.box(node,Vector3(1.80,0.42,0.11),wood,Vector3(0,1.23,0.39))
	Art.box(node,Vector3(0.30,0.18,0.34),Color("#596468"),Vector3(0.60,1.14,-0.12))
	Art.box(node,Vector3(0.40,0.07,0.12),Color("#b6a087"),Vector3(-0.54,1.12,0.04))
	Art.box(node,Vector3(0.15,0.12,0.28),Color("#737b7a"),Vector3(-0.34,1.15,0.04))
	_solid(node,Vector3(1.9,1.07,0.90),Vector3(0,0.535,0))
	for child in node.get_children():
		if child is StaticBody3D:
			child.add_to_group("workbench")

func _spawn_feeder(node: Node3D,wood: Color) -> void:
	Art.box(node,Vector3(1.55,0.14,0.78),wood.darkened(0.12),Vector3(0,0.22,0))
	for side in [-1,1]:
		Art.box(node,Vector3(1.6,0.33,0.11),wood,Vector3(0,0.42,side*0.36))
		Art.box(node,Vector3(0.12,0.33,0.72),wood.lightened(0.05),Vector3(side*0.74,0.42,0))
		for z in [-0.26,0.26]:
			Art.box(node,Vector3(0.13,0.22,0.13),wood.darkened(0.18),Vector3(side*0.62,0.11,z))
	_solid(node,Vector3(1.6,0.58,0.82),Vector3(0,0.29,0))
	for child in node.get_children():
		if child is StaticBody3D:
			child.add_to_group("feeder")
	var food = Art.box(node,Vector3(1.30,0.07,0.53),Color("#bb9b68"),Vector3(0,0.32,0))
	food.name = "FeedFill"
	food.visible = false

func update_feeder(record: Dictionary) -> void:
	var node = nodes.get(key_of(record))
	if not is_instance_valid(node):
		return
	var fill = node.get_node_or_null("FeedFill")
	if fill!=null:
		var stock = record.get("feed",{})
		var total = int(stock.get("berries",0))+int(stock.get("carrot",0))+int(stock.get("potato",0))+int(stock.get("cooked_meat",0))
		fill.visible = total>0
		fill.position.y = 0.31+0.17*clampf(float(total)/20.0,0.0,1.0)

func _spawn_trough(node: Node3D,record: Dictionary) -> void:
	var stone = Color("#737c80")
	Art.box(node,Vector3(1.6,0.15,0.85),stone.darkened(0.15),Vector3(0,0.15,0))
	for side in [-1,1]:
		Art.box(node,Vector3(1.6,0.38,0.12),stone,Vector3(0,0.40,side*0.36))
		Art.box(node,Vector3(0.14,0.38,0.72),stone.lightened(0.1),Vector3(side*0.73,0.40,0))
	_solid(node,Vector3(1.6,0.59,0.85),Vector3(0,0.295,0))
	for child in node.get_children():
		if child is StaticBody3D:
			child.add_to_group("trough")
	var water = Art.box(node,Vector3(1.30,0.035,0.57),Color("#638d9b"),Vector3(0,0.28,0))
	water.name = "WaterFill"
	update_trough(record)

func update_trough(record: Dictionary) -> void:
	var node = nodes.get(key_of(record))
	if not is_instance_valid(node):
		return
	var fill = node.get_node_or_null("WaterFill")
	if fill!=null:
		var stock = clampi(int(record.get("water",0)),0,16)
		fill.visible = stock>0
		fill.position.y = 0.26+0.26*float(stock)/16.0
