extends Node3D

const Zone = preload("res://scripts/zone.gd")
const Player = preload("res://scripts/player.gd")
const Building = preload("res://scripts/building.gd")
const Farm = preload("res://scripts/farm.gd")
const Herd = preload("res://scripts/husbandry.gd")
const Animal = preload("res://scripts/animal.gd")
const Equipment = preload("res://scripts/equipment.gd")
const Inventory = preload("res://scripts/inventory.gd")
const Atmosphere = preload("res://scripts/atmosphere.gd")
const Weather = preload("res://scripts/weather.gd")
const Soundscape = preload("res://scripts/soundscape.gd")
var soundscape: Node3D
var audio_settings = {"master":0.75,"ambience":0.65,"effects":0.8}
var audio_panel: PanelContainer
var audio_value_labels: Dictionary = {}
const Quad = preload("res://scripts/quad.gd")
const Archery = preload("res://scripts/archery.gd")
const ArrowProjectile = preload("res://scripts/arrow_projectile.gd")
var crossbow_loaded = 0
const ParkedQuad = preload("res://scripts/parked_quad.gd")
var quad_data = Quad.default_data()
var parked_quad: Node3D
var quad_in_base = true
var hud_quad: Label
var weather: Node3D
var atmosphere: Node3D
var lighting_timer = 0.0
var hud_clock: Label
var equipped = "hands"
var wear: Dictionary = {}
var gear_levels: Dictionary = {}
var loaded = 0
var reload_left = 0.0
var gather_time = 0.0
var inventory_panel: PanelContainer
var pending_clicks: Array[Vector2] = []
var herd: Array = []
var herd_timer = 0.0
var feeder_panel: PanelContainer
var feeder_status: Label
var trough_panel: PanelContainer
var trough_status: Label
var base_spawn_left = 70.0
var cooking_selection = 0
var hud_animals: Label
var crop_selection = 0
var storage_selection = 0
var hud_food: Label
var hud_station: Label
const RECIPES = {"axe":{"wood":3,"stone":2},"pickaxe":{"wood":3,"stone":3},"spear":{"wood":4,"iron":2},"bow":{"wood":6,"stone":2},"crossbow":{"wood":8,"iron":5}}
const TOOL_NAMES = {"axe":"Machado","pickaxe":"Picareta","spear":"Lança","bow":"Arco","crossbow":"Besta"}
var structures: Array = []
var building: Node3D
var hud_tools: Label
const SAVE_PATH = "user://dead_mist_v1.json"
var player: CharacterBody3D
var zone: Node3D
var camera: Camera3D
var camera_offset = Vector3(0,24,20)
var zoom = 23.0
var base_seed = 0
var base_records: Variant = null
var in_base = true
var expedition = 0
var elapsed = 0.0
var health = 100.0
var hunger = 100.0
var thirst = 100.0
var bag = {"wood":0,"stone":0,"iron":0,"seeds":3,"berries":3,"water":3,"axe":0,"pickaxe":0,"spear":0,"carrot_seed":2,"carrot":0,"potato":2,"cooked_potato":0,"raw_meat":0,"cooked_meat":0,"egg":0,"cooked_egg":0,"pistol":0,"ammo":0,"fuel":0,"bow":0,"crossbow":0,"arrow":0,"bolt":0,"milk":0}
var hud_status: Label
var hud_inventory: Label
var hud_hint: Label
var hud_message: Label
var message_time = 0.0
var autosave_time = 0.0
var refresh_time = 0.0
var attack_time = 0.0
var testing = false
var rng = RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	base_seed = rng.randi_range(1,2147483646)
	_setup_input()
	if not testing:
		_load_game()
	gear_levels = Equipment.restore_levels(bag,gear_levels)
	wear = Equipment.restore_wear(bag,wear,gear_levels)
	if not Equipment.available(equipped,bag):
		equipped = "hands"
	_setup_environment()
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.set_equipment(equipped)
	soundscape = Soundscape.new()
	add_child(soundscape)
	soundscape.setup(player,audio_settings,not testing)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = zoom
	camera.current = true
	add_child(camera)
	weather = Weather.new()
	add_child(weather)
	weather.setup(base_seed,player,camera)
	weather.update_weather(elapsed)
	atmosphere.update_clock(elapsed,weather.cover,weather.rain)
	_make_hud()
	_enter_zone(true)
	_notice("Atravesse a névoa para explorar. Sua base fica aqui.")

func _setup_input() -> void:
	var mapping = {
		"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],
		"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN],
		"gather":[KEY_E],"attack":[KEY_F],"plant":[KEY_P],
		"water_tree":[KEY_R],"eat":[KEY_Q],"drink":[KEY_G],"save_game":[KEY_F5],
		"build_mode":[KEY_B],"build_next":[KEY_N],"build_rotate":[KEY_V],"build_place":[KEY_C],"door":[KEY_T],
		"craft_axe":[KEY_1],"craft_pickaxe":[KEY_2],"craft_spear":[KEY_3],
		"crop_next":[KEY_X],"crop_plant":[KEY_H],"cook":[KEY_K],"storage_next":[KEY_L],"deposit":[KEY_J],"withdraw":[KEY_U],
		"animal_action":[KEY_M],"egg_collect":[KEY_O],"cook_next":[KEY_I],
		"equip_next":[KEY_Z],"reload":[KEY_Y],"inventory":[KEY_TAB],"repair":[KEY_4],"quad_mount":[KEY_5],"quad_fuel":[KEY_6],"feeder":[KEY_7],"trough":[KEY_8],"companion":[KEY_9],"audio_options":[KEY_F10]
	}
	for action in mapping:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in mapping[action]:
			var event = InputEventKey.new()
			event.physical_keycode = key
			if not InputMap.action_has_event(action,event):
				InputMap.action_add_event(action,event)

func _setup_environment() -> void:
	atmosphere = Atmosphere.new()
	add_child(atmosphere)
	atmosphere.update_clock(elapsed)

func _enter_zone(base: bool) -> void:
	_sync_quad()
	if is_instance_valid(zone):
		if quad_data.owned and not player.driving and not in_base and not quad_in_base:
			quad_in_base = true
			quad_data.x = 3.2
			quad_data.z = 0.0
		parked_quad = null
		if in_base:
			base_records = zone.records.duplicate(true)
			if is_instance_valid(building):
				structures = building.records.duplicate(true)
		building = null
		remove_child(zone)
		zone.queue_free()
	pending_clicks.clear()
	if is_instance_valid(feeder_panel):
		feeder_panel.visible = false
	if is_instance_valid(trough_panel):
		trough_panel.visible = false
	if is_instance_valid(audio_panel):
		audio_panel.visible = false
	in_base = base
	if base:
		base_spawn_left = rng.randf_range(55.0,85.0)
	zone = Zone.new()
	zone.name = "Region"
	add_child(zone)
	var seed_value = base_seed if base else rng.randi_range(1,2147483646)
	zone.generate(seed_value,base,base_records if base else null)
	zone.update_fog(atmosphere.fog_color,atmosphere.daylight,weather.rain)
	weather.bind_region(zone)
	player.position = Vector3(0,zone.height_at(0,0)+0.1,0)
	player.reset_motion()
	soundscape.reset_region()
	if base:
		building = Building.new()
		zone.add_child(building)
		building.restore(structures)
		building.defense_changed.connect(_defense_changed)
		for record in building.records:
			var pos = building.position_of(record)
			zone.spawn_exclusions.append(Vector2(pos.x,pos.z))
	if quad_data.owned and not player.driving and quad_in_base==base:
		_restore_parked_quad()
		zone.spawn_exclusions.append(Vector2(parked_quad.position.x,parked_quad.position.z))
	zone.populate(player,elapsed,_take_damage)
	if base:
		_place_herd()
	else:
		_spawn_wildlife()
	_ensure_companion()
	zone.update_views(player.global_position)
	camera.position = player.position+camera_offset
	camera.look_at(player.position+Vector3.UP*0.7,Vector3.UP)
	if base:
		_notice("Você voltou ao abrigo.")
	else:
		expedition += 1
		_notice("Expedição %d: %s. A névoa leva de volta." % [expedition,zone.profile])
	save_game()

func _process(delta: float) -> void:
	if not is_instance_valid(zone):
		return
	elapsed += delta
	lighting_timer += delta
	if lighting_timer>=0.1:
		lighting_timer = 0.0
		weather.update_weather(elapsed)
		atmosphere.update_clock(elapsed,weather.cover,weather.rain)
		zone.update_fog(atmosphere.fog_color,atmosphere.daylight,weather.rain)
	weather.visual_update(delta,atmosphere.daylight)
	if in_base:
		base_spawn_left -= delta
		if base_spawn_left<=0.0:
			base_spawn_left = rng.randf_range(55.0,85.0) if zone.reinforce_base(player,building,_take_damage) else 15.0
	attack_time = maxf(0.0,attack_time-delta)
	gather_time = maxf(0.0,gather_time-delta)
	if reload_left>0.0:
		reload_left = maxf(0.0,reload_left-delta)
		if reload_left<=0.0 and equipped=="crossbow":
			if crossbow_loaded==0 and int(bag.bolt)>0:
				bag.bolt -= 1
				crossbow_loaded = 1
				_notice("Besta carregada.")
				save_game()
		elif reload_left<=0.0 and equipped=="pistol":
			var amount = Equipment.reload_amount(loaded,int(bag["ammo"]))
			loaded += amount
			_add_item("ammo",-amount)
			_notice("Recarga concluída.")
			save_game()
	if Input.is_action_just_pressed("equip_next"):
		next_equipment()
	if Input.is_action_just_pressed("reload"):
		reload_weapon()
	if Input.is_action_just_pressed("inventory"):
		toggle_inventory()
	_sync_quad()
	if Input.is_action_just_pressed("quad_mount"):
		toggle_quad()
	if Input.is_action_just_pressed("quad_fuel"):
		refuel_quad()
	if Input.is_action_just_pressed("feeder"):
		toggle_feeder()
	if Input.is_action_just_pressed("trough"):
		toggle_trough()
	if Input.is_action_just_pressed("companion"):
		toggle_companion()
	if Input.is_action_just_pressed("audio_options"):
		toggle_audio_options()
	message_time = maxf(0.0,message_time-delta)
	if message_time <= 0.0:
		hud_message.text = ""
	hunger = maxf(0.0,hunger-delta*0.045)
	thirst = maxf(0.0,thirst-delta*0.075)
	if hunger <= 0.0 or thirst <= 0.0:
		health = maxf(0.0,health-delta*0.65)
	if health <= 0.0:
		health = 100.0
		hunger = 65.0
		thirst = 65.0
		if player.driving:
			_sync_quad()
			player.set_driving(false)
			quad_in_base = true
			quad_data.x = 3.2
			quad_data.z = 0.0
		_enter_zone(true)
		_notice("Você caiu. De volta ao abrigo.")
	if Vector2(player.position.x,player.position.z).length() >= Zone.RADIUS:
		_enter_zone(not in_base)
	soundscape.tick(delta,weather)
	zone.update_views(player.global_position)
	var desired = player.position + camera_offset
	camera.position = camera.position.lerp(desired,1.0-exp(-delta*12.0))
	camera.look_at(camera.position-camera_offset+Vector3.UP*0.7,Vector3.UP)
	camera.size = lerpf(camera.size,zoom,1.0-exp(-delta*10.0))
	if Input.is_action_just_pressed("gather"):
		gather()
	if Input.is_action_just_pressed("attack"):
		attack()
	if Input.is_action_just_pressed("plant"):
		plant()
	if Input.is_action_just_pressed("water_tree"):
		water_tree()
	if Input.is_action_just_pressed("eat"):
		eat()
	if Input.is_action_just_pressed("drink"):
		drink()
	if Input.is_action_just_pressed("save_game"):
		save_game()
		_notice("Jogo salvo.")
	if Input.is_action_just_pressed("build_mode"):
		toggle_build()
	if Input.is_action_just_pressed("build_next"):
		next_build()
	if Input.is_action_just_pressed("build_rotate"):
		rotate_build()
	if Input.is_action_just_pressed("build_place"):
		place_build()
	if Input.is_action_just_pressed("door"):
		open_door()
	if Input.is_action_just_pressed("repair"):
		repair_structure()
	for tool in ["axe","pickaxe","spear"]:
		if Input.is_action_just_pressed("craft_"+tool):
			craft(tool)
	if Input.is_action_just_pressed("animal_action"):
		animal_action()
	if Input.is_action_just_pressed("egg_collect"):
		collect_eggs()
	if Input.is_action_just_pressed("cook_next"):
		next_cooking()
	herd_timer += delta
	if herd_timer>=1.0:
		var animal_delta = herd_timer
		herd_timer = 0.0
		var births = Herd.tick(herd,elapsed,rng)
		if in_base:
			_place_herd()
			_update_feeders()
			_update_troughs(animal_delta)
		if births>0:
			_notice("Nasceu um filhote na sua criação!")
		for animal in get_tree().get_nodes_in_group("animals"):
			if animal.domestic:
				animal.set_juvenile(elapsed<float(animal.record.adult_at))
	if Input.is_action_just_pressed("crop_next"):
		next_crop()
	if Input.is_action_just_pressed("crop_plant"):
		plant_crop()
	if Input.is_action_just_pressed("cook"):
		cook_food()
	if Input.is_action_just_pressed("storage_next"):
		next_storage()
	if Input.is_action_just_pressed("deposit"):
		transfer_storage(true)
	if Input.is_action_just_pressed("withdraw"):
		transfer_storage(false)
	if is_instance_valid(building):
		building.update_stations(elapsed)
		building.update_preview(player,zone.records,_build_obstacles(),bag)
	refresh_time += delta
	if refresh_time >= 0.5:
		refresh_time = 0.0
		for obj in get_tree().get_nodes_in_group("resources"):
			obj.refresh(elapsed)
	autosave_time += delta
	if autosave_time >= 15.0:
		autosave_time = 0.0
		save_game()
	_update_hud()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = maxf(12.0,zoom-2.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = minf(34.0,zoom+2.0)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if not inventory_panel.visible:
				pending_clicks.append(event.position)
				get_viewport().set_input_as_handled()

func _physics_process(_delta: float) -> void:
	if pending_clicks.is_empty() or not is_instance_valid(zone):
		return
	var point = pending_clicks.pop_front()
	pending_clicks.clear()
	click_world(point)

func click_world(screen: Vector2) -> void:
	if player.driving or feeder_panel.visible or trough_panel.visible or audio_panel.visible:
		return
	var start = camera.project_ray_origin(screen)
	var end = start+camera.project_ray_normal(screen)*150.0
	var query = PhysicsRayQueryParameters3D.create(start,end,1|4|8|16)
	query.collide_with_areas = true
	var hit = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var obj = hit.collider
	if obj is Area3D and obj.is_in_group("resource_picker"):
		obj = obj.get_parent()
	if obj.is_in_group("trough"):
		if player.global_position.distance_to(obj.global_position)<3.4:
			toggle_trough()
		else:
			_notice("Aproxime-se do bebedouro.")
		return
	if obj.is_in_group("feeder"):
		if player.global_position.distance_to(obj.global_position)<3.4:
			toggle_feeder()
		else:
			_notice("Aproxime-se do comedouro.")
		return
	if obj.is_in_group("workbench"):
		if _bench_available() and player.global_position.distance_to(obj.global_position)<3.4:
			inventory_panel.visible = true
			_refresh_inventory()
		else:
			_notice("Aproxime-se da bancada.")
		return
	if obj.is_in_group("quad_parked"):
		mount_quad()
		return
	if obj.has_meta("defense_key") and is_instance_valid(building):
		var record = building.defense_record(str(obj.get_meta("defense_key")))
		if not record.is_empty():
			_notice(Building.NAMES[record.kind]+" • %d/%d • 4 repara" % [record.hp,Building.RESISTANCE[record.kind]])
		return
	if obj.is_in_group("resources"):
		gather(obj)
	elif obj.is_in_group("zombies") or obj.is_in_group("animals"):
		if obj.is_in_group("animals") and obj.domestic:
			_notice("Cachorro: M alimenta; 9 alterna companhia na base." if obj.record.kind=="dog" else "Animal doméstico. Use M para alimentar.")
			return
		attack(obj)
	else:
		# Empty terrain: face cursor and swing, without snapping to an unrelated target.
		if not equipped in ["pistol","bow","crossbow"] and attack_time<=0.0 and gather_time<=0.0 and reload_left<=0.0:
			attack_time = Equipment.cooldown(equipped)
			player.perform_action("swing",hit.position,0.32)

func _nearest(group: String, distance: float, filter_kind: String = "") -> Node3D:
	var best: Node3D = null
	var limit = distance
	for obj in get_tree().get_nodes_in_group(group):
		if filter_kind != "" and obj.record.get("kind") != filter_kind:
			continue
		var d = player.global_position.distance_to(obj.global_position)
		if d < limit:
			best = obj
			limit = d
	return best

func _add_item(kind: String, amount: int) -> void:
	bag[kind] = int(bag.get(kind,0))+amount

func gather(selected: Node3D = null) -> void:
	if is_instance_valid(player) and player.driving:
		_notice("Desça do quadriciclo primeiro.")
		return
	if gather_time>0.0 or attack_time>0.0 or reload_left>0.0:
		return
	var obj = selected if is_instance_valid(selected) else _nearest("resources",3.0)
	if obj == null:
		_notice("Nenhum recurso ao alcance.")
		return
	if not obj.is_in_group("resources"):
		return
	var kind = str(obj.record["kind"])
	if kind=="quad_wreck":
		recover_quad(obj)
		return
	var reach = 3.5 if kind=="vehicle" else 3.0
	if player.global_position.distance_to(obj.global_position)>reach:
		_notice("Aproxime-se do recurso para coletar.")
		return
	if kind=="vehicle" and obj.record.get("looted",false):
		_notice("Este carro já foi saqueado.")
		return
	var query = PhysicsRayQueryParameters3D.create(player.global_position+Vector3.UP*0.7,obj.global_position+Vector3.UP*0.7,1,[obj.get_rid()])
	if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		_notice("Um obstáculo bloqueia o recurso.")
		return
	if (kind=="tree" or kind in Farm.CROPS) and obj.stage<3:
		_notice("Ainda está crescendo.")
		return
	gather_time = 0.40
	if kind in ["tree","stone","iron"]:
		var power = 1
		var tool = "axe" if kind=="tree" else "pickaxe"
		if Equipment.available(tool,bag):
			equip_item(tool)
			power = 1+Equipment.level(tool,gear_levels)
		else:
			equip_item("hands")
		player.perform_action("swing",obj.global_position,0.32)
		soundscape.play_event("wood" if kind=="tree" else "stone",obj.global_position+Vector3.UP*0.8)
		if equipped==tool:
			_wear_tool(tool)
		obj.record["hp"] = int(obj.record.get("hp",2))-power
		if int(obj.record["hp"])>0:
			_notice("Coletando... faltam %d pontos." % int(obj.record["hp"]))
			save_game()
			return
	else:
		player.perform_action("gather",obj.global_position,0.28)
		soundscape.play_event("gather",obj.global_position+Vector3.UP*0.35)
	if kind == "tree":
		_add_item("wood",4)
		_add_item("seeds",1)
		_notice("+4 madeira, +1 semente")
	elif kind in ["loot","vehicle"]:
		var items = obj.record.get("items",{})
		var details: Array[String] = []
		for item in items:
			var amount = int(items[item])
			if amount>0 and bag.has(item):
				if item=="pistol":
					if int(bag["pistol"])>0:
						continue
					amount = 1
				_add_item(item,amount)
				details.append("%d %s" % [amount,Equipment.NAMES.get(item,Farm.NAMES.get(item,item))])
		_notice("Saque: "+", ".join(details) if not details.is_empty() else "Nada útil aqui.")
		if kind=="vehicle":
			obj.record["looted"] = true
			obj.record["items"] = {}
			save_game()
			return
	elif kind=="carrot":
		_add_item("carrot",3)
		_add_item("carrot_seed",2)
		_notice("+3 cenouras, +2 sementes")
	elif kind=="potato":
		_add_item("potato",3)
		_notice("+3 batatas")
	elif kind == "berries":
		_add_item("berries",3)
		_notice("+3 frutos")
	elif kind == "water":
		_add_item("water",2)
		_notice("+2 água")
	else:
		_add_item(kind,3)
		_notice("+3 "+_resource_name(kind))
	zone.remove_resource(obj)
	if in_base:
		save_game()

func equip_item(item: String) -> void:
	if not Equipment.available(item,bag):
		_notice("Equipamento indisponível.")
		return
	if equipped!=item:
		reload_left = 0.0
		equipped = item
		player.set_equipment(item)

func next_equipment() -> void:
	equip_item(Equipment.next_item(equipped,bag))
	_notice("Equipado: "+Equipment.NAMES[equipped])

func _wear_tool(item: String) -> void:
	if Equipment.use_tool(item,bag,wear,gear_levels):
		equip_item("hands")
		_notice(Equipment.NAMES[item]+" quebrou.")

func reload_weapon() -> void:
	if player.driving or reload_left>0.0 or attack_time>0.0 or gather_time>0.0:
		return
	if equipped=="crossbow":
		if crossbow_loaded>0 or int(bag.bolt)<=0:
			_notice("Besta carregada ou sem virotes.")
			return
		reload_left = 1.8
		_notice("Carregando a besta...")
		return
	if equipped!="pistol":
		return
	if Equipment.reload_amount(loaded,int(bag["ammo"]))<=0:
		_notice("Sem munição reserva ou carregador cheio.")
		return
	reload_left = 1.4
	_notice("Recarregando...")

func toggle_inventory() -> void:
	if is_instance_valid(audio_panel):
		audio_panel.visible = false
	inventory_panel.visible = not inventory_panel.visible
	if inventory_panel.visible:
		_refresh_inventory()

func _target_clear(obj: Node3D) -> bool:
	var query = PhysicsRayQueryParameters3D.create(player.global_position+Vector3.UP*0.9,obj.global_position+Vector3.UP*(0.45 if obj.is_in_group("animals") else 1.0),1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _combat_target(reach: float) -> Node3D:
	var best: Node3D = null
	var limit = reach
	for group in ["zombies","animals"]:
		for obj in get_tree().get_nodes_in_group(group):
			if group=="animals" and obj.domestic:
				continue
			var distance = player.global_position.distance_to(obj.global_position)
			if distance<limit and _target_clear(obj):
				limit = distance
				best = obj
		if best!=null:
			return best
	return null

func attack(selected: Node3D = null) -> void:
	if is_instance_valid(player) and player.driving:
		_notice("Desça do quadriciclo primeiro.")
		return
	if attack_time>0.0 or gather_time>0.0 or reload_left>0.0:
		return
	var item = equipped
	var archery = item in Archery.WEAPONS
	var ranged = item=="pistol" or archery
	if item=="bow" and int(bag.arrow)<=0:
		_notice("Sem flechas. Fabrique na mochila.")
		return
	if item=="crossbow" and crossbow_loaded<=0:
		_notice("Besta vazia. Y carrega.")
		return
	if item=="pistol" and loaded<=0:
		_notice("Sem munição na arma. Y recarrega.")
		return
	var enemy = selected if is_instance_valid(selected) else _combat_target(Equipment.reach(item))
	if is_instance_valid(selected):
		if not (enemy.is_in_group("zombies") or enemy.is_in_group("animals")):
			return
		if enemy.is_in_group("animals") and enemy.domestic:
			return
		if player.global_position.distance_to(enemy.global_position)>Equipment.reach(item):
			_notice("Alvo fora do alcance.")
			return
		if not _target_clear(enemy):
			_notice("Um obstáculo bloqueia o alvo.")
			return
	var aim = player.position+Vector3.FORWARD.rotated(Vector3.UP,player.visual.rotation.y)*2.0
	if enemy!=null:
		aim = enemy.global_position
	if ranged:
		if enemy==null:
			_notice("Nenhum alvo visível ao alcance.")
			return
		if item=="pistol":
			loaded -= 1
		elif not Archery.take_ammo(item,bag,crossbow_loaded):
			return
		elif item=="crossbow":
			crossbow_loaded = 0
	attack_time = Equipment.cooldown(item)
	player.perform_action("archery" if archery else ("shoot" if ranged else ("thrust" if item=="spear" else "swing")),aim,0.42 if archery else (0.30 if ranged else 0.38))
	if enemy==null:
		_notice("Nenhum alvo ao alcance.")
		return
	if archery:
		var shot = ArrowProjectile.new()
		zone.add_child(shot)
		shot.impacted.connect(_projectile_hit)
		var shot_origin = player.global_position+Vector3.UP*1.1
		var shot_aim = enemy.global_position+Vector3.UP*(0.40 if enemy.is_in_group("animals") else 0.95)
		shot.launch(shot_origin,shot_aim,item,Equipment.reach(item),Equipment.damage(item))
		_wear_tool(item)
		if item=="crossbow" and not Equipment.available(item,bag):
			crossbow_loaded = 0
		save_game()
		return
	_projectile_hit(enemy,Equipment.damage(item))
	_wear_tool(item)
	save_game()

func _projectile_hit(enemy: Node3D,damage: int) -> void:
	if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
		return
	var is_animal = enemy.is_in_group("animals")
	var killed = enemy.hit(damage)
	if is_animal:
		if killed:
			_add_item("raw_meat",int({"chicken":1,"rabbit":2,"pig":5,"cow":7}.get(enemy.record.kind,1)))
			_notice("Caça coletada. Asse a carne.")
		else:
			_notice("Animal atingido.")
	else:
		_notice("Zumbi eliminado." if killed else "Golpe acertou o zumbi.")
	save_game()

func _spawn_wildlife() -> void:
	var count = zone.rng.randi_range(0,9)
	for i in range(count):
		var p = zone._free_point(9.0,28.0)
		if p==Vector2.ZERO:
			continue
		var occupied = false
		for animal in get_tree().get_nodes_in_group("animals"):
			if Vector2(animal.position.x,animal.position.z).distance_to(p)<2.0:
				occupied = true
				break
		if occupied:
			continue
		var roll = zone.rng.randf()
		var kind = "chicken" if roll<0.36 else ("rabbit" if roll<0.67 else ("pig" if roll<0.82 else ("cow" if roll<0.95 else "dog")))
		var record = Herd.make(kind,zone.rng.randf()<0.5,elapsed)
		record["x"] = p.x
		record["z"] = p.y
		_spawn_animal(record,false)

func _spawn_animal(record: Dictionary,domestic: bool,spawn_at: Variant = null) -> Node3D:
	var animal = Animal.new()
	animal.record = record
	animal.domestic = domestic
	animal.target = player
	animal.juvenile = elapsed<float(record.adult_at)
	animal.position = spawn_at if spawn_at is Vector3 else Vector3(float(record.x),zone.height_at(float(record.x),float(record.z))+0.1,float(record.z))
	animal.died.connect(_animal_died)
	zone.add_child(animal)
	return animal

func _animal_died(record: Dictionary,domestic: bool) -> void:
	if domestic:
		for i in range(herd.size()-1,-1,-1):
			if is_same(herd[i],record):
				herd.remove_at(i)
				break
		_notice("Seu cachorro morreu." if record.kind=="dog" else "Um animal da criação foi perdido.")
		save_game()

func _place_herd() -> void:
	if not in_base:
		return
	for record in herd:
		if record.kind=="dog" and bool(record.get("following",false)):
			continue
		if not record.has("x"):
			# Keep the landing area and structures clear; prefer a shared pasture.
			for i in range(140):
				var a = i*2.399963
				var radius = 6.0+float(i%12)*0.48
				var p = Vector2(cos(a),sin(a))*radius+Vector2(0,9)
				if p.length()<5.0 or p.length()>29.0:
					continue
				if is_instance_valid(building) and building.occupied(p):
					continue
				var blocked = false
				for resource in zone.records:
					if p.distance_to(Vector2(float(resource.x),float(resource.z)))<1.9:
						blocked = true
						break
				for other in herd:
					if other.has("x") and p.distance_to(Vector2(float(other.x),float(other.z)))<1.6:
						blocked = true
						break
				if blocked:
					continue
				record["x"] = p.x
				record["z"] = p.y
				break
		if not record.has("x"):
			continue
		var present = false
		for animal in get_tree().get_nodes_in_group("animals"):
			if is_same(animal.record,record):
				present = true
				break
		if not present:
			_spawn_animal(record,true)

func _build_obstacles() -> Array:
	var all = get_tree().get_nodes_in_group("zombies")
	all.append_array(get_tree().get_nodes_in_group("animals"))
	if is_instance_valid(parked_quad):
		all.append(parked_quad)
	return all

func _near_animal(distance: float, domestic_only: bool = false, wild_only: bool = false) -> Node3D:
	var best: Node3D = null
	for animal in get_tree().get_nodes_in_group("animals"):
		if (domestic_only and not animal.domestic) or (wild_only and animal.domestic):
			continue
		var d = player.position.distance_to(animal.position)
		if d<distance:
			best = animal
			distance = d
	return best

func _animal_reachable(animal: Node3D) -> bool:
	var query = PhysicsRayQueryParameters3D.create(player.global_position+Vector3.UP*0.65,animal.global_position+Vector3.UP*0.45,1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func animal_action() -> void:
	if is_instance_valid(player) and player.driving:
		_notice("Desça do quadriciclo primeiro.")
		return
	var animal = _near_animal(2.8)
	if animal==null or not _animal_reachable(animal):
		_notice("Aproxime-se de um animal.")
		return
	var record = animal.record
	if animal.domestic:
		if Herd.feed(record,bag,elapsed):
			_notice("Animal alimentado por 180 segundos.")
			save_game()
		else:
			_notice("Já alimentado ou falta "+Farm.NAMES[Herd.food_for(str(record.kind))]+".")
		return
	if herd.size()>=Herd.LIMIT:
		_notice("Criação cheia (12 animais).")
		return
	if record.kind=="dog" and not Herd.companion(herd).is_empty():
		_notice("Você já possui um cachorro.")
		return
	var food = Herd.food_for(str(record.kind))
	if int(bag[food])<1:
		_notice("Precisa de "+Farm.NAMES[food]+" para capturar.")
		return
	_add_item(food,-1)
	var adopted = Herd.make(str(record.kind),bool(record.female),elapsed)
	herd.append(adopted)
	if record.kind=="dog":
		Herd.companion_mode(adopted,true)
		adopted.fed_until = elapsed+Herd.FEED_TIME
		var point = animal.position
		animal.remove_from_group("animals")
		animal.queue_free()
		_spawn_animal(adopted,true,point)
		_notice("Cachorro domesticado. 9 alterna companhia e guarda na base.")
		save_game()
		return
	animal.remove_from_group("animals")
	animal.queue_free()
	_notice("Animal capturado. Será solto ao voltar à base.")
	save_game()

func collect_eggs() -> void:
	if is_instance_valid(player) and player.driving:
		_notice("Desça do quadriciclo primeiro.")
		return
	var best = 3.0
	var producer: Node3D = null
	for candidate in get_tree().get_nodes_in_group("animals"):
		if not candidate.domestic or not candidate.record.female:
			continue
		var product = "eggs" if candidate.record.kind=="chicken" else ("milk" if candidate.record.kind=="cow" else "")
		if product=="" or int(candidate.record.get(product,0))<=0:
			continue
		var distance = player.position.distance_to(candidate.position)
		if distance<best and _animal_reachable(candidate):
			best = distance
			producer = candidate
	if producer==null:
		_notice("Nenhum ovo ou leite pronto por perto.")
		return
	var field = "eggs" if producer.record.kind=="chicken" else "milk"
	var item = "egg" if field=="eggs" else "milk"
	var amount = int(producer.record.get(field,0))
	producer.record[field] = 0
	_add_item(item,amount)
	_notice("+%d %s" % [amount,Farm.NAMES[item]])
	save_game()

func _take_damage(amount: float) -> void:
	health = maxf(0.0,health-amount)
	_notice("Você foi atacado!")

func plant() -> void:
	if is_instance_valid(player) and player.driving:
		_notice("Desça do quadriciclo primeiro.")
		return
	if not in_base:
		_notice("Plante na região permanente da base.")
		return
	if int(bag["seeds"]) <= 0:
		_notice("Você não tem sementes.")
		return
	var forward = Vector3.FORWARD.rotated(Vector3.UP,player.visual.rotation.y)
	var p = player.position+forward*2.5
	var point = Vector2(p.x,p.z)
	if point.length()<4.5 or point.length()>Zone.RADIUS-5.0:
		_notice("Deixe livre o centro e a borda da região.")
		return
	for record in zone.records:
		if point.distance_to(Vector2(float(record["x"]),float(record["z"])))<2.7:
			_notice("Não há espaço suficiente.")
			return
	if is_instance_valid(building) and building.occupied(point):
		_notice("Há uma construção neste local.")
		return
	if _nearest("zombies",3.0)!=null:
		_notice("Há um zumbi perto demais.")
		return
	var record = {"kind":"tree","x":p.x,"z":p.z,"hp":3,"planted":elapsed,"watered":false}
	zone.records.append(record)
	zone.spawn_resource(record,elapsed)
	_add_item("seeds",-1)
	_notice("Semente plantada.")
	save_game()

func water_tree() -> void:
	if is_instance_valid(player) and player.driving:
		_notice("Desça do quadriciclo primeiro.")
		return
	var obj: Node3D = null
	var best = 4.0
	for candidate in get_tree().get_nodes_in_group("resources"):
		if not candidate.record.has("planted") or candidate.stage>=3:
			continue
		var d = player.position.distance_to(candidate.position)
		if d<best:
			best = d
			obj = candidate
	if obj == null:
		_notice("Aproxime-se de uma planta em crescimento.")
		return
	if obj.record.get("watered",false):
		_notice("Esta árvore já recebeu água.")
		return
	if int(bag["water"]) <= 0:
		_notice("Você não tem água.")
		return
	obj.record["watered"] = true
	obj.record["water_time"] = elapsed
	_add_item("water",-1)
	_notice("Planta regada: crescimento 18% mais rápido.")
	save_game()

func eat() -> void:
	if hunger>=99.9:
		_notice("Você não está com fome.")
		return
	# Prefer a smaller meal when only a little hunger is missing.
	var choices = ["carrot","berries","milk","cooked_egg","cooked_potato","cooked_meat"] if hunger>82.0 else ["cooked_meat","cooked_potato","cooked_egg","milk","berries","carrot"]
	for food in choices:
		if int(bag[food])>0:
			_add_item(food,-1)
			hunger = minf(100.0,hunger+float(Farm.FOOD[food]))
			if food=="milk":
				thirst = minf(100.0,thirst+12.0)
			_notice("Você comeu: "+Farm.NAMES[food])
			save_game()
			return
	_notice("Sem alimento pronto. Use a fogueira.")

func drink() -> void:
	if int(bag["water"])>0 and thirst<99.9:
		_add_item("water",-1)
		thirst = minf(100.0,thirst+25.0)
		_notice("Você bebeu água.")
	else:
		_notice("Sem água ou você não está com sede.")

func next_crop() -> void:
	crop_selection = (crop_selection+1)%Farm.CROPS.size()
	_notice("Plantio: "+Farm.NAMES[Farm.CROPS[crop_selection]])

func plant_crop() -> void:
	if is_instance_valid(player) and player.driving:
		_notice("Desça do quadriciclo primeiro.")
		return
	if not in_base:
		_notice("Plante alimentos na base permanente.")
		return
	var kind = Farm.CROPS[crop_selection]
	var seed = Farm.SEED[kind]
	if int(bag[seed])<1:
		_notice("Sem sementes ou batatas para plantar.")
		return
	var forward = Vector3.FORWARD.rotated(Vector3.UP,player.visual.rotation.y)
	var p = player.position+forward*1.7
	var point = Vector2(p.x,p.z).snapped(Vector2(0.5,0.5))
	if point.length()<4.5 or point.length()>Zone.RADIUS-5.0:
		_notice("Mantenha livre o centro e as bordas.")
		return
	if is_instance_valid(building) and building.occupied(point):
		_notice("Há uma construção neste local.")
		return
	for record in zone.records:
		var gap = 1.0 if record.kind in Farm.CROPS else 2.2
		if point.distance_to(Vector2(float(record.x),float(record.z)))<gap:
			_notice("Espaço insuficiente para plantar.")
			return
	if _nearest("zombies",3.0)!=null:
		_notice("Há um zumbi perto demais.")
		return
	var record = {"kind":kind,"x":point.x,"z":point.y,"planted":elapsed,"watered":false}
	zone.records.append(record)
	zone.spawn_resource(record,elapsed)
	_add_item(seed,-1)
	_notice("Plantado: "+Farm.NAMES[kind])
	save_game()

func station(kind: String) -> Dictionary:
	if not is_instance_valid(building):
		return {}
	return building.nearest_station(player,kind)

func next_cooking() -> void:
	cooking_selection = (cooking_selection+1)%Farm.COOK_RECIPES.size()
	_notice("Receita: "+Farm.NAMES[Farm.COOK_RECIPES[cooking_selection]])

func cook_food() -> void:
	if is_instance_valid(player) and player.driving:
		_notice("Desça do quadriciclo primeiro.")
		return
	var fire = station("campfire")
	if fire.is_empty():
		_notice("Aproxime-se de uma fogueira.")
		return
	var ingredient = Farm.COOK_RECIPES[cooking_selection]
	match Farm.cook(fire,bag,elapsed,ingredient):
		"started":
			_notice("Preparando alimento: 12 segundos.")
		"waiting":
			_notice("Ainda assando.")
		"collected":
			_notice("+1 "+Farm.NAMES[str(fire.get("output","cooked_potato"))])
		"missing":
			_notice("Precisa de 1 "+Farm.NAMES[ingredient]+" e 1 madeira.")
	save_game()

func next_storage() -> void:
	storage_selection = (storage_selection+1)%Farm.STORAGE.size()
	_notice("Selecionado: "+Farm.NAMES[Farm.STORAGE[storage_selection]])

func transfer_storage(depositing: bool) -> void:
	if is_instance_valid(player) and player.driving:
		_notice("Desça do quadriciclo primeiro.")
		return
	var chest = station("chest")
	if chest.is_empty():
		_notice("Aproxime-se de um baú.")
		return
	if not chest.has("items"):
		chest["items"] = {}
	var item = Farm.STORAGE[storage_selection]
	var amount = Farm.transfer(chest.items,bag,item,depositing)
	if amount==0:
		_notice("Nada para transferir ou baú cheio.")
		return
	_notice(("%d guardados: " if depositing else "%d retirados: ")%amount+Farm.NAMES[item])
	save_game()

func craft_ammo(item: String) -> void:
	if player.driving:
		_notice("Desça do quadriciclo primeiro.")
		return
	if Archery.craft_ammo(item,bag):
		_notice("+%d %s" % [Archery.AMMO_BATCH,Equipment.NAMES[item]])
		save_game()
	else:
		_notice("Recursos insuficientes.")

func craft(tool: String) -> void:
	if is_instance_valid(player) and player.driving:
		_notice("Desça do quadriciclo primeiro.")
		return
	if not RECIPES.has(tool):
		return
	if int(bag[tool])>0:
		_notice("Você já possui "+TOOL_NAMES[tool]+".")
		return
	var cost = RECIPES[tool]
	for item in cost:
		if int(bag[item])<int(cost[item]):
			_notice("Recursos insuficientes para "+TOOL_NAMES[tool]+".")
			return
	for item in cost:
		_add_item(item,-int(cost[item]))
	_add_item(tool,1)
	if tool in Equipment.GATHER_TOOLS:
		gear_levels[tool] = 1
	wear[tool] = Equipment.max_wear(tool,gear_levels)
	equip_item(tool)
	_notice(TOOL_NAMES[tool]+" fabricado e equipado.")
	save_game()

func toggle_build() -> void:
	if not is_instance_valid(building):
		_notice("Só é possível construir na base.")
		return
	building.mode = not building.mode
	_notice("Modo construção ativado." if building.mode else "Modo construção desativado.")

func next_build() -> void:
	if is_instance_valid(building) and building.mode:
		building.selection = (building.selection+1)%Building.TYPES.size()

func rotate_build() -> void:
	if is_instance_valid(building) and building.mode:
		building.facing = (building.facing+1)%4

func place_build() -> void:
	if is_instance_valid(player) and player.driving:
		_notice("Desça do quadriciclo primeiro.")
		return
	if not is_instance_valid(building) or not building.mode:
		return
	if building.place(player,zone.records,_build_obstacles(),bag):
		_notice("Construção concluída.")
		soundscape.play_event("build",building.position_of(building.records.back())+Vector3.UP*0.7)
		save_game()
	else:
		_notice("Local inválido ou materiais insuficientes.")

func open_door() -> void:
	if is_instance_valid(player) and player.driving:
		_notice("Desça do quadriciclo primeiro.")
		return
	if is_instance_valid(building) and building.toggle_door(player,_build_obstacles()):
		save_game()
		_notice("Porta acionada.")
		soundscape.play_event("door",player.global_position+Vector3.UP*0.6)
	else:
		_notice("Aproxime-se de uma porta ou portão e mantenha a passagem livre.")

func _defense_changed(kind: String,destroyed: bool) -> void:
	if destroyed:
		_notice(Building.NAMES[kind]+" destruída pelos zumbis!")
		save_game()

func repair_structure() -> void:
	if is_instance_valid(player) and player.driving:
		_notice("Desça do quadriciclo primeiro.")
		return
	if not is_instance_valid(building):
		_notice("Reparos disponíveis na base.")
		return
	var record = building.nearest_defense(player,true)
	if record.is_empty():
		_notice("Nenhuma estrutura danificada ao alcance.")
		return
	if building.repair_defense(building.key_of(record),player,bag):
		_notice(Building.NAMES[record.kind]+" reparada: %d/%d" % [record.hp,Building.RESISTANCE[record.kind]])
		save_game()
	else:
		_notice("O reparo precisa de 1 madeira.")

func save_game() -> void:
	_sync_quad()
	if testing:
		return
	if in_base and is_instance_valid(zone):
		base_records = zone.records.duplicate(true)
	if in_base and is_instance_valid(building):
		structures = building.records.duplicate(true)
	var saved_quad = quad_data.duplicate(true)
	if player.driving or not quad_in_base:
		saved_quad.x = 3.2
		saved_quad.z = 0.0
	var payload = {"audio":audio_settings,"gear_levels":gear_levels,"crossbow_loaded":crossbow_loaded,"quad":saved_quad,"equipment":equipped,"wear":wear,"loaded":loaded,"herd":herd,"structures":structures,"version":1,"base_seed":base_seed,"base_records":base_records,
		"elapsed":elapsed,"bag":bag,"health":health,"hunger":hunger,"thirst":thirst,
		"expedition":expedition}
	var file = FileAccess.open(SAVE_PATH+".tmp",FileAccess.WRITE)
	if file == null:
		push_warning("Não foi possível salvar Dead Mist.")
		return
	file.store_string(JSON.stringify(payload))
	file.close()
	var result = DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE_PATH+".tmp"),ProjectSettings.globalize_path(SAVE_PATH))
	if result != OK:
		push_warning("Falha ao substituir salvamento: "+str(result))

func _load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not data is Dictionary or int(data.get("version",0))!=1:
		return
	var saved_audio = data.get("audio",{})
	if saved_audio is Dictionary:
		audio_settings = Soundscape.clean_settings(saved_audio)
	var stored_quad = data.get("quad",{})
	if stored_quad is Dictionary:
		quad_data = Quad.normalize(stored_quad)
	base_seed = int(data.get("base_seed",base_seed))
	base_records = data.get("base_records",null)
	var saved_herd = data.get("herd",[])
	if saved_herd is Array:
		herd = saved_herd
	var saved_structures = data.get("structures",[])
	if saved_structures is Array:
		structures = saved_structures
	elapsed = maxf(0.0,float(data.get("elapsed",0)))
	var stored = data.get("bag",{})
	if stored is Dictionary:
		for key in bag.keys():
			bag[key] = maxi(0,int(stored.get(key,bag[key])))
	var saved_levels = data.get("gear_levels",{})
	if saved_levels is Dictionary:
		gear_levels = saved_levels
	var saved_wear = data.get("wear",{})
	if saved_wear is Dictionary:
		wear = saved_wear
	equipped = str(data.get("equipment","hands"))
	loaded = clampi(int(data.get("loaded",0)),0,Equipment.MAGAZINE) if int(bag["pistol"])>0 else 0
	crossbow_loaded = clampi(int(data.get("crossbow_loaded",0)),0,1) if int(bag.crossbow)>0 else 0
	health = clampf(float(data.get("health",100)),1.0,100.0)
	hunger = clampf(float(data.get("hunger",100)),0.0,100.0)
	thirst = clampf(float(data.get("thirst",100)),0.0,100.0)
	expedition = int(data.get("expedition",0))

func _resource_name(kind: String) -> String:
	return {"tree":"árvore","stone":"pedra","iron":"ferro","berries":"frutos","water":"água","carrot":"cenoura","potato":"batata","loot":"caixa de suprimentos","vehicle":"carro abandonado","quad_wreck":"quadriciclo avariado"}.get(kind,kind)

func _notice(text: String) -> void:
	if is_instance_valid(hud_message):
		hud_message.text = text
		message_time = 3.5

func _label(parent: Control, size: int = 16) -> Label:
	var label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",size)
	parent.add_child(label)
	return label

func _button(parent: Control, title: String, callback: Callable) -> void:
	var button = Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(95,42)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(callback)
	parent.add_child(button)

func _move_button(parent: Control, title: String, action: String) -> void:
	var button = Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(58,48)
	button.focus_mode = Control.FOCUS_NONE
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	parent.add_child(button)

func _make_hud() -> void:
	var layer = CanvasLayer.new()
	add_child(layer)
	var root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var margin = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left",20)
	margin.add_theme_constant_override("margin_top",16)
	margin.add_theme_constant_override("margin_right",20)
	margin.add_theme_constant_override("margin_bottom",16)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(margin)
	var layout = VBoxContainer.new()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(layout)
	var header = PanelContainer.new()
	header.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(header)
	var info = VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(info)
	var title = _label(info,25)
	title.text = "DEAD MIST  /  PROTÓTIPO 0.21"
	hud_clock = _label(info,16)
	hud_quad = _label(info,15)
	hud_status = _label(info,18)
	hud_inventory = _label(info)
	hud_tools = _label(info)
	hud_food = _label(info)
	hud_animals = _label(info)
	hud_station = _label(info)
	hud_hint = _label(info)
	hud_message = _label(info,18)
	hud_message.modulate = Color("#e9d6a4")
	var stretch = Control.new()
	stretch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(stretch)
	var bottom = HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(bottom)
	var directions = GridContainer.new()
	directions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	directions.columns = 3
	bottom.add_child(directions)
	directions.add_child(Control.new())
	_move_button(directions,"↑","up")
	directions.add_child(Control.new())
	_move_button(directions,"←","left")
	_move_button(directions,"↓","down")
	_move_button(directions,"→","right")
	var spacer = Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(spacer)
	var actions = GridContainer.new()
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.columns = 3
	bottom.add_child(actions)
	_button(actions,"E • Coletar",gather)
	_button(actions,"F • Atacar",attack)
	_button(actions,"P • Plantar",plant)
	_button(actions,"R • Regar",water_tree)
	_button(actions,"Q • Comer",eat)
	_button(actions,"G • Beber",drink)
	var build_buttons = GridContainer.new()
	build_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	build_buttons.columns = 4
	layout.add_child(build_buttons)
	_button(build_buttons,"B • Construir",toggle_build)
	_button(build_buttons,"N • Peça",next_build)
	_button(build_buttons,"V • Girar",rotate_build)
	_button(build_buttons,"C • Colocar",place_build)
	_button(build_buttons,"T • Porta",open_door)
	_button(build_buttons,"1 • Machado",func(): craft("axe"))
	_button(build_buttons,"2 • Picareta",func(): craft("pickaxe"))
	_button(build_buttons,"3 • Lança",func(): craft("spear"))
	_button(build_buttons,"4 • Reparar",repair_structure)
	_button(build_buttons,"5 • Quadriciclo",toggle_quad)
	_button(build_buttons,"6 • Abastecer",refuel_quad)
	_button(build_buttons,"7 • Comedouro",toggle_feeder)
	_button(build_buttons,"8 • Bebedouro",toggle_trough)
	_button(build_buttons,"9 • Cachorro",toggle_companion)
	var farm_buttons = GridContainer.new()
	farm_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	farm_buttons.columns = 6
	layout.add_child(farm_buttons)
	_button(farm_buttons,"X • Cultivo",next_crop)
	_button(farm_buttons,"H • Plantar alimento",plant_crop)
	_button(farm_buttons,"K • Assar / colher",cook_food)
	_button(farm_buttons,"L • Item do baú",next_storage)
	_button(farm_buttons,"J • Guardar",func(): transfer_storage(true))
	_button(farm_buttons,"U • Retirar",func(): transfer_storage(false))
	_button(farm_buttons,"M • Capturar / alimentar",animal_action)
	_button(farm_buttons,"O • Ovos / leite",collect_eggs)
	_button(farm_buttons,"I • Receita",next_cooking)
	_button(farm_buttons,"Z • Equipar",next_equipment)
	_button(farm_buttons,"Y • Recarregar",reload_weapon)
	_button(farm_buttons,"TAB • Mochila",toggle_inventory)
	_button(farm_buttons,"F10 • Áudio",toggle_audio_options)
	inventory_panel = Inventory.new()
	root.add_child(inventory_panel)
	inventory_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	inventory_panel.offset_left = -410
	inventory_panel.offset_right = -20
	inventory_panel.offset_top = 16
	inventory_panel.setup(equip_item,toggle_inventory,craft,craft_ammo,maintain_equipment)
	_make_feeder_panel(root)
	_make_trough_panel(root)
	_make_audio_panel(root)

func _update_hud() -> void:
	hud_quad.text = "Quadriciclo: %d%% combustível | Reserva: %d | %s" % [int(quad_data.fuel),bag.fuel,"5 descer • 6 abastecer" if player.driving else "5 montar"] if quad_data.owned else "Quadriciclo: procure um abandonado • 5 ferros para recuperar"
	hud_clock.text = Atmosphere.clock_text(elapsed)+" • "+weather.description()
	hud_status.text = "%s  |  Vida %d  Fome %d  Sede %d" % [zone.profile,int(health),int(hunger),int(thirst)]
	hud_inventory.text = "Madeira %d   Pedra %d   Ferro %d   Sementes %d   Frutos %d   Água %d" % [bag["wood"],bag["stone"],bag["iron"],bag["seeds"],bag["berries"],bag["water"]]
	hud_tools.text = "Equipado: "+Equipment.NAMES[equipped]
	if equipped in Equipment.DURABILITY:
		hud_tools.text += " | Nv. %d | Durabilidade: %d/%d" % [Equipment.level(equipped,gear_levels),int(wear.get(equipped,0)),Equipment.max_wear(equipped,gear_levels)]
	elif equipped=="pistol":
		hud_tools.text += " | Munição %d/%d + %d" % [loaded,Equipment.MAGAZINE,bag["ammo"]]
		if reload_left>0.0:
			hud_tools.text += " | Recarregando"
	if equipped=="bow":
		hud_tools.text += " | Flechas %d" % int(bag.arrow)
	elif equipped=="crossbow":
		hud_tools.text += " | Virotes %d/1 + %d" % [crossbow_loaded,bag.bolt]
		if reload_left>0.0:
			hud_tools.text += " | Carregando"
	if inventory_panel.visible:
		_refresh_inventory()
	hud_food.text = "Cenouras %d | Sementes %d | Batatas %d | Assadas %d | Cultivo: %s" % [bag["carrot"],bag["carrot_seed"],bag["potato"],bag["cooked_potato"],Farm.NAMES[Farm.CROPS[crop_selection]]]
	_refresh_feeder_panel()
	_refresh_trough_panel()
	hud_animals.text = "Criação %d/%d | Carne %d/%d | Ovos %d/%d | Leite %d" % [herd.size(),Herd.LIMIT,bag["raw_meat"],bag["cooked_meat"],bag["egg"],bag["cooked_egg"],bag.milk]
	var pet = Herd.companion(herd)
	if not pet.is_empty():
		hud_animals.text += " | Cão %d/%d • %s" % [int(pet.hp),Herd.HEALTH.dog,"Companhia" if pet.get("following",false) else "Guarda"]
	var nearby = _near_animal(3.0)
	if nearby!=null:
		hud_animals.text += " | "+Herd.LABELS[nearby.record.kind]+(" ♀" if nearby.record.female else " ♂")+(" (criação)" if nearby.domestic else " (silvestre)")
		if nearby.domestic:
			hud_animals.text += " | "+("Alimentado" if elapsed<float(nearby.record.fed_until) else "Sem alimento")
			hud_animals.text += " | "+("Hidratado" if elapsed<float(nearby.record.get("water_until",0.0)) else "Precisa de água")
	hud_station.text = ""
	var chest = station("chest")
	if not chest.is_empty():
		var items = chest.get("items",{})
		var selected = Farm.STORAGE[storage_selection]
		hud_station.text = "Baú %d/%d | %s: %d | L troca, J guarda, U retira" % [Farm.storage_total(items),Farm.CHEST_CAPACITY,Farm.NAMES[selected],int(items.get(selected,0))]
	var trough = station("trough")
	if not trough.is_empty():
		hud_station.text += (" | " if hud_station.text!="" else "")+"Bebedouro %d/%d • 8 gerencia" % [Herd.water_stock(trough),Herd.WATER_CAPACITY]
	var nearby_feeder = station("feeder")
	if not nearby_feeder.is_empty():
		var stock = nearby_feeder.get("feed",{})
		hud_station.text += (" | " if hud_station.text!="" else "")+"Comedouro %d/%d • 7 gerencia" % [Herd.feeder_total(stock),Herd.FEEDER_CAPACITY]
	if _bench_available():
		hud_station.text += (" | " if hud_station.text!="" else "")+"Bancada: TAB para manutenção"
	var fire = station("campfire")
	if not fire.is_empty():
		var state = Farm.NAMES[Farm.COOK_RECIPES[cooking_selection]]+" + madeira (I troca)"
		if fire.get("cooking",false):
			state = "Pronta para retirar" if elapsed>=float(fire.ready_at) else "Assando: %ds" % ceili(float(fire.ready_at)-elapsed)
		hud_station.text += (" | " if hud_station.text!="" else "")+"Fogueira: "+state
	if is_instance_valid(building) and building.mode:
		var kind = Building.TYPES[building.selection]
		hud_hint.text = "Construir: "+Building.NAMES[kind]+" | Custo: "+str(Building.COSTS[kind])+" | "+("Livre" if building.allowed else "Bloqueado")
		return
	if is_instance_valid(building):
		var damaged = building.nearest_defense(player,true)
		if not damaged.is_empty():
			hud_hint.text = Building.NAMES[damaged.kind]+" %d/%d | 4: reparar (1 madeira)" % [damaged.hp,Building.RESISTANCE[damaged.kind]]
			return
	var resource = _nearest("resources",3.0)
	if resource != null:
		hud_hint.text = "Perto: "+_resource_name(str(resource.record["kind"]))
		if resource.record.kind=="vehicle" and resource.record.get("looted",false):
			hud_hint.text += " | Saqueado"
		if resource.record.has("planted"):
			hud_hint.text += " | Crescimento: %d%%" % int(Farm.growth(resource.record,elapsed)*100.0)
	else:
		hud_hint.text = "Névoa → "+("nova expedição" if in_base else "abrigo")+"  |  WASD • clique: interagir • roda: zoom"

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()

func _sync_quad() -> void:
	if not is_instance_valid(player) or not player.driving:
		return
	quad_data.fuel = clampf(player.drive_fuel,0.0,Quad.CAPACITY)
	player.distance_driven = 0.0

func _park_clear(point: Vector3,radius: float,exclude: Array[RID] = []) -> bool:
	var shape = CapsuleShape3D.new()
	shape.radius = radius
	shape.height = maxf(1.8,radius*2.0)
	var query = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY,point+Vector3.UP*shape.height*0.5)
	query.collision_mask = 1|4|8
	query.exclude = exclude
	return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func _restore_parked_quad() -> void:
	var point = Vector3(float(quad_data.x),0,float(quad_data.z))
	# Legacy save recovery keeps a guaranteed landing area separate from structures.
	if in_base and (point.length()<2.4 or point.length()>30.0):
		point = Vector3(3.2,0,0)
	quad_data.x = point.x
	quad_data.z = point.z
	point.y = zone.height_at(point.x,point.z)
	parked_quad = ParkedQuad.new()
	parked_quad.yaw = float(quad_data.yaw)
	parked_quad.position = point
	zone.add_child(parked_quad)

func recover_quad(wreck: Node3D) -> void:
	if quad_data.owned:
		_notice("Você já possui um quadriciclo.")
		return
	if player.position.distance_to(wreck.position)>3.0:
		_notice("Aproxime-se do quadriciclo.")
		return
	var ray = PhysicsRayQueryParameters3D.create(player.global_position+Vector3.UP*0.7,wreck.global_position+Vector3.UP*0.7,1,[wreck.get_rid()])
	if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		_notice("Um obstáculo bloqueia o quadriciclo.")
		return
	if int(bag.iron)<Quad.REPAIR_IRON:
		_notice("Recuperação: precisa de 5 ferros.")
		return
	bag.iron -= Quad.REPAIR_IRON
	quad_data.owned = true
	quad_data.fuel = 25.0
	quad_in_base = in_base
	quad_data.x = wreck.position.x
	quad_data.z = wreck.position.z
	quad_data.yaw = wreck.rotation.y
	zone.remove_resource(wreck)
	_restore_parked_quad()
	_notice("Quadriciclo recuperado. 5 para montar.")
	save_game()

func toggle_quad() -> void:
	if player.driving:
		dismount_quad()
	else:
		mount_quad()

func mount_quad() -> void:
	if player.driving:
		return
	if not is_instance_valid(parked_quad) or player.position.distance_to(parked_quad.position)>3.0:
		_notice("Aproxime-se do seu quadriciclo.")
		return
	var ray = PhysicsRayQueryParameters3D.create(player.global_position+Vector3.UP*0.7,parked_quad.global_position+Vector3.UP*0.7,1,[parked_quad.get_rid()])
	if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		_notice("Um obstáculo bloqueia o acesso.")
		return
	var point = parked_quad.position+Vector3.UP*0.1
	var yaw = parked_quad.rotation.y
	zone.remove_child(parked_quad)
	parked_quad.queue_free()
	parked_quad = null
	player.position = point
	player.set_driving(true,yaw)
	player.drive_fuel = float(quad_data.fuel)
	reload_left = 0.0
	if is_instance_valid(building):
		building.mode = false
	_notice("WASD dirige. 5 desce • 6 abastece.")
	save_game()

func dismount_quad() -> void:
	if not player.driving:
		return
	_sync_quad()
	var yaw = player.bike_visual.rotation.y
	var origin = player.position
	for side in [1.0,-1.0,2.0,-2.0]:
		var offset = Vector3.RIGHT.rotated(Vector3.UP,yaw)*signf(side)*1.7 if absf(side)==1.0 else Vector3.FORWARD.rotated(Vector3.UP,yaw)*signf(side)*2.0
		var point = origin+offset
		if Vector2(point.x,point.z).length()>34.0:
			continue
		point.y = zone.height_at(point.x,point.z)+0.15
		if absf(point.y-origin.y)>0.9 or not _park_clear(point,0.38):
			continue
		var ray = PhysicsRayQueryParameters3D.create(origin+Vector3.UP*0.7,point+Vector3.UP*0.7,1)
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		quad_data.x = origin.x
		quad_data.z = origin.z
		quad_data.yaw = yaw
		quad_in_base = in_base
		player.set_driving(false,yaw)
		player.position = point
		_restore_parked_quad()
		_notice("Quadriciclo estacionado.")
		save_game()
		return
	_notice("Sem espaço para descer. Estacione em área livre.")

func refuel_quad() -> void:
	if not player.driving and (not is_instance_valid(parked_quad) or player.position.distance_to(parked_quad.position)>3.0):
		_notice("Aproxime-se do quadriciclo.")
		return
	_sync_quad()
	if Quad.refuel(quad_data,bag):
		if player.driving:
			player.drive_fuel = float(quad_data.fuel)
		_notice("Combustível: %d%%" % int(quad_data.fuel))
		save_game()
	else:
		_notice("Tanque cheio ou sem combustível na mochila.")

func _bench_available() -> bool:
	return is_instance_valid(player) and not player.driving and not station("workbench").is_empty()

func _refresh_inventory() -> void:
	inventory_panel.refresh(bag,wear,equipped,loaded,crossbow_loaded,gear_levels,_bench_available())

func maintain_equipment(upgrading: bool) -> void:
	if not _bench_available():
		_notice("Aproxime-se de uma bancada na base.")
		return
	if attack_time>0.0 or gather_time>0.0 or reload_left>0.0:
		_notice("Termine a ação atual.")
		return
	var item = equipped
	var result = Equipment.upgrade(item,bag,wear,gear_levels) if upgrading else Equipment.repair(item,bag,wear,gear_levels)
	match result:
		"ok":
			_notice(Equipment.NAMES[item]+(" melhorado para nível 2." if upgrading else " reparado."))
			save_game()
		"full":
			_notice("Equipamento em perfeito estado.")
		"max":
			_notice("Equipamento já está no nível máximo.")
		"missing":
			_notice("Materiais insuficientes.")
		_:
			_notice("Equipe o machado ou a picareta.")
	_refresh_inventory()

func _make_feeder_panel(root: Control) -> void:
	feeder_panel = PanelContainer.new()
	root.add_child(feeder_panel)
	feeder_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	feeder_panel.offset_left = -360
	feeder_panel.offset_right = -20
	feeder_panel.offset_top = 16
	var margin = MarginContainer.new()
	for edge in ["top","bottom","left","right"]:
		margin.add_theme_constant_override("margin_"+edge,12)
	feeder_panel.add_child(margin)
	var layout = VBoxContainer.new()
	margin.add_child(layout)
	var title = _label(layout,22)
	title.text = "COMEDOURO"
	feeder_status = _label(layout,15)
	var description = _label(layout,13)
	description.text = "Galinhas: frutos | Coelhos/vacas: cenouras\nPorcos: batatas | Cães: carne assada"
	_button(layout,"Guardar 5 frutos",_transfer_feed.bind("berries",true))
	_button(layout,"Guardar 5 cenouras",_transfer_feed.bind("carrot",true))
	_button(layout,"Guardar 5 carnes assadas",_transfer_feed.bind("cooked_meat",true))
	_button(layout,"Retirar 5 carnes assadas",_transfer_feed.bind("cooked_meat",false))
	_button(layout,"Guardar 5 batatas",_transfer_feed.bind("potato",true))
	_button(layout,"Retirar 5 batatas",_transfer_feed.bind("potato",false))
	_button(layout,"Retirar 5 frutos",_transfer_feed.bind("berries",false))
	_button(layout,"Retirar 5 cenouras",_transfer_feed.bind("carrot",false))
	_button(layout,"Definir lar do animal próximo",_assign_animal_home)
	_button(layout,"Fechar",toggle_feeder)
	feeder_panel.visible = false

func _accessible_feeder() -> Dictionary:
	if not in_base or not is_instance_valid(building) or player.driving:
		return {}
	var record = station("feeder")
	if record.is_empty():
		return {}
	var point = building.position_of(record)+Vector3.UP*0.8
	var query = PhysicsRayQueryParameters3D.create(player.global_position+Vector3.UP*0.85,point,1)
	if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		return {}
	return record

func toggle_feeder() -> void:
	if not is_instance_valid(feeder_panel):
		return
	if feeder_panel.visible:
		feeder_panel.visible = false
		return
	if _accessible_feeder().is_empty():
		_notice("Aproxime-se de um comedouro acessível.")
		return
	inventory_panel.visible = false
	audio_panel.visible = false
	trough_panel.visible = false
	feeder_panel.visible = true
	_refresh_feeder_panel()

func _refresh_feeder_panel() -> void:
	if not is_instance_valid(feeder_panel) or not feeder_panel.visible:
		return
	var record = _accessible_feeder()
	if record.is_empty():
		feeder_panel.visible = false
		return
	var stock = record.get("feed",{})
	feeder_status.text = "Estoque: %d/%d\nFrutos: %d | Cenouras: %d | Batatas: %d\nCarne assada: %d | Mochila: %d carnes" % [Herd.feeder_total(stock),Herd.FEEDER_CAPACITY,int(stock.get("berries",0)),int(stock.get("carrot",0)),int(stock.get("potato",0)),int(stock.get("cooked_meat",0)),bag.cooked_meat]

func _transfer_feed(food: String,deposit: bool) -> void:
	var record = _accessible_feeder()
	if record.is_empty():
		_notice("Comedouro fora do alcance.")
		return
	var amount = Herd.transfer_feed(record,bag,food,deposit)
	if amount>0:
		building.update_feeder(record)
		_notice(("%d guardados: " if deposit else "%d retirados: ") % amount+Farm.NAMES[food])
		save_game()
	else:
		_notice("Sem alimento disponível ou comedouro cheio.")
	_refresh_feeder_panel()

func _assign_animal_home() -> void:
	var record = _accessible_feeder()
	if record.is_empty():
		return
	var point = building.position_of(record)
	var best: Node3D = null
	var distance = 4.0
	for animal in get_tree().get_nodes_in_group("animals"):
		if not animal.domestic or animal.is_queued_for_deletion() or animal.fleeing or (animal.record.kind=="dog" and animal.record.get("following",false)):
			continue
		var d = animal.global_position.distance_to(player.global_position)
		if d<distance and animal.global_position.distance_to(point)<=Herd.FEEDER_RANGE and _animal_reachable(animal):
			best = animal
			distance = d
	if best==null:
		_notice("Aproxime um animal doméstico do comedouro.")
		return
	# The home is the animal's current reachable position, not a teleport.
	best.home = best.position
	best.record["x"] = best.position.x
	best.record["z"] = best.position.z
	_notice("Novo lar: "+Herd.LABELS[best.record.kind]+".")
	save_game()

func _update_feeders() -> void:
	if not is_instance_valid(building):
		return
	var feeders: Array = []
	for record in building.records:
		if record.kind=="feeder":
			feeders.append(record)
			building.update_feeder(record)
	if feeders.is_empty():
		return
	var fed = false
	for animal in get_tree().get_nodes_in_group("animals"):
		if not animal.domestic or animal.is_queued_for_deletion() or animal.fleeing or float(animal.record.fed_until)>elapsed:
			continue
		var nearest: Dictionary = {}
		var best = Herd.FEEDER_RANGE
		var food = Herd.food_for(str(animal.record.kind))
		for record in feeders:
			if int(record.get("feed",{}).get(food,0))<=0:
				continue
			var point = building.position_of(record)
			var distance = animal.global_position.distance_to(point)
			if distance>=best:
				continue
			var query = PhysicsRayQueryParameters3D.create(animal.global_position+Vector3.UP*0.45,point+Vector3.UP*0.8,1)
			if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
				continue
			nearest = record
			best = distance
		if not nearest.is_empty() and Herd.feed_at_feeder(animal.record,nearest,elapsed):
			building.update_feeder(nearest)
			fed = true
	if fed:
		save_game()

func _make_trough_panel(root: Control) -> void:
	trough_panel = PanelContainer.new()
	root.add_child(trough_panel)
	trough_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	trough_panel.offset_left = -340
	trough_panel.offset_right = -20
	trough_panel.offset_top = 16
	var margin = MarginContainer.new()
	for edge in ["top","bottom","left","right"]:
		margin.add_theme_constant_override("margin_"+edge,12)
	trough_panel.add_child(margin)
	var layout = VBoxContainer.new()
	margin.add_child(layout)
	var title = _label(layout,22)
	title.text = "BEBEDOURO"
	trough_status = _label(layout,15)
	var description = _label(layout,13)
	description.text = "Animais bebem automaticamente.\nA chuva repõe a reserva."
	_button(layout,"Guardar até 4 águas",_transfer_trough.bind(true))
	_button(layout,"Retirar até 4 águas",_transfer_trough.bind(false))
	_button(layout,"Fechar",toggle_trough)
	trough_panel.visible = false

func _accessible_trough() -> Dictionary:
	if not in_base or not is_instance_valid(building) or player.driving:
		return {}
	var record = station("trough")
	if record.is_empty():
		return {}
	var point = building.position_of(record)+Vector3.UP*0.8
	var query = PhysicsRayQueryParameters3D.create(player.global_position+Vector3.UP*0.85,point,1)
	return record if get_world_3d().direct_space_state.intersect_ray(query).is_empty() else {}

func toggle_trough() -> void:
	if trough_panel.visible:
		trough_panel.visible = false
		return
	if _accessible_trough().is_empty():
		_notice("Aproxime-se de um bebedouro acessível.")
		return
	inventory_panel.visible = false
	audio_panel.visible = false
	feeder_panel.visible = false
	trough_panel.visible = true
	_refresh_trough_panel()

func _refresh_trough_panel() -> void:
	if not is_instance_valid(trough_panel) or not trough_panel.visible:
		return
	var record = _accessible_trough()
	if record.is_empty():
		trough_panel.visible = false
		return
	trough_status.text = "Água: %d/%d\nMochila: %d\nChuva: %s" % [Herd.water_stock(record),Herd.WATER_CAPACITY,bag.water,"Sim" if weather.rain>0.01 else "Não"]

func _transfer_trough(deposit: bool) -> void:
	var record = _accessible_trough()
	if record.is_empty():
		return
	var amount = Herd.transfer_water(record,bag,deposit)
	if amount>0:
		building.update_trough(record)
		save_game()
		_notice("%d águas transferidas." % amount)
	else:
		_notice("Sem água disponível ou bebedouro cheio.")
	_refresh_trough_panel()

func _update_troughs(seconds: float) -> void:
	if not is_instance_valid(building):
		return
	var troughs: Array = []
	var changed = false
	for record in building.records:
		if record.kind=="trough":
			troughs.append(record)
			if Herd.collect_rain(record,weather.rain,seconds)>0:
				changed = true
			building.update_trough(record)
	if troughs.is_empty():
		return
	for animal in get_tree().get_nodes_in_group("animals"):
		if not animal.domestic or animal.is_queued_for_deletion() or animal.fleeing or float(animal.record.get("water_until",0.0))>elapsed:
			continue
		var nearest: Dictionary = {}
		var best = Herd.FEEDER_RANGE
		for record in troughs:
			if Herd.water_stock(record)<=0:
				continue
			var point = building.position_of(record)
			var distance = animal.global_position.distance_to(point)
			if distance>=best:
				continue
			var query = PhysicsRayQueryParameters3D.create(animal.global_position+Vector3.UP*0.45,point+Vector3.UP*0.8,1)
			if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
				continue
			nearest = record
			best = distance
		if not nearest.is_empty() and Herd.drink_at_trough(animal.record,nearest,elapsed):
			building.update_trough(nearest)
			changed = true
	if changed:
		save_game()

func _companion_actor() -> Node3D:
	for animal in get_tree().get_nodes_in_group("animals"):
		if animal.domestic and animal.record.kind=="dog" and not animal.is_queued_for_deletion():
			return animal
	return null

func _ensure_companion() -> void:
	var pet = Herd.companion(herd)
	if pet.is_empty() or not bool(pet.get("following",false)) or is_instance_valid(_companion_actor()):
		return
	var point = Vector3(0,zone.height_at(0,2.2)+0.1,2.2)
	_spawn_animal(pet,true,point)

func toggle_companion() -> void:
	if player.driving:
		_notice("Desça do quadriciclo primeiro.")
		return
	var pet = Herd.companion(herd)
	if pet.is_empty():
		_notice("Procure um cachorro durante as expedições.")
		return
	if not in_base:
		_notice("A ordem de guarda só pode ser definida na base.")
		return
	var actor = _companion_actor()
	if not is_instance_valid(actor) or player.position.distance_to(actor.position)>4.0 or not _animal_reachable(actor):
		_notice("Aproxime-se do seu cachorro.")
		return
	var follow = not bool(pet.get("following",false))
	if not follow:
		pet["x"] = actor.position.x
		pet["z"] = actor.position.z
		actor.home = actor.position
	Herd.companion_mode(pet,follow)
	actor.threat = null
	_notice("O cachorro acompanha você." if follow else "O cachorro fica de guarda aqui.")
	save_game()

func _make_audio_panel(root: Control) -> void:
	audio_panel = PanelContainer.new()
	root.add_child(audio_panel)
	audio_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	audio_panel.offset_left = -330
	audio_panel.offset_right = -20
	audio_panel.offset_top = 16
	var margin = MarginContainer.new()
	for edge in ["top","bottom","left","right"]:
		margin.add_theme_constant_override("margin_"+edge,12)
	audio_panel.add_child(margin)
	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation",8)
	margin.add_child(layout)
	var title = _label(layout,22)
	title.text = "ÁUDIO"
	for entry in [["master","Volume geral"],["ambience","Ambiente"],["effects","Efeitos"]]:
		var row = HBoxContainer.new()
		layout.add_child(row)
		var name_label = _label(row,15)
		name_label.text = entry[1]
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value_label = _label(row,15)
		value_label.text = "%d%%" % roundi(float(audio_settings[entry[0]])*100.0)
		audio_value_labels[entry[0]] = value_label
		var slider = HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = float(audio_settings[entry[0]])
		layout.add_child(slider)
		slider.value_changed.connect(_audio_changed.bind(entry[0]))
	_button(layout,"Fechar",toggle_audio_options)
	audio_panel.visible = false

func _audio_changed(value: float,key: String) -> void:
	audio_settings[key] = clampf(value,0.0,1.0)
	audio_value_labels[key].text = "%d%%" % roundi(float(audio_settings[key])*100.0)
	soundscape.apply_settings(audio_settings)

func toggle_audio_options() -> void:
	if not is_instance_valid(audio_panel):
		return
	audio_panel.visible = not audio_panel.visible
	if audio_panel.visible:
		inventory_panel.visible = false
		feeder_panel.visible = false
		trough_panel.visible = false
	else:
		save_game()
