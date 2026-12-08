# Hurry Curry! - a game about cooking
# Copyright (C) 2026 Hurry Curry! Contributors
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU Affero General Public License as published by
# the Free Software Foundation, version 3 of the License only.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU Affero General Public License for more details.
#
# You should have received a copy of the GNU Affero General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.
#
extends Node3D
class_name Character

const DEFAULT_MAIN_MESH = preload("res://player/character/default/main.res")
const CUSTOMER_MAIN_MESH = preload("res://player/character/customer_body.res")

const WALK_ANIM_STRENGTH := 0.05
const WALK_ANIM_SPEED:= 15.0

const BOT_COLOR := Color(0.349, 0.349, 0.349)
const COLORS: Array[Color] = [
	Color(0.204, 0.361, 0.624),
	Color(0.568, 0.256, 0.602),
	Color(0.575, 0.341, 0.117),
	Color(0.3, 0.455, 0.221),
	Color(0.101, 0.452, 0.521),
	Color("bb413b"),
	Color("e3a542"),
	Color("ec8297"),
	Color("7da88a"),
	Color("393e57"),
	Color("ede2c9"),
	Color("754451")
]

# Array positions are persistent multiplayer and profile IDs. Append new chefs.
const CHEF_KEYS = ["c.chef.classic", "c.chef.tomato", "c.chef.strawberry", "c.chef.avocado", "c.chef.mushroom", "c.chef.pumpkin", "c.chef.orange", "c.chef.apple", "c.chef.broccoli", "c.chef.lemon", "c.chef.cabbage", "c.chef.onion", "c.chef.pear"]
const CHEF_HEADS: Array[PackedScene] = [
	null,
	preload("res://player/character/brigade/tomato.tscn"),
	preload("res://player/character/brigade/strawberry.tscn"),
	preload("res://player/character/brigade/avocado.tscn"),
	preload("res://player/character/brigade/mushroom.tscn"),
	preload("res://player/character/brigade/pumpkin.tscn"),
	preload("res://player/character/brigade/orange.tscn"),
	preload("res://player/character/brigade/apple.tscn"),
	preload("res://player/character/brigade/broccoli.tscn"),
	preload("res://player/character/brigade/lemon.tscn"),
	preload("res://player/character/brigade/cabbage.tscn"),
	preload("res://player/character/brigade/onion.tscn"),
	preload("res://player/character/brigade/pear.tscn"),
]
var mascot: Node3D
var current_chef := -1
var bakery_head: Node3D
var bakery_face: MeshInstance3D
var bakery_smile := 0.0
var bakery_round_ears: Node3D
var bakery_long_ears: Node3D
var bakery_toque: Node3D
var bakery_phase := 0.0
var bakery_customer := false
var order_waiting := false
var waiting_time := 0.0
var cafe_uniform: Node3D
@onready var wave_hand_pivot: Node3D = $Main/WavePivot
@onready var cafe_paw_left: MeshInstance3D = $Main/WavePivot/HandLeft/CafePaw
@onready var cafe_paw_right: MeshInstance3D = $Main/HandRight/CafePaw

static func chef_id(style: Dictionary) -> int:
	var id := int(style.get("chef_id", 0))
	return id if id >= 0 and id < CHEF_HEADS.size() else 0

var walking := false
var holding := false
var boosting := false
var cutting := false
var rolling := false
var was_boosting := boosting

var current_animation := "idle"

var hairstyles: Array[Mesh]= [
	preload("res://player/character/hairstyles/hair_1.res"),
	preload("res://player/character/hairstyles/hair_2.res"),
	preload("res://player/character/hairstyles/hair_3.res"),
	]

var headwears: Array[PackedScene]= [
	null,
	preload("res://player/character/headwear/cat_ears.tscn"),
	preload("res://player/character/headwear/propeller_hat.tscn"),
	preload("res://player/character/headwear/devil_horns.tscn"),
	]

@onready var headwear_parent: Node3D = $Main/HeadDefault/Headwear
@onready var hair_mesh: MeshInstance3D = $Main/HeadDefault/HairMesh

@onready var hand_animations = $HandAnimations
@onready var main = $Main
@onready var default_height = main.position.y
@onready var main_height_target = default_height
@onready var walking_particles = $Walking
@onready var boosting_particles = $Boosting
@onready var username_tag = $Username
@onready var tie = $Main/Tie
@onready var knife = $Main/HandRight/Knife
@onready var rolling_pin = $Main/RollingPin

@onready var head_default: MeshInstance3D = $Main/HeadDefault
@onready var head_robot: MeshInstance3D = $Main/HeadRobot

@onready var step_sounds: PlayRandom = $Steps
@onready var boost_sounds: PlayRandom = $Boosts

func _ready():
	play_animation("idle")

func set_order_waiting(waiting: bool) -> void:
	if order_waiting == waiting: return
	order_waiting = waiting
	if waiting: waiting_time = 0.0

var t := 0.
func _process(delta):
	if walking:
		main_height_target = default_height + sin(t * WALK_ANIM_SPEED) * WALK_ANIM_STRENGTH
		t = fmod(t + delta, 2 * PI)
	else:
		t = 0.
		main_height_target = default_height
	main.position.y = G.interpolate(main.position.y, main_height_target, delta * 25.)
	if bakery_head:
		bakery_phase += delta
		var breath := sin(bakery_phase * 2.4)
		var stride := sin(t * WALK_ANIM_SPEED)
		var working := cutting or rolling
		var nod := 0.0
		var face_tilt := 0.0
		if working: nod = 0.11 * sin(bakery_phase * 15.0)
		elif order_waiting: nod = 0.055
		elif holding: nod = 0.025
		bakery_head.position.y = 0.025 * breath + (0.025 * absf(stride) if walking else 0.0)
		bakery_head.rotation.z = stride * 0.10 if walking else breath * 0.018
		bakery_round_ears.rotation.z = -stride * 0.12 if walking else breath * 0.018
		var ear_sway := breath * 0.025
		if order_waiting: ear_sway = 0.045 * sin(bakery_phase * 1.8)
		bakery_long_ears.rotation.z = -stride * 0.18 if walking else ear_sway
		bakery_toque.rotation.z = 0.16 + stride * 0.035 if walking else 0.16 + breath * 0.012
		var camera := get_viewport().get_camera_3d()
		var glance := 0.0
		if camera and not (walking or working):
			var direction := head_default.to_local(camera.global_position)
			glance = clampf(atan2(direction.x, direction.z), -0.92, 0.92)
			face_tilt = -clampf(atan2(direction.y, Vector2(direction.x, direction.z).length()), 0.0, 0.8) * 0.28
			if order_waiting:
				glance += sin(bakery_phase * 0.7) * 0.12
			glance = clampf(glance, -1.0, 1.0)
		bakery_head.rotation.x = -0.10 + nod + face_tilt
		bakery_head.rotation.y = lerp_angle(bakery_head.rotation.y, glance, 1.0 - exp(-delta * 2.8))
		var blink := absf(fmod(bakery_phase, 3.65) - 1.4)
		bakery_face.set_instance_shader_parameter(&"blink", 1.0 - smoothstep(0.015, 0.090, blink))
		var delighted := holding or (working and sin(bakery_phase * 2.0) > 0.25)
		bakery_smile = lerpf(bakery_smile, float(delighted), 1.0 - exp(-delta * 10.0))
		bakery_face.set_instance_shader_parameter(&"smile", bakery_smile)
		if bakery_customer and order_waiting:
			var wave_time := fposmod(waiting_time, 8.0)
			var wave := smoothstep(0.0, 0.16, wave_time) * (1.0 - smoothstep(0.62, 0.85, wave_time))
			var flutter := sin((wave_time - 0.16) * 48.0) * 0.15 if wave_time > 0.16 and wave_time < 0.62 else 0.0
			wave_hand_pivot.position.y = wave * 0.88
			wave_hand_pivot.rotation.z = wave * (0.58 + flutter)
			waiting_time += delta
		else:
			wave_hand_pivot.position.y = 0.0
			wave_hand_pivot.rotation.z = 0.0

	# Update animation:
	var next_animation: String
	if holding: next_animation = "hold"
	elif cutting: next_animation = "cut"
	elif rolling: next_animation = "roll"
	elif walking: next_animation = "walk"
	else: next_animation = "idle"
	
	if current_animation != next_animation:
		play_animation(next_animation)

	walking_particles.emitting = walking
	if boosting and walking and not was_boosting:
		boosting_particles.emitting = true
		boost_sounds.play_random()
	else:
		boosting_particles.emitting = false
	was_boosting = boosting and walking

func set_style(style: Dictionary, character_class: String):
	var hairstyle_idx := G.rem_euclid(style.hairstyle, hairstyles.size())
	var headwear_idx := G.rem_euclid(style.headwear, headwears.size())
	
	var is_human := character_class == "customer" || character_class == "chef"
	
	main.mesh = CUSTOMER_MAIN_MESH if character_class == "customer" else DEFAULT_MAIN_MESH
	tie.visible = character_class != "customer"
	head_robot.visible = character_class == "bot"
	head_default.visible = is_human
	
	# Hairstyle
	hair_mesh.mesh = hairstyles[hairstyle_idx]
	var selected_chef := chef_id(style) if character_class == "chef" else 0
	if selected_chef != current_chef:
		current_chef = selected_chef
		if mascot != null:
			mascot.hide()
			mascot.queue_free()
			mascot = null
		head_default.mesh = preload("res://player/character/default/head.res") if selected_chef == 0 else null
		if selected_chef != 0:
			mascot = CHEF_HEADS[selected_chef].instantiate()
			head_default.add_child(mascot)
	hair_mesh.visible = selected_chef == 0 and headwear_idx != 2
	
	# Headwear
	for n in headwear_parent.get_children():
		n.queue_free() # Remove previous headwear
	var headwear := headwears[headwear_idx]
	if headwear != null:
		headwear_parent.add_child(headwear.instantiate())
	
	# Torso color
	main.get_active_material(0).albedo_color = BOT_COLOR if character_class == "bot" else COLORS[G.rem_euclid(style.color, COLORS.size())]

func dress_for_cafe(style: Dictionary, character_class: String, player_id: int) -> void:
	var chef := character_class == "chef"
	var companion := character_class == "bot"
	var customer := character_class == "customer"
	if not chef and not customer and not companion: return
	if chef and (chef_id(style) != 0 or int(style.headwear) != 0 or G.rem_euclid(style.hairstyle, hairstyles.size()) != 0): return
	bakery_customer = customer
	cafe_paw_left.visible = true
	cafe_paw_right.visible = true
	head_default.scale = Vector3.ONE * 0.94
	if companion:
		main.mesh = CUSTOMER_MAIN_MESH
		main.get_active_material(0).albedo_color = Color("#bf7950")
		head_default.visible = true
		head_robot.visible = false
		tie.visible = false
	head_default.mesh = null
	hair_mesh.hide()
	headwear_parent.hide()
	bakery_head = preload("res://map/cafe/bakery_character.tscn").instantiate()
	head_default.add_child(bakery_head)
	bakery_head.scale = Vector3.ONE * 1.5
	cafe_uniform = Node3D.new()
	cafe_uniform.name = "CafeUniform"
	main.add_child(cafe_uniform)
	for garment_name in ["Jacket", "CollarLeft", "CollarRight", "Scarf", "ScarfTail", "Apron", "ApronStrap", "Button1", "Button2", "Button3", "Button4"]:
		var garment: Node3D = bakery_head.get_node(garment_name)
		garment.reparent(cafe_uniform, true)
	bakery_face = bakery_head.get_node("Head")
	bakery_round_ears = bakery_head.get_node("RoundEars")
	bakery_long_ears = bakery_head.get_node("LongEars")
	bakery_toque = bakery_head.get_node("Toque")
	bakery_phase = fposmod(float(player_id) * 1.71, 3.65)
	var rabbit := customer and player_id % 2 == 0
	bakery_head.get_node("LongEars").visible = rabbit
	bakery_head.get_node("RoundEars").visible = not rabbit
	bakery_head.get_node("Toque").visible = chef or companion
	bakery_head.get_node("CompanionBow").visible = companion
	if companion:
		var jacket_material := StandardMaterial3D.new()
		jacket_material.albedo_color = Color("#f0dfce")
		jacket_material.roughness = 0.92
		var jacket: MeshInstance3D = cafe_uniform.get_node("Jacket")
		jacket.material_override = jacket_material
		var apron_material := StandardMaterial3D.new()
		apron_material.albedo_color = Color("#ad3a5c")
		apron_material.roughness = 0.88
		var apron_mesh: MeshInstance3D = cafe_uniform.get_node("Apron")
		var scarf: MeshInstance3D = cafe_uniform.get_node("Scarf")
		apron_mesh.material_override = apron_material
		scarf.material_override = apron_material
	if chef:
		if int(style.color) == 0:
			main.get_active_material(0).albedo_color = Color("#496b60")
		username_tag.position = Vector3(-0.74, 1.23, 0)

func play_animation(name_: String):
	current_animation = name_
	hand_animations.play(name_)
	
	if name_ == "walk": step_sounds.start_autoplay()
	else: step_sounds.stop_autoplay()
	
	knife.visible = name_ == "cut"
	rolling_pin.visible = name_ == "roll"

func _on_hand_animations_animation_finished(_name):
	hand_animations.play(current_animation)
