extends Node3D

# Original procedural placeholders. Optional WAV/OGG files override each event.
const RATE = 22050
const AUDIO_ROOT = "res://assets/audio/"
const ANIMAL_NAMES = ["chicken","rabbit","cow","pig","dog"]
const VOICE_COUNT = 8
var streams: Dictionary = {}
var wind_player: AudioStreamPlayer
var rain_player: AudioStreamPlayer
var voices: Array[AudioStreamPlayer3D] = []
var listener: AudioListener3D
var focus: Node3D
var rng = RandomNumberGenerator.new()
var master = 0.75
var ambience = 0.65
var effects = 0.8
var step_distance = 0.0
var last_position = Vector3.ZERO
var animal_timer = 3.0
var voice_index = 0
var enabled = true

static func gain(value: float) -> float:
	return linear_to_db(clampf(value,0.0001,1.0)) if value>0.0 else -80.0

static func clean_settings(settings: Dictionary) -> Dictionary:
	return {"master":clampf(float(settings.get("master",0.75)),0.0,1.0),
		"ambience":clampf(float(settings.get("ambience",0.65)),0.0,1.0),
		"effects":clampf(float(settings.get("effects",0.8)),0.0,1.0)}

func setup(player: Node3D,settings: Dictionary,play_audio: bool = true) -> void:
	focus = player
	enabled = play_audio
	rng.randomize()
	apply_settings(settings)
	for event in ["wind","rain","step","wet_step","wood","stone","gather","build","door","animal_chicken","animal_rabbit","animal_cow","animal_pig","animal_dog"]:
		streams[event] = _load_or_generate(event)
	wind_player = AudioStreamPlayer.new()
	rain_player = AudioStreamPlayer.new()
	for audio in [wind_player,rain_player]:
		add_child(audio)
		audio.volume_db = -80.0
	wind_player.stream = streams.wind
	rain_player.stream = streams.rain
	for i in range(VOICE_COUNT):
		var voice = AudioStreamPlayer3D.new()
		voice.unit_size = 3.0
		voice.max_distance = 16.0
		voice.max_db = 0.0
		add_child(voice)
		voices.append(voice)
	listener = AudioListener3D.new()
	add_child(listener)
	listener.position = focus.global_position+Vector3.UP*1.3
	listener.make_current()
	reset_region()
	if enabled:
		wind_player.play()
		rain_player.play()

func apply_settings(settings: Dictionary) -> void:
	var values = clean_settings(settings)
	master = values.master
	ambience = values.ambience
	effects = values.effects
	if master<=0.0 or effects<=0.0:
		for voice in voices:
			voice.stop()
	if is_instance_valid(wind_player) and master*ambience<=0.0:
		wind_player.volume_db = -80.0
		rain_player.volume_db = -80.0

func reset_region() -> void:
	if is_instance_valid(focus):
		last_position = focus.global_position
	step_distance = 0.0
	animal_timer = 2.0
	for voice in voices:
		voice.stop()

func play_event(event: String,point: Vector3,level: float = 0.65) -> void:
	if not enabled or master*effects<=0.0 or not streams.has(event) or voices.is_empty():
		return
	var voice = voices[voice_index]
	for candidate in voices:
		if not candidate.playing:
			voice = candidate
			break
	voice_index = (voice_index+1)%voices.size()
	voice.stop()
	voice.global_position = point
	voice.stream = streams[event]
	voice.volume_db = gain(master*effects*level)
	voice.pitch_scale = rng.randf_range(0.92,1.08)
	voice.play()

func tick(delta: float,weather: Node3D) -> void:
	if not is_instance_valid(focus):
		return
	var position_now = focus.global_position
	listener.global_position = position_now+Vector3.UP*1.3
	var rain_gain = clampf(float(weather.rain),0.0,1.0)
	var wind_gain = clampf(float(weather.wind)/3.0,0.0,1.0)
	var blend = minf(1.0,delta*3.0)
	wind_player.volume_db = lerpf(wind_player.volume_db,gain(master*ambience*(0.12+0.42*wind_gain)),blend)
	rain_player.volume_db = lerpf(rain_player.volume_db,gain(master*ambience*rain_gain*0.65),blend)
	var distance = Vector2(position_now.x-last_position.x,position_now.z-last_position.z).length()
	last_position = position_now
	if focus.driving or distance>3.0:
		step_distance = 0.0
	elif focus.is_on_floor() and distance>0.001:
		step_distance += distance
		if step_distance>=1.45:
			step_distance = fposmod(step_distance,1.45)
			play_event("wet_step" if rain_gain>0.25 else "step",position_now+Vector3.UP*0.1,0.55)
	else:
		step_distance = 0.0
	animal_timer -= delta
	if animal_timer<=0.0:
		animal_timer = rng.randf_range(3.0,6.0)
		var nearby: Array = []
		for actor in get_tree().get_nodes_in_group("animals"):
			if not actor.is_queued_for_deletion() and actor.global_position.distance_to(position_now)<12.0 and str(actor.record.kind) in ANIMAL_NAMES:
				nearby.append(actor)
		if not nearby.is_empty():
			var animal = nearby[rng.randi_range(0,nearby.size()-1)]
			play_event("animal_"+str(animal.record.kind),animal.global_position+Vector3.UP*0.6,0.48)

func _load_or_generate(event: String) -> AudioStream:
	for suffix in [".wav",".ogg"]:
		var path = AUDIO_ROOT+event+suffix
		if ResourceLoader.exists(path):
			var sound = ResourceLoader.load(path)
			if sound is AudioStreamWAV:
				var copy = sound.duplicate() as AudioStreamWAV
				if event in ["wind","rain"]:
					copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
					copy.loop_begin = 0
					copy.loop_end = roundi(copy.get_length()*copy.mix_rate)
				else:
					copy.loop_mode = AudioStreamWAV.LOOP_DISABLED
				return copy
			if sound is AudioStreamOggVorbis:
				var copy = sound.duplicate() as AudioStreamOggVorbis
				copy.loop = event in ["wind","rain"]
				return copy
	return synthesize(event)

static func synthesize(event: String) -> AudioStreamWAV:
	var looping = event in ["wind","rain"]
	var duration = 4.0 if looping else float({"step":0.13,"wet_step":0.19,"wood":0.19,"stone":0.16,"gather":0.20,"build":0.30,"door":0.36,"animal_chicken":0.33,"animal_rabbit":0.12,"animal_cow":0.9,"animal_pig":0.48,"animal_dog":0.25}.get(event,0.20))
	var length = roundi(RATE*duration)
	var bytes = PackedByteArray()
	bytes.resize(length*2)
	var random = RandomNumberGenerator.new()
	random.seed = absi(event.hash())+1237
	var slow = 0.0
	var fast = 0.0
	var phase = 0.0
	for i in range(length):
		var time = float(i)/RATE
		var u = time/duration
		var noise = random.randf_range(-1.0,1.0)
		slow = lerpf(slow,noise,0.008)
		fast = lerpf(fast,noise,0.16)
		var env = minf(1.0,time/0.008)*pow(maxf(0.0,1.0-u),2.0)
		var sample = 0.0
		if event=="wind":
			sample = slow*1.65*(0.7+0.3*sin(TAU*u))
		elif event=="rain":
			sample = (noise-fast)*0.20+fast*0.17
		elif event=="step":
			sample = (fast*0.55+sin(TAU*78.0*time)*0.14)*env
		elif event=="wet_step":
			sample = (fast*0.45+noise*0.16+sin(TAU*(100.0*time-95.0*time*time))*0.14)*env
		elif event in ["wood","build","door"]:
			sample = (fast*0.44+sin(TAU*115.0*time)*0.23+sin(TAU*185.0*time)*0.10)*env
		elif event=="stone":
			sample = (noise*0.30+sin(TAU*620.0*time)*0.18+sin(TAU*910.0*time)*0.09)*env
		elif event=="gather":
			sample = (noise-fast)*0.22*env
		else:
			var freq = float({"animal_chicken":760.0,"animal_rabbit":1300.0,"animal_cow":115.0,"animal_pig":180.0,"animal_dog":260.0}.get(event,400.0))
			freq *= 1.0+0.16*sin(u*TAU)-0.15*u
			phase += TAU*freq/RATE
			var syllable = 0.65+0.35*sin(u*TAU*3.0)
			sample = (sin(phase)*0.22+sin(phase*2.0)*0.09+fast*0.17)*env*syllable
		if looping:
			# Both ends reach zero, avoiding a hard discontinuity on repetition.
			sample *= minf(1.0,minf(time,duration-time)/0.045)
		bytes.encode_s16(i*2,roundi(clampf(sample,-0.92,0.92)*32767.0))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	if looping:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = length
	return wav
