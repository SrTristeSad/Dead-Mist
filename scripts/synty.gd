extends RefCounted

const Models = preload("res://scripts/models.gd")
const ROOT = "res://Assets/Synty/PolygonStarter/Prefabs/"
const HUMAN = ROOT+"Characters/SM_Character_Male_01.tscn"

static func human(parent: Node3D,infected: bool) -> Node3D:
	var model = Models.spawn(parent,HUMAN,1.9,PI)
	if model==null:
		return null
	var sk = Models.skeleton(model)
	if sk==null:
		parent.remove_child(model)
		model.queue_free()
		return null
	if infected:
		for child in sk.get_children():
			if child is MeshInstance3D and child.visible:
				for i in range(child.mesh.get_surface_count()):
					var original = child.get_active_material(i)
					if original is StandardMaterial3D:
						var material = original.duplicate()
						material.albedo_color = Color("#9aaa87")
						child.set_surface_override_material(i,material)
	return model

static func resource(parent: Node3D,kind: String,stage: int,variant: int,dead_tree: bool = false) -> Node3D:
	var file = ""
	var height = 1.0
	if kind=="tree":
		file = ["SM_Generic_Tree_01","SM_Generic_Tree_02","SM_Generic_Tree_03","SM_Generic_Tree_04"][posmod(variant,4)]
		if dead_tree:
			file = "SM_Generic_TreeDead_01"
		height = [0.25,1.35,2.8,4.5][stage]
		height *= [0.82,0.95,1.05,1.16][posmod(variant,4)]
	elif kind in ["stone","iron"]:
		file = "SM_Generic_Small_Rocks_0"+str(posmod(variant,5)+1)
		height = 1.0
	elif kind=="loot":
		file = "SM_PolygonPrototype_Prop_Crate_03"
		height = 0.6
	else:
		return null
	var model = Models.spawn(parent,ROOT+file+".tscn",height)
	if model!=null and kind=="iron":
		_tint(model,Color("#8796a0"))
	return model

static func _tint(node: Node,color: Color) -> void:
	if node is MeshInstance3D and node.mesh!=null:
		for i in range(node.mesh.get_surface_count()):
			var original = node.get_active_material(i)
			if original is StandardMaterial3D:
				var material = original.duplicate()
				material.albedo_color = color
				node.set_surface_override_material(i,material)
	for child in node.get_children():
		_tint(child,color)

# Aim a bone using its child's rest offset, expressed in the current parent basis.
# This avoids assuming that the FBX local axes are aligned with the game axes.
static func aim(sk: Skeleton3D,name: String,child_name: String,direction: Vector3) -> void:
	var id = sk.find_bone(name)
	var child = sk.find_bone(child_name)
	if id<0 or child<0:
		return
	var rest = sk.get_bone_rest(id)
	var offset = sk.get_bone_rest(child).origin
	if offset.length_squared()<0.00001:
		return
	var parent = sk.get_bone_parent(id)
	var basis = Basis.IDENTITY if parent<0 else sk.get_bone_global_pose(parent).basis.orthonormalized()
	var wanted = (basis.inverse()*direction).normalized()
	var current = (rest.basis*offset).normalized()
	var rotation = Quaternion(current,wanted)*rest.basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(id,rotation.normalized())

static func pose(sk: Skeleton3D,phase: float,moving: bool,infected: bool,action: float = 0.0,armed: bool = false) -> void:
	if not is_instance_valid(sk):
		return
	var stride = sin(phase)*0.45 if moving else 0.0
	for side in ["L","R"]:
		var sign_value = 1.0 if side=="L" else -1.0
		var swing = stride*sign_value
		aim(sk,"UpperLeg_"+side,"LowerLeg_"+side,Vector3(0,-1,swing))
		aim(sk,"LowerLeg_"+side,"Ankle_"+side,Vector3(0,-1,-maxf(0.0,swing)*0.65))
		var arm = Vector3(sign_value*0.18,-1,-swing)
		if infected:
			arm = Vector3(sign_value*0.15,-0.25,1.0)
		elif side=="R" and (armed or action>0.0):
			arm = Vector3(-0.16,-0.65,0.45+action*1.6)
		aim(sk,"Shoulder_"+side,"Elbow_"+side,arm)
		aim(sk,"Elbow_"+side,"Hand_"+side,arm+Vector3(0,0,0.35 if infected or armed else 0.1))

static func grip(sk: Skeleton3D,visual: Node3D,holder: Node3D) -> void:
	var id = sk.find_bone("Hand_R")
	var elbow = sk.find_bone("Elbow_R")
	if id<0 or elbow<0:
		return
	var hand = sk.to_global(sk.get_bone_global_pose(id).origin)
	var joint = sk.to_global(sk.get_bone_global_pose(elbow).origin)
	holder.position = visual.to_local(hand)
	var direction = (visual.to_local(hand)-visual.to_local(joint)).normalized()
	if direction.length_squared()>0.01:
		holder.basis = Basis(Quaternion(Vector3.DOWN,direction))
