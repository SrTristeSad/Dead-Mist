extends RefCounted

static func material(color: Color) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.93
	return m

static func mesh(parent: Node3D, shape: Mesh, color: Color, at: Vector3, scale_to: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var item = MeshInstance3D.new()
	item.mesh = shape
	item.material_override = material(color)
	item.position = at
	item.scale = scale_to
	parent.add_child(item)
	return item

static func box(parent: Node3D, size: Vector3, color: Color, at: Vector3) -> MeshInstance3D:
	var shape = BoxMesh.new()
	shape.size = size
	return mesh(parent, shape, color, at)

static func cylinder(parent: Node3D, bottom: float, top: float, height: float, color: Color, at: Vector3) -> MeshInstance3D:
	var shape = CylinderMesh.new()
	shape.bottom_radius = bottom
	shape.top_radius = top
	shape.height = height
	shape.radial_segments = 7
	return mesh(parent, shape, color, at)

static func rock(parent: Node3D, size: Vector3, color: Color, at: Vector3) -> MeshInstance3D:
	var shape = SphereMesh.new()
	shape.radius = 0.5
	shape.height = 1.0
	shape.radial_segments = 7
	shape.rings = 3
	return mesh(parent, shape, color, at, size)

static func human(parent: Node3D, infected: bool) -> Dictionary:
	var skin = Color("#82926d") if infected else Color("#c59e79")
	var shirt = Color("#6e5850") if infected else Color("#4b655a")
	var pants = Color("#383f40")
	box(parent, Vector3(0.53,0.68,0.34), shirt, Vector3(0,1.12,0))
	box(parent, Vector3(0.40,0.42,0.38), skin, Vector3(0,1.72,0))
	box(parent, Vector3(0.42,0.13,0.39), Color("#3d382e"), Vector3(0,1.92,0))
	for side in [-1,1]:
		box(parent, Vector3(0.055,0.055,0.035), Color("#252829"), Vector3(side*0.10,1.75,-0.20))
	if not infected:
		box(parent, Vector3(0.42,0.53,0.22), Color("#8b7755"), Vector3(0,1.15,0.25))
	var limbs = {}
	for side in [-1,1]:
		var leg = Node3D.new()
		leg.position = Vector3(side*0.14,0.80,0)
		parent.add_child(leg)
		box(leg, Vector3(0.22,0.62,0.24), pants, Vector3(0,-0.30,0))
		box(leg, Vector3(0.24,0.15,0.35), Color("#302d2b"), Vector3(0,-0.69,-0.055))
		limbs["leg_"+str(side)] = leg
		var arm = Node3D.new()
		arm.position = Vector3(side*0.37,1.43,0)
		parent.add_child(arm)
		box(arm, Vector3(0.18,0.34,0.22), shirt, Vector3(0,-0.16,0))
		box(arm, Vector3(0.17,0.30,0.18), skin, Vector3(0,-0.44,0))
		limbs["arm_"+str(side)] = arm
	return limbs

static func animate(limbs: Dictionary, phase: float, moving: bool, infected: bool) -> void:
	for side in [-1,1]:
		var swing = sin(phase) * side * 0.62 if moving else 0.0
		limbs["leg_"+str(side)].rotation.x = swing
		limbs["arm_"+str(side)].rotation.x = -1.18 + swing*0.2 if infected else -swing*0.8
