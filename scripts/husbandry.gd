extends RefCounted

const SPECIES = ["chicken","rabbit"]
const LABELS = {"chicken":"Galinha","rabbit":"Coelho"}
const LIMIT = 12
const FEED_TIME = 180.0
const EGG_TIME = 45.0
const MATURE_TIME = 90.0
const BREED_TIME = 120.0
const MAX_EGGS = 4

static func make(kind: String, female: bool, now: float, juvenile: bool = false) -> Dictionary:
	return {"kind":kind,"female":female,"adult_at":now+MATURE_TIME if juvenile else now,
		"fed_until":now,"breed_at":now+BREED_TIME,"egg_at":now+EGG_TIME,"eggs":0,"hp":2}

static func feed(record: Dictionary, bag: Dictionary, now: float) -> bool:
	if float(record.get("fed_until",0.0))>now:
		return false
	var food = "carrot" if record.kind=="rabbit" else "berries"
	if int(bag.get(food,0))<1:
		return false
	bag[food] = int(bag[food])-1
	record["fed_until"] = now+FEED_TIME
	record["egg_at"] = now+EGG_TIME
	return true

static func tick(herd: Array, now: float, rng: RandomNumberGenerator) -> int:
	var births: Array = []
	for record in herd:
		if not record.has("x") or float(record.get("adult_at",0.0))>now:
			continue
		if record.kind=="chicken" and record.female:
			# Catch up only for time actually covered by feed; no unbounded egg storage.
			var end = minf(now,float(record.fed_until))
			while float(record.egg_at)<=end:
				record.eggs = mini(MAX_EGGS,int(record.eggs)+1)
				record.egg_at = float(record.egg_at)+EGG_TIME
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
			record.breed_at = now+BREED_TIME
			mate.breed_at = now+BREED_TIME
			var child = make(str(record.kind),rng.randf()<0.5,now,true)
			child["fed_until"] = now+MATURE_TIME
			births.append(child)
			break
	herd.append_array(births)
	return births.size()
