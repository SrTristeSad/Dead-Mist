extends Node3D

const Zone = preload("res://scripts/zone.gd")
const Player = preload("res://scripts/player.gd")
const Building = preload("res://scripts/building.gd")
const RECIPES = {"axe":{"wood":3,"stone":2},"pickaxe":{"wood":3,"stone":3},"spear":{"wood":4,"iron":2}}
const TOOL_NAMES = {"axe":"Machado","pickaxe":"Picareta","spear":"Lança"}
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
var bag = {"wood":0,"stone":0,"iron":0,"seeds":3,"berries":3,"water":3,"axe":0,"pickaxe":0,"spear":0}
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
	_setup_environment()
	player = Player.new()
	player.name = "Player"
	add_child(player)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = zoom
	camera.current = true
	add_child(camera)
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
		"craft_axe":[KEY_1],"craft_pickaxe":[KEY_2],"craft_spear":[KEY_3]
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
	var world = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#82918d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d1ddce")
	env.ambient_light_energy = 0.65
	world.environment = env
	add_child(world)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-32,0)
	sun.light_color = Color("#fff1d4")
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)

func _enter_zone(base: bool) -> void:
	if is_instance_valid(zone):
		if in_base:
			base_records = zone.records.duplicate(true)
			if is_instance_valid(building):
				structures = building.records.duplicate(true)
		building = null
		remove_child(zone)
		zone.queue_free()
	in_base = base
	zone = Zone.new()
	zone.name = "Region"
	add_child(zone)
	var seed_value = base_seed if base else rng.randi_range(1,2147483646)
	zone.generate(seed_value,base,base_records if base else null)
	player.position = Vector3(0,0.1,0)
	player.reset_motion()
	zone.populate(player,elapsed,_take_damage)
	if base:
		building = Building.new()
		zone.add_child(building)
		building.restore(structures)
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
	attack_time = maxf(0.0,attack_time-delta)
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
		_enter_zone(true)
		_notice("Você caiu. De volta ao abrigo.")
	if Vector2(player.position.x,player.position.z).length() >= Zone.RADIUS:
		_enter_zone(not in_base)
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
	for tool in ["axe","pickaxe","spear"]:
		if Input.is_action_just_pressed("craft_"+tool):
			craft(tool)
	if is_instance_valid(building):
		building.update_preview(player,zone.records,get_tree().get_nodes_in_group("zombies"),bag)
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

func gather() -> void:
	var obj = _nearest("resources",3.0)
	if obj == null:
		_notice("Nenhum recurso ao alcance.")
		return
	var kind = str(obj.record["kind"])
	if kind == "tree" and obj.stage < 3:
		_notice("A árvore ainda está crescendo.")
		return
	if kind in ["tree","stone","iron"]:
		var power = 1
		if kind=="tree" and int(bag["axe"])>0:
			power = 2
		elif kind in ["stone","iron"] and int(bag["pickaxe"])>0:
			power = 2
		obj.record["hp"] = int(obj.record.get("hp",2))-power
		if int(obj.record["hp"])>0:
			_notice("Coletando... faltam %d golpes." % int(obj.record["hp"]))
			return
	if kind == "tree":
		_add_item("wood",4)
		_add_item("seeds",1)
		_notice("+4 madeira, +1 semente")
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

func attack() -> void:
	if attack_time > 0.0:
		return
	attack_time = 0.45
	var enemy = _nearest("zombies",2.4)
	if enemy == null:
		_notice("Nenhum zumbi ao alcance.")
		return
	var query = PhysicsRayQueryParameters3D.create(player.global_position+Vector3.UP,enemy.global_position+Vector3.UP,1)
	if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		_notice("Há um obstáculo entre você e o zumbi.")
		return
	if enemy.hit(2 if int(bag["spear"])>0 else 1):
		_notice("Zumbi eliminado.")
	else:
		_notice("Golpe acertou o zumbi.")

func _take_damage(amount: float) -> void:
	health = maxf(0.0,health-amount)
	_notice("Você foi atacado!")

func plant() -> void:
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
	var obj = _nearest("resources",4.0,"tree")
	if obj == null or not obj.record.has("planted") or obj.stage>=3:
		_notice("Aproxime-se de uma árvore plantada em crescimento.")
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
	_notice("Árvore regada: crescimento 18% mais rápido.")
	save_game()

func eat() -> void:
	if int(bag["berries"])>0 and hunger<99.9:
		_add_item("berries",-1)
		hunger = minf(100.0,hunger+18.0)
		_notice("Você comeu frutos.")
	else:
		_notice("Sem frutos ou você não está com fome.")

func drink() -> void:
	if int(bag["water"])>0 and thirst<99.9:
		_add_item("water",-1)
		thirst = minf(100.0,thirst+25.0)
		_notice("Você bebeu água.")
	else:
		_notice("Sem água ou você não está com sede.")

func craft(tool: String) -> void:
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
	_notice(TOOL_NAMES[tool]+" fabricado.")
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
	if not is_instance_valid(building) or not building.mode:
		return
	if building.place(player,zone.records,get_tree().get_nodes_in_group("zombies"),bag):
		_notice("Construção concluída.")
		save_game()
	else:
		_notice("Local inválido ou materiais insuficientes.")

func open_door() -> void:
	if is_instance_valid(building) and building.toggle_door(player,get_tree().get_nodes_in_group("zombies")):
		save_game()
		_notice("Porta acionada.")
	else:
		_notice("Aproxime-se de uma porta e mantenha a passagem livre.")

func save_game() -> void:
	if testing:
		return
	if in_base and is_instance_valid(zone):
		base_records = zone.records.duplicate(true)
	if in_base and is_instance_valid(building):
		structures = building.records.duplicate(true)
	var payload = {"structures":structures,"version":1,"base_seed":base_seed,"base_records":base_records,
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
	base_seed = int(data.get("base_seed",base_seed))
	base_records = data.get("base_records",null)
	var saved_structures = data.get("structures",[])
	if saved_structures is Array:
		structures = saved_structures
	elapsed = maxf(0.0,float(data.get("elapsed",0)))
	var stored = data.get("bag",{})
	if stored is Dictionary:
		for key in bag.keys():
			bag[key] = maxi(0,int(stored.get(key,bag[key])))
	health = clampf(float(data.get("health",100)),1.0,100.0)
	hunger = clampf(float(data.get("hunger",100)),0.0,100.0)
	thirst = clampf(float(data.get("thirst",100)),0.0,100.0)
	expedition = int(data.get("expedition",0))

func _resource_name(kind: String) -> String:
	return {"tree":"árvore","stone":"pedra","iron":"ferro","berries":"frutos","water":"água"}.get(kind,kind)

func _notice(text: String) -> void:
	if is_instance_valid(hud_message):
		hud_message.text = text
		message_time = 3.5

func _label(parent: Control, size: int = 16) -> Label:
	var label = Label.new()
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
	header.add_child(info)
	var title = _label(info,25)
	title.text = "DEAD MIST  /  PROTÓTIPO 0.2"
	hud_status = _label(info,18)
	hud_inventory = _label(info)
	hud_tools = _label(info)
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
	actions.columns = 3
	bottom.add_child(actions)
	_button(actions,"E • Coletar",gather)
	_button(actions,"F • Atacar",attack)
	_button(actions,"P • Plantar",plant)
	_button(actions,"R • Regar",water_tree)
	_button(actions,"Q • Comer",eat)
	_button(actions,"G • Beber",drink)
	var build_buttons = GridContainer.new()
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

func _update_hud() -> void:
	hud_status.text = "%s  |  Vida %d  Fome %d  Sede %d" % [zone.profile,int(health),int(hunger),int(thirst)]
	hud_inventory.text = "Madeira %d   Pedra %d   Ferro %d   Sementes %d   Frutos %d   Água %d" % [bag["wood"],bag["stone"],bag["iron"],bag["seeds"],bag["berries"],bag["water"]]
	hud_tools.text = "Ferramentas: Machado %d | Picareta %d | Lança %d" % [bag["axe"],bag["pickaxe"],bag["spear"]]
	if is_instance_valid(building) and building.mode:
		var kind = Building.TYPES[building.selection]
		hud_hint.text = "Construir: "+Building.NAMES[kind]+" | Custo: "+str(Building.COSTS[kind])+" | "+("Livre" if building.allowed else "Bloqueado")
		return
	var resource = _nearest("resources",3.0)
	if resource != null:
		hud_hint.text = "Perto: "+_resource_name(str(resource.record["kind"]))
	else:
		hud_hint.text = "Névoa → "+("nova expedição" if in_base else "abrigo")+"  |  WASD / setas • roda: zoom"

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
