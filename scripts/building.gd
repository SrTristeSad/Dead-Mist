extends Node3D

const Art = preload("res://scripts/art.gd")
const CELL = 3.0
const TYPES = ["floor","wall","door"]
const NAMES = {"floor":"Piso","wall":"Parede","door":"Porta"}
const COSTS = {"floor":{"wood":3},"wall":{"wood":4},"door":{"wood":5,"iron":1}}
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
	if r.kind != "floor":
		p += Vector3.FORWARD.rotated(Vector3.UP,float(r.facing)*PI/2.0)*CELL/2.0
	return p

func key_of(r: Dictionary) -> String:
	var p = position_of(r)
	if r.kind=="floor":
		return "floor:%d:%d" % [int(r.x),int(r.z)]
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
	if r.kind!="floor":
		var adjacent = r.duplicate()
		var direction = Vector3.FORWARD.rotated(Vector3.UP,float(r.facing)*PI/2.0)
		adjacent.x += roundi(direction.x)
		adjacent.z += roundi(direction.z)
		adjacent.kind = "floor"
		var own = r.duplicate()
		own.kind = "floor"
		if not nodes.has(key_of(own)) and not nodes.has(key_of(adjacent)):
			return false
		if Vector2(player.position.x,player.position.z).distance_to(v)<1.8:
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
	var color = Color("#6bbd8a") if allowed else Color("#d25f53")
	var m = Art.box(preview,size,color,Vector3(0,0.08 if candidate.kind=="floor" else 1.2,0))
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
	var wood = Color("#786044")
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
		if r.kind!="door":
			continue
		var d = position_of(r).distance_to(player.position)
		if d<best:
			best = d
			nearest = r
	if nearest.is_empty():
		return false
	var p = position_of(nearest)
	if p.distance_to(player.position)<1.5:
		return false
	for enemy in enemies:
		if p.distance_to(enemy.position)<1.5:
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
