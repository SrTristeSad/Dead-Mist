extends RefCounted

const ITEMS = ["hands","axe","pickaxe","spear","bow","crossbow","pistol"]
const NAMES = {"hands":"Mãos","axe":"Machado","pickaxe":"Picareta","spear":"Lança","pistol":"Pistola","ammo":"Munição","bow":"Arco","crossbow":"Besta","arrow":"Flechas","bolt":"Virotes"}
const DURABILITY = {"axe":40,"pickaxe":40,"spear":35,"bow":45,"crossbow":65}
const DAMAGE = {"hands":1,"axe":2,"pickaxe":2,"spear":2,"pistol":3,"bow":2,"crossbow":3}
const RANGE = {"hands":1.8,"axe":2.1,"pickaxe":2.1,"spear":2.8,"pistol":15.0,"bow":12.0,"crossbow":16.0}
const COOLDOWN = {"hands":0.48,"axe":0.65,"pickaxe":0.75,"spear":0.55,"pistol":0.65,"bow":0.95,"crossbow":1.1}
const MAGAZINE = 6

static func available(item: String,bag: Dictionary) -> bool:
	return item=="hands" or (item in ITEMS and int(bag.get(item,0))>0)

static func next_item(current: String,bag: Dictionary) -> String:
	var index = ITEMS.find(current)
	for i in range(1,ITEMS.size()+1):
		var candidate = ITEMS[(index+i)%ITEMS.size()]
		if available(candidate,bag):
			return candidate
	return "hands"

static func restore_wear(bag: Dictionary,stored: Dictionary) -> Dictionary:
	var result = {}
	for item in DURABILITY:
		result[item] = clampi(int(stored.get(item,DURABILITY[item])),1,int(DURABILITY[item])) if available(item,bag) else 0
	return result

static func use_tool(item: String,bag: Dictionary,wear: Dictionary) -> bool:
	if not DURABILITY.has(item) or not available(item,bag):
		return false
	wear[item] = maxi(0,int(wear.get(item,DURABILITY[item]))-1)
	if int(wear[item])==0:
		bag[item] = 0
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
