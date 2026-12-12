extends Node3D

const DAY_SECONDS = 720.0
const START_HOUR = 8.0
var environment: Environment
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var daylight = 1.0
var fog_color = Color("#a5b0a7")

static func hour_at(elapsed: float) -> float:
	return fposmod(START_HOUR+elapsed*24.0/DAY_SECONDS,24.0)

static func day_at(elapsed: float) -> int:
	return floori((START_HOUR+maxf(elapsed,0.0)*24.0/DAY_SECONDS)/24.0)+1

static func light_at(hour: float) -> float:
	return smoothstep(-0.16,0.32,sin((hour-6.0)*TAU/24.0))

static func period(hour: float) -> String:
	if hour>=5.0 and hour<7.0:
		return "Amanhecer"
	if hour>=7.0 and hour<17.0:
		return "Dia"
	if hour>=17.0 and hour<19.0:
		return "Entardecer"
	return "Noite"

static func clock_text(elapsed: float) -> String:
	var hour = hour_at(elapsed)
	return "Dia %d • %02d:%02d • %s" % [day_at(elapsed),floori(hour),floori(fposmod(hour,1.0)*60.0),period(hour)]

func _ready() -> void:
	var world = WorldEnvironment.new()
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment = environment
	add_child(world)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 48.0
	add_child(sun)
	moon = DirectionalLight3D.new()
	moon.shadow_enabled = false
	moon.light_color = Color("#9bafd4")
	add_child(moon)
	update_clock(0.0)

func update_clock(elapsed: float,overcast: float = 0.0,rain: float = 0.0) -> void:
	var hour = hour_at(elapsed)
	var elevation = sin((hour-6.0)*TAU/24.0)
	daylight = light_at(hour)
	var twilight = (1.0-smoothstep(0.0,0.5,absf(elevation)))*daylight
	var pitch = -maxf(8.0,asin(clampf(elevation,-1.0,1.0))*180.0/PI)
	sun.rotation_degrees = Vector3(pitch,-60.0+(hour-6.0)*12.0,0)
	sun.light_color = Color("#fff0d4").lerp(Color("#f3a16c"),twilight*0.85)
	sun.light_energy = 1.18*daylight*lerpf(1.0,0.42,overcast)
	sun.visible = daylight>0.015
	moon.rotation_degrees = Vector3(-42.0,110.0,0)
	moon.light_energy = 0.19*(1.0-daylight)
	moon.visible = daylight<0.99
	environment.background_color = Color("#293646").lerp(Color("#86958f"),daylight)
	environment.ambient_light_color = Color("#9aafcc").lerp(Color("#d1ddce"),daylight)
	environment.ambient_light_energy = lerpf(0.23,0.70,daylight)*lerpf(1.0,0.84,rain)
	environment.background_color = environment.background_color.lerp(Color("#66717a"),overcast*daylight*0.56)
	fog_color = Color("#465368").lerp(Color("#b0bab0"),daylight)
	fog_color = fog_color.lerp(Color("#c0a08a"),twilight*0.30)
	fog_color = fog_color.lerp(Color("#727d86"),rain*0.44)
