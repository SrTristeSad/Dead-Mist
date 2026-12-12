extends RefCounted

# Three rays approximate the width of a character. A persistent turn bias
# avoids left/right oscillation when following a wall.
static func clear_path(space: PhysicsDirectSpaceState3D, origin: Vector3, direction: Vector3, distance: float) -> bool:
	if direction.length_squared()<0.001:
		return true
	var forward = direction.normalized()
	var side = forward.cross(Vector3.UP)*0.32
	for offset in [Vector3.ZERO,side,-side]:
		var start = origin+Vector3.UP*0.65+offset
		var query = PhysicsRayQueryParameters3D.create(start,start+forward*distance,1)
		if not space.intersect_ray(query).is_empty():
			return false
	return true

static func choose(space: PhysicsDirectSpaceState3D, origin: Vector3, desired: Vector3, bias: int, following: bool) -> Dictionary:
	var direction = desired.normalized()
	if direction.length_squared()<0.001:
		return {"direction":Vector3.ZERO,"bias":bias,"following":false}
	if clear_path(space,origin,direction,2.1):
		return {"direction":direction,"bias":bias,"following":false}
	var sign_choice = 1 if bias>=0 else -1
	var sides = [sign_choice,-sign_choice]
	if following:
		# Keep the selected side until the direct path is clear.
		for side in sides:
			for angle in [35,60,85,115,150,180]:
				var candidate = direction.rotated(Vector3.UP,deg_to_rad(float(angle*side)))
				if clear_path(space,origin,candidate,1.75):
					return {"direction":candidate,"bias":side,"following":true}
	else:
		for angle in [35,60,85,115,150,180]:
			for side in sides:
				var candidate = direction.rotated(Vector3.UP,deg_to_rad(float(angle*side)))
				if clear_path(space,origin,candidate,1.75):
					return {"direction":candidate,"bias":side,"following":true}
	return {"direction":Vector3.ZERO,"bias":-sign_choice,"following":true}
