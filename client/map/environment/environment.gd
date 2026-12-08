extends Node3D

@onready var rain: GPUParticles3D = $Rain
@onready var wind: GPUParticles3D = $Wind

@onready var world_environment: EnvironmentSetup = $WorldEnvironment
@onready var light: LightSetup = $DirectionalLight3D
@onready var original_rotation := light.rotation
@onready var original_ambient := world_environment.environment.ambient_light_source
@onready var sun: DirectionalLight3D = $DirectionalLight3D
@onready var original_shadow_distance := sun.directional_shadow_max_distance

func update(active: Array):
	if active.has("night"):
		set_sky("night")
	else:
		set_sky("day")
	
	wind.emitting = active.has("wind")
	var a: ParticleProcessMaterial = wind.process_material
	# TODO ramp
	a.initial_velocity_max = 15. if active.has("wind") else 0.
	a.initial_velocity_min = 15. if active.has("wind") else 0.

	# TODO ramp
	rain.emitting = active.has("rain")
	# TODO: Allow server to specify rain.amount

func set_sky(sky_name: String):
	world_environment.set_sky(sky_name)
	light.set_sky(sky_name)
	var env := world_environment.environment
	if sky_name == "day" and Global.current_map_name == "cafe_tostadas":
		light.rotation_degrees = Vector3(-47, -57, 0)
		light.light_color = Color("#ffe5c5")
		light.light_energy = 1.02
		light.light_angular_distance = 1.35
		light.shadow_opacity = 0.85
		sun.directional_shadow_max_distance = 28.0
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("#e8ecf3")
		env.ambient_light_energy = 0.42
		env.ambient_light_sky_contribution = 0.30
	else:
		light.rotation = original_rotation
		light.light_angular_distance = 0.0
		light.shadow_opacity = 1.0
		sun.directional_shadow_max_distance = original_shadow_distance
		env.ambient_light_source = original_ambient
		env.ambient_light_energy = 1.0
		env.ambient_light_sky_contribution = 1.0
