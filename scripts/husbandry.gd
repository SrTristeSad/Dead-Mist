extends RefCounted

const SPECIES = ["chicken","rabbit","cow","pig","dog"]
const LABELS = {"chicken":"Galinha","rabbit":"Coelho","cow":"Bovino","pig":"Porco","dog":"Cachorro"}
const HEALTH = {"chicken":2,"rabbit":2,"cow":5,"pig":4,"dog":6}
const MATURITY = {"cow":180.0,"pig":120.0}
const BREED_INTERVAL = {"cow":240.0,"pig":150.0}
const MILK_TIME = 60.0
const MAX_MILK = 3
const LIMIT = 12
const FEED_TIME = 180.0
const EGG_TIME = 45.0
const MATURE_TIME = 90.0
const BREED_TIME = 120.0
const MAX_EGGS = 4
const FEEDER_CAPACITY = 20
const FEEDER_RANGE = 4.0
const FEEDER_FOODS = ["berries","carrot","potato","cooked_meat"]
const WATER_CAPACITY = 16
const WATER_TIME = 240.0
const RAIN_FILL_SECONDS = 22.0

static func make(kind: String, female: bool, now: float, juvenile: bool = false) -> Dictionary:
	return {"kind":kind,"female":female,"following":false,"adult_at":now+float(MATURITY.get(kind,MATURE_TIME)) if juvenile else now,
		"fed_until":now,"water_until":now,"breed_at":now+float(BREED_INTERVAL.get(kind,BREED_TIME)),"egg_at":now+EGG_TIME,"eggs":0,"milk_at":now+MILK_TIME,"milk":0,"hp":int(HEALTH.get(kind,2))}

static func feed(record: Dictionary, bag: Dictionary, now: float) -> bool:
	if float(record.get("fed_until",0.0))>now:
		return false
	var food = food_for(str(record.kind))
	if int(bag.get(food,0))<1:
		return false
	bag[food] = int(bag[food])-1
	record["fed_until"] = now+FEED_TIME
	record["egg_at"] = now+EGG_TIME
	return true

static func tick(herd: Array, now: float, rng: RandomNumberGenerator) -> int:
	var births: Array = []
	for record in herd:
		if record.kind=="dog" or not record.has("x") or float(record.get("adult_at",0.0))>now:
			continue
		if record.kind=="chicken" and record.female:
			# Catch up only for time actually covered by feed; no unbounded egg storage.
			var end = minf(now,float(record.fed_until))
			while float(record.egg_at)<=end:
				record.eggs = mini(MAX_EGGS,int(record.eggs)+1)
				record.egg_at = float(record.egg_at)+EGG_TIME
		if record.kind=="cow" and record.female:
			update_milk(record,now)
		if not record.female or float(record.fed_until)<=now or float(record.breed_at)>now:
			continue
		if herd.size()+births.size()>=LIMIT:
			continue
		for mate in herd:
			if mate.kind!=record.kind or mate.female or not mate.has("x"):
				continue
			if float(mate.adult_at)>now or float(mate.fed_until)<=now or float(mate.breed_at)>now:
				continue
			var distance = Vector2(float(record.x),float(record.z)).distance_to(Vector2(float(mate.x),float(mate.z)))
			if distance>12.0:
				continue
			var hydrated = float(record.get("water_until",0.0))>now and float(mate.get("water_until",0.0))>now
			var base_interval = float(BREED_INTERVAL.get(record.kind,BREED_TIME))
			var interval = base_interval*0.8 if hydrated else base_interval
			record.breed_at = now+interval
			mate.breed_at = now+interval
			var child = make(str(record.kind),rng.randf()<0.5,now,true)
			child["fed_until"] = float(child.adult_at)
			births.append(child)
			break
	herd.append_array(births)
	return births.size()

static func food_for(kind: String) -> String:
	return {"rabbit":"carrot","cow":"carrot","pig":"potato","dog":"cooked_meat"}.get(kind,"berries")

static func feeder_stock(record: Dictionary) -> Dictionary:
	var stored = record.get("feed",{})
	var stock = {}
	var space = FEEDER_CAPACITY
	for food in FEEDER_FOODS:
		var amount = clampi(int(stored.get(food,0)),0,space) if stored is Dictionary else 0
		stock[food] = amount
		space -= amount
	record["feed"] = stock
	return stock

static func feeder_total(stock: Dictionary) -> int:
	var total = 0
	for food in FEEDER_FOODS:
		total += int(stock.get(food,0))
	return total

static func transfer_feed(record: Dictionary,bag: Dictionary,food: String,deposit: bool,count: int = 5) -> int:
	if record.get("kind","")!="feeder" or not food in FEEDER_FOODS:
		return 0
	var stock = feeder_stock(record)
	var source = bag if deposit else stock
	var destination = stock if deposit else bag
	var amount = mini(maxi(count,0),maxi(0,int(source.get(food,0))))
	if deposit:
		amount = mini(amount,FEEDER_CAPACITY-feeder_total(stock))
	if amount<=0:
		return 0
	source[food] = int(source.get(food,0))-amount
	destination[food] = int(destination.get(food,0))+amount
	return amount

static func feed_at_feeder(animal: Dictionary,feeder: Dictionary,now: float) -> bool:
	if feeder.get("kind","")!="feeder":
		return false
	var stock = feeder_stock(feeder)
	return feed(animal,stock,now)

static func water_stock(record: Dictionary) -> int:
	return clampi(int(record.get("water",0)),0,WATER_CAPACITY)

static func transfer_water(record: Dictionary,bag: Dictionary,deposit: bool,count: int = 4) -> int:
	if record.get("kind","")!="trough":
		return 0
	var stock = water_stock(record)
	var amount = mini(maxi(0,count),mini(maxi(0,int(bag.get("water",0))),WATER_CAPACITY-stock)) if deposit else mini(maxi(0,count),stock)
	if amount<=0:
		return 0
	record.water = stock+amount if deposit else stock-amount
	bag.water = int(bag.get("water",0))+( -amount if deposit else amount)
	return amount

static func drink_at_trough(animal: Dictionary,trough: Dictionary,now: float) -> bool:
	if trough.get("kind","")!="trough" or float(animal.get("water_until",0.0))>now or water_stock(trough)<1:
		return false
	trough.water = water_stock(trough)-1
	animal.water_until = now+WATER_TIME
	return true

static func collect_rain(trough: Dictionary,intensity: float,seconds: float) -> int:
	if trough.get("kind","")!="trough" or intensity<=0.0 or seconds<=0.0:
		return 0
	var stock = water_stock(trough)
	if stock>=WATER_CAPACITY:
		trough["rain_progress"] = 0.0
		return 0
	var progress = clampf(float(trough.get("rain_progress",0.0)),0.0,RAIN_FILL_SECONDS)+clampf(intensity,0.0,1.0)*seconds
	var gained = mini(WATER_CAPACITY-stock,floori(progress/RAIN_FILL_SECONDS))
	trough.water = stock+gained
	trough.rain_progress = 0.0 if stock+gained>=WATER_CAPACITY else fposmod(progress,RAIN_FILL_SECONDS)
	return gained

static func update_milk(record: Dictionary,now: float) -> void:
	if record.kind!="cow" or not record.female or float(record.adult_at)>now:
		return
	var deadline = minf(float(record.get("fed_until",0.0)),float(record.get("water_until",0.0)))
	if deadline<=now:
		record.milk_at = now+MILK_TIME
		return
	var next = float(record.get("milk_at",now+MILK_TIME))
	if next<=now:
		record.milk = mini(MAX_MILK,int(record.get("milk",0))+floori((now-next)/MILK_TIME)+1)
		record.milk_at = next+(floori((now-next)/MILK_TIME)+1)*MILK_TIME
	else:
		record.milk_at = next

static func companion(herd: Array) -> Dictionary:
	for record in herd:
		if record.get("kind","")=="dog" and int(record.get("hp",0))>0:
			return record
	return {}

static func companion_mode(record: Dictionary,following: bool) -> bool:
	if record.get("kind","")!="dog" or int(record.get("hp",0))<=0:
		return false
	record["following"] = following
	return true
