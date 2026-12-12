extends RefCounted

const ROOT = "res://assets/models/"
static var cache: Dictionary = {}

static func load_scene(file: String) -> PackedScene:
	var path = file if file.begins_with("res://") else ROOT+file
	if cache.has(path):
		return cache[path]
	var scene: PackedScene = null
	if ResourceLoader.exists(path):
		var resource = ResourceLoader.load(path)
		if resource is PackedScene:
			scene = resource
	elif (path.ends_with(".gltf") or path.ends_with(".glb")) and FileAccess.file_exists(path):
		var document = GLTFDocument.new()
		var state = GLTFState.new()
		if document.append_from_file(path,state)==OK:
			var generated = document.generate_scene(state)
			if generated!=null:
				scene = PackedScene.new()
				if scene.pack(generated)!=OK:
					scene = null
				generated.free()
	cache[path] = scene
	return scene

static func _mesh_bounds(root: Node3D,node: Node,bounds: Array) -> void:
	if node is MeshInstance3D and node.mesh!=null and node.visible:
		var local = root.global_transform.affine_inverse()*node.global_transform
		bounds.append(local*node.get_aabb())
	for child in node.get_children():
		_mesh_bounds(root,child,bounds)

static func spawn(parent: Node3D,file: String,height: float,yaw: float = 0.0) -> Node3D:
	var packed = load_scene(file)
	if packed==null:
		return null
	var model = packed.instantiate()
	if not model is Node3D:
		model.free()
		return null
	var holder = Node3D.new()
	parent.add_child(holder)
	holder.add_child(model)
	_disable_collision(model)
	var bounds: Array = []
	_mesh_bounds(holder,model,bounds)
	if bounds.is_empty():
		parent.remove_child(holder)
		holder.queue_free()
		return null
	var merged: AABB = bounds[0]
	for i in range(1,bounds.size()):
		merged = merged.merge(bounds[i])
	if merged.size.y<=0.001:
		parent.remove_child(holder)
		holder.queue_free()
		return null
	var factor = height/merged.size.y
	var center = merged.get_center()
	holder.scale = Vector3.ONE*factor
	model.position -= Vector3(center.x,merged.position.y,center.z)
	holder.rotation.y = yaw
	return holder

static func animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for child in root.get_children():
		var result = animation_player(child)
		if result!=null:
			return result
	return null

static func animate(anim: AnimationPlayer,choices: Array) -> void:
	if not is_instance_valid(anim):
		return
	for choice in choices:
		for name in anim.get_animation_list():
			if str(name).to_lower().contains(str(choice)):
				if anim.current_animation!=name or not anim.is_playing():
					anim.play(name,0.12)
				return

static func _disable_collision(node: Node) -> void:
	if node is CollisionObject3D:
		node.collision_layer = 0
		node.collision_mask = 0
	for child in node.get_children():
		_disable_collision(child)

static func skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root
	for child in root.get_children():
		var result = skeleton(child)
		if result!=null:
			return result
	return null

# Fit decorative shells to gameplay collision footprints, without relying on asset units.
static func fit(holder: Node3D,size: Vector3) -> void:
	if holder==null:
		return
	var bounds: Array = []
	_mesh_bounds(holder,holder,bounds)
	if bounds.is_empty():
		return
	var merged: AABB = bounds[0]
	for i in range(1,bounds.size()):
		merged = merged.merge(bounds[i])
	if merged.size.x>0.001 and merged.size.y>0.001 and merged.size.z>0.001:
		holder.scale = size/merged.size
