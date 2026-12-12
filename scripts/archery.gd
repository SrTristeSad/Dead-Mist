extends RefCounted

const Art = preload("res://scripts/art.gd")
const Models = preload("res://scripts/models.gd")
const ROOT = "res://assets/synty_source/bow/"
const WEAPONS = ["bow","crossbow"]
const AMMUNITION = {"bow":"arrow","crossbow":"bolt"}
const AMMO_COST = {"arrow":{"wood":1,"stone":1},"bolt":{"wood":1,"iron":1}}
const AMMO_BATCH = 5

static func craft_ammo(item: String,bag: Dictionary) -> bool:
	if not AMMO_COST.has(item):
		return false
	for resource in AMMO_COST[item]:
		if int(bag.get(resource,0))<int(AMMO_COST[item][resource]):
			return false
	for resource in AMMO_COST[item]:
		bag[resource] = int(bag[resource])-int(AMMO_COST[item][resource])
	bag[item] = int(bag.get(item,0))+AMMO_BATCH
	return true

static func take_ammo(weapon: String,bag: Dictionary,loaded: int) -> bool:
	if weapon=="bow" and int(bag.get("arrow",0))>0:
		bag.arrow -= 1
		return true
	return weapon=="crossbow" and loaded>0

static func _material(node: Node,texture: Texture2D) -> void:
	if node is MeshInstance3D and node.mesh!=null:
		var mat = StandardMaterial3D.new()
		mat.albedo_texture = texture
		mat.roughness = 0.82
		node.material_override = mat
	for child in node.get_children():
		_material(child,texture)

static func _import(parent: Node3D,file: String,height: float) -> Node3D:
	var model = Models.spawn(parent,ROOT+"FBX/"+file,height)
	if model!=null:
		var path = ROOT+"Textures/Texture_01.png"
		if ResourceLoader.exists(path):
			var tex = ResourceLoader.load(path) as Texture2D
			if tex!=null:
				_material(model,tex)
	return model

static func weapon(parent: Node3D,item: String) -> void:
	var mount = Node3D.new()
	parent.add_child(mount)
	var file = "Rigged_Bow_Testing.fbx" if item=="bow" else "Rigged_CrossBow_Testing.fbx"
	var model = _import(mount,file,1.05 if item=="bow" else 0.30)
	if model!=null:
		# Fit the visible model to the provisional hand socket.
		Models.fit(model,Vector3(0.12,1.05,0.35) if item=="bow" else Vector3(0.63,0.27,0.88))
		model.position.y = -0.50 if item=="bow" else -0.12
		model.position.z = -0.10 if item=="bow" else -0.31
		return
	var wood = Color("#8f6a46")
	var string_color = Color("#d4cabb")
	if item=="bow":
		for side in [-1,1]:
			var limb = Art.box(mount,Vector3(0.065,0.48,0.08),wood,Vector3(0,side*0.23,-0.13))
			limb.rotation.x = side*0.43
		Art.box(mount,Vector3(0.022,0.94,0.022),string_color,Vector3(0,0,0.09))
	else:
		Art.box(mount,Vector3(0.16,0.13,0.85),wood,Vector3(0,-0.10,-0.32))
		Art.box(mount,Vector3(0.65,0.07,0.09),wood,Vector3(0,-0.04,-0.58))
		Art.box(mount,Vector3(0.60,0.02,0.02),string_color,Vector3(0,-0.03,-0.39))

static func projectile(parent: Node3D,item: String) -> void:
	var model = _import(parent,"SM_Arrow_01.fbx" if item=="bow" else "SM_Wep_Crossbow_Bolt_01.fbx",0.55)
	if model!=null:
		Models.fit(model,Vector3(0.045,0.55,0.045))
		model.rotation.x = -PI/2.0
		return
	var shaft = Art.cylinder(parent,0.018,0.018,0.55,Color("#bca580"),Vector3(0,0,0.10))
	shaft.rotation.x = PI/2.0
	var tip = Art.cylinder(parent,0.035,0.0,0.13,Color("#89969c"),Vector3(0,0,-0.23))
	tip.rotation.x = -PI/2.0
