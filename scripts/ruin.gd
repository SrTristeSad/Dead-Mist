extends Node3D

const Art = preload("res://scripts/art.gd")
const Models = preload("res://scripts/models.gd")
const HOUSE = "res://Assets/Synty/PolygonStarter/Prefabs/SM_PolygonApocalypse_Bld_House_01.tscn"
var exterior: Node3D
var interior_meshes: Array[MeshInstance3D] = []
var interior_open = true
const RADIUS = 6.2
var record: Dictionary

func _ready() -> void:
	var plaster = Color("#87847a") if record.style==0 else Color("#a08d70")
	var trim = Color("#595b56")
	var wood = Color("#71614d")
	var floor_color = Color("#827a6a")
	# Roofless buildings keep the interior visible from the overhead camera.
	Art.box(self,Vector3(6.9,0.08,5.9),floor_color,Vector3(0,0.045,0))
	for i in range(7):
		Art.box(self,Vector3(0.025,0.018,5.8),floor_color.darkened(0.17),Vector3(-3.0+i,0.095,0))
	# Front has a wide open doorway facing south; windows on the side.
	_wall(Vector3(2.45,2.7,0.24),Vector3(-2.23,1.35,2.8),plaster)
	_wall(Vector3(2.45,2.7,0.24),Vector3(2.23,1.35,2.8),plaster)
	_wall(Vector3(2.0,0.44,0.24),Vector3(0,2.48,2.8),trim)
	_wall(Vector3(6.9,2.7,0.24),Vector3(0,1.35,-2.8),plaster)
	for side in [-1,1]:
		var x = side*3.35
		_wall(Vector3(0.24,2.7,1.95),Vector3(x,1.35,-1.83),plaster)
		_wall(Vector3(0.24,2.7,1.95),Vector3(x,1.35,1.83),plaster)
		_wall(Vector3(0.24,1.05,1.70),Vector3(x,0.525,0),plaster)
		_wall(Vector3(0.24,0.50,1.70),Vector3(x,2.45,0),plaster)
		Art.box(self,Vector3(0.38,0.12,1.78),trim,Vector3(x,1.08,0))
		Art.box(self,Vector3(0.31,0.12,5.75),trim,Vector3(x,2.76,0))
	Art.box(self,Vector3(6.95,0.14,0.35),trim,Vector3(0,2.76,-2.8))
	# Furniture with colliders, deliberately leaving the central aisle open.
	if record.style==0:
		_prop(Vector3(1.9,0.42,0.95),Vector3(-1.9,0.25,-1.75),wood)
		Art.box(self,Vector3(1.75,0.19,0.84),Color("#687268"),Vector3(-1.9,0.55,-1.75))
		Art.box(self,Vector3(0.46,0.12,0.75),Color("#d0c7b5"),Vector3(-2.48,0.70,-1.75))
		_prop(Vector3(0.85,1.65,0.70),Vector3(2.55,0.825,-1.95),wood)
		Art.box(self,Vector3(0.06,1.45,0.05),trim,Vector3(2.55,0.85,-1.58))
	else:
		_prop(Vector3(2.0,0.92,0.72),Vector3(-1.85,0.46,-2.05),trim)
		Art.box(self,Vector3(2.05,0.11,0.79),wood,Vector3(-1.85,0.97,-2.05))
		for i in range(3):
			_prop(Vector3(0.64,0.58,0.64),Vector3(2.25,0.29,-1.9+i*0.80),wood)
		Art.box(self,Vector3(1.1,0.055,1.7),Color("#77634f"),Vector3(-1.8,0.11,0.6))
	for i in range(4):
		var rubble = Art.rock(self,Vector3(0.34,0.16,0.25),plaster.darkened(0.22),Vector3(-3.0+i*0.42,0.12,3.25))
		rubble.rotation.y = i*1.2
	for child in get_children():
		if child is MeshInstance3D:
			interior_meshes.append(child)
	exterior = Models.spawn(self,HOUSE,4.4)
	if exterior!=null:
		Models.fit(exterior,Vector3(6.9,4.4,5.9))
		exterior.visible = false

func update_view(player: Vector3) -> void:
	if not is_instance_valid(exterior):
		return
	var distance = Vector2(player.x,player.z).distance_to(Vector2(global_position.x,global_position.z))
	var reveal = distance<10.0 if not interior_open else distance<12.0
	if reveal==interior_open:
		return
	interior_open = reveal
	exterior.visible = not reveal
	for mesh in interior_meshes:
		mesh.visible = reveal

func _wall(size: Vector3, at: Vector3, color: Color) -> void:
	Art.box(self,size,color,at)
	_collision(size,at)

func _prop(size: Vector3, at: Vector3, color: Color) -> void:
	Art.box(self,size,color,at)
	_collision(size,at)

func _collision(size: Vector3,at: Vector3) -> void:
	var body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.position = at
	body.add_child(col)
