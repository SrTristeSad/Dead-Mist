extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.testing = true
	root.add_child(game)
	await process_frame
	var failures = []
	if not game.in_base or game.player.position.length()>1.0:
		failures.append("Initial base/spawn")
	var saved_count = game.zone.records.size()
	game.player.position = Vector3(ZoneRadius(),0.1,0)
	await process_frame
	if game.in_base or game.expedition!=1 or game.player.position.length()>1.0:
		failures.append("Fog outbound")
	game.player.position = Vector3(ZoneRadius(),0.1,0)
	await process_frame
	if not game.in_base or game.zone.records.size()!=saved_count:
		failures.append("Fog return/base persistence")
	game.player.position = Vector3(0,0.1,4.7)
	game.player.visual.rotation.y = PI
	for record in game.zone.records.duplicate():
		if Vector2(float(record["x"]),float(record["z"])).distance_to(Vector2(0,7.2))<3.1:
			game.zone.records.erase(record)
	var seeds = int(game.bag["seeds"])
	game.plant()
	if int(game.bag["seeds"])!=seeds-1:
		failures.append("Planting")
	var planted = game.zone.records.back()
	if not planted.has("planted"):
		failures.append("Planted record")
	else:
		var obj = game._nearest("resources",4.0,"tree")
		if obj != null and obj.record==planted:
			obj.refresh(game.elapsed+101.0)
			if obj.stage!=3:
				failures.append("Tree growth")
	# Verify deterministic resource generation and valid positions.
	var ZoneScript = load("res://scripts/zone.gd")
	var a = ZoneScript.new()
	var b = ZoneScript.new()
	root.add_child(a)
	root.add_child(b)
	a.generate(12345,false)
	b.generate(12345,false)
	if a.records!=b.records or a.zombie_count!=b.zombie_count:
		failures.append("Deterministic zone")
	for record in a.records:
		var radius = Vector2(float(record["x"]),float(record["z"])).length()
		if radius<6.4 or radius>32.1:
			failures.append("Resource spawn safety")
			break
	game.queue_free()
	a.queue_free()
	b.queue_free()
	await process_frame
	if failures.is_empty():
		print("Dead Mist smoke tests passed")
		quit(0)
	else:
		push_error(str(failures))
		quit(1)

func ZoneRadius() -> float:
	return 37.0
