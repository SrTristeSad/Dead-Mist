extends RefCounted

const CROPS = ["carrot","potato"]
const GROWTH = {"carrot":70.0,"potato":90.0,"tree":100.0}
const SEED = {"carrot":"carrot_seed","potato":"potato","tree":"seeds"}
const FOOD = {"cooked_potato":32.0,"carrot":15.0,"berries":18.0,"cooked_meat":45.0,"cooked_egg":22.0,"milk":18.0}
const NAMES = {"wood":"Madeira","stone":"Pedra","iron":"Ferro","seeds":"Semente de árvore","berries":"Frutos","water":"Água","carrot":"Cenoura","carrot_seed":"Semente de cenoura","potato":"Batata crua","cooked_potato":"Batata assada","raw_meat":"Carne crua","cooked_meat":"Carne assada","egg":"Ovo cru","cooked_egg":"Ovo cozido","ammo":"Munição","fuel":"Combustível","arrow":"Flechas","bolt":"Virotes","milk":"Leite"}
const STORAGE = ["wood","stone","iron","seeds","berries","water","carrot_seed","carrot","potato","cooked_potato","raw_meat","cooked_meat","egg","cooked_egg","ammo","fuel","arrow","bolt","milk"]
const WATER_BONUS = 0.18
const CHEST_CAPACITY = 60
const COOK_SECONDS = 12.0
const COOK_RECIPES = ["potato","raw_meat","egg"]
const COOK_OUTPUT = {"potato":"cooked_potato","raw_meat":"cooked_meat","egg":"cooked_egg"}

static func growth(record: Dictionary, now: float) -> float:
	if not record.has("planted"):
		return 1.0
	var age = maxf(0.0,now-float(record["planted"]))
	if record.get("watered",false):
		age += maxf(0.0,now-float(record.get("water_time",now)))*WATER_BONUS
	return clampf(age/float(GROWTH.get(record.kind,100.0)),0.0,1.0)

static func stage(record: Dictionary, now: float) -> int:
	return clampi(int(floor(growth(record,now)*3.0)),0,3)

static func storage_total(items: Dictionary) -> int:
	var count = 0
	for item in STORAGE:
		count += maxi(0,int(items.get(item,0)))
	return count

static func transfer(items: Dictionary, bag: Dictionary, item: String, depositing: bool, count: int = 5) -> int:
	if not item in STORAGE:
		return 0
	var source = bag if depositing else items
	var target = items if depositing else bag
	var amount = mini(maxi(0,count),maxi(0,int(source.get(item,0))))
	if depositing:
		amount = mini(amount,maxi(0,CHEST_CAPACITY-storage_total(items)))
	if amount<=0:
		return 0
	source[item] = int(source.get(item,0))-amount
	target[item] = int(target.get(item,0))+amount
	return amount

static func cook(record: Dictionary,bag: Dictionary,now: float, ingredient: String = "potato") -> String:
	if record.kind!="campfire":
		return "invalid"
	if record.get("cooking",false):
		if now<float(record.get("ready_at",now)):
			return "waiting"
		record["cooking"] = false
		var result = str(record.get("output","cooked_potato"))
		if not result in COOK_OUTPUT.values():
			result = "cooked_potato"
		bag[result] = int(bag.get(result,0))+1
		return "collected"
	if not COOK_OUTPUT.has(ingredient):
		return "invalid"
	if int(bag.get(ingredient,0))<1 or int(bag.get("wood",0))<1:
		return "missing"
	bag[ingredient] -= 1
	record["output"] = COOK_OUTPUT[ingredient]
	bag["wood"] -= 1
	record["cooking"] = true
	record["ready_at"] = now+COOK_SECONDS
	return "started"
