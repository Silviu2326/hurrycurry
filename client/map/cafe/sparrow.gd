extends Node3D

const WEST_SILL := Vector3(1.48, 1.03, 1.02)
const EAST_SILL := Vector3(11.52, 1.03, 1.02)
const PERCH_TIME := 2.7
const FLIGHT_TIME := 2.8

@onready var head: MeshInstance3D = $Head
@onready var eye_near: MeshInstance3D = $EyeNear
@onready var eye_far: MeshInstance3D = $EyeFar
@onready var beak: MeshInstance3D = $Beak
@onready var wing_near: MeshInstance3D = $WingNear
@onready var wing_far: MeshInstance3D = $WingFar

var elapsed := 0.0
var perch_timer := PERCH_TIME
var flight_timer := 0.0
var flying := false
var at_east := false
var flight_start := WEST_SILL
var flight_end := EAST_SILL

func _ready() -> void:
	position = WEST_SILL

func _process(delta: float) -> void:
	elapsed += delta
	if flying:
		_animate_flight(delta)
	else:
		_animate_perch(delta)

func _animate_perch(delta: float) -> void:
	perch_timer -= delta
	position.y = WEST_SILL.y + 0.008 * sin(elapsed * 2.0)
	var peck := pow(maxf(0.0, sin(elapsed * 2.2)), 8.0)
	head.position.y = 0.275 - 0.045 * peck
	head.rotation.z = -0.22 * peck
	eye_near.position.y = 0.29 - 0.045 * peck
	eye_far.position.y = 0.29 - 0.045 * peck
	beak.position.y = 0.245 - 0.045 * peck
	if perch_timer <= 0.0:
		_start_flight()

func _start_flight() -> void:
	flying = true
	flight_timer = 0.0
	flight_start = EAST_SILL if at_east else WEST_SILL
	flight_end = WEST_SILL if at_east else EAST_SILL
	rotation.y = PI if at_east else 0.0

func _animate_flight(delta: float) -> void:
	flight_timer += delta
	var progress := clampf(flight_timer / FLIGHT_TIME, 0.0, 1.0)
	var eased := progress * progress * (3.0 - 2.0 * progress)
	position = flight_start.lerp(flight_end, eased)
	position.y += 1.45 * sin(PI * progress)
	position.z += 0.55 * sin(PI * progress)
	var flap := sin(elapsed * 20.0) * 0.65
	wing_near.rotation.x = flap
	wing_far.rotation.x = -flap
	if progress >= 1.0:
		flying = false
		at_east = not at_east
		perch_timer = randf_range(4.0, 7.0)
		wing_near.rotation = Vector3.ZERO
		wing_far.rotation = Vector3.ZERO
		rotation.y = PI if at_east else 0.0
