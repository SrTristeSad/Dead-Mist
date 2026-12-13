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
	# Construction cost, occupancy and persistence.
	game.bag["wood"] = 30
	game.bag["stone"] = 10
	game.bag["iron"] = 10
	game.craft("axe")
	if game.bag["axe"]!=1 or game.bag["wood"]!=27:
		failures.append("Crafting cost")
	game.craft("axe")
	if game.bag["wood"]!=27:
		failures.append("Duplicate craft")
	game.player.position = Vector3(0,0.1,5.9)
	game.player.visual.rotation.y = PI
	game.zone.records.clear()
	game.building.mode = true
	game.building.selection = 0
	if not game.building.place(game.player,[],[],game.bag):
		failures.append("Build floor")
	elif game.building.place(game.player,[],[],game.bag):
		failures.append("Duplicate floor")
	game.building.selection = 1
	game.building.facing = 2
	if not game.building.place(game.player,[],[],game.bag):
		failures.append("Build wall")
	game.building.selection = 2
	game.building.facing = 1
	if not game.building.place(game.player,[],[],game.bag):
		failures.append("Build door")
	var built = game.building.records.size()
	game._enter_zone(false)
	game._enter_zone(true)
	if game.building.records.size()!=built or built!=3:
		failures.append("Construction persistence")
	# Farm timing, irrigation, station storage and cooking.
	var Farm = load("res://scripts/farm.gd")
	var crop = {"kind":"carrot","planted":0.0,"watered":true,"water_time":20.0}
	if Farm.stage(crop,60.0)!=2 or Farm.stage(crop,65.0)!=3:
		failures.append("Crop growth/irrigation")
	var items = {}
	var supply = {"wood":65,"potato":2,"cooked_potato":0}
	if Farm.transfer(items,supply,"wood",true,70)!=60 or supply.wood!=5:
		failures.append("Chest capacity")
	if Farm.transfer(items,supply,"wood",false,5)!=5 or items.wood!=55 or supply.wood!=10:
		failures.append("Chest withdrawal")
	var fire = {"kind":"campfire"}
	if Farm.cook(fire,supply,10.0)!="started" or supply.wood!=9 or supply.potato!=1:
		failures.append("Cooking cost")
	if Farm.cook(fire,supply,21.0)!="waiting" or Farm.cook(fire,supply,22.0)!="collected" or supply.cooked_potato!=1:
		failures.append("Cooking finish")
	game.zone.records.clear()
	game.player.position = Vector3(0,0.1,5.9)
	game.player.visual.rotation.y = PI
	game.bag["wood"] = 30
	game.bag["stone"] = 10
	game.bag["iron"] = 10
	game.building.selection = 3
	if not game.building.place(game.player,[],[],game.bag):
		failures.append("Build campfire")
	game.player.position = Vector3(6,0.1,5.9)
	game.building.selection = 4
	if not game.building.place(game.player,[],[],game.bag):
		failures.append("Build chest")
	else:
		var chest = game.building.records.back()
		chest["items"] = {"wood":7}
	game._enter_zone(false)
	game._enter_zone(true)
	var found_chest = false
	for structure in game.building.records:
		if structure.kind=="chest":
			found_chest = int(structure.get("items",{}).get("wood",0))==7
	if not found_chest:
		failures.append("Chest persistence")
	# Animal feed, eggs, reproduction, and new cooking recipes.
	var Herd = load("res://scripts/husbandry.gd")
	var hen = Herd.make("chicken",true,0.0)
	var rooster = Herd.make("chicken",false,0.0)
	hen.x = 8.0
	hen.z = 8.0
	rooster.x = 10.0
	rooster.z = 8.0
	var flock = [hen,rooster]
	var feed_bag = {"berries":2}
	if not Herd.feed(hen,feed_bag,0.0) or Herd.feed(hen,feed_bag,1.0) or not Herd.feed(rooster,feed_bag,0.0):
		failures.append("Animal feeding")
	var random = RandomNumberGenerator.new()
	random.seed = 42
	Herd.tick(flock,45.0,random)
	if hen.eggs!=1 or feed_bag.berries!=0:
		failures.append("Egg production")
	if Herd.tick(flock,120.0,random)!=1 or flock.size()!=3 or float(flock[2].adult_at)!=210.0:
		failures.append("Animal reproduction")
	if Herd.tick(flock,121.0,random)!=0:
		failures.append("Breeding cooldown")
	Herd.tick(flock,400.0,random)
	if hen.eggs!=4 or flock.size()!=3:
		failures.append("Animal feed duration")
	var cooking_bag = {"raw_meat":1,"wood":1}
	var meat_fire = {"kind":"campfire"}
	if Farm.cook(meat_fire,cooking_bag,0.0,"raw_meat")!="started" or Farm.cook(meat_fire,cooking_bag,12.0,"egg")!="collected" or cooking_bag.get("cooked_meat",0)!=1:
		failures.append("Meat recipe persistence")
	game.herd.append(Herd.make("rabbit",true,game.elapsed))
	game._enter_zone(false)
	game._enter_zone(true)
	if game.herd.size()!=1 or not game.herd[0].has("x"):
		failures.append("Domestic animal arrival")
	var domestic_count = 0
	for animal in get_nodes_in_group("animals"):
		if animal.domestic:
			domestic_count += 1
	if domestic_count!=1:
		failures.append("Domestic animal spawn")
	# Fences do not need floors and gates persist with their open state.
	game.zone.records.clear()
	game.bag["wood"] = 30
	game.bag["iron"] = 10
	game.player.position = Vector3(15,0.1,5.9)
	game.player.visual.rotation.y = PI
	game.building.selection = 5
	game.building.facing = 2
	if not game.building.place(game.player,[],[],game.bag):
		failures.append("Fence without floor")
	game.player.position = Vector3(18,0.1,5.9)
	game.building.selection = 6
	if not game.building.place(game.player,[],[],game.bag):
		failures.append("Gate without floor")
	else:
		var gate = game.building.records.back()
		game.player.position = game.building.position_of(gate)+Vector3(0,0.1,-2.5)
		if not game.building.toggle_door(game.player,[]) or not gate.open:
			failures.append("Gate opens")
		game._enter_zone(false)
		game._enter_zone(true)
		var found_open = false
		for record in game.building.records:
			if record.kind=="gate" and record.open:
				found_open = true
		if not found_open:
			failures.append("Gate persistence")
	# Equipment state, durability and ammunition.
	var Equip = load("res://scripts/equipment.gd")
	var gear_bag = {"axe":1,"spear":1,"ammo":4}
	var gear_wear = Equip.restore_wear(gear_bag,{"axe":1})
	if gear_wear.axe!=1 or gear_wear.spear!=35:
		failures.append("Equipment migration")
	if Equip.next_item("hands",gear_bag)!="axe" or Equip.next_item("axe",gear_bag)!="spear":
		failures.append("Equipment cycling")
	if not Equip.use_tool("axe",gear_bag,gear_wear) or gear_bag.axe!=0 or gear_wear.axe!=0:
		failures.append("Tool breaks")
	if Equip.reload_amount(4,9)!=2 or Equip.reload_amount(0,3)!=3:
		failures.append("Reload capacity")
	game.bag["spear"] = 1
	game.wear["spear"] = 35
	game.equip_item("spear")
	if game.equipped!="spear" or game.player.hand_item.get_child_count()==0:
		failures.append("Visible equipment")
	game.toggle_inventory()
	if not game.inventory_panel.visible:
		failures.append("Inventory panel")
	game.toggle_inventory()
	# Selection hitbox exists even on non-solid plants.
	var ResourceNode = load("res://scripts/resource.gd")
	var pickable = ResourceNode.new()
	pickable.record = {"kind":"berries","x":0,"z":0}
	game.zone.add_child(pickable)
	pickable.refresh(game.elapsed)
	await process_frame
	if pickable.picker.shape==null or not pickable.picker.get_parent().is_in_group("resource_picker"):
		failures.append("Resource click hitbox")
	pickable.queue_free()
	# Terrain sample agrees across same-seed regions and keeps base center flat.
	if absf(game.zone.height_at(0,0))>0.01 or absf(game.zone.height_at(18,9))>0.01:
		failures.append("Flat permanent base")
	# Deterministic global weather and smooth transitions.
	var WeatherScript = load("res://scripts/weather.gd")
	var initial_weather = WeatherScript.sample(123,0.0)
	if initial_weather.state!=0 or initial_weather.rain!=0.0:
		failures.append("Initial clear weather")
	if WeatherScript.sample(123,250.0)!=WeatherScript.sample(123,250.0):
		failures.append("Weather determinism")
	for slot in range(1,20):
		var before = WeatherScript.sample(123,slot*100.0-0.001)
		var after = WeatherScript.sample(123,slot*100.0)
		if absf(before.rain-after.rain)>0.01 or absf(before.cover-after.cover)>0.01:
			failures.append("Weather transition discontinuity")
	if game.weather.region!=game.zone:
		failures.append("Weather bound to region")
	# World clock, day/night lighting and new light construction.
	var Atmos = load("res://scripts/atmosphere.gd")
	if absf(Atmos.hour_at(0.0)-8.0)>0.01 or absf(Atmos.hour_at(720.0)-8.0)>0.01 or Atmos.day_at(720.0)!=2:
		failures.append("World clock")
	if Atmos.light_at(12.0)<0.99 or Atmos.light_at(0.0)>0.01:
		failures.append("Day/night lighting")
	game.zone.records.clear()
	game.bag["wood"] = 30
	game.bag["stone"] = 10
	game.player.position = Vector3(-18,0.1,5.9)
	game.player.visual.rotation.y = PI
	game.building.selection = 7
	if not game.building.place(game.player,[],[],game.bag):
		failures.append("Torch placement")
	else:
		var torch = game.building.records.back()
		var torch_node = game.building.nodes[game.building.key_of(torch)]
		if torch_node.get_node_or_null("Flame/TorchLight")==null or game.bag.wood!=28 or game.bag.stone!=9:
			failures.append("Torch light/cost")
		game._enter_zone(false)
		game._enter_zone(true)
		var found_torch = false
		for record in game.building.records:
			if record.kind=="torch":
				found_torch = true
		if not found_torch:
			failures.append("Torch persistence")
	if game.zone.fog_layers.size()!=5:
		failures.append("Layered fog")
	# Defense resistance, repair and persistence.
	var fence = {}
	for record in game.building.records:
		if record.kind=="fence":
			fence = record
			break
	if fence.is_empty():
		failures.append("Fence resistance test fixture")
	else:
		var key = game.building.key_of(fence)
		if fence.hp!=45 or not game.building.damage_defense(key,30) or fence.hp!=15:
			failures.append("Defense damage")
		game.player.position = game.building.position_of(fence)+Vector3(0,0.1,2.5)
		game.bag.wood = 2
		if not game.building.repair_defense(key,game.player,game.bag) or fence.hp!=40 or game.bag.wood!=1:
			failures.append("Defense repair")
		game._enter_zone(false)
		game._enter_zone(true)
		var saved_fence = game.building.defense_record(key)
		if saved_fence.is_empty() or saved_fence.hp!=40:
			failures.append("Defense damage persistence")
		if not game.building.damage_defense(key,45) or game.building.nodes.has(key) or not game.building.defense_record(key).is_empty():
			failures.append("Destroyed defense removed")
	var domestic_animal: Node3D = null
	for animal in get_nodes_in_group("animals"):
		if animal.domestic:
			domestic_animal = animal
			break
	if domestic_animal!=null:
		var herd_before = game.herd.size()
		domestic_animal.hit(99)
		if game.herd.size()!=herd_before-1:
			failures.append("Domestic death persistence")
	# Quad ownership, fuel, movement state and parking persistence.
	var QuadScript = load("res://scripts/quad.gd")
	var quad_data = QuadScript.normalize({"owned":true,"fuel":90.0,"x":99,"z":99})
	var fuel_bag = {"fuel":2}
	if quad_data.x!=3.2 or not QuadScript.refuel(quad_data,fuel_bag) or quad_data.fuel!=100.0 or fuel_bag.fuel!=1:
		failures.append("Quad fuel and save validation")
	QuadScript.consume(quad_data,100.0)
	if absf(quad_data.fuel-82.0)>0.01:
		failures.append("Quad consumption")
	game.quad_data = quad_data
	game.quad_in_base = true
	game._restore_parked_quad()
	if not is_instance_valid(game.parked_quad) or not game.parked_quad.is_in_group("quad_parked"):
		failures.append("Quad parked model")
	game.player.set_driving(true,0.0)
	if not game.player.driving or not is_instance_valid(game.player.bike_visual) or game.player.visual.visible:
		failures.append("Quad mount visual")
	game.player.set_driving(false,0.0)
	game._enter_zone(false)
	game._enter_zone(true)
	if not is_instance_valid(game.parked_quad) or not game.quad_data.owned:
		failures.append("Quad base persistence")
	# Archery ammo, crafting and equipped model availability.
	var ArcheryScript = load("res://scripts/archery.gd")
	var archery_bag = {"wood":2,"stone":1,"iron":1,"arrow":0,"bolt":0}
	if not ArcheryScript.craft_ammo("arrow",archery_bag) or archery_bag.arrow!=5 or archery_bag.wood!=1:
		failures.append("Arrow crafting")
	if not ArcheryScript.craft_ammo("bolt",archery_bag) or archery_bag.bolt!=5 or archery_bag.wood!=0:
		failures.append("Bolt crafting")
	if ArcheryScript.craft_ammo("arrow",archery_bag) or not ArcheryScript.take_ammo("bow",archery_bag,0) or archery_bag.arrow!=4:
		failures.append("Archery ammo validation")
	if ArcheryScript.take_ammo("crossbow",archery_bag,0) or not ArcheryScript.take_ammo("crossbow",archery_bag,1):
		failures.append("Crossbow requires loaded bolt")
	game.bag.wood = 20
	game.bag.stone = 10
	game.bag.iron = 10
	game.craft("bow")
	if game.bag.bow!=1 or game.equipped!="bow" or game.player.hand_item.get_child_count()==0:
		failures.append("Bow equipment")
	game.craft("crossbow")
	game.bag.bolt = 2
	game.attack_time = 0.0
	game.gather_time = 0.0
	game.reload_weapon()
	if game.bag.crossbow!=1 or game.equipped!="crossbow" or game.reload_left<=0.0:
		failures.append("Crossbow crafting/reload")
	game.equip_item("hands")
	if game.reload_left!=0.0:
		failures.append("Cancel crossbow reload")
	# Gathering tool maintenance and old save migration.
	var Gear = load("res://scripts/equipment.gd")
	var supplies = {"axe":1,"wood":8,"iron":8}
	var levels = {}
	var condition = {"axe":10}
	if Gear.upgrade("axe",supplies,condition,levels)!="ok" or levels.axe!=2 or condition.axe!=30 or supplies.wood!=6 or supplies.iron!=5:
		failures.append("Tool upgrade")
	if Gear.max_wear("axe",levels)!=60:
		failures.append("Upgraded durability")
	if Gear.repair("axe",supplies,condition,levels)!="ok" or condition.axe!=60 or supplies.wood!=5 or supplies.iron!=4:
		failures.append("Tool repair")
	if Gear.upgrade("axe",supplies,condition,levels)!="max" or Gear.repair("axe",supplies,condition,levels)!="full" or supplies.wood!=5:
		failures.append("Maintenance duplicate charge")
	if Gear.restore_wear(supplies,condition,Gear.restore_levels(supplies,levels)).axe!=60:
		failures.append("Tool level save migration")
	condition.axe = 1
	if not Gear.use_tool("axe",supplies,condition,levels) or levels.has("axe"):
		failures.append("Broken upgrade reset")
	game.zone.records.clear()
	game.bag.wood = 20
	game.bag.iron = 10
	game.player.position = Vector3(-15,0.1,5.9)
	game.player.visual.rotation.y = PI
	game.building.selection = 8
	if not game.building.place(game.player,[],[],game.bag):
		failures.append("Workbench placement")
	else:
		var bench = game.building.records.back()
		game.player.position = game.building.position_of(bench)+Vector3(0,0.1,2.5)
		if not game._bench_available() or game.bag.wood!=12 or game.bag.iron!=7:
			failures.append("Workbench accessibility/cost")
		game.bag.axe = 1
		game.wear.axe = 40
		game.equip_item("axe")
		game.attack_time = 0.0
		game.gather_time = 0.0
		game.reload_left = 0.0
		game.maintain_equipment(true)
		if game.gear_levels.get("axe",1)!=2:
			failures.append("Workbench upgrade action")
		game._enter_zone(false)
		game._enter_zone(true)
		if game.gear_levels.get("axe",1)!=2:
			failures.append("Tool level region persistence")
		var has_bench = false
		for structure in game.building.records:
			if structure.kind=="workbench":
				has_bench = true
		if not has_bench:
			failures.append("Workbench persistence")
	# Feed storage, animal-specific food, expiration and capacity.
	var Feed = load("res://scripts/husbandry.gd")
	var feeder = {"kind":"feeder"}
	var feeder_test_bag = {"berries":30,"carrot":10}
	if Feed.transfer_feed(feeder,feeder_test_bag,"berries",true,18)!=18 or Feed.transfer_feed(feeder,feeder_test_bag,"carrot",true,5)!=2:
		failures.append("Feeder capacity")
	var fed_hen = Feed.make("chicken",true,0.0)
	var fed_rabbit = Feed.make("rabbit",true,0.0)
	if not Feed.feed_at_feeder(fed_hen,feeder,0.0) or feeder.feed.berries!=17 or not Feed.feed_at_feeder(fed_rabbit,feeder,0.0) or feeder.feed.carrot!=1:
		failures.append("Species feed")
	if Feed.feed_at_feeder(fed_hen,feeder,1.0) or Feed.transfer_feed(feeder,feeder_test_bag,"carrot",false,5)!=1:
		failures.append("Feeder duplicate consumption")
	if Feed.feed_at_feeder(fed_rabbit,feeder,180.0) or not Feed.feed_at_feeder(fed_hen,feeder,180.0):
		failures.append("Feeder expiration")
	game.zone.records.clear()
	game.bag.wood = 20
	game.bag.stone = 10
	game.player.position = Vector3(-21,0.1,-5.9)
	game.player.visual.rotation.y = 0.0
	game.building.selection = 9
	if not game.building.place(game.player,[],[],game.bag):
		failures.append("Feeder placement")
	else:
		var built_feeder = game.building.records.back()
		if game.bag.wood!=16 or game.bag.stone!=8:
			failures.append("Feeder cost")
		game.bag.berries = 5
		Feed.transfer_feed(built_feeder,game.bag,"berries",true)
		game._enter_zone(false)
		game._enter_zone(true)
		var restored = false
		for structure in game.building.records:
			if structure.kind=="feeder" and structure.get("feed",{}).get("berries",0)==5:
				restored = true
		if not restored:
			failures.append("Feeder save persistence")
	# Water storage and rain collection are capped and do not duplicate inventory.
	var water_test = {"kind":"trough"}
	var water_bag = {"water":20}
	if Feed.transfer_water(water_test,water_bag,true,20)!=16 or water_bag.water!=4:
		failures.append("Trough capacity")
	var thirsty = Feed.make("rabbit",true,0.0)
	if not Feed.drink_at_trough(thirsty,water_test,0.0) or water_test.water!=15 or thirsty.water_until!=240.0:
		failures.append("Animal drinking")
	if Feed.drink_at_trough(thirsty,water_test,1.0):
		failures.append("Duplicate drinking")
	if Feed.collect_rain(water_test,1.0,11.0)!=0 or Feed.collect_rain(water_test,1.0,11.0)!=1 or water_test.water!=16:
		failures.append("Rain collection")
	if Feed.collect_rain(water_test,1.0,99.0)!=0 or Feed.transfer_water(water_test,water_bag,false,4)!=4 or water_bag.water!=8:
		failures.append("Trough overflow and withdrawal")
	game.zone.records.clear()
	game.bag.wood = 20
	game.bag.stone = 20
	game.player.position = Vector3(21,0.1,-5.9)
	game.player.visual.rotation.y = 0.0
	game.building.selection = 10
	if not game.building.place(game.player,[],[],game.bag):
		failures.append("Trough placement")
	else:
		var built_trough = game.building.records.back()
		if game.bag.wood!=17 or game.bag.stone!=16:
			failures.append("Trough cost")
		game.bag.water = 6
		Feed.transfer_water(built_trough,game.bag,true)
		game._enter_zone(false)
		game._enter_zone(true)
		var has_trough = false
		for structure in game.building.records:
			if structure.kind=="trough" and Feed.water_stock(structure)==4:
				has_trough = true
		if not has_trough:
			failures.append("Trough persistence")
	# New livestock species, food, hydration and milk production.
	var Livestock = load("res://scripts/husbandry.gd")
	var test_cow = Livestock.make("cow",true,0.0)
	var test_pig = Livestock.make("pig",false,0.0,true)
	var livestock_food = {"carrot":2,"potato":2}
	if test_cow.hp!=5 or test_pig.hp!=4 or test_pig.adult_at!=120.0:
		failures.append("Livestock maturity and health")
	if not Livestock.feed(test_cow,livestock_food,0.0) or not Livestock.feed(test_pig,livestock_food,0.0) or livestock_food.carrot!=1 or livestock_food.potato!=1:
		failures.append("Livestock feeding")
	var livestock_water = {"kind":"trough","water":2}
	Livestock.drink_at_trough(test_cow,livestock_water,0.0)
	Livestock.update_milk(test_cow,60.0)
	if test_cow.milk!=1:
		failures.append("Milk production")
	Livestock.update_milk(test_cow,120.0)
	if test_cow.milk!=2:
		failures.append("Milk timer")
	Livestock.update_milk(test_cow,181.0)
	if test_cow.milk!=2:
		failures.append("Milk feeding requirement")
	var livestock_feeder = {"kind":"feeder","feed":{"berries":12,"carrot":7}}
	if Livestock.transfer_feed(livestock_feeder,livestock_food,"potato",true,5)!=1 or Livestock.feeder_total(livestock_feeder.feed)!=20:
		failures.append("Potato feeder capacity")
	# Companion ownership, diet, persistence and region transfer.
	var PetRules = load("res://scripts/husbandry.gd")
	var pet_record = PetRules.make("dog",false,0.0)
	var pet_food = {"cooked_meat":2}
	if pet_record.hp!=6 or not PetRules.feed(pet_record,pet_food,0.0) or pet_food.cooked_meat!=1:
		failures.append("Companion feed and health")
	var pet_list = [pet_record]
	if not PetRules.companion_mode(pet_record,true) or not PetRules.companion(pet_list).following:
		failures.append("Companion mode")
	game.herd.append(pet_record)
	game._ensure_companion()
	var first_pet = game._companion_actor()
	if not is_instance_valid(first_pet) or not is_same(first_pet.record,pet_record):
		failures.append("Companion spawn")
	game._enter_zone(false)
	var travelling_pet = game._companion_actor()
	if not is_instance_valid(travelling_pet) or not is_same(travelling_pet.record,pet_record) or travelling_pet.position.length()>3.0:
		failures.append("Companion travel")
	game._enter_zone(true)
	var returned_pet = game._companion_actor()
	if not is_instance_valid(returned_pet):
		failures.append("Companion return")
	else:
		pet_record.x = 0.0
		pet_record.z = 2.2
		PetRules.companion_mode(pet_record,false)
		game._enter_zone(false)
		if is_instance_valid(game._companion_actor()):
			failures.append("Companion stays in base")
		game._enter_zone(true)
		if not is_instance_valid(game._companion_actor()):
			failures.append("Guard persistence")
	# Procedural audio resources, loop boundaries, settings and region reset.
	var SoundRules = load("res://scripts/soundscape.gd")
	var audio_wind_test = SoundRules.synthesize("wind")
	var audio_step_test = SoundRules.synthesize("step")
	if audio_wind_test.data.size()!=22050*4*2 or audio_wind_test.loop_mode!=AudioStreamWAV.LOOP_FORWARD or audio_wind_test.loop_end!=22050*4:
		failures.append("Ambient audio loop")
	if audio_step_test.data.size()==0 or audio_step_test.loop_mode!=AudioStreamWAV.LOOP_DISABLED:
		failures.append("Audio one shot")
	var sound_values = SoundRules.clean_settings({"master":2.0,"ambience":-1.0,"effects":0.5})
	if sound_values.master!=1.0 or sound_values.ambience!=0.0 or sound_values.effects!=0.5 or SoundRules.gain(0.0)!=-80.0:
		failures.append("Audio settings bounds")
	if game.soundscape.streams.size()!=14 or game.soundscape.voices.size()!=8:
		failures.append("Audio resource pool")
	game._audio_changed(0.25,"master")
	if game.soundscape.master!=0.25 or game.audio_settings.master!=0.25:
		failures.append("Audio volume setting")
	game.soundscape.step_distance = 1.0
	game._enter_zone(false)
	if game.soundscape.step_distance!=0.0:
		failures.append("Audio region reset")
	game._enter_zone(true)
	# Verify deterministic resource generation and valid positions.
	var ZoneScript = load("res://scripts/zone.gd")
	var a = ZoneScript.new()
	var b = ZoneScript.new()
	root.add_child(a)
	root.add_child(b)
	a.generate(12345,false)
	b.generate(12345,false)
	if a.records!=b.records or a.zombie_count!=b.zombie_count or a.ruins!=b.ruins or a.vehicles!=b.vehicles or absf(a.height_at(16,4)-b.height_at(16,4))>0.0001:
		failures.append("Deterministic zone")
	for record in a.records:
		var radius = Vector2(float(record["x"]),float(record["z"])).length()
		if radius<6.4 or radius>32.1:
			failures.append("Resource spawn safety")
			break
	# Vehicle records use safe roadside footprints and one-time loot.
	var found_vehicle = false
	for seed_value in range(1,16):
		var roadside = ZoneScript.new()
		root.add_child(roadside)
		roadside.generate(seed_value,false)
		for car in roadside.vehicles:
			found_vehicle = true
			if not roadside.records.has(car) or not car.items.has("iron") or car.looted:
				failures.append("Vehicle loot record")
			for house in roadside.ruins:
				if Vector2(float(car.x),float(car.z)).distance_to(Vector2(float(house.x),float(house.z)))<9.3:
					failures.append("Vehicle overlaps house")
		roadside.queue_free()
		if found_vehicle:
			break
	if not found_vehicle:
		failures.append("Roadside vehicles")
	# At least one generated region must have an explorable building and loot.
	var found_ruin = false
	for seed_value in range(1,16):
		var generated = ZoneScript.new()
		root.add_child(generated)
		generated.generate(seed_value,false)
		if generated.ruins.size()>0:
			found_ruin = true
			var loot_count = 0
			for record in generated.records:
				if record.kind=="loot":
					loot_count += 1
				else:
					for ruin in generated.ruins:
						if Vector2(float(record.x),float(record.z)).distance_to(Vector2(float(ruin.x),float(ruin.z)))<6.19:
							failures.append("Resource overlaps house")
			if loot_count!=generated.ruins.size():
				failures.append("House loot")
			generated.queue_free()
			break
		generated.queue_free()
	if not found_ruin:
		failures.append("Procedural ruins")
	var has_relief = false
	for x in range(-24,25,3):
		for zz in range(-24,25,3):
			if absf(a.height_at(x,zz))>0.05:
				has_relief = true
	if not has_relief or absf(a.height_at(0,0))>0.01:
		failures.append("Relief and central landing")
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
