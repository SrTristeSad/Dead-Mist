extends RefCounted

const ITEMS = ["hands","axe","pickaxe","spear","bow","crossbow","pistol"]
const NAMES = {"hands":"Mãos","axe":"Machado","pickaxe":"Picareta","spear":"Lança","pistol":"Pistola","ammo":"Munição","bow":"Arco","crossbow":"Besta","arrow":"Flechas","bolt":"Virotes"}
const DURABILITY = {"axe":40,"pickaxe":40,"spear":35,"bow":45,"crossbow":65}
const DAMAGE = {"hands":1,"axe":2,"pickaxe":2,"spear":2,"pistol":3,"bow":2,"crossbow":3}
const RANGE = {"hands":1.8,"axe":2.1,"pickaxe":2.1,"spear":2.8,"pistol":15.0,"bow":12.0,"crossbow":16.0}
const COOLDOWN = {"hands":0.48,"axe":0.65,"pickaxe":0.75,"spear":0.55,"pistol":0.65,"bow":0.95,"crossbow":1.1}
const MAGAZINE = 6
const GATHER_TOOLS = ["axe","pickaxe"]
const UPGRADE_COST = {"wood":2,"iron":3}
const REPAIR_COST = {"wood":1,"iron":1}

static func available(item: String,bag: Dictionary) -> bool:
	return item=="hands" or (item in ITEMS and int(bag.get(item,0))>0)

static func next_item(current: String,bag: Dictionary) -> String:
	var index = ITEMS.find(current)
	for i in range(1,ITEMS.size()+1):
		var candidate = ITEMS[(index+i)%ITEMS.size()]
		if available(candidate,bag):
			return candidate
	return "hands"

static func restore_wear(bag: Dictionary,stored: Dictionary,levels: Dictionary = {}) -> Dictionary:
	var result = {}
	for item in DURABILITY:
		var maximum = max_wear(item,levels)
		result[item] = clampi(int(stored.get(item,maximum)),1,maximum) if available(item,bag) else 0
	return result

static func use_tool(item: String,bag: Dictionary,wear: Dictionary,levels: Dictionary = {}) -> bool:
	if not DURABILITY.has(item) or not available(item,bag):
		return false
	wear[item] = maxi(0,int(wear.get(item,max_wear(item,levels)))-1)
	if int(wear[item])==0:
		bag[item] = 0
		levels.erase(item)
		return true
	return false

static func reload_amount(loaded: int, reserve: int) -> int:
	return mini(maxi(0,MAGAZINE-loaded),maxi(0,reserve))

static func damage(item: String) -> int:
	return int(DAMAGE.get(item,1))

static func reach(item: String) -> float:
	return float(RANGE.get(item,1.8))

static func cooldown(item: String) -> float:
	return float(COOLDOWN.get(item,0.48))

static func level(item: String,levels: Dictionary) -> int:
	return clampi(int(levels.get(item,1)),1,2) if item in GATHER_TOOLS else 1

static func max_wear(item: String,levels: Dictionary) -> int:
	var base = int(DURABILITY.get(item,0))
	return base if level(item,levels)==1 else ceili(base*1.5)

static func restore_levels(bag: Dictionary,stored: Dictionary) -> Dictionary:
	var result = {}
	for item in GATHER_TOOLS:
		if available(item,bag):
			result[item] = level(item,stored)
	return result

static func can_pay(bag: Dictionary,cost: Dictionary) -> bool:
	for material in cost:
		if int(bag.get(material,0))<int(cost[material]):
			return false
	return true

static func _pay(bag: Dictionary,cost: Dictionary) -> void:
	for material in cost:
		bag[material] = int(bag[material])-int(cost[material])

static func repair(item: String,bag: Dictionary,wear: Dictionary,levels: Dictionary) -> String:
	if not item in GATHER_TOOLS or not available(item,bag):
		return "invalid"
	var maximum = max_wear(item,levels)
	if int(wear.get(item,maximum))>=maximum:
		return "full"
	if not can_pay(bag,REPAIR_COST):
		return "missing"
	_pay(bag,REPAIR_COST)
	wear[item] = mini(maximum,int(wear.get(item,maximum))+ceili(maximum*0.5))
	return "ok"

static func upgrade(item: String,bag: Dictionary,wear: Dictionary,levels: Dictionary) -> String:
	if not item in GATHER_TOOLS or not available(item,bag):
		return "invalid"
	if level(item,levels)>=2:
		return "max"
	if not can_pay(bag,UPGRADE_COST):
		return "missing"
	var old_maximum = max_wear(item,levels)
	var old_wear = clampi(int(wear.get(item,old_maximum)),1,old_maximum)
	_pay(bag,UPGRADE_COST)
	levels[item] = 2
	var maximum = max_wear(item,levels)
	wear[item] = mini(maximum,old_wear+maximum-old_maximum)
	return "ok"
