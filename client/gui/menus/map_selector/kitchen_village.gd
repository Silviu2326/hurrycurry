extends Node3D

signal stop_clicked(index: int)

const SPACING := 5.7
const CAMERA_OFFSET := Vector3(1.4, 8.8, 13)
const ICING := Color("#fff2db")
const COCOA := Color("#624046")
const BISCUIT := Color("#dfa576")
const MELON := Color("#aad59a")
const CANOPIES := [Color("#ee827e"), Color("#87bfa1"), Color("#e9b668"), Color("#b69acf")]
const WATER := Color("#86bfc0")

var numbers: Array[int] = []
var kitchen_ids: Array[String] = []
var selected := -1
var camera := Camera3D.new()
var chef := Node3D.new()
var chef_body := Node3D.new()
var islands := {}
var materials := {}
var box := BoxMesh.new()
var sphere := SphereMesh.new()
var disk := CylinderMesh.new()
var travel: Tween
var clock := 0.0
var ducks: Node3D

func _ready() -> void:
	sphere.radial_segments = 16
	sphere.rings = 8
	disk.radial_segments = 24
	disk.height = 1
	box.size = Vector3.ONE
	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.background_mode = Environment.BG_COLOR
	surroundings.environment.background_color = WATER
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color("#fff1e8")
	surroundings.environment.ambient_light_energy = 0.44
	add_child(surroundings)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -26, 0)
	sun.light_color = Color("#ffeed4")
	sun.light_energy = 0.34
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 32
	add_child(sun)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 6.9
	camera.far = 72
	add_child(camera)
	camera.current = true
	var sea := _piece(self, box, Vector3(0, -1.06, 0), Vector3(10000, 0.2, 100), WATER)
	(sea.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(chef)
	chef.add_child(chef_body)
	_make_chef()
	chef.visible = false
	if not numbers.is_empty():
		visit(maxi(0, selected), true)

func set_stops(new_numbers: Array[int], map_ids: Array[String] = []) -> void:
	for island: Node3D in islands.values():
		remove_child(island)
		island.queue_free()
	islands.clear()
	numbers = new_numbers.duplicate()
	kitchen_ids = map_ids.duplicate()
	selected = -1
	chef.visible = false
	if travel:
		travel.kill()
	if is_node_ready() and not numbers.is_empty():
		visit(0, true)

func _position_of(index: int) -> Vector3:
	return Vector3(index * SPACING, 0, sin(index * 1.35) * 0.85)

func visit(index: int, immediate: bool = false) -> void:
	if index < 0 or index >= numbers.size():
		return
	if not is_inside_tree() or not camera.is_inside_tree():
		selected = index
		return
	var jump := selected < 0 or absi(index - selected) > 1
	selected = index
	for old_index: int in islands.keys():
		if absi(old_index - index) > 3:
			var old_island: Node3D = islands[old_index]
			remove_child(old_island)
			old_island.queue_free()
			islands.erase(old_index)
	for nearby in range(maxi(0, index - 3), mini(numbers.size(), index + 4)):
		if not islands.has(nearby):
			_make_island(nearby)
	var goal := _position_of(index) + Vector3(0, 0.08, 1.22)
	if travel:
		travel.kill()
	chef.visible = true
	if immediate or jump:
		chef.position = goal
		_track_camera()
	else:
		travel = create_tween()
		travel.tween_property(chef, "position", goal, 0.43).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _process(delta: float) -> void:
	if selected < 0:
		return
	clock += delta
	if is_instance_valid(ducks) and ducks.is_inside_tree():
		ducks.position.y = -0.91 + sin(clock * 2.2) * 0.045
		ducks.rotation.z = sin(clock * 2.2) * 0.035
	var walking := travel != null and travel.is_running()
	chef_body.position.y = absf(sin(clock * 21)) * 0.13 if walking else sin(clock * 3) * 0.018
	chef_body.rotation.z = sin(clock * 21) * 0.10 if walking else 0.0
	_track_camera()

func _track_camera() -> void:
	var target := Vector3(chef.position.x, 0.98, chef.position.z - 1.15)
	camera.position = target + CAMERA_OFFSET
	camera.look_at(target, Vector3.UP)

func pick_stop(screen_position: Vector2) -> void:
	if selected < 0:
		return
	# Intersect the tap with the counter-height plane in viewport coordinates.
	var ray := camera.project_ray_normal(screen_position)
	var origin := camera.project_ray_origin(screen_position)
	var hit := origin + ray * ((0.8 - origin.y) / ray.y)
	var nearest := roundi(hit.x / SPACING)
	if islands.has(nearest):
		var offset := hit - _position_of(nearest)
		if absf(offset.x) <= 2.35 and absf(offset.z) <= 3.1:
			stop_clicked.emit(nearest)

func _piece(parent: Node3D, mesh: Mesh, at: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	if not materials.has(tint):
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.roughness = 0.94
		materials[tint] = material
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = materials[tint]
	part.position = at
	part.scale = dimensions
	parent.add_child(part)
	return part

func _make_island(index: int) -> void:
	var island := Node3D.new()
	island.position = _position_of(index)
	add_child(island)
	islands[index] = island
	var tint: Color = CANOPIES[(numbers[index] - 1) % CANOPIES.size()]
	# Broad biscuit banks, a grass top and a little apron of pale paving.
	_piece(island, sphere, Vector3(0, -0.52, 0), Vector3(5.05, 1.32, 4.65), BISCUIT)
	_piece(island, sphere, Vector3(0, -0.22, 0), Vector3(4.95, 0.65, 4.55), MELON)
	_piece(island, disk, Vector3(0, 0.05, 0.94), Vector3(2.5, 0.08, 1.42), ICING)
	if index + 1 < numbers.size():
		var destination := _position_of(index + 1) - island.position
		var bridge := Node3D.new()
		island.add_child(bridge)
		bridge.position = destination * 0.5 + Vector3(0, -0.08, 1.0)
		bridge.rotation.y = -atan2(destination.z, destination.x)
		for plank in range(-3, 4):
			_piece(bridge, box, Vector3(plank * 0.38, 0, 0), Vector3(0.35, 0.14, 0.95), BISCUIT)
		for post in [-1, 1]:
			_piece(bridge, disk, Vector3(post * 1.16, 0.18, -0.48), Vector3(0.13, 0.78, 0.13), COCOA)
		_piece(bridge, box, Vector3(0, 0.42, -0.48), Vector3(2.42, 0.09, 0.09), BISCUIT)
	# Painted kiosk with a striped slope, scalloped valance and serving hatch.
	_piece(island, box, Vector3(0, 0.76, -0.48), Vector3(2.15, 1.45, 1.35), ICING)
	_piece(island, box, Vector3(0, 1.06, 0.21), Vector3(1.65, 0.72, 0.06), COCOA)
	_piece(island, box, Vector3(0, 0.69, 0.34), Vector3(1.94, 0.12, 0.42), BISCUIT)
	for stripe in range(7):
		var x := (stripe - 3) * 0.36
		var color := tint if stripe % 2 == 0 else ICING
		var roof := _piece(island, box, Vector3(x, 1.64, -0.42), Vector3(0.362, 0.22, 1.85), color)
		roof.rotation.x = 0.12
		_piece(island, sphere, Vector3(x, 1.49, 0.47), Vector3(0.37, 0.34, 0.20), color)
	# The large number is attached to a sign rising above the awning.
	_piece(island, box, Vector3(0, 1.99, -0.52), Vector3(0.18, 0.72, 0.18), BISCUIT)
	var sign_face := _piece(island, disk, Vector3(0, 2.47, -0.51), Vector3(1.02, 0.16, 1.02), COCOA)
	sign_face.rotation.x = PI / 2
	var number := Label3D.new()
	number.text = str(numbers[index])
	number.pixel_size = 0.009
	number.font_size = 65
	number.outline_size = 0
	number.modulate = ICING
	number.shaded = false
	number.position = Vector3(0, 2.45, -0.405)
	island.add_child(number)
	# Lollipop fruit trees and flower clumps lend the route a toy-garden scale.
	var side := 1 if index % 2 == 0 else -1
	# The freestanding menu board shows the house specialty at street level.
	var board_at := Vector3(-1.55 * side, 0.86, 0.67)
	_piece(island, disk, board_at - Vector3.UP * 0.46, Vector3(0.12, 0.66, 0.12), COCOA)
	var frame := _piece(island, disk, board_at, Vector3(1.08, 0.12, 1.08), BISCUIT)
	frame.rotation.x = deg_to_rad(64)
	var face := _piece(island, disk, board_at + Vector3(0, 0.035, 0.063), Vector3(0.99, 0.06, 0.99), ICING)
	face.rotation.x = frame.rotation.x
	var dish := Sprite3D.new()
	dish.texture = MapListItem.food_icon(kitchen_ids[index] if index < kitchen_ids.size() else "")
	dish.pixel_size = 0.016
	dish.position = board_at + Vector3(0, 0.070, 0.135)
	dish.rotation.x = frame.rotation.x - PI / 2
	island.add_child(dish)
	var tree := Vector3(1.58 * side, 0, -0.78)
	_piece(island, disk, tree + Vector3.UP * 0.54, Vector3(0.18, 1.1, 0.18), BISCUIT)
	_piece(island, sphere, tree + Vector3.UP * 1.28, Vector3(1.05, 1.28, 1.05), Color("#89bd91"))
	for berry in [Vector3(-0.24, 1.44, 0.38), Vector3(0.23, 1.19, 0.42)]:
		_piece(island, sphere, tree + berry, Vector3.ONE * 0.2, tint)
	for flower in range(3):
		var at := Vector3(side * (1.36 + flower * 0.20), 0.1, 0.53 + sin(flower * 2.0) * 0.19)
		_piece(island, sphere, at, Vector3(0.21, 0.17, 0.21), ICING if flower == 1 else tint)
	# Paired ripples suggest movement around the bank even when the chef is still.
	for ripple in range(2):
		_piece(island, sphere, Vector3(-1.62 + ripple * 0.45, -0.94, 2.41 + ripple * 0.20), Vector3(0.72, 0.04, 0.09), Color("#d5efdc"))

	if index == 0:
		ducks = Node3D.new()
		island.add_child(ducks)
		ducks.position = Vector3(-3.48, -0.91, 1.15)
		for duckling in range(2):
			var bird := Node3D.new()
			ducks.add_child(bird)
			bird.position = Vector3(-duckling * 0.74, 0, duckling * 0.29)
			bird.scale = Vector3.ONE * (1.0 - duckling * 0.35)
			var feathers := ICING if duckling == 0 else Color("#ffe390")
			_piece(bird, sphere, Vector3(0, 0.09, 0), Vector3(0.68, 0.36, 0.42), feathers)
			_piece(bird, sphere, Vector3(0.20, 0.36, 0), Vector3.ONE * 0.37, feathers)
			_piece(bird, sphere, Vector3(0.40, 0.34, 0.04), Vector3(0.19, 0.085, 0.14), Color("#ed915c"))
			_piece(bird, sphere, Vector3(0.27, 0.40, 0.15), Vector3.ONE * 0.055, COCOA)

func _make_chef() -> void:
	var skin := Color("#bc805d")
	for side in [-1, 1]:
		_piece(chef_body, sphere, Vector3(side * 0.13, 0.10, 0.08), Vector3(0.20, 0.18, 0.29), COCOA)
	_piece(chef_body, sphere, Vector3(0, 0.34, 0), Vector3(0.58, 0.57, 0.45), ICING)
	_piece(chef_body, sphere, Vector3(0, 0.31, 0.16), Vector3(0.42, 0.35, 0.18), CANOPIES[0])
	_piece(chef_body, sphere, Vector3(0, 0.69, 0), Vector3(0.55, 0.53, 0.52), skin)
	for side in [-1, 1]:
		_piece(chef_body, sphere, Vector3(side * 0.105, 0.71, 0.236), Vector3(0.055, 0.070, 0.04), COCOA)
		_piece(chef_body, sphere, Vector3(side * 0.151, 0.64, 0.200), Vector3(0.08, 0.045, 0.045), CANOPIES[0])
	_piece(chef_body, disk, Vector3(0, 0.93, 0), Vector3(0.52, 0.21, 0.5), ICING)
	for tuft in [-1, 0, 1]:
		_piece(chef_body, sphere, Vector3(tuft * 0.17, 1.06 + (1 - absi(tuft)) * 0.08, 0), Vector3(0.36, 0.35, 0.38), ICING)
